extends Control
## Galería del kit de interfaz (Ui): enseña todos los componentes y reconstruye pantallas reales de la web
## con datos de mentira para comprobar que el kit basta y que se ven igual.
## Argumentos (tras --):  --page=N (0..)  --shot=ruta.png (guarda la imagen y sale)  --wait=s
## Páginas: 0–5 galería de componentes · 6 Campeonato · 7 Resultados · 8 Podio · 9 Entrevista/prensa ·
## 10 Ajustes · 11 Ofertas · 12 Noticias · 13 Piloto nuevo

const N_PAGES := 14
var args := {}
var page := 0
var scr: Ui.Screen
var _svg: Variant = null
var _fns := {}
var tab_sel := 0
var seg_sel := 2


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	page = int(args.get("page", "0"))
	if ResourceLoader.exists("res://scripts/svg.gd") and not args.has("nosvg"):
		_svg = load("res://scripts/svg.gd")
	scr = Ui.screen()
	add_child(scr)
	_paint()
	if args.has("shot"):
		await get_tree().create_timer(float(args.get("wait", "1.3"))).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args.shot)
		print("captura ", args.shot)
		get_tree().quit()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and e is InputEventKey:
		var k := (e as InputEventKey).keycode
		if k == KEY_RIGHT or k == KEY_LEFT:
			_go(1 if k == KEY_RIGHT else -1)


func _go(d: int) -> void:
	page = (page + d + N_PAGES) % N_PAGES
	_paint()


# ---- gráficos de prueba: los de Svg (escudos, cascos, banderas) si están; si no, huecos de color
func _team(i: int) -> Dictionary:
	var l: Array = Game.teams.get("kart", [])
	return l[i % maxi(1, l.size())] if not l.is_empty() else {}


func _tx(fn: String, a: Array) -> Texture2D:
	if _svg == null:
		return null
	if _fns.is_empty():
		for m: Dictionary in (_svg as Script).get_script_method_list():
			_fns[m.name] = true
	if not _fns.has(fn):
		return null
	var r: Variant = _svg.callv(fn, a)
	return r as Texture2D


func _logo(i: int, sz := 24.0) -> Texture2D:
	var t := _team(i)
	return _tx("logo_tex", [t, sz]) if not t.is_empty() else null


func _helm(i: int, sz := 50.0) -> Texture2D:
	var cols := ["#e10600", "#ffd400", "#2fd16b", "#1f6bff", "#ff3fa4", "#f3f4f6", "#7a2cff"]
	return _tx("helmet_tex", [{"a": cols[i % 7], "b": cols[(i + 1) % 7], "c": cols[(i + 2) % 7], "p": (i * 3 + 2) % 12, "v": i % 4, "sp": []}, sz])


func _flag(c: String) -> Texture2D:
	return _tx("flag_tex", [c])


func _nav() -> Control:
	var l := Ui.lnk("‹", _go.bind(-1), Ui.MUTE, 16)
	var r := Ui.lnk("›", _go.bind(1), Ui.MUTE, 16)
	return Ui.hbox(2, [l, Ui.t("%d / %d" % [page + 1, N_PAGES], "d7 12 ls.06", Ui.MUTE), r])


func _paint() -> void:
	scr.clear()
	scr.set_foot(null)
	match page:
		0: _g_basicos()
		1: _g_tablas()
		2: _g_piloto()
		3: _g_prensa()
		4: _g_logros()
		5: _g_formularios()
		6: _p_campeonato()
		7: _p_resultados()
		8: _p_podio()
		9: _p_entrevista()
		10: _p_ajustes()
		11: _p_ofertas()
		12: _p_noticias()
		13: _p_piloto_nuevo()
	if not args.has("noent"):
		scr.enter()


# =====================================================================================================
#  galería de componentes
# =====================================================================================================

