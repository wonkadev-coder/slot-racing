class_name CareerUiFlow
## Pantallas de flujo del modo Trayectoria (todo lo que no es la pantalla principal), iguales a las de la web:
##   "New" piloto nuevo · "Pre" jornada de pruebas / ofertas / tests y ofertas (lo que diga Career.preData) ·
##   "Test" resultado de un test · "Contract" contrato · "News" noticias del mercado · "Ps" pretemporada del coche ·
##   "Results" resultado de la carrera · "SimRace" carrera vista desde casa (lesión) · "Podium" · "Ach" · "Press" · "Int" ·
##   "Paper" titular tras la entrevista · "Season" fin de temporada (campeón, logros, resumen) · "SeasonTP" · "Retire".
## Uso (lo llama la escena anfitriona, scripts/career_ui.gd):  CareerUiFlow.build(nombre, host, datos) -> bool
##   host.sc = Ui.screen() ya vacío · host.go(nombre, datos) cambia de pantalla · host.repaint() la vuelve a montar.
## Los datos y las acciones salen de Career; aquí solo se pinta. Este archivo: reparto, ayudas, pretemporada, contrato y tests.
## career_ui_flow_new.gd: piloto nuevo · career_ui_flow_race.gd: después de la carrera y fin de temporada.

const NEW := preload("res://scripts/career_ui_flow_new.gd")
const RACE := preload("res://scripts/career_ui_flow_race.gd")
const SELF := "res://scenes/career.tscn"
const MAIN := "res://scenes/main.tscn"

## acciones de la pantalla montada, con los mismos nombres que data-a en la web ("pre", "cnext", "sign"…): las usan los
## botones y también las pruebas automáticas (acts.main = el botón principal)
static var acts := {}
## nombre de la última pantalla montada por este módulo
static var cur := ""


## monta la pantalla «nombre» en host.sc. Devuelve false si la pantalla no es de este módulo
static func build(nombre: String, host: Node, datos: Dictionary = {}) -> bool:
	var fn: Callable
	match nombre:
		"New": fn = NEW.build
		"Pre", "TestDay", "Offers": fn = _pre
		"Test": fn = _test
		"Contract": fn = _contract
		"News": fn = _news
		"Ps": fn = _ps
		"Results": fn = RACE.results
		"SimRace", "SimRes": fn = RACE.simrace
		"Podium": fn = RACE.podium
		"Ach": fn = RACE.ach
		"Press": fn = RACE.press
		"Int": fn = RACE.interview
		"Paper": fn = RACE.paper
		"Season", "Champ": fn = RACE.season
		"SeasonTP": fn = RACE.season_tp
		"Retire": fn = RACE.retire
		_: return false
	if nombre != "New" and not (Game.sv is Dictionary):
		return false
	acts = {}
	cur = nombre
	fn.call(host, datos)
	return true


# =====================================================================================================
#  ayudas comunes
# =====================================================================================================

static func T(s: String) -> String:
	return Game.T(s)


static func sc(host: Node) -> Ui.Screen:
	return host.sc


## vuelve a pintar la pantalla actual (cambio de sección): sin animación de entrada
static func repaint(host: Node) -> void:
	if host.has_method("repaint"):
		host.repaint()
	else:
		host.go(cur, host.get("cur_data") if host.get("cur_data") is Dictionary else {})


## registra una acción y devuelve su Callable (para el botón)
static func act(k: String, cb: Callable, principal := false) -> Callable:
	acts[k] = cb
	if principal:
		acts["main"] = cb
	return cb


static func logo(t: Dictionary, sz: float) -> Texture2D:
	return Svg.logo_tex(t, sz)


static func helm(h: Dictionary, sz: float) -> Texture2D:
	return Svg.helmet_tex(h, sz)


static func flag(nat: Variant) -> Texture2D:
	return Svg.flag_tex(str(nat)) if nat != null and str(nat) != "" else null


## miniatura del coche de un equipo, como carURL(cls, t.id) de la web
static func car(cat: String, t: Dictionary) -> Texture2D:
	return Svg.car_web_tex(str(Career.CATCLS[cat]), int(str(t.get("id", "0"))))


