extends RefCounted
## Pantalla «Tu piloto» (renderNew de la web): nombre y país, dorsal (numCtl) y casco (helmCtl: diseño, colores y visera)
## con el carné arriba, que enseña el casco en 3D y el dorsal según se cambian. Al terminar: Career.newGame(…).
## La monta CareerUiFlow.build("New", host, datos).



## lo que llevas elegido (ND de la web) y lo escrito en los campos; se conserva al cambiar de sección
static var ND := {}
static var nm := ""
static var sn := ""
static var num := "27"


static func _reset() -> void:
	ND = {"nat": "ES", "a": "#e10600", "b": "#ffd400", "c": "#f3f4f6", "p": 2, "v": 0, "ns": {"s": 0, "a": "#ffffff", "b": "#16181c"}}
	nm = ""
	sn = ""
	num = "27"


static func _num() -> String:
	var d := ""
	for ch in num:
		if ch >= "0" and ch <= "9":
			d += ch
	return (d if d != "" else "27").substr(0, 2)


static func _helm_d() -> Dictionary:
	return {"a": ND.a, "b": ND.b, "c": ND.c, "p": int(ND.p), "v": int(ND.v), "sp": []}


## carné del piloto: casco, nombre, país, edad y dorsal
static func _lic() -> Control:
	var nat := str(ND.nat)
	return Ui.lic(CareerUiFlow.helm(_helm_d(), 96), nm.strip_edges() if nm.strip_edges() != "" else CareerUiFlow.T("Nombre"), sn.strip_edges() if sn.strip_edges() != "" else CareerUiFlow.T("Apellido"),
		CareerUiFlow.T(Career.natName(nat)), CareerUiFlow.T("14 años · Karting"), Svg.num_tex(_num(), ND.ns, 62), CareerUiFlow.flag(nat), 62)


static func _cols(l: Array) -> Array:
	var o: Array = []
	for c in l:
		o.append(Color(str(c)))
	return o


## datos: {reset: true} para empezar con la ficha en blanco (lo normal al entrar desde la portada)
static func build(host: Node, datos: Dictionary) -> void:
	if ND.is_empty() or (datos.get("reset", false) and not datos.has("_done")):
		_reset()
		Career.SG["np"] = 0
		Career.SG["nh"] = 0
		Career.SG["hk"] = 0
	datos["_done"] = true
	var s: Ui.Screen = host.sc
	var pg := int(Career.SG.get("np", 0))
	var again := func() -> void: CareerUiFlow.repaint(host)
	s.add(Ui.top(CareerUiFlow.T("Tu piloto"), Ui.lnk(CareerUiFlow.T("‹ Volver"), CareerUiFlow.act("go", func() -> void: host.go("Home")))))
	var slot := Ui.vbox(0, [_lic()])
	s.add(slot)
	# al escribir solo se repinta el carné (como la web, que no rehace la pantalla para no perder el cursor)
	var relic := func() -> void:
		for c in slot.get_children():
			slot.remove_child(c)
			c.queue_free()
		slot.add_child(_lic())
	s.add(Ui.seg([CareerUiFlow.T("Piloto"), CareerUiFlow.T("Dorsal"), CareerUiFlow.T("Casco")], pg, func(v: int) -> void:
		Career.SG["np"] = v
		again.call()))
	if pg == 0:
		var f1 := Ui.fld(CareerUiFlow.T("Nombre"), nm, CareerUiFlow.T("Nombre"), 12, func(x: String) -> void:
			nm = x
			relic.call())
		var f2 := Ui.fld(CareerUiFlow.T("Apellido"), sn, CareerUiFlow.T("Apellido"), 14, func(x: String) -> void:
			sn = x
			relic.call())
		s.add(Ui.grid(2, [f1, f2], 10))
		# la lista de países ocupa el hueco que haya: tres filas y las que quepan de más
		var uih := s.get_viewport_rect().size.y / Ui.S if s.is_inside_tree() else 640.0
		var per := 3 + maxi(0, floori((39.0 + (uih - 640.0) * 0.8) / 42.0))
		var nats: Array = Career.NATS
		var pgs: Array = []
		var st := 0
		for i in range(0, nats.size(), per):
			var rows: Array = []
			for n: Array in nats.slice(i, i + per):
				var code := str(n[0])
				if code == str(ND.nat):
					st = pgs.size()
				var r := Ui.natr(CareerUiFlow.flag(code), CareerUiFlow.T(str(n[1])), code == str(ND.nat), func() -> void:
					ND.nat = code
					again.call())
				r.size_flags_vertical = Control.SIZE_EXPAND_FILL
				rows.append(r)
			var pgv := Ui.rows(rows)
			pgv.size_flags_vertical = Control.SIZE_EXPAND_FILL
			pgs.append(pgv)
		var pager := Ui.pager(pgs, st)
		pager.size_flags_vertical = Control.SIZE_EXPAND_FILL
		s.add(Ui.grow(Ui.pn([Ui.eb(CareerUiFlow.T("País")), pager], "pn", 4, 4)))
	elif pg == 1:
		var ns: Dictionary = ND.ns
		# las miniaturas de estilo llevan tu número: se rehacen al cambiar de sección, no a cada tecla
		var on_num := func(x: String) -> void:
			num = x
			relic.call()
		s.add(Ui.fld(CareerUiFlow.T("Número"), num, "", 2, on_num, true))
		var sty: Array = []
		for i in Svg.NSTY.size():
			var tx := Svg.num_tex(_num(), {"s": i, "a": ns.a, "b": ns.b}, 30)
			var w := 26 + 16 * Ui.D()
			sty.append(Ui.ht(Ui.img(tx, w), "", i == int(ns.get("s", 0)), func() -> void:
				ns["s"] = i
				again.call()))
		var kids: Array = [Ui.grid(5, sty, 6)]
		for kt: Array in [["a", "Color del número"], ["b", "Color del borde o la placa"]]:
			var k := str(kt[0])
			kids.append(Ui.margin(Ui.eb(CareerUiFlow.T(str(kt[1]))), 0, 8, 0, 5))
			kids.append(Ui.sw(_cols(Svg.HCOL), Svg.HCOL.find(str(ns[k])), func(i: int) -> void:
				ns[k] = Svg.HCOL[i]
				again.call()))
		s.add(Ui.pn(kids))
	else:
		var nh := int(Career.SG.get("nh", 0))
		s.add(Ui.seg([CareerUiFlow.T("Diseño"), CareerUiFlow.T("Colores"), CareerUiFlow.T("Visera")], nh, func(v: int) -> void:
			Career.SG["nh"] = v
			again.call()))
		s.add(Ui.pn([helmCtl(ND, nh, func(k: String, v: Variant) -> void:
			ND[k] = v
			again.call(), again)]))
	s.add(Ui.sp())
	s.add(Ui.btn(CareerUiFlow.T("Siguiente") if pg < 2 else CareerUiFlow.T("Empezar trayectoria"), CareerUiFlow.act("create", func() -> void:
		if int(Career.SG.get("np", 0)) < 2:
			Career.SG["np"] = int(Career.SG.get("np", 0)) + 1
			again.call()
			return
		Career.newGame({"name": nm, "sur": sn, "num": _num(), "nat": ND.nat, "helm": _helm_d(), "ns": ND.ns.duplicate()})
		ND = {}
		Career.SG["np"] = 0
		host.go(Career.entry()), true)))


