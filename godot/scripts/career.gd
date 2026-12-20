extends "res://scripts/career_flow.gd"
## Trayectoria (autoload «Career»): toda la lógica del modo Trayectoria de la web, sin pantallas.
## Este archivo: qué pantalla toca, datos de la pantalla principal (sus seis pestañas), carrera, resultados, podio, prensa,
## entrevista, fin de temporada, retirada y fichas. El resto está en career_flow.gd, career_world.gd y career_base.gd.
## Las funciones «…Data» devuelven Dictionary/Array con los textos ya montados (pasados por Game.T) para que la pantalla solo pinte.


## valor «verdadero» como en JavaScript (0, "", null y false son falsos)
func tv(v) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return v != ""
	return true


# ---------- qué pantalla toca ----------
## ACT.career: pantalla al entrar en la trayectoria: "New" (no hay partida), "Retire", "Pre" (preData), "Season" (seasonEnd) o "Career" (hub)
func entry() -> String:
	if not sync():
		return "New"
	if on("retired"):
		return "Retire"
	var p = g("pre")
	if p != null and (on_d(p, "start") or on("tp")):
		return "Pre"
	return "Season" if SV.race >= NR else "Career"


## avisos en rojo de las pestañas (mejoras que puedes comprar y patrocinadores que puedes firmar): [0, mejoras, 0, patrocinadores, 0, 0]
func tabBadges() -> Array:
	var free: int = 3 - mySp().size()
	var av := 0
	for q in PSP:
		if not mySp().has(q[0]) and rep().fans >= q[2]:
			av += 1
	var up := 0
	if isLead() and not on("tp"):
		for k in UPK:
			if upL(k) < 5 and SV.dev >= upL(k) + 1:
				up += 1
	return [0, up, 0, mini(free, av), 0, 0]


func roleTxt() -> String:
	return T("Probador") if on("tp") else T("Piloto n.º ") + str(1 if isLead() else 2)


func _lapTxt(e: float) -> String:
	return ("%d:%02d" % [int(e / 60), rnd(fmod(e, 60.0))]) if e >= 60 else str(rnd(e)) + " s"


func qMid() -> Variant:
	var q = g("qmid")
	return q if q != null and q.get("race") == SV.race and q.get("season") == SV.season else null


func qKept() -> Variant:
	var q = g("qres")
	return q if q != null and q.get("race") == SV.race and q.get("season") == SV.season else null


# ---------- pestaña 0: carrera ----------
## mode "tp" (probador), "ps" (pretemporada del coche: campo ps = psData()) o "race"
func hubData() -> Dictionary:
	var c: Dictionary = CATS[SV.cat]
	var tm: Dictionary = catTeams()[SV.liv]
	var money: int = g("money", 0)
	var ti := curTrack()
	var ci := clsIdx(SV.cat)
	var o := {"name": fullName(), "nat": g("nat", "ES"), "sub": flag(g("nat", "ES")) + " " + T(c.name) + " · " + tm.name, "team": tm, "track": ti, "trackName": trackName(ti),
		"role": roleTxt(), "badges": tabBadges(), "money": eur(money)}
	var tp = g("tp")
	if tp != null:
		o["mode"] = "tp"
		o["gain"] = [[str(tp.done) + " / 3", T("sesiones")], [str(tp.won), T("objetivos batidos")], [eur(money), T("dinero")]]
		o["done"] = tp.done >= 3
		o["eb"] = T("Sesión de pruebas ") + str(tp.done + 1) + T(" de 3")
		o["btn"] = T("Cerrar la temporada") if tp.done >= 3 else T("Salir a pista")
		o["act"] = "tpend" if tp.done >= 3 else "ptest"
		o["note"] = T("Has completado el programa de pruebas de este año.") if tp.done >= 3 else T("Vuelta lanzada")
		o["help"] = T("Como probador no corres las carreras: ruedas con el coche del equipo y tu vuelta se compara con la referencia de los titulares. Si bates el objetivo en dos de las tres sesiones, el equipo te sube a piloto titular la próxima temporada. Cada sesión sube tu valoración.")
		return o
	if g("ps") != null:
		o["mode"] = "ps"
		o["ps"] = psData()
		return o
	var st := standing()
	var my := _myPos(st) - 1
	var dist: int = int(Game.opt.get("dist", 1))
	var laps: int = Game.race_laps(dist, ti, ci)
	SV["laps"] = laps
	o["mode"] = "race"
	o["standing"] = st
	o["pos"] = my + 1
	o["laps"] = laps
	o["gain"] = [["P" + str(my + 1), T("general")], [str(SV.pts[0]), T("puntos")], [eur(money), T("dinero")]]
	o["round"] = T("Ronda ") + str(SV.race + 1) + T(" de ") + str(NR) + ((" · " + T(DISTN[dist])) if dist > 1 else "")
	o["flag"] = flag(TRKNAT[ti]) if ti < TRKNAT.size() else ""
	o["info"] = [[str(laps), T("vueltas")], [_lapTxt(Game.est_lap(ti, ci)), T("vuelta aprox.")], [T(Game.lvl_name(Game.track_wear(ti, ci))), T("desgaste")]]
	o["home"] = homeRace()
	if o.home:
		o["homeTxt"] = flag(SV.nat) + T(" Corres en casa")
		o["sphOn"] = sphOn()
		o["sphBtn"] = T("Casco especial listo") if sphOn() else T("Casco especial · ") + eur(sphCost())
		o["sphOK"] = money >= sphCost()
	var inj: int = g("inj", 0)
	o["inj"] = inj
	if inj > 0:
		o["injTxt"] = T("Estás lesionado: te pierdes esta carrera" + (" y la siguiente" if inj > 1 else "") + ".")
		o["btn"] = T("Ver el resultado")
		o["act"] = "simrace"
	else:
		o["act"] = "crace"
		if qKept() != null:
			o["btn"] = T("Ir a la carrera · sales P") + str(qKept().get("pos", ""))
		elif qMid() != null:
			o["btn"] = T("Seguir la clasificación")
		else:
			o["btn"] = T("Ir a la clasificación")
	# tira de la temporada: una casilla por carrera
	var strip: Array = []
	var rp: Array = g("rp", [])
	for r in NR:
		var v = rp[r] if r < rp.size() else null
		var dn: bool = r < SV.race
		var txt := "·"
		if dn:
			txt = ("P" + str(v)) if v != null and v > 0 else ("AB" if v == -1 else "—")
		elif r == SV.race:
			txt = T("Hoy")
		strip.append({"r": "R" + str(r + 1), "txt": txt, "done": dn, "now": r == SV.race, "pod": int(v) if dn and v != null and v >= 1 and v <= 3 else 0})
	o["strip"] = strip
	if SV.race == 0:
		o["duel"] = [T("Empieza la temporada"), str(st.size()) + T(" pilotos · ") + str(NR) + T(" carreras")]
	else:
		var a: String = ("▲ " + st[my - 1].name + " +" + str(st[my - 1].p - st[my].p) + " pts") if my > 0 else "★ " + T("Líder del campeonato")
		var b: String = ("▼ " + st[my + 1].name + " −" + str(st[my].p - st[my + 1].p) + " pts") if my + 1 < st.size() else ""
		o["duel"] = [a, b]
	return o


## filas del campeonato de pilotos: [{k (puesto), name, team (Dictionary), liv, p, me}]
func standingRows() -> Array:
	var o: Array = []
	var st := standing()
	for k in st.size():
		o.append({"k": k + 1, "name": st[k].name, "team": st[k].team, "liv": st[k].liv, "p": st[k].p, "me": st[k].i == 0})
	return o


## campeonato de equipos: [{k, team, liv, p, drivers (texto), me}]
func teamStanding() -> Array:
	var m := {}
	var order: Array = []
	for r in standing():
		if not m.has(r.liv):
			m[r.liv] = {"team": r.team, "liv": r.liv, "p": 0, "d": [], "me": false}
		m[r.liv].p += r.p
		m[r.liv].d.append(r.name)
		if r.i == 0:
			m[r.liv].me = true
	order = m.keys()
	order.sort()
	var l: Array = []
	for k in order:
		l.append(m[k])
	jsort(l, func(a, b): return b.p - a.p)
	for k in l.size():
		l[k]["k"] = k + 1
		l[k]["drivers"] = " · ".join(l[k].d)
	return l


## claves del circuito (circKeys): qué parte del coche da más tiempo aquí y qué conviene mejorar
func circKeys() -> Dictionary:
	var ti := curTrack()
	var ci := clsIdx(SV.cat)
	var p := trackProfile(ti, ci)
	var el := Game.est_lap(ti, ci)
	var rw: Array = []
	for u in UPS:
		rw.append({"k": u[0], "n": T(u[1]), "g": p[u[0] + "g"], "l": upL(u[0])})
	jsort(rw, func(a, b): return signf(b.g - a.g))
	var top: Dictionary = rw[0]
	var sec := func(x: float) -> String: return fx1(x * el / 100.0)
	var rows: Array = []
	for q in rw.size():
		var r: Dictionary = rw[q]
		var tg: Array = ["Clave", "#ff3b30"] if q == 0 else (["Importante", "#ffcc00"] if r.g >= top.g * 0.6 else (["Ayuda", "#2ea8ff"] if r.g >= top.g * 0.3 else ["Cuenta poco", "#7d8594"]))
		rows.append({"k": r.k, "n": r.n, "sub": T(CKT[r.k][1]), "tag": T(tg[0]), "col": tg[1], "zcol": ZCOL[r.k], "gain": T("hasta −") + sec.call(r.g) + T(" s por vuelta")})
	var nx: Array = rw.filter(func(r): return r.l < 5)
	jsort(nx, func(a, b): return signf(b.g * (5 - b.l) - a.g * (5 - a.l)))
	var tip := ""
	if nx.size() and not on("tp"):
		tip = T("Mejora primero" if isLead() else "Lo que más le falta a tu coche") + ": " + nx[0].n + T(" · nivel ") + str(nx[0].l) + T(" de 5, aún puedes ganar ") + sec.call(nx[0].g * (5 - nx[0].l) / 5.0) + T(" s por vuelta.")
	return {"title": T("Circuito de " + CKT[top.k][0]), "wear": T("Desgaste ") + T(Game.lvl_name(Game.track_wear(ti, ci))), "rows": rows, "tip": tip}


