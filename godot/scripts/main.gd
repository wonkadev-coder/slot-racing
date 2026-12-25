extends Node3D
## Arranque de la carrera: luz, cielo, circuito, coches, cámara, interfaz y el orden de las pantallas, como en la web:
##   rodaje libre (sin rivales) → pista · con rivales y «Qualy» → clasificación → estrategia → carrera → resultados ·
##   con puesto de salida elegido → sorteo del clima → estrategia → carrera → resultados · tests → vuelta lanzada y vuelta al menú.
## La carrera la prepara el menú en Game.race_cfg (ver la lista de claves al principio de race.gd). Además, aquí:
##   stage/qres/qmid  (formato de career.gd) "race" + qres {q, wx}: ya hay parrilla · "qmid" + qmid {q, qs}: clasificación a medias
##   QS               sesión de clasificación a medias (igual que qmid.qs)
##   on_quali_stage   Callable(Q, qs): pasas de ronda (la web guarda SV.qmid)
##   on_quali_done    Callable({Q, wx, pos, grid, pdi}): parrilla hecha (la web guarda SV.qres, SV.pdi y los puntos de la pole)
##   pole_pts         puntos que da la pole (solo para el texto)
##   on_result        Callable(result): la carrera o el test han terminado (result = race.result())
##   on_done          escena a la que ir al terminar; el resultado queda en Game.race_cfg.result
## Argumentos para pruebas (después de --): --track=N --cls=N --team=N --laps=N --dist=N --diff=N --grid=N --wx=0|1|2 --rain
##   --auto (tu coche conduce solo y las pantallas se pasan solas)  --shot=ruta.png  --wait=segundos  --sim=segundos  --quit
##   --fast=N (N pasos de más por fotograma)  --pit (tu coche entra en boxes nada más salir)  --pd=a,b (con --shot: capturas a esas distancias dentro de boxes)  --pf (medidor de rendimiento a la vista)  --sc=segundo --scmode=sc|vsc (fuerza un safety car)  --stops=N --plan=a,b,c (estrategia)  --chg=0|1 (clima que cambia a mitad)

