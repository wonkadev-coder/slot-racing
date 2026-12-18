extends Node3D
## Arranque: luz, cielo, circuito, coches, cámara e interfaz.
## La carrera la prepara el menú en Game.race_cfg (circuito, categoría, equipo, vueltas, rivales y salida).
## Argumentos para pruebas (después de --): --track=N --cls=N --team=N --laps=N --diff=N --grid=N
##   --auto  --shot=ruta.png  --wait=segundos  --sim=segundos  --cam=0|1

var track: Track
var race: Race
var hud: Hud
var cam: Camera3D
var cam_mode := 0               # 0 desde arriba girando con el coche (la vista del juego) · 1 detrás · 2 televisión · 3 helicóptero
var cam_attr: CameraAttributesPractical
var fx: Fx
var rainy := false
var post_quad: MeshInstance3D
var lens: ColorRect
var tv_spots: Array = []
var last_cam_pos := Vector3.ZERO
var cam_yaw := 0.0
var cam_pos := Vector3.ZERO
var to_sun := Vector3.UP
var args := {}
var shot_done := false
var t_alive := 0.0
var started := false
var cfg := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	# una sola vista: desde arriba, con los coches calculados de antemano con calidad de cine
	cam_mode = int(args.cam) if args.has("cam") and args.has("3d") else 0
	cfg = Game.race_cfg.duplicate()
	if cfg.is_empty():
		cfg = {"mode": "free", "track": Game.fr.track, "cls": Game.fr.cls, "team": Game.fr.car,
			"laps": Game.race_laps(Game.fr.dist, Game.fr.track, Game.fr.cls), "diff": Game.fr.diff, "grid": Game.fr.grid}
	for k in ["track", "cls", "team", "laps", "diff", "grid"]:
		if args.has(k):
			cfg[k] = int(args[k])
	cfg.track = clampi(int(cfg.track), 0, Game.tracks.size() - 1)
	if args.has("rain"):
		cfg["rain"] = args.rain == "1"
	Game.race_cfg = cfg
	rainy = bool(cfg.get("rain", false))
	_environment()
	track = Track.new()
	track.tree_count = 1400 if Game.opt.gfx == 0 else 450
	add_child(track)
	track.build(Game.tracks[cfg.track])
	if rainy:
		track.set_wet(1.0)
	fx = Fx.new()
	add_child(fx)
	fx.set_rain(1.0 if rainy else 0.0, Game.opt.gfx == 0)

	race = Race.new()
	add_child(race)
	race.auto_me = args.has("auto")
	race.cine = not args.has("3d")
	race.sun_dir = to_sun
	race.overcast = rainy
	race.light_level = 0.5 if rainy else 1.0
	race.setup(track, cfg)
	race.fx = fx
	race.finished.connect(_on_finished)
	race.msg.connect(func(t: String, d: float): hud.toast(t, d))
	if args.has("sc"):
		race.force_sc = float(args.sc)
		race.force_mode = str(args.get("scmode", "sc"))

	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 2500.0
	add_child(cam)
	cam.current = true
	if Game.opt.gfx == 0:
		_post()

	_tv_spots()
	hud = Hud.new()
	hud.layer = 2
	add_child(hud)
	hud.lane.connect(race.request_lane)
	hud.gas_changed.connect(func(on: bool): race.gas = on)
	hud.cam_pressed.connect(func():
		cam_mode = (cam_mode + 1) % 4
		hud.toast(["Vista desde arriba", "Detrás del coche", "Televisión", "Helicóptero"][cam_mode], 1.2))
	hud.restart.connect(func(): Game.goto("res://scenes/main.tscn"))
	hud.menu.connect(func(): Game.goto("res://scenes/menu.tscn"))
	hud.show_intro(track.info.name, _intro_sub(), true)
	cam_yaw = race.me.yaw
	cam_pos = _cam_target()
	if args.has("sim"):
		# para pruebas: se simula de golpe la carrera hasta ese segundo
		race.start()
		var t := float(args.sim)
		var dt := 1.0 / 60.0
		while t > 0.0:
			race.step(dt)
			t -= dt
		started = true
		if args.has("quit"):
			var L := track.length
			var offs := 0
			for c in race.cars:
				offs += 1 if c.state == "off" else 0
			print("circuito=", track.info.name, " largo=%.0f m n=%d fase=%s t=%.1f" % [L, track.n, race.phase, race.race_t])
			for c in race.order().slice(0, 6):
				print("  ", c.name, " vuelta=", c.lap, " mejor=%.2f" % c.best, " fuera=", c.state)
			var outs: Array = []
			for c in race.cars:
				if c.state == "out":
					outs.append(c.name + " (" + c.why + ")")
			print("  safety car: ", race.sc_n, " ", race.sc_mode, " activo=", race.sc_on, " fase=", race.sc_ph, " visible=", race.sc_vis, " s=%.0f t=%.1f" % [race.sc_s, race.sc_t], " lider s=%.0f v=%.1f" % [race.order()[0].s, race.order()[0].v], " abandonos=", outs)
			print("  yo P", race.order().find(race.me) + 1, " vuelta ", race.me.lap, " mejor %.2f" % race.me.best)
			get_tree().quit()