static func col(c: Variant, def := "#c9ced6") -> Color:
	return Color(str(c) if c != null and str(c) != "" else def)


## cabecera .drv con texto enriquecido en la segunda línea (para «te quedan [b]3[/b] tests»)
static func drv(img_tex: Texture2D, w: float, title: String, sub_bb: String, right: Control = null) -> HBoxContainer:
	var s := Ui.rich(sub_bb, "b4 13/1.25", Ui.MUTE)
	var txt := Ui.vbox(3, [Ui.t(title, "d8 23/1 ls.04 U e"), s])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var im: Control = null
	if img_tex:
		im = Ui.img(img_tex, w, w if img_tex.get_width() == img_tex.get_height() else w * 0.86)
	return Ui.hbox(12, [im, txt, right])


## fila .kv cuyo valor puede partirse en dos líneas (la web deja que el texto salte)
static func kvw(k: String, v: String, vcol: Color = Ui.INK) -> HBoxContainer:
	var kl := Ui.t(k, "b4 14", Ui.MUTE)
	var vl := Ui.t(v, "d7 17/1.2 ls.04 U r w", vcol)
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vl.custom_minimum_size.x = 90 * Ui.S
	return Ui.hbox(10, [kl, vl])


## tarjeta .pn.tcard: filo del color del equipo, escudo, nombre, líneas (nodos), miniatura del coche y lo que haya debajo
static func tcard(t: Dictionary, logo_sz: float, lines: Array, thumb: Texture2D, kids: Array, kart := true) -> PanelContainer:
	var s := Ui.st_pn()
	s.accent = ["l", 5 * Ui.S, col(t.get("col"))]
	s.content_margin_left = 18 * Ui.S
	var info := Ui.vbox(0, [Ui.t(str(t.name), "d8 19/1.15 ls.04 U e")] + lines)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var th: Control = null
	if thumb:
		# .thumb: 128 px a escala .56 (kart) o .8 (resto), pegada arriba a la derecha
		th = Ui.img(thumb, 72 if kart else 100)
		th.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var head := Ui.hbox(12, [Ui.img(logo(t, logo_sz), logo_sz), info, th])
	var p := Ui.box(s, Ui.vbox(0, [head] + kids))
	p.clip_contents = true
	return p


## .gain como en la web: la cifra sin pasar a mayúsculas («51.78 s») y el rótulo de debajo puede partirse en dos líneas
static func gain(items: Array) -> HBoxContainer:
	var g := Ui.gain(items)
	for bx in g.get_children():
		var ls: Array = bx.find_children("*", "Label", true, false)
		if ls.size() >= 2:
			(ls[0] as Label).uppercase = false
			var cap := ls[1] as Label
			cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cap.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			cap.clip_text = false
			cap.custom_minimum_size.x = 30 * Ui.S
			cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return g


static func small(txt: String) -> Label:
	return Ui.t(txt, "b4 12.5/1.3 w", Ui.MUTE)


static func lvl(n: int) -> Control:
	return Ui.margin(Ui.lvl(n), 0, 5, 0, 2)


## manda al jugador a la pista (test o jornada de pruebas). Al acabar, la escena de trayectoria vuelve con la pantalla «Test».
## Si la escena anfitriona tiene start_race(cfg, vuelta), decide ella (las pruebas lo usan para inventarse la vuelta)
static func start_session(host: Node, cfg: Dictionary, msg: String, vuelta := "Test") -> void:
	cfg["test_msg"] = T(msg)
	if host.has_method("start_race"):
		host.start_race(cfg, vuelta)
		return
	cfg["on_done"] = SELF
	cfg["on_quit"] = SELF
	Game.race_cfg = cfg
	Game.set("career_screen", vuelta)
	Game.goto(MAIN)


## resultado que ha dejado la carrera (Game.race_cfg.result o Game.race_result); lo quita para no usarlo dos veces
static func take_result() -> Variant:
	var r = Game.race_cfg.get("result")
	if r is Dictionary:
		Game.race_cfg.erase("result")
		return r
	r = Game.get("race_result")
	if r is Dictionary and not r.is_empty():
		Game.set("race_result", {})
		return r
	return null