func _g_basicos() -> void:
	scr.add(Ui.top("Kit · básicos", _nav()))
	scr.add(Ui.gain([["P1", "general"], ["72", "puntos"], ["3.100 €", "dinero"]], "slim"))
	scr.add(Ui.seg(["Carrera", "Circuito", "Campeonato"], 0, Callable(), [0, 2, 0]))
	scr.add(Ui.pn([Ui.eb("Dificultad · .ch"), Ui.ch(["Fácil", "Medio", "Difícil"], 1),
		Ui.eb(".chips"), Ui.chips(["Seco", "Lluvia", "Al azar", "Noche"], [0, 2]),
		Ui.kvs([["Circuito · .st2", Ui.st2("2 / 38")], ["Sueldo", "7.000 € / temporada"], ["Romper contrato", "−1.800 €", Ui.BAD]])], "pn", 6))
	scr.add(Ui.gain([["40", "afición"], ["64", "equipo"]]))
	scr.add(Ui.gain([["+13", "puntos"], ["+2", "desarrollo"], ["+0,5", "valoración", Ui.OK], ["+808 €", "primas"]], "g4"))
	scr.add(Ui.tv("Paddock TV", "rueda de prensa"))
	scr.add(Ui.hbox(6, [Ui.bdg("Novato"), Ui.tg("rookie", "rk"), Ui.tg("HS", "hs"), Ui.flp(), Ui.slant("Ronda 6 de 6"), Ui.slant("Karting", Color("#ff7a00"))]))
	scr.add(Ui.note("Texto de ayuda [b]con negrita[/b] y [color=#ff6b60]color[/color]: la pole da 2 puntos de campeonato."))
	scr.add(Ui.sp())
	scr.add(Ui.btn("Trayectoria", func() -> void: Ui.toast(scr.over, "Vuelta rápida", "g"), "Empieza en el karting y llega a lo más alto"))
	scr.add(Ui.btn("Modo libre", func() -> void: Ui.toast(scr.over, "Bandera amarilla", "y"), "Elige circuito y coche, y a correr", true))
	scr.add(Ui.btn("Ajustes", Callable(), "", true, 9))


func _g_tablas() -> void:
	scr.add(Ui.top("Kit · tablas y barras", _nav()))
	scr.add(Ui.pn([Ui.tb([
		Ui.trow_lg(1, _logo(3), "Moreno", "Garbí Racing", 72, true),
		Ui.trow_lg(2, _logo(1), "Dorval", "Volta Junior", 68),
		Ui.trow_l1(3, _logo(2), "Kessel", 78, "Lince Motorsport", "+2.65", false, Ui.flp()),
		Ui.trow_l1(4, _logo(3), "Moreno", 67, "Garbí Racing", "+4.58", true),
		Ui.trow_dot(5, Color("#00b8c4"), "Jorba", "Cierzo Kart", 43),
		Ui.trow(6, Ui.hbox(6, [Ui.t("Genérica", "b6 13.5"), Ui.tyc("B", Color("#ff3b30")), Ui.tyc("M", Color("#ffd400")), Ui.tagbox("1 parada"), Ui.tagbox("sí", Ui.INK, true)]), Ui.psu([["2", Color("#ff3b30")], ["3", Color("#2ea8ff")]]))])]))
	scr.add(Ui.pn([Ui.hfh("Campeón", ["Años", "Tít."]),
		Ui.tb([Ui.trow(1, Ui.t("Farias", "b6 13.5"), Ui.hbox(0, [Ui.hn("2019"), Ui.hn(2, true)])), Ui.trow(2, Ui.t("Ishikawa", "b6 13.5"), Ui.hbox(0, [Ui.hn("2012"), Ui.hn(2, true)]))])]))
	scr.add(Ui.pn([Ui.meter("Afición", 0.4, "40", Color("#ffb400")), Ui.meter("Equipo", 0.59, "59"),
		Ui.prof("Ritmo", 6, 8, "84"), Ui.prof("Qualy", 7, 8, "88"),
		Ui.hbox(10, [Ui.t("Nivel", "b4 12.5", Ui.MUTE), Ui.lvl(3), Ui.sp(0), Ui.wvl(86), Ui.wvl(79), Ui.wvl(72), Ui.wvl(82, null, false)]),
		Ui.psc([["Motor", "+2", Color("#ff3b30")], ["Aero", "+1", Color("#2ea8ff")], ["Chasis", "0", Color("#ffd400")], ["Tracción", "+3", Color("#2fd16b")]])], "pn", 6))
	scr.add(Ui.ssn([["R1", "P1", "p1"], ["R2", "P2", "p2"], ["R3", "P7", "dn"], ["R4", "–", ""], ["R5", "P3", "p3"], ["R6", "Hoy", "now"]]))
	scr.add(Ui.duel("[color=#2fd16b]★[/color] [color=#f3f4f6][b]Líder del campeonato[/b][/color]", "[color=#ff6b60]▼[/color] Dorval [color=#f3f4f6][b]−4 pts[/b][/color]"))
	scr.add(Ui.pn([Ui.upc("Motor", "Velocidad en las rectas · Ayuda aquí", 2, Color("#ff3b30"), "+3", Callable(), false),
		Ui.line(), Ui.upc("Aerodinámica", "Agarre en curvas rápidas · Clave aquí", 3, Color("#2ea8ff"), "+4")]))


