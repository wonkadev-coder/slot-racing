extends "res://scripts/career_world.gd"
## Trayectoria · guardado, partida nueva, logros, desarrollo del coche, contratos, pretemporada y tests (portado de index.html).

const BAK := "user://partida.bak.json"
const SAVE := "user://partida.json"


func _ready() -> void:
	norm(Game.teams)
	for cat in WCATS:
		var l: Array = []
		for t in TEAMS(cat):
			l.append(t.get("car"))
		CAR0[cat] = l
	NATS = NATS0.duplicate()
	NATS.sort_custom(func(a, b): return _fold(a[1]) < _fold(b[1]))
	for k in NATSUR:
		for n in NATSUR[k].split(" "):
			NATM[n] = k
	DEFW = genWorld(20260)
	sync()


func _fold(s: String) -> String:
	return s.to_lower().replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o").replace("ú", "u").replace("ñ", "n~")


# ---------- guardado ----------
## revisa la partida si ha cambiado (recién cargada o importada): números enteros, migración, coches del año e historia.
## Llamar después de Game.import_save() o de asignar Game.sv a mano. Devuelve true si hay partida.
func sync() -> bool:
	if Game.sv == null:
		if _seen != null:
			_seen = null
			applyTC()
		return false
	if is_same(Game.sv, _seen):
		return true
	_seen = Game.sv
	norm(Game.sv)
	migrate()
	applyTC()
	if g("w") == null:
		SV["w"] = genWorld(_now() % 1000000000)
		SV.w[SV.cat][SV.liv * int(SPT[SV.cat])] = null
	regrid()
	return true


func _now() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func persist() -> void:
	if SV == null:
		return
	SV["ts"] = _now()
	Game.save()


## copia de la partida que se borra: se puede recuperar desde la portada
func bakSave() -> void:
	if FileAccess.file_exists(SAVE):
		var f := FileAccess.open(BAK, FileAccess.WRITE)
		if f:
			f.store_string(FileAccess.get_file_as_string(SAVE))


## la copia recuperable (Dictionary) o null si no hay o es la misma partida que la actual
func bakGet() -> Variant:
	if not FileAccess.file_exists(BAK):
		return null
	var b = JSON.parse_string(FileAccess.get_file_as_string(BAK))
	if not (b is Dictionary) or b.get("v", 0) != 1 or not b.get("cat"):
		return null
	if SV != null and b.get("name") == SV.name and b.get("season") == SV.season and b.get("race") == SV.race and b.get("cat") == SV.cat:
		return null
	return b


## recupera la copia; la partida actual pasa a ser la copia
func recover() -> bool:
	var b = bakGet()
	if b == null:
		return false
	var cur := FileAccess.get_file_as_string(SAVE) if SV != null and FileAccess.file_exists(SAVE) else ""
	Game.sv = b
	sync()
	if cur != "":
		var f := FileAccess.open(BAK, FileAccess.WRITE)
		if f:
			f.store_string(cur)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BAK))
	persist()
	return true


## borra la partida actual (queda la copia recuperable)
func wipe() -> void:
	if SV != null:
		Game.save()
	bakSave()
	Game.sv = null
	_seen = null
	applyTC()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


## partida nueva (ACT.create). d: {name: nombre, sur: apellido, num: dorsal, nat: país, helm: {a, b, c, p, v}, ns: {s, a, b}}; seed_v: semilla del mundo (pruebas)
func newGame(d: Dictionary = {}, seed_v: int = -1) -> void:
	var fn: String = str(d.get("name", "")).strip_edges().substr(0, 12)
	var sur: String = str(d.get("sur", "")).strip_edges()
	var n: String = sur if sur != "" else (fn if fn != "" else "Piloto")
	var num := ""
	for ch in str(d.get("num", "")):
		if ch >= "0" and ch <= "9":
			num += ch
	num = (num if num != "" else "27").substr(0, 2)
	var h: Dictionary = d.get("helm", {})
	var ns: Dictionary = d.get("ns", {"s": 0, "a": "#ffffff", "b": "#16181c"})
	var pts: Array = []
	pts.resize(nSeat("kart"))
	pts.fill(0)
	Game.sv = null
	applyTC()
	Game.sv = {"v": 1, "gv": 4, "name": n.substr(0, 14), "fname": fn if sur != "" else "", "nat": d.get("nat", "ES"),
		"helm": {"a": h.get("a", "#e10600"), "b": h.get("b", "#ffd400"), "c": h.get("c", "#f3f4f6"), "p": int(h.get("p", 2)), "v": int(h.get("v", 0)), "sp": []},
		"ns": ns.duplicate(), "num": num, "liv": 0, "age": 14, "season": 1, "hist": [], "lead": false, "cat": "kart", "race": 0, "pts": pts,
		"w": genWorld(seed_v if seed_v >= 0 else _now() % 1000000000), "money": 0, "pre": {"start": 1, "left": 3, "res": {}}}
	_seen = Game.sv
	applyTC()
	persist()


# ---------- logros y trofeos ----------
## todos los logros: [{id, n (nombre), d (descripción), r (premio en €)}]
func achAll() -> Array:
	if _ach.size():
		return _ach
	var rw := {"kart": 2000, "promo": 6000, "gp": 40000, "gt": 30000, "indy": 30000}
	for k in WCATS:
		var n: String = CATS[k].name
		_ach.append({"id": "pole_" + k, "n": "Primera pole en " + n, "d": "Sal desde la pole", "r": rw[k]})
		_ach.append({"id": "pod_" + k, "n": "Primer podio en " + n, "d": "Acaba entre los tres primeros", "r": rw[k]})
		_ach.append({"id": "win_" + k, "n": "Primera victoria en " + n, "d": "Gana una carrera", "r": rw[k] * 2})
		_ach.append({"id": "ch_" + k, "n": "Campeón del mundo" if k == "gp" else "Campeón de " + n, "d": "Gana el campeonato de pilotos", "r": rw[k] * 5})
	_ach.append_array([{"id": "hat", "n": "Hat-trick", "d": "Pole, victoria y vuelta rápida en la misma carrera", "r": 25000},
		{"id": "rem", "n": "Remontada", "d": "Gana saliendo del 10.º o más atrás", "r": 25000},
		{"id": "wet", "n": "Maestro de la lluvia", "d": "Gana una carrera en mojado", "r": 20000},
		{"id": "n1", "n": "Jefe de filas", "d": "Acaba una temporada por delante de tu compañero", "r": 10000},
		{"id": "tch", "n": "Campeón por equipos", "d": "Gana el campeonato de equipos", "r": 30000},
		{"id": "w10", "n": "Diez victorias", "d": "Gana 10 carreras", "r": 40000},
		{"id": "p25", "n": "Habitual del cajón", "d": "Sube 25 veces al podio", "r": 40000},
		{"id": "fan", "n": "Ídolo de la afición", "d": "Llega a 90 de afición", "r": 15000},
		{"id": "mil", "n": "Millonario", "d": "Reúne 1.000.000 €", "r": 0}])
	return _ach


