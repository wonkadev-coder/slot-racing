class_name Hud
extends CanvasLayer
## Interfaz de carrera, portada de la web (hud, toast, evb, radio, decUI, applyCtrl, hold, lane…): barra superior con
## posición, vuelta y clima; panel de agarre, neumático y coche; diferencias con el de delante y el de detrás, gasolina;
## torre de posiciones, radio del ingeniero con decisiones, semáforo, avisos, rótulos, delta del safety car, sectores,
## guía de carriles y botones BOXES, MAPA, DRS/PUSH, GAS y FRENO. También la pantalla de resultados del modo libre.

signal restart
signal menu
signal mute_changed(on: bool)

const ACC := Color("#e10600")
const MUTE := Color("#8e96a4")
const K := 1.3                  # la web está pensada para ~400 px de ancho; aquí la base son 540
const LSTEP := 44.0             # píxeles de deslizamiento que piden un carril (34 px en la web)

static var f_xb: FontFile = load("res://assets/fonts/BarlowCondensed-ExtraBold.ttf")
static var f_sb: FontFile = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
static var f_b: FontFile = load("res://assets/fonts/Barlow-SemiBold.ttf")

var race: Race
var root: Control
var paused := false
var muted := false
var hudN := 0
var lastPos := 0
var flashT := 0.0
var flashUp := true
# piezas
var top: PanelContainer
var pos_p: PanelContainer
var pos_l: Label
var hv := {}                    # etiquetas por nombre (hLap, hL3, hLast…)
var dash: VBoxContainer
var cells := {}                 # agarre / neumático / coche: {box, name, val, bar, chip}
var rows := {}                  # xGa / xGb / xFu
var tower_p: PanelContainer
var tower_rows: Array = []
var tower_foot: Label
var lights_p: PanelContainer
var lights: Array = []
var intro: VBoxContainer
var intro_tag: Label
var intro_name: Label
var intro_sub: Label
var toast_p: PanelContainer
var toast_bar: ColorRect
var toast_l: Label
var toast_t := 0.0
var evb_p: PanelContainer
var evb_a: Label
var evb_ap: PanelContainer
var evb_b: Label
var evb_t := 0.0
var sc_p: PanelContainer
var sc_l: Label
var dlt_p: PanelContainer
var dlt_l: Label
var dlt_s: Label
var dlt_bar: Control
var dlt_mark: ColorRect
var radio_p: PanelContainer
var radio_h: Label
var radio_l: Label
var radio_btns: HBoxContainer
var rd_a: Button
var rd_b: Button
var rd_bar: ColorRect
var pill_p: PanelContainer
var pill_l: Label
var lg_p: PanelContainer
var lg_cells: Array = []
var zone_p: PanelContainer
var zone_l: Label
var secs_box: HBoxContainer
var secs: Array = []
var sec_d: Label
var out_p: PanelContainer
var out_w: Label
var out_k: Button
var b_box: Panel
var b_map: Panel
var b_sp: Panel
var b_brk: Panel
var b_gas: Panel
var b_mute: Panel
var b_quit: Panel
var res_p: PanelContainer
var pause_p: PanelContainer
# medidor de rendimiento (PF de la web, ajuste «Medidor»)
var perf_p: PanelContainer
var perf_l: Label
var PF := {"n": 0, "t": 0.0, "w": 0.0, "a": 0.0, "b": 0.0, "c": 0.0, "j": 0}
var hud_ms := 0.0               # lo que ha tardado el HUD en el último fotograma
# entrada
var held := {}                  # dedo → x de referencia (1 dedo)
var gas_id := -1
var gas_x := 0.0
var brk_id := -1
var sp_id := -1


# ---------- estilo ----------
static func glass(radius := 10, alpha := 0.9, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.07, 0.09, alpha)
	s.set_corner_radius_all(radius)
	s.border_color = Color(1, 1, 1, 0.1)
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.32)
	s.shadow_size = 6
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