func _environment() -> void:
	var hi: bool = Game.opt.gfx == 0
	var env := Environment.new()
	# cielo real (HDRI): da la luz ambiente y los reflejos de la carrocería y del asfalto
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/cielo/cielo_dia_4k.hdr")
	pano.energy_multiplier = 0.8
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_512 if hi else Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.08
	env.tonemap_white = 6.0
	env.ssao_enabled = hi
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_detail = 0.7
	env.ssil_enabled = hi
	env.ssil_intensity = 0.8
	env.ssr_enabled = hi
	env.ssr_max_steps = 48
	env.ssr_fade_out = 1.5
	env.glow_enabled = true
	# brillo de cine: halo suave y ancho alrededor de los reflejos del sol y de las luces
	env.glow_intensity = 0.12
	env.glow_strength = 0.85
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(1, 0.0)
	env.set_glow_level(2, 0.6)
	env.set_glow_level(4, 1.0)
	env.set_glow_level(6, 0.5)
	# etalonaje de retransmisión: más contraste y color
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.12
	env.adjustment_brightness = 1.0
	# neblina de distancia con el color del cielo, que se ilumina hacia el sol
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.74, 0.86)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.00006               # la cámara está muy alta: casi sin neblina para que la imagen no se lave
	env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 0.25
	if rainy:
		var ps := ProceduralSkyMaterial.new()
		ps.sky_top_color = Color(0.36, 0.39, 0.43)
		ps.sky_horizon_color = Color(0.55, 0.57, 0.6)
		ps.ground_horizon_color = Color(0.45, 0.46, 0.47)
		ps.ground_bottom_color = Color(0.2, 0.21, 0.22)
		ps.sky_curve = 0.25
		ps.sun_angle_max = 1.0
		ps.sky_energy_multiplier = 0.55
		sky.sky_material = ps
		env.ambient_light_energy = 2.2
		env.fog_light_color = Color(0.5, 0.53, 0.57)
		env.fog_sun_scatter = 0.0
		env.fog_density = 0.0007
		env.fog_aerial_perspective = 0.0
		env.adjustment_saturation = 0.82
		env.adjustment_contrast = 1.02
		env.glow_intensity = 0.4
		env.tonemap_exposure = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam_attr = CameraAttributesPractical.new()
	we.camera_attributes = cam_attr
	var sun := DirectionalLight3D.new()
	# el sol va exactamente donde está en la foto del cielo (48° de altura), para que luz, sombras y reflejos coincidan
	var az := (0.595 - 0.5) * TAU
	var el := deg_to_rad(47.9)
	to_sun = Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(to_sun * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_energy = 3.2
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_indirect_energy = 1.2
	sun.light_angular_distance = 0.6          # sombras con borde suave, como las de verdad
	sun.shadow_enabled = true
	# vista cenital con teleobjetivo: lo que se ve cabe en un solo mapa de sombras, muy nítido
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 215.0
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.shadow_blur = 1.0
	sun.shadow_bias = 0.03
	sun.directional_shadow_blend_splits = true
	if hi:
		RenderingServer.directional_shadow_atlas_set_size(8192, true)
	if rainy:
		sun.rotation_degrees = Vector3(-44, -38, 0)
		sun.light_energy = 0.9
		sun.light_specular = 0.0
		sun.light_angular_distance = 8.0
		sun.light_color = Color(0.85, 0.88, 0.95)
	add_child(sun)


## efectos de cámara de televisión, en un cuadro pegado a la cámara que lee la imagen y su profundidad:
## desenfoque de movimiento solo en el suelo (los coches, muros y árboles quedan nítidos), aberración en las esquinas, viñeteado y grano
func _post() -> void:
	# 1) desenfoque del suelo: cuadro pegado a la cámara que se dibuja el primero de lo transparente,
	#    para que el humo, el agua y la lluvia queden por encima
	post_quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	post_quad.mesh = q
	post_quad.extra_cull_margin = 16384.0
	post_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D dep : hint_depth_texture, filter_nearest;
uniform vec2 blur_dir = vec2(0.0);
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform vec4 hrect = vec4(0.0,0.0,1.0,1.0);
void vertex(){ POSITION=vec4(VERTEX.xy,1.0,1.0); }
float ground(vec2 uv, mat4 ip, mat4 iv){
  float z=texture(dep,uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
  vec3 ndc=vec3(uv,z)*2.0-1.0;
#else
  vec3 ndc=vec3(uv*2.0-1.0,z);
#endif
  vec4 v=ip*vec4(ndc,1.0); v.xyz/=v.w;
  vec3 w=(iv*vec4(v.xyz,1.0)).xyz;
  float h=texture(hmap,(w.xz-hrect.xy)/hrect.zw).r;
  return 1.0-smoothstep(0.05,0.12,w.y-h);
}
void fragment(){
  vec2 uv=SCREEN_UV;
  vec3 base=texture(scr,uv).rgb;
  float gm=ground(uv,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
  vec3 c=base;
  if(gm>0.0 && length(blur_dir)>0.0005){
    vec3 acc=vec3(0.0); float wsum=0.0;
    for(int i=0;i<10;i++){
      vec2 u=uv+blur_dir*(float(i)/9.0-0.5);
      float g=ground(u,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
      acc+=texture(scr,u).rgb*g; wsum+=g;
    }
    c=mix(base,acc/max(wsum,0.001),gm*step(0.5,wsum));
  }
  ALBEDO=c;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = -128
	post_quad.material_override = mat
	mat.set_shader_parameter("hmap", track.height_tex)
	mat.set_shader_parameter("hrect", Vector4(track.height_rect.position.x, track.height_rect.position.y, track.height_rect.size.x, track.height_rect.size.y))
	cam.add_child(post_quad)
	# 2) objetivo de la cámara, sobre la imagen terminada: gotas, aberración en las esquinas, viñeteado y grano
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	lens = ColorRect.new()
	lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh2 := Shader.new()
	sh2.code = """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform float grain = 0.016;
uniform float t = 0.0;
uniform float rain = 0.0;
float hh(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment(){
  vec2 uv=SCREEN_UV;
  // gotas en el objetivo: cada celda tiene una gota que aparece, resbala un poco y se va
  float drop=0.0;
  if(rain>0.0){
    vec2 g=uv*vec2(7.0,7.0*SCREEN_PIXEL_SIZE.x/SCREEN_PIXEL_SIZE.y);
    vec2 id=floor(g);
    float r0=hh(id);
    float ph=fract(t*0.12+r0);
    vec2 cc=vec2(0.25+0.5*hh(id+3.1),0.2+0.6*hh(id+7.7)+ph*0.25);
    vec2 dv=(fract(g)-cc)*vec2(1.0,0.62);
    float rad=0.08+0.12*hh(id+1.3);
    float inside=1.0-smoothstep(rad*0.85,rad,length(dv));
    inside*=step(0.72,r0)*smoothstep(0.0,0.1,ph)*(1.0-smoothstep(0.7,1.0,ph))*rain;
    uv-=dv*inside*0.18;
    drop=inside;
  }
  vec3 c=texture(scr,uv).rgb;
  vec2 d=uv-0.5;
  float e=dot(d,d);
  float r=texture(scr,uv+d*e*0.014).r, b=texture(scr,uv-d*e*0.014).b;
  c=mix(c,vec3(r,c.g,b),clamp(e*3.0,0.0,1.0));
  c*=1.0-0.3*smoothstep(0.35,1.0,length(d*vec2(1.0,0.85))*1.55);
  c=mix(c,c*0.8+vec3(0.06),drop*0.4);
  float n=fract(sin(dot(uv*(t+1.0),vec2(12.9898,78.233)))*43758.5453)-0.5;
  COLOR=vec4(c+n*grain,1.0);
}"""
	var m2 := ShaderMaterial.new()
	m2.shader = sh2
	lens.material = m2
	cl.add_child(lens)


## cámaras fijas de televisión a lo largo de la pista, por fuera, en alto
func _tv_spots() -> void:
	var step := 150.0
	var s := 0.0
	while s < track.length - step * 0.5:
		var i := track.idx(s)
		var side := -signf(track.k[track.idx(s + 30.0)]) if absf(track.k[track.idx(s + 30.0)]) > 0.002 else (1.0 if int(s / step) % 2 == 0 else -1.0)
		# en la recta de meta hay tribuna y boxes detrás del muro: ahí la grúa va dentro de la escapatoria
		var stands := s > track.length - 75.0 or s < 75.0
		var p := track.point(s, side * (track.half_w + (5.0 if stands else Track.WALL_GAP + 3.5)))
		tv_spots.append({"s": s, "pos": p + Vector3.UP * 11.0})
		s += step
	if tv_spots.is_empty():
		tv_spots.append({"s": 0.0, "pos": track.point(0.0, 20.0) + Vector3.UP * 7.5})


func _cam_target() -> Vector3:
	var c: Race.Car = race.me
	return c.node.position


func _process(dt: float) -> void:
	t_alive += dt
	if not started and t_alive > 1.2 and not hud.paused:
		race.start()
		started = true
	if hud.paused:
		return
	race.step(minf(dt, 1.0 / 20.0))
	var me: Race.Car = race.me
	_camera(dt, me)
	if args.has("fxtest"):
		# prueba: humo de neumáticos detrás de tu coche y polvo al lado
		var d := Vector3(cos(me.yaw), 0, sin(me.yaw))
		var sd := Vector3(-d.z, 0, d.x)
		for q in 3:
			fx.emit("smoke", me.node.position - d * 2.0 + sd * (0.9 if q % 2 == 0 else -0.9) + Vector3.UP * 0.3, d * me.v * 0.25 + Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)), 2.2, 0.7, 5.0, 0.4, Color(0.92, 0.92, 0.94))
		fx.emit("smoke", me.node.position + sd * 18.0, Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), 2.6, 1.0, 6.5, 0.6, Color(0.58, 0.5, 0.39))
	hud.set_lights(race.lights_on(), race.phase == "lights" or race.phase == "grid")
	hud.show_intro(track.info.name, _intro_sub(), race.phase == "lights" or race.phase == "grid")
	hud.update(race)
	hud.set_sc(race.sc_text())
	track.set_lights(race.lights_on())
	if args.has("shot") and not shot_done and t_alive > float(args.get("wait", "3")):
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args.shot)
		print("captura ", args.shot, " fase=", race.phase, " pos=", race.order().find(race.me) + 1, " cam=", cam.position, " coche=", race.me.node.position, " s=", fposmod(race.me.s, track.length), "/", track.length)
		get_tree().quit()


func _camera(dt: float, me: Race.Car) -> void:
	# la vista del juego web: desde arriba y girando con el coche, con un poco de inclinación hacia delante
	cam_yaw = lerp_angle(cam_yaw, me.yaw if me.state == "slot" else cam_yaw, 1.0 - exp(-3.0 * dt))
	var tgt := _cam_target()
	cam_pos = cam_pos.lerp(tgt, 1.0 - exp(-10.0 * dt))
	var fwd := Vector3(cos(cam_yaw), 0, sin(cam_yaw))
	var v01 := clampf(me.v / race.VMAX, 0.0, 1.0)
	var fov := 50.0
	cam_attr.dof_blur_far_enabled = false
	match cam_mode:
		0:
			# como el plano cenital de un helicóptero con teleobjetivo: muy alto y mirando recto hacia abajo,
			# así las imágenes de los coches (calculadas justo desde arriba) encajan con el circuito
			# los coches pequeños (karts) se ven más de cerca
			var zoom := clampf(race.CAR_LEN / 5.4, 0.62, 1.0)
			var half := (22.0 + 4.0 * v01) * zoom   # metros de pista que se ven por delante y por detrás
			if args.has("half"):
				half = float(args.half)             # pruebas: ver más o menos terreno
			fov = 14.0
			var h := half / tan(deg_to_rad(fov * 0.5))
			var ahead := (7.0 + 5.0 * v01) * zoom
			cam.position = cam_pos + fwd * ahead + Vector3.UP * h
			cam.look_at(cam_pos + fwd * ahead, fwd)
		1:
			cam.position = cam_pos - fwd * 15.0 + Vector3.UP * 5.5
			cam.look_at(cam_pos + fwd * 12.0, Vector3.UP)
			fov = 55.0 + 10.0 * v01
		2:
			# televisión: la cámara fija más cercana sigue al coche y hace zoom para que ocupe lo mismo en pantalla
			var i := int(round(fposmod(me.s, track.length) / 150.0)) % tv_spots.size()
			var sp: Dictionary = tv_spots[i]
			cam.position = sp.pos
			var d := cam.position.distance_to(tgt)
			cam.look_at(tgt + Vector3.UP * 0.6, Vector3.UP)
			fov = clampf(2.0 * rad_to_deg(atan(9.0 / maxf(d, 1.0))), 3.0, 60.0)
			cam_attr.dof_blur_far_enabled = true
			cam_attr.dof_blur_far_distance = d + 25.0
			cam_attr.dof_blur_far_transition = 60.0
			cam_attr.dof_blur_amount = 0.06
		3:
			# helicóptero: alto, por detrás y un poco de lado, con teleobjetivo
			var side := Vector3(-fwd.z, 0, fwd.x)
			var want := cam_pos - fwd * 70.0 + side * 30.0 + Vector3.UP * 55.0
			cam.position = last_cam_pos.lerp(want, 1.0 - exp(-1.5 * dt)) if last_cam_pos != Vector3.ZERO else want
			cam.look_at(cam_pos + fwd * 6.0, Vector3.UP)
			fov = 24.0
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-6.0 * dt)) if cam_mode == 3 or cam_mode == 1 else fov
	last_cam_pos = cam.position
	fx.follow = tgt if cam_mode != 2 else tgt.lerp(cam.position, 0.3)
	_post_update(me)


