class_name CareerUiHub
extends RefCounted
## Pantalla principal de la Trayectoria (renderCareer de la web) y sus seis pestañas: Carrera, Coche, Piloto, Casco,
## Equipo y Mundo (esta última y las fichas de piloto en career_ui_hub_world.gd; los ajustes en career_ui_hub_extra.gd).
## Solo pinta: los datos y las acciones son de Career. «ui» es la escena anfitriona (career_ui.gd): ui.sc es la
## pantalla, ui.go() cambia de pantalla y ui.repaint() vuelve a pintar la actual (lo que la web hace con renderCareer()).
## El estado de las sub-pestañas va en Career.SG, con las mismas claves que SG en la web (tab, c0, c0s, c1…c5, wc, pad, lgv, hk).

static var cn := 7                 # filas de la tabla del campeonato (se mide una vez por tamaño de pantalla)
static var cn_key := ""


# =====================================================================================================
#  enrutado
# =====================================================================================================

## monta la pantalla «nombre» si es de este módulo. true si la ha pintado
static func build(nombre: String, ui: Node, d: Dictionary) -> bool:
	match nombre:
		"Career":
			hub(ui)
		"Drv":
			CareerUiHubWorld.driver(ui, d)
		"Leg":
			CareerUiHubWorld.legend(ui, d)
		"Set":
			CareerUiHubExtra.settings(ui.sc, func() -> void: ui.back(), func() -> void: ui.repaint(), func() -> void: ui.go("Home"))
		_:
			return false
	return true


## pantallas de reserva por si CareerUiFlow aún no las tiene: lo justo para poder seguir el flujo
static func fallback(nombre: String, ui: Node, d: Dictionary) -> bool:
	return CareerUiHubExtra.fallback(nombre, ui, d)


# =====================================================================================================
#  ayudas comunes
# =====================================================================================================

static func sg(k: String, def: Variant = 0) -> Variant:
	return Career.SG.get(k, def)


static func T(s: String) -> String:
	return Game.T(s)


## alto de la pantalla en px CSS de la web (UIH)
static func css_h() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_visible_rect().size.y / Ui.S if tree else 640.0


## pantallas bajas: la web esconde algunos textos con @media (max-height:700px)
static func low() -> bool:
	return css_h() <= 700.0


static func logo(t: Variant, sz := 24.0) -> Texture2D:
	return Svg.logo_tex(t, sz) if t is Dictionary else null


static func helm(h: Dictionary, sz := 50.0) -> Texture2D:
	return Svg.helmet_tex(h, sz)


static func flag(nat: Variant) -> Texture2D:
	return Svg.flag_tex(str(nat)) if nat != null and str(nat) != "" else null


## casco pequeño de las tablas (helmT de la web)
static func helm_t(name: String) -> Control:
	return Ui.img(Svg.helmet_tex(Career.drvHelm(name), 30, 4), 30, 25)


## quita las banderas emoji que Career mete en algunos textos (aquí las banderas son imágenes)
static func nofl(s: String) -> String:
	var o := ""
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x1F1E6 or c > 0x1F1FF:
			o += s[i]
	return o.strip_edges()


## texto seguro para BBCode
static func bb(s: Variant) -> String:
	return str(s).replace("[", "[lb]")


static func hx(c: Color) -> String:
	return Ui.hex(c)


## rótulo de la derecha de las cabeceras (.top b)
static func tag(txt: String, col: Color = Ui.MUTE) -> Label:
	return Ui.t(txt, "d7 15 ls.05 U", col)


## color de texto que se lee sobre un color de equipo (inkOn de la web)
static func ink_on(col: Color) -> Color:
	return Color("#08090c") if 0.299 * col.r + 0.587 * col.g + 0.114 * col.b > 0.6 else Color.WHITE


## selector de sub-pestañas ligado a Career.SG[k]
static func seg(ui: Node, k: String, names: Array, badges: Array = [], mx := 99) -> Control:
	var tn: Array = []
	for n in names:
		tn.append(T(n))
	return Ui.seg(tn, mini(mx, int(sg(k))), func(i: int) -> void:
		Career.SG[k] = i
		ui.repaint(), badges)


## panel con una lista de párrafos de ayuda
static func help_pn(notes: Array, small := "") -> Control:
	var kids: Array = []
	for n in notes:
		kids.append(Ui.note(str(n)))
	if small != "":
		kids.append(Ui.note(small, Ui.mix(Ui.MUTE, 0.8), 11.5))
	return Ui.pn(kids, "pn", 6)


## deja que el texto de un botón salte de línea si no cabe (en la web los botones parten el texto)
static func wrap_btn(b: Control) -> void:
	var out: Array = []
	_labels(b, out)
	for l: Label in out:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func _labels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Label:
			out.append(c)
		_labels(c, out)


## .rbh con todo configurable: etiqueta inclinada (color y tinta), título con algo delante, cifra grande y su rótulo
static func rbh(tg: String, title: String, big := "", label := "", pre: Control = null, tag_bg: Color = Ui.ACC, tag_fg: Color = Color.WHITE, label_col: Color = Ui.MUTE, lead: Control = null) -> HBoxContainer:
	var ttl: Control = Ui.t(title, "d8 21/1.05 ls.02 U e")
	if pre:
		ttl = Ui.hbox(6, [pre, ttl])
	var left := Ui.vbox(5, [Ui.slant(tg, tag_bg, tag_fg) if tg != "" else null, ttl])
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := Ui.hbox(10, [lead, left])
	if big != "":
		var r := Ui.vbox(2, [Ui.t(big, "d8 30/0.9 r"), Ui.t(label, "d6 10.5 ls.1 U r", label_col)])
		r.size_flags_vertical = Control.SIZE_SHRINK_END
		h.add_child(r)
	return h