## si la escena de carrera acaba de volver con un resultado: [pantalla, datos] que toca montar ([] si no hay nada)
static func resume() -> Array:
	var r = Game.race_cfg.get("result")
	if not (r is Dictionary) or not (Game.sv is Dictionary):
		return []
	return ["Test" if str(r.get("mode", "")) == "test" else "Results", {}]


# =====================================================================================================
#  pretemporada: jornada de pruebas, ofertas y tests (renderPre, testDayHTML)
# =====================================================================================================

static func _pre(host: Node, _datos: Dictionary) -> void:
	if Game.sv.get("pre") == null:  # en plena temporada no hay pretemporada que enseñar
		host.go(Career.entry())
		return
	Career.SG["ct"] = 0
	var d: Dictionary = Career.preData()
	match str(d.screen):
		"testday": _testday(host, d)
		"offers": _offers(host, d)
		_: _pretests(host, d)


## jornada de pruebas inicial: cartel, tu ficha, el circuito y lo que te juegas
static func _testday(host: Node, d: Dictionary) -> void:
	var s := sc(host)
	var sv: Dictionary = Game.sv
	var tk: Array = Career.TEAMS("kart")
	s.add(Ui.tdh(T("Pretemporada"), T("Karting · Temporada 1"), str(d.title)))
	var plate := '<svg viewBox="0 0 44 34" width="52" height="40"><defs><linearGradient id="tdpg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe23a"/><stop offset="1" stop-color="#e5b90a"/></linearGradient></defs><path d="M4 3h36l3 26c0 2-1 3-3 3H4c-2 0-3-1-3-3z" fill="url(#tdpg)" stroke="#0c0c0e" stroke-width="1.5"/><text x="22" y="26" text-anchor="middle" font-family="Barlow Condensed,Arial Narrow,sans-serif" font-weight="800" font-size="24" fill="#0c0c0e">' + Svg.esc(str(d.num)) + '</text></svg>'
	s.add(Ui.tdd(helm(Career.myHelm(), 52), str(d.fname), str(d.name), str(d.sub), Ui.img(Svg.tex(plate, Svg.DPI), 52, 40), flag(d.nat)))
	# circuito: ocupa el alto que sobre
	var trk := TextureRect.new()
	trk.texture = Svg.track_tex(int(d.track), 316, 200)
	trk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trk.custom_minimum_size.y = 40 * Ui.S
	trk.size_flags_vertical = Control.SIZE_EXPAND_FILL
	trk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kart := Ui.img(car("kart", tk[int(d.kartTeam)]), 32)
	kart.rotation_degrees = -20
	kart.modulate.a = 0.95
	var chips := Ui.tdc([[str(d.laps), T("vueltas")], [T("Cuenta la"), T("mejor"), true], [str(d.n), T("pilotos")]])
	var pn := Ui.pn([Ui.tdt(T("Tanda de tests"), str(d.trackName)), Ui.stack([Ui.margin(trk, 0, 3, 0, 3), Ui.margin(Ui.align(kart, "rb"), 0, 0, 14, 0)]), chips], "hero", 0, 10)
	pn.get_child(0).get_child(1).size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.add(Ui.grow(pn))
	var rows: Array = [Ui.eb(str(d.stake))]
	for r: Dictionary in d.rows:
		var ic: Array = []
		for i in r.teams:
			ic.append(logo(tk[int(i)], 26))
		rows.append(Ui.tdr(str(r.pos), str(r.name), str(r.sub), col(r.col), ic))
	s.add(Ui.vbox(6, rows))
	s.add(Ui.btn(str(d.btn), act("stest", func() -> void:
		start_session(host, Career.stest(), "Jornada de pruebas · 3 vueltas, cuenta la mejor"), true), str(d.btnSub)))


## ofertas tras la jornada de pruebas: tres tarjetas con «Ver contrato»
static func _offers(host: Node, d: Dictionary) -> void:
	var s := sc(host)
	s.add(Ui.drv(helm(Career.myHelm(), 46), str(d.title), str(d.sub), null, 23, 46))
	var first := true
	for c: Dictionary in d.cards:
		var t: Dictionary = c.t
		var go := func() -> void: host.go("Contract", {"cat": c.cat, "team": int(c.team)})
		act("ctv:" + str(int(c.team)), go, first)
		first = false
		s.add(tcard(t, 48, [lvl(int(c.lvl)), small(str(c.sub))], car("kart", t), [Ui.gap(0, 8), Ui.btn(str(c.btn), go, "", not bool(c.main), 10)]))