# ---------- pestaña 1: coche ----------
func carData() -> Dictionary:
	var tt := catTeams()
	var tu := teamUps()
	var rows: Array = []
	for i in tt.size():
		var u: Dictionary = SV.up if i == SV.liv else tu[i]
		rows.append({"t": tt[i], "i": i, "n": upSum(u), "u": [int(u.get("m", 0)), int(u.get("a", 0)), int(u.get("c", 0)), int(u.get("t", 0))], "me": i == SV.liv})
	jsort(rows, func(a, b): return b.n - a.n)
	var rk := 0
	for k in rows.size():
		rows[k]["k"] = k + 1
		if rows[k].i == SV.liv:
			rk = k + 1
	var p := trackProfile()
	var gm := 0.0
	for k in UPK:
		gm = maxf(gm, p[k + "g"])
	var can: bool = isLead() and not on("tp")
	var bs: Array = UPK.filter(func(k): return upL(k) < 5)
	jsort(bs, func(a, b): return signf(p[b + "g"] * (5 - upL(b)) - p[a + "g"] * (5 - upL(a))))
	var best: String = bs[0] if bs.size() else ""
	var ups: Array = []
	for u in UPS:
		var k: String = u[0]
		var l := upL(k)
		var gn: float = p[k + "g"]
		var imp := "Clave" if gn >= gm else ("Importante" if gn >= gm * 0.6 else ("Ayuda" if gn >= gm * 0.3 else "Cuenta poco"))
		ups.append({"k": k, "n": T(u[1]), "help": T(u[2]), "sub": T(CKT[k][1]) + " · " + T(imp) + T(" aquí"), "lvl": l, "cost": l + 1, "rec": can and k == best, "col": ZCOL[k],
			"btn": T("MÁX") if l >= 5 else "+ " + str(l + 1), "dis": l >= 5 or SV.dev < l + 1 or not isLead()})
	var mine := upSum(SV.up)
	var note := ""
	if not can:
		note = T("Eres probador: las mejoras las deciden los titulares.") if on("tp") else T("Las mejoras las decide ") + mate() + T(", el n.º 1. Acaba por delante de él y la próxima temporada decidirás tú.")
	var kart: bool = CATCLS[SV.cat] == "kart"
	return {"title": T("Kart" if kart else "Coche"), "tag": str(rk) + T(".º de ") + str(rows.size()), "team": tt[SV.liv], "cat": T(catName(SV.cat)), "dev": SV.dev,
		"gain": [[str(rk) + ".º", T("de ") + str(rows.size()) + T(" coches")], [str(mine) + "/20", T("nivel total")], [("−" + str(rows[0].n - mine)) if rows[0].n - mine > 0 else "=", T("con el mejor")]],
		"note": note, "next": T("Próxima carrera: ") + trackName(curTrack()), "ups": ups, "rows": rows, "can": can,
		"help": T("Cada carrera da puntos de desarrollo según tu resultado; subir un nivel cuesta tantos puntos como el nivel al que llegas. Los rivales también mejoran. Cada temporada todos estrenan coche.")}


## ACT.up: sube un nivel una parte del coche (solo el n.º 1). true si se ha hecho
func up(k: String) -> bool:
	var l := upL(k)
	if isLead() and l < 5 and SV.dev >= l + 1:
		SV["dev"] -= l + 1
		SV.up[k] = l + 1
		persist()
		return true
	return false


# ---------- pestaña 2: piloto ----------
func pilotData() -> Dictionary:
	var v := myVal()
	var v0 = g("v0")
	var dv: float = rnd((v - (v if v0 == null else v0)) * 10) / 10.0
	var rp: Array = g("rp", []).filter(func(x): return x != null and x != 0)
	var wins := 0
	var pods := 0
	var bst := 0
	for x in rp:
		wins += 1 if x == 1 else 0
		pods += 1 if x > 0 and x <= 3 else 0
		if x > 0 and (bst == 0 or x < bst):
			bst = x
	var nx: String = {"kart": "promo", "promo": "gp"}.get(SV.cat, "")
	var rq: int = REQ[nx] if nx != "" else 0
	var rv := rivals()
	var rvt: Array = []
	var h2: Dictionary = g("h2h", {})
	for n in rv:
		rvt.append(n + ((" (" + str(h2[n][0]) + "–" + str(h2[n][1]) + ")") if h2.has(n) else ""))
	var lvl := "Leyenda" if v >= 92 else ("Estrella" if v >= 86 else ("Piloto de élite" if v >= 80 else ("Piloto sólido" if v >= 74 else ("Promesa" if v >= 68 else "Novato"))))
	var steps: Array = []
	var hist: Array = g("hist", [])
	for k in WCATS:
		var st := "now" if k == SV.cat else ("done" if hist.any(func(h): return h.cat == k) else "lock")
		var goal := "acaba entre los 3 primeros" if k == "kart" or k == "promo" else "gana el campeonato"
		steps.append({"cat": k, "name": T(CATS[k].name), "state": st, "sub": T("Estás aquí · ") + T(goal) if k == SV.cat else T(CATS[k].info)})
	var hr: Array = []
	for i in range(hist.size() - 1, -1, -1):
		var h: Dictionary = hist[i]
		hr.append([str(h.age), T(CATS[h.cat].name), T("Probador") if tv(h.get("tp")) else "P" + str(h.pos)])
	return {"name": fullName(), "sub": flag(g("nat", "ES")) + " " + str(SV.age) + T(" años · ") + str(g("titles", 0)) + T(" títulos"), "num": str(g("num", "27")), "ns": g("ns", {"s": 0, "a": "#ffffff", "b": "#16181c"}),
		"val": myAvg(), "level": T(lvl), "dv": dv, "dvTxt": ("▲ +" if dv > 0 else ("▼ −" if dv < 0 else "= ")) + fx1(absf(dv)) + T(" esta temporada"), "bar": maxf(2, (v - 50) / 49.0 * 100),
		"reqTxt": (T("Ya tienes nivel para ") + T(CATS[nx].name) + "." if v >= rq else T("Los equipos de ") + T(CATS[nx].name) + T(" piden en torno a ") + str(rq) + ".") if rq else "",
		"gain": [[str(rp.size()), T("carreras")], [str(wins) + " · " + str(pods), T("vict. · podios")], [("P" + str(bst)) if bst else "–", T("mejor puesto")]],
		"fans": rep().fans, "teamRep": rep().team, "persona": T(persona()), "rivals": " · ".join(rvt) if rvt.size() else T("ninguno"),
		"career": str(g("wins", 0)) + T(" victorias · ") + str(g("pods", 0)) + T(" podios"), "steps": steps, "hist": hr, "vitrina": vitrina(), "ach": achView(),
		"help": [T("Tu valoración sube y baja sola con los resultados: ganar, subir al podio y acabar por delante de tu compañero la suben; quedar fuera de los diez primeros o abandonar la bajan."),
			T("No cambia cómo va el coche: eso depende de ti y de las mejoras. Cuenta para las ofertas de los equipos y el sueldo."),
			T("Cada categoría tiene un techo: para seguir subiendo hay que ascender. Hasta los 25 años ganas un punto por temporada; desde los 34 lo pierdes, y a los " + str(RET) + " llega la retirada."),
			T("La afición trae patrocinadores y mejores sueldos; la relación con el equipo cuenta para renovarte.")]}


## ACT.nset / ACT.hset con la partida empezada: cambia el dorsal (k: s, a, b) o el casco (k: a, b, c, p, v)
func nset(k: String, v) -> void:
	if g("ns") == null:
		SV["ns"] = {"s": 0, "a": "#ffffff", "b": "#16181c"}
	SV.ns[k] = int(v) if k == "s" else v
	persist()


func hset(k: String, v) -> void:
	if g("helm") == null:
		var h := myHelm().duplicate()
		h["sp"] = []
		SV["helm"] = h
	SV.helm[k] = int(v) if k == "p" or k == "v" else v
	persist()


# ---------- pestaña 3: casco y patrocinadores ----------
func sponsorData() -> Dictionary:
	var rows: Array = []
	var mine := mySp()
	for q in PSP:
		var n: String = q[0]
		var on_v: bool = mine.has(n)
		var ok: bool = rep().fans >= q[2]
		var lo := pspLoy(n)
		rows.append({"n": n, "on": on_v, "ok": ok, "loy": (T("fidelidad +") + str(lo * 3) + " %") if on_v and lo else "",
			"sub": T(q[1]) + " · " + eur(pspPay(n)) + T(" por carrera") + ("" if ok or on_v else T(" · afición ") + str(q[2])), "sub2": "+" + eur(pspBonus(n)) + T(" por ") + T(POBJ[q[4]]),
			"btn": T("Quitar") if on_v else (T("Firmar") if ok else T("Falta afición")), "dis": not on_v and not (ok and mine.size() < 3)})
	return {"tag": (eur(pspTotal()) + T(" por carrera")) if pspTotal() else T(HPAT[int(myHelm().get("p", 0))]), "helm": myHelm(), "rows": rows}


## ACT.psp: firma o quita un patrocinador personal (máximo tres)
func psp(n: String) -> void:
	if g("helm") == null:
		var h := myHelm().duplicate()
		h["sp"] = []
		SV["helm"] = h
	if not (SV.helm.get("sp") is Array):
		SV.helm["sp"] = []
	var l: Array = SV.helm.sp
	var q = pspFind(n)
	if l.has(n):
		l.erase(n)
		if g("spl") != null:
			SV.spl.erase(n)
	elif q != null and l.size() < 3 and rep().fans >= q[2]:
		l.append(n)
	persist()


# ---------- pestaña 4: equipo y estilo de vida ----------
func teamData() -> Dictionary:
	var tt := catTeams()
	var tm: Dictionary = tt[SV.liv]
	var tp: bool = on("tp")
	var p0: int = SV.pts[0] if SV.pts.size() > 0 else 0
	var p1: int = SV.pts[1] if SV.pts.size() > 1 else 0
	var md := seatD(SV.liv, 1)
	var rt: int = rep().team
	var money: int = g("money", 0)
	var m := {}
	for r in standing():
		m[r.liv] = m.get(r.liv, 0) + r.p
	var tpts: int = m.get(int(SV.liv), 0)
	var tpos := 1
	for k in m:
		if m[k] > tpts or (m[k] == tpts and k < SV.liv):
			tpos += 1
	var tr: int = g("tr", 0)
	var ct = g("ct")
	var ob = tsObj()
	var sp: Array = tm.get("sp", [])
	return {"tag": roleTxt(), "team": tm, "cat": T(catName(SV.cat)), "tpos": str(tpos) + ".º", "tposSub": T("de ") + str(tt.size()) + T(" equipos"),
		"me": {"name": SV.name, "sub": T("Probador") if tp else T("N.º ") + str(1 if isLead() else 2) + T(" · val. ") + str(myAvg()), "pts": p0},
		"mate": {"name": md[0], "helm": drvHelm(md[0]), "sub": (T("Titular · val. ") if tp else T("N.º ") + str(2 if isLead() else 1) + T(" · val. ")) + str(dAvg(md)), "pts": p1},
		"diff": "" if tp else ("=" if p0 == p1 else ("+" + str(p0 - p1) if p0 > p1 else "−" + str(p1 - p0))), "bar": clampf(float(p0) / (p0 + p1) * 100, 6, 94) if p0 + p1 else 50.0,
		"gain": [[str(tpts), T("puntos")], [str(rankOf(SV.cat).find(SV.liv) + 1) + ".º", T("nivel de equipo")], [str(rt), T("relación")]], "relCol": "ok" if rt >= 60 else ("bad" if rt < 35 else ""),
		"gain2": [[eur(money), T("dinero")], [eur(ct.sal) if ct != null else "–", T("sueldo")], [("T" + str(ct.end)) if ct != null else "–", T("fin de contrato")]],
		"spTitle": T("Patrocinadores"), "spPay": eur(teamSp()) + T(" por carrera"), "sponsors": sp,
		"spMain": (T("Patrocinador principal · ") + T(sp[0][1])) if sp.size() else "", "spObj": (T("Objetivo: top ") + str(ob.pos) + T(" final · +") + eur(ob.amt)) if ob != null else "",
		"bonus": (eur(ct.get("bw", 0)) + T(" victoria · ") + eur(ct.get("bp", 0)) + T(" podio")) if ct != null and (tv(ct.get("bw")) or tv(ct.get("bp"))) else "",
		"train": T("Entrenamientos agotados") if tr >= 3 else T("Entrenar · +0,3 valoración · ") + eur(trainCost()), "trainDis": tr >= 3 or money < trainCost(),
		"help": [T("El sueldo se cobra al acabar la temporada, con prima si eres campeón. Cada carrera da además primas por resultado y dinero de patrocinadores."),
			T("Si acabas por delante de tu compañero, serás el n.º 1 y decidirás las mejoras. Cuando el contrato termina, el equipo solo renueva si has cumplido."),
			T("Tus patrocinadores (pestaña Casco) pagan por carrera, dan una prima si cumples su objetivo y suben un 3 % por cada carrera que sigues con ellos, hasta un 30 %. El patrocinador principal del equipo paga una prima si acabas la temporada dentro de su objetivo."),
			T("El estilo de vida se compra una vez y cuesta un 5 % de su precio cada temporada.")]}


