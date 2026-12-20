class_name CareerUiHubWorld
extends RefCounted
## Pestaña Mundo de la Trayectoria (diario, clasificaciones, resultados, pilotos y leyendas de las cinco categorías),
## la ficha de cualquier piloto (renderDriver) y la de una leyenda o campeón (renderLeg). Solo pinta: los datos son de Career.

const H := preload("res://scripts/career_ui_hub.gd")


static func T(s: String) -> String:
	return Game.T(s)


# =====================================================================================================
#  pestaña 5 · Mundo
# =====================================================================================================

static func tab(ui: Node) -> void:
	var sc: Ui.Screen = ui.sc
	var pg := clampi(int(H.sg("c5")), 0, 4)
	var wc := str(H.sg("wc", ""))
	if not Career.WCATS.has(wc):
		wc = str(Career.SV.cat)
	sc.add(Ui.top(T("Mundo"), H.tag(T("Temporada ") + str(Career.SV.season))))
	sc.add(H.seg(ui, "c5", ["Diario", "Clasif.", "Result.", "Pilotos", "Leyendas"]))
	match pg:
		0: _diario(ui)
		1:
			sc.add(_cat_sel(ui, wc))
			var rows: Array = []
			var me := -1
			for r: Dictionary in Career.worldClasif(wc):
				var is_me: bool = Career.tv(r.get("me"))
				if is_me:
					me = rows.size()
				var val := Ui.vbox(0, [Ui.t(str(r.p), "b7 13.5 r", Ui.GOLD if is_me else Ui.INK), Ui.t(str(r.gap), "b4 10.5 r", Ui.MUTE) if str(r.gap) != "" else null])
				val.custom_minimum_size.x = 50 * Ui.S
				rows.append(Ui.trow(r.k, _lg(H.logo(r.team), str(r.n), str(r.team.name), is_me, r.get("val")), val, is_me))
			sc.add(Ui.pn([H.tpager(rows, 7, me, true, 42)], "pn", 0, 7))
		2:
			sc.add(_cat_sel(ui, wc))
			var rws: Array = []
			for r: Dictionary in Career.worldResults(wc):
				var ti := int(r.track)
				var st := str(r.state)
				rws.append(Ui.wrr(r.r, str(r.name), str(r.sub), str(r.winner), H.logo(r.team, 22), "" if st == "done" else ("nx" if st == "next" else "no"), H.flag(Career.TRKNAT[ti]) if ti < Career.TRKNAT.size() else null))
			sc.add(Ui.pn([Ui.rows(rws, 7, Color(1, 1, 1, 0.06))], "pn", 0, 4))
		3:
			sc.add(_cat_sel(ui, wc))
			var rows: Array = []
			var me := -1
			for r: Dictionary in Career.worldDrivers(wc):
				var tg := str(r.tag)
				var extra: Control = Ui.tg(tg, "rk" if tg.begins_with("R") else ("hs" if tg.begins_with("H") else "")) if tg != "" else null
				if extra:
					extra.set_meta("tg", true)
				var row := Ui.trow(r.k, _lg_h(str(r.n), str(r.sub), r.me, H.flag(r.nat), extra), Ui.wvl(int(r.v), null, false), r.me)
				if r.me:
					me = rows.size()
				else:
					var sx := int(r.s)
					_tap_row(row, func() -> void: ui.go("Drv", {"cat": wc, "sx": sx}))
				rows.append(row)
			sc.add(Ui.pn([H.tpager(rows, 7, me, true, 42)], "pn", 0, 7))
		4: _legends(ui, wc)
	sc.add(Ui.sp(0))


## celda con escudo, nombre (+ valoración pequeña) y línea gris debajo
static func _lg(logo: Texture2D, name: String, sub: String, me: bool, val: Variant = null, sub_col: Color = Ui.MUTE) -> Control:
	return _cell(Ui.img(logo, 24, 24) if logo else null, name, sub, me, null, Ui.wvl(int(val)) if val != null and int(val) > 0 else null, sub_col)


## lo mismo con el casco del piloto en vez del escudo
static func _lg_h(name: String, sub: String, me: bool, flag: Texture2D = null, extra: Control = null, val: Variant = null, sub_col: Color = Ui.MUTE) -> Control:
	var ex := extra
	if val != null and int(val) > 0:
		ex = Ui.wvl(int(val))
	return _cell(H.helm_t(name), name, sub, me, flag, ex, sub_col)