func _achOK(id: String, e: Dictionary) -> bool:
	var p := id.split("_")
	if p.size() == 2:
		return cnt(p[0], p[1]) > 0
	match id:
		"hat": return bool(e.get("hat", false))
		"rem": return bool(e.get("rem", false))
		"wet": return bool(e.get("wetWin", false))
		"n1": return bool(e.get("n1", false))
		"tch": return bool(e.get("tch", false))
		"w10": return cntAll("win") >= 10
		"p25": return cntAll("pod") >= 25
		"fan": return rep().fans >= 90
		"mil": return g("money", 0) >= 1000000
	return false


## comprueba los logros; los nuevos se apuntan en SV.ach (id → temporada), dan su premio y quedan en SV.achQ para enseñarlos
func achCheck(e: Dictionary = {}) -> void:
	if g("ach") == null:
		SV["ach"] = {}
	for a in achAll():
		if not SV.ach.has(a.id) and _achOK(a.id, e):
			SV.ach[a.id] = g("season", 1)
			SV["money"] = g("money", 0) + a.r
			if g("achQ") == null:
				SV["achQ"] = []
			SV.achQ.append(a.id)


func achRow(a: Dictionary, on_v: bool) -> Dictionary:
	return {"id": a.id, "n": T(a.n), "d": T(a.d), "on": on_v, "prize": "✓" if on_v and not a.r else ("+" + eur(a.r) if a.r else "")}


## logros recién desbloqueados (vacía la cola): {rows: [achRow…], more: texto o ""}
func achList(mx: int = 3) -> Dictionary:
	var q: Array = g("achQ", [])
	if q.is_empty():
		return {"rows": [], "more": ""}
	SV["achQ"] = []
	persist()
	var rows: Array = []
	for id in q.slice(0, mx):
		for a in achAll():
			if a.id == id:
				rows.append(achRow(a, true))
	return {"rows": rows, "more": T("y " + str(q.size() - mx) + " logros más") if q.size() > mx else ""}


## pestaña Logros: {n, total, rows} (los conseguidos primero)
func achView() -> Dictionary:
	var u: Dictionary = g("ach", {})
	var a: Array = achAll().duplicate()
	jsort(a, func(x, y): return (1 if u.has(y.id) else 0) - (1 if u.has(x.id) else 0))
	var rows: Array = []
	var n := 0
	for x in a:
		rows.append(achRow(x, u.has(x.id)))
		n += 1 if u.has(x.id) else 0
	return {"n": n, "total": a.size(), "rows": rows}


## vitrina: {champs: [{cup, size, txt}], wins: [{cat, n, txt}], p2, p3, any}. SV.tro: [puesto 1-3 | "c" | "t", categoría, temporada, circuito]
func vitrina() -> Dictionary:
	var tro: Array = g("tro", [])
	var ch: Array = []
	for t in tro:
		if str(t[0]) == "c" or str(t[0]) == "t":
			ch.append(t)
	var champs: Array = []
	for t in ch.slice(-5) if ch.size() > 5 else ch:
		var drv: bool = str(t[0]) == "c"
		champs.append({"kind": str(t[0]), "size": 58 if drv else 48, "txt": T("Pilotos" if drv else "Equipos") + " · " + str(yr(t[2]))})
	var wins: Array = []
	for k in WCATS:
		var q := 0
		for t in tro:
			if str(t[0]) == "1" and t[1] == k:
				q += 1
		if q:
			wins.append({"cat": k, "n": q, "txt": str(q) + " · " + T(CATSHORT[k])})
	var n2 := 0
	var n3 := 0
	for t in tro:
		n2 += 1 if str(t[0]) == "2" else 0
		n3 += 1 if str(t[0]) == "3" else 0
	return {"champs": champs, "wins": wins, "p2": n2, "p3": n3, "p2txt": str(n2) + " · 2.º", "p3txt": str(n3) + " · 3.º", "any": tro.size() > 0, "name": SV.name}


# ---------- temporada y desarrollo del coche ----------
func newSeason(cat: String) -> void:
	var c: Dictionary = CATS[cat]
	SV["cat"] = cat
	SV["sv"] = 2
	SV["race"] = 0
	var n := nSeat(cat)
	var pts: Array = []
	pts.resize(n)
	pts.fill(0)
	SV["pts"] = pts
	var sk: Array = []
	for i in n - 1:
		sk.append(float("%.3f" % (c.sk[0] + (c.sk[1] - c.sk[0]) * R())))
	SV["sk"] = sk
	SV["up"] = baseUp(catTeams()[SV.liv])
	SV["dev"] = 2
	SV["tu"] = null
	SV["last"] = null
	SV["wr"] = {}
	SV["myres"] = []
	SV["rp"] = []
	SV["sph"] = null
	SV["tr"] = 0
	SG["pad"] = 0


## filosofía: +2 niveles en la parte elegida y −1 en su contraria; equilibrado («eq»): +1 en la más floja
func applyDir(u: Dictionary, k: String) -> Dictionary:
	if k == "eq":
		var ks: Array = UPK.duplicate()
		jsort(ks, func(a, b): return u[a] - u[b])
		u[ks[0]] = mini(5, u[ks[0]] + 1)
	else:
		u[k] = mini(5, u[k] + 2)
		u[POPP[k]] = maxi(0, u[POPP[k]] - 1)
	return u


## desarrollo de cada equipo de tu categoría: [{m, a, c, t, d (puntos sin gastar)}]
func teamUps() -> Array:
	var tt := catTeams()
	if g("tu") == null or SV.tu.size() != tt.size():
		var l: Array = []
		for i in tt.size():
			var u := baseUp(tt[i])
			u["d"] = 2
			if on("psd"):
				var e: Array = []
				for q in 4:
					e.append([UPK[q], u[UPK[q]] * 10 - ((q + i) % 4)])
				jsort(e, func(a, b): return b[1] - a[1])
				applyDir(u, e[0][0])
			l.append(u)
		SV["tu"] = l
	return SV.tu