## estilo de vida: {rows: [{k, n, price, own, chips: [[texto, tipo]], dis}], upkeep, owned, total}
func lifeData() -> Dictionary:
	var money: int = g("money", 0)
	var rows: Array = []
	var n_own := 0
	for l in LIFE:
		var own := has(l[0])
		n_own += 1 if own else 0
		var ch: Array = []
		if LCH.has(l[0]):
			for t in LCH[l[0]]:
				ch.append([T(t), "n"])
		else:
			if l[4]:
				ch.append([T("Afición +") + str(l[4]), ""])
			if l[5]:
				ch.append([T("Equipo ") + ("−" if l[5] < 0 else "+") + str(absi(l[5])), "bad" if l[5] < 0 else ""])
		rows.append({"k": l[0], "n": T(l[1]), "desc": T(l[3]), "price": eur(l[2]), "own": own, "chips": ch, "dis": money < l[2]})
	return {"rows": rows, "upkeep": eur(upkeep()), "upkeepSub": T("por temporada · 5 % del precio"), "owned": str(n_own) + T(" de ") + str(LIFE.size()) + T(" comprados")}


## ACT.buy: compra algo del estilo de vida
func buy(k: String) -> bool:
	for l in LIFE:
		if l[0] == k and not has(k) and g("money", 0) >= l[2]:
			SV["money"] -= l[2]
			if g("life") == null:
				SV["life"] = []
			SV.life.append(k)
			addRep(l[4], l[5])
			persist()
			return true
	return false


## ACT.train: entrenamiento (hasta tres por temporada)
func train() -> bool:
	var c := trainCost()
	if g("tr", 0) < 3 and g("money", 0) >= c:
		SV["money"] -= c
		SV["tr"] = g("tr", 0) + 1
		addVal(0.3)
		persist()
		return true
	return false


## ACT.sph: casco especial para la carrera de casa
func sph() -> bool:
	var c := sphCost()
	if homeRace() and not sphOn() and g("money", 0) >= c:
		SV["money"] -= c
		SV["sph"] = {"s": SV.season, "r": SV.race}
		addRep(3, 0)
		persist()
		return true
	return false


# ---------- pestaña 5: mundo ----------
func _own(k: String) -> bool:
	return k == SV.cat and not on("tp")


## jornadas disputadas de una categoría
func worldRnd(k: String) -> int:
	return int(SV.race) if _own(k) else wrGet(k).res.size()


## podio de la jornada r de una categoría: [[nombre, equipo]…]
func worldPod(k: String, r: int) -> Array:
	if _own(k):
		var mr: Array = g("myres", [])
		return mr[r] if r < mr.size() and mr[r] != null else []
	var res: Array = wrGet(k).res
	var o: Array = []
	if r < res.size():
		for sx in res[r]:
			o.append([SV.w[k][sx][0] if SV.w[k][sx] else "—", tOf(k, sx)])
	return o


## clasificación de una categoría: [{n, liv, p, me, sx}]
func worldTable(k: String) -> Array:
	var o: Array = []
	if _own(k):
		for r in standing():
			o.append({"n": r.name, "liv": r.liv, "p": r.p, "me": r.i == 0})
		return o
	var w: Array = SV.w[k]
	for sx in w.size():
		if w[sx]:
			o.append({"n": w[sx][0], "liv": tOf(k, sx), "p": wpts(k, sx), "me": false, "sx": sx})
	return jsort(o, func(a, b): return b.p - a.p)


func _podN(q: Array, i: int) -> String:
	return q[i][0] if i < q.size() and q[i] else "—"


## portada del diario: titular, una línea por categoría y el paddock
func worldDiario() -> Dictionary:
	var rows: Array = []
	for k in WCATS:
		var n := worldRnd(k)
		if n == 0:
			var best: Array = SV.w[k].filter(func(x): return x != null)
			jsort(best, func(a, b): return dAvg(b) - dAvg(a))
			rows.append({"cat": k, "tag": CN[k], "my": k == SV.cat, "title": T("Arranca en ") + trackName(trkOf(k, 0)), "sub": T("Favorito: ") + (best[0][0] if best.size() else "—")})
			continue
		var q := worldPod(k, n - 1)
		var ld: Dictionary = worldTable(k)[0]
		rows.append({"cat": k, "tag": CN[k], "my": k == SV.cat, "title": _podN(q, 0) + T(" gana en ") + trackName(trkOf(k, n - 1)),
			"sub": "2.º " + _podN(q, 1) + " · 3.º " + _podN(q, 2) + T(" — Líder: ") + ld.n + ", " + str(ld.p) + " pts"})
	var n0 := worldRnd(SV.cat)
	var q0: Array = worldPod(SV.cat, n0 - 1) if n0 else []
	var last = g("last")
	var win: bool = q0.size() > 0 and not on("tp") and last != null and last.pos == 1
	var pd: Array = g("pad", []).duplicate()
	pd.reverse()
	var nw := 0
	var pad: Array = []
	for x in pd:
		nw += 1 if x[0] >= n0 else 0
		pad.append({"r": x[0], "txt": x[1], "kind": int(x[2]) if x.size() > 2 and x[2] != null else 0, "tag": T(PK[int(x[2]) if x.size() > 2 and x[2] != null else 0]), "head": T("Jornada ") + str(x[0]) + " · " + T(PK[int(x[2]) if x.size() > 2 and x[2] != null else 0])})
	var h3 := ""
	var p1 := ""
	if n0 and q0.size():
		h3 = ("¡" + str(SV.name) + T(" conquista ") + trackName(trkOf(SV.cat, n0 - 1)) + "!") if win else q0[0][0] + T(" se lleva la victoria en ") + trackName(trkOf(SV.cat, n0 - 1))
		p1 = T(catName(SV.cat)) + ((" · " + str(SV.name) + T(" terminó P") + str(last.pos) + ".") if last != null and not on("tp") and not win else ".")
	else:
		var tot := 0
		for k in WCATS:
			tot += nSeat(k)
		h3 = T("Todo listo para la nueva temporada")
		p1 = T("Cinco campeonatos, " + str(tot) + " pilotos y un título en juego en cada uno.")
	return {"paper": T("Motorsport Hoy"), "sub": T("Temporada ") + str(SV.season) + T(" · jornada ") + str(maxi(n0, 1)) + T(" de ") + str(NR), "h3": h3, "p": p1, "rows": rows,
		"pad": pad, "padNew": (str(nw) + T(" novedades" if nw > 1 else " novedad")) if nw else "", "padTitle": T("Radio paddock · temporada ") + str(SV.season)}


## cabecera de una categoría en la pestaña Mundo
func worldHeader(wc: String) -> Dictionary:
	var n := worldRnd(wc)
	var tb := worldTable(wc)
	var tt := TEAMS(wc)
	var ld = tb[0] if tb.size() else null
	var best = null
	for sx in SV.w[wc].size():
		var d = SV.w[wc][sx]
		if d and (best == null or dAvg(d) > best.v):
			best = {"n": d[0], "liv": tOf(wc, sx), "v": dAvg(d)}
	var hd = ld if n and ld != null else (best if best != null else ld)
	var line := ""
	if hd != null:
		line = (T("Campeón" if n >= NR else "Líder") + ": " + hd.n + " · " + tt[hd.liv].name + " · " + str(hd.p) + " pts") if n else T("Favorito: ") + hd.n + " · " + tt[hd.liv].name
	return {"cat": wc, "name": T(CATS[wc].name), "eb": T("Temporada terminada") if n >= NR else (T("Jornada ") + str(n) + T(" de ") + str(NR) if n else T("Por empezar")),
		"n": tb.size(), "nSub": T("pilotos"), "line": line, "team": tt[hd.liv] if hd != null else null, "chips": CN}


## clasificación de una categoría para pintar: [{k, n, team, liv, p, gap, me, val}]
func worldClasif(wc: String) -> Array:
	var tb := worldTable(wc)
	var tt := TEAMS(wc)
	var p0: int = tb[0].p if tb.size() else 0
	for q in tb.size():
		tb[q]["k"] = q + 1
		tb[q]["team"] = tt[tb[q].liv]
		tb[q]["val"] = rateAny(wc, tb[q].n)
		tb[q]["gap"] = ("−" + str(p0 - tb[q].p)) if q and p0 else ""
	return tb


## resultados de una categoría, jornada a jornada: [{r, track, name, flag, state ("done"/"next"/"no"), sub, winner, team}]
func worldResults(wc: String) -> Array:
	var nx := worldRnd(wc)
	var tt := TEAMS(wc)
	var o: Array = []
	for r in NR:
		var ti := trkOf(wc, r)
		var q: Array = worldPod(wc, r) if r < nx else []
		var w: bool = q.size() > 0
		o.append({"r": r + 1, "track": ti, "name": trackName(ti), "flag": flag(TRKNAT[ti]) if ti < TRKNAT.size() else "", "state": "done" if w else ("next" if r == nx else "no"),
			"sub": ("2.º " + _podN(q, 1) + " · 3.º " + _podN(q, 2)) if w else T("Próxima carrera" if r == nx else "Por disputar"), "winner": q[0][0] if w else "",
			"team": tt[int(q[0][1])] if w and int(q[0][1]) < tt.size() else null})
	return o


## pilotos de una categoría ordenados por valoración: [{k, n, tm, team, a, v, me, s (asiento), tag, nat, sub}]
func worldDrivers(wc: String) -> Array:
	var rows: Array = []
	var tt := TEAMS(wc)
	if wc == SV.cat:
		rows.append({"me": true, "n": SV.name, "tm": int(SV.liv), "a": SV.age, "v": myAvg(), "s": -1, "tag": "", "nat": g("nat", "ES")})
	for sx in SV.w[wc].size():
		var d = SV.w[wc][sx]
		if d:
			rows.append({"me": false, "n": d[0], "tm": tOf(wc, sx), "a": d[1], "v": dAvg(d), "s": sx, "tag": T(dTag(d, wc)), "nat": natOf(d[0])})
	jsort(rows, func(a, b): return b.v - a.v)
	for k in rows.size():
		rows[k]["k"] = k + 1
		rows[k]["team"] = tt[rows[k].tm]
		rows[k]["sub"] = tt[rows[k].tm].name + " · " + str(rows[k].a) + T(" años")
		rows[k]["col"] = vcol(rows[k].v)
	return rows