var track: Track
var race: Race
var hud: Hud
var strat_scr: StratScreen
var quali_scr: QualiScreen
var audio: RaceAudio
var cam: Camera3D
var cam_mode := 0               # 0 desde arriba girando con el coche (la vista del juego)
var cam_attr: CameraAttributesPractical
var fx: Fx
var env: Environment
var sky: Sky
var sky_day: PanoramaSkyMaterial
var sky_rain: ProceduralSkyMaterial
var sun: DirectionalLight3D
var wet_shown := -1.0           # agua en pista que se está enseñando (para no recalcular la luz en cada fotograma)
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
var t_grid := 0.0
var started := false
var stage := ""                 # quali · strat · race · results
var cfg := {}
var cfg0 := {}
var pf_meas := false
var pd_i := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	cam_mode = int(args.cam) if args.has("cam") and args.has("3d") else 0
	cfg = Game.race_cfg
	if cfg.is_empty():
		cfg = {"mode": "free", "track": Game.fr.track, "cls": Game.fr.cls, "team": Game.fr.car, "dist": Game.fr.dist,
			"laps": Game.race_laps(Game.fr.dist, Game.fr.track, Game.fr.cls), "diff": Game.fr.diff, "grid": Game.fr.grid}
	cfg.erase("result")
	for k in ["track", "cls", "team", "laps", "diff", "grid", "dist", "wx"]:
		if args.has(k):
			cfg[k] = int(args[k])
	if args.has("pf"):
		Game.opt["pf"] = 1
	if args.has("mode"):
		cfg["mode"] = str(args.mode)
	cfg.track = clampi(int(cfg.track), 0, Game.tracks.size() - 1)
	if not cfg.has("dist") and str(cfg.get("mode", "free")) == "free":
		cfg["dist"] = int(Game.fr.get("dist", 1))
	if args.has("dist") and not args.has("laps"):
		cfg["laps"] = Game.race_laps(int(cfg.dist), int(cfg.track), int(cfg.get("cls", 0)))
	if args.has("rain"):
		cfg["wx"] = 1 if args.rain == "1" else 0
	# formato de career.gd
	if cfg.get("qres") is Dictionary and not cfg.has("Q"):
		cfg["Q"] = cfg.qres.get("q")
		cfg["wx"] = cfg.qres.get("wx")
	elif cfg.get("qmid") is Dictionary and not cfg.has("QS"):
		cfg["Q"] = cfg.qmid.get("q")
		cfg["QS"] = cfg.qmid.get("qs")
	Game.race_cfg = cfg
	cfg0 = cfg.duplicate(true)
	_environment()
	track = Track.new()
	track.tree_count = 1400 if Game.opt.gfx == 0 else 450
	add_child(track)
	track.build(Game.tracks[cfg.track])
	fx = Fx.new()
	add_child(fx)

	race = Race.new()
	add_child(race)
	race.auto_me = args.has("auto")
	race.cine = not args.has("3d")
	race.sun_dir = to_sun
	race.setup(track, cfg)
	race.fx = fx
	race.finished.connect(_on_finished)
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
	hud.race = race
	race.msg.connect(func(t: String, d: float): hud.toast(t, d))
	race.evb.connect(func(k: String, a: String, b: String, d: float): hud.evb(k, a, b, d))
	race.out_banner.connect(func(why: String): hud.show_out(why))
	race.sector.connect(hud.on_sector)
	race.sec_reset.connect(hud.on_sec_reset)
	hud.restart.connect(func():
		Game.race_cfg = cfg0
		Game.goto("res://scenes/main.tscn"))
	hud.menu.connect(_leave)
	audio = RaceAudio.new()
	add_child(audio)
	audio.setup(race)
	hud.muted = audio.muted
	hud.mute_changed.connect(func(on: bool): audio.set_muted(on))

	var cl := CanvasLayer.new()
	cl.layer = 3
	add_child(cl)
	strat_scr = StratScreen.new()
	strat_scr.visible = false
	cl.add_child(strat_scr)
	strat_scr.go.connect(goRace)
	quali_scr = QualiScreen.new()
	quali_scr.visible = false
	cl.add_child(quali_scr)
	quali_scr.race = race
	quali_scr.roll_wx = _roll_wx
	quali_scr.to_track.connect(_quali_out)
	quali_scr.to_strat.connect(_to_strat)
	quali_scr.on_stage = cfg.on_quali_stage if cfg.get("on_quali_stage") is Callable else _q_stage
	quali_scr.on_done = cfg.on_quali_done if cfg.get("on_quali_done") is Callable else _q_done
	quali_scr.pole_pts = int(cfg.get("pole_pts", _pole_pts()))

	cam_pos = track.point(0.0, 0.0)
	cam_yaw = track.heading(0.0)
	_weather(0.0)
	_flow()
	if args.has("sim"):
		# para pruebas: se simula de golpe hasta ese segundo (o hasta que acabe la carrera)
		var t := float(args.sim)
		var dt := 1.0 / 60.0
		while t > 0.0 and stage != "results":
			if stage == "strat":
				goRace()
			if stage != "race":
				break
			if not started:
				race.start()
				started = true
			race.step(dt)
			t -= dt
		if args.has("quit"):
			print(race.summary())
			print("etapa=", stage, " Q=", race.Q.get("t") if race.Q != null else null)
			get_tree().quit()


# ---------- orden de las pantallas (ACT.race / careerRace de la web) ----------
func _flow() -> void:
	var m := race.mode
	if m == "test":
		# tests: sales directamente a dar tu vuelta lanzada
		race.Q = null
		race.startRace(true)
		_on_track()
		hud.toast(str(cfg.get("test_msg", "Test · vuelta lanzada")))
	elif race.solo:
		goRace()
	elif cfg.get("QS") is Dictionary:
		stage = "quali"
		quali_scr.resume(cfg.QS)
	elif (race.Q != null and race.Q.get("t") is Array) or bool(cfg.get("skip_quali", false)) or (m == "free" and race.o_grid >= 0):
		_roll_wx()
		_to_strat()
	else:
		stage = "quali"
		quali_scr.goQuali()