static func _cell(lead: Control, name: String, sub: String, me: bool, flag: Texture2D, extra: Control, sub_col: Color) -> Control:
	# con cajita de valoración el nombre ocupa todo y la cajita queda a la derecha; con etiqueta (Novato…) va pegada al nombre
	var chip := extra != null and not extra.has_meta("tg")
	var nm := Ui.t(name, ("b7" if me else "b6") + " 13.5/1.15" + (" e" if chip or extra == null else ""), Ui.GOLD if me else Ui.INK)
	if chip or extra == null:
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := Ui.hbox(5, [Ui.img(flag, 15.5, 11) if flag else null, nm, extra])
	var names := Ui.vbox(0, [top, Ui.t(sub, "b4 11/1.15 e", sub_col)])
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.clip_contents = true
	return Ui.hbox(9, [lead, names])


## hace que una fila de tabla se pueda pulsar
static func _tap_row(row: Control, cb: Callable) -> void:
	var tp := Ui.tap(Ui.st([]), cb)
	tp.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_child(tp)


## cabecera de la categoría elegida: escudo y color del líder, jornada, líder o favorito y el selector de categorías
static func _cat_sel(ui: Node, wc: String) -> Control:
	var wh: Dictionary = Career.worldHeader(wc)
	var tc := Color(str(wh.team.col)) if wh.team is Dictionary else Ui.ACC
	var kids := [H.rbh(str(wh.eb), str(wh.name), str(wh.n), str(wh.nSub), null, tc, H.ink_on(tc), Ui.MUTE, Ui.img(H.logo(wh.team, 44), 44, 44) if wh.team is Dictionary else null)]
	if not H.low() and str(wh.line) != "":
		var ln := str(wh.line)
		var a := ln.find(": ")
		var b := ln.find(" · ")
		var r := Ui.rich(H.bb(ln.substr(0, a + 2)) + "[color=#f3f4f6][b]" + H.bb(ln.substr(a + 2, b - a - 2)) + "[/b][/color]" + H.bb(ln.substr(b)) if a >= 0 and b > a else H.bb(ln), "b4 13", Ui.MUTE)
		kids.append(Ui.margin(r, 0, 7, 0, 0))
	var names: Array = []
	for k in Career.WCATS:
		names.append(T(str(Career.CN[k])))
	kids.append(Ui.margin(Ui.ch(names, Career.WCATS.find(wc), func(i: int) -> void:
		Career.SG["wc"] = Career.WCATS[i]
		ui.repaint(), 7, 12.5), 0, 8, 0, 0))
	return Ui.pn(kids, "hero", 0, 10)


static func _pad_col(kind: int) -> Color:
	return Ui.OK if kind == 4 else (Color("#ffb020") if kind == 3 else Ui.MUTE)