## leyendas de una categoría. v 0: muro de campeones (hofWall en las profesionales; campeones agrupados en karting y promoción); v 1: campeones por año
func worldLegends(lc: String, v: int = 0) -> Dictionary:
	var h := hof()
	var chs: Array = h.ch.get(lc, [])
	if v == 0 and PROC.has(lc):
		var rows := hofWall(lc)
		for q in rows.size():
			var r: Dictionary = rows[q]
			r["k"] = q + 1
			r["sub"] = (T("En activo · desde ") + str(r.a)) if tv(r.get("act")) else T("Leyenda · ") + str(r.a) + "–" + str(r.z)
		return {"kind": "wall", "head": [T("Piloto"), T("Tít."), T("Carr."), T("Vict."), T("Pod.")], "rows": rows}
	if v == 0:
		var gm := {}
		var order: Array = []
		for x in chs:
			if not gm.has(x[1]):
				gm[x[1]] = {"n": x[1], "t": 0, "ys": []}
				order.append(x[1])
			gm[x[1]].t += 1
			gm[x[1]].ys.append(x[0])
		var rows: Array = []
		for n in order:
			rows.append(gm[n])
		jsort(rows, func(a, b): return (b.t - a.t) if b.t != a.t else b.ys[b.ys.size() - 1] - a.ys[a.ys.size() - 1])
		for q in rows.size():
			var r: Dictionary = rows[q]
			r["k"] = q + 1
			r["me"] = r.n == SV.name
			r["val"] = rateAny(lc, r.n)
			r["years"] = ", ".join(r.ys.slice(-2).map(func(y): return str(y)))
			r["sub"] = _where(r.n)
		return {"kind": "champs", "head": [T("Campeón"), T("Años"), T("Tít.")], "rows": rows}
	var nth := {}
	var cn := {}
	for x in chs:
		cn[x[1]] = cn.get(x[1], 0) + 1
		nth[x[0]] = cn[x[1]]
	var rows: Array = []
	for i in range(chs.size() - 1, -1, -1):
		var x: Array = chs[i]
		rows.append({"y": x[0], "n": x[1], "team": x[2], "me": x[1] == SV.name, "val": rateAny(lc, x[1]), "nth": (str(nth[x[0]]) + T(".º título")) if nth[x[0]] > 1 else ""})
	return {"kind": "years", "rows": rows}


func _where(n: String) -> String:
	if n == SV.name:
		return T("Tú")
	for l in hof().leg:
		if l.n == n:
			return T("Leyenda de ") + T(CATS[l.c].name)
	for c in WCATS:
		for d in SV.w.get(c, []):
			if d and d[0] == n:
				return T("Hoy en ") + T(CATS[c].name)
	return T("No llegó a profesional")


## ficha de un piloto del mundo (renderDriver). cat: categoría, sx: asiento
func driverData(cat: String, sx: int) -> Dictionary:
	var d: Array = SV.w[cat][sx]
	var tt := TEAMS(cat)
	var t: Dictionary = tt[tOf(cat, sx)]
	var h: Array = d[9] if not dnull(d, 9) else []
	var tg := dTag(d, cat)
	var w := 0
	var l := 0
	var hist: Array = g("hist", [])
	for x in h:
		var k: int = int(x[0]) - 1
		if k >= 0 and k < hist.size() and not tv(hist[k].get("tp")) and hist[k].cat == WCATS[int(x[2])]:
			if hist[k].pos < x[4]:
				w += 1
			else:
				l += 1
	hof()
	dPF(d)
	var nat := natOf(d[0])
	var stats: Array = []
	for q in [["Ritmo", 2], ["Qualy", 3], ["Regularidad", 4], ["Adelantamiento", 5]]:
		var bars := 0
		for i in 10:
			bars += 1 if d[q[1]] >= 55 + i * 5 else 0
		stats.append({"n": T(q[0]), "v": d[q[1]], "bars": bars})
	var rows: Array = []
	for i in range(h.size() - 1, -1, -1):
		var x: Array = h[i]
		var c: String = WCATS[int(x[2])]
		rows.append({"s": "T" + str(x[0]), "cat": T(catName(c)), "sub": TEAMS(c)[int(x[3])].name + " · " + str(x[1]) + T(" años"), "pos": "P" + str(x[4]), "champ": x[4] == 1})
	return {"name": d[0], "helm": drvHelm(d[0]), "nat": nat, "sub": flag(nat) + " " + T(natName(nat)) + " · " + str(d[1]) + T(" años") + ((" · " + T(tg)) if tg != "" else ""), "team": t,
		"statG": statG(d[7], d[8] if d[8] else 1, d[12] if not dnull(d, 12) else (d[8] if d[8] else 1) * NR, dg(d, 10), dg(d, 11), d[15], d[16], dAvg(d), "valoración"),
		"stats": stats, "avg": [T("Media · techo estimado"), str(dAvg(d)) + " · " + str(d[6])], "vs": [T("Contra ti"), (T("tú ") + str(w) + " – " + str(l)) if w + l else T("sin temporadas juntos")],
		"hist": rows, "histNone": T("Aún no ha completado ninguna temporada desde que empezaste.") if h.is_empty() else "",
		"before": T("Antes de tu llegada: " + str(d[8] - h.size() - 1) + " temporadas en la categoría.") if d[8] > h.size() + 1 else ""}


## dos filas de cifras de una ficha: [[valor, etiqueta]…] (la primera lleva color)
func statG(t, sea, r, w, p, q, f, v, vl: String) -> Dictionary:
	return {"col": vcol(v), "a": [[str(v), T(vl)], [str(t), T("títulos")], [str(sea), T("temporadas")], [str(r), T("carreras")]],
		"b": [[str(w), T("victorias")], [str(p), T("podios")], [str(q), T("poles")], [str(f), T("v. rápidas")]]}


## ficha de una leyenda o de un campeón en activo (renderLeg). r: fila de hofWall(lc)
func legData(r: Dictionary, lc: String) -> Dictionary:
	var h := hof()
	var j: Dictionary = h.jr.get(r.n, {}) if h.jr.get(r.n) != null else {}
	var ty: Array = []
	for x in h.ch.get(lc, []):
		if x[1] == r.n:
			ty.append(str(x[0]))
	var sp := func(v: Array) -> String: return str(v[0]) if v[0] == v[1] else str(v[0]) + "–" + str(v[1])
	var jt := func(v: Array) -> String: return (T("Campeón ") + ", ".join(v[2].map(func(y): return str(y)))) if v[2].size() else T("Sin título")
	var act: bool = tv(r.get("act"))
	var rows: Array = []
	var jk = j.get("k")
	var jp = j.get("p")
	if jk != null:
		rows.append([T("Karting") + " · " + sp.call(jk), jt.call(jk)])
	if jp != null:
		rows.append([T("Promoción") + " · " + sp.call(jp), jt.call(jp)])
	var cn: String = T(CATS[lc].name)
	rows.append([cn + " · " + ((T("desde ") + str(r.a)) if act else str(r.a) + "–" + str(r.z)), str(r.r) + T(" carreras")])
	rows.append([T("Años de título"), ", ".join(ty) if ty.size() else "—"])
	var note: String = ""
	if jk != null:
		note = T("Empezó en el karting en ") + str(jk[0]) + ((T(", subió a la promoción en ") + str(jp[0])) if jp != null else "") + T(" y debutó en ") + cn + T(" en ") + str(r.a) + "."
	else:
		note = T("Debutó en ") + cn + T(" en ") + str(r.a) + "."
	if not act:
		note += T(" Se retiró en ") + str(r.z) + "."
	var nat: String = r.get("nat", "ES")
	return {"name": r.n, "helm": drvHelm(r.n), "nat": nat, "sub": flag(nat) + " " + T(natName(nat)), "sub2": T("En activo" if act else "Leyenda") + " · " + cn,
		"statG": statG(r.t, r.get("sea", 1), r.r, r.w, r.p, r.get("q", 0), r.get("f", 0), r.get("v", 0), "valoración" if act else "val. media"), "path": T("Su camino"), "rows": rows, "note": note}


# ---------- carrera ----------
## ACT.simrace: carrera que te pierdes por lesión; se simula con el nivel de cada piloto y de su coche. Devuelve los datos de la pantalla de resultado
func simRace() -> Dictionary:
	if g("inj", 0) <= 0:
		return {}
	var tt := catTeams()
	var sp: int = SPT[SV.cat]
	var sc: Array = []
	var ti := curTrack()
	for i in range(1, NCARS()):
		var liv := rivalLiv(i - 1)
		var d := seatD(liv, i % sp)
		sc.append({"di": i, "liv": liv, "name": d[0], "d": SV.w[SV.cat][liv * sp + i % sp], "v": dAvg(d) + tier(tt[liv]) * 1.3 + (R() - 0.5) * 22})
	jsort(sc, func(a, b): return signf(b.v - a.v))
	var mk := 0
	for k in sc.size():
		var c: Dictionary = sc[k]
		SV.pts[c.di] += ptAt(k)
		if c.d and k < 3:
			dset(c.d, 11, dg(c.d, 11) + 1)
			if k == 0:
				dset(c.d, 10, dg(c.d, 10) + 1)
		if c.di == 1:
			mk = k + 1
	SV["dev"] += devFor(mk)
	devRivals(sc)
	_mateSpend()
	if g("rp") == null:
		SV["rp"] = []
	aset(SV.rp, SV.race, 0)
	if g("myres") == null:
		SV["myres"] = []
	aset(SV.myres, SV.race, [[sc[0].name, sc[0].liv], [sc[1].name, sc[1].liv], [sc[2].name, sc[2].liv]])
	worldRound()
	SV["race"] += 1
	paddock(SV.race)
	SV["inj"] -= 1
	SV["last"] = null
	addRep(-1, 0)
	persist()
	var rows: Array = []
	for k in sc.size():
		rows.append({"k": k + 1, "name": sc[k].name, "team": tt[sc[k].liv], "liv": sc[k].liv, "val": rateAny(SV.cat, sc[k].name), "pts": ("+" + str(ptAt(k))) if ptAt(k) else "–"})
	return {"eb": trackName(ti) + T(" · desde casa"), "big": T("Gana ") + sc[0].name, "note": T("Sigues de baja una carrera más." if SV.inj > 0 else "Ya tienes el alta: vuelves en la próxima carrera."),
		"pod": [sc[0].name, sc[1].name, sc[2].name], "rows": rows, "btn": T("Continuar"), "next": "cdone"}


## si no eres el n.º 1, los puntos de desarrollo los gasta tu compañero
func _mateSpend() -> void:
	if not isLead():
		SV.up["d"] = SV.dev
		autoSpend(SV.up, SV.liv)
		SV["dev"] = SV.up.d
		SV.up.erase("d")


