class_name Hud
extends CanvasLayer
## Interfaz de carrera, con el mismo estilo que la versión web: cristal oscuro, tipografía Barlow Condensed,
## casilla de posición en rojo, torre de tiempos, semáforo, botones de carril y la zona de acelerar.

signal lane(dir: int)
signal gas_changed(on: bool)
signal cam_pressed
signal restart
signal menu

const ACC := Color("#e10600")
var f_xb: FontFile = load("res://assets/fonts/BarlowCondensed-ExtraBold.ttf")
var f_sb: FontFile = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
var f_b: FontFile = load("res://assets/fonts/Barlow-SemiBold.ttf")

var root: Control
var pos_l: Label
var lap_l: Label
var spd_l: Label
var last_l: Label
var tower: VBoxContainer
var lights_box: HBoxContainer
var lights: Array = []
var intro: VBoxContainer
var intro_name: Label
var intro_sub: Label
var toast_p: PanelContainer
var toast_l: Label
var toast_t := 0.0
var sc_p: PanelContainer
var sc_l: Label
var btn_l: Panel
var btn_r: Panel
var btn_cam: Panel
var btn_trk: Panel
var gas_p: PanelContainer
var gas_l: Label
var res_p: PanelContainer
var res_box: VBoxContainer
var res_btns: HBoxContainer
var pause_p: PanelContainer
var paused := false
var touches := {}