func _g_piloto() -> void:
	scr.add(Ui.top("Kit · piloto y equipo", _nav()))
	scr.add(Ui.drv_head(_helm(0), "Jorge Moreno", "Karting · Garbí Racing", Callable(), Callable(), Callable(), _flag("ES")))
	scr.add(Ui.lic(_helm(0, 96), "Jorge", "Moreno", "España", "14 años · Karting", _tx("num_tex", ["27"]), _flag("ES")))
	scr.add(Ui.tdd(_helm(0, 52), "Jorge", "Moreno", "14 años · debutante", null, _flag("ES")))
	scr.add(Ui.tcard(_logo(2, 44), "Lince Motorsport", 3, "Piloto n.º 2 · 5.100 € por temporada", Color("#e10600"), null, [Ui.btn("Ver contrato", Callable(), "", true, 9)]))
	scr.add(Ui.ctm(_logo(5, 44), "Cierzo Kart", "Karting · 2.º de 10 equipos", 5, Color("#00b8c4"), Color("#16181c")))
	scr.add(Ui.tdr("P1–9", "Equipos punteros", "Pueden quererte de n.º 1", Color("#ffd43a"), [_logo(1, 22), _logo(5, 22), _logo(0, 22)]))
	scr.add(Ui.pn([Ui.tmv({"helmet": _helm(0, 44), "name": "Moreno", "sub": "N.º 2 · val. 66", "pts": 72, "me": true}, {"helmet": _helm(4, 44), "name": "Hask", "sub": "N.º 1 · val. 69", "pts": 12}, "+60", 0.86, Color("#ff7a00"))], "hero"))
	scr.add(Ui.hbox(8, [Ui.grow(Ui.carbox(_tx("car_web_tex", ["kart", 3]), 64, 60), 1, false), Ui.rps(1), Ui.rps(2), Ui.rps(15)]))


func _g_prensa() -> void:
	scr.add(Ui.top("Kit · prensa", _nav()))
	scr.add(Ui.prw(_helm(2, 38), "Colomer", "P1 · Volta Junior", "«Coche perfecto y carrera redonda. Hoy no había quien nos ganara»"))
	scr.add(Ui.bub("Pregunta", "Salías P21 y acabas P15. ¿Cómo se remonta así?", _tx("_load_tex", ["res://assets/ui/reportero.png"])))
	scr.add(Ui.ans("Humilde", "Con la estrategia perfecta del equipo", Ui.OK))
	scr.add(Ui.ans("Ambicioso", "Con mi ritmo, salir atrás da igual", Color("#ff9d1c")))
	scr.add(Ui.paper("Diario del Paddock", "Edición de carreras", "«Con la estrategia perfecta del equipo»", "Jorge Moreno, tras acabar P15 en Kartódromo Vesubio."))
	scr.add(Ui.fx([["Equipo +4", "up"], ["Afición −2", "dn"], ["Humilde", ""]]))
	scr.add(Ui.news("Motorsport hoy", "Temporada 1 · jornada 5 de 6", "Moreno se lleva la victoria en Karting La Sarthe", "Karting.", [
		Ui.nr("Kart", "Moreno gana en Karting La Sarthe", "2.º Colomer · 3.º Dorval — Líder: Moreno, 72 pts", true),
		Ui.nr("F1", "Beaumont gana en Towcester Park", "2.º Dragovic · 3.º Falcone — Líder: Adler, 65 pts")]))