## qué parte manda en cada circuito del calendario (se calcula una vez por pretemporada)
func psCal() -> Array:
	var p: Dictionary = SV.ps
	if p.get("cal") != null:
		return p.cal
	var cal: Array = []
	for r in NR:
		var q := trackProfile(calendar(r), clsIdx(SV.cat))
		var ks: Array = UPK.duplicate()
		jsort(ks, func(a, b): return signf(q[b + "g"] - q[a + "g"]))
		cal.append(ks[0])
	p["cal"] = cal
	return cal


func psBest() -> String:
	var n := {}
	for k in psCal():
		n[k] = n.get(k, 0) + 1
	var ks: Array = n.keys()
	jsort(ks, func(a, b): return n[b] - n[a])
	return ks[0]


func psEnd() -> void:
	var p: Dictionary = SV.ps
	if g("news") == null:
		SV["news"] = []
	SV.news.push_front(T("Pretemporada: coche orientado a " + PDN[p.dir].to_lower() + " y " + str(p.won) + " de " + str(p.n) + " objetivos batidos en los tests"))
	SV["ps"] = null
	persist()


## los equipos rivales ganan puntos con el resultado de su mejor piloto y los gastan. ord: coches en orden de llegada (con .liv)
func devRivals(ord: Array) -> void:
	var tu := teamUps()
	var best := {}
	for k in ord.size():
		if not best.has(int(ord[k].liv)):
			best[int(ord[k].liv)] = k + 1
	for i in tu.size():
		if i == SV.liv:
			continue
		tu[i].d += devFor(best.get(i, 20))
		autoSpend(tu[i], i)


## gasta los puntos disponibles (u.d) según la preferencia del equipo i
func autoSpend(u: Dictionary, i: int) -> void:
	while true:
		var ks: Array = []
		for k in UPK:
			if u.get(k, 0) < 5 and u.d >= u.get(k, 0) + 1:
				ks.append(k)
		if ks.is_empty():
			break
		var w: Array = []
		var tot := 0.0
		for k in ks:
			var x := 1.0 + (2.5 if k == "mact"[i % 4] else 0.0) + (1.0 if k == "mact"[(i + 1) % 4] else 0.0)
			w.append(x)
			tot += x
		var r := R() * tot
		var j := 0
		while true:
			r -= w[j]
			if not (r > 0 and j < ks.size() - 1):
				break
			j += 1
		u.d -= u.get(ks[j], 0) + 1
		u[ks[j]] = u.get(ks[j], 0) + 1


# ---------- contratos ----------
## oferta de un equipo. role: 1 = n.º 1, 2 = n.º 2, 3 = probador. Devuelve {sal, yrs, bw (prima por victoria), bp (por podio)}
func offerOf(cat: String, i: int, role: int) -> Dictionary:
	var rk: int = rankOf(cat).find(i)
	var q: float = clampf(1 + (myAvg() - REQ[cat]) * 0.03, 0.7, 1.6) * (0.9 + rep().fans / 300.0) * (1.15 if has("man") else 1.0)
	var sal := r2(SALB[cat] * (1.6 - rk * 0.11) * (1.5 if role == 1 else (0.25 if role == 3 else 1.0)) * q)
	return {"sal": sal, "yrs": 1 if role == 3 else (2 if role == 1 else (1 if rk < 5 else 2)), "bw": 0 if role == 3 else r2(sal * 0.08), "bp": 0 if role == 3 else r2(sal * 0.03)}


func ctTxt(o: Dictionary) -> String:
	return eur(o.sal) + T(" por temporada · ") + (str(o.yrs) + T(" temporadas") if o.yrs > 1 else T("1 temporada"))


func stayRole() -> int:
	var tp = g("tp")
	if tp != null:
		return 2 if tp.won >= 2 else 3
	return 1 if SV.pts[0] > SV.pts[1] else 2


## el equipo te renueva si has batido a tu compañero o has cumplido el objetivo que corresponde a su nivel
func renewOK() -> bool:
	return on("tp") or inCt() or SV.pts[0] > SV.pts[1] or g("endPos", 99) <= 5 + rankOf(SV.cat).find(SV.liv) * 1.5 + (rep().team - 50) / 10.0


func preRes(cat: String, i: int) -> Variant:
	var p = g("pre")
	return p.res.get(cat + ":" + str(i)) if p != null else null


## nivel del coche de un equipo (si es tu categoría, el desarrollo que lleva ahora)
func carUpOf(cat: String, i: int) -> Dictionary:
	var p = g("pre")
	if cat == SV.cat and not (p != null and p.get("start")) and g("tu") != null:
		return teamUps()[i]
	return baseUp(TEAMS(cat)[i])


func teamLvl(cat: String, i: int) -> int:
	return rnd((11 - (rankOf(cat).find(i) + 1)) / 2.0)