func _glass(radius := 10, alpha := 0.86) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.05, 0.07, alpha)
	s.set_corner_radius_all(radius)
	s.border_color = Color(1, 1, 1, 0.12)
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _label(txt: String, size: int, font: FontFile, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- barra superior: posición, vuelta, velocidad
	var top := HBoxContainer.new()
	top.position = Vector2(8, 8)
	top.add_theme_constant_override("separation", 0)
	root.add_child(top)
	var pp := PanelContainer.new()
	var ps := _glass(10, 1.0)
	ps.bg_color = ACC
	ps.corner_radius_top_right = 0
	ps.corner_radius_bottom_right = 0
	ps.content_margin_left = 12
	ps.content_margin_right = 12
	pp.add_theme_stylebox_override("panel", ps)
	pos_l = _label("P–", 30, f_xb)
	pp.add_child(pos_l)
	top.add_child(pp)
	var info := PanelContainer.new()
	var is_ := _glass(10)
	is_.corner_radius_top_left = 0
	is_.corner_radius_bottom_left = 0
	info.add_theme_stylebox_override("panel", is_)
	var ib := HBoxContainer.new()
	ib.add_theme_constant_override("separation", 14)
	info.add_child(ib)
	for pair in [["VUELTA", "lap"], ["KM/H", "spd"], ["ÚLTIMA", "last"]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		v.add_child(_label(pair[0], 11, f_sb, Color("#8e96a4")))
		var val := _label("–", 21, f_xb)
		v.add_child(val)
		ib.add_child(v)
		match pair[1]:
			"lap": lap_l = val
			"spd": spd_l = val
			"last": last_l = val
	top.add_child(info)

	# --- torre de posiciones
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _glass(12, 0.8))
	tp.position = Vector2(8, 78)
	tower = VBoxContainer.new()
	tower.add_theme_constant_override("separation", 0)
	tp.add_child(tower)
	root.add_child(tp)

	# --- botones a la derecha arriba: cámara y pausa
	btn_cam = _button("CÁMARA", Vector2(-96, 8), Vector2(88, 40), Control.PRESET_TOP_RIGHT)
	btn_trk = _button("II  PAUSA", Vector2(-96, 8), Vector2(88, 40), Control.PRESET_TOP_RIGHT)
	btn_cam.visible = false                 # una sola vista: desde arriba

	# --- semáforo y cartel de salida
	lights_box = HBoxContainer.new()
	lights_box.add_theme_constant_override("separation", 9)
	var lp := PanelContainer.new()
	var ls := _glass(9, 0.96)
	ls.content_margin_left = 13
	ls.content_margin_right = 13
	ls.content_margin_top = 10
	ls.content_margin_bottom = 10
	lp.add_theme_stylebox_override("panel", ls)
	lp.add_child(lights_box)
	for i in 5:
		var c := Panel.new()
		c.custom_minimum_size = Vector2(28, 28)
		lights_box.add_child(c)
		lights.append(c)
	lp.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lp.position = Vector2(-102, 210)
	root.add_child(lp)
	lp.name = "LightsPanel"
	intro = VBoxContainer.new()
	intro.alignment = BoxContainer.ALIGNMENT_CENTER
	intro.set_anchors_preset(Control.PRESET_CENTER)
	intro.add_theme_constant_override("separation", 0)
	var tagp := PanelContainer.new()
	var tgs := _glass(3, 1.0)
	tgs.bg_color = ACC
	tagp.add_theme_stylebox_override("panel", tgs)
	tagp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tagp.add_child(_label("CARRERA", 13, f_xb))
	intro.add_child(tagp)
	var np := PanelContainer.new()
	np.add_theme_stylebox_override("panel", _glass(2, 0.96))
	intro_name = _label("", 30, f_xb)
	np.add_child(intro_name)
	np.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro.add_child(np)
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", _glass(3, 0.9))
	intro_sub = _label("", 14, f_sb, Color("#c9ced8"))
	sp.add_child(intro_sub)
	sp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro.add_child(sp)
	root.add_child(intro)

	# --- aviso
	toast_p = PanelContainer.new()
	toast_p.add_theme_stylebox_override("panel", _glass(5, 0.95))
	toast_l = _label("", 16, f_xb)
	toast_p.add_child(toast_l)
	toast_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_p.position = Vector2(-120, 300)
	toast_p.visible = false
	root.add_child(toast_p)

	# cartel amarillo fijo mientras hay safety car o virtual safety car
	sc_p = PanelContainer.new()
	var sbx := StyleBoxFlat.new()
	sbx.bg_color = Color("#ffd400")
	sbx.set_corner_radius_all(5)
	sbx.content_margin_left = 14
	sbx.content_margin_right = 14
	sbx.content_margin_top = 4
	sbx.content_margin_bottom = 4
	sc_p.add_theme_stylebox_override("panel", sbx)
	sc_l = _label("", 18, f_xb, Color(0.05, 0.05, 0.05))
	sc_p.add_child(sc_l)
	sc_p.visible = false
	root.add_child(sc_p)

	# --- controles abajo: carriles a los lados y aviso de acelerar
	btn_l = _button("‹ CARRIL", Vector2(10, -150), Vector2(112, 60), Control.PRESET_BOTTOM_LEFT)
	btn_r = _button("CARRIL ›", Vector2(-122, -150), Vector2(112, 60), Control.PRESET_BOTTOM_RIGHT)
	gas_p = PanelContainer.new()
	gas_p.add_theme_stylebox_override("panel", _glass(12, 0.86))
	gas_l = _label("MANTÉN PULSADO PARA ACELERAR", 15, f_xb)
	gas_p.add_child(gas_l)
	gas_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	gas_p.position = Vector2(-150, -62)
	gas_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gas_p)

	# --- resultados
	res_p = PanelContainer.new()
	res_p.add_theme_stylebox_override("panel", _glass(14, 0.94))
	res_p.set_anchors_preset(Control.PRESET_CENTER)
	res_p.visible = false
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	res_p.add_child(rv)
	res_box = VBoxContainer.new()
	res_box.add_theme_constant_override("separation", 2)
	rv.add_child(res_box)
	res_btns = HBoxContainer.new()
	res_btns.add_theme_constant_override("separation", 10)
	res_btns.add_child(_menu_btn("REPETIR", func(): restart.emit(), false))
	res_btns.add_child(_menu_btn("MENÚ", func(): menu.emit(), true))
	rv.add_child(res_btns)
	root.add_child(res_p)

	# --- pausa
	pause_p = PanelContainer.new()
	pause_p.add_theme_stylebox_override("panel", _glass(16, 0.95))
	pause_p.visible = false
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	pause_p.add_child(pv)
	var pt := _label("PAUSA", 34, f_xb)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(pt)
	pv.add_child(_menu_btn("SEGUIR", func(): set_paused(false), true))
	pv.add_child(_menu_btn("REINICIAR CARRERA", func(): restart.emit(), false))
	pv.add_child(_menu_btn("SALIR AL MENÚ", func(): menu.emit(), false))
	root.add_child(pause_p)