## tests y ofertas de fin de año: tu equipo, los que te dejan probar y, si no te renuevan, un asiento sin test
static func _pretests(host: Node, d: Dictionary) -> void:
	var s := sc(host)
	var sub := str(d.sub)
	var cut := sub.rfind(str(d.left))
	if cut >= 0:
		sub = sub.substr(0, cut) + "[color=#f3f4f6][b]" + str(d.left) + "[/b][/color]" + sub.substr(cut + str(d.left).length())
	s.add(drv(helm(Career.myHelm(), 46), 46, str(d.title), sub))
	var mon := str(d.money)
	var k := mon.find(": ")
	var ml := Ui.rich(mon.substr(0, k + 2) + "[color=#f3f4f6][b][font_size=%d]" % roundi(17 * Ui.S) + mon.substr(k + 2) + "[/font_size][/b][/color]", "b4 14", Ui.MUTE, "d7")
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var extra := Ui.lnk(str(d.extra), act("buytest", func() -> void:
		if Career.buytest():
			repaint(host)))
	extra.disabled = not bool(d.extraOK)
	s.add(Ui.hbox(8, [ml, extra]))
	var cards: Array = []
	for c: Dictionary in d.cards:
		var t: Dictionary = c.t
		var cat := str(c.cat)
		var i := int(c.team)
		if c.get("own", false):
			var kids: Array = []
			if bool(c.ok):
				kids = [Ui.gap(0, 9), Ui.btn(str(c.btn), act("promo", func() -> void:
					var nx: String = Career.promo()
					if nx != "":
						host.go(nx)), "", true)]
			cards.append(tcard(t, 46, [small(str(c.sub)), small(str(c.ct)) if str(c.ct) != "" else null], null, kids))
			continue
		var kids: Array = []
		var ctv := func() -> void: host.go("Contract", {"cat": cat, "team": i})
		if bool(c.free):
			kids = [Ui.margin(Ui.note(str(c.note)), 0, 8, 0, 8), Ui.btn(str(c.btn), act("ctv:%s:%d" % [cat, i], ctv), "", true)]
		elif c.res != null:
			kids = [Ui.margin(Ui.note(str(c.note), Ui.OK if bool(c.ok) else Ui.BAD), 0, 8, 0, 8 if bool(c.ok) else 0)]
			if bool(c.ok):
				kids.append(Ui.btn(str(c.btn), act("ctv:%s:%d" % [cat, i], ctv)))
		else:
			var b := Ui.btn(str(c.btn), act("test:%s:%d" % [cat, i], func() -> void:
				var cfg = Career.test(cat, i)
				if cfg != null:
					start_session(host, cfg, "Test · vuelta lanzada con " + str(t.name))), "", true)
			b.disabled = bool(c.dis)
			kids = [Ui.gap(0, 9), b]
		cards.append(tcard(t, 52, [small(str(c.sub)), lvl(int(c.lvl)), small(str(c.mate))], car(cat, t), kids, cat == "kart"))
	s.add(Ui.pager(Ui.pages(cards, 2 + Ui.x_rows(190))))
	if str(d.none) != "":
		s.add(Ui.note(str(d.none)))


# =====================================================================================================
#  resultado de un test (showStartTest / showTest)
# =====================================================================================================