static func flat(col: Color, radius := 6, padx := 8, pady := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.content_margin_left = padx
	s.content_margin_right = padx
	s.content_margin_top = pady
	s.content_margin_bottom = pady
	return s


static func lab(txt: String, size: int, font: FontFile = null, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font if font else f_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func btn(txt: String, cb: Callable, primary := true, size := 20) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(120, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", f_xb)
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := flat(ACC if primary else Color("#20242d"), 10, 12, 8)
		if st == "pressed":
			s.bg_color = s.bg_color.darkened(0.2)
		if st == "disabled":
			s.bg_color = Color(s.bg_color, 0.35)
		b.add_theme_stylebox_override(st, s)
	b.pressed.connect(cb)
	return b


static func col_of(l: Label, c: Color) -> void:
	l.add_theme_color_override("font_color", c)


static func panel(style: StyleBox, child: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if child:
		p.add_child(child)
	return p


func _cb(txt: String, size: Vector2, fs := 17) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _cb_style(Color(0.1, 0.12, 0.16, 0.92), Color(1, 1, 1, 0.18)))
	p.size = size
	p.custom_minimum_size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := lab(txt, fs, f_xb)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.name = "L"
	p.add_child(l)
	root.add_child(p)
	return p


func _cb_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := flat(bg, 14)
	s.border_color = border
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 8
	return s


func _cb_set(p: Panel, txt: String, bg: Color, border := Color(1, 1, 1, 0.18)) -> void:
	var l: Label = p.get_node("L")
	if l.text != txt:
		l.text = txt
	if p.get_meta("bg", Color.BLACK) != bg:
		p.set_meta("bg", bg)
		p.add_theme_stylebox_override("panel", _cb_style(bg, border))


# ---------- construcción ----------
func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- barra superior (#hud): posición, vuelta, pista/última, agua/mejor
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 0)
	top = panel(glass(14, 0.9, 0), tb)
	root.add_child(top)
	pos_l = lab("–", 32, f_xb)
	pos_p = panel(flat(ACC, 12, 14, 6), pos_l)
	tb.add_child(pos_p)
	for q in [["Vuelta", "hLap", ""], ["Última", "hLast", "hL3"], ["Mejor", "hBest", "hL4"]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -5)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var mc := MarginContainer.new()
		mc.add_theme_constant_override("margin_left", 10)
		mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mc.add_child(v)
		var t := lab(str(q[0]).to_upper(), 12, f_sb, MUTE)
		v.add_child(t)
		var val := lab("–", 22, f_xb)
		v.add_child(val)
		tb.add_child(mc)
		hv[q[1]] = val
		if q[2] != "":
			hv[q[2]] = t

	# --- panel (#dash): agarre, neumático, coche; diferencias y gasolina
	dash = VBoxContainer.new()
	dash.add_theme_constant_override("separation", 5)
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dash)
	var d1 := HBoxContainer.new()
	d1.add_theme_constant_override("separation", 6)
	dash.add_child(d1)
	for q in [["grip", "Agarre"], ["ty", "Neumático"], ["car", "Coche"]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		var chip := lab("", 12, f_xb)
		chip.visible = false
		h.add_child(chip)
		var nm := lab(str(q[1]).to_upper(), 12, f_sb, MUTE)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		h.add_child(nm)
		var val := lab("–", 20, f_xb)
		h.add_child(val)
		v.add_child(h)
		var back := ColorRect.new()
		back.color = Color(1, 1, 1, 0.1)
		back.custom_minimum_size = Vector2(0, 6)
		var bar := ColorRect.new()
		bar.size = Vector2(0, 6)
		back.add_child(bar)
		v.add_child(back)
		var p := panel(glass(11, 0.92, 9), v)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d1.add_child(p)
		cells[q[0]] = {"box": p, "name": nm, "val": val, "bar": bar, "back": back, "chip": chip}
	var d2 := HBoxContainer.new()
	d2.add_theme_constant_override("separation", 6)
	dash.add_child(d2)
	for q in [["xGa", "▲", Color("#3ad16b")], ["xGb", "▼", Color("#ff8a5c")], ["xFu", "GAS", MUTE]]:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 5)
		h.add_child(lab(q[0 + 1], 13, f_sb, q[2]))
		var g := lab("–", 18, f_xb)
		h.add_child(g)
		var tg := lab("", 18, f_xb)
		h.add_child(tg)
		var ch := lab("", 12, f_xb)
		h.add_child(ch)
		var sm := lab("", 13, f_sb, MUTE)
		h.add_child(sm)
		var p := panel(glass(11, 0.92, 8), h)
		if q[0] != "xFu":
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d2.add_child(p)
		rows[q[0]] = {"box": p, "gap": g, "tag": tg, "chip": ch, "small": sm}

	# --- torre de posiciones
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tower_p = panel(glass(10, 0.8, 7), tv)
	root.add_child(tower_p)
	for i in 7:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		var n_l := lab("", 16, f_sb, Color("#99aaaa"))
		n_l.custom_minimum_size = Vector2(20, 0)
		n_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(5, 16)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var t_l := lab("", 16, f_xb)
		t_l.custom_minimum_size = Vector2(40, 0)
		var c_l := lab("", 12, f_xb)
		c_l.custom_minimum_size = Vector2(12, 0)
		var s_l := lab("", 11, f_sb, MUTE)
		s_l.custom_minimum_size = Vector2(8, 0)
		var g_l := lab("", 15, f_sb, Color("#ccdddd"))
		g_l.custom_minimum_size = Vector2(50, 0)
		g_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for x in [n_l, bar, t_l, c_l, s_l, g_l]:
			h.add_child(x)
		var rp := panel(flat(Color(0, 0, 0, 0), 4, 2, 0), h)
		tv.add_child(rp)
		tower_rows.append({"p": rp, "n": n_l, "bar": bar, "tag": t_l, "chip": c_l, "st": s_l, "gap": g_l})
	tower_foot = lab("", 13, f_sb, MUTE)
	tv.add_child(tower_foot)

	# --- semáforo y cartel de salida
	var lb := HBoxContainer.new()
	lb.add_theme_constant_override("separation", 10)
	lights_p = panel(glass(9, 0.97, 14), lb)
	for i in 5:
		var c := Panel.new()
		c.custom_minimum_size = Vector2(32, 32)
		lb.add_child(c)
		lights.append(c)
	root.add_child(lights_p)
	_lights(0)
	intro = VBoxContainer.new()
	intro.add_theme_constant_override("separation", 0)
	intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_tag = lab("CARRERA", 14, f_xb)
	var tp := panel(flat(ACC, 3, 14, 4), intro_tag)
	tp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro.add_child(tp)
	intro_name = lab("", 34, f_xb)
	var np := panel(flat(Color(0.07, 0.08, 0.1, 0.96), 2, 22, 10), intro_name)
	np.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro.add_child(np)
	intro_sub = lab("", 16, f_sb, Color("#c9ced8"))
	var sp := panel(flat(Color(0.04, 0.05, 0.06, 0.92), 3, 16, 6), intro_sub)
	sp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro.add_child(sp)
	intro.visible = false
	root.add_child(intro)

	# --- cartel de neutralización y delta
	sc_l = lab("", 16, f_xb, Color(0.07, 0.07, 0.07))
	sc_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_p = panel(flat(Color("#ffcc00"), 6, 10, 5), sc_l)
	sc_p.visible = false
	root.add_child(sc_p)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 0)
	dv.add_child(_centered(lab("DELTA", 13, f_xb)))
	dlt_l = lab("+0.00", 32, f_xb)
	dv.add_child(_centered(dlt_l))
	dlt_bar = ColorRect.new()
	(dlt_bar as ColorRect).color = Color(1, 1, 1, 0.18)
	dlt_bar.custom_minimum_size = Vector2(150, 5)
	dlt_mark = ColorRect.new()
	dlt_mark.size = Vector2(6, 11)
	dlt_mark.position.y = -3
	dlt_bar.add_child(dlt_mark)
	dv.add_child(dlt_bar)
	dlt_s = lab("BIEN", 13, f_xb)
	dv.add_child(_centered(dlt_s))
	dlt_p = panel(glass(8, 0.92, 12), dv)
	dlt_p.visible = false
	root.add_child(dlt_p)

	# --- radio del ingeniero (y decisiones)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 3)
	radio_h = lab("INGENIERO", 13, f_xb, Color("#2fd16b"))
	rv.add_child(radio_h)
	radio_l = lab("", 18, f_b)
	radio_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	radio_l.custom_minimum_size = Vector2(400, 0)
	rv.add_child(radio_l)
	radio_btns = HBoxContainer.new()
	radio_btns.add_theme_constant_override("separation", 10)
	rd_a = btn("", func(): if race: race.answer(0), true, 18)
	rd_b = btn("", func(): if race: race.answer(1), false, 18)
	radio_btns.add_child(rd_a)
	radio_btns.add_child(rd_b)
	rv.add_child(radio_btns)
	rd_bar = ColorRect.new()
	rd_bar.color = Color("#ffd400")
	rd_bar.custom_minimum_size = Vector2(0, 4)
	rd_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rv.add_child(rd_bar)
	var rs := glass(10, 0.95, 14)
	rs.border_width_left = 5
	rs.border_color = Color("#2fd16b")
	radio_p = panel(rs, rv)
	radio_p.visible = false
	root.add_child(radio_p)

	# --- aviso (toast) y rótulo de retransmisión (evb)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 0)
	toast_bar = ColorRect.new()
	toast_bar.custom_minimum_size = Vector2(8, 0)
	th.add_child(toast_bar)
	toast_l = lab("", 18, f_xb)
	var tm := MarginContainer.new()
	for sd in ["left", "right"]:
		tm.add_theme_constant_override("margin_" + sd, 14)
	tm.add_theme_constant_override("margin_top", 8)
	tm.add_theme_constant_override("margin_bottom", 7)
	tm.add_child(toast_l)
	th.add_child(tm)
	toast_p = panel(flat(Color(0.07, 0.08, 0.1, 0.96), 5, 0, 0), th)
	toast_p.visible = false
	root.add_child(toast_p)
	var eh := HBoxContainer.new()
	eh.add_theme_constant_override("separation", 0)
	evb_a = lab("", 16, f_xb, Color("#0c0d10"))
	evb_ap = panel(flat(Color("#e9ecf1"), 0, 12, 9), evb_a)
	eh.add_child(evb_ap)
	evb_b = lab("", 19, f_xb)
	evb_b.clip_text = true
	evb_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var em := MarginContainer.new()
	em.add_theme_constant_override("margin_left", 12)
	em.add_theme_constant_override("margin_right", 12)
	em.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	em.add_child(evb_b)
	eh.add_child(em)
	evb_p = panel(flat(Color(0.07, 0.08, 0.1, 0.96), 5, 0, 0), eh)
	evb_p.visible = false
	root.add_child(evb_p)

	# --- abajo: aviso de acelerar, guía de carriles, zona, sectores
	pill_l = lab("", 16, f_xb)
	pill_p = panel(glass(12, 0.9, 18), pill_l)
	root.add_child(pill_p)
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 0)
	lg_p = panel(glass(9, 0.86, 0), lh)
	root.add_child(lg_p)
	zone_l = lab("", 15, f_xb, Color("#cfe0ff"))
	zone_p = panel(flat(Color(0.08, 0.12, 0.2, 0.8), 8, 13, 6), zone_l)
	zone_p.visible = false
	root.add_child(zone_p)
	secs_box = HBoxContainer.new()
	secs_box.add_theme_constant_override("separation", 6)
	secs_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var l := lab("S%d" % (i + 1), 17, f_xb, MUTE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(86, 0)
		var p := panel(flat(Color(0.08, 0.09, 0.13, 0.82), 5, 6, 6), l)
		secs_box.add_child(p)
		secs.append([p, l])
	sec_d = lab("", 20, f_xb)
	var sdp := panel(flat(Color("#0e1014"), 5, 9, 4), sec_d)
	sdp.modulate.a = 0.0
	secs_box.add_child(sdp)
	secs_box.visible = false
	root.add_child(secs_box)

	# --- botones
	b_box = _cb("BOXES", Vector2(136, 56))
	b_map = _cb("MAPA NORMAL", Vector2(136, 56))
	b_sp = _cb("DRS", Vector2(136, 72), 19)
	b_brk = _cb("FRENO", Vector2(146, 146), 23)
	b_gas = _cb("GAS", Vector2(146, 146), 23)
	b_mute = _cb("SON", Vector2(46, 56), 13)
	b_quit = _cb("✕", Vector2(46, 56), 20)

	# --- cartel de abandono
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 6)
	ov.add_child(_centered(lab("HAS ABANDONADO", 30, f_xb, Color("#ff6b60"))))
	out_w = lab("", 20, f_b)
	ov.add_child(_centered(out_w))
	ov.add_child(_centered(lab(Game.T("La carrera sigue sin ti a cámara rápida."), 16, f_b, MUTE)))
	out_k = btn(Game.T("Ver resultado").to_upper(), func():
		if race:
			race.skip = true
		out_k.text = Game.T("Calculando…").to_upper(), true, 19)
	ov.add_child(out_k)
	var os_ := glass(14, 0.95, 22)
	os_.border_color = Color("#ff4a3d")
	os_.set_border_width_all(2)
	out_p = panel(os_, ov)
	out_p.mouse_filter = Control.MOUSE_FILTER_STOP
	out_p.visible = false
	root.add_child(out_p)

	# --- medidor: una línea abajo en el centro, letra de ancho fijo
	perf_l = Label.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["monospace", "Menlo", "Consolas", "Courier New"])
	mono.font_weight = 600
	perf_l.add_theme_font_override("font", mono)
	perf_l.add_theme_font_size_override("font_size", 13)
	perf_l.add_theme_color_override("font_color", Color.WHITE)
	perf_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perf_p = panel(flat(Color(0, 0, 0, 0.72), 6, 8, 3), perf_l)
	perf_p.visible = false
	root.add_child(perf_p)

	# --- resultados y pausa
	res_p = panel(flat(Color(0.055, 0.063, 0.078, 0.97), 0, 16, 14))
	res_p.mouse_filter = Control.MOUSE_FILTER_STOP
	res_p.visible = false
	root.add_child(res_p)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	pv.add_child(_centered(lab("PAUSA", 36, f_xb)))
	pv.add_child(btn("SEGUIR", func(): set_paused(false), true))
	pv.add_child(btn("REINICIAR", func(): restart.emit(), false))
	pv.add_child(btn("SALIR AL MENÚ", func(): menu.emit(), false))
	pause_p = panel(glass(16, 0.97, 22), pv)
	pause_p.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_p.custom_minimum_size = Vector2(300, 0)
	pause_p.visible = false
	root.add_child(pause_p)


