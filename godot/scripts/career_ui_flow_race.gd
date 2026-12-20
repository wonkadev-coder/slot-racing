extends RefCounted
## Pantallas de después de la carrera y de fin de temporada (showResults, simRace, renderPodium, renderAchScreen, renderPress,
## renderInt, ACT.ians, seasonEnd, renderChamp, seasonEndTP y renderRetire de la web). Las monta CareerUiFlow.build(…).
## Los datos que una pantalla calcula al montarse (y que cambian la partida) se guardan en datos._d para no repetirlos al repintar.




# =====================================================================================================
#  resultado de la carrera (showResults)
# =====================================================================================================

## datos: {ord, ctx} como los pide Career.raceResults; vacío → lo que dejó la carrera en Game.race_cfg.result
static func results(host: Node, datos: Dictionary) -> void:
	if not datos.has("_d"):
		var ord = datos.get("ord")
		var ctx = datos.get("ctx", {})
		if not (ord is Array):
			var r = CareerUiFlow.take_result()
			if r is Dictionary and r.get("ord") is Array:
				ord = r.ord
				ctx = r.get("ctx", {})
		if not (ord is Array) or ord.is_empty():
			host.go(Career.entry())
			return
		var me := {}
		for c in ord:
			if int(c.get("di", 0)) == 0:
				me = c
		var d: Dictionary = Career.raceResults(ord, ctx if ctx is Dictionary else {})
		d["me"] = {"best": me.get("best"), "deslots": int(me.get("deslots", 0)), "pen": me.get("pen", 0), "penW": me.get("penW", [])}
		d["track"] = Career.calendar(mini(maxi(int(Game.sv.race) - 1, 0), Career.NR - 1))
		datos["_d"] = d
	_results(host, datos._d, int(datos.get("_per", 5)))
	if not datos.has("_per"):
		_fit(host, datos)


static func _results(host: Node, d: Dictionary, per: int) -> void:
	var s: Ui.Screen = host.sc
	var sv: Dictionary = Game.sv
	var rows: Array = d.rows
	var n := rows.size()
	var pos := int(d.pos)
	var out: bool = Career.tv(d.out)
	s.add(Ui.eb(Career.trackName(int(d.track)) + " · " + CareerUiFlow.T(str(Game.classes[Career.clsIdx(str(sv.cat))].name))))
	# «+4,58 s respecto a Dorval»: sale del tiempo de tu fila
	var sub := str(d.sub)
	if not out and pos > 1 and n > 0:
		var tm := str(rows[pos - 1].time)
		if tm.begins_with("+") and tm.is_valid_float():
			sub += (" · " if sub != "" else "") + tm.replace(".", ",") + CareerUiFlow.T(" s respecto a ") + str(rows[0].name)
	s.add(Ui.rhd(CareerUiFlow.T("Fin de la sesión") if n < 2 else str(d.big), sub, mini(pos, 99) if n > 1 and not out else 0))
	if str(d.injTxt) != "":
		s.add(Ui.note(str(d.injTxt), Ui.BAD))
	var gn: Array = d.gain.duplicate(true)
	gn[2] = [gn[2][0], gn[2][1], Ui.BAD if bool(d.xgBad) else Ui.OK]
	s.add(Ui.gain(gn, "g4"))
	if str(d.bxTxt) != "":
		s.add(Ui.note(str(d.bxTxt)))
	if str(d.spTxt) != "":
		s.add(Ui.note(str(d.spTxt)))
	var trs: Array = []
	var mi := -1
	for k in n:
		var r: Dictionary = rows[k]
		var me := bool(r.me)
		if me:
			mi = k
		var tx := str(r.out) if Career.tv(r.out) else str(r.time)
		var val: Control = Ui.t(tx, "b6 13.5 r", Ui.GOLD if me else Ui.INK)
		if bool(r.fl):
			val = Ui.hbox(5, [Ui.flp("FL" if int(Game.opt.get("lang", 0)) == 1 else "VR"), val])
		trs.append(Ui.trow_l1(k + 1, CareerUiFlow.logo(r.team, 22), str(r.name), float(r.val), str(r.team.name), val, me))
	Ui._even_vals(trs)
	var pgs: Array = []
	for i in range(0, n, per):
		pgs.append(Ui.rows(trs.slice(i, i + per)))
	var pn := Ui.pn([Ui.pager(pgs, maxi(0, mi) / per)], "pn", 0, 5)
	pn.set_meta("rtb", true)
	s.add(pn)
	var me_d: Dictionary = d.me
	s.add(Ui.note(CareerUiFlow.T("Tu mejor vuelta: ") + ("–" if me_d.best == null else "%.2fs" % float(me_d.best)) + CareerUiFlow.T(" · salidas de pista: ") + str(me_d.deslots)))
	if Career.tv(me_d.pen):
		var w: Array = []
		for x in me_d.penW:
			if not w.has(str(x)):
				w.append(str(x))
		s.add(Ui.note(CareerUiFlow.T("Sanción de ") + str(int(me_d.pen)) + " s: " + CareerUiFlow.T(" y ").join(w) + ".", Ui.BAD))
	var sp := Ui.sp()
	sp.set_meta("fit", true)
	s.add(sp)
	s.add(Ui.btn(str(d.btn), CareerUiFlow.act("cnext", func() -> void: host.go(Career.cnext()), true)))


