extends Node3D
## Arranque: luz, cielo, circuito, coches, cámara e interfaz.
## La carrera la prepara el menú en Game.race_cfg (circuito, categoría, equipo, vueltas, rivales y salida).
## Argumentos para pruebas (después de --): --track=N --cls=N --team=N --laps=N --diff=N --grid=N
##   --auto  --shot=ruta.png  --wait=segundos  --sim=segundos  --cam=0|1

var track: Track
var race: Race
var hud: Hud
var cam: Camera3D
var cam_mode := 0               # 0: desde arriba girando con el coche (la vista del juego) · 1: detrás del coche
var cam_yaw := 0.0
var cam_pos := Vector3.ZERO
var args := {}
var shot_done := false
var t_alive := 0.0
var started := false
var cfg := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("cam"):
		cam_mode = int(args.cam)
	else:
		cam_mode = 1 if Game.opt.cam == 1 else 0
	cfg = Game.race_cfg.duplicate()
	if cfg.is_empty():
		cfg = {"mode": "free", "track": Game.fr.track, "cls": Game.fr.cls, "team": Game.fr.car,
			"laps": Game.race_laps(Game.fr.dist, Game.fr.track, Game.fr.cls), "diff": Game.fr.diff, "grid": Game.fr.grid}
	for k in ["track", "cls", "team", "laps", "diff", "grid"]:
		if args.has(k):
			cfg[k] = int(args[k])
	cfg.track = clampi(int(cfg.track), 0, Game.tracks.size() - 1)
	Game.race_cfg = cfg
	_environment()
	track = Track.new()
	add_child(track)
	track.build(Game.tracks[cfg.track])

	race = Race.new()
	add_child(race)
	race.auto_me = args.has("auto")
	race.setup(track, cfg)
	race.finished.connect(_on_finished)

	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 2500.0
	add_child(cam)
	cam.current = true

	hud = Hud.new()
	add_child(hud)
	hud.lane.connect(race.request_lane)
	hud.gas_changed.connect(func(on: bool): race.gas = on)
	hud.cam_pressed.connect(func(): cam_mode = 1 - cam_mode)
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
			print("  yo P", race.order().find(race.me) + 1, " vuelta ", race.me.lap, " mejor %.2f" % race.me.best)
			get_tree().quit()


func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.5, 0.78)
	sm.sky_horizon_color = Color(0.72, 0.8, 0.88)
	sm.ground_horizon_color = Color(0.5, 0.52, 0.5)
	sm.ground_bottom_color = Color(0.2, 0.22, 0.2)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.78, 0.86)
	env.fog_density = 0.0008
	env.fog_aerial_perspective = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 2.1
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 140.0
	sun.shadow_blur = 1.2
	add_child(sun)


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
	# cámara: la vista del juego web, desde arriba y girando con el coche, con un poco de inclinación hacia delante
	cam_yaw = lerp_angle(cam_yaw, me.yaw if me.state == "slot" else cam_yaw, 1.0 - exp(-3.0 * dt))
	var tgt := _cam_target()
	cam_pos = cam_pos.lerp(tgt, 1.0 - exp(-10.0 * dt))
	var fwd := Vector3(cos(cam_yaw), 0, sin(cam_yaw))
	var v01 := clampf(me.v / race.VMAX, 0.0, 1.0)
	if cam_mode == 0:
		var h := 40.0 + 8.0 * v01
		var ahead := 7.0 + 5.0 * v01
		cam.position = cam_pos + fwd * (ahead - h * 0.22) + Vector3.UP * h
		cam.look_at(cam_pos + fwd * ahead, fwd)
	else:
		cam.position = cam_pos - fwd * 15.0 + Vector3.UP * 5.5
		cam.look_at(cam_pos + fwd * 12.0, Vector3.UP)
	hud.set_lights(race.lights_on(), race.phase == "lights" or race.phase == "grid")
	hud.show_intro(track.info.name, _intro_sub(), race.phase == "lights" or race.phase == "grid")
	hud.update(race)
	if args.has("shot") and not shot_done and t_alive > float(args.get("wait", "3")):
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args.shot)
		print("captura ", args.shot, " fase=", race.phase, " pos=", race.order().find(race.me) + 1)
		get_tree().quit()


func _on_finished(ord: Array) -> void:
	hud.show_results(ord, race.me)


func _intro_sub() -> String:
	var cn: String = race.cls.name
	if race.solo:
		return "%s · rodaje libre" % cn
	return "%s · %d vueltas · %d coches" % [cn, race.laps, race.cars.size()]
