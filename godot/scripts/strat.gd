class_name StratScreen
extends Control
## Pantalla de estrategia antes de la carrera (renderStrat de la web): previsión, número de paradas y neumático de cada tramo.
## La duración estimada sale del compuesto, del circuito y de tu coche; las vueltas de parada se reparten según lo que aguanta
## cada neumático. En carrera el coche pide boxes solo en esas vueltas (se puede cambiar con BOXES).
## Uso: open(race) la pinta con race.strat; al pulsar «A la parrilla» emite go (goRace de la web).

signal go

var race: Race
var body: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("#0e1014")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for sd in ["left", "right"]:
		m.add_theme_constant_override("margin_" + sd, 18)
	m.add_theme_constant_override("margin_top", 26)
	m.add_theme_constant_override("margin_bottom", 22)
	add_child(m)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	m.add_child(body)


func open(r: Race) -> void:
	race = r
	visible = true
	renderStrat()


## fila «nombre … valor»
static func kv(a: String, b: String, col := Hud.MUTE) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Hud.lab(a, 16, null, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(Hud.lab(b, 17, Hud.f_xb))
	return h


## fila de botones de elegir uno (.seg / .ch de la web)
static func chips(names: Array, sel: int, cb: Callable, cols: Array = []) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for i in names.size():
		var b := Hud.btn(str(names[i]), cb.bind(i), i == sel, 17)
		b.custom_minimum_size = Vector2(0, 44)
		if i != sel and i < cols.size():
			b.add_theme_color_override("font_color", cols[i])
		h.add_child(b)
	return h


static func box(children: Array) -> PanelContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	for c in children:
		v.add_child(c)
	var p := Hud.panel(Hud.glass(12, 0.6, 14), v)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func note(t: String, col := Hud.MUTE) -> Label:
	var l := Hud.lab(t, 15, null, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func renderStrat() -> void:
	var r := race
	var st: Dictionary = r.strat
	if int(st.get("auto", 0)) == 0:
		st.auto = 1
		r.autoPlan()
	var np := int(st.stops)
	var PL := r.planLaps()
	var wx = st.get("wx")
	if not (wx is Dictionary):
		wx = {"p": 0.0, "w0": 0}
	var bad: Array = []
	for k in np + 1:
		var ln := (int(PL[k]) if k < np else r.laps) - (int(PL[k - 1]) if k > 0 else 0)
		var i := int(st.plan[k])
		if i < 3 and ln > r.tyLife(i) + 0.4:
			bad.append(str(Race.TY[i].n).to_lower())
	for c in body.get_children():
		c.queue_free()
	body.add_child(Hud.lab((str(r.track.info.name) + " · " + Game.T("%d vueltas" % r.laps)).to_upper(), 14, Hud.f_sb, Hud.MUTE))
	body.add_child(Hud.lab(Game.T("Estrategia"), 40, Hud.f_xb))
	var p: float = float(wx.get("p", 0.0))
	var tt := int(wx.get("t", 30))
	if tt == 0:
		tt = 30
	body.add_child(kv(Game.T("Previsión"), (Game.T("Pista mojada") + " · " if int(wx.get("w0", 0)) == 1 else "") + (Game.T("lluvia") + " %d %%" % int(round(p * 100.0)) if p > 0.0 else Game.T("seco")) + " · %d °C" % tt))
	body.add_child(chips([Game.T("Sin parada"), Game.T("1 parada"), Game.T("2 paradas")], np, func(i: int):
		st.stops = i
		renderStrat()))
	var rows: Array = []
	var names: Array = []
	var cols: Array = []
	for t in Race.TY:
		names.append(Game.T(t.n))
		cols.append(Color(t.col))
	for k in np + 1:
		rows.append(Hud.lab((Game.T("Parada %d · al acabar la vuelta %d" % [k, int(PL[k - 1])]) if k > 0 else Game.T("Salida")).to_upper(), 13, Hud.f_sb, Hud.MUTE))
		rows.append(_chips_k(names, int(st.plan[k]), k, cols))
	body.add_child(box(rows))
	var life: Array = [Hud.lab((Game.T("Duración estimada en seco · desgaste ") + Game.T(Race.lvl(r.trackWear()))).to_upper(), 13, Hud.f_sb, Hud.MUTE)]
	for i in 3:
		life.append(kv(Game.T(Race.TY[i].n), Game.T("unas %d vueltas" % maxi(1, int(round(r.tyLife(i))))), Color(Race.TY[i].col)))
	body.add_child(box(life))
	if bad.size() > 0:
		body.add_child(note(Game.T("El %s no aguanta ese tramo: llegarás sin neumático." % bad[0]), Color("#ff6b60")))
	else:
		body.add_child(note(Game.T("El coche pedirá boxes solo en las vueltas del plan. En carrera puedes cambiarlo con el botón BOXES.")))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sp)
	var b := Hud.btn(Game.T("A la parrilla").to_upper(), func(): go.emit(), true, 22)
	b.custom_minimum_size = Vector2(0, 58)
	body.add_child(b)


func _chips_k(names: Array, sel: int, k: int, cols: Array) -> HBoxContainer:
	return chips(names, sel, func(i: int):
		race.strat.plan[k] = i
		renderStrat(), cols)