## pantalla de contrato (renderContract): todo lo que enseña, con sus tres secciones (contrato, equipo, coche)
func contractData(cat: String, i: int) -> Dictionary:
	var t: Dictionary = TEAMS(cat)[i]
	var sp: int = SPT[cat]
	var r = preRes(cat, i)
	var role: int = int(r.role) if r != null else 2
	var o := offerOf(cat, i, role)
	var w: Array = SV.w[cat]
	var m = w[i * sp + (1 if role == 1 else 0)]
	if not m:
		m = w[i * sp + 1]
	var start: bool = g("pre") != null and on_d(SV.pre, "start")
	var end_s: int = SV.season + (o.yrs - 1 if start else o.yrs)
	var cl: int = 0 if start or (cat == SV.cat and i == SV.liv) else clause()
	var boss: String = SURN[(i * 7 + cat.length() * 13 + 3) % SURN.size()]
	var ini: String = INI[(i * 5 + cat.length()) % 14]
	var nm: String = str(SV.fname) if on("fname") else str(SV.name)
	var letter := ""
	if role == 1:
		letter = "Lo que hemos visto en pista nos ha convencido. Queremos que seas nuestro primer piloto: el desarrollo del coche irá hacia donde tú digas. Confiamos en ti para llevar a " + t.name + " más arriba."
	elif role == 3:
		letter = "Te has quedado cerca de lo que buscamos. Te ofrecemos rodar con nosotros como probador: si en las sesiones demuestras que mereces el asiento, será tuyo la próxima temporada."
	else:
		letter = "Vemos talento y ganas. Empezarás como segundo piloto" + ((" junto a " + m[0] + ", que hoy es nuestra referencia") if m else "") + ". Aprende, suma puntos y, si acabas el año por delante, el equipo girará en torno a ti."
	var rows: Array = [[T("Puesto"), T("Piloto probador") if role == 3 else T("Piloto n.º ") + str(role)],
		[T("Duración"), (str(o.yrs) + T(" temporadas") if o.yrs > 1 else T("1 temporada")) + T(" · hasta T") + str(end_s)],
		[T("Sueldo"), eur(o.sal) + T(" / temporada")]]
	if role != 3:
		rows.append([T("Prima por victoria"), eur(o.bw)])
		rows.append([T("Prima por podio"), eur(o.bp)])
		rows.append([T("Prima de campeón"), eur(o.sal * 0.5)])
	if cl:
		rows.append([T("Romper tu contrato actual"), "−" + eur(cl)])
	# sección Equipo
	var rk: int = rankOf(cat).find(i) + 1
	var mt: Array = []
	for d in w.slice(i * sp, i * sp + sp):
		if d:
			mt.append(d[0])
	var trow: Array = [[T("Pilotos ahora"), " · ".join(mt) if mt.size() else T("por decidir")]]
	if m:
		trow.append([T("Tu compañero"), m[0] + " · " + str(m[1]) + T(" años · media ") + str(dAvg(m))])
	if r != null and r.target < 900:
		trow.append([T("Su mejor vuelta en el test"), "%.2f s" % r.target])
		trow.append([T("La tuya"), "–" if r.t > 900 else "%.2f s" % r.t])
	var sps: Array = []
	for x in t.get("sp", []).slice(0, 3):
		sps.append(x[0])
	# sección Coche
	var u := carUpOf(cat, i)
	var all: Array = []
	for k in rankOf(cat):
		all.append([k, upSum(carUpOf(cat, k))])
	jsort(all, func(a, b): return b[1] - a[1])
	var pos := 0
	for q in all.size():
		if all[q][0] == i:
			pos = q + 1
	var bs: Array = UPS.duplicate()
	jsort(bs, func(a, b): return u[b[0]] - u[a[0]])
	var note: String = T("Kart de serie, sin mejoras de partida: todo dependerá de ti.") if upSum(u) == 0 else T("Su punto fuerte: ") + T(bs[0][1]).to_lower() + ". " + T(bs[0][2]) + "."
	note += T(" Es el ") + str(pos) + T(".º mejor de ") + str(all.size()) + T(" de la parrilla.")
	return {"cat": cat, "team": i, "t": t, "role": role, "offer": o, "mate": m, "endS": end_s, "clause": cl, "title": t.name + " · " + T(catName(cat)),
		"rows": rows, "hello": (T("Hola") if role == 3 else T("Bienvenido a ") + t.name) + ", " + nm + ":", "letter": T(letter), "sign": ini + ". " + boss, "signSub": T("Director de ") + t.name,
		"teamSub": T(catName(cat)) + " · " + str(rk) + T(".º de ") + str(TEAMS(cat).size()) + T(" equipos"), "lvl": teamLvl(cat, i), "teamRows": trow, "sponsors": sps,
		"testOK": r != null and r.t <= r.target, "carTab": T("Kart") if CATCLS[cat] == "kart" else T("Coche"), "up": u, "carNote": note}


func on_d(d, k: String) -> bool:
	if not (d is Dictionary):
		return false
	var v = d.get(k)
	return v != null and not (v is bool and not v) and not ((v is int or v is float) and v == 0)


## cierra la temporada y empieza la siguiente en el equipo y con el papel elegidos (1, 2 o 3 = probador). Después toca la pantalla de noticias (SV.news)
func moveOn(k: String, team: int, role: int) -> void:
	var tp0: bool = on("tp")
	var same: bool = k == SV.cat and team == SV.liv
	var keep: bool = same and inCt() and not tp0
	var o := offerOf(k, team, role)
	var cl: int = 0 if same else clause()
	if g("hist") == null:
		SV["hist"] = []
	SV.hist.append({"age": SV.age, "cat": SV.cat, "pos": 99 if tp0 else SV.endPos, "team": catTeams()[SV.liv].name, "tp": 1 if tp0 else 0})
	if not tp0 and SV.endPos == 1:
		SV["titles"] = g("titles", 0) + 1
	SV["money"] = maxi(0, g("money", 0) - cl)
	advanceWorld(k, team, role == 3)
	var h = g("helm")
	if h is Dictionary and h.get("sp") is Array:
		var gone: Array = []
		for n in h.sp:
			var q = pspFind(n)
			if rep().fans < (q[2] if q != null else 0):
				gone.append(n)
		if gone.size():
			h.sp = h.sp.filter(func(n): return not gone.has(n))
			SV.news.push_front(T(" y ".join(gone) + (" retiran" if gone.size() > 1 else " retira") + " su patrocinio: tu afición ha bajado"))
	if cl:
		SV.news.push_front(T("Pagas " + eur(cl) + " para romper tu contrato"))
	SV["liv"] = team
	SV["age"] += 1
	SV["season"] += 1
	ageMe()
	SV["pre"] = null
	SV["tp"] = {"done": 0, "won": 0} if role == 3 else null
	newSeason(k)
	SV["psd"] = 1 if PSN.has(k) and role != 3 else 0
	SV["ps"] = {"st": 0, "t": 0, "n": PSN[k], "won": 0, "res": [], "dir": null} if SV.psd else null
	if has("sim"):
		addVal(0.5)
	applyTC()
	if not keep:
		SV["ct"] = {"end": SV.season + o.yrs - 1, "sal": o.sal, "bw": o.bw, "bp": o.bp}
	SV["lead"] = role == 1
	persist()


# ---------- pretemporada: tests y ofertas ----------
func preTrack(cat: String) -> int:
	var t: Array = CATS[cat].trk
	return t[(0 if on_d(g("pre"), "start") else SV.season * NR) % t.size()]