func _g_logros() -> void:
	scr.add(Ui.top("Kit · logros y camino", _nav()))
	var cup := _tx("cup_tex", ["g"])
	scr.add(Ui.pn([Ui.rows([Ui.achr(cup, "Primera pole en Karting", "Sal desde la pole", "+2.000 €"), Ui.achr(cup, "Campeón de Karting", "Gana el campeonato de pilotos", "+10.000 €", false)], 5)]))
	scr.add(Ui.vit([["Campeonatos", []], ["Victorias", [[cup, "T1"], [cup, "T1"], [_tx("cup_tex", ["s"]), "T1"]]]], 40))
	scr.add(Ui.step("Karting", "Estás aquí · acaba entre los 3 primeros", "now"))
	scr.add(Ui.lk())
	scr.add(Ui.step("Fórmula de promoción", "Tu primer monoplaza", "done"))
	scr.add(Ui.lk())
	scr.add(Ui.fork([Ui.step("Fórmula 1", "La cima", "lock"), Ui.step("GT", "Resistencia", "lock"), Ui.step("IndyCar", "Óvalos", "lock")]))
	scr.add(Ui.fold("Cómo funciona", "3 notas", Ui.note("Cada temporada todos los equipos estrenan coche."), true))
	scr.add(Ui.pn([Ui.ckr(1, "Blando", "Unas 5 vueltas", Color("#ff3b30"), Ui.tagbox("Salida", Color.WHITE, true)), Ui.line(), Ui.wrr(2, "Karting Riva Sud", "2.º Jorba · 3.º Sáez", "Moreno", _logo(3, 22), "", _flag("IT")), Ui.line(Color(1, 1, 1, 0.06)), Ui.wrr(6, "Kartódromo Vesubio", "Próxima carrera", "", null, "nx", _flag("IT"))], "pn", 7))


func _g_formularios() -> void:
	scr.add(Ui.top("Kit · formularios", _nav()))
	scr.add(Ui.grid(2, [Ui.fld("Nombre", "Jorge", "Nombre", 12), Ui.fld("Apellido", "", "Apellido", 14)], 10))
	scr.add(Ui.pn([Ui.rows([Ui.natr(_flag("EC"), "Ecuador"), Ui.natr(_flag("ES"), "España", true)])]))
	var cols := []
	for c in ["#e10600", "#ff7a00", "#ffd400", "#2fd16b", "#00b8c4", "#1f6bff", "#7a2cff", "#ff3fa4", "#f3f4f6", "#16181c"]:
		cols.append(Color(c))
	scr.add(Ui.pn([Ui.eb("Color del número · .sw"), Ui.sw(cols, 0), Ui.hsl([["Base", cols[0]], ["Dibujo", cols[2]], ["Detalle", cols[8]]], 0), Ui.pal(cols, 0),
		Ui.grid(4, [Ui.ht(_helm(1, 50), "Liso"), Ui.ht(_helm(2, 50), "Llamas", true), Ui.ht(_helm(3, 50), "Rayo"), Ui.ht(_helm(4, 50), "Olas")], 6),
		Ui.hgrid(["Clásico", "Recto", "Círculo", "Placa"], 1)], "pn", 7))
	scr.add(Ui.grid(2, [Ui.lfc(_tx("_load_tex", ["res://assets/ui/vida/sim.jpg"]), "40.000 €", "Simulador", [["+0,5 valoración / temporada", ""]], false, false), Ui.lfc_sum("Mantenimiento", "0 €", "por temporada · 5 % del precio", 0, 7)], 8))
	scr.add(Ui.sp())
	scr.add(Ui.btn("Mostrar aviso", func() -> void: Ui.alert(scr.over, "Has abandonado", "Accidente", "La carrera sigue sin ti a cámara rápida.", "Ver resultado")))


# =====================================================================================================
#  pantallas reales reconstruidas con el kit
# =====================================================================================================

func _career_tabs() -> void:
	var its := [{"txt": "Carrera", "icon": _tx("tab_tex", [0, tab_sel == 0])}, {"txt": "Coche", "icon": _tx("car_web_tex", ["kart", 3]), "icon_w": 48, "icon_h": 48, "icon_rot": -90},
		{"txt": "Piloto", "icon": _tx("volante_tex", ["kart"]), "icon_w": 48, "icon_h": 33}, {"txt": "Casco", "icon": _helm(0, 40), "icon_w": 38, "icon_h": 32},
		{"txt": "Equipo", "icon": _logo(3, 30), "icon_w": 28, "icon_h": 28}, {"txt": "Mundo", "icon": _tx("tab_tex", [5, tab_sel == 5])}]
	scr.set_foot(Ui.tabs(its, tab_sel, func(i: int) -> void:
		tab_sel = i
		_paint()))