## se aprovecha todo el alto libre (fit de la web): con la pantalla ya colocada, tantas filas como quepan
static func _fit(host: Node, datos: Dictionary) -> void:
	var s: Ui.Screen = host.sc
	datos["_per"] = 5
	if not s.is_inside_tree():
		return
	await s.get_tree().process_frame
	await s.get_tree().process_frame
	if not is_instance_valid(s) or CareerUiFlow.cur != "Results" or not datos.has("_d"):
		return
	var sp: Control = null
	var row: Control = null
	for c in s.wrap.get_children():
		if c.has_meta("fit"):
			sp = c
		if c.has_meta("rtb"):
			var pg := c.get_child(0).get_child(0)
			for p in pg.get_children():
				if p is VBoxContainer and (p as Control).visible and p.get_child_count() > 0:
					row = p.get_child(0)
					break
	var n: int = datos._d.rows.size()
	if sp == null or row == null or n <= 5:
		return
	var rh := maxf(row.size.y + 1.0, 30.0)
	var free := sp.size.y - 14.0 * Ui.S
	var per := mini(n, 5 + maxi(0, floori(free / rh)))
	# si con una fila más ya cabe todo, se quita el paginador (ocupa como una fila)
	if per >= n - 1 and free + 40.0 * Ui.S >= (n - 5) * rh:
		per = n
	if per > 5:
		datos["_per"] = per
		CareerUiFlow.repaint(host)


# =====================================================================================================
#  carrera vista desde casa por lesión (simRace)
# =====================================================================================================