## sorteo del clima y plan por defecto. En modo libre manda el ajuste «Clima» del menú (seco, lluvia o al azar);
## en la trayectoria se sortea como en la web, salvo que la parrilla guardada ya traiga su clima
func _roll_wx() -> void:
	var wx = cfg.get("wx", null)
	var sel := 2
	if wx is Dictionary:
		sel = -1
	elif wx != null:
		sel = int(wx)
	elif race.mode == "free":
		sel = int(Game.fr.get("wx", 2))
	if sel == 2:
		race.rollWx()
	else:
		if sel == 0:
			race.strat.wx = {"p": 0.0, "w0": 0, "at": 9.0, "to": 1, "t": 30}
		elif sel == 1:
			race.strat.wx = {"p": 0.9, "w0": 1, "at": 9.0, "to": 0, "t": 20}
		else:
			race.strat.wx = wx
		race.strat.auto = 0
		race.strat.stops = 0 if race.RD < 2 else 1
		race.strat.plan = [3, 1, 1] if int(race.strat.wx.get("w0", 0)) == 1 else [1, 2, 1]
	if args.has("chg"):
		var w0 := int(args.chg)
		race.strat.wx = {"p": 0.6, "w0": w0, "at": 0.35, "to": 1 - w0, "t": 24}
		race.strat.plan = [3, 1, 1] if w0 == 1 else [1, 2, 1]


# ---------- trayectoria: lo que la web guarda en SV durante la clasificación ----------
func _career() -> Node:
	return get_node_or_null("/root/Career") if (race.mode == "career" and Game.sv is Dictionary) else null


func _pole_pts() -> int:
	var cr := _career()
	if cr == null:
		return 0
	var bon = cr.get("BON")
	return int(bon.get(str(Game.sv.get("cat", "")), {}).get("pole", 0)) if bon is Dictionary else 0


## pasas de ronda: la clasificación a medias queda guardada (SV.qmid)
func _q_stage(Q, qs: Dictionary) -> void:
	var cr := _career()
	if cr == null:
		return
	Game.sv["qmid"] = {"race": Game.sv.get("race", 0), "season": Game.sv.get("season", 1), "q": Q, "qs": qs.duplicate(true)}
	cr.persist()


## parrilla hecha: puntos de la pole, SV.qres y Career.setPole (SV.pdi y contador de poles)
func _q_done(info: Dictionary) -> void:
	var cr := _career()
	if cr == null:
		return
	var sv: Dictionary = Game.sv
	var pp := _pole_pts()
	var pdi := int(info.pdi)
	if pp > 0 and sv.get("pts") is Array and pdi < sv.pts.size():
		sv.pts[pdi] = sv.pts[pdi] + pp
	sv.erase("qmid")
	sv["qres"] = {"race": sv.get("race", 0), "season": sv.get("season", 1), "q": info.Q, "wx": info.wx, "pos": info.pos}
	cr.setPole(pdi)


func _to_strat() -> void:
	quali_scr.visible = false
	stage = "strat"
	if cfg.get("strat") is Dictionary or bool(cfg.get("skip_strat", false)) or args.has("stops"):
		race.strat.auto = 1
		if args.has("stops"):
			race.strat.stops = int(args.stops)
			if args.has("plan"):
				var pl: Array = []
				for x in str(args.plan).split(","):
					pl.append(int(x))
				while pl.size() < 3:
					pl.append(1)
				race.strat.plan = pl
		goRace()
	elif race.auto_me:
		race.strat.auto = 1
		race.autoPlan()
		goRace()
	else:
		strat_scr.open(race)


## goRace de la web: a la parrilla
func goRace() -> void:
	strat_scr.visible = false
	quali_scr.visible = false
	race.startRace(false)
	_on_track()
	var sp: String = race.KL.get("sp", "")
	if sp != "" and not race.solo:
		hud.toast("DRS: a menos de 1 s del de delante, desde la vuelta 2" if sp == "drs" else "Botón PUSH: potencia extra mientras lo mantienes")


func _quali_out() -> void:
	_on_track()


func _on_track() -> void:
	stage = "race"
	started = false
	t_grid = 0.0
	hud.res_p.visible = false
	hud.out_p.visible = false
	hud.applyCtrl()
	audio.start()
	cam_yaw = race.me.yaw
	cam_pos = _cam_target()