## equipos que te dejan probar: [[categoría, [equipos]]…]
func preCands() -> Array:
	var p: Dictionary = SV.pre
	var out: Array = []
	if on("tp") and not on_d(p, "start"):
		var rk := rankOf(SV.cat)
		var l: Array = []
		for k in [5, 7, 9]:
			if rk[k] != SV.liv:
				l.append(rk[k])
		return [[SV.cat, l]]
	if on_d(p, "start"):
		return [["kart", rankOf("kart")]]
	var c: Dictionary = CATS[SV.cat]
	var rk := rankOf(SV.cat)
	var ep: int = g("endPos", 99)
	if ep <= 6:
		var l: Array = []
		for k in ([0, 1, 2, 3] if ep == 1 else ([1, 3, 4, 5] if ep <= 3 else [3, 5, 6, 7])):
			if rk[k] != SV.liv:
				l.append(rk[k])
		out.append([SV.cat, l.slice(0, 3)])
	if ep <= 3:
		for k in c.next:
			var r := rankOf(k)
			var l: Array = []
			for x in ([2, 4, 6] if ep == 1 else [4, 6, 8]):
				l.append(r[x])
			out.append([k, l])
	return out


## ACT.pre: abre la pretemporada (cobras el sueldo y pagas el mantenimiento la primera vez). Después, preData()
func pre() -> void:
	if g("pre") == null:
		SV["pre"] = {"left": 3, "res": {}}
		SV["money"] = maxi(0, g("money", 0) + seasonPay() + tsBonus() - upkeep())
		if not on("tp") and g("endPos", 0) == 1:
			addRep(10, 5)
		persist()


func _mateTxt(m) -> String:
	return T("Compañero: ") + (m[0] + ", " + str(m[1]) + T(" años, media ") + str(dAvg(m)) if m else T("por decidir"))


func _preCard(cat: String, i: int, free: bool) -> Dictionary:
	var p: Dictionary = SV.pre
	var t: Dictionary = TEAMS(cat)[i]
	var m = SV.w[cat][i * int(SPT[cat]) + 1]
	var r = preRes(cat, i)
	var brk: String = (T(" Romper tu contrato actual te cuesta ") + eur(clause()) + ".") if clause() else ""
	var c := {"cat": cat, "team": i, "t": t, "name": t.name, "sub": T(catName(cat)), "lvl": teamLvl(cat, i), "mate": _mateTxt(m), "free": free, "res": r, "note": "", "ok": false, "btn": "", "act": "", "dis": false}
	if free:
		c.note = T("Te ofrecen un asiento de piloto n.º 2 sin necesidad de test. Contrato: ") + ctTxt(offerOf(cat, i, 2)) + "." + brk
		c.btn = T("Ver contrato")
		c.act = "ctv"
	elif r != null:
		var rl: int = r.role
		c.ok = rl > 0
		c.note = T("Test: ") + "%.2f s" % r.t + T(" · objetivo ") + "%.2f s (" % r.target + ("+" if r.gap > 0 else "") + ("%.2f" % r.gap) + " %). "
		c.note += T("Te quieren como piloto n.º 1." if rl == 1 else ("Te ofrecen el asiento de n.º 2." if rl == 2 else ("Te ofrecen ser su piloto probador." if rl == 3 else "No hay oferta.")))
		if rl:
			c.note += T(" Contrato: ") + ctTxt(offerOf(cat, i, rl)) + "." + brk
			c.btn = T("Ver contrato")
			c.act = "ctv"
	else:
		c.btn = T("Hacer el test")
		c.act = "test"
		c.dis = p.left < 1
	return c


## pantalla de pretemporada (renderPre). screen: "testday" (jornada de pruebas inicial), "offers" (ofertas tras la jornada) o "pre" (tests y ofertas de fin de año)
func preData() -> Dictionary:
	var p: Dictionary = SV.pre
	if on_d(p, "start"):
		if not on_d(p, "done"):
			return testDayData()
		var cards: Array = []
		for i in p.offers:
			var role: int = p.res["kart:" + str(i)].role
			var o := offerOf("kart", i, role)
			cards.append({"cat": "kart", "team": i, "t": TEAMS("kart")[i], "name": TEAMS("kart")[i].name, "lvl": teamLvl("kart", i), "role": role,
				"sub": T("Piloto n.º ") + str(role) + " · " + eur(o.sal) + T(" por temporada"), "btn": T("Ver contrato"), "act": "ctv", "main": role == 1})
		return {"screen": "offers", "title": T("Ofertas"), "sub": T("Has quedado P") + str(p.pos) + T(" de ") + str(p.n) + T(" en las pruebas"), "cards": cards}
	var cards: Array = []
	var t: Dictionary = catTeams()[SV.liv]
	var ok := renewOK()
	var role := stayRole()
	var tp = g("tp")
	var o: Dictionary = {"sal": SV.ct.sal, "yrs": SV.ct.end - SV.season} if inCt() and tp == null else offerOf(SV.cat, SV.liv, role)
	var txt := ""
	if tp != null:
		txt = ("Has batido el objetivo en " + str(tp.won) + " de 3 sesiones: te suben a titular (n.º 2)") if role == 2 else "Te ofrecen seguir un año más como probador"
	elif not ok:
		txt = "Tu contrato ha terminado y el equipo no te renueva"
	elif inCt():
		txt = "Contrato en vigor · " + ("serás el n.º 1" if role == 1 else "seguirás como n.º 2")
	else:
		txt = "Te ofrecen renovar como n.º " + str(role)
	var btn := ""
	if ok:
		btn = ("Firmar como titular" if role == 2 else "Seguir como probador") if tp != null else ("Seguir" if inCt() else "Renovar")
	cards.append({"own": true, "cat": SV.cat, "team": int(SV.liv), "t": t, "name": t.name, "sub": T("Tu equipo · ") + T(txt), "ct": ctTxt(o) if ok else "", "ok": ok, "btn": T(btn), "act": "promo" if ok else "", "role": role})
	for cl in preCands():
		for i in cl[1]:
			cards.append(_preCard(cl[0], i, false))
	if not ok:
		var rk := rankOf(SV.cat)
		rk.reverse()
		for i in rk:
			if i != SV.liv:
				cards.append(_preCard(SV.cat, i, true))
				break
	var money: int = g("money", 0)
	return {"screen": "pre", "title": T("Tests y ofertas"), "sub": T("Pretemporada ") + str(SV.season + 1) + T(" · te quedan ") + str(p.left) + T(" tests"), "left": p.left,
		"money": T("Dinero: ") + eur(money), "extra": T("Test extra · ") + eur(testCost()), "extraOK": money >= testCost(), "cards": cards,
		"none": T("Ningún otro equipo se ha interesado por ti esta temporada.") if cards.size() <= 1 else ""}