## controles del casco (helmCtl de la web): part 0 diseño (miniaturas 3D con tus colores, paginadas), 1 colores (tres zonas y
## carta de pintura), 2 visera. hset(k, v) cambia un campo del casco; again() repinta (cambio de zona de color)
static func helmCtl(h: Dictionary, part: int, hset: Callable, again: Callable) -> Control:
	if part == 0:
		var per := 12 if Ui.D() >= 0.55 else 8
		var pgs: Array = []
		var st := 0
		for i0 in range(0, Svg.HPAT.size(), per):
			var kids: Array = []
			for i in range(i0, mini(i0 + per, Svg.HPAT.size())):
				if i == int(h.get("p", 0)):
					st = pgs.size()
				var tx := Svg.helmet_tex({"a": h.a, "b": h.b, "c": h.get("c", "#f3f4f6"), "p": i, "v": int(h.get("v", 0)), "sp": []}, 56, 2)
				var w := 50 + 22 * Ui.D()
				kids.append(Ui.ht(Ui.img(tx, w, w * 0.84), CareerUiFlow.T(str(Svg.HPAT[i])), i == int(h.get("p", 0)), hset.bind("p", i)))
			pgs.append(Ui.grid(4, kids, 6))
		return Ui.pager(pgs, st, 7)
	if part == 1:
		var hk := int(Career.SG.get("hk", 0))
		var kk: String = ["a", "b", "c"][hk]
		var its: Array = []
		for kt: Array in [["a", "Base"], ["b", "Dibujo"], ["c", "Detalle"]]:
			its.append([CareerUiFlow.T(str(kt[1])), Color(str(h.get(kt[0], "#f3f4f6")))])
		var sel := Svg.HCOL2.find(str(h.get(kk, "#f3f4f6")))
		return Ui.vbox(8, [Ui.hsl(its, hk, func(q: int) -> void:
			Career.SG["hk"] = q
			again.call()), Ui.pal(_cols(Svg.HCOL2), sel, func(i: int) -> void: hset.call(kk, Svg.HCOL2[i]))])
	var kids: Array = []
	for i in Svg.HVIS.size():
		var v: Array = Svg.HVIS[i]
		kids.append(Ui.ht(_vz(Color(str(v[1])), Color(str(v[2]))), CareerUiFlow.T(str(v[0])), i == int(h.get("v", 0)), hset.bind("v", i)))
	return Ui.grid(5, kids, 6)


## .vz — muestra de lente de visera: pastilla con el tinte (k) y el reflejo (l)
static func _vz(k: Color, l: Color) -> Control:
	var s := Ui.st([Ui.lin(160, [[0.0, l], [0.72, k], [1.0, k]])], 9)
	s.radius = [9 * Ui.S, 9 * Ui.S, 13 * Ui.S, 13 * Ui.S]
	s.edges = [[0.0, 2 * Ui.S, Color(1, 1, 1, 0.35)]]
	s.shadows = [[0.0, 2 * Ui.S, 4 * Ui.S, Color(0, 0, 0, 0.55)]]
	var b := Ui.box(s)
	b.custom_minimum_size = Vector2(46, 18) * Ui.S
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return Ui.margin(b, 0, 2, 0, 3)