## rivales de tu carrera: [{di (1…), liv, sl, name, d (ficha), skill, qsk, amp, agg, rival, up, perf}] (como makeRival en la web)
func raceRivals() -> Array:
	var sp: int = SPT[SV.cat]
	var tu := teamUps()
	var lv := _lvl()
	var o: Array = []
	for i in range(1, NCARS()):
		var liv := rivalLiv(i - 1)
		var d := seatD(liv, i % sp)
		var sk: float = minf(1.005, SKF(d[2]) + lv)
		var qsk: float = minf(1.005, SKF(d[3]) + lv)
		var agg: float = clampf(0.01 + (d[5] - 60) * 0.006, 0.01, 0.2)
		var rv: bool = g("riv", {}).get(d[0], 0) >= 3
		if rv:
			agg = minf(0.35, agg * 2.5)
		var u: Dictionary = SV.up if liv == SV.liv else tu[liv]
		o.append({"di": i, "liv": liv, "sl": i % sp, "name": d[0], "d": d, "skill": sk, "qsk": qsk, "amp": 0.012 + (90 - d[4]) * 0.0013, "agg": agg, "rival": rv,
			"up": u, "perf": pace((sk + qsk) / 2.0, perfOf(u))})
	return o


## ACT.crace: la carrera que toca. Devuelve la configuración (compatible con Game.race_cfg) con todo lo que la carrera necesita saber.
## stage: "race" (ya hay clasificación guardada: SV.qres), "qmid" (clasificación a medias: SV.qmid) o "quali" (toca clasificar)
func careerRace() -> Dictionary:
	var ti := calendar(mini(SV.race, NR - 1))
	var ci := clsIdx(SV.cat)
	var dist: int = int(Game.opt.get("dist", 1))
	rv0 = rivals()
	var k = qKept()
	return {"mode": "career", "track": ti, "cls": ci, "team": int(SV.liv), "laps": Game.race_laps(dist, ti, ci), "dist": dist, "diff": 1, "grid": -1,
		"stage": "race" if k != null else ("qmid" if qMid() != null else "quali"), "qres": k, "qmid": qMid(),
		"me": {"name": SV.name, "helm": myHelm(), "num": str(g("num", "27")), "up": SV.up, "perf": perfOf(SV.up)}, "rivals": raceRivals(), "home": homeRace()}


## la clasificación ha terminado: quién sale desde la pole (di; 0 = tú). Cuenta para los logros y las fichas
func setPole(di: int) -> void:
	SV["pdi"] = di
	if di == 0:
		cntAdd("pole")
		achCheck()
	persist()


## Resultado de tu carrera (la parte de trayectoria de showResults). Actualiza puntos, desarrollo, dinero, valoración, reputación, rivales, trofeos y logros,
## simula la jornada del resto del mundo y avanza la ronda.
## ord: coches en orden de llegada: [{di (0 = tú, 1 = tu compañero…), out ("" o motivo: "Accidente", "Motor roto"…), best (mejor vuelta en s o null),
##   led (vueltas en cabeza), pen (segundos de sanción), deslots (salidas de pista), stops, crI (riesgo de lesión en el accidente), time (texto de tiempo para el podio)}]
## ctx: {gp (tu puesto de salida; 0 si no se sabe), wet (carrera en mojado), sc (veces que salió el safety car)}
## Devuelve {last (= SV.last), pos, out, bx (puntos extra), spW (objetivos de patrocinador), gain (cifras), injTxt, rows (tabla), big}
func raceResults(ord: Array, ctx: Dictionary = {}) -> Dictionary:
	var sp: int = SPT[SV.cat]
	var w: Array = SV.w[SV.cat]
	var me: Dictionary = {}
	var pos := 0
	for k in ord.size():
		var c: Dictionary = ord[k]
		c["di"] = int(c.get("di", 0))
		if c.di == 0:
			me = c
			pos = k + 1
			c["liv"] = int(SV.liv)
			c["name"] = SV.name
			c["rival"] = false
		else:
			c["liv"] = rivalLiv(c.di - 1)
			c["name"] = seatD(c.liv, c.di % sp)[0]
			c["rival"] = g("riv", {}).get(c.name, 0) >= 3
		for f in ["out", "pen", "led", "deslots", "stops"]:
			if not c.has(f) or c[f] == null:
				c[f] = "" if f == "out" else 0
	var out: bool = tv(me.out)
	var wd := func(c: Dictionary): return w[seatOf(c.di)] if c.di > 0 else null
	for k in ord.size():
		if not tv(ord[k].out):
			SV.pts[ord[k].di] += ptAt(k)
	# vuelta rápida y pole: cuentan para las fichas
	var fb = null
	for c in ord:
		if not tv(c.out) and c.get("best") != null and (fb == null or c.best < fb.best):
			fb = c
	if fb != null:
		if fb.di == 0:
			cntAdd("fl")
		else:
			var d = wd.call(fb)
			if d:
				dPF(d)
				d[16] += 1
	if tv(g("pdi")):
		for c in ord:
			if c.di == SV.pdi:
				var d = wd.call(c)
				if d:
					dPF(d)
					d[15] += 1
	SV["pdi"] = null
	# puntos extra de la categoría
	var bon: Dictionary = BON[SV.cat]
	var bx: Array = []
	if bon.has("fl"):
		var el = null
		for k in ord.size():
			var c: Dictionary = ord[k]
			if not tv(c.out) and c.get("best") != null and (not bon.has("top") or k < bon.top) and (el == null or c.best < el.best):
				el = c
		if el != null:
			SV.pts[el.di] += bon.fl
			bx.append((T("vuelta rápida +") + str(bon.fl)) if el.di == 0 else T("vuelta rápida: ") + el.name)
	if bon.has("led"):
		var mx = null
		for c in ord:
			if c.led > 0:
				SV.pts[c.di] += bon.led
				if mx == null or c.led > mx.led:
					mx = c
		if mx != null:
			SV.pts[mx.di] += bon.most
		if me.led > 0:
			bx.append(T("liderar una vuelta +") + str(bon.led))
		if mx != null and mx.di == 0:
			bx.append(T("más vueltas en cabeza +") + str(bon.most))
	var mp := 99
	for k in ord.size():
		if ord[k].di == 1:
			mp = k + 1
	var dev := devFor(mini(pos, mp))
	SV["dev"] = g("dev", 0) + dev
	devRivals(ord)
	_mateSpend()
	for k in mini(3, ord.size()):
		var c: Dictionary = ord[k]
		if c.di == 0:
			SV["pods"] = g("pods", 0) + 1
			if k == 0:
				SV["wins"] = g("wins", 0) + 1
		else:
			var d = wd.call(c)
			if d:
				dset(d, 11, dg(d, 11) + 1)
				if k == 0:
					dset(d, 10, dg(d, 10) + 1)
	var v1 := myVal()
	var sp_w: Array = mySp().filter(func(n): return pspFind(n) != null and pObjOK(pspFind(n)[4], pos, mp, out))
	var sp_b := 0
	for n in sp_w:
		sp_b += pspBonus(n)
	var ct = g("ct")
	var my_pts: int = 0 if out else ptAt(pos - 1)
	var cash: int = sp_b + r2(SALB[SV.cat] * 0.05 * my_pts / float(PT()[0])) + r2(SALB[SV.cat] * 0.03 * rep().fans / 50.0) + pspTotal()
	if ct != null and not out:
		cash += int(ct.get("bw", 0)) if pos == 1 else (int(ct.get("bp", 0)) if pos <= 3 else 0)
	addVal((-0.4 if out else (0.9 if pos == 1 else (0.6 if pos <= 3 else (0.25 if pos <= 10 else -0.2)))) + (0.2 if pos < mp else -0.2))
	var xg: float = rnd((SV.val - v1) * 10) / 10.0
	SV["money"] = g("money", 0) + cash
	lastSpW = [sp_w, sp_b] if sp_w.size() else null
	if g("spl") == null:
		SV["spl"] = {}
	for n in mySp():
		SV.spl[n] = SV.spl.get(n, 0) + 1
	if tv(me.pen):
		addRep(0, -1)
	addRep(3 if pos == 1 else (2 if pos <= 3 else (-1 if pos > 15 else 0)), (1 if pos < mp else -1) - (1 if me.deslots > 2 else 0))
	for k in ord.size():
		if ord[k].rival:
			addRep(1 if k + 1 > pos else -1, 0)
	var ahc: Dictionary = ord[pos - 2] if pos > 1 else (ord[1] if ord.size() > 1 else me)
	var last := {"pos": pos, "pts": my_pts, "dev": dev, "xg": xg, "cash": cash, "mp": mp, "ah": ahc.name}
	SV["last"] = last
	# lo que ha pasado en la carrera, para que la entrevista pregunte por ello
	var mc = null
	var rb = null
	var rw = null
	var ro = null
	for k in ord.size():
		var c: Dictionary = ord[k]
		if c.di == 1:
			mc = c
		if c.rival:
			if rb == null and not tv(c.out) and (out or k < pos - 1):
				rb = c
			if rw == null and not out and not tv(c.out) and k > pos - 1:
				rw = c
			if ro == null and tv(c.out):
				ro = c
	var fl: bool = not out and me.get("best") != null
	if fl:
		for c in ord:
			if c.di != 0 and c.get("best") != null and me.best > c.best:
				fl = false
	var gp: int = int(ctx.get("gp", 0))
	var wet: bool = tv(ctx.get("wet", false))
	last["ev"] = {"o": me.out if out else 0, "mo": mc.out if mc != null and tv(mc.out) else 0, "gp": gp, "pen": me.pen, "des": me.deslots, "fl": 1 if fl else 0, "wet": 1 if wet else 0,
		"sc": int(ctx.get("sc", 0)), "led": me.led, "st": me.stops, "rb": rb.name if rb != null else 0, "rw": rw.name if rw != null else 0, "ro": [ro.name, ro.out] if ro != null else 0,
		"n": ord.size(), "w1": 1 if pos == 1 and not out and g("wins", 0) == 1 else 0}
	cntAdd("race")
	if ord.size() >= 3:
		var pod: Array = []
		for k in 3:
			var c: Dictionary = ord[k]
			pod.append([c.name, c.liv, 1 if c.di == 0 else 0, c.di, str(c.get("time", ""))])
		last["pod"] = pod
	if not out and pos <= 3:
		if g("tro") == null:
			SV["tro"] = []
		SV.tro.append([pos, SV.cat, SV.season, calendar(mini(SV.race, NR - 1))])
		cntAdd("pod")
		if pos == 1:
			cntAdd("win")
	# rivales: quien acaba pegado a ti dos carreras seguidas suma, y el cara a cara con los que ya tienes
	var adj: Array = []
	for k in [pos - 2, pos]:
		if k >= 0 and k < ord.size() and ord[k].di != 0 and not tv(ord[k].out):
			adj.append(ord[k].name)
	for n in adj:
		if g("adj", []).has(n):
			rivAdd(n, 1)
	SV["adj"] = adj
	if g("h2h") == null:
		SV["h2h"] = {}
	for n in rivals():
		for k in ord.size():
			if ord[k].name == n:
				if not SV.h2h.has(n):
					SV.h2h[n] = [0, 0]
				SV.h2h[n][0 if k + 1 > pos else 1] += 1
				break
	for n in rivals():
		if not rv0.has(n):
			last["nrv"] = n
			break
	achCheck({"hat": not out and pos == 1 and gp == 1 and fl, "rem": not out and pos == 1 and gp >= 10, "wetWin": not out and pos == 1 and wet})
	if str(me.out) == "Accidente" and R() < float(me.get("crI", 0.003) if tv(me.get("crI")) else 0.003) * (0.6 if has("fis") else 1.0):
		SV["inj"] = 1 if has("fis") or R() < 0.65 else 2
		last["inj"] = SV.inj
	if g("rp") == null:
		SV["rp"] = []
	aset(SV.rp, SV.race, -1 if out else pos)
	if g("myres") == null:
		SV["myres"] = []
	var top: Array = []
	for k in mini(3, ord.size()):
		top.append([ord[k].name, ord[k].liv])
	aset(SV.myres, SV.race, top)
	worldRound()
	SV["race"] += 1
	persist()
	# datos para la pantalla de resultados
	var tt := catTeams()
	var rows: Array = []
	for k in ord.size():
		var c: Dictionary = ord[k]
		rows.append({"k": k + 1, "name": c.name, "team": tt[c.liv], "liv": c.liv, "me": c.di == 0, "val": rateAny(SV.cat, c.name), "out": c.out, "fl": fb != null and is_same(c, fb), "time": str(c.get("time", ""))})
	var dp := gp - pos
	var sub := ""
	if gp > 0 and ord.size() > 1:
		sub = T("Salías P") + str(gp) + ((T(" · ganas ") + str(dp)) if dp > 0 else ((T(" · pierdes ") + str(-dp)) if dp < 0 else T(" · mantienes el puesto")))
	var inj_txt := ""
	if last.has("inj"):
		inj_txt = T("Te has lesionado en el accidente: te pierdes " + ("las dos próximas carreras" if last.inj > 1 else "la próxima carrera") + ".")
	return {"last": last, "pos": pos, "out": me.out, "bx": bx, "bxTxt": (T("Puntos extra: ") + ", ".join(bx)) if bx.size() else "",
		"spW": lastSpW, "spTxt": (T("Objetivo de patrocinador cumplido: ") + ", ".join(sp_w) + " · +" + eur(sp_b)) if sp_w.size() else "", "injTxt": inj_txt,
		"big": T("Abandono · ") + T(str(me.out)) if out else T("¡Victoria!" if pos == 1 else ("Podio" if pos <= 3 else "Carrera terminada")), "sub": sub,
		"gain": [["+" + str(my_pts), T("puntos")], ["+" + str(dev), T("desarrollo")], [("−" if xg < 0 else "+") + fx1(absf(xg)), T("valoración")], ["+" + eur(cash), T("primas")]],
		"xgBad": xg < 0, "rows": rows, "btn": T("Continuar"), "next": "cnext"}