## jornada de pruebas antes de la primera temporada: datos del cartel y lo que te juegas según el puesto
func testDayData() -> Dictionary:
	var rk := rankOf("kart")
	var tt := TEAMS("kart")
	var n: int = SV.w.kart.filter(func(x): return x != null).size() + 1
	var ti := preTrack("kart")
	var tiers: Array = [["Equipos punteros", "Pueden quererte de n.º 1", 0, 1, "#ffd43a"], ["Media parrilla", "Asiento de titular", 2, 4, "#c9ced6"], ["Equipos modestos", "Una puerta para empezar", 5, 99, "#c98a4b"]]
	var rows: Array = []
	for tr in tiers:
		var a := 0
		var b := 0
		var rs := {}
		for p in range(1, n + 1):
			var i0: int = clampi(rnd(float(p - 1) / (n - 1) * 9), 1, 8)
			if i0 - 1 >= tr[2] and i0 - 1 <= tr[3]:
				if a == 0:
					a = p
				b = p
				for x in [i0 - 1, i0, i0 + 1]:
					rs[x] = 1
		if a == 0:
			continue
		var ks: Array = rs.keys()
		ks.sort()
		var tms: Array = []
		for r in ks.slice(0, 3):
			tms.append(rk[r])
		rows.append({"pos": "P" + str(a) + ("–" + str(b) if b > a else ""), "name": T(tr[0]), "sub": T(tr[1]), "col": tr[4], "teams": tms})
	return {"screen": "testday", "head": T("Pretemporada") + " · " + T("Karting · Temporada 1"), "title": T("Jornada de pruebas"), "name": SV.name, "fname": g("fname", ""), "nat": g("nat", "ES"),
		"sub": T("14 años · Debutante"), "num": str(g("num", "27")), "track": ti, "trackName": trackName(ti), "kartTeam": rk[9], "n": n, "laps": 3,
		"chips": [T("3 vueltas"), T("Cuenta la mejor"), str(n) + T(" pilotos")], "stake": T("Lo que te juegas · ") + str(tt.size()) + T(" equipos observando"), "rows": rows,
		"btn": T("Salir a pista"), "btnSub": T("Mismo kart para todos: solo cuenta tu pilotaje")}


func _testCfg(cat: String, team: int, ti: int, laps: int) -> Dictionary:
	TEST["track"] = ti
	return {"mode": "test", "track": ti, "cls": clsIdx(cat), "team": team, "laps": laps, "diff": -1, "grid": 0, "rain": false, "test": TEST,
		"perf": perfOf(SV.up if TEST.get("ps") or TEST.get("tp") else baseUp(TEAMS(cat)[team]))}


func _target(cat: String, team: int, skill: float, up: Dictionary, ti: int, how := "test") -> float:
	return simLap(ti, clsIdx(cat), skill, pace(skill, perfOf(up)), how)


func _lvl() -> float:
	return LVL[clampi(int(Game.opt.get("lvl", 1)), 0, 2)]


## ACT.stest: jornada de pruebas inicial (3 vueltas con el kart del equipo más modesto, cuenta la mejor). Devuelve la configuración de la sesión.
## Al acabar: showStartTest(tu_mejor_vuelta)
var _st_thread: Thread = null


## espera al hilo de la jornada de pruebas (si lo hay) y devuelve sus tiempos
func _st_wait() -> Array:
	if _st_thread == null:
		return []
	var r = _st_thread.wait_to_finish()
	_st_thread = null
	return r if r is Array else []


func _exit_tree() -> void:
	_st_wait()


func stest() -> Dictionary:
	TEST = {"start": 1, "multi": 1}
	var ti := preTrack("kart")
	var car: int = rankOf("kart")[9]
	# los tiempos de los rivales (como tú: 3 vueltas con el mismo desgaste y cuenta la mejor) son unas 90 vueltas simuladas:
	# se calculan en un hilo aparte mientras ruedas, para no congelar la pantalla; showStartTest los recoge al acabar
	var jobs: Array = []
	var up: Dictionary = baseUp(TEAMS("kart")[car])
	for sx in SV.w.kart.size():
		var d = SV.w.kart[sx]
		if not d:
			continue
		var sk := minf(1.005, SKF(d[3]) + _lvl())
		jobs.append([sx, sk, pace(sk, perfOf(up))])
	_st_wait()
	if lap_fn.is_valid():
		var ref: Array = []
		for j in jobs:
			ref.append([j[0], simLap(ti, clsIdx("kart"), j[1], j[2], "multi")])
		TEST["ref"] = ref
	else:
		var kv := float(CATS[SV.cat].kv) if CATS.has(SV.get("cat", "")) else 1.0
		var call := Race.refBatch.bind(Game.line(ti), ti, clsIdx("kart"), kv, int(Game.opt.get("ctrl", 0)), "multi", jobs)
		_st_thread = Thread.new()
		if _st_thread.start(call) != OK:
			_st_thread = null
			TEST["ref"] = call.call()
	return _testCfg("kart", car, ti, 3)


## ACT.test: test con un equipo en la pretemporada (una vuelta lanzada). null si no te quedan tests. Al acabar: showTest(tu_vuelta)
func test(cat: String, team: int) -> Variant:
	if SV.pre.left < 1:
		return null
	TEST = {"cat": cat, "team": team}
	return _testCfg(cat, team, preTrack(cat), 1)


## ACT.pstest: test de pretemporada con tu coche nuevo. null si no toca
func pstest() -> Variant:
	var p = g("ps")
	if p == null or p.st != 1:
		return null
	TEST = {"cat": SV.cat, "team": int(SV.liv), "ps": 1}
	return _testCfg(SV.cat, SV.liv, calendar(mini(p.t, NR - 1)), 1)


## ACT.ptest: sesión de pruebas del probador
func ptest() -> Dictionary:
	TEST = {"cat": SV.cat, "team": int(SV.liv), "tp": 1}
	return _testCfg(SV.cat, SV.liv, curTrack(), 1)