func _post_update(me: Race.Car) -> void:
	if post_quad == null:
		return
	var m: ShaderMaterial = post_quad.material_override
	var vs := get_viewport().get_visible_rect().size
	var p := me.node.position
	var lm: ShaderMaterial = lens.material
	lm.set_shader_parameter("t", fmod(t_alive, 100.0))
	lm.set_shader_parameter("rain", 1.0 if rainy and cam_mode >= 2 else 0.0)
	if cam.is_position_behind(p):
		return
	var a := cam.unproject_position(p)
	# lo que se mueve el suelo bajo el coche durante el obturador (1/120 s), en pantalla
	var vel := Vector3(cos(me.yaw), 0, sin(me.yaw)) * me.v
	var b := cam.unproject_position(p - vel / 120.0)
	var dir := (b - a) / vs
	if cam_mode == 2:
		dir = -dir * 0.5
	# obturador rápido de retransmisión: solo un poco de estela en el suelo
	m.set_shader_parameter("blur_dir", (dir * 0.25).limit_length(0.008))


func _on_finished(ord: Array) -> void:
	hud.show_results(ord, race.me)


func _intro_sub() -> String:
	var cn: String = race.cls.name
	if race.solo:
		return "%s · rodaje libre" % cn
	return "%s · %d vueltas · %d coches" % [cn, race.laps, race.cars.size()]