# ---------- después de la carrera ----------
## ACT.cnext: qué pantalla toca tras los resultados: "Podium" (podiumData), "Ach" (achList; al continuar, cnext otra vez), "Press" (pressData),
## "Int" (intData), y al final lo que diga cdone()
func cnext() -> String:
	var l = g("last")
	if l != null and l.get("pod") != null and not tv(l.get("podS")):
		l["podS"] = 1
		persist()
		return "Podium"
	if g("achQ", []).size():
		return "Ach"
	if l != null and l.get("pod") != null and not tv(l.get("prS")) and not on("tp"):
		l["prS"] = 1
		persist()
		return "Press"
	if l != null and not on("tp") and not tv(l.get("iv")) and tv(l.get("ah")):
		l["iv"] = 1
		return "Int"
	return cdone()


## ACT.cdone: "Season" (fin de temporada: seasonEnd) o "Career" (pantalla principal)
func cdone() -> String:
	return "Season" if SV.race >= NR and not on("tp") else "Career"


## entrega de trofeos (renderPodium): {cols: [2.º, 1.º, 3.º], …}
func podiumData() -> Dictionary:
	var l: Dictionary = SV.last
	var p: Array = l.pod
	var tt := catTeams()
	var me3 := false
	var cols: Array = []
	for k in [1, 0, 2]:
		var r: Array = p[k]
		var mine: bool = tv(r[2])
		me3 = me3 or mine
		var nat: String = g("nat", "ES") if mine else natOf(r[0])
		cols.append({"k": k + 1, "name": r[0], "flag": flag(nat), "team": tt[int(r[1])], "me": mine, "helm": myHelm() if mine else drvHelm(r[0]), "time": str(r[4]) if r.size() > 4 and r[4] != null else "",
			"cup": "g" if k == 0 else ("s" if k == 1 else "b")})
	var ti := calendar(mini(maxi(SV.race - 1, 0), NR - 1))
	var note := ""
	if l.pos == 1:
		note = T("Suena tu himno y hay champán para todos. El trofeo del ganador ya está en tu vitrina.")
	elif me3:
		note = T("Champán y trofeo: ya lo tienes en tu vitrina.")
	else:
		note = p[0][0] + T(" recoge el trofeo de ganador. Tú has terminado P") + str(l.pos) + T(": el podio queda a ") + str(l.pos - 3) + T(" puesto." if l.pos - 3 == 1 else " puestos.")
	return {"eb": T("Entrega de trofeos · ") + trackName(ti), "big": T("¡Victoria!" if l.pos == 1 else ("Segundo puesto" if l.pos == 2 else ("Tercer puesto" if l.pos == 3 else "Podio"))),
		"confetti": 34 if l.pos == 1 else (20 if me3 else 8), "cols": cols, "me3": me3,
		"gain": [["+" + str(l.pts), T("puntos")], ["+" + str(l.dev), T("desarrollo")], ["+" + eur(l.cash), T("primas")]] if me3 else [], "note": note, "btn": T("A la rueda de prensa"), "next": "cnext"}


## rueda de prensa de los tres primeros (renderPress). Si estás entre ellos, lleva tu pregunta (q, answers) y al responder se llama a ians(i)
func pressData() -> Dictionary:
	var l: Dictionary = SV.last
	var p: Array = l.pod
	var tt := catTeams()
	var rv := rivals()
	var h2: Dictionary = g("h2h", {})
	var mine := -1
	var rows: Array = []
	for k in p.size():
		var r: Array = p[k]
		if tv(r[2]):
			mine = k
			continue
		var q := ""
		if rv.has(r[0]):
			q = ("A " + str(SV.name) + " le he vuelto a ganar. En la pista se ve quién es quién") if k + 1 < l.pos else "Hoy " + str(SV.name) + " ha ido por delante, pero esto es muy largo"
		else:
			q = PQ[k][(int(g("race", 0)) + int(r[3] if r.size() > 3 and r[3] != null else 0) + k) % 3]
		rows.append({"name": r[0], "helm": drvHelm(r[0]), "sub": "P" + str(k + 1) + " · " + tt[int(r[1])].name, "quote": "«" + T(q) + "»"})
	var rl := ""
	if tv(l.get("nrv")):
		rl = str(l.nrv) + T(" y tú os habéis buscado en la pista: ya tienes un rival.") + T(" Se defenderá y te atacará con más ganas.")
	var h2row: Array = []
	for n in rv:
		if h2.has(n):
			h2row = [T("Rivalidad con ") + n, T("tú ") + str(h2[n][0]) + " – " + str(h2[n][1])]
			break
	var o := {"title": T("Paddock TV"), "sub": T("rueda de prensa"), "rows": rows, "rival": rl, "h2h": h2row, "mine": mine >= 0, "btn": T("Continuar"), "next": "cnext"}
	if mine >= 0:
		var q := intPick()
		l["iv"] = 1
		persist()
		o["for"] = T("Para ") + str(SV.name)
		o["q"] = q.q
		o["answers"] = q.answers
		o["next"] = "ians"
	return o


## entrevista tras la carrera (renderInt): {name, sub, q, answers: [{txt, tone, col}], note}
func intData() -> Dictionary:
	var l: Dictionary = SV.last
	var q := intPick()
	var ti := calendar(mini(maxi(SV.race - 1, 0), NR - 1))
	return {"title": T("Paddock TV"), "sub": T("en directo · zona mixta"), "name": fullName(), "helm": myHelm(),
		"res": (T("Abandono") if tv(l.get("ev", {}).get("o")) else "P" + str(l.pos)) + T(" en ") + trackName(ti), "q": q.q, "answers": q.answers,
		"note": T("Tu respuesta cambia cómo te ven la afición y el equipo."), "next": "ians"}


## tono de una respuesta según sus efectos: [nombre, color]
func intTone(e: Dictionary) -> Array:
	if tv(e.get("r")):
		return ["Polémico", "#ff5a4f"]
	if e.get("e", 0) < 0:
		return ["Humilde", "#2fd16b"]
	if e.get("e", 0) > 0:
		return ["Ambicioso", "#ff9f1a"]
	if e.get("a", 0) < 0:
		return ["Prudente", "#5fb7ff"]
	return ["Cercano", "#ffd43a"]