## resultado de la jornada de pruebas inicial. t: tu mejor vuelta (999 si no hay). Reparte tres ofertas según el puesto
func showStartTest(t: float) -> Dictionary:
	if _st_thread != null:
		TEST["ref"] = _st_wait()
	var ref: Array = TEST.get("ref", [])
	var pos := 1
	var best := 1e9
	for r in ref:
		if r[1] < t:
			pos += 1
		best = minf(best, r[1])
	var rk := rankOf("kart")
	var i0: int = clampi(rnd(float(pos - 1) / ref.size() * 9), 1, 8)
	var p: Dictionary = SV.pre
	p["done"] = 1
	p["pos"] = pos
	p["n"] = ref.size() + 1
	p["t"] = t
	var offers: Array = []
	for k in [i0 - 1, i0, i0 + 1]:
		var team: int = rk[k]
		var mn := 1e9
		for r in ref:
			if tOf("kart", r[0]) == team:
				mn = minf(mn, r[1])
		p.res["kart:" + str(team)] = {"t": t, "target": mn, "gap": 0, "role": 1 if t < mn else 2}
		offers.append(team)
	p["offers"] = offers
	persist()
	var note := "Has llamado la atención de los mejores equipos del paddock." if pos <= 4 else ("Buen día: varios equipos de la zona media quieren hablar contigo." if pos <= 12 else "No ha sido tu mejor día, pero hay equipos dispuestos a darte una oportunidad.")
	return {"kind": "start", "eb": T("Jornada de pruebas · ") + trackName(TEST.track), "big": T("¡El más rápido del día!") if pos == 1 else "P" + str(pos) + T(" de ") + str(p.n),
		"gain": [["–" if t > 900 else "%.2f s" % t, T("tu mejor vuelta")], ["%.2f s" % best, T("mejor rival")], ["3", T("ofertas")]], "note": T(note), "btn": T("Ver las ofertas"), "next": "pre", "pos": pos}


## resultado de un test (ACT.test, pstest o ptest; si era la jornada inicial, llama a showStartTest). t: tu vuelta (999 si no la acabaste)
func showTest(t: float) -> Dictionary:
	if TEST.get("start"):
		return showStartTest(t)
	var cat: String = TEST.cat
	var i: int = TEST.team
	var ti: int = TEST.track
	var rk: int = rankOf(cat).find(i)
	var req: float = REQ[cat] + (4.5 - rk) * 1.1 - (1.5 if TEST.get("tp") else 0.0)
	var target := _target(cat, i, 0.78 + (req - 60) * 0.006 + _lvl(), baseUp(TEAMS(cat)[i]), ti)
	var gap := (t / target - 1) * 100
	var role := 0
	if gap <= -0.5:
		role = 1
	elif gap <= 0.4:
		role = 2
	elif gap <= 1.6 and cat != "kart" and not TEST.get("tp") and not TEST.get("ps") and not on_d(g("pre"), "start"):
		role = 3
	var mine := "–" if t > 900 else "%.2f s" % t
	if TEST.get("ps"):
		var p: Dictionary = SV.ps
		var sk := func(q: int) -> float: return 0.78 + (REQ[cat] + (4.5 - rankOf(cat).find(q)) * 1.1 - 60) * 0.006 + _lvl()
		var tg := _target(cat, i, sk.call(i), SV.up, ti)
		var tu := teamUps()
		var tt := catTeams()
		var rows: Array = []
		for q in tt.size():
			if q != i:
				rows.append({"t": tt[q], "team": q, "name": tt[q].name, "sub": "", "time": _target(cat, q, sk.call(q), tu[q], ti), "me": false})
		var won: bool = t < 900 and t <= tg * 1.004
		p.t += 1
		if won:
			p.won += 1
			SV["dev"] += 2
			addVal(0.3)
		p.res.append([ti, t, tg, won])
		persist()
		rows.append({"t": tt[i], "team": i, "name": SV.name, "sub": tt[i].name, "time": t, "me": true})
		jsort(rows, func(a, b): return signf(a.time - b.time))
		var b0: float = rows[0].time
		for k in rows.size():
			var x: float = rows[k].time
			rows[k]["txt"] = "–" if x > 900 else (("+%.2f" % (x - b0)) if k else "%.2f" % x)
		return {"kind": "ps", "eb": T("Test de pretemporada ") + str(p.t) + T(" de ") + str(p.n) + " · " + trackName(ti), "big": T("Objetivo batido" if won else "Objetivo no alcanzado"),
			"gain": [[mine, T("tu vuelta")], ["%.2f s" % tg, T("objetivo")], ["+" + str(2 if won else 0), T("desarrollo")]], "tableTitle": T("Tiempos del día · un coche por equipo"), "rows": rows,
			"btn": T("Empezar la temporada" if p.t >= p.n else "Continuar"), "next": "psnext", "won": won}
	if TEST.get("tp"):
		var won: bool = t < 900 and gap <= 0
		SV.tp.done += 1
		if won:
			SV.tp.won += 1
		addVal(0.6 if won else 0.2)
		worldRound(2)
		paddock(wrGet("gp").res.size())
		persist()
		return {"kind": "tp", "eb": T("Sesión de pruebas ") + str(SV.tp.done) + T(" de 3 · ") + trackName(ti), "big": T("Objetivo batido" if won else "Objetivo no alcanzado"),
			"gain": [[mine, T("tu vuelta")], ["%.2f s" % target, T("referencia de los titulares")], ["+" + ("0,6" if won else "0,2"), T("valoración")]],
			"note": T("Llevas " + str(SV.tp.won) + " de " + str(SV.tp.done) + ". Con dos objetivos batidos el equipo te sube a piloto titular la próxima temporada."), "btn": T("Continuar"), "next": "cnext", "won": won}
	SV.pre.res[cat + ":" + str(i)] = {"t": t, "target": target, "gap": gap, "role": role}
	SV.pre.left -= 1
	persist()
	var big := "¡Te quieren de n.º 1!" if role == 1 else ("Oferta de n.º 2" if role == 2 else ("Oferta de probador" if role == 3 else "Sin oferta"))
	var note := "Has batido el objetivo con margen: el equipo te ofrece ser su primer piloto y decidir las mejoras del coche." if role == 1 else ("Has cumplido el objetivo: el equipo te ofrece el segundo asiento." if role == 2 else ("Te has quedado cerca del objetivo: el equipo te ofrece ser su piloto probador. No correrás las carreras, pero rodarás con el coche y podrás ganarte el asiento." if role == 3 else "No has llegado al tiempo que pide el equipo. Puedes probar con otro mientras te queden tests."))
	return {"kind": "test", "eb": T("Test con ") + TEAMS(cat)[i].name + " · " + trackName(ti), "big": T(big),
		"gain": [[mine, T("tu vuelta")], ["%.2f s" % target, T("objetivo del equipo")], ["–" if t > 900 else ("+" if gap > 0 else "") + ("%.2f" % gap) + " %", T("diferencia")]],
		"note": T(note), "btn": T("Volver a las ofertas"), "next": "pre", "role": role}