func _on_finished(_ord: Array) -> void:
	audio.stop()
	if race.mode != "test" and race.quali and race.QS != null:
		stage = "quali"
		quali_scr.showQuali()
		if race.auto_me:
			if race.Q.get("t") is Array:
				_to_strat()
			else:
				quali_scr.qRun()
		return
	stage = "results"
	var res := race.result()
	Game.race_cfg["result"] = res
	if cfg.get("on_result") is Callable:
		cfg.on_result.call(res)
	if cfg.has("on_done"):
		if not args.has("sim"):
			Game.goto(str(cfg.on_done))
	elif not (cfg.get("on_result") is Callable):
		# sin pantalla de trayectoria a la que volver: se enseña la tabla; el resultado sigue en Game.race_cfg.result
		# (ord y ctx listos para Career.raceResults(result.ord, result.ctx); en tests, result.time para Career.showTest)
		hud.show_results(race)


func _leave() -> void:
	Game.goto(str(cfg.get("on_quit", "res://scenes/menu.tscn")))


# ---------- luz y clima ----------
func _environment() -> void:
	var hi: bool = Game.opt.gfx == 0
	env = Environment.new()
	# cielo real (HDRI): da la luz ambiente y los reflejos de la carrocería y del asfalto
	sky = Sky.new()
	sky_day = PanoramaSkyMaterial.new()
	sky_day.panorama = load("res://assets/cielo/cielo_dia_4k.hdr")
	sky_day.energy_multiplier = 0.8
	sky.sky_material = sky_day
	sky.radiance_size = Sky.RADIANCE_SIZE_512 if hi else Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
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
	env.glow_strength = 0.85
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(1, 0.0)
	env.set_glow_level(2, 0.6)
	env.set_glow_level(4, 1.0)
	env.set_glow_level(6, 0.5)
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.fog_enabled = true
	env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 0.25
	# cielo cubierto para la lluvia
	sky_rain = ProceduralSkyMaterial.new()
	sky_rain.sky_top_color = Color(0.36, 0.39, 0.43)
	sky_rain.sky_horizon_color = Color(0.55, 0.57, 0.6)
	sky_rain.ground_horizon_color = Color(0.45, 0.46, 0.47)
	sky_rain.ground_bottom_color = Color(0.2, 0.21, 0.22)
	sky_rain.sky_curve = 0.25
	sky_rain.sun_angle_max = 1.0
	sky_rain.sky_energy_multiplier = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam_attr = CameraAttributesPractical.new()
	we.camera_attributes = cam_attr
	sun = DirectionalLight3D.new()
	# el sol va exactamente donde está en la foto del cielo (48° de altura), para que luz, sombras y reflejos coincidan
	var az := (0.595 - 0.5) * TAU
	var el := deg_to_rad(47.9)
	to_sun = Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(to_sun * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_indirect_energy = 1.2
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
	add_child(sun)


## El clima puede cambiar en carrera (WX.w de 0 a 1): el cielo se cubre, la luz baja, la pista se moja y llueve
func _weather(w: float) -> void:
	if absf(w - wet_shown) < 0.01 and not (w == 0.0 and wet_shown != 0.0):
		return
	wet_shown = w
	var f := clampf(w / 0.6, 0.0, 1.0)      # cuánto se ha cubierto el cielo
	var mat: Material = sky_rain if f > 0.5 else sky_day
	if sky.sky_material != mat:
		sky.sky_material = mat
	var cover := f > 0.5
	env.ambient_light_energy = (lerpf(1.4, 2.2, f) if cover else lerpf(0.9, 0.6, f))
	env.fog_light_color = Color(0.66, 0.74, 0.86).lerp(Color(0.5, 0.53, 0.57), f)
	env.fog_sun_scatter = lerpf(0.25, 0.0, f)
	env.fog_density = lerpf(0.00006, 0.0007, f)   # en seco, la cámara está muy alta: casi sin neblina para que la imagen no se lave
	env.adjustment_saturation = lerpf(1.14, 0.82, f)
	env.adjustment_contrast = lerpf(1.12, 1.02, f)
	env.glow_intensity = lerpf(0.12, 0.4, f)
	env.tonemap_exposure = lerpf(1.08, 1.2, f)
	sun.light_energy = lerpf(3.2, 0.9, f)
	sun.light_specular = 1.0 - f
	sun.light_angular_distance = lerpf(0.6, 8.0, f)   # en seco, sombras con borde suave; nublado, casi sin sombra
	sun.light_color = Color(1.0, 0.94, 0.84).lerp(Color(0.85, 0.88, 0.95), f)
	if race != null:
		race.overcast = cover
		race.light_level = lerpf(1.0, 0.5, f)
	if track != null:
		track.set_wet(w)
	if fx != null:
		fx.set_rain(w, Game.opt.gfx == 0)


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
	return c.node.position if (c != null and c.node != null) else track.point(0.0, 0.0)


func _process(dt: float) -> void:
	t_alive += dt
	var on_track := stage == "race" or stage == "results"
	var p0 := Time.get_ticks_usec()
	if stage == "race" and not hud.paused:
		if not started:
			t_grid += dt
			if t_grid > (0.5 if race.quali else 1.2):
				race.start()
				started = true
		race.step(minf(dt, 1.0 / 20.0))
		for q in int(args.get("fast", "0")):
			race.step(1.0 / 60.0)               # pruebas: la carrera corre más deprisa que el dibujo
		if args.has("pit") and race.phase == "race" and race.raceT > 1.0 and race.me.stops == 0 and race.me.pit < 0:
			# pruebas: tu coche aparece un poco antes de la entrada de boxes, con parada pedida
			race.me.s = race.pitInfo().sE - 700.0
			race.me.v = race.VMAX * 0.5
			race.me.pit = 1
	var me: Race.Car = race.me
	if me != null and me.node != null and not hud.paused:
		_camera(dt, me)
		_weather(float(race.WX.w))
	# medidor (ajuste «Medidor»): solo en pista, como en la web
	var pf_on := int(Game.opt.get("pf", 0)) == 1 and stage == "race" and me != null
	if pf_on:
		var vp := get_viewport().get_viewport_rid()
		if not pf_meas:
			pf_meas = true
			RenderingServer.viewport_set_measure_render_time(vp, true)
		hud.pfAdd(dt, (Time.get_ticks_usec() - p0) / 1000.0,
			minf(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.viewport_get_measured_render_time_gpu(vp), dt * 1000.0), hud.hud_ms)
	elif hud.perf_p.visible:
		hud.perf_p.visible = false
	if on_track and me != null:
		var intro := (race.phase == "lights" or race.phase == "grid") and not race.quali and not race.solo
		var sv = Game.sv
		hud.show_intro("Ronda %d" % (int(sv.get("race", 0)) + 1) if (race.mode == "career" and sv is Dictionary) else "Carrera", str(track.info.name), "%d vueltas · %d coches" % [race.laps, race.cars.size()], intro)
		track.set_lights(race.lights_on())
	audio.tick(dt, hud.paused or stage != "race")
	if args.has("shot") and args.has("pd") and not shot_done and stage == "race" and race.me != null and race.me.state == "pit":
		# pruebas: capturas dentro de la calle de boxes, a las distancias pedidas desde la entrada (negativas: desde el final)
		var pds: PackedStringArray = str(args.pd).split(",")
		var want := float(pds[pd_i])
		if want < 0.0:
			want += race.pitInfo().L
		if race.me.pd >= want:
			pd_i += 1
			shot_done = pd_i >= pds.size()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(str(args.shot).replace(".png", "_%d.png" % pd_i))
			print("captura boxes ", pd_i, " pd=", race.me.pd, " lado=", race.pitInfo().side)
			if shot_done:
				get_tree().quit()
	elif args.has("shot") and not args.has("pd") and not shot_done and t_alive > float(args.get("wait", "3")):
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args.shot)
		print("captura ", args.shot, " etapa=", stage, " fase=", race.phase, " pos=", (race.order().find(race.me) + 1) if race.me != null else 0)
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
	lm.set_shader_parameter("rain", 1.0 if wet_shown > 0.3 and cam_mode >= 2 else 0.0)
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