## elige la pregunta de la entrevista según lo que ha pasado en la carrera (SV.last.ev). Guarda en SV.iq los efectos de cada respuesta y en SV.iqt sus textos.
## Efectos: f afición, t equipo, e ego, a agresividad, r rival señalado, rv cuánto. Devuelve {k, q, answers: [{txt, tone, col, fx}]}
func intPick() -> Dictionary:
	var l: Dictionary = SV.last
	var e: Dictionary = l.get("ev", {}) if l.get("ev") != null else {}
	var m := mate()
	var r: String = str(l.ah) if tv(l.get("ah")) else m
	var s: Array = []
	var gg: Array = []
	var q := func(k: String, t: String, a: Array, gen: bool = false) -> void:
		if gen:
			gg.append([k, t, a])
		else:
			s.append([k, t, a])
	var eo = e.get("o", 0)
	var dnf: bool = tv(eo)
	var egp: int = int(e.get("gp", 0))
	var gain: int = egp - int(l.pos) if egp else 0
	var pos: int = l.pos
	if str(eo) == "Motor roto":
		q.call("mot", "El motor ha dicho basta" + ((" cuando salías P" + str(egp)) if egp and egp <= 5 else "") + ". ¿Estás enfadado con el equipo?", [["Ganamos y perdemos juntos: volveremos más fuertes", {"t": 4, "e": -1}], ["Una avería así no puede pasar a este nivel", {"t": -4, "e": 1, "f": 1}], ["Prefiero no hablar en caliente", {"a": -1}]])
	elif str(eo) == "Accidente":
		if tv(l.get("inj")):
			q.call("inj", "Accidente fuerte y te vas con molestias. ¿Cómo te encuentras?", [["Dolorido, pero volveré más fuerte. Gracias por los mensajes", {"f": 4, "e": -1}], ["Pido perdón al equipo: el coche ha quedado destrozado", {"t": 3, "e": -2}], ["Son gajes del oficio. En cuanto pueda, a fondo otra vez", {"f": 2, "a": 2, "e": 1}]])
		else:
			q.call("acc", "Tu carrera ha acabado contra las protecciones. ¿Qué ha pasado?", [["Error mío: iba por encima del límite", {"t": 2, "e": -2, "f": 1}], ["El coche era inconducible", {"t": -4, "e": 1}], ["Si no arriesgas, no ganas. Volveré a hacerlo", {"f": 3, "a": 2, "t": -1}]])
	elif dnf:
		q.call("dnf", "No has podido terminar. ¿Cómo lo explicas?", [["Toca aprender y pasar página", {"t": 2, "e": -1}], ["Hoy nada ha salido bien", {}], ["Con otro coche habría acabado", {"t": -4, "e": 1}]])
	elif pos == 1:
		if tv(e.get("w1")):
			q.call("w1", "¡Tu primera victoria en la categoría! ¿Qué se siente?", [["Es de todo el equipo: llevamos mucho trabajando para esto", {"t": 4, "e": -1}], ["Se la dedico a la gente que creyó en mí", {"f": 4}], ["Es la primera de muchas", {"f": 2, "e": 2, "a": 1}]])
		if gain >= 5:
			q.call("wrem", "Ganas saliendo P" + str(egp) + ". ¿Te lo esperabas?", [["Ni en sueños: la estrategia del equipo ha sido perfecta", {"t": 4, "e": -1}], ["La gente quería adelantamientos y los ha tenido", {"f": 4, "a": 1}], ["Sabía que tenía ritmo para ganar desde cualquier sitio", {"e": 2, "f": 2, "t": -1}]])
		if egp == 1 and tv(e.get("fl")):
			q.call("wdom", "Pole, victoria y vuelta rápida. ¿Hay alguien que pueda pararte?", [["El coche iba sobre raíles: mérito del equipo", {"t": 4, "e": -1}], ["Hoy me ha salido todo. Mañana, a trabajar igual", {"f": 2, "e": -1}], ["Ahora mismo, nadie", {"e": 3, "f": 2, "t": -1, "a": 1}]])
		if tv(e.get("wet")):
			q.call("wwet", "Victoria bajo la lluvia. ¿Dónde has marcado la diferencia?", [["En boxes: acertamos con los neumáticos", {"t": 4}], ["Con agua manda el piloto, no el coche", {"f": 2, "e": 2}], ["En no cometer errores: había que llegar", {"a": -1, "e": -1, "t": 1}]])
		if not tv(e.get("rb")) and e.has("rb") and tv(e.get("rw")):
			var rw: String = e.rw
			q.call("wriv", "Ganas y dejas detrás a " + rw + ". ¿Sabe mejor así?", [["Gana el equipo; lo demás es secundario", {"t": 3, "e": -1}], ["No te voy a mentir: sabe mejor", {"f": 3, "r": rw, "rv": 2, "e": 1}], ["Le tengo un gran respeto: sacamos lo mejor el uno del otro", {"f": 1, "a": -1, "e": -1}]])
		q.call("win", "¡Victoria! ¿A quién se la dedicas?", [["Al equipo: el coche ha sido perfecto", {"t": 4, "e": -1}], ["A la afición, que no ha dejado de animar", {"f": 4}], ["A mí mismo: hoy he sido el mejor", {"f": 1, "t": -3, "e": 2}]], s.size() > 0)
	else:
		if tv(e.get("rb")):
			var rb: String = e.rb
			q.call("rb", "Tu gran rival, " + rb + ", te ha ganado hoy. ¿Duele más por ser él?", [["Hoy ha sido mejor, sin más", {"e": -1, "a": -1, "f": 1}], ["Duele, y mucho. Se la devolveré", {"r": rb, "rv": 2, "a": 1, "f": 3}], ["Tiene mejor coche: a igualdad lo tendría detrás", {"t": -3, "e": 2, "r": rb, "rv": 1}]])
		if tv(e.get("rw")):
			var rw: String = e.rw
			q.call("rw", rw + " ha acabado detrás de ti. ¿Algún mensaje para él?", [["Respeto total: es un gran piloto", {"f": 1, "e": -1, "a": -1}], ["Que se acostumbre a verme el alerón trasero", {"r": rw, "rv": 2, "f": 3, "e": 1, "a": 1}], ["Yo solo miro hacia delante", {"t": 1}]])
		if tv(e.get("ro")):
			var ro: Array = e.ro
			q.call("ro", "Tu rival " + str(ro[0]) + " ha abandonado por " + ("un accidente" if str(ro[1]) == "Accidente" else "una avería") + ". ¿Te beneficia?", [["No le deseo eso a nadie: ojalá esté bien", {"f": 2, "e": -1, "a": -1}], ["Las carreras hay que terminarlas", {"e": 1, "r": ro[0], "rv": 1}], ["Me habría gustado ganarle en la pista", {"f": 2, "a": 1}]])
		if str(e.get("mo", 0)) == "Accidente":
			q.call("mac", "Tu compañero " + m + " ha acabado contra el muro. ¿Has podido hablar con él?", [["Lo importante es que está bien", {"t": 3, "e": -1}], ["Hoy me tocaba a mí salvar los puntos del equipo", {"f": 1, "e": 1}], ["Tiene que calmarse: el equipo necesita los dos coches", {"t": -2, "e": 1, "r": m, "rv": 1}]])
		if str(e.get("mo", 0)) == "Motor roto":
			q.call("mmo", "El motor de tu compañero " + m + " se ha roto. ¿Te preocupa la fiabilidad?", [["Confío en los mecánicos: lo arreglarán", {"t": 3}], ["Claro que preocupa: el siguiente puedo ser yo", {"t": -3, "e": 1}], ["Yo cuido la mecánica: eso también es pilotar", {"e": 2, "f": 1, "t": -1}]])
		if gain >= 5:
			q.call("rem", "Salías P" + str(egp) + " y acabas P" + str(pos) + ". ¿Cómo se remonta así?", [["Con la estrategia perfecta del equipo", {"t": 4, "e": -1}], ["Adelantando sin miedo: es lo que le gusta a la gente", {"f": 4, "a": 1}], ["Con mi ritmo, salir atrás da igual", {"e": 2, "f": 1, "t": -1}]])
		if gain <= -5:
			q.call("cai", "Salías P" + str(egp) + " y has caído hasta P" + str(pos) + ". ¿Qué ha fallado?", [["Me ha faltado ritmo: lo analizaré con los ingenieros", {"t": 2, "e": -2}], ["La estrategia no ha funcionado", {"t": -3, "e": 1}], ["Los neumáticos se han venido abajo muy pronto", {"t": -1}]])
		if egp == 1:
			q.call("pol", "Salías desde la pole y se te ha escapado la victoria. ¿Qué ha pasado?", [["En carrera otros han sido más rápidos", {"e": -1, "t": 1}], ["Hemos fallado en la estrategia", {"t": -3, "e": 1}], ["La pole no da puntos: la próxima no se me escapa", {"f": 2, "a": 1, "e": 1}]])
		if tv(e.get("pen")):
			q.call("pen", "Los comisarios te han sancionado con " + str(e.pen) + " segundos. ¿Te parece justo?", [["Las normas son iguales para todos", {"t": 2, "e": -1, "a": -1}], ["Es una sanción ridícula", {"f": 2, "a": 2, "t": -1, "e": 1}], ["Prefiero no opinar de los comisarios", {}]])
		if e.get("des", 0) >= 3:
			q.call("des", "Te hemos visto " + str(e.des) + " veces fuera de la pista. ¿Ibas pasado de vueltas?", [["Sí, tengo que calmarme", {"t": 2, "e": -2, "a": -2}], ["El coche se movía muchísimo", {"t": -3, "e": 1}], ["Buscaba el límite: así se va rápido", {"f": 2, "a": 2}]])
		if tv(e.get("fl")):
			q.call("fl", "Te llevas la vuelta rápida. ¿Había ritmo para más?", [["El ritmo estaba: faltó rematar", {"e": -1, "t": 1}], ["Con una parrilla mejor, hoy ganaba", {"e": 2, "f": 1}], ["Es un premio para los mecánicos", {"t": 3}]])
		if e.get("led", 0) > 0:
			q.call("led", "Has liderado la carrera y al final no has ganado. ¿Qué sensación te deja?", [["Agridulce, pero vamos por el buen camino", {"t": 2, "e": -1}], ["Rabia: esta carrera era mía", {"f": 2, "a": 1, "e": 1}], ["Nos ha faltado coche al final", {"t": -3}]])
		if tv(e.get("wet")):
			q.call("wet", "Carrera pasada por agua. ¿Cómo la has vivido desde dentro?", [["Con lluvia manda el piloto, no el coche", {"f": 2, "e": 1}], ["Era una lotería: me alegro de haber acabado", {"a": -1, "e": -1}], ["El equipo acertó con los neumáticos", {"t": 3}]])
		if tv(e.get("sc")):
			q.call("sc", "El safety car ha reagrupado la carrera. ¿Te ha beneficiado o perjudicado?", [["Es igual para todos: hay que adaptarse", {"e": -1, "a": -1}], ["Me ha destrozado la carrera", {"f": 1, "e": 1, "a": 1}], ["El equipo reaccionó rápido en boxes", {"t": 3}]])
		if pos <= 3:
			q.call("pod", "Podio. ¿Te sabe a poco o lo celebras?", [["Lo celebro: es fruto del trabajo de todos", {"t": 3, "e": -1}], ["Solo me vale ganar", {"f": 2, "e": 1, "a": 1}], ["Con este coche, subir al podio ya es un milagro", {"t": -4, "f": 1, "e": 1}]])
		if pos > 10:
			q.call("mal", "Carrera difícil. ¿Qué ha pasado?", [["Culpa mía: tengo que mejorar", {"t": 3, "e": -2}], ["El coche no daba para más", {"t": -4, "e": 1}], [r + " me ha estorbado toda la carrera", {"r": r, "rv": 2, "a": 2, "f": 2}]])
		if not tv(e.get("mo")):
			if l.mp < pos:
				q.call("mp", "Tu compañero " + m + " ha acabado por delante. ¿Te preocupa?", [["Es rapidísimo: aprendo de él cada día", {"t": 3, "e": -1}], ["Le dan mejor trato que a mí", {"t": -4, "e": 1}], ["La próxima vez le gano yo", {"r": m, "rv": 2, "a": 1, "f": 2}]], true)
			else:
				q.call("mw", "Has acabado por delante de " + m + ". ¿Mereces ser el n.º 1 del equipo?", [["Eso lo decide el equipo", {"t": 3, "e": -1}], ["Los resultados hablan por mí", {"f": 2, "e": 1}], ["Está claro que soy más rápido que él", {"t": -2, "e": 2, "f": 3, "r": m, "rv": 1}]], true)
		if pos > 1 and r != str(e.get("rb", 0)):
			q.call("ah", r + " ha acabado justo delante de ti. ¿Qué opinas de su pilotaje?", [["Limpio y rápido: enhorabuena", {"f": 1, "e": -1, "a": -1}], ["Sin comentarios", {"a": -1}], ["Se ha defendido sucio. Me la apunto", {"r": r, "rv": 3, "a": 2, "f": 3, "t": -1}]], true)
		q.call("fut", "Se habla del interés de otros equipos. ¿Seguirás aquí?", [["Mi compromiso es con este equipo", {"t": 5}], ["Escucharé todas las ofertas", {"t": -3, "e": 1}], ["Quiero un coche ganador, esté donde esté", {"t": -5, "f": 2, "e": 2}]], true)
		q.call("afi", "La afición pide más espectáculo. ¿Qué les dices?", [["Voy a ir al ataque en cada curva", {"f": 4, "a": 2, "t": -1}], ["Lo importante son los puntos", {"t": 2, "a": -2, "f": -1}], ["Que vengan al circuito: firmo a todos", {"f": 3, "e": -1}]], true)
	# primero lo que ha pasado hoy (sin repetir la pregunta de la última entrevista); las generales, solo si no hay nada que contar o de vez en cuando
	var iqk = g("iqk")
	var nr := func(a: Array) -> Array:
		var b: Array = a.filter(func(x): return x[0] != iqk)
		return b if b.size() else a
	var pool: Array = nr.call(s) if s.size() and (dnf or gg.is_empty() or R() < 0.85) else nr.call(gg if gg.size() else s)
	var pk: Array = pool[int(floor(R() * pool.size()))]
	SV["iqk"] = pk[0]
	var iq: Array = []
	var iqt: Array = []
	var ans: Array = []
	for x in pk[2]:
		iq.append(x[1])
		iqt.append(T(x[0]))
		var tn := intTone(x[1])
		ans.append({"txt": T(x[0]), "tone": T(tn[0]), "col": tn[1], "fx": x[1]})
	SV["iq"] = iq
	SV["iqt"] = iqt
	return {"k": pk[0], "q": T(pk[1]), "answers": ans}