## ACT.sign: firmas con un equipo. Tras la jornada inicial empieza la temporada de karting ("Career"); si no, cierra el año (moveOn → "News"). Devuelve la pantalla siguiente
func sign(cat: String, i: int) -> String:
	var r = preRes(cat, i)
	var role: int = int(r.role) if r != null else 2
	if on_d(g("pre"), "start"):
		var o := offerOf(cat, i, role)
		SV["liv"] = i
		SV.w.kart[i * int(SPT.kart)] = null
		SV["lead"] = role == 1
		SV["pre"] = null
		SV["ct"] = {"end": SV.season + o.yrs - 1, "sal": o.sal, "bw": o.bw, "bp": o.bp}
		newSeason("kart")
		persist()
		return "Career"
	moveOn(cat, i, role)
	return "News"


## ACT.promo: sigues en tu equipo (renovación, contrato en vigor o ascenso de probador a titular). "" si el equipo no te renueva
func promo() -> String:
	if not renewOK():
		return ""
	moveOn(SV.cat, SV.liv, stayRole())
	return "News"


func buytest() -> bool:
	var c := testCost()
	if g("money", 0) >= c:
		SV["money"] -= c
		SV.pre.left += 1
		persist()
		return true
	return false


# ---------- pretemporada del coche (filosofía y tests) ----------
## ACT.psdir: eliges la filosofía del coche (si no eres el n.º 1, la decide tu compañero)
func psdir(k: String) -> void:
	var p = g("ps")
	if p == null or p.st != 0:
		return
	if not isLead():
		k = psBest()
	applyDir(SV.up, k)
	p.dir = k
	p.st = 1
	persist()


## ACT.psskip: saltas los tests que queden (+1 punto por test)
func psskip() -> void:
	var p = g("ps")
	if p == null or p.st != 1:
		return
	SV["dev"] += p.n - p.t
	p.t = p.n
	psEnd()


## ACT.psnext: tras el resultado de un test de pretemporada
func psnext() -> void:
	var p = g("ps")
	if p != null and p.t >= p.n:
		psEnd()


## pantalla de pretemporada del coche (psHTML). st 0: elegir filosofía; st 1: test
func psData() -> Dictionary:
	var p: Dictionary = SV.ps
	var lead := isLead()
	if p.st == 0:
		var cal := psCal()
		var pick = null if lead else psBest()
		var b0 := baseUp(catTeams()[SV.liv])
		var ops: Array = []
		for k in ["m", "a", "c", "t", "eq"]:
			var u := applyDir(b0.duplicate(), k)
			var n: int = cal.count(k)
			var sub: String = T("+1 en la parte más floja, sin perder nada") if k == "eq" else "+2 " + T(PDN[k]).to_lower() + " · −1 " + T(PDN[POPP[k]]).to_lower() + ((T(" · clave en ") + str(n) + T(" de ") + str(NR)) if n else "")
			ops.append({"k": k, "name": T(PDN[k]), "sub": sub, "up": [u.m, u.a, u.c, u.t], "rec": pick == k, "col": "#c9ced6" if k == "eq" else ZCOL[k],
				"btn": T("Elegir") if lead else (T("Seguir") if pick == k else "")})
		var cl: Array = []
		for r in cal.size():
			cl.append({"r": "R" + str(r + 1), "k": cal[r], "txt": T(PDN[cal[r]]).substr(0, 3), "col": ZCOL[cal[r]]})
		return {"st": 0, "eb": T("Pretemporada · T") + str(SV.season), "title": T("Filosofía del coche"), "races": NR,
			"note": T("Eres el n.º 1: decides hacia dónde va el coche de este año. Mira qué pide el calendario.") if lead else T("La decide ") + mate() + T(", el n.º 1. Tú solo haces los tests."),
			"cal": cl, "ops": ops, "lead": lead}
	var ti := calendar(mini(p.t, NR - 1))
	var res: Array = []
	for q in p.res.size():
		res.append(T("Test ") + str(q + 1) + ": " + T("batido" if p.res[q][3] else "no batido"))
	var dn: String = T(PDN[p.dir])
	return {"st": 1, "eb": T("Pretemporada · Test ") + str(p.t + 1) + T(" de ") + str(p.n), "track": ti, "trackName": trackName(ti), "flag": flag(TRKNAT[ti]),
		"gain": [["1", T("vuelta lanzada")], [dn.substr(0, 5) + ("." if dn.length() > 5 else ""), T("filosofía")], [str(SV.dev), T("puntos")]],
		"note": T("Rueda con el coche nuevo y bate el tiempo objetivo del equipo: ganas 2 puntos de desarrollo para empezar la temporada."), "btn": T("Salir a pista"),
		"res": res, "skip": T("Saltar los tests · +1 por test")}


## fin de la temporada de probador (seasonEndTP)
func seasonEndTP() -> Dictionary:
	var tp: Dictionary = SV.tp
	var must: bool = SV.age >= RET
	var note := ""
	if must:
		note = "Tienes " + str(SV.age) + " años: ha llegado el momento de retirarte."
	elif tp.won >= 2:
		note = "Has batido el objetivo en " + str(tp.won) + " sesiones: " + catTeams()[SV.liv].name + " te ofrece un asiento de titular para la próxima temporada."
	else:
		note = "No has llegado a batir el objetivo en dos sesiones. El equipo te ofrece seguir como probador, y puedes hacer tests con otros equipos."
	return {"screen": "seasonTP", "eb": T("Fin de la temporada ") + str(SV.season) + " · " + T(catName(SV.cat)), "big": T("¡Te has ganado el asiento!" if tp.won >= 2 else "Temporada de probador"),
		"gain": [[str(tp.won) + " / 3", T("objetivos batidos")], [eur(seasonPay()), T("sueldo")], [str(SV.age), T("años")]], "note": T(note), "must": must,
		"btn": T("Ver mi trayectoria" if must else "Pretemporada: tests y ofertas"), "next": "retire" if must else "pre"}