## imagen que se estira dentro de su hueco conservando la proporción (los mapas de circuito)
static func fit_img(tex: Texture2D, min_h := 70.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size.y = min_h * Ui.S
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## mapa del circuito con sus sectores dentro de un margen (para Ui.rbm)
static func map_box(ti: int, min_h := 96.0, zn: Dictionary = {}) -> Control:
	var m := Ui.margin(fit_img(Svg.track_map_tex(ti, 230, 170, zn), min_h), 6, 6, 6, 6 if not zn.is_empty() else 18)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


const SECT := [["S1", Color("#ff3b30")], ["S2", Color("#2ea8ff")], ["S3", Color("#ffd400")]]


## tabla paginada (pager de la web con table:1). add_x=false es su opción nx (no añade filas en pantallas altas)
static func tpager(tr_rows: Array, per: int, me_index := -1, add_x := true, rh := 44.0) -> Control:
	if add_x:
		per += Ui.x_rows(rh)
	Ui._even_vals(tr_rows)
	var pgs: Array = []
	var i := 0
	while i < tr_rows.size():
		pgs.append(Ui.rows(tr_rows.slice(i, i + per)))
		i += per
	if pgs.is_empty():
		pgs.append(Ui.vbox())
	return Ui.pager(pgs, maxi(0, me_index / per) if me_index >= 0 else 0)


## lista paginada de bloques sueltos (pager sin table). start = página inicial
static func lpager(items: Array, per: int, add_x := true, rh := 60.0, pad_v := 5.0, start := 0) -> Control:
	if add_x:
		per += Ui.x_rows(rh)
	var pgs: Array = []
	var i := 0
	while i < items.size():
		pgs.append(Ui.rows(items.slice(i, i + per), pad_v))
		i += per
	if pgs.is_empty():
		pgs.append(Ui.vbox())
	return Ui.pager(pgs, clampi(start / per, 0, pgs.size() - 1))


# =====================================================================================================
#  pantalla principal
# =====================================================================================================

static func hub(ui: Node) -> void:
	var tab := clampi(int(sg("tab")), 0, 5)
	var hd: Dictionary = Career.hubData()
	_foot(ui, tab, hd.badges)
	match tab:
		0: _t0(ui, hd)
		1: _t1(ui, hd)
		2: _t2(ui)
		3: _t3(ui, hd)
		4: _t4(ui)
		5: CareerUiHubWorld.tab(ui)


## pie con las seis pestañas y tus iconos: el coche de tu equipo, el volante de tu categoría, tu casco y el escudo (tabIco)
static func _foot(ui: Node, tab: int, badges: Array) -> void:
	var cid: String = Career.CATCLS[Career.SV.cat]
	var liv := int(Career.SV.liv)
	var cw := 48 if cid == "kart" else 62
	var its := [
		{"txt": T("Carrera"), "icon": Svg.tab_tex(0, tab == 0)},
		{"txt": T("Coche"), "icon": Svg.car_web_tex(cid, liv), "icon_w": cw, "icon_h": cw, "icon_rot": -90},
		{"txt": T("Piloto"), "icon": Svg.volante_tex(cid), "icon_w": 48, "icon_h": 33},
		{"txt": T("Casco"), "icon": helm(Career.myHelm(), 40), "icon_w": 38, "icon_h": 32},
		{"txt": T("Equipo"), "icon": logo(Career.catTeams()[liv], 30), "icon_w": 28, "icon_h": 28},
		{"txt": T("Mundo"), "icon": Svg.tab_tex(5, tab == 5)}]
	for i in its.size():
		its[i]["badge"] = int(badges[i]) if i < badges.size() else 0
	ui.sc.set_foot(Ui.tabs(its, tab, func(i: int) -> void:
		Career.SG["tab"] = i
		ui.repaint()))


## cabecera con tu casco, nombre, categoría y equipo, ⚙, Guardar y Salir
static func _head(ui: Node, hd: Dictionary) -> Control:
	var sub: String = T(Career.CATS[Career.SV.cat].name) + " · " + str(hd.team.name)
	var h := Ui.drv_head(helm(Career.myHelm()), str(hd.name), sub, func() -> void: ui.go("Set"), Callable(), func() -> void: ui.go("Home"), flag(hd.nat))
	var links: Array = []
	_find_taps(h, links)
	for tp: Ui.Tap in links:
		var l := tp.get_child(0) as Label
		if l.text == "Guardar":
			l.text = T("Guardar")
			tp.pressed.connect(func() -> void:
				ui.save()
				l.text = T("Guardada ✓")
				var id := l.get_instance_id()   # la etiqueta puede haberse borrado al repintar: se busca por su id
				ui.get_tree().create_timer(1.2).timeout.connect(func() -> void:
					var o := instance_from_id(id)
					if o != null:
						(o as Label).text = T("Guardar")))
		elif l.text == "Salir":
			l.text = T("Salir")
	return h


static func _find_taps(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Ui.Tap and c.get_child_count() > 0 and c.get_child(0) is Label:
			out.append(c)
		else:
			_find_taps(c, out)


# =====================================================================================================
#  pestaña 0 · Carrera
# =====================================================================================================

static func _t0(ui: Node, hd: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	sc.add(_head(ui, hd))
	match str(hd.mode):
		"tp": _t0_tp(ui, hd)
		"ps": _t0_ps(ui, hd.ps)
		_: _t0_race(ui, hd)


## probador: sesiones de pruebas en lugar de carreras
static func _t0_tp(ui: Node, hd: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	sc.add(Ui.gain(hd.gain))
	sc.add(seg(ui, "c0t", ["Pruebas", "Ayuda"]))
	if int(sg("c0t")):
		sc.add(help_pn([hd.help]))
	elif not hd.done:
		var ti := int(hd.track)
		var mp := Ui.rbm(map_box(ti, 110), SECT)
		var row := Ui.hbox(8, [Ui.t(str(hd.trackName), "b6 17 e"), Ui.t(str(hd.note), "d7 17 ls.04 U")])
		(row.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Ui.btn(str(hd.btn), func() -> void: launch_test(ui, Career.ptest()))
		var kids := [Ui.eb(str(hd.eb)), Ui.grow(mp), row, Ui.margin(b, 0, 2, 0, 0)]
		if ui.args.has("simrace"):
			kids.append(Ui.btn("Simular (pruebas)", func() -> void: sim_test(ui, Career.ptest()), "", true, 9))
		sc.add(Ui.grow(Ui.pn(kids, "hero", 8)))
		return
	else:
		sc.add(Ui.pn([Ui.note(str(hd.note)), Ui.btn(str(hd.btn), func() -> void: ui.go("SeasonTP"))], "hero", 10))
	sc.add(Ui.sp(0))


## pretemporada del coche: elegir filosofía (st 0) y tests (st 1) — psHTML de la web
static func _t0_ps(ui: Node, p: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	if int(p.st) == 0:
		var cal: Array = []
		for c: Dictionary in p.cal:
			cal.append([c.r, c.txt, Color(str(c.col))])
		sc.add(Ui.pn([rbh(str(p.eb), str(p.title), str(p.races), T("carreras")), Ui.margin(Ui.note(bb(p.note)), 0, 6, 0, 6), Ui.psc(cal)], "hero"))
		var rws: Array = []
		for o: Dictionary in p.ops:
			var col := Color(str(o.col))
			var nums: Array = []
			for q in 4:
				nums.append([str(o.up[q]), Color(str(Career.ZCOL[Career.UPK[q]]))])
			var k: String = o.k
			var b: Control = null
			if str(o.btn) != "":
				b = Ui.plus(str(o.btn), func() -> void:
					Career.psdir(k)
					ui.repaint())
				_small_plus(b)
			rws.append(_upc(str(o.name) + (" ★" if o.rec else ""), str(o.sub), Ui.align(Ui.psu(nums), "l"), col, b, true))
		sc.add(Ui.pn([Ui.rows(rws)], "pn", 0, 2))
		sc.add(Ui.sp(0))
		return
	var ti := int(p.track)
	var gn: Array = p.gain
	var kids := [rbh(str(p.eb), str(p.trackName), "+2", T("desarrollo"), Ui.img(flag(Career.TRKNAT[ti]), 20, 14) if flag(Career.TRKNAT[ti]) else null),
		Ui.grow(Ui.rbm(map_box(ti), SECT, gn)), Ui.note(bb(p.note)), Ui.btn(str(p.btn), func() -> void: launch_test(ui, Career.pstest()))]
	if ui.args.has("simrace"):
		kids.append(Ui.btn("Simular (pruebas)", func() -> void: sim_test(ui, Career.pstest()), "", true, 9))
	sc.add(Ui.grow(Ui.pn(kids, "hero", 8)))
	var res: Array = []
	var pr: Array = Career.SV.ps.res
	for q in pr.size():
		var ok: bool = Career.tv(pr[q][3])
		res.append(T("Test ") + str(q + 1) + ": [b][color=" + ("#2fd16b" if ok else "#ff6b60") + "]" + T("batido" if ok else "no batido") + "[/color][/b]")
	var skip := Ui.lnk(str(p.skip), func() -> void:
		Career.psskip()
		ui.go("Career"), Ui.MUTE, 12.5)
	sc.add(Ui.hbox(10, [Ui.rich(" · ".join(res), "b4 12.5", Ui.MUTE), skip]))


static func _small_plus(b: Control) -> void:
	var l := b.get_child(0) as Label
	l.add_theme_font_size_override("font_size", roundi(13 * Ui.S))
	b.custom_minimum_size.x = 58 * Ui.S


## fila con filo de color: título, texto, algo debajo (niveles) y un botón a la derecha (.upc)
static func _upc(title: String, desc: String, under: Control, col: Color, btn: Control, show_desc: bool) -> Control:
	var txt := Ui.vbox(0, [Ui.t(title, "d7 15.5/1.2 ls.03 U", col), Ui.t(desc, "b4 11.5 e", Ui.MUTE) if show_desc and desc != "" else null, Ui.margin(under, 0, 4, 0, 0)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pv := 7.0 if show_desc else 5.0
	var s := Ui.st([], 0, Ui.NONE, [10, pv, 0, pv])
	s.edges = [[3 * Ui.S, 0.0, col]]
	return Ui.box(s, Ui.hbox(12, [txt, btn]))


## la carrera de la ronda: circuito, botón de correr, tira de la temporada y duelo en la clasificación
static func _t0_race(ui: Node, hd: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	var pg := int(sg("c0"))
	var ti := int(hd.track)
	sc.add(Ui.gain(hd.gain, "slim"))
	sc.add(seg(ui, "c0", ["Carrera", "Circuito", "Campeonato"]))
	if pg == 0:
		var fl := flag(Career.TRKNAT[ti])
		var mp_box := map_box(ti)
		var info: Array = hd.info
		var stats := [[str(Svg.trackMap_n.get(ti, "–")), T("curvas")], info[1], info[2]]
		var kids := [rbh(str(hd.round), str(hd.trackName), str(hd.laps), T("vueltas"), Ui.img(fl, 20, 14) if fl else null), Ui.grow(Ui.rbm(mp_box, SECT, stats))]
		if hd.home:
			var right: Control
			if hd.sphOn:
				right = Ui.t(str(hd.sphBtn), "d7 15 ls.04 U", Ui.OK)
			else:
				var lk := Ui.lnk(str(hd.sphBtn), func() -> void:
					if Career.sph():
						ui.repaint(), Color("#ffcc00"))
				lk.disabled = not hd.sphOK
				right = lk
			var l := Ui.t(nofl(str(hd.homeTxt)), "b4 14 e", Ui.MUTE)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			kids.append(Ui.hbox(6, [Ui.img(flag(hd.nat), 15.5, 11) if flag(hd.nat) else null, l, right]))
		if int(hd.inj) > 0:
			kids.append(Ui.note(bb(hd.injTxt), Ui.BAD))
			kids.append(Ui.btn(str(hd.btn), func() -> void: ui.go("SimRes"), "", true))
		else:
			var txt: String = hd.btn
			var qm = Career.qMid()
			if Career.qKept() == null and qm != null and qm.get("qs") is Dictionary:
				txt += " · " + _qname(qm.qs)
			kids.append(Ui.margin(Ui.btn(txt, func() -> void: launch_race(ui)), 0, 2, 0, 0))
			if ui.args.has("simrace"):
				kids.append(Ui.btn("Simular (pruebas)", func() -> void: sim_race(ui), "", true, 9))
		sc.add(Ui.grow(Ui.pn(kids, "hero", 8)))
		var strip: Array = []
		for s: Dictionary in hd.strip:
			strip.append([s.r, s.txt, ("p" + str(s.pod)) if int(s.pod) > 0 else ("dn" if s.done else ("now" if s.now else ""))])
		sc.add(Ui.ssn(strip))
		sc.add(_duel(hd))
	elif pg == 1:
		var zn := zone_axis(ti)
		sc.add(Ui.grow(Ui.pn([Ui.grow(Ui.rbm(map_box(ti, 56, zn)))], "hero")))
		var ck: Dictionary = Career.circKeys()
		var wr: PackedStringArray = str(ck.wear).split(" ", false, 1)
		var hdr := Ui.hbox(8, [Ui.t(str(ck.title), "d8 16 ls.03 U e"), Ui.t(wr[0], "b4 12", Ui.MUTE), Ui.t(wr[1] if wr.size() > 1 else "", "d7 13 U")])
		(hdr.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rws: Array = []
		for q in ck.rows.size():
			var r: Dictionary = ck.rows[q]
			var right := Ui.vbox(1, [Ui.align(Ui.tagbox(str(r.tag), Color.WHITE if q == 0 else Color(1, 1, 1, 0.999), q == 0), "r"), Ui.t(str(r.gain), "b4 11 r", Ui.MUTE)])
			rws.append(Ui.ckr(q + 1, str(r.n), str(r.sub), Color(str(r.zcol)), right))
		var kids2 := [hdr, Ui.rows(rws, 5)]
		if str(ck.tip) != "":
			kids2.append(Ui.line())
			kids2.append(Ui.margin(Ui.note(_tip_bb(str(ck.tip)), Ui.SOFT), 0, 8, 0, 0))
		sc.add(Ui.pn(kids2, "pn", 6, 10))
	else:
		sc.add(seg(ui, "c0s", ["Pilotos", "Equipos"]))
		var rows: Array = []
		var me := -1
		if int(sg("c0s")):
			for r: Dictionary in Career.teamStanding():
				if r.me:
					me = rows.size()
				rows.append(Ui.trow_lg(r.k, logo(r.team), str(r.team.name), str(r.drivers), r.p, r.me))
		else:
			for r: Dictionary in Career.standingRows():
				if r.me:
					me = rows.size()
				rows.append(Ui.trow_lg(r.k, logo(r.team), str(r.name), str(r.team.name), r.p, r.me))
		var key := str(sc.size)
		var per := cn if cn_key == key else 7
		var pn := Ui.pn([tpager(rows, per, me, false)], "pn", 0, 7)
		sc.add(pn)
		if cn_key != key:
			_fit_rows.call_deferred(ui, pn, key)


## Campeonato: la lista se estira hasta ocupar el hueco que quede (se mide una vez por tamaño de pantalla, como en la web)
static func _fit_rows(ui: Node, pn: Control, key: String) -> void:
	await ui.get_tree().process_frame
	if not is_instance_valid(pn) or not pn.is_inside_tree():
		return
	var sc: Ui.Screen = ui.sc
	var free: float = sc.scroll.size.y - sc.pad.get_combined_minimum_size().y
	var rh := 44.0 * Ui.S
	var row := _first_row(pn)
	if row != null:
		rh = row.size.y + Ui.S
	var n := clampi(7 + floori((free - 4.0 * Ui.S) / rh), 5, 16)
	cn_key = key
	if n != cn:
		cn = n
	if n != 7 and ui.cur == "Career":
		ui.repaint()


static func _first_row(n: Node) -> Control:
	for c in n.get_children():
		if c is Control and (c as Control).has_meta("val"):
			return c
		var r := _first_row(c)
		if r != null:
			return r
	return null


## nombre de la tanda de clasificación a medias (QNAMES de la web)
static func _qname(qs: Dictionary) -> String:
	var names := {"f1": ["Q1", "Q2", "Q3"], "indy": ["Grupo 1", "Fast 12", "Fast 6"], "oval": ["Clasificación"], "one": ["Clasificación"]}
	var l: Array = names.get(str(qs.get("fmt", "one")), ["Clasificación"])
	return T(l[clampi(int(qs.get("stage", 0)), 0, l.size() - 1)])


## pone en blanco y negrita el nombre de la mejora dentro del consejo del circuito
static func _tip_bb(tip: String) -> String:
	var a := tip.find(": ")
	var b := tip.find(" · ")
	if a < 0 or b < a:
		return bb(tip)
	return bb(tip.substr(0, a + 2)) + "[b][color=#ffffff]" + bb(tip.substr(a + 2, b - a - 2)) + "[/color][/b]" + bb(tip.substr(b))


## duelo en la clasificación: quién tienes delante y detrás
static func _duel(hd: Dictionary) -> Control:
	var st: Array = hd.standing
	var my := int(hd.pos) - 1
	var ink := "[color=#f3f4f6][b]"
	if int(Career.SV.race) == 0:
		return Ui.duel("[color=#2fd16b]●[/color] " + ink + T("Empieza la temporada") + "[/b][/color]", bb(hd.duel[1]))
	var a := ""
	if my > 0:
		a = "[color=#2fd16b]▲[/color] " + bb(st[my - 1].name) + " " + ink + "+" + str(st[my - 1].p - st[my].p) + " pts[/b][/color]"
	else:
		a = "[color=#2fd16b]★[/color] " + ink + T("Líder del campeonato") + "[/b][/color]"
	var b := ""
	if my + 1 < st.size():
		b = "[color=#ff6b60]▼[/color] " + bb(st[my + 1].name) + " " + ink + "−" + str(st[my].p - st[my + 1].p) + " pts[/b][/color]"
	return Ui.duel(a, b)


## eje de la carrera para el mapa por zonas del coche (center, AMAX y VMAX de la web), en unidades de la web
static func zone_axis(ti: int) -> Dictionary:
	var tr: Track = Game.line(ti)
	var c: Dictionary = Game.cls(Career.clsIdx(Career.SV.cat))
	var u: float = Track.U
	var xs := PackedFloat64Array()
	var ys := PackedFloat64Array()
	var ks := PackedFloat64Array()
	for i in tr.n:
		xs.append(tr.cx[i] / u)
		ys.append(tr.cy[i] / u)
		ks.append(tr.k[i] * u)
	return {"x": xs, "y": ys, "k": ks, "len": tr.length / u, "amax": float(c.amax), "vmax": float(c.vmax) * float(Career.CATS[Career.SV.cat].get("kv", 1))}


# =====================================================================================================
#  correr: carrera, tests y resultados de pruebas
# =====================================================================================================

## ACT.crace: lanza la carrera de la ronda. La escena de pista (main.tscn) hace clasificación → estrategia → carrera con
## la configuración de Career.careerRace(), guarda SV.qmid/SV.qres/pole ella sola y al acabar vuelve a esta escena;
## el resultado queda en Game.race_cfg.result y Game.career_screen dice qué pantalla abrir («Results»).
static func launch_race(ui: Node) -> void:
	var cfg: Dictionary = Career.careerRace()
	cfg["kv"] = Career.CATS[Career.SV.cat].get("kv", 1)
	cfg["on_done"] = ui.SELF
	cfg["on_quit"] = ui.SELF
	Game.race_cfg = cfg
	Game.career_screen = "Results"
	Game.goto("res://scenes/main.tscn")


## tests (probador, pretemporada): vuelta lanzada en la pista y vuelta a la pantalla «Test» (Career.showTest(result.time))
static func launch_test(ui: Node, cfg: Variant) -> void:
	if not (cfg is Dictionary):
		return
	cfg["kv"] = Career.CATS[Career.SV.cat].get("kv", 1)
	cfg["on_done"] = ui.SELF
	cfg["on_quit"] = ui.SELF
	Game.race_cfg = cfg
	Game.career_screen = "Test"
	Game.goto("res://scenes/main.tscn")


## botón de pruebas (--simrace): inventa un resultado de carrera con el mismo formato que race.result() y sigue el flujo
static func sim_race(ui: Node) -> void:
	var cfg: Dictionary = Career.careerRace()
	var n: int = Career.NCARS()
	var sc: Array = [{"di": 0, "v": Career.myVal() + (randf() - 0.5) * 30.0}]
	for r: Dictionary in cfg.rivals:
		sc.append({"di": int(r.di), "v": float(Career.dAvg(r.d)) + (randf() - 0.5) * 22.0})
	sc.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.v > b.v)
	var ord: Array = []
	var gp := 1 + randi() % n
	for k in sc.size():
		var out := "Accidente" if k == sc.size() - 1 and randf() < 0.5 else ""
		ord.append({"di": sc[k].di, "out": out, "best": 60.0 + k * 0.11 + randf() * 0.3, "led": 3 if k == 0 else 0, "pen": 0, "deslots": 0, "stops": 0, "crI": 0.003,
			"time": ("%.2f s" % (300.0 + randf() * 5.0)) if k == 0 else "+%.2f" % (k * 1.37)})
	cfg["result"] = {"ord": ord, "ctx": {"gp": gp, "wet": false, "sc": 0}, "gp": gp, "mode": "career", "sim": true}
	Game.race_cfg = cfg
	ui.go("Results")


static func sim_test(ui: Node, cfg: Variant) -> void:
	if not (cfg is Dictionary):
		return
	var tg := float(cfg.get("target", 60.0))
	var tm := tg * (0.985 + randf() * 0.03)
	cfg["result"] = {"time": tm, "best": tm, "mode": "test", "sim": true}
	Game.race_cfg = cfg
	ui.go("Test")


# =====================================================================================================
#  pestaña 1 · Coche
# =====================================================================================================

## caja del coche con sus zonas iluminadas, etiquetas con el nivel y tu dorsal (carbox cxz + carZones de la web)
class ZoneBox extends Control:
	var car: Texture2D
	var car_w := 220.0
	var L := 132.0
	var tw := 0.145
	var lv := {}
	var tc := Color.WHITE
	var plate: Control
	var _bg: Panel
	var _car: TextureRect
	var _zn: TextureRect
	var _labs: Array = []
	var _sz := Vector2.ZERO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		custom_minimum_size.y = 84 * Ui.S

	func _ready() -> void:
		_bg = Panel.new()
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bg.add_theme_stylebox_override("panel", Ui.st([Ui.rad(0.5, 0.55, 0.7, 0.7, [[0.0, Ui.mix(tc, 0.34)], [1.0, Ui.mix(tc, 0.0)]])], 8))
		add_child(_bg)
		_car = TextureRect.new()
		_car.texture = car
		_car.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_car.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_car.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_car)
		_zn = TextureRect.new()
		_zn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_zn.stretch_mode = TextureRect.STRETCH_SCALE
		_zn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_zn.material = m
		add_child(_zn)
		if plate:
			add_child(plate)
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		if size.x < 4 or size.y < 4 or size == _sz:
			return
		_sz = size
		var cw := car_w * Ui.S
		_car.size = Vector2(cw, cw)
		_car.position = (size - _car.size) * 0.5
		var W := size.x / Ui.S
		var H := size.y / Ui.S
		var z: Dictionary = Svg.carZones(W, H, L, tw, lv)
		_zn.texture = Svg.tex(z.svg, Svg.DPI)
		_zn.size = size
		for l in _labs:
			l.queue_free()
		_labs.clear()
		for lb: Dictionary in z.lab:
			var col := Color(str(lb.col))
			var s := Ui.st([Ui.solid(Color(10 / 255.0, 12 / 255.0, 16 / 255.0, 0.72))], 3, Ui.NONE, [6, 2, 6, 1])
			s.edges = [[2 * Ui.S, 0.0, col]]
			var b := Ui.box(s, Ui.hbox(4, [Ui.t(Game.T(str(lb.txt)), "d7 10 ls.08 U", Ui.SOFT), Ui.t(str(lb.lvl), "d7 12", col)]))
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(b)
			var ms := b.get_combined_minimum_size()
			b.size = ms
			b.position = Vector2((size.x - ms.x - 6 * Ui.S) if lb.right else 6 * Ui.S, (size.y - ms.y - 4 * Ui.S) if lb.bottom else 4 * Ui.S)
			_labs.append(b)
		if plate:
			var ps := plate.get_combined_minimum_size()
			plate.size = ps
			plate.position = Vector2((size.x - ps.x) * 0.5, size.y - ps.y - 3 * Ui.S)


## cabecera de equipo de las cajas .pn.hero.cx: escudo, categoría sobre el color del equipo, nombre y cifra grande
static func cxh(tm: Dictionary, cat: String, big: String, label: String) -> Control:
	var tc := Color(str(tm.col))
	return rbh(cat, str(tm.name), big, label, null, tc, ink_on(tc), Ui.MUTE, Ui.img(logo(tm, 44), 44, 44))


static func _t1(ui: Node, _hd: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	var cd: Dictionary = Career.carData()
	var pg := int(sg("c1"))
	var bd: Array = Career.tabBadges()
	sc.add(Ui.top(str(cd.title), tag(str(cd.tag))))
	sc.add(seg(ui, "c1", ["Mejoras", "Equipos", "Ayuda"], [bd[1], 0, 0]))
	if pg == 0:
		var tm: Dictionary = cd.team
		var cid: String = Career.CATCLS[Career.SV.cat]
		var zb := ZoneBox.new()
		zb.car = Svg.car_web_tex(cid, int(Career.SV.liv))
		zb.car_w = 167.0 if cid == "kart" else 220.0
		zb.L = 96.0 if cid == "kart" else (118.0 if cid == "gt" else 132.0)
		zb.tw = 0.27 if cid == "kart" else (0.17 if cid == "gt" else 0.145)
		zb.lv = Career.SV.up
		zb.tc = Color(str(tm.col))
		zb.plate = Ui.hbox(5, [Ui.img(Svg.num_tex(str(Career.SV.get("num", "27")), Career.SV.get("ns"), 22), 15, 15), Ui.t(str(Career.SV.name), "d7 10 ls.1 U", Ui.MUTE)])
		var gn: Array = cd.gain
		if low():
			gn = gn.slice(0, 2)
		var hero := Ui.pn([cxh(tm, str(cd.cat), str(cd.dev), T("puntos")), Ui.grow(Ui.rbm(zb, [], gn))], "hero", 8, 10)
		hero.custom_minimum_size.y = 128 * Ui.S
		sc.add(Ui.grow(hero))
		if str(cd.note) != "":
			sc.add(Ui.note(bb(cd.note), Color("#ffd43a")))
		var nx: PackedStringArray = str(cd.next).split(": ", true, 1)
		var rws: Array = [Ui.margin(Ui.hbox(4, [Ui.t(nx[0] + ":", "b4 12", Ui.MUTE), Ui.t(nx[1] if nx.size() > 1 else "", "d7 13 U e")]), 0, 6, 0, 2)]
		for u: Dictionary in cd.ups:
			var k: String = u.k
			var col := Color(str(u.col))
			var b := Ui.plus(str(u.btn), func() -> void:
				if Career.up(k):
					ui.repaint(), not u.dis, 42)
			if u.rec and not u.dis:
				var st := b.get_theme_stylebox("panel") as UiStyle
				st.ring = [2 * Ui.S, Color.WHITE]
			rws.append(_upc(str(u.n) + (" ★" if u.rec else ""), str(u.sub), Ui.lv(int(u.lvl), 5, col, 8), col, b, not low()))
		sc.add(Ui.pn([Ui.rows(rws)], "pn", 0, 4))
	elif pg == 1:
		var hdr := Ui.hbox(3, [Ui.t(T("Nivel de cada coche"), "d6 10.5 ls.08 U", Ui.MUTE)])
		(hdr.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for u in Career.UPS:
			var l := Ui.t(T(str(u[1])).substr(0, 3), "d7 9.5 ls.04 U c", Color(str(Career.ZCOL[u[0]])))
			l.custom_minimum_size.x = 22 * Ui.S
			hdr.add_child(l)
		hdr.add_child(Ui.gap(26, 0))
		var rows: Array = []
		for r: Dictionary in cd.rows:
			var nums: Array = []
			for q in 4:
				nums.append([str(r.u[q]), Color(str(Career.ZCOL[Career.UPK[q]]))])
			var tot := Ui.t(str(r.n), "b7 13.5 r", Ui.GOLD if r.me else Ui.INK)
			tot.custom_minimum_size.x = 26 * Ui.S
			var nm := Ui.t(str(r.t.name), ("b7" if r.me else "b6") + " 13.5 e", Ui.GOLD if r.me else Ui.INK)
			rows.append(Ui.trow(r.k, Ui.hbox(9, [Ui.img(logo(r.t), 24, 24), nm]), Ui.hbox(0, [Ui.psu(nums), tot]), r.me))
		sc.add(Ui.pn([hdr, Ui.tb(rows)], "pn", 3, 7))
	else:
		var notes: Array = []
		for u: Dictionary in cd.ups:
			notes.append("[b][color=" + str(u.col) + "]" + bb(u.n) + ".[/color][/b] " + bb(u.help) + ".")
		notes.append(bb(cd.help))
		sc.add(help_pn(notes))
	if pg != 0:
		sc.add(Ui.sp(0))


# =====================================================================================================
#  pestaña 2 · Piloto
# =====================================================================================================

static func _t2(ui: Node) -> void:
	var sc: Ui.Screen = ui.sc
	var pd: Dictionary = Career.pilotData()
	var pg := mini(5, int(sg("c2")))
	var ns: Dictionary = pd.ns
	var num: String = pd.num
	var fl := flag(Career.SV.get("nat", "ES"))
	sc.add(Ui.drv(helm(Career.myHelm()), str(pd.name), nofl(str(pd.sub)), Ui.img(Svg.num_tex(num, ns, 44), 44, 44), 23, 50, Ui.img(fl, 15.5, 11) if fl else null))
	sc.add(seg(ui, "c2", ["Ficha", "Dorsal", "Camino", "Vitrina", "Logros", "Ayuda"], [], 5))
	match pg:
		0:
			var dv := float(pd.dv)
			var kids := [rbh(T("Valoración"), str(pd.level), str(pd.val), nofl(str(pd.dvTxt)), null, Ui.ACC, Color.WHITE, Ui.OK if dv > 0 else (Ui.BAD if dv < 0 else Ui.MUTE)),
				Ui.margin(Ui.bar(float(pd.bar) / 100.0, Ui.ACC, 7), 0, 8, 0, 0)]
			if str(pd.reqTxt) != "":
				kids.append(Ui.margin(Ui.note(bb(pd.reqTxt)), 0, 4, 0, 0))
			sc.add(Ui.pn(kids, "hero"))
			sc.add(Ui.gain(pd.gain))
			sc.add(Ui.pn([Ui.meter(T("Afición"), float(pd.fans) / 100.0, str(pd.fans), Color("#ffb300")), Ui.meter(T("Equipo"), float(pd.teamRep) / 100.0, str(pd.teamRep)),
				Ui.kvs([[T("Personalidad"), str(pd.persona)], [T("Rivales"), str(pd.rivals)], [T("Trayectoria"), str(pd.career)]])], "pn", 6))
		1:
			var row := Ui.hbox(18, [Ui.img(Svg.num_tex(num, ns, 96), 96, 96), Ui.img(helm(Career.myHelm(), 84), 84, 71)])
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			sc.add(Ui.pn([row], "hero", 0, 8))
			sc.add(Ui.pn([num_ctl(ns, num, func(k: String, v: Variant) -> void:
				Career.nset(k, v)
				ui.repaint())]))
		2:
			var st: Array = pd.steps
			sc.add(_step(st[0]))
			sc.add(_step(st[1]))
			sc.add(Ui.fork([_step(st[2]), _step(st[3]), _step(st[4])]))
			var hr: Array = pd.hist
			if not hr.is_empty():
				var rows: Array = []
				for h: Array in hr:
					rows.append(Ui.trow(h[0], Ui.t(str(h[1]), "b4 13.5 e"), h[2]))
				sc.add(Ui.pn([tpager(rows, 4)], "pn", 0, 7))
		3:
			sc.add(Ui.grow(vitrina(pd.vitrina)))
			return
		4:
			sc.add(ach_view(pd.ach))
		_:
			var notes: Array = []
			for n in pd.help:
				notes.append(bb(n))
			sc.add(help_pn(notes))
	sc.add(Ui.sp(0))


static func _step(s: Dictionary, size := 16.0) -> Control:
	return Ui.step(str(s.name), str(s.sub), str(s.state), size)


## controles del dorsal (numCtl): diez estilos y los colores del número y del borde. cb(k, v) con k: s, a, b
static func num_ctl(ns: Dictionary, num: String, cb: Callable) -> Control:
	var kids: Array = []
	var w := 26.0 + 16.0 * Ui.D()
	for i in Career.NSTY.size():
		var tx := Svg.num_tex(num, {"s": i, "a": ns.get("a", "#ffffff"), "b": ns.get("b", "#16181c")}, 30)
		var b := Ui.ht(Ui.img(tx, w, w), "", i == int(ns.get("s", 0)), cb.bind("s", i))
		kids.append(b)
	var col := Ui.vbox(0, [Ui.grid(5, kids, 6)])
	for q: Array in [["a", "Color del número"], ["b", "Color del borde o la placa"]]:
		var k: String = q[0]
		var cols: Array = []
		var sel := -1
		for i in Career.HCOL.size():
			cols.append(Color(str(Career.HCOL[i])))
			if str(Career.HCOL[i]) == str(ns.get(k, "")):
				sel = i
		col.add_child(Ui.margin(Ui.eb(T(q[1])), 0, 8, 0, 5))
		col.add_child(Ui.sw(cols, sel, func(i: int) -> void: cb.call(k, Career.HCOL[i])))
	return col


## vitrina de trofeos (vitrina de la web)
static func vitrina(v: Dictionary) -> Control:
	var ch: Array = []
	for c: Dictionary in v.champs:
		ch.append([Svg.cup_tex("g", true), str(c.txt)])
	var wins: Array = []
	for w: Dictionary in v.wins:
		wins.append([Svg.cup_tex("g"), str(w.txt)])
	var pods: Array = []
	if int(v.p2):
		pods.append([Svg.cup_tex("s"), str(v.p2txt)])
	if int(v.p3):
		pods.append([Svg.cup_tex("b"), str(v.p3txt)])
	if v.any:
		pods.append([helm(Career.myHelm(), 38), str(v.name)])
	return Ui.vit([[T("Campeonatos"), ch], [T("Victorias"), wins], [T("Podios"), pods]], 44)


## lista de logros (achView de la web)
static func ach_view(a: Dictionary) -> Control:
	var cup := Svg.cup_tex("g")
	var items: Array = []
	for r: Dictionary in a.rows:
		items.append(Ui.achr(cup, str(r.n), str(r.d), str(r.prize), r.on))
	return Ui.pn([Ui.kv(T("Logros desbloqueados"), str(a.n) + T(" de ") + str(a.total)), Ui.line(), lpager(items, 4, true, 60, 8)], "pn", 5, 6)


# =====================================================================================================
#  pestaña 3 · Casco y patrocinadores
# =====================================================================================================

static func _t3(ui: Node, hd: Dictionary) -> void:
	var sc: Ui.Screen = ui.sc
	var sd: Dictionary = Career.sponsorData()
	var h: Dictionary = sd.helm
	var pg := mini(3, int(sg("c3")))
	sc.add(Ui.top(T("Casco"), tag(str(sd.tag))))
	var hi := Ui.img(helm(h, 134), 134, 113)
	sc.add(Ui.pn([Ui.align(hi, "c")], "hero", 0, 6))
	sc.add(seg(ui, "c3", ["Diseño", "Colores", "Visera", "Patroc."], [0, 0, 0, hd.badges[3]], 3))
	if pg < 3:
		sc.add(Ui.pn([helm_ctl(h, pg, func(k: String, v: Variant) -> void:
			Career.hset(k, v)
			ui.repaint(), func(i: int) -> void:
			Career.SG["hk"] = i
			ui.repaint())]))
	else:
		var items: Array = []
		for r: Dictionary in sd.rows:
			var n: String = r.n
			var em := Ui.hbox(8, [Ui.img(Svg.blogo_tex(n, 12), 0), Ui.t(str(r.loy), "d7 11 ls.04", Ui.OK) if str(r.loy) != "" else null])
			_natural(em.get_child(0) as TextureRect)
			var left := Ui.vbox(3, [Ui.align(em, "l"), Ui.t(str(r.sub), "b4 12.5 e", Ui.MUTE), Ui.t(str(r.sub2), "b4 12.5 e", Ui.SOFT)])
			left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var lk := Ui.lnk(str(r.btn), func() -> void:
				Career.psp(n)
				ui.repaint(), Ui.BAD if r.on else (Ui.OK if not r.dis else Ui.MUTE))
			lk.disabled = r.dis
			items.append(Ui.hbox(8, [left, lk]))
		sc.add(Ui.pn([lpager(items, 3 + maxi(0, floori((css_h() - 640.0) / 75.0)), false, 60, 6)], "pn", 0, 4))
	sc.add(Ui.sp(0))


## un logotipo de marca a su tamaño natural (las texturas de Svg van a DPI px por px de la web)
static func _natural(r: TextureRect) -> void:
	if r.texture:
		r.custom_minimum_size = Vector2(r.texture.get_width(), r.texture.get_height()) / Svg.DPI * Ui.S


## controles del casco (helmCtl): 0 diseño, 1 colores, 2 visera. cb(k, v) con k: p, v, a, b, c · pick(i) elige la zona de color
static func helm_ctl(h: Dictionary, part: int, cb: Callable, pick: Callable) -> Control:
	if part == 0:
		var per := 12 if Ui.D() >= 0.55 else 8
		var np: int = Career.HPAT.size()
		var cur := int(h.get("p", 0))
		var pgs: Array = []
		var i := 0
		while i < np:
			var g := Ui.grid(4, [], 6)
			var a := i
			var fill := func() -> void:
				if g.get_child_count() > 0 or not g.visible:
					return
				for j in range(a, mini(a + per, np)):
					var tx := Svg.helmet_tex({"a": h.a, "b": h.b, "c": h.get("c", "#f3f4f6"), "p": j, "v": int(h.get("v", 0)), "sp": []}, 56, 2)
					var b := Ui.ht(tx, T(str(Career.HPAT[j])), j == cur, cb.bind("p", j))
					b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					g.add_child(b)
			g.visibility_changed.connect(fill)
			g.ready.connect(fill)
			pgs.append(g)
			i += per
		return Ui.pager(pgs, cur / per, 7)
	if part == 1:
		var hk := clampi(int(sg("hk")), 0, 2)
		var kk: String = ["a", "b", "c"][hk]
		var its: Array = []
		for q: Array in [["a", "Base"], ["b", "Dibujo"], ["c", "Detalle"]]:
			its.append([T(q[1]), Color(str(h.get(q[0], "#f3f4f6")))])
		var cols: Array = []
		var sel := -1
		for j in Svg.HCOL2.size():
			cols.append(Color(str(Svg.HCOL2[j])))
			if str(Svg.HCOL2[j]) == str(h.get(kk, "#f3f4f6")):
				sel = j
		return Ui.vbox(8, [Ui.hsl(its, hk, pick), Ui.pal(cols, sel, func(j: int) -> void: cb.call(kk, Svg.HCOL2[j]))])
	var kids: Array = []
	for j in Career.HVIS.size():
		var v: Array = Career.HVIS[j]
		var vs := Ui.st([Ui.lin(160, [[0.0, Color(str(v[2]))], [0.72, Color(str(v[1]))], [1.0, Color(str(v[1]))]])], 9)
		vs.edges = [[0.0, 2 * Ui.S, Color(1, 1, 1, 0.35)]]
		var vz := Ui.box(vs)
		vz.custom_minimum_size = Vector2(44, 18) * Ui.S
		kids.append(Ui.ht(Ui.margin(Ui.align(vz, "c"), 0, 2, 0, 3), T(str(v[0])), j == int(h.get("v", 0)), cb.bind("v", j)))
	return Ui.grid(5, kids, 6)


# =====================================================================================================
#  pestaña 4 · Equipo y estilo de vida
# =====================================================================================================

static func _t4(ui: Node) -> void:
	var sc: Ui.Screen = ui.sc
	var td: Dictionary = Career.teamData()
	var pg := int(sg("c4"))
	sc.add(Ui.top(T("Equipo"), tag(str(td.tag))))
	sc.add(seg(ui, "c4", ["Equipo", "Estilo de vida", "Ayuda"]))
	if pg == 0:
		var tm: Dictionary = td.team
		var tc := Color(str(tm.col))
		var tp: bool = Career.on("tp")
		var gn: Array = td.gain.duplicate(true)
		if str(td.relCol) != "":
			gn[2].append(Ui.OK if str(td.relCol) == "ok" else Ui.BAD)
		if low():
			gn = gn.slice(0, 2)
		var duel := _tmv({"helmet": helm(Career.myHelm(), 54), "name": td.me.name, "sub": td.me.sub, "pts": td.me.pts, "me": true},
			{"helmet": helm(td.mate.helm, 54), "name": td.mate.name, "sub": td.mate.sub, "pts": td.mate.pts}, str(td.diff), float(td.bar) / 100.0, tc, tp)
		var hero := Ui.pn([cxh(tm, str(td.cat), str(td.tpos), str(td.tposSub)), Ui.grow(Ui.rbm(duel, [], gn))], "hero", 8, 10)
		hero.custom_minimum_size.y = 128 * Ui.S
		sc.add(Ui.grow(hero))
		sc.add(_gain_g2(td.gain2))
		var sp: Array = td.sponsors
		var hdr := Ui.hbox(8, [Ui.eb(str(td.spTitle)), Ui.t(str(td.spPay), "d7 11.5 ls.09 U", Ui.INK)])
		(hdr.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kids := [hdr]
		if not sp.is_empty():
			var others: Array = []
			for i in range(1, sp.size()):
				others.append(Svg.blogo_tex(str(sp[i][0]), 10.5))
			var txt := bb(td.spMain)
			if str(td.spObj) != "" and Career.SV.get("ct") != null and not tp:
				txt += "\n[color=#2fd16b]" + bb(td.spObj) + "[/color]"
			kids.append(Ui.spz(Svg.blogo_tex(str(sp[0][0]), 17), txt, others))
		if str(td.bonus) != "" and not low():
			kids.append(Ui.kv(T("Primas"), str(td.bonus)))
		sc.add(Ui.pn(kids, "pn", 4, 8))
		var b := Ui.btn(str(td.train), func() -> void:
			if Career.train():
				ui.repaint(), "", true)
		b.disabled = td.trainDis
		wrap_btn(b)
		sc.add(b)
	elif pg == 1:
		var ld: Dictionary = Career.lifeData()
		var av := css_h() - 169.0
		var n := clampi(floori((av - 60.0) / 124.0), 2, 4)
		var art := clampf((av - (66.0 if n < 4 else 18.0)) / n - 72.0, 54.0, 100.0)
		var cards: Array = []
		var n_own := 0
		for r: Dictionary in ld.rows:
			var k: String = r.k
			n_own += 1 if r.own else 0
			cards.append(Ui.lfc(Svg.foto("vida/" + k), _price(str(r.price)), str(r.n), r.chips, r.own, not r.dis, func() -> void:
				if Career.buy(k):
					ui.repaint(), art + 3.0))
		cards.append(Ui.lfc_sum(T("Mantenimiento"), str(ld.upkeep), str(ld.upkeepSub), n_own, ld.rows.size()))
		var pgs: Array = []
		var i := 0
		while i < cards.size():
			pgs.append(Ui.grid(2, cards.slice(i, i + n * 2), 8))
			i += n * 2
		sc.add(Ui.pager(pgs))
	else:
		var notes: Array = []
		for t in td.help:
			notes.append(bb(t))
		sc.add(help_pn(notes, T("Fotos del estilo de vida, con licencia CC BY 2.0 (recortadas): Hans Westbeek, ucniss, o5com, Ines Hegedus-Garcia, Bianca Moraes, GrapevineTxOnline.com y Kyle West (Flickr / Open Images).")))
	if pg != 0:
		sc.add(Ui.sp(0))


## precio corto para la etiqueta de la foto: los millones como «2,50 M€» (eur de la web ya lo hace si procede)
static func _price(p: String) -> String:
	return p


## cifras en línea con el rótulo debajo (.gain.slim.g2)
static func _gain_g2(items: Array) -> Control:
	var row := Ui.hbox(8)
	for it: Array in items:
		var s := Ui.st([Ui.lin(180, [Color("#272c37"), Color("#1b1f27")])], 10, Ui.NONE, [10, 6, 10, 5])
		s.edges = [[0.0, 2 * Ui.S, Color(225 / 255.0, 6 / 255.0, 0, 0.8)]]
		s.shadows = [[0.0, 6 * Ui.S, 14 * Ui.S, Color(0, 0, 0, 0.25)]]
		var b := Ui.box(s, Ui.vbox(0, [Ui.t(str(it[0]), "d8 17.5/1.15 U"), Ui.t(str(it[1]), "b4 11.5 e", Ui.MUTE)]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	return row


## duelo con tu compañero (.tmv): como Ui.tmv, pero sin puntos ni barra cuando eres probador y sin la línea gris en pantallas bajas
static func _tmv(a: Dictionary, b: Dictionary, mid: String, frac: float, col: Color, tp: bool) -> Control:
	var mk := func(d: Dictionary) -> VBoxContainer:
		var me := bool(d.get("me", false))
		var v := Ui.vbox(0, [Ui.img(d.get("helmet"), 54, 46), Ui.margin(Ui.t(str(d.get("name", "")), "d8 15/1.1 ls.03 U c e", Ui.YEL if me else Ui.INK), 0, 2, 0, 0),
			Ui.t(str(d.get("sub", "")), "b4 11 c", Ui.MUTE) if not low() or tp else null, Ui.margin(Ui.t(str(d.get("pts", "")), "d8 24/1 c"), 0, 3, 0, 0) if not tp else null])
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.modulate.a = 1.0 if me else 0.82
		return v
	var x: Control = null
	if not tp:
		x = Ui.align(Ui.box(Ui.st([Ui.solid(Color(1, 1, 1, 0.06))], 4, Ui.NONE, [6, 2]), Ui.t(mid, "d8 15", Ui.MUTE)), "cm")
	var row := Ui.hbox(4, [mk.call(a), x, mk.call(b)])
	var bar := Ui.bar(frac, col, 5, Color(1, 1, 1, 0.14))
	var v2 := Ui.vbox(6, [row, Ui.margin(bar, 6, 0, 6, 0) if not tp else null])
	v2.alignment = BoxContainer.ALIGNMENT_CENTER
	return Ui.margin(v2, 6, 8, 6, 8)