## Diario: portada del periódico con una línea por categoría y la radio del paddock
static func _diario(ui: Node) -> void:
	var sc: Ui.Screen = ui.sc
	var dd: Dictionary = Career.worldDiario()
	var pad: Array = dd.pad
	if int(H.sg("pad")) and not pad.is_empty():
		var lk := Ui.lnk(T("‹ Portada"), func() -> void:
			Career.SG["pad"] = 0
			ui.repaint())
		var hd := Ui.hbox(8, [Ui.eb(str(dd.padTitle)), lk])
		(hd.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add(hd)
		var items: Array = []
		for x: Dictionary in pad:
			items.append(Ui.vbox(1, [Ui.t(str(x.head), "b4 12", _pad_col(int(x.kind))), Ui.t(str(x.txt), "b4 14/1.35 w")]))
		sc.add(Ui.pn([H.lpager(items, 4, true, 60, 8)], "pn", 0, 6))
		return
	var nrs: Array = []
	for r: Dictionary in dd.rows:
		nrs.append(Ui.nr(T(str(r.tag)), str(r.title), str(r.sub), r.my))
	sc.add(Ui.news(str(dd.paper), str(dd.sub), str(dd.h3), str(dd.p), nrs))
	if pad.is_empty():
		return
	var eb := Ui.hbox(6, [Ui.eb(T("Radio paddock") + (" ·" if str(dd.padNew) != "" else "")), Ui.eb(str(dd.padNew), Ui.OK) if str(dd.padNew) != "" else null, Ui.sp(0), Ui.eb(T("Ver todo ›"))])
	(eb.get_child(eb.get_child_count() - 2) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kids := [eb]
	for i in mini(1 if H.low() else 2, pad.size()):
		var x: Dictionary = pad[i]
		var tx := Ui.t(str(x.txt), "b4 13/1.3 w")
		tx.max_lines_visible = 1 if H.low() else 2
		tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		kids.append(Ui.margin(Ui.vbox(0, [Ui.t(str(x.tag), "d7 10.5 ls.1 U", _pad_col(int(x.kind))), tx]), 0, 5, 0, 0))
	var pn := Ui.pn(kids, "pn", 0, 8)
	_tap_all(pn, func() -> void:
		Career.SG["pad"] = 1
		ui.repaint())
	sc.add(pn)


## todo el panel se puede pulsar
static func _tap_all(p: Control, cb: Callable) -> void:
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			cb.call())


## Leyendas: muro de campeones (o campeones agrupados en karting y promoción) y campeones por año
static func _legends(ui: Node, lc: String) -> void:
	var sc: Ui.Screen = ui.sc
	var v := int(H.sg("lgv"))
	var ld: Dictionary = Career.worldLegends(lc, v)
	sc.add(_cat_sel(ui, lc))
	sc.add(H.seg(ui, "lgv", ["Muro de campeones", "Por año"]))
	var rows: Array = []
	var kids: Array = []
	match str(ld.kind):
		"wall":
			var hd: Array = ld.head
			kids.append(Ui.hfh(str(hd[0]), hd.slice(1)))
			for q in ld.rows.size():
				var r: Dictionary = ld.rows[q]
				var me: bool = Career.tv(r.get("me"))
				var act: bool = Career.tv(r.get("act"))
				var nums := Ui.hbox(0, [Ui.hn(r.t if int(r.t) else "–", true), Ui.hn(r.r), Ui.hn(r.w), Ui.hn(r.p)])
				var row := Ui.trow(r.k, _lg_h(str(r.n), str(r.sub), me, H.flag(r.get("nat")), null, r.get("v"), Ui.MUTE if act else Color("#d9a13a")), nums, me)
				var qq: int = q
				_tap_row(row, func() -> void: ui.go("Leg", {"lc": lc, "q": qq}))
				rows.append(row)
		"champs":
			var hd: Array = ld.head
			var h := Ui.hfh(str(hd[0]), [hd[1], hd[2]])
			(h.get_child(1) as Control).custom_minimum_size.x = 76 * Ui.S
			kids.append(h)
			for r: Dictionary in ld.rows:
				var ys := Ui.t(str(r.years), "d7 13 r", Ui.MUTE)
				ys.custom_minimum_size.x = 76 * Ui.S
				rows.append(Ui.trow(r.k, _lg_h(str(r.n), str(r.sub), r.me, null, null, r.get("val")), Ui.hbox(0, [ys, Ui.hn(r.t, true)]), r.me))
		_:
			for r: Dictionary in ld.rows:
				var row := Ui.trow(r.y, _lg_h(str(r.n), str(r.team), r.me, null, null, r.get("val")), str(r.nth), r.me)
				_wide_pos(row, 42)
				rows.append(row)
	if rows.is_empty():
		kids.append(Ui.note(T("Sin campeones todavía.")))
	else:
		kids.append(H.tpager(rows, 4, -1, true, 46))
	sc.add(Ui.pn(kids, "pn", 0, 6))


## ensancha la primera columna de una fila (el año ocupa más que un puesto)
static func _wide_pos(row: Control, w: float) -> void:
	var h := row.get_child(0)
	var m := h.get_child(0) as Control
	if m and m.get_child_count() > 0:
		(m.get_child(0) as Control).custom_minimum_size.x = w * Ui.S


# =====================================================================================================
#  fichas
# =====================================================================================================

## dos filas de cuatro cifras (statG); la primera cifra lleva el color de la valoración
static func _stat_g(sc: Ui.Screen, g: Dictionary) -> void:
	var a: Array = g.a.duplicate(true)
	a[0].append(Color(str(g.col)))
	sc.add(Ui.margin(Ui.gain(a, "stg"), 0, 6, 0, 0))
	sc.add(Ui.margin(Ui.gain(g.b, "stg"), 0, 6, 0, 0))


## cabecera de una ficha: casco, nombre y dos líneas grises (la primera con la bandera)
static func _drv_head(helm: Dictionary, name: String, nat: Variant, l1: String, l2: String) -> Control:
	var fl := H.flag(nat)
	var txt := Ui.vbox(1, [Ui.t(name, "d8 23/1.05 ls.02 U e"), Ui.hbox(5, [Ui.img(fl, 15.5, 11) if fl else null, Ui.t(l1, "b4 13 e", Ui.MUTE)]), Ui.t(l2, "b4 13 e", Ui.MUTE)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Ui.hbox(12, [Ui.img(H.helm(helm, 58), 58, 49), txt])


## ficha de un piloto del mundo. d = {cat, sx}
static func driver(ui: Node, d: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	var cat := str(d.get("cat", Career.SV.cat))
	var sx := int(d.get("sx", 0))
	if not Career.SV.w.has(cat) or sx < 0 or sx >= Career.SV.w[cat].size() or Career.SV.w[cat][sx] == null:
		ui.go("Career")
		return
	var dd: Dictionary = Career.driverData(cat, sx)
	var pg := int(H.sg("dr"))
	sc.add(_drv_head(dd.helm, str(dd.name), dd.nat, H.nofl(str(dd.sub)), str(dd.team.name)))
	sc.add(H.seg(ui, "dr", ["Ficha", "Trayectoria"]))
	if pg == 0:
		_stat_g(sc, dd.statG)
		var kids: Array = []
		for s: Dictionary in dd.stats:
			kids.append(Ui.prof(str(s.n), int(s.bars), 10, str(int(s.v))))
		kids.append(Ui.kv(str(dd.avg[0]), str(dd.avg[1])))
		kids.append(Ui.kv(str(dd.vs[0]), str(dd.vs[1])))
		sc.add(Ui.pn(kids, "pn", 8))
	else:
		var kids: Array = []
		if dd.hist.is_empty():
			kids.append(Ui.note(str(dd.histNone)))
		else:
			var rows: Array = []
			for r: Dictionary in dd.hist:
				var mid := Ui.vbox(0, [Ui.t(str(r.cat), "b6 13.5/1.15 e", Ui.GOLD if r.champ else Ui.INK), Ui.t(str(r.sub), "b4 11/1.15 e", Ui.MUTE)])
				var row := Ui.trow(r.s, mid, str(r.pos), r.champ)
				_wide_pos(row, 34)
				rows.append(row)
			kids.append(H.tpager(rows, 8))
		if str(dd.before) != "":
			kids.append(Ui.margin(Ui.note(str(dd.before)), 0, 6, 0, 0))
		sc.add(Ui.pn(kids, "pn", 0, 7))
	sc.add(Ui.sp())
	sc.add(Ui.btn(T("Volver"), func() -> void: ui.back(), "", true))


## ficha de una leyenda o de un campeón en activo. d = {lc, q} (fila q del muro de campeones de lc)
static func legend(ui: Node, d: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	var lc := str(d.get("lc", "gp"))
	var rows: Array = Career.hofWall(lc)
	var q := int(d.get("q", 0))
	if q < 0 or q >= rows.size():
		ui.go("Career")
		return
	var ld: Dictionary = Career.legData(rows[q], lc)
	var hd := Ui.hbox(0, [Ui.sp(0), Ui.lnk(T("‹ Volver"), func() -> void: ui.back())])
	(hd.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add(hd)
	sc.add(_drv_head(ld.helm, str(ld.name), ld.nat, H.nofl(str(ld.sub)), str(ld.sub2)))
	_stat_g(sc, ld.statG)
	var kids := [Ui.margin(Ui.eb(str(ld.path)), 0, 0, 0, 4)]
	for r: Array in ld.rows:
		kids.append(Ui.kv(str(r[0]), str(r[1])))
	sc.add(Ui.pn(kids, "pn", 5))
	sc.add(Ui.note(str(ld.note)))
	sc.add(Ui.sp())
	sc.add(Ui.btn(T("Volver"), func() -> void: ui.back(), "", true))
