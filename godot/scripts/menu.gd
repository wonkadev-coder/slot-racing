extends Node3D
## Menús: portada, Modo libre (Circuito · Coche · Carrera), Ajustes y Trayectoria.
## Detrás, un estudio en 3D con tu coche girando sobre una plataforma; el coche cambia con la categoría y el equipo.
## Mismas opciones que la versión web, con la interfaz de cristal oscuro, Barlow Condensed y el rojo del juego.
## Argumentos para pruebas (después de --): --page=home|free|set|career  --tab=0..2  --shot=ruta.png  --wait=s

const ACC := Color("#e10600")
const MUTE := Color("#8e96a4")
const INK := Color("#e9edf3")
const GOLD := Color("#ffd400")
const CAT_NAME := {"kart": "Karting", "promo": "Promoción", "gp": "Fórmula 1", "gt": "GT", "indy": "IndyCar"}
const SETS := [
	["lang", "Idioma", ["Español", "English"]],
	["lvl", "Dificultad", ["Fácil", "Medio", "Difícil"]],
	["dist", "Distancia de carrera", ["3 v.", "5 v.", "25 %", "50 %", "100 %"]],
	["ctrl", "Control", ["1 dedo", "Gas + freno"]],
	["cam", "Cámara", ["Girada", "Detrás", "TV", "Helicóptero"]],
	["aid", "Frenada", ["No", "Sí"]],
	["snd", "Sonido", ["No", "Sí", "Voz"]],
	["rails", "Guías", ["No", "Sí"]],
	["gfx", "Gráficos", ["Alta", "Baja"]],
]

var page := "home"
var tab := 0
var ui: Control
var col: VBoxContainer
var car_holder: Node3D
var car_key := ""
var cam: Camera3D
var t := 0.0
var args := {}
var shot_done := false
var import_box: TextEdit
var import_msg: Label


class MapView:
	extends Control
	var ti := 0

	func _draw() -> void:
		var tr: Track = Game.line(ti)
		var b := tr.bounds
		var pad := 18.0
		var sc := minf((size.x - pad * 2) / b.size.x, (size.y - pad * 2) / b.size.y)
		var off := size * 0.5 - (b.position + b.size * 0.5) * sc
		var pts := PackedVector2Array()
		for i in range(0, tr.n, 2):
			pts.append(Vector2(tr.cx[i], tr.cy[i]) * sc + off)
		pts.append(pts[0])
		draw_polyline(pts, Color(0, 0, 0, 0.55), 12.0, true)
		draw_polyline(pts, Color("#3a404b"), 9.0, true)
		draw_polyline(pts, Color(0.93, 0.94, 0.96), 3.0, true)
		# salida: rayita roja atravesada
		var p0 := Vector2(tr.cx[0], tr.cy[0]) * sc + off
		var nrm := Vector2(tr.nx[0], tr.ny[0])
		draw_line(p0 - nrm * 11.0, p0 + nrm * 11.0, ACC, 5.0, true)
		# sentido de giro
		var p1 := Vector2(tr.cx[12 % tr.n], tr.cy[12 % tr.n]) * sc + off
		var d := (p1 - p0).normalized()
		var tip := p0 + d * 26.0
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 10.0 + d.orthogonal() * 6.0, tip - d * 10.0 - d.orthogonal() * 6.0]), ACC)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	page = args.get("page", "home")
	tab = int(args.get("tab", "0"))
	if args.has("cls"):
		Game.fr.cls = int(args.cls)
	_studio()
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(ui)
	# degradado oscuro abajo para que se lea bien la interfaz sobre el estudio
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.025, 0.035, 0.0))
	g.set_color(1, Color(0.02, 0.025, 0.035, 0.92))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0.25)
	gt.fill_to = Vector2(0, 0.85)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 16)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	ui.add_child(m)
	col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	m.add_child(col)
	render()