static func simrace(host: Node, datos: Dictionary) -> void:
	if not datos.has("_d"):
		datos["_d"] = Career.simRace()
	var d: Dictionary = datos._d
	if d.is_empty():
		host.go(Career.cdone())
		return
	var s: Ui.Screen = host.sc
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.rhd(str(d.big), str(d.note)))
	var pod := Ui.hbox(6)
	for k in [1, 0, 2]:
		var st := Ui.st([Ui.solid(Ui.PANEL)], 0, Ui.LINE, [4, 26 if k == 0 else (14 if k == 1 else 8), 4, 10])
		st.radius = [5 * Ui.S, 5 * Ui.S, 0.0, 0.0]
		if k == 0:
			st.edges = [[0.0, 3 * Ui.S, Color("#ffd43a")]]
		var nm := str(d.pod[k]) if k < d.pod.size() else ""
		var b := Ui.box(st, Ui.vbox(0, [Ui.img(Svg.helmet_tex(Career.drvHelm(nm), 30, 4), 40, 34), Ui.gap(0, 3), Ui.t(str(k + 1), "d7 26/1 c"), Ui.t(nm, "d7 15 ls.03 U c e")]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		pod.add_child(b)
	s.add(pod)
	var trs: Array = []
	for r: Dictionary in d.rows:
		trs.append(Ui.trow_l1(int(r.k), CareerUiFlow.logo(r.team, 22), str(r.name), float(r.val), str(r.team.name), str(r.pts)))
	Ui._even_vals(trs)
	var uih := s.get_viewport_rect().size.y / Ui.S if s.is_inside_tree() else 640.0
	var per := clampi(floori((uih - 300.0) / 37.0) - 3, 4, trs.size())
	var pgs: Array = []
	for i in range(0, trs.size(), per):
		pgs.append(Ui.rows(trs.slice(i, i + per)))
	s.add(Ui.pn([Ui.pager(pgs)], "pn", 0, 5))
	s.add(Ui.sp())
	s.add(Ui.btn(str(d.btn), CareerUiFlow.act("cdone", func() -> void: host.go(Career.cdone()), true)))


# =====================================================================================================
#  podio, logros, rueda de prensa, entrevista y titular
# =====================================================================================================

static func podium(host: Node, _datos: Dictionary) -> void:
	var sv: Dictionary = Game.sv
	if sv.get("last") == null or sv.last.get("pod") == null:
		host.go(Career.cnext())
		return
	var d: Dictionary = Career.podiumData()
	var s: Ui.Screen = host.sc
	s.over.add_child(Ui.confetti(int(d.confetti)))
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.big(str(d.big)))
	var places: Array = [null, null, null]
	for c: Dictionary in d.cols:
		var k := int(c.k) - 1
		var nat: String = str(sv.get("nat", "ES")) if bool(c.me) else Career.natOf(str(c.name))
		places[k] = {"name": c.name, "team": c.team.name, "helmet": CareerUiFlow.helm(c.helm, 92 if k == 0 else 74), "cup": Svg.cup_tex(str(c.cup)),
			"logo": CareerUiFlow.logo(c.team, 34 if k == 0 else 28), "time": c.time, "me": bool(c.me), "flag": CareerUiFlow.flag(nat)}
	var pd := Ui.pdm(places)
	# .pdm.x: los cajones miden un % del alto del podio (que crece con la pantalla, hasta 600 px)
	var fit := func() -> void:
		var hh := minf(pd.size.y, 600 * Ui.S)
		if hh < 350 * Ui.S:
			return
		var fr := [0.33, 0.42, 0.26]
		for q in mini(pd.get_child_count(), 3):
			var colm := pd.get_child(q)
			var ped := colm.get_child(colm.get_child_count() - 1) as Control
			var want := floorf(hh * float(fr[q]))
			if absf(ped.custom_minimum_size.y - want) > 1.0:
				ped.custom_minimum_size.y = want
	pd.resized.connect(fit)
	s.add(pd)
	if not d.gain.is_empty():
		s.add(Ui.gain(d.gain, "g4"))
	s.add(Ui.note("[center]" + str(d.note) + "[/center]"))
	s.add(Ui.btn(str(d.btn), CareerUiFlow.act("cnext", func() -> void: host.go(Career.cnext()), true)))


static func _ach_pn(a: Dictionary) -> Control:
	var rows: Array = []
	for r: Dictionary in a.rows:
		rows.append(Ui.achr(Svg.cup_tex("g"), str(r.n), str(r.d), str(r.prize), bool(r.on)))
	var kids: Array = [Ui.rows(rows, 5)]
	if str(a.more) != "":
		kids.append(Ui.note(str(a.more)))
	return Ui.pn(kids, "pn", 0, 6)


## logros recién desbloqueados. datos: {next: "cnext" (tras la carrera, por defecto) o "seasum" (fin de temporada)}
static func ach(host: Node, datos: Dictionary) -> void:
	if not datos.has("_d"):
		datos["_d"] = Career.achList()
	var a: Dictionary = datos._d
	var nx := str(datos.get("next", "cnext"))
	var s: Ui.Screen = host.sc
	s.over.add_child(Ui.confetti(14))
	s.add(Ui.eb(CareerUiFlow.T("Logros")))
	s.add(Ui.big(CareerUiFlow.T("¡Logro desbloqueado!")))
	if not a.rows.is_empty():
		s.add(_ach_pn(a))
	s.add(Ui.note(CareerUiFlow.T("Los tienes todos en Piloto, pestaña Logros.")))
	s.add(Ui.sp())
	s.add(Ui.btn(CareerUiFlow.T("Continuar"), CareerUiFlow.act(nx, func() -> void:
		if nx == "seasum":
			host.go("Season")
		else:
			host.go(Career.cnext()), true)))


static func _answers(host: Node, s: Ui.Screen, answers: Array) -> void:
	for i in answers.size():
		var a: Dictionary = answers[i]
		s.add(Ui.ans(CareerUiFlow.T(str(a.tone)), str(a.txt), Color(str(a.col)), CareerUiFlow.act("ians:%d" % i, func() -> void:
			host.go("Paper", {"_d": Career.ians(i)}), i == 0)))


static func _rival_note(txt: String, cut: String) -> Control:
	var k := txt.find(cut)
	var e := k + cut.length() if k >= 0 else txt.length()
	return Ui.note("[color=#ff6b60][b]" + txt.substr(0, e) + "[/b][/color]" + txt.substr(e))


## rueda de prensa de los tres primeros; si estás entre ellos, te preguntan a ti (y cuenta como tu entrevista)
static func press(host: Node, datos: Dictionary) -> void:
	var sv: Dictionary = Game.sv
	if sv.get("last") == null or sv.last.get("pod") == null:
		host.go(Career.cnext())
		return
	if not datos.has("_d"):
		datos["_d"] = Career.pressData()
	var d: Dictionary = datos._d
	var s: Ui.Screen = host.sc
	s.add(Ui.tv(str(d.title), str(d.sub)))
	for r: Dictionary in d.rows:
		s.add(Ui.prw(CareerUiFlow.helm(r.helm, 38), str(r.name), str(r.sub), str(r.quote)))
	var rl: Array = []
	if str(d.rival) != "":
		rl.append(_rival_note(str(d.rival), CareerUiFlow.T(": ya tienes un rival.")))
	if not d.h2h.is_empty():
		rl.append(Ui.kv(str(d.h2h[0]), str(d.h2h[1])))
	if bool(d.mine):
		for c in rl:
			s.add(c)
		s.add(Ui.bub(str(d["for"]), str(d.q), Svg.foto("reportero"), 15.5))
		_answers(host, s, d.answers)
	else:
		for c in rl:
			s.add(c)
		s.add(Ui.sp())
		s.add(Ui.btn(str(d.btn), CareerUiFlow.act("cnext", func() -> void: host.go(Career.cnext()), true)))


## entrevista en la zona mixta: una pregunta sobre lo que ha pasado en la carrera y tres respuestas
static func interview(host: Node, datos: Dictionary) -> void:
	if Game.sv.get("last") == null:
		host.go(Career.cdone())
		return
	if not datos.has("_d"):
		datos["_d"] = Career.intData()
	var d: Dictionary = datos._d
	var s: Ui.Screen = host.sc
	s.add(Ui.tv(str(d.title), str(d.sub)))
	s.add(Ui.drv(CareerUiFlow.helm(d.helm, 44), str(d.name), str(d.res), null, 23, 44))
	var rep := Svg.foto("reportero")
	var bub := Ui.bub(CareerUiFlow.T("Pregunta"), str(d.q), rep)
	if rep:
		# aquí el reportero es más grande que en la rueda de prensa (88×108)
		var im := bub.get_child(0) as Control
		im.custom_minimum_size = Vector2(88, 108) * Ui.S
	s.add(bub)
	_answers(host, s, d.answers)
	s.add(Ui.note("[center]" + str(d.note) + "[/center]"))


## titular del día siguiente con el efecto de tu respuesta. datos: {_d: Career.ians(i)}
static func paper(host: Node, datos: Dictionary) -> void:
	if not datos.has("_d"):
		host.go(Career.cdone())
		return
	var d: Dictionary = datos._d
	var s: Ui.Screen = host.sc
	s.add(Ui.tv(str(d.title), "", false))
	s.add(Ui.paper(str(d.paper), str(d.paperSub), str(d.h3), str(d.p)))
	var fx: Array = []
	for x: Dictionary in d.fx:
		fx.append([x.txt, "up" if bool(x.up) else "dn"])
	if fx.is_empty():
		fx.append([d.fxNone, ""])
	fx.append([d.persona, ""])
	s.add(Ui.margin(Ui.fx(fx), 0, 8, 0, 0))
	s.add(CareerUiFlow.gain(d.gain))
	if str(d.rival) != "":
		s.add(_rival_note(str(d.rival), CareerUiFlow.T(": ya tienes un rival.")))
	s.add(Ui.sp())
	s.add(Ui.btn(str(d.btn), CareerUiFlow.act("cdone", func() -> void: host.go(Career.cdone()), true)))


# =====================================================================================================
#  fin de temporada (seasonEnd): campeón → logros → resumen
# =====================================================================================================

static func season(host: Node, datos: Dictionary) -> void:
	if not datos.has("_d"):
		datos["_d"] = Career.seasonEnd()
	var d: Dictionary = datos._d
	match str(d.screen):
		"champ": _champ(host, d)
		"ach":
			var s: Ui.Screen = host.sc
			s.over.add_child(Ui.confetti(14))
			s.add(Ui.eb(str(d.eb)))
			s.add(Ui.big(str(d.big)))
			s.add(_ach_pn(d.ach))
			s.add(Ui.note(str(d.note)))
			s.add(Ui.sp())
			s.add(Ui.btn(str(d.btn), CareerUiFlow.act("seasum", func() -> void: host.go("Season"), true)))
		_: _summary(host, d)


static func _end_btns(host: Node, s: Ui.Screen, d: Dictionary) -> void:
	var nx := str(d.next)
	s.add(Ui.btn(str(d.btn), CareerUiFlow.act(nx, func() -> void:
		if nx == "retire":
			host.go("Retire")
		else:
			Career.pre()
			host.go("Pre"), true)))
	if str(d.get("retireBtn", "")) != "":
		var l := Ui.lnk(str(d.retireBtn), CareerUiFlow.act("retire", func() -> void: host.go("Retire")))
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		s.add(l)


static func _summary(host: Node, d: Dictionary) -> void:
	var s: Ui.Screen = host.sc
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.big(str(d.big)))
	var trs: Array = []
	for r: Dictionary in d.rows:
		var me := bool(r.me)
		var st := Ui.st([Ui.solid(CareerUiFlow.col(r.team.get("col")))], 6, CareerUiFlow.col(r.team.get("c2"), str(r.team.get("col", "#c9ced6"))))
		st.border_w = 2 * Ui.S
		var dot := Ui.box(st)
		dot.custom_minimum_size = Vector2(11, 11) * Ui.S
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var mid := Ui.hbox(7, [dot, Ui.t(str(r.name), ("b6" if me else "b4") + " 13.5", Ui.GOLD if me else Ui.INK), Ui.t(str(r.team.name), "b4 11 e", Ui.MUTE)])
		trs.append(Ui.trow(int(r.k), mid, str(r.p), me))
	s.add(Ui.pn([Ui.tb(trs)], "pn", 0, 7))
	s.add(Ui.note(str(d.note)))
	_end_btns(host, s, d)