## Trayectoria › Carrera › Campeonato (web: renderCareer, tab 0, SG.c0=2)
func _p_campeonato() -> void:
	scr.add(Ui.drv_head(_helm(0), "Jorge Moreno", "Karting · Garbí Racing", Callable(), Callable(), _go.bind(1), _flag("ES")))
	scr.add(Ui.gain([["P1", "general"], ["72", "puntos"], ["3.100 €", "dinero"]], "slim"))
	scr.add(Ui.seg(["Carrera", "Circuito", "Campeonato"], seg_sel, func(i: int) -> void:
		seg_sel = i
		_paint()))
	scr.add(Ui.seg(["Pilotos", "Equipos"], 0))
	var data := [["Moreno", 3, 72], ["Dorval", 1, 68], ["Colomer", 1, 48], ["Kessel", 2, 30], ["Moraga", 4, 28], ["Jorba", 5, 27], ["Novak", 4, 25], ["Ibarrola", 5, 22], ["Arlandis", 0, 21], ["Espinosa", 2, 19], ["Bertrán", 0, 15], ["Rasmus", 6, 12]]
	var rows := []
	for i in data.size():
		rows.append(Ui.trow_lg(i + 1, _logo(data[i][1]), data[i][0], str(_team(data[i][1]).get("name", "Equipo")), data[i][2], i == 0))
	scr.add(Ui.pn([Ui.tb_pager(rows, 7, 0)], "pn", 0, 5))
	_career_tabs()


## Resultados de carrera (web: showResults)
func _p_resultados() -> void:
	scr.add(Ui.eb("Kartódromo Vesubio · Kart"))
	scr.add(Ui.rhd("Carrera terminada", "Salías P12 · ganas 8 · +4,58 s respecto a Dorval", 4))
	scr.add(Ui.gain([["+13", "puntos"], ["+2", "desarrollo"], ["+0,5", "valoración", Ui.OK], ["+808 €", "primas"]], "g4"))
	scr.add(Ui.note("Puntos extra: vuelta rápida: Ibarrola"))
	scr.add(Ui.note("Objetivo de patrocinador cumplido: Ruta 9, Nimbus, Voltio · +259 €"))
	var data := [["Dorval", 1, 82, "353.55 s"], ["Kessel", 2, 78, "+2.65"], ["Colomer", 1, 79, "+4.43"], ["Moreno", 3, 67, "+4.58"], ["Jorba", 5, 77, "+5.22"], ["Ibarrola", 5, 74, "+6.10"], ["Novak", 4, 71, "+7.92"]]
	var rows := []
	for i in data.size():
		rows.append(Ui.trow_l1(i + 1, _logo(data[i][1], 22), data[i][0], data[i][2], str(_team(data[i][1]).get("name", "Equipo")), data[i][3], i == 3))
	var pgs := []
	for i in range(0, rows.size(), 5):
		pgs.append(Ui.tb(rows.slice(i, i + 5)))
	scr.add(Ui.pn([Ui.pager(pgs)], "pn", 0, 5))
	scr.add(Ui.note("Tu mejor vuelta: 62.95s · salidas de pista: 0"))
	scr.add(Ui.sp())
	scr.add(Ui.btn("Continuar", _go.bind(1)))


## Podio (web: renderPodium)
func _p_podio() -> void:
	scr.over.add_child(Ui.confetti(20))
	scr.add(Ui.eb("Entrega de trofeos · Kartódromo Vesubio"))
	scr.add(Ui.big("Podio"))
	var P := [
		{"name": "Colomer", "team": "Volta Junior", "helmet": _helm(2, 92), "cup": _tx("cup_tex", ["g"]), "logo": _logo(1, 34), "time": "276.52 s", "flag": _flag("AR")},
		{"name": "Arlandis", "team": "Rayo Kart", "helmet": _helm(4, 74), "cup": _tx("cup_tex", ["s"]), "logo": _logo(0, 28), "time": "+3.07", "flag": _flag("PE")},
		{"name": "Jorba", "team": "Cierzo Kart", "helmet": _helm(6, 74), "cup": _tx("cup_tex", ["b"]), "logo": _logo(5, 28), "time": "+5.48", "flag": _flag("CO"), "me": false}]
	scr.add(Ui.pdm(P))
	scr.add(Ui.note("[center]Colomer recoge el trofeo de ganador. Tú has terminado P15: el podio queda a 12 puestos."))
	scr.add(Ui.btn("A la rueda de prensa", _go.bind(1)))


## Entrevista y titular (web: renderInt + ACT.ians)
func _p_entrevista() -> void:
	scr.add(Ui.tv("Paddock TV", "en directo · zona mixta"))
	scr.add(Ui.drv(_helm(0), "Jorge Moreno", "P15 en Kartódromo Vesubio"))
	scr.add(Ui.bub("Pregunta", "Salías P21 y acabas P15. ¿Cómo se remonta así?", _tx("_load_tex", ["res://assets/ui/reportero.png"])))
	scr.add(Ui.ans("Humilde", "Con la estrategia perfecta del equipo", Ui.OK, _go.bind(1)))
	scr.add(Ui.ans("Cercano", "Adelantando sin miedo: es lo que le gusta a la gente", Color("#ffb400")))
	scr.add(Ui.ans("Ambicioso", "Con mi ritmo, salir atrás da igual", Color("#ff9d1c")))
	scr.add(Ui.note("Tu respuesta cambia cómo te ven la afición y el equipo."))