## datos: {t: tu vuelta en segundos (999 si no la acabaste)} o vacío (se lee de lo que dejó la carrera)
static func _test(host: Node, datos: Dictionary) -> void:
	if not datos.has("_d"):
		var t := 999.0
		if datos.has("t"):
			t = float(datos.t)
		else:
			var r = take_result()
			if r is Dictionary:
				var k := "best" if Career.TEST is Dictionary and Career.TEST.get("start") else "time"
				if r.get(k) != null:
					t = float(r[k])
		if not (Career.TEST is Dictionary):
			host.go(Career.entry())
			return
		datos["_d"] = Career.showTest(t)
	var d: Dictionary = datos._d
	var s := sc(host)
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.big(str(d.big)))
	s.add(gain(d.gain))
	var kind := str(d.kind)
	if kind == "ps":
		var rows: Array = []
		var me := -1
		for k in d.rows.size():
			var r: Dictionary = d.rows[k]
			if bool(r.me):
				me = k
			rows.append(Ui.trow_lg(k + 1, logo(r.t, 24), str(r.name), str(r.sub), str(r.txt), bool(r.me)))
		var per := 6 + Ui.x_rows(40)
		Ui._even_vals(rows)
		var pgs: Array = []
		for i in range(0, rows.size(), per):
			pgs.append(Ui.rows(rows.slice(i, i + per)))
		s.add(Ui.pn([Ui.eb(str(d.tableTitle)), Ui.gap(0, 3), Ui.pager(pgs, maxi(0, me) / per)], "pn", 0, 7))
	else:
		s.add(Ui.note(str(d.note)))
	if kind == "start" or kind == "ps":
		s.add(Ui.sp())
	var nx := str(d.next)
	var go := func() -> void:
		if nx == "pre":
			host.go("Pre")
		elif nx == "psnext":
			Career.psnext()
			host.go("Career")
		else:
			host.go(Career.cnext())
	s.add(Ui.btn(str(d.btn), act(nx, go, true)))


# =====================================================================================================
#  contrato (renderContract, ctTeam, ctCar)
# =====================================================================================================

## datos: {cat, team}
static func _contract(host: Node, datos: Dictionary) -> void:
	var cat := str(datos.get("cat", Game.sv.cat))
	var i := int(datos.get("team", Game.sv.liv))
	var d: Dictionary = Career.contractData(cat, i)
	var t: Dictionary = d.t
	var pg := int(Career.SG.get("ct", 0))
	var s := sc(host)
	s.add(Ui.drv(logo(t, 50), T("Contrato"), str(d.title), Ui.lnk(T("‹ Ofertas"), act("pre", func() -> void: host.go("Pre"))), 23, 50))
	s.add(Ui.seg([T("Contrato"), T("Equipo"), str(d.carTab)], pg, func(v: int) -> void:
		Career.SG["ct"] = v
		repaint(host)))
	if pg == 1:
		s.add(Ui.ctm(logo(t, 56), str(t.name), str(d.teamSub), int(d.lvl), col(t.get("col")), col(t.get("c2"), str(t.get("col", "#c9ced6")))))
		var rows: Array = []
		for r: Array in d.teamRows:
			var c := Ui.INK
			if str(r[0]) == T("La tuya"):
				c = Ui.OK if bool(d.testOK) else Color("#ffd43a")
			rows.append(kvw(str(r[0]), str(r[1]), c))
		var spo := HFlowContainer.new()  # .spo: flex-wrap, pegado a la derecha
		spo.add_theme_constant_override("h_separation", int(4 * Ui.S))
		spo.add_theme_constant_override("v_separation", int(4 * Ui.S))
		spo.alignment = FlowContainer.ALIGNMENT_END
		spo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for n in d.sponsors:
			var tx := Svg.blogo_tex(str(n), 9.5)
			spo.add_child(Ui.img(tx, tx.get_width() / Svg.DPI, tx.get_height() / Svg.DPI))
		rows.append(Ui.hbox(10, [Ui.t(T("Patrocinadores"), "b4 14", Ui.MUTE), spo]))
		s.add(Ui.pn([Ui.rows(rows, 7 + 5 * Ui.D())], "pn", 0, 6))
	elif pg == 2:
		var kart := cat == "kart"
		s.add(Ui.carbox(car(cat, t), 150, 176 * (0.6 + 0.2 * Ui.D()) if kart else 127))
		var ups: Array = []
		for u: Array in Career.UPS:
			var n := int(d.up[u[0]])
			var nm := Ui.t(T(str(u[1])), "b6 13.5 e")
			nm.custom_minimum_size.x = 96 * Ui.S
			var bar := Ui.lv(n, 5, Ui.OK, 9)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var val := Ui.t("%d/5" % n, "b4 12 r", Ui.MUTE)
			val.custom_minimum_size.x = 30 * Ui.S
			ups.append(Ui.margin(Ui.hbox(10, [nm, bar, val]), 0, 6, 0, 6))
		var note := str(d.carNote)
		var pf := T("Su punto fuerte: ")
		if note.begins_with(pf):
			var e := note.find(".", pf.length())
			note = pf + "[color=#f3f4f6][b]" + note.substr(pf.length(), e - pf.length()) + "[/b][/color]" + note.substr(e)
		ups.append(Ui.margin(Ui.note(note), 0, 6, 0, 0))
		s.add(Ui.pn(ups, "pn", 0, 8))
	else:
		var rows: Array = []
		for r: Array in d.rows:
			rows.append([r[0], r[1], Ui.BAD if str(r[1]).begins_with("−") else Ui.INK])
		s.add(Ui.pn([Ui.kvs(rows)], "pn", 0, 8))
		var sign := Ui.vbox(0, [Ui.t(str(d.sign), "d7 15 ls.04 r"), Ui.t(str(d.signSub), "b4 12 r", Ui.MUTE)])
		s.add(Ui.pn([Ui.t(str(d.hello), "b6 14 w"), Ui.gap(0, 6), Ui.note(str(d.letter), Color("#c9ced6"), 13.5), Ui.gap(0, 8), sign], "hero"))
	s.add(Ui.sp())
	s.add(Ui.btn(T("Firmar el contrato"), act("sign", func() -> void:
		Career.SG["ct"] = 0
		host.go(Career.sign(cat, i)), true)))