## pantalla de campeón (renderChamp): copa grande con la placa grabada, tu casco y las primas
static func _champ(host: Node, d: Dictionary) -> void:
	var s: Ui.Screen = host.sc
	s.over.add_child(Ui.confetti(34))
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.big(str(d.big)))
	var cup: Control = Svg.cupP(250 * Ui.S, str(d.cup))
	cup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gn: Array = []
	for g: Array in d.gain:
		gn.append(CareerUiFlow.gain([g]))
	var right := Ui.vbox(8, [Ui.drv(CareerUiFlow.helm(Career.myHelm(), 40), str(d.name), str(d.team.name), null, 23, 40), Ui.vbox(6, gn)])
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.add(Ui.margin(Ui.hbox(14, [cup, right]), 0, 4, 0, 8))
	s.add(Ui.note(str(d.note)))
	if not d.ach.rows.is_empty():
		s.add(_ach_pn(d.ach))
	s.add(Ui.sp())
	s.add(Ui.btn(str(d.btn), CareerUiFlow.act("seasum", func() -> void: host.go("Season"), true)))


## cierre del año de probador (seasonEndTP)
static func season_tp(host: Node, _datos: Dictionary) -> void:
	if Game.sv.get("tp") == null:
		host.go(Career.entry())
		return
	var d: Dictionary = Career.seasonEndTP()
	var s: Ui.Screen = host.sc
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.big(str(d.big)))
	s.add(CareerUiFlow.gain(d.gain))
	s.add(Ui.note(str(d.note)))
	_end_btns(host, s, d)


# =====================================================================================================
#  retirada (renderRetire)
# =====================================================================================================

static func retire(host: Node, datos: Dictionary) -> void:
	if not datos.has("_d"):
		datos["_d"] = Career.retire()
	var d: Dictionary = datos._d
	var s: Ui.Screen = host.sc
	s.add(Ui.eb(str(d.eb)))
	s.add(Ui.big(str(d.big)))
	s.add(CareerUiFlow.gain(d.gain))
	var trs: Array = []
	for r: Dictionary in d.rows:
		var me := bool(r.champ)
		var tm: Label = Ui.t(str(r.team), "b4 11 e", Ui.MUTE) if str(r.team) != "" else null
		if tm:
			tm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mid := Ui.hbox(7, [Ui.t(str(r.cat), ("b6" if me else "b4") + " 13.5", Ui.GOLD if me else Ui.INK), tm])
		trs.append(Ui.trow(str(r.age), mid, str(r.pos), me))
	if not trs.is_empty():
		s.add(Ui.pn([Ui.tb_pager(trs, 7)], "pn", 0, 7))
	s.add(Ui.note(str(d.note)))
	s.add(Ui.btn(str(d.btn), CareerUiFlow.act("go", func() -> void: host.go("Home"), true)))