# ---------- estudio 3D ----------
func _studio() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.65)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.06
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.035, 0.045)
	env.fog_density = 0.035
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# suelo brillante con un aro de luz bajo el coche
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_m.mesh = pm
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec4 ring : source_color = vec4(0.88,0.02,0.0,1.0);
varying vec3 wp;
void vertex(){ wp=VERTEX; }
void fragment(){
  float r=length(wp.xz);
  float disc=smoothstep(4.3,4.1,r);
  float edge=smoothstep(0.09,0.0,abs(r-4.2));
  float grid=(1.0-smoothstep(0.0,0.03,abs(fract(wp.x*0.5)-0.5)*2.0-0.96))*0.0;
  vec3 c=mix(vec3(0.018,0.02,0.025),vec3(0.05,0.055,0.065),disc);
  ALBEDO=c+grid;
  ROUGHNESS=mix(0.55,0.18,disc);
  METALLIC=0.4;
  EMISSION=ring.rgb*edge*2.4*(0.6+0.4*smoothstep(12.0,0.0,r));
}"""
	var fm := ShaderMaterial.new()
	fm.shader = sh
	floor_m.material_override = fm
	add_child(floor_m)
	car_holder = Node3D.new()
	add_child(car_holder)
	# luces de estudio: principal cálida, contra fría y un toque rojo detrás
	var key := SpotLight3D.new()
	key.position = Vector3(4, 7, 5)
	key.look_at_from_position(key.position, Vector3.ZERO)
	key.spot_range = 20
	key.spot_angle = 40
	key.light_energy = 9
	key.light_color = Color(1.0, 0.95, 0.88)
	key.shadow_enabled = true
	add_child(key)
	var rim := SpotLight3D.new()
	rim.position = Vector3(-5, 4, -6)
	rim.look_at_from_position(rim.position, Vector3.ZERO)
	rim.spot_range = 20
	rim.spot_angle = 45
	rim.light_energy = 7
	rim.light_color = Color(0.6, 0.75, 1.0)
	add_child(rim)
	var red := OmniLight3D.new()
	red.position = Vector3(0, 1.0, -4.5)
	red.omni_range = 7
	red.light_energy = 3.0
	red.light_color = ACC
	add_child(red)
	var top := DirectionalLight3D.new()
	top.rotation_degrees = Vector3(-70, 20, 0)
	top.light_energy = 0.35
	add_child(top)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 58
	add_child(cam)
	cam.current = true


func _show_car() -> void:
	var c: Dictionary = Game.cls()
	var tm: Dictionary = Game.team_list()[Game.fr.car]
	var key := "%s/%s" % [c.id, tm.id]
	if key == car_key:
		return
	car_key = key
	for ch in car_holder.get_children():
		ch.queue_free()
	var scene: PackedScene = load(Race.model_path(c.id))
	var car := Race.build_car(scene, Color(tm.col), Color(tm.c2), 5.4 * float(c.clen) / 38.0)
	car_holder.add_child(car)


func _process(dt: float) -> void:
	t += dt
	car_holder.rotation.y = t * 0.35 + 0.6
	var vs := get_viewport().get_visible_rect().size
	# el coche se ve en la parte de arriba de la pantalla; en pantallas anchas, centrado
	var portrait := vs.y > vs.x
	cam.fov = 62.0 if portrait else 40.0
	cam.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	var dist := 6.4 if portrait else 8.0
	cam.position = Vector3(0, 2.1, dist)
	cam.look_at(Vector3(0, 0.35, 0))
	cam.v_offset = -1.35 if portrait else -0.3
	car_holder.visible = not (page == "free" and tab == 0)
	if args.has("shot") and not shot_done and t > float(args.get("wait", "1.5")):
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args.shot)
		print("captura ", args.shot)
		get_tree().quit()


# ---------- piezas de interfaz ----------
func _lbl(txt: String, size: int, font: FontFile = null, c := INK) -> Label:
	var l := Game.label(txt, size, font, c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _style(bg: Color, radius := 12, border := Color(1, 1, 1, 0.1)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(1)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _btn(txt: String, cb: Callable, kind := "ghost", size := 18) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Game.f_xb)
	b.add_theme_font_size_override("font_size", size)
	var base: Color
	match kind:
		"main": base = ACC
		"on": base = Color(1, 1, 1, 0.92)
		"link": base = Color(0, 0, 0, 0)
		_: base = Color(1, 1, 1, 0.07)
	var fg := Color(0.06, 0.07, 0.09) if kind == "on" else INK
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c := base
		if st == "hover" and kind != "on":
			c = base.lightened(0.12) if kind == "main" else Color(1, 1, 1, base.a + 0.06)
		if st == "pressed":
			c = base.darkened(0.15)
		var s := _style(c, 10, Color(1, 1, 1, 0.0 if kind == "link" or kind == "main" else 0.1))
		b.add_theme_stylebox_override(st, s)
	b.pressed.connect(cb)
	return b


func _panel(child: Control, alpha := 0.82) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Game.glass(14, alpha)
	p.add_theme_stylebox_override("panel", s)
	p.add_child(child)
	return p


func _kv(k: String, v: String, vcol := INK) -> HBoxContainer:
	var h := HBoxContainer.new()
	var a := _lbl(k, 15, Game.f_b, MUTE)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(_lbl(v, 18, Game.f_xb, vcol))
	return h


func _stepper(name: String, val: String, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var a := _lbl(name, 16, Game.f_b, MUTE)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(_btn("‹", func(): cb.call(-1), "ghost", 22))
	var v := _lbl(val, 20, Game.f_xb)
	v.custom_minimum_size = Vector2(92, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(v)
	h.add_child(_btn("›", func(): cb.call(1), "ghost", 22))
	return h


func _chips(names: Array, sel: int, cb: Callable, size := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	for i in names.size():
		var b := _btn(names[i], cb.bind(i), "on" if i == sel else "ghost", size)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		h.add_child(b)
	return h


func _top(title: String, back := "home") -> void:
	var h := HBoxContainer.new()
	var tl := _lbl(title.to_upper(), 34, Game.f_xb)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	h.add_child(_btn("‹ VOLVER", func(): go(back), "link", 17))
	col.add_child(h)
	var bar := ColorRect.new()
	bar.color = ACC
	bar.custom_minimum_size = Vector2(44, 4)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(bar)


func _space() -> void:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s)


func go(p: String) -> void:
	page = p
	tab = 0
	Game.save()
	render()


func render() -> void:
	for ch in col.get_children():
		ch.queue_free()
	_show_car()
	match page:
		"free": _free()
		"set": _settings()
		"career": _career()
		_: _home()


# ---------- portada ----------
func _home() -> void:
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", _style(ACC, 3, Color(0, 0, 0, 0)))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag.add_child(_lbl("DEL KARTING A LA CIMA", 13, Game.f_xb))
	col.add_child(tag)
	var tt := VBoxContainer.new()
	tt.add_theme_constant_override("separation", -26)
	tt.add_child(_lbl("MOTORSPORT", 66, Game.f_xb))
	tt.add_child(_lbl("DRIVER", 66, Game.f_xb, ACC))
	col.add_child(tt)
	_space()
	col.add_child(_big("TRAYECTORIA", _career_sub(), func(): go("career"), true))
	col.add_child(_big("MODO LIBRE", "Elige circuito, coche y rivales", func(): go("free"), false))
	col.add_child(_big("AJUSTES", "Control, cámara, dificultad, idioma", func(): go("set"), false))
	var f := _lbl("%d circuitos · 5 categorías · %d equipos · versión Godot" % [Game.tracks.size(), _n_teams()], 13, Game.f_b, MUTE)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(f)


func _n_teams() -> int:
	var n := 0
	for k in Game.teams:
		n += (Game.teams[k] as Array).size()
	return n


func _career_sub() -> String:
	if Game.sv == null:
		return "Importa tu partida de la web"
	var s: Dictionary = Game.sv
	return "%s %s · %s · temporada %d · ronda %d" % [s.get("fname", ""), s.get("name", ""), CAT_NAME.get(s.get("cat", "kart"), ""), int(s.get("season", 1)), int(s.get("race", 0)) + 1]


func _big(title: String, sub: String, cb: Callable, primary: bool) -> Button:
	var b := _btn("", cb, "main" if primary else "ghost")
	b.custom_minimum_size = Vector2(0, 74)
	if not primary:
		for st in ["normal", "hover", "pressed"]:
			var s := Game.glass(12, 0.78 if st == "normal" else 0.9)
			b.add_theme_stylebox_override(st, s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 18
	v.offset_right = -18
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_lbl(title, 28, Game.f_xb))
	v.add_child(_lbl(sub, 14, Game.f_b, Color(1, 1, 1, 0.78) if primary else MUTE))
	b.add_child(v)
	var arrow := _lbl("›", 34, Game.f_xb, Color(1, 1, 1, 0.8))
	arrow.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	arrow.position = Vector2(-30, -24)
	b.add_child(arrow)
	return b


# ---------- Modo libre ----------
func _free() -> void:
	_top("Modo libre")
	col.add_child(_chips(["CIRCUITO", "COCHE", "CARRERA"], tab, _on_tab))
	var fr: Dictionary = Game.fr
	match tab:
		0:
			var mv := MapView.new()
			mv.ti = fr.track
			mv.size_flags_vertical = Control.SIZE_EXPAND_FILL
			mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(mv)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 6)
			var tr: Dictionary = Game.tracks[fr.track]
			v.add_child(_stepper("Circuito", "%d / %d" % [fr.track + 1, Game.tracks.size()], _on_track))
			v.add_child(_lbl(String(tr.name).to_upper(), 28, Game.f_xb))
			var L := Game.line(fr.track)
			v.add_child(_kv("Longitud", "%.2f km · %d carriles" % [L.length / 1000.0, L.nl]))
			v.add_child(_kv("Vuelta aproximada con el %s" % Game.cls().name, "%d s" % roundi(Game.est_lap(fr.track, fr.cls))))
			v.add_child(_kv("Desgaste de neumáticos", Game.lvl_name(Game.track_wear(fr.track, fr.cls))))
			col.add_child(_panel(v))
		1:
			_space()
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 8)
			var names: Array = []
			for i in Game.CLASS_ORDER:
				names.append(String(Game.classes[i].name))
			var sel := Game.CLASS_ORDER.find(fr.cls)
			v.add_child(_chips(names, sel, _on_cls, 14))
			var grid := GridContainer.new()
			grid.columns = 6
			grid.add_theme_constant_override("h_separation", 5)
			grid.add_theme_constant_override("v_separation", 5)
			var tl: Array = Game.team_list()
			for i in tl.size():
				grid.add_child(_team_chip(tl[i], i == fr.car, i))
			v.add_child(grid)
			var tm: Dictionary = tl[fr.car]
			var nh := HBoxContainer.new()
			var nl := _lbl(String(tm.name).to_upper(), 26, Game.f_xb)
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nh.add_child(nl)
			nh.add_child(_lbl(tm.tag, 18, Game.f_xb, Color(tm.col).lightened(0.25)))
			v.add_child(nh)
			var stats := HBoxContainer.new()
			stats.add_theme_constant_override("separation", 8)
			var sn := ["Motor", "Aero", "Chasis", "Tracción"]
			for k in 4:
				stats.add_child(_stat(sn[k], int(tm.car[k])))
			v.add_child(stats)
			for d in Game.team_drivers(fr.cls, fr.car):
				var dv: Array = d
				v.add_child(_kv("%s · %d años%s" % [dv[0], int(dv[1]), (" · %d tít." % int(dv[7])) if int(dv[7]) > 0 else ""], str(Game.drv_avg(dv)), GOLD if Game.drv_avg(dv) >= 88 else INK))
			var note := _lbl("Corres con el primer coche del equipo, en lugar de %s." % Game.team_drivers(fr.cls, fr.car)[0][0], 13, Game.f_b, MUTE)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD
			v.add_child(note)
			col.add_child(_panel(v))
		2:
			_space()
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 8)
			v.add_child(_stepper("Distancia", Game.DIST_N[fr.dist] if fr.dist < 2 else "%s · %d v." % [Game.DIST_N[fr.dist], Game.race_laps(fr.dist, fr.track, fr.cls)], func(d: int): _cyc("dist", d)))
			v.add_child(_stepper("Rivales", Game.DIFF_N[fr.diff], func(d: int): _cyc("diff", d)))
			if fr.diff >= 0:
				v.add_child(_stepper("Sales", Game.GRID_N[fr.grid], func(d: int): _cyc("grid", d)))
			v.add_child(_stepper("Clima", Game.WX_N[fr.wx], func(d: int): _cyc("wx", d)))
			col.add_child(_panel(v))
			var n := _lbl("Rodarás solo, sin límite de vueltas." if fr.diff < 0 else ("Sales donde te ponga tu ritmo y el de tu coche." if fr.grid < 0 else "Sales desde esa posición de la parrilla."), 14, Game.f_b, MUTE)
			n.autowrap_mode = TextServer.AUTOWRAP_WORD
			col.add_child(n)
	var go_b := _btn("A LA PARRILLA", func(): Game.start_free(), "main", 24)
	go_b.custom_minimum_size = Vector2(0, 62)
	col.add_child(go_b)


func _cyc(k: String, d: int) -> void:
	var a: Array = Game.CYC[k]
	var i := a.find(Game.fr[k])
	Game.fr[k] = a[posmod(i + d, a.size())]
	render()


func _team_chip(tm: Dictionary, on: bool, i: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = tm.tag
	b.custom_minimum_size = Vector2(0, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", Game.f_xb)
	b.add_theme_font_size_override("font_size", 16)
	var c1 := Color(tm.col)
	var fg := Color.BLACK if c1.get_luminance() > 0.6 else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	for st in ["normal", "hover", "pressed"]:
		var s := _style(c1 if st != "pressed" else c1.darkened(0.2), 8, GOLD if on else Color(tm.c2, 0.9))
		s.set_border_width_all(3 if on else 2)
		if on:
			s.shadow_color = Color(GOLD, 0.5)
			s.shadow_size = 6
		b.add_theme_stylebox_override(st, s)
	b.pressed.connect(_on_team.bind(i))
	return b


func _stat(name: String, v: int) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 2)
	b.add_child(_lbl(name.to_upper(), 12, Game.f_sb, MUTE))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	for k in 3:
		var r := ColorRect.new()
		r.custom_minimum_size = Vector2(0, 6)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.color = ACC if k <= v else Color(1, 1, 1, 0.12)
		h.add_child(r)
	b.add_child(h)
	return b


# ---------- Ajustes ----------
func _settings() -> void:
	_top("Ajustes")
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	for s in SETS:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.add_child(_lbl(String(s[1]).to_upper(), 13, Game.f_sb, MUTE))
		var key: String = s[0]
		box.add_child(_chips(s[2], int(Game.opt[key]), _on_set.bind(key), 15))
		v.add_child(_panel(box, 0.7))
	var n := _lbl(("1 dedo: mantén pulsado para acelerar; al soltar, el coche frena solo." if Game.opt.ctrl == 0 else "Gas + freno: gas a la derecha y freno a la izquierda.") + " Para cambiar de carril, usa los botones de los lados o las flechas.", 14, Game.f_b, MUTE)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(n)
	col.add_child(sc)


# ---------- Trayectoria ----------
func _career() -> void:
	_top("Trayectoria")
	_space()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	if Game.sv != null:
		var s: Dictionary = Game.sv
		var cat: String = s.get("cat", "kart")
		v.add_child(_lbl(("%s %s" % [s.get("fname", ""), s.get("name", "")]).strip_edges().to_upper(), 30, Game.f_xb))
		v.add_child(_kv("Categoría", CAT_NAME.get(cat, cat)))
		v.add_child(_kv("Temporada", "%d · ronda %d" % [int(s.get("season", 1)), int(s.get("race", 0)) + 1]))
		var pts: Array = s.get("pts", [])
		# en la partida de la web tus puntos van los primeros de la tabla
		var mine := int(pts[0]) if pts.size() > 0 else 0
		var best := 0
		for p in pts:
			best = maxi(best, int(p))
		v.add_child(_kv("Puntos", "%d (líder %d)" % [mine, best]))
		v.add_child(_kv("Victorias · podios", "%d · %d" % [int(s.get("wins", 0)), int(s.get("pods", 0))]))
		v.add_child(_kv("Dinero", "%d €" % int(s.get("money", 0))))
		var n := _lbl("Tu partida ya está en Godot. La trayectoria completa (calendario, contratos, mejoras, entrevistas) llega en la próxima fase; mientras, sigue jugándola en la web.", 14, Game.f_b, MUTE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(n)
	else:
		v.add_child(_lbl("IMPORTA TU PARTIDA", 28, Game.f_xb))
		var n := _lbl("En la web: Ajustes › Exportar partida (o el archivo de partida que guardaste). Pega aquí el texto.", 14, Game.f_b, MUTE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(n)
	import_box = TextEdit.new()
	import_box.placeholder_text = "Pega aquí el texto de la partida…"
	import_box.custom_minimum_size = Vector2(0, 90)
	import_box.add_theme_font_size_override("font_size", 13)
	import_box.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0.35), 10))
	v.add_child(import_box)
	import_msg = _lbl("", 14, Game.f_b, GOLD)
	v.add_child(import_msg)
	v.add_child(_btn("IMPORTAR PARTIDA", _on_import, "ghost", 18))
	col.add_child(_panel(v))


# ---------- acciones ----------
func _on_tab(i: int) -> void:
	tab = i
	render()


func _on_track(d: int) -> void:
	Game.fr.track = posmod(Game.fr.track + d, Game.tracks.size())
	render()


func _on_cls(i: int) -> void:
	Game.fr.cls = Game.CLASS_ORDER[i]
	Game.fr.car = mini(Game.fr.car, Game.team_list().size() - 1)
	render()


func _on_team(i: int) -> void:
	Game.fr.car = i
	render()


func _on_set(i: int, key: String) -> void:
	Game.opt[key] = i
	if key == "dist":
		Game.fr.dist = i
	Game.save()
	render()


func _on_import() -> void:
	var e := Game.import_save(import_box.text)
	if e == "":
		render()
	else:
		import_msg.text = e