# =====================================================================================================
#  noticias del mercado (renderNews)
# =====================================================================================================

static func _news(host: Node, _datos: Dictionary) -> void:
	var d: Dictionary = Career.newsData()
	var s := sc(host)
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.big(str(d.big)))
	if d.rows.is_empty():
		s.add(Ui.pn([Ui.note(str(d.none))], "pn", 0, 6))
	else:
		var items: Array = []
		for n in d.rows:
			items.append(Ui.t(str(n), "b4 14/1.3 w"))
		var per := 6 + Ui.x_rows(60)
		var pgs: Array = []
		for i in range(0, items.size(), per):
			pgs.append(Ui.rows(items.slice(i, i + per), 7 + 5 * Ui.D()))
		s.add(Ui.pn([Ui.pager(pgs)], "pn", 0, 6))
	s.add(Ui.btn(str(d.btn), act("go", func() -> void: host.go("Career"), true)))


# =====================================================================================================
#  pretemporada del coche (psHTML): filosofía y tests. En la web va dentro de la pantalla principal
# =====================================================================================================

## bloques de psHTML (sin la cabecera del piloto) para meterlos en la pantalla principal cuando existe SV.ps
static func ps_nodes(host: Node) -> Array:
	var d: Dictionary = Career.psData()
	var out: Array = []
	var again := func() -> void:
		if cur == "Ps":
			repaint(host)
		else:
			host.go("Career")
	if int(d.st) == 0:
		var cal: Array = []
		for c: Dictionary in d.cal:
			cal.append([str(c.r), str(c.txt), col(c.col)])
		var hero := Ui.pn([Ui.rbh(str(d.eb), str(d.title), str(d.races), T("carreras")), Ui.margin(Ui.note(str(d.note)), 0, 6, 0, 6), Ui.psc(cal)], "hero")
		out.append(hero)
		var ops: Array = []
		for o: Dictionary in d.ops:
			var k := str(o.k)
			var ups: Array = []
			var zc := ["m", "a", "c", "t"]
			for q in 4:
				ups.append([str(o.up[q]), col(Svg.ZCOL[zc[q]])])
			# .upc: título del color de la filosofía (★ blanca si es la que seguiría el n.º 1) y «clave en N de M» más claro
			var ttl: Control = Ui.t(str(o.name), "d7 15.5/1.2 ls.03 U", col(o.col))
			if bool(o.rec):
				ttl = Ui.hbox(4, [ttl, Ui.t("★", "b6 12", Color.WHITE)])
			var sub := str(o.sub)
			var ck := sub.find(T(" · clave en "))
			if ck >= 0:
				sub = sub.substr(0, ck) + " · [color=#c9ced6]" + sub.substr(ck + 3) + "[/color]"
			var sl := Ui.rich(sub, "b4 11.5", Ui.MUTE)
			sl.autowrap_mode = TextServer.AUTOWRAP_OFF
			sl.clip_contents = true
			sl.custom_minimum_size.x = 40 * Ui.S
			var txt := Ui.vbox(0, [ttl, sl, Ui.margin(Ui.psu(ups), 0, 4, 0, 0)])
			txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var b: Control = null
			if str(o.btn) != "":
				b = Ui.plus(str(o.btn), act("psdir:" + k, func() -> void:
					Career.psdir(k)
					again.call()))
				(b.get_child(0) as Label).add_theme_font_size_override("font_size", roundi(13 * Ui.S))
				b.custom_minimum_size.y = 42 * Ui.S
				if bool(o.rec):  # .upc.rec .plus: aro blanco por dentro
					var bb := b
					var ring := StyleBoxFlat.new()
					ring.draw_center = false
					ring.border_color = Color.WHITE
					ring.set_border_width_all(roundi(2 * Ui.S))
					ring.set_corner_radius_all(roundi(5 * Ui.S))
					bb.draw.connect(func() -> void: bb.draw_style_box(ring, Rect2(Vector2.ZERO, bb.size)))
			var st := Ui.st([], 0, Ui.NONE, [0, 7])
			st.accent = ["l", 3 * Ui.S, col(o.col)]
			st.content_margin_left = 10 * Ui.S
			ops.append(Ui.box(st, Ui.hbox(12, [txt, b])))
		for o: Dictionary in d.ops:
			if str(o.btn) != "" and (bool(o.rec) or not acts.has("main")):
				acts["main"] = acts["psdir:" + str(o.k)]
		out.append(Ui.pn([Ui.rows(ops)], "pn", 0, 2))
		return out
	var ti := int(d.track)
	var mp := TextureRect.new()
	mp.texture = Svg.track_map_tex(ti, 300, 150)
	mp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mp.custom_minimum_size.y = 90 * Ui.S
	mp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fl := flag(Career.TRKNAT[ti]) if ti < Career.TRKNAT.size() else null
	var head := Ui.rbh(str(d.eb), str(d.trackName), "+2", T("desarrollo"), Ui.img(fl, 20, 14) if fl else null)
	var hero := Ui.pn([head, Ui.rbm(mp, [["S1", Color("#ff3b30")], ["S2", Color("#2ea8ff")], ["S3", Color("#ffd400")]], d.gain),
		Ui.margin(Ui.note(str(d.note)), 0, 2, 0, 8),
		Ui.btn(str(d.btn), act("pstest", func() -> void:
			var cfg = Career.pstest()
			if cfg != null:
				start_session(host, cfg, "Test de pretemporada · vuelta lanzada"), true))], "hero")
	out.append(Ui.grow(hero))
	var res: Array = []
	for r in d.res:
		var x := str(r)
		var k := x.find(": ")
		var ok := not x.contains(T("no batido"))
		res.append(x.substr(0, k + 2) + "[color=%s][b]%s[/b][/color]" % ["#2fd16b" if ok else "#ff6b60", x.substr(k + 2)])
	var left := Ui.rich(" · ".join(res), "b4 12.5", Ui.MUTE)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.append(Ui.hbox(8, [left, Ui.lnk(str(d.skip), act("psskip", func() -> void:
		Career.psskip()
		again.call()), Ui.MUTE, 12.5)]))
	return out


## la misma pretemporada del coche como pantalla suelta (por si la escena principal no la integra)
static func _ps(host: Node, _datos: Dictionary) -> void:
	if Game.sv.get("ps") == null:
		host.go("Career")
		return
	var sv: Dictionary = Game.sv
	var t: Dictionary = Career.catTeams()[int(sv.liv)]
	var s := sc(host)
	s.add(Ui.drv(helm(Career.myHelm(), 50), Career.fullName(), T(Career.catName(str(sv.cat))) + " · " + str(t.name), null, 21, 50, Ui.img(flag(sv.get("nat", "ES")), 15.5, 11)))
	for n in ps_nodes(host):
		s.add(n)