func _menu_btn(txt: String, cb: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(200, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", f_xb)
	b.add_theme_font_size_override("font_size", 20)
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := _glass(10, 1.0)
		s.bg_color = ACC if primary else Color(1, 1, 1, 0.08 if st == "normal" else 0.16)
		if primary and st == "pressed":
			s.bg_color = ACC.darkened(0.2)
		b.add_theme_stylebox_override(st, s)
	b.pressed.connect(cb)
	return b


func set_paused(on: bool) -> void:
	paused = on
	pause_p.visible = on
	touches.clear()
	gas_changed.emit(false)


func _button(txt: String, pos: Vector2, size: Vector2, preset: int) -> Panel:
	var p := Panel.new()
	var s := _glass(12, 0.9)
	s.border_color = Color(1, 1, 1, 0.18)
	s.shadow_size = 10
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(preset)
	p.position = pos
	p.size = size
	p.custom_minimum_size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(txt, 16, f_xb)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	root.add_child(p)
	return p


func _layout() -> void:
	# las anclas de los nodos creados por código se recolocan a mano según el tamaño de pantalla
	var vs := root.get_viewport_rect().size
	btn_cam.position = Vector2(vs.x - 96, 8)
	btn_trk.position = Vector2(vs.x - 96, 8)
	btn_l.position = Vector2(10, vs.y - 150)
	btn_r.position = Vector2(vs.x - 122, vs.y - 150)
	gas_p.position = Vector2((vs.x - gas_p.size.x) * 0.5, vs.y - 64)
	var lp: Control = root.get_node("LightsPanel")
	lp.position = Vector2((vs.x - lp.size.x) * 0.5, vs.y * 0.24)
	intro.position = Vector2((vs.x - intro.size.x) * 0.5, vs.y * 0.36)
	toast_p.position = Vector2((vs.x - toast_p.size.x) * 0.5, vs.y * 0.33)
	sc_p.position = Vector2((vs.x - sc_p.size.x) * 0.5, vs.y * 0.27)
	res_p.position = (vs - res_p.size) * 0.5
	pause_p.position = (vs - pause_p.size) * 0.5


# --- entrada: varios dedos a la vez (acelerar con uno y cambiar de carril con otro)
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e
		if paused or res_p.visible:
			return
		if t.pressed:
			var hit := ""
			for pair in [[btn_l, "l"], [btn_r, "r"], [btn_trk, "trk"]]:
				var p: Control = pair[0]
				if p.visible and p.get_global_rect().grow(6).has_point(t.position):
					hit = pair[1]
			match hit:
				"l": lane.emit(-1)
				"r": lane.emit(1)
				"cam": cam_pressed.emit()
				"trk": set_paused(true)
				_: touches[t.index] = true
		else:
			touches.erase(t.index)
		gas_changed.emit(not touches.is_empty())
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT, KEY_A: lane.emit(-1)
			KEY_RIGHT, KEY_D: lane.emit(1)
			KEY_R: restart.emit()
			KEY_ESCAPE, KEY_P: set_paused(not paused)


func _process(dt: float) -> void:
	_layout()
	if toast_t > 0.0:
		toast_t -= dt
		if toast_t <= 0.0:
			toast_p.visible = false


func toast(msg: String, d := 1.6) -> void:
	toast_l.text = msg.to_upper()
	toast_p.visible = true
	toast_t = d


func set_sc(txt: String) -> void:
	sc_p.visible = txt != ""
	if txt != "" and sc_l.text != txt:
		sc_l.text = txt
		sc_p.reset_size()


func show_intro(name: String, sub: String, on: bool) -> void:
	intro.visible = on
	intro_name.text = name.to_upper()
	intro_sub.text = sub.to_upper()


func set_lights(n_on: int, visible_: bool) -> void:
	root.get_node("LightsPanel").visible = visible_
	for i in 5:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(14)
		s.bg_color = Color("#ff2a1a") if i < n_on else Color("#2a0a07")
		if i < n_on:
			s.shadow_color = Color(1, 0.16, 0.1, 0.75)
			s.shadow_size = 10
		s.border_color = Color(0, 0, 0)
		s.set_border_width_all(2)
		lights[i].add_theme_stylebox_override("panel", s)


func fmt(t: float) -> String:
	if t <= 0.0:
		return "–"
	if t >= 60.0:
		return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]
	return "%.2f" % t


func update(race: Race) -> void:
	var ord := race.order()
	var me: Race.Car = race.me
	var pos := ord.find(me) + 1
	pos_l.text = "P%d/%d" % [pos, ord.size()]
	lap_l.text = str(maxi(1, me.lap + 1)) if race.solo else "%d/%d" % [clampi(me.lap + 1, 1, race.laps), race.laps]
	spd_l.text = str(int(round(me.v / race.VMAX * float(race.cls.vmax))))
	last_l.text = fmt(me.last)
	gas_l.text = "SOLTANDO" if (race.gas == false and race.phase == "race" and me.v > 0.0) else "MANTÉN PULSADO PARA ACELERAR"
	gas_p.visible = race.phase != "done"
	# torre: siete filas alrededor de tu posición
	for ch in tower.get_children():
		ch.queue_free()
	var a := clampi(pos - 4, 0, maxi(0, ord.size() - 7))
	var L := race.track.length
	var lead: Race.Car = ord[0]
	for i in range(a, mini(a + 7, ord.size())):
		var c: Race.Car = ord[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var bar := ColorRect.new()
		bar.color = c.color
		bar.custom_minimum_size = Vector2(4, 20)
		row.add_child(bar)
		var col := Color("#ffd400") if c.is_me else Color.WHITE
		var n_l := _label(str(i + 1), 17, f_xb, col)
		n_l.custom_minimum_size = Vector2(22, 0)
		n_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(n_l)
		var t_l := _label(c.tag, 17, f_xb, col)
		t_l.custom_minimum_size = Vector2(42, 0)
		row.add_child(t_l)
		var gap := "LÍDER" if i == 0 else "+%.1f" % ((lead.total(L) - c.total(L)) / maxf(lead.v, race.VMAX * 0.6))
		if c.state == "off":
			gap = "FUERA"
		elif c.state == "out":
			gap = "ABAND."
		var g_l := _label(gap, 15, f_sb, Color("#c9ced8") if not c.is_me else col)
		g_l.custom_minimum_size = Vector2(52, 0)
		g_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(g_l)
		tower.add_child(row)


func show_results(ord: Array, me: Race.Car) -> void:
	for ch in res_box.get_children():
		ch.queue_free()
	var pos := ord.find(me) + 1
	res_box.add_child(_label("BANDERA A CUADROS", 14, f_sb, Color("#8e96a4")))
	res_box.add_child(_label("TERMINAS P%d" % pos, 34, f_xb, Color("#ffd400") if pos <= 3 else Color.WHITE))
	for i in mini(10, ord.size()):
		var c: Race.Car = ord[i]
		var l := _label("%2d   %s   %s" % [i + 1, c.name, fmt(c.best)], 17, f_b, Color("#ffd400") if c.is_me else Color.WHITE)
		res_box.add_child(l)
	res_p.visible = true
	touches.clear()