## Ajustes (web: renderSet)
func _p_ajustes() -> void:
	scr.add(Ui.top("Ajustes", Ui.lnk("‹ Volver", _go.bind(1))))
	for r: Array in [["Idioma", ["Español", "English"], 0], ["Dificultad", ["Fácil", "Medio", "Difícil"], 1], ["Distancia de carrera", ["3 v.", "5 v.", "25 %", "50 %", "100 %"], 1], ["Control", ["1 dedo", "Gas + freno"], 0], ["Cámara", ["Girada", "Fija", "Completa"], 0]]:
		scr.add(Ui.pn([Ui.eb(r[0]), Ui.ch(r[1], r[2])], "pn", 6))
	scr.add(Ui.note("1 dedo: mantén pulsado para acelerar; al soltar, el coche frena solo. Para cambiar de carril, desliza un poco el dedo hacia ese lado."))
	scr.add(Ui.sp())


## Ofertas de pretemporada (web: renderPre)
func _p_ofertas() -> void:
	scr.add(Ui.drv(_helm(0), "Ofertas", "Has quedado P18 de 31 en las pruebas"))
	var T := [[2, "#e10600", 3, "5.100"], [4, "#ffd400", 3, "4.600"], [6, "#7a2cff", 2, "4.100"]]
	for o: Array in T:
		var tm := _team(o[0])
		scr.add(Ui.tcard(_logo(o[0], 44), str(tm.get("name", "Equipo")), o[2], "Piloto n.º 2 · %s € por temporada" % o[3], Color(str(o[1])), _tx("car_web_tex", ["kart", o[0]]), [Ui.btn("Ver contrato", _go.bind(1), "", true, 9)]))


## Noticias de nueva temporada (web: renderNews)
func _p_noticias() -> void:
	scr.add(Ui.eb("Temporada 2 · mercado y novedades"))
	scr.add(Ui.big("El paddock se mueve"))
	var items := []
	for s in ["Pagas 1.800 € para romper tu contrato", "Ivanov (Écurie Mistral) gana el campeonato de Fórmula de promoción", "Ekstrom (Silberwerk) gana el campeonato de Fórmula 1", "Engel (Scuderia Notte) gana el campeonato de GT", "Abbott (Lakeshore Racing) gana el campeonato de IndyCar", "Cierzo Kart estrena un coche mejor que el del año pasado", "Otra noticia de la segunda página"]:
		items.append(Ui.t(s, "b4 14/1.3 w"))
	var pgs := []
	for i in range(0, items.size(), 6):
		pgs.append(Ui.rows(items.slice(i, i + 6), 7 + 5 * Ui.D()))
	scr.add(Ui.pn([Ui.pager(pgs)]))
	scr.add(Ui.btn("Empezar la temporada", _go.bind(1)))


## Piloto nuevo, paso 1 (web: renderNew)
func _p_piloto_nuevo() -> void:
	scr.add(Ui.top("Tu piloto", Ui.lnk("‹ Volver", _go.bind(1))))
	scr.add(Ui.lic(_helm(0, 96), "Jorge", "Moreno", "España", "14 años · Karting", _tx("num_tex", ["27"]), _flag("ES")))
	scr.add(Ui.seg(["Piloto", "Dorsal", "Casco"], 0))
	scr.add(Ui.grid(2, [Ui.fld("Nombre", "Jorge", "Nombre", 12), Ui.fld("Apellido", "Moreno", "Apellido", 14)], 10))
	var nat := [["KR", "Corea del Sur"], ["DK", "Dinamarca"], ["EC", "Ecuador"], ["US", "EE. UU."], ["ES", "España"]]
	var rows := []
	for n: Array in nat:
		rows.append(Ui.natr(_flag(n[0]), n[1], n[0] == "ES"))
	var p := Ui.pn([Ui.eb("País"), Ui.pager([Ui.rows(rows), Ui.rows([Ui.natr(_flag("FI"), "Finlandia")])])], "pn", 4)
	scr.add(Ui.grow(p))
	scr.add(Ui.btn("Siguiente", _go.bind(1)))