func _centered(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## applyCtrl de la web: reparte los controles según el modo («1 dedo» o «Gas + freno») y los carriles del circuito
func applyCtrl() -> void:
	if race == null:
		return
	for c in lg_cells:
		c[0].queue_free()
	lg_cells.clear()
	var nl := race.NL
	var names: Array = ["IZQ", "DCHA"] if nl == 2 else (["IZQ", "CENTRO", "DCHA"] if nl == 3 else ["1", "2", "3", "4"])
	var lh: HBoxContainer = lg_p.get_child(0)
	for i in nl:
		var l := lab(Game.T(names[i]), 15, f_xb, Color(1, 1, 1, 0.65))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var s := flat(Color(0, 0, 0, 0), 0, 4, 6)
		s.border_width_bottom = 4
		s.border_color = Color(0, 0, 0, 0)
		var p := panel(s, l)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lh.add_child(p)
		lg_cells.append([p, l, s])
	race.input.gas = false
	race.input.brk = false
	held.clear()
	gas_id = -1
	brk_id = -1
	if race.me != null:
		race.me.tgt = -1


## pfAdd de la web: cada segundo enseña fotogramas por segundo, el peor fotograma, el % de fotogramas lentos (más de 21 ms),
## los milisegundos medios de simulación, dibujo e interfaz, la escala de píxeles y la resolución real
func pfAdd(dt: float, sim_ms: float, dib_ms: float, h_ms: float) -> void:
	PF.n += 1
	PF.t += dt
	PF.w = maxf(PF.w, dt)
	PF.a += sim_ms
	PF.b += dib_ms
	PF.c += h_ms
	if dt > 0.021:
		PF.j += 1
	if PF.t < 1.0:
		return
	var nn: int = PF.n
	var win := get_window()
	var px := Vector2(win.size)
	var dpr: float = px.x / maxf(1.0, root.get_viewport_rect().size.x)
	perf_l.text = "%d fps · peor %d ms · lentos %d%% · sim %.1f · dib %.1f · hud %.1f · x%.2f · %d×%d" % [int(round(nn / PF.t)), int(round(PF.w * 1000.0)),
		int(round(float(PF.j) / nn * 100.0)), PF.a / nn, PF.b / nn, PF.c / nn, dpr, int(px.x), int(px.y)]
	perf_p.visible = true
	# la línea entera tiene que caber en el ancho de la pantalla: letra más pequeña si hace falta
	var fs := 13
	var vw: float = root.get_viewport_rect().size.x
	while fs > 7 and perf_l.get_theme_font("font").get_string_size(perf_l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > vw - 24.0:
		fs -= 1
	perf_l.add_theme_font_size_override("font_size", fs)
	perf_p.reset_size()
	PF = {"n": 0, "t": 0.0, "w": 0.0, "a": 0.0, "b": 0.0, "c": 0.0, "j": 0}


func set_paused(on: bool) -> void:
	paused = on
	pause_p.visible = on
	held.clear()
	gas_id = -1
	brk_id = -1
	if race:
		race.input.gas = false
		race.input.brk = false


# ---------- colocación ----------
func _layout() -> void:
	var vs := root.get_viewport_rect().size
	var bar := race != null and race.o_ctrl == 1
	top.position = Vector2(8, 8)
	top.size = Vector2(vs.x - 8 - 112, 58)
	b_quit.position = Vector2(vs.x - 54, 8)
	b_mute.position = Vector2(vs.x - 104, 8)
	dash.position = Vector2(8, 74)
	dash.size.x = vs.x - 16
	tower_p.position = Vector2(8, 74 + dash.size.y + 8)
	sc_p.size.x = maxf(110.0, vs.x - 2.0 * (tower_p.size.x + 20.0))
	sc_p.position = Vector2((vs.x - sc_p.size.x) * 0.5, 74 + dash.size.y + 8)
	dlt_p.position = Vector2((vs.x - dlt_p.size.x) * 0.5, sc_p.position.y + 48)
	lights_p.position = Vector2((vs.x - lights_p.size.x) * 0.5, 338)
	radio_p.position = Vector2((vs.x - radio_p.size.x) * 0.5, 375)
	toast_p.position = Vector2((vs.x - toast_p.size.x) * 0.5, 375 + (radio_p.size.y + 10 if radio_p.visible else 88.0))
	intro.position = Vector2((vs.x - intro.size.x) * 0.5, vs.y * 0.52)
	out_p.position = Vector2((vs.x - out_p.size.x) * 0.5, 195)
	var lgw := 220.0
	if bar:
		b_brk.position = Vector2(10, vs.y - 166)
		b_gas.size.x = vs.x - 172.0 - 10.0
		b_gas.position = Vector2(172, vs.y - 166)
		lg_p.size = Vector2(b_gas.size.x, 40)
		lg_p.position = Vector2(172, vs.y - 166 - 46)
	else:
		lg_p.size = Vector2(lgw, 40)
		lg_p.position = Vector2((vs.x - lgw) * 0.5, vs.y - 124)
	pill_p.position = Vector2((vs.x - pill_p.size.x) * 0.5, vs.y - 22 - pill_p.size.y)
	var by := vs.y - (190.0 if bar else 24.0)
	b_sp.position = Vector2(10, by - 72 - 110)
	b_map.position = Vector2(10, b_sp.position.y - 64)
	b_box.position = Vector2(10, b_map.position.y - 64)
	evb_p.size.x = vs.x - 160 - 12
	evb_p.position = Vector2(160, lg_p.position.y - 70)
	zone_p.position = Vector2((vs.x - zone_p.size.x) * 0.5, 336)
	secs_box.position = Vector2((vs.x - secs_box.size.x) * 0.5, lg_p.position.y - 50)
	perf_p.position = Vector2((vs.x - perf_p.size.x) * 0.5, vs.y - 3.0 - perf_p.size.y)
	res_p.position = Vector2.ZERO
	res_p.size = vs
	pause_p.position = (vs - pause_p.size) * 0.5


# ---------- entrada (pad, hold, teclado) ----------
func _hit(p: Control, at: Vector2) -> bool:
	return p.visible and p.get_global_rect().grow(4).has_point(at)


func _swipe(x0: float, x: float) -> float:
	var d := x - x0
	if absf(d) < LSTEP:
		return x0
	var s := signf(d)
	race.lane(int(s))
	return x0 + s * LSTEP


func _input(e: InputEvent) -> void:
	if race == null:
		return
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e
		if paused or res_p.visible:
			return
		if t.pressed:
			if _hit(b_quit, t.position):
				set_paused(true)
			elif _hit(b_mute, t.position):
				muted = not muted
				mute_changed.emit(muted)
			elif out_p.visible and out_p.get_global_rect().has_point(t.position):
				pass
			elif radio_btns.visible and radio_p.visible and radio_p.get_global_rect().has_point(t.position):
				pass
			elif _hit(b_box, t.position):
				race.press_box()
			elif _hit(b_map, t.position):
				race.press_map()
			elif _hit(b_sp, t.position):
				sp_id = t.index
				race.press_sp(true)
			elif race.o_ctrl == 1:
				if _hit(b_gas, t.position):
					gas_id = t.index
					gas_x = t.position.x
					race.input.gas = true
				elif _hit(b_brk, t.position):
					brk_id = t.index
					race.input.brk = true
			elif held.is_empty():
				held[t.index] = t.position.x
				race.input.gas = true
		else:
			if t.index == sp_id:
				sp_id = -1
				race.press_sp(false)
			if t.index == gas_id:
				gas_id = -1
				race.input.gas = false
			if t.index == brk_id:
				brk_id = -1
				race.input.brk = false
			if held.has(t.index):
				held.erase(t.index)
				if race.o_ctrl == 0 and held.is_empty():
					race.input.gas = false
	elif e is InputEventScreenDrag:
		var d: InputEventScreenDrag = e
		if race.o_ctrl == 0 and held.has(d.index):
			held[d.index] = _swipe(held[d.index], d.position.x)
		elif d.index == gas_id:
			gas_x = _swipe(gas_x, d.position.x)
	elif e is InputEventKey and not e.echo:
		var k: int = e.keycode
		var m := race.o_ctrl
		if e.pressed:
			match k:
				KEY_M: race.press_map()
				KEY_B: race.press_box()
				KEY_D, KEY_SHIFT: race.press_sp(true)
				KEY_LEFT: race.lane(-1)
				KEY_RIGHT: race.lane(1)
				KEY_SPACE, KEY_UP: race.input.gas = true
				KEY_DOWN:
					if m == 1:
						race.input.brk = true
				KEY_1: race.answer(0)
				KEY_2: race.answer(1)
				KEY_ESCAPE, KEY_P: set_paused(not paused)
		else:
			match k:
				KEY_D, KEY_SHIFT: race.press_sp(false)
				KEY_SPACE, KEY_UP: race.input.gas = false
				KEY_DOWN: race.input.brk = false


# ---------- avisos ----------
func toast(m: String, d := 1.4) -> void:
	var low := m.to_lower()
	var cls := ""
	if m.contains("VERDE"):
		cls = "g"
	elif _has(low, ["safety", "virtual", "delta", "amarilla"]):
		cls = "y"
	elif _has(low, ["sanción", "aviso", "toque", "aceite", "restos", "pinchazo", "acabado", "abandona"]):
		cls = "r"
	elif _has(low, ["box", "neumático", "limitador", "parada"]):
		cls = "o"
	toast_bar.color = {"": Color("#e9ecf1"), "y": Color("#ffd400"), "g": Color("#1fd35f"), "r": Color("#ff3b30"), "o": Color("#ff9d1c")}[cls]
	col_of(toast_l, {"": Color.WHITE, "y": Color("#ffe98a"), "g": Color("#a9f5c4"), "r": Color("#ffc0ba"), "o": Color.WHITE}[cls])
	toast_l.text = Game.T(m).to_upper()
	toast_p.visible = true
	toast_p.reset_size()
	toast_t = d


static func _has(s: String, words: Array) -> bool:
	for w in words:
		if s.contains(w):
			return true
	return false


## rótulo de retransmisión: vuelta rápida, última vuelta, bandera a cuadros
func evb(k: String, a: String, b: String, d := 3.2) -> void:
	evb_a.text = Game.T(a)
	evb_b.text = Game.T(b)
	var bg: Color = {"p": Color("#a23cf0"), "c": Color("#f2f2f2"), "g": Color("#1fd35f")}.get(k, Color("#e9ecf1"))
	evb_ap.add_theme_stylebox_override("panel", flat(bg, 0, 12, 9))
	col_of(evb_a, Color.WHITE if k == "p" else Color("#0c0d10"))
	if k == "c":
		evb_a.text = "▚▚"
	evb_p.visible = true
	evb_t = d


func show_out(why: String) -> void:
	out_w.text = Game.T("Has tenido un accidente" if why == "Accidente" else ("Se ha roto el motor" if why == "Motor roto" else why))
	out_k.text = Game.T("Ver resultado").to_upper()
	out_p.visible = true


func show_intro(tag: String, nm: String, sub: String, on: bool) -> void:
	intro.visible = on
	if on:
		intro_tag.text = Game.T(tag).to_upper()
		intro_name.text = nm.to_upper()
		intro_sub.text = Game.T(sub).to_upper()


func _lights(n_on: int) -> void:
	if lights_p.get_meta("n", -1) == n_on:
		return
	lights_p.set_meta("n", n_on)
	for i in 5:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(16)
		s.bg_color = Color("#ff2a1a") if i < n_on else Color("#2a0a07")
		if i < n_on:
			s.shadow_color = Color(1, 0.16, 0.1, 0.75)
			s.shadow_size = 10
		s.border_color = Color(0, 0, 0)
		s.set_border_width_all(2)
		lights[i].add_theme_stylebox_override("panel", s)


## sector de clasificación terminado (secDone de la web)
func on_sector(i: int, t: float, col: String, delta) -> void:
	if col.ends_with(" old"):
		col = col.trim_suffix(" old")
		for q in [1, 2]:
			secs[q][0].modulate.a = 0.4
	var bg: Color = {"p": Color("#a23cf0"), "g": Color("#1fb655"), "y": Color("#e6b400")}.get(col, Color(0.08, 0.09, 0.13, 0.82))
	secs[i][0].add_theme_stylebox_override("panel", flat(bg, 5, 6, 6))
	secs[i][0].modulate.a = 1.0
	secs[i][1].text = "S%d %.2f" % [i + 1, t]
	col_of(secs[i][1], Color("#16181c") if col == "y" else Color.WHITE)
	if delta != null:
		var d: float = delta
		sec_d.text = ("+" if d >= 0.0 else "−") + "%.2f" % absf(d)
		col_of(sec_d, Color("#2fd16b") if d <= 0.0 else Color("#ff6b60"))
		sec_d.get_parent().modulate.a = 1.0


func on_sec_reset() -> void:
	for i in 3:
		secs[i][1].text = "S%d" % (i + 1)
		col_of(secs[i][1], MUTE)
		secs[i][0].add_theme_stylebox_override("panel", flat(Color(0.08, 0.09, 0.13, 0.82), 5, 6, 6))
		secs[i][0].modulate.a = 1.0
	sec_d.get_parent().modulate.a = 0.0


# ---------- actualización (hud de la web) ----------
static func fmt(t: float) -> String:
	return "–" if t < 0.0 else "%.2f" % t


static func clk(t: float) -> String:
	var s := int(maxf(0.0, ceil(t)))
	return "%d:%02d" % [s / 60, s % 60]


func ty_letter(ty: int) -> String:
	return ("SMHW" if int(Game.opt.get("lang", 0)) == 1 else "BMDL")[ty]


func _chip(l: Label, ty: int) -> void:
	l.text = ty_letter(ty)
	col_of(l, Color(Race.TY[ty].col))


func _bar(cell: Dictionary, f: float, col: Color) -> void:
	var b: ColorRect = cell.bar
	b.size = Vector2((cell.back as Control).size.x * clampf(f, 0.0, 1.0), 6)
	b.color = col


func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_frame(dt)
	hud_ms = (Time.get_ticks_usec() - t0) / 1000.0


func _frame(dt: float) -> void:
	if toast_t > 0.0:
		toast_t -= dt
		if toast_t <= 0.0:
			toast_p.visible = false
	if evb_t > 0.0:
		evb_t -= dt
		if evb_t <= 0.0:
			evb_p.visible = false
	if flashT > 0.0:
		flashT -= dt
		pos_p.add_theme_stylebox_override("panel", flat((Color("#1fb655") if flashUp else Color("#5b1a15")) if flashT > 0.36 else ACC, 12, 14, 6))
	if race != null and race.me != null and not res_p.visible:
		update()
	elif race == null or race.me == null:
		root.visible = false      # todavía no hay coches en pista (garaje, estrategia)
	_layout()


func update() -> void:
	var r := race
	var me: Race.Car = r.me
	var ord := r.order()
	var pos := ord.find(me) + 1
	var racing_ph := r.phase == "race"
	var live := racing_ph or r.phase == "lights"
	var ingame := r.phase != "menu" and r.phase != "done"
	root.visible = ingame or res_p.visible or pause_p.visible
	for p: Control in [top, dash, tower_p, pill_p, lg_p, b_box, b_map, b_sp, b_brk, b_gas, b_mute, b_quit, lights_p]:
		p.modulate.a = 1.0 if ingame else 0.0
	if not ingame:
		radio_p.visible = false
		sc_p.visible = false
		dlt_p.visible = false
		zone_p.visible = false
		secs_box.visible = false
		return
	if racing_ph and not r.quali and not r.solo and r.raceT > 6.0 and lastPos != 0 and pos != lastPos:
		flashUp = pos < lastPos
		flashT = 0.9
	lastPos = pos if racing_ph else 0
	var QS = r.QS
	hv.hLap.text = (("CRONO" if me.started else "SALIDA") if r.quali else (str(me.laps + 1) if r.solo else "%d/%d" % [mini(me.laps + 1, r.laps), r.laps]))
	if r.quali:
		pos_l.text = clk(float(QS.len) - float(QS.clk)) if (QS != null and QS.get("live", 0) == 1 and QS.get("clk") != null and r.mode != "test") else ("TESTS" if r.mode == "test" else "QUALY")
	else:
		pos_l.text = "SOLO" if r.solo else "P%d/%d" % [pos, r.cars.size()] + (" +%ds" % me.pen if me.pen > 0 else "")
	var rc := not r.solo and not r.quali and r.mode != "test"
	var w: float = r.WX.w
	var wetp := w > 0.03
	hv.hL3.text = Game.T("Pista" if rc else "Última").to_upper()
	hv.hL4.text = Game.T(("Agua" if wetp else "Lluvia") if rc else "Mejor").to_upper()
	if rc:
		var T := r.trackT()
		var wx = r.strat.get("wx")
		var p: float = float(wx.p) if wx is Dictionary else 0.0
		hv.hLast.text = ("☂ " if w > 0.3 else ("☁ " if (wetp or p >= 0.3) else "☀ ")) + "%d°" % T
		col_of(hv.hLast, Color("#ff8a5c") if T >= 40 else (Color("#7cc4ff") if T <= 20 else Color.WHITE))
		hv.hBest.text = "%d%%" % int(round((w if wetp else p) * 100.0))
		col_of(hv.hBest, Color("#4aa3ff") if wetp else Color.WHITE)
	else:
		hv.hLast.text = fmt(me.last)
		hv.hBest.text = fmt(me.best)
		col_of(hv.hLast, Color.WHITE)
		col_of(hv.hBest, Color.WHITE)
	# diferencias con el de delante y el de detrás
	var rc2 := not r.solo and not r.quali
	rows.xGa.box.visible = rc2
	rows.xGb.box.visible = rc2
	if rc2 and hudN % 6 == 0:
		var A: Race.Car = ord[pos - 2] if pos > 1 else null
		var B: Race.Car = ord[pos] if (pos < ord.size() and ord[pos].out == "") else null
		var gA := r._gsec(A, me) if A != null else 0.0
		var gB := r._gsec(me, B) if B != null else 0.0
		if hudN % 72 == 0:
			me.tA = gA - me.pgA if (A != null and me.pA == A) else 0.0
			me.tB = gB - me.pgB if (B != null and me.pB == B) else 0.0
			me.pA = A
			me.pgA = gA
			me.pB = B
			me.pgB = gB
		_gap_row(rows.xGa, A, r.gapTxt(A, me) if A != null else Game.T("LÍDER"), me.tA)
		_gap_row(rows.xGb, B, r.gapTxt(me, B) if B != null else "–", -me.tB)
	# agarre
	var g := me.load if me.state == "slot" else 0.0
	var sl := me.sliding
	cells.grip.val.text = "%d%%" % int(round(g * 100.0))
	col_of(cells.grip.val, Color("#ff6b60") if sl else Color.WHITE)
	_bar(cells.grip, g / 1.5, Color("#ff3b30") if sl else (Color("#ffcc00") if g > 0.8 else Color("#3ad16b")))
	if sl and not get_meta("vib", false):
		set_meta("vib", true)
		Input.vibrate_handheld(60)
	if g < 0.85:
		set_meta("vib", false)
	var m := r.o_ctrl
	pill_p.visible = m == 0
	b_gas.visible = m == 1
	b_brk.visible = m == 1
	if m == 0:
		var t := Game.T("GAS · DESLIZA PARA CAMBIAR DE CARRIL" if r.input.gas else "MANTÉN PULSADO PARA ACELERAR")
		if pill_l.text != t:
			pill_l.text = t
			var ps := glass(12, 0.9, 18)
			if r.input.gas:
				ps.bg_color = Color("#1f9a48")
				ps.border_color = Color("#9be7b4")
			pill_p.add_theme_stylebox_override("panel", ps)
			pill_p.reset_size()
	else:
		_cb_set(b_gas, "GAS", Color("#2fd06a") if r.input.gas else Color(0.12, 0.5, 0.25, 0.8))
		_cb_set(b_brk, Game.T("FRENO"), Color("#ff4a3c") if r.input.brk else Color(0.6, 0.13, 0.1, 0.8))
	# neumático, coche, gasolina y botones
	var on := not r.quali and not r.solo
	var fu: bool = on and r.KL.id != "kart"
	cells.ty.box.visible = on or r.quali
	cells.ty.chip.visible = true
	if r.quali:
		var lf := maxf(0.0, 1.0 - me.tw) if r.mode == "test" else 1.0
		var c0 := Color(Race.TY[0].col)
		cells.ty.val.text = "%d%%" % int(round(lf * 100.0))
		cells.ty.name.text = Game.T(Race.TY[0].n).to_upper()
		_chip(cells.ty.chip, 0)
		col_of(cells.ty.val, c0)
		col_of(cells.ty.name, c0)
		_bar(cells.ty, lf, c0)
	var ok := 1.0 - me.dmg
	cells.car.box.visible = on
	cells.car.val.text = "%d%%" % int(round(ok * 100.0))
	col_of(cells.car.val, Color("#ff6b60") if ok < 0.6 else (Color("#ffcc00") if ok < 0.85 else Color.WHITE))
	_bar(cells.car, ok, Color("#ff3b30") if ok < 0.6 else (Color("#ffcc00") if ok < 0.85 else Color("#3ad16b")))
	rows.xFu.box.visible = fu
	b_map.visible = fu and live
	b_box.visible = on and live
	if b_box.visible:
		var active := me.pit >= 0 or me.state == "pit"
		_cb_set(b_box, Game.T("EN BOXES") if me.state == "pit" else ("BOX: " + Game.T(Race.TY[me.pit].n).to_upper() if me.pit >= 0 else Game.T("BOXES")),
			Color("#c77700") if active else Color(0.1, 0.12, 0.16, 0.92), Color("#ffd58a") if active else Color(1, 1, 1, 0.18))
	if on:
		var T: Dictionary = Race.TY[me.ty]
		var tc := Color(T.col)
		cells.ty.val.text = "%d%%" % maxi(0, int(round(100.0 - me.tw * 100.0)))
		cells.ty.name.text = Game.T("Pinchazo" if me.punc != 0 else T.n).to_upper()
		_chip(cells.ty.chip, me.ty)
		col_of(cells.ty.name, Color("#ff6b60") if me.punc != 0 else tc)
		col_of(cells.ty.val, Color("#ff6b60") if (me.punc != 0 or me.tw > 0.8) else tc)
		_bar(cells.ty, maxf(0.0, 1.0 - me.tw), Color("#ff3b30") if me.tw > 0.8 else tc)
	if fu:
		rows.xFu.gap.text = Game.T("¡vacío!") if me.fuel <= 0.0 else ("+" if me.fm >= 0.0 else "") + "%.1f v" % me.fm
		col_of(rows.xFu.gap, Color("#ff6b60") if me.fm < 0.0 else Color.WHITE)
		_cb_set(b_map, Game.T("MAPA " + Race.MAPN[me.map]), [Color("#1f6f9a"), Color(0.1, 0.12, 0.16, 0.92), Color("#b3261e")][me.map])
	var sp: String = r.KL.get("sp", "")
	var spon := sp != "" and live and not (sp == "p2p" and r.quali)
	b_sp.visible = spon
	if spon:
		_cb_set(b_sp, (Game.T("DRS ABIERTO") if me.spOn else "DRS") if sp == "drs" else "PUSH %d s" % maxi(0, int(ceil(me.p2p))),
			Color("#2f7bff") if me.spOn else (Color("#1f9a48") if me.spOK else Color(0.1, 0.12, 0.16, 0.92)))
	# neutralización y delta
	var scon: bool = r.SC.on and racing_ph
	sc_p.visible = scon
	if scon:
		sc_l.text = Game.T(r.sc_text())
	var dv := scon and me.dOn and me.state == "slot" and not me.done
	dlt_p.visible = dv
	if dv:
		var v := -me.dl
		var bad := me.dl > 0.25
		var slow := me.dl < -0.35
		dlt_l.text = ("+" if v >= 0.0 else "−") + "%.2f" % absf(v)
		dlt_s.text = Game.T("LEVANTA · SANCIÓN EN %.1f" % maxf(0.0, 2.5 - me.dOv) if me.dOv > 0.0 else ("LEVANTA" if bad else ("PUEDES APRETAR" if slow else "BIEN")))
		var dc := Color("#ff4b3e") if bad else (Color("#ffd400") if slow else Color("#2fd16b"))
		col_of(dlt_l, dc)
		col_of(dlt_s, dc)
		dlt_mark.color = dc
		dlt_mark.position.x = dlt_bar.size.x * clampf(50.0 + me.dl * 46.0, 4.0, 96.0) / 100.0 - 3.0
	secs_box.visible = r.quali and live
	# zona de cambio y guía de carriles
	var racing := racing_ph and me.state == "slot" and not me.done
	var inZ := racing and r.track.zone[r.idxAt(me.s)] == 1
	var zd := -1
	if racing and not inZ:
		var i0 := r.idxAt(me.s)
		for d in range(4, 220, 4):
			if r.track.zone[(i0 + d) % r.n] == 1:
				zd = d * 2
				break
	var rails := r.o_rails == 1
	zone_p.visible = (inZ or zd > 0 or (racing and me.want != 0)) if rails else (racing and me.want != 0)
	if zone_p.visible:
		var zt := ""
		if not rails:
			zt = "CAMBIANDO EN CUANTO HAYA HUECO"
		elif inZ:
			zt = "CAMBIANDO EN CUANTO HAYA HUECO" if me.want != 0 else "ZONA DE CAMBIO"
		elif me.want != 0:
			zt = "Cambio a la " + ("izquierda" if me.want < 0 else "derecha") + " pedido" + (" · zona en %d m" % int(round(zd / 3.7)) if zd > 0 else "")
		else:
			zt = "Zona de cambio en %d m" % int(round(zd / 3.7))
		if zone_l.text != zt:
			zone_l.text = Game.T(zt)
			zone_p.add_theme_stylebox_override("panel", flat(Color("#1f6bff") if inZ else Color(0.08, 0.12, 0.2, 0.8), 8, 13, 6))
			zone_p.reset_size()
	var tg := me.tgt if me.tgt >= 0 else me.lane
	for l in lg_cells.size():
		var s: StyleBoxFlat = lg_cells[l][2]
		var is_t := l == tg and tg != me.lane
		s.border_color = Color("#2f7bff") if is_t else (Color.WHITE if l == me.lane else Color(0, 0, 0, 0))
		s.bg_color = Color(0.18, 0.48, 1.0, 0.4) if is_t else Color(0, 0, 0, 0)
		col_of(lg_cells[l][1], Color.WHITE if l == me.lane else (Color("#cfe0ff") if is_t else Color(1, 1, 1, 0.65)))
	lights_p.visible = r.phase == "lights"
	_lights(r.lights_on())
	# radio del ingeniero
	var q = r.RDQ.q
	if q != null:
		radio_p.visible = true
		radio_btns.visible = true
		rd_bar.visible = true
		if radio_l.text != Game.T(q.msg):
			radio_l.text = Game.T(q.msg)
			rd_a.text = Game.T(q.a)
			rd_b.text = Game.T(q.b)
			_radio_style(true)
		rd_bar.custom_minimum_size.x = maxf(0.0, float(q.t) / float(q.T)) * 400.0
	else:
		radio_btns.visible = false
		rd_bar.visible = false
		radio_p.visible = r.radio_on
		if r.radio_on and radio_l.text != Game.T(r.radio_txt):
			radio_l.text = Game.T(r.radio_txt)
			_radio_style(false)
	# torre de posiciones: siete filas alrededor de la tuya, con la diferencia al líder
	if hudN % 8 == 0:
		var ton := not r.solo and not r.quali and live
		tower_p.visible = ton
		if ton:
			var a := clampi(pos - 4, 0, maxi(0, ord.size() - 7))
			for k in 7:
				var row: Dictionary = tower_rows[k]
				var i := a + k
				row.p.visible = i < ord.size()
				if i >= ord.size():
					continue
				var c: Race.Car = ord[i]
				var mine := c == me
				row.n.text = str(i + 1)
				row.bar.color = c.color
				row.tag.text = c.tag
				_chip(row.chip, c.ty)
				row.st.text = str(c.stops) if c.stops > 0 else ""
				row.gap.text = "OUT" if c.out != "" else ("box" if c.state == "pit" else (Game.T("líder") if i == 0 else (Game.T("fuera") if c.state != "slot" else r.gapTxt(ord[0], c))))
				var yc := Color("#ffe14a")
				col_of(row.n, yc if mine else Color("#99aaaa"))
				col_of(row.tag, yc if mine else Color.WHITE)
				col_of(row.gap, yc if mine else Color("#ccdddd"))
				row.p.add_theme_stylebox_override("panel", flat(Color(1, 0.88, 0.29, 0.14) if mine else Color(0, 0, 0, 0), 4, 2, 0))
			tower_foot.text = "ÚLT %s   MEJ %s" % [fmt(me.last), fmt(me.best)]
	hudN += 1


func _radio_style(asking: bool) -> void:
	var rs := glass(10, 0.97 if asking else 0.95, 14)
	rs.border_width_left = 5
	rs.border_color = Color("#ffd400") if asking else Color("#2fd16b")
	radio_p.add_theme_stylebox_override("panel", rs)
	radio_p.mouse_filter = Control.MOUSE_FILTER_STOP if asking else Control.MOUSE_FILTER_IGNORE
	col_of(radio_h, rs.border_color)
	radio_p.reset_size()


func _gap_row(row: Dictionary, c: Race.Car, gap: String, trend: float) -> void:
	row.gap.text = gap
	col_of(row.gap, Color("#3ad16b") if trend < -0.04 else (Color("#ff6b60") if trend > 0.04 else Color.WHITE))
	if c == null:
		row.tag.text = ""
		row.chip.text = ""
		row.small.text = ""
		return
	row.tag.text = c.tag
	_chip(row.chip, c.ty)
	row.small.text = "BOX" if c.state == "pit" else "%d%%" % maxi(0, int(round(100.0 - c.tw * 100.0)))


# ---------- resultados (showResults de la web, modo libre) ----------
func show_results(r: Race) -> void:
	for ch in res_p.get_children():
		ch.queue_free()
	held.clear()
	out_p.visible = false
	var me: Race.Car = r.me
	var ord := r.order()
	var pos := ord.find(me) + 1
	var win: Race.Car = ord[0]
	var ft := func(c: Race.Car) -> float: return c.finishT + c.pen
	var est := func(c: Race.Car) -> String:
		var p := r.progress(c)
		var dn := maxi(0, r.laps - int(ceil(p + 1e-6))) if win.done else 0
		if dn > 0:
			return "+%d v" % dn
		var rem: float = ((ceil(p + 1e-6) - p) if win.done else (r.laps - p)) * r.TL / (r.VMAX * 0.77)
		return "+%.1f" % maxf(0.1, r.raceT + rem - ft.call(win)) if win.done else Game.T("en pista")
	var tt := func(c: Race.Car, k: int) -> String:
		if c.out != "":
			return Game.T(c.out)
		var s := ""
		if k == 0:
			s = "%.2f s" % ft.call(c) if c.done else Game.T("en pista")
		elif c.done and win.done and c.laps == win.laps:
			s = "+%.2f" % (ft.call(c) - ft.call(win))
		elif c.done:
			s = "+%d v" % (win.laps - c.laps)
		else:
			s = est.call(c)
		return s + (" +%d s" % c.pen if c.pen > 0 else "")
	var gp := 0
	if r.Q != null and r.Q.get("t") is Array:
		gp = int(r.Q.t[0])
	var dp := gp - pos
	var fb: Race.Car = null
	for c: Race.Car in ord:
		if c.out == "" and c.best >= 0.0 and (fb == null or c.best < fb.best):
			fb = c
	var sub: Array = []
	if gp > 0 and ord.size() > 1:
		sub.append("Salías P%d" % gp + (" · ganas %d" % dp if dp > 0 else (" · pierdes %d" % -dp if dp < 0 else " · mantienes el puesto")))
	if me.out == "" and pos > 1 and me.done and win.done and me.laps == win.laps:
		sub.append("+" + ("%.2f" % (ft.call(me) - ft.call(win))).replace(".", ",") + " s respecto a " + win.name)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	res_p.add_child(v)
	v.add_child(lab((str(r.track.info.name) + " · " + Game.T(r.KL.name)).to_upper(), 14, f_sb, MUTE))
	var title := "Fin de la sesión" if ord.size() < 2 else ("Abandono · " + me.out if me.out != "" else ("¡Victoria!" if pos == 1 else ("Podio" if pos <= 3 else "Carrera terminada")))
	var hd := HBoxContainer.new()
	var hl := VBoxContainer.new()
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_child(lab(Game.T(title).to_upper(), 38, f_xb))
	if sub.size() > 0:
		hl.add_child(lab(" · ".join(sub), 15, f_b, MUTE))
	hd.add_child(hl)
	if ord.size() > 1 and me.out == "":
		var pc: Color = [Color("#ffd400"), Color("#cfd4dc"), Color("#d08a4a"), Color("#20242d")][mini(pos, 4) - 1]
		hd.add_child(panel(flat(pc, 12, 14, 4), lab("P%d" % pos, 34, f_xb, Color("#0c0d10") if pos <= 3 else Color.WHITE)))
	v.add_child(hd)
	if ord.size() > 2:
		var pod := HBoxContainer.new()
		pod.add_theme_constant_override("separation", 6)
		for k in [1, 0, 2]:
			var c: Race.Car = ord[k]
			var pv := VBoxContainer.new()
			pv.add_child(_centered(lab(str(k + 1), 26 if k == 0 else 20, f_xb, [Color("#ffd400"), Color("#cfd4dc"), Color("#d08a4a")][k])))
			pv.add_child(_centered(lab(c.name, 16, f_xb, Color("#ffe14a") if c == me else Color.WHITE)))
			var pp := panel(glass(10, 0.9, 8), pv)
			pp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pod.add_child(pp)
		v.add_child(pod)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var tb := VBoxContainer.new()
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb.add_theme_constant_override("separation", 1)
	sc.add_child(tb)
	for k in ord.size():
		var c: Race.Car = ord[k]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var yc := Color("#ffe14a") if c == me else Color.WHITE
		var n_l := lab(str(k + 1), 17, f_xb, MUTE if c != me else yc)
		n_l.custom_minimum_size = Vector2(26, 0)
		h.add_child(n_l)
		var bar := ColorRect.new()
		bar.color = c.color
		bar.custom_minimum_size = Vector2(6, 22)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", -4)
		nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nv.add_child(lab(c.name, 17, f_xb, yc))
		nv.add_child(lab(str(r.CARS[c.liv].name), 12, f_b, MUTE))
		h.add_child(nv)
		if c == fb:
			h.add_child(panel(flat(Color("#a23cf0"), 4, 5, 1), lab("FL" if int(Game.opt.get("lang", 0)) == 1 else "VR", 12, f_xb)))
		h.add_child(lab(tt.call(c, k), 16, f_sb, Color("#ff6b60") if c.pen > 0 else yc))
		tb.add_child(panel(flat(Color(1, 0.88, 0.29, 0.1) if c == me else Color(1, 1, 1, 0.03), 6, 8, 3), h))
	v.add_child(sc)
	var note := Game.T("Tu mejor vuelta") + ": " + (fmt(me.best) + "s" if me.best >= 0.0 else "–") + (" · " + Game.T("vuelta rápida") + ": %s %ss" % [fb.name, fmt(fb.best)] if (fb != null and fb != me) else "") + " · " + Game.T("salidas de pista") + ": %d" % me.deslots
	var nl := lab(note, 14, f_b, MUTE)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nl)
	if me.pen > 0:
		var uniq: Array = []
		for wv in me.penW:
			if not uniq.has(wv):
				uniq.append(wv)
		var pl := lab("Sanción de %d s: %s." % [me.pen, " y ".join(uniq)], 14, f_b, Color("#ff6b60"))
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(pl)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	bh.add_child(btn(Game.T("Revancha").to_upper(), func(): restart.emit(), true))
	bh.add_child(btn(Game.T("Volver").to_upper(), func(): menu.emit(), false))
	v.add_child(bh)
	res_p.visible = true
	root.visible = true