## ACT.ians: eliges la respuesta v (0..2). Aplica sus efectos y devuelve los datos de la portada del periódico
func ians(v: int) -> Dictionary:
	var iq: Array = g("iq", [])
	var e: Dictionary = iq[v] if v < iq.size() and iq[v] != null else {}
	var was := rivals()
	addRep(e.get("f", 0), e.get("t", 0))
	var q := per()
	q.ego += e.get("e", 0)
	q.agr += e.get("a", 0)
	if tv(e.get("r")):
		if g("riv") == null:
			SV["riv"] = {}
		SV.riv[e.r] = SV.riv.get(e.r, 0) + e.get("rv", 0)
	persist()
	var nw: Array = rivals().filter(func(x): return not was.has(x))
	var sg := func(n) -> String: return ("+" if n > 0 else "−") + str(absi(int(n)))
	var fx: Array = []
	if tv(e.get("f")):
		fx.append({"txt": T("Afición ") + sg.call(e.f), "up": e.f > 0})
	if tv(e.get("t")):
		fx.append({"txt": T("Equipo ") + sg.call(e.t), "up": e.t > 0})
	var iqt: Array = g("iqt", [])
	var ti := calendar(mini(maxi(SV.race - 1, 0), NR - 1))
	return {"title": T("Mañana en los quioscos"), "paper": T("Diario del Paddock"), "paperSub": T("Edición de carreras"), "h3": "«" + (str(iqt[v]) if v < iqt.size() else "") + "»",
		"p": fullName() + T(", tras acabar P") + str(SV.last.pos) + T(" en ") + trackName(ti) + ".", "fx": fx, "fxNone": T("Sin cambios en tu imagen") if fx.is_empty() else "", "persona": T(persona()),
		"gain": [[str(rep().fans), T("afición")], [str(rep().team), T("equipo")]],
		"rival": (str(nw[0]) + T(" se lo ha tomado como algo personal: ya tienes un rival.") + T(" En pista se defenderá y te atacará con más ganas.")) if nw.size() else "", "btn": T("Continuar"), "next": "cdone"}


# ---------- fin de temporada ----------
## fin de temporada (seasonEnd; también ACT.seasum). screen: "champ" (título de pilotos o de equipos; al continuar, seasonEnd otra vez),
## "ach" (logros nuevos: achList; al continuar, seasonEnd otra vez) o "season" (resumen: botón a pre() + preData(), o a retire())
func seasonEnd() -> Dictionary:
	var st := standing()
	var pos := _myPos(st)
	var c: Dictionary = CATS[SV.cat]
	var up: bool = pos <= 3 and c.next.size() > 0
	SV["endPos"] = pos
	if not on("tp") and g("seaC") != SV.season:
		SV["seaC"] = SV.season
		var tpn := {}
		for r in st:
			tpn[r.liv] = tpn.get(r.liv, 0) + r.p
		var ks: Array = tpn.keys()
		ks.sort()
		jsort(ks, func(a, b): return tpn[b] - tpn[a])
		var tw: bool = ks[0] == SV.liv
		if g("tro") == null:
			SV["tro"] = []
		if pos == 1:
			SV.tro.append(["c", SV.cat, SV.season])
			cntAdd("ch")
		if tw:
			SV.tro.append(["t", SV.cat, SV.season])
			SV["tprime"] = rnd((SV.ct.sal if g("ct") != null else 0) * 0.25)
			SV["money"] = g("money", 0) + SV.tprime
		achCheck({"tch": tw, "n1": SV.pts[0] > SV.pts[1]})
		persist()
		if pos == 1 or tw:
			return champData(pos == 1, tw)
	if g("achQ", []).size():
		return {"screen": "ach", "eb": T("Logros"), "big": T("¡Logro desbloqueado!"), "ach": achList(), "note": T("Los tienes todos en Piloto, pestaña Logros."), "btn": T("Continuar"), "next": "seasum"}
	var must: bool = SV.age >= RET
	var p0: int = SV.pts[0]
	var p1: int = SV.pts[1]
	var duel: String = ("Has batido a tu compañero (" + str(p0) + " – " + str(p1) + "): si sigues en el equipo, serás el piloto n.º 1 y decidirás las mejoras.") if p0 > p1 else "Tu compañero ha acabado por delante (" + str(p1) + " – " + str(p0) + "): si sigues en el equipo, él seguirá decidiendo las mejoras."
	var rows: Array = []
	var pick: Array = st.slice(0, 5) if pos > 6 else st.slice(0, 6)
	if pos > 6:
		pick.append(st[pos - 1])
	for r in pick:
		rows.append({"k": st.find(r) + 1, "name": r.name, "team": r.team, "p": r.p, "me": r.i == 0})
	var note := ""
	if must:
		note = "Tienes " + str(SV.age) + " años: ha llegado el momento de retirarte."
	else:
		note = "Has acabado entre los tres primeros: equipos de la categoría superior quieren probarte. " if up else ("Para que te prueben equipos de la categoría superior tienes que acabar entre los tres primeros. " if c.next.size() else "Estás en lo más alto. ")
		note += "Cobras " + eur(seasonPay()) + " de sueldo" + (", con la prima de campeón" if pos == 1 else "")
		if tsBonus():
			note += ", más " + eur(tsBonus()) + " de " + str(catTeams()[SV.liv].sp[0][0]) + " por cumplir su objetivo"
		if upkeep():
			note += " y pagas " + eur(upkeep()) + " por mantener tu estilo de vida"
		note += ". Cada temporada todos los equipos estrenan coche. " + duel
	return {"screen": "season", "eb": T("Fin de la temporada ") + str(SV.season) + " · " + T(c.name), "big": T("¡Campeón!") if pos == 1 else T("Has acabado P") + str(pos), "pos": pos, "rows": rows,
		"note": T(note), "must": must, "btn": T("Ver mi trayectoria" if must else "Pretemporada: tests y ofertas"), "next": "retire" if must else "pre",
		"retireBtn": (T("Retirarme (") + str(SV.age) + T(" años)")) if SV.age >= 34 and not must else ""}


## pantalla de campeón (renderChamp)
func champData(drv: bool, tw: bool) -> Dictionary:
	var c: Dictionary = CATS[SV.cat]
	var tm: Dictionary = catTeams()[SV.liv]
	var gn: Array = []
	if drv:
		gn.append(["+" + eur(rnd(SV.ct.sal * 0.5 if g("ct") != null else 0)), T("prima de campeón, con el sueldo")])
	if tw:
		gn.append(["+" + eur(g("tprime", 0)), T("prima por el título de equipos")])
	return {"screen": "champ", "eb": T("Temporada ") + str(SV.season) + " · " + T(c.name), "big": T(("¡Campeón del mundo!" if SV.cat == "gp" else "¡Campeón de pilotos!") if drv else "¡Campeones por equipos!"),
		"cup": T(CATSHORT[SV.cat]) + " · " + str(yr(SV.season)), "name": SV.name, "team": tm, "gain": gn,
		"note": T("Doblete: título de pilotos y de equipos. Los dos trofeos ya están en tu vitrina." if drv and tw else "El trofeo ya está en tu vitrina."), "ach": achList(1), "btn": T("Continuar"), "next": "seasum"}


## ACT.retire: fin de la trayectoria (renderRetire). Cobra el último sueldo si no se había cobrado y marca la partida como retirada
func retire() -> Dictionary:
	var h: Array = g("hist", [])
	var best := 99
	for x in h:
		best = mini(best, int(x.pos))
	if g("pre") == null and not on("retired"):
		SV["money"] = g("money", 0) + seasonPay() + tsBonus()
	var rows: Array = []
	for x in h:
		rows.append({"age": str(x.age), "cat": T(CATS[x.cat].name), "team": str(x.get("team", "")), "pos": T("Probador") if tv(x.get("tp")) else "P" + str(x.pos), "champ": x.pos == 1})
	SV["retired"] = true
	persist()
	return {"screen": "retire", "eb": T("Fin de la trayectoria"), "big": str(SV.name) + T(" cuelga el casco"),
		"gain": [[str(h.size()), T("temporadas")], [str(g("titles", 0)), T("títulos")], [str(SV.age), T("años")]], "rows": rows,
		"note": T("Mejor resultado en un campeonato: " + (("P" + str(best)) if best < 99 else "–") + ". Dinero ganado: " + eur(g("money", 0)) + ". Para empezar de nuevo, borra la trayectoria guardada desde Ajustes."),
		"btn": T("Volver al inicio"), "next": "Home"}


## pantalla de noticias tras cerrar el año (renderNews)
func newsData() -> Dictionary:
	var n: Array = g("news", [])
	return {"eb": T("Temporada ") + str(SV.season) + T(" · mercado y novedades"), "big": T("El paddock se mueve"), "rows": n, "none": T("Sin movimientos destacados.") if n.is_empty() else "",
		"btn": T("Empezar la temporada"), "next": "Career"}


## ofertas al subir de categoría (renderOffer; en la web ya no se usa: las ofertas salen de preData)
func offerPick(cat: String) -> Array:
	var rank := rankOf(cat)
	var stay: bool = cat == SV.cat
	var ep: int = g("endPos", 99)
	var ix: Array = ([0, 1, 2, 3] if ep == 1 else ([1, 3, 4, 5] if ep <= 3 else [3, 5, 6, 7])) if stay else ([2, 4, 6] if ep == 1 else ([4, 6, 8] if ep <= 3 else [7, 8, 9]))
	var o: Array = []
	for k in ix:
		if not (stay and rank[k] == SV.liv):
			o.append(rank[k])
	return o.slice(0, 3)


## elegir equipo (teamPick): pilotos y coche de un equipo en el mundo fijo del Modo libre. ck: categoría de la trayectoria (kart, promo, gp, gt, indy)
func teamPick(ck: String, sel: int) -> Dictionary:
	var t: Dictionary = TEAMS(ck)[sel]
	var sp: int = SPT[ck]
	var rows: Array = []
	var names: Array = []
	for d in DEFW[ck].slice(sel * sp, sel * sp + sp):
		names.append(d[0])
		rows.append({"name": d[0], "sub": str(d[1]) + T(" años") + ((" · " + str(d[7]) + T(" tít.")) if d[7] else ""), "avg": dAvg(d)})
	return {"t": t, "name": t.name, "drivers": " · ".join(names), "car": t.car, "carTxt": " ".join(t.car.map(func(x): return str(x))), "carHead": T("Coche · motor, aero, chasis, tracción"), "rows": rows,
		"sponsors": t.get("sp", [])}
