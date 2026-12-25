extends "res://scripts/career_base.gd"
## Trayectoria · mundo vivo: pilotos de las cinco categorías, jornadas simuladas, paddock, fin de temporada del mundo e historia (portado de index.html).
## Un piloto es [nombre, edad, ritmo, qualy, regularidad, adelantamiento, potencial, títulos, temporadas en la categoría,
##   9: historial [[temporada, edad, categoría, equipo, puesto, media]…], 10: victorias, 11: podios, 12: carreras, 13: retirada anunciada (1) o fichaje firmado (2), 15: poles, 16: vueltas rápidas].


func genWorld(seed_v: int) -> Dictionary:
	var r := rng(seed_v)
	var rr := func(a: int, b: int) -> int: return a + int(floor(r.call() * (b - a + 1)))
	var w := {}
	var used := {}
	for k in Game.teams:
		for t in Game.teams[k]:
			for n in t.drv:
				used[n] = 1
	var mk := func(age: int, avg: int, pot: int, tit: int, sea: int) -> Array:
		var a1 := c99(avg + rr.call(-4, 4))
		var a2 := c99(avg + rr.call(-4, 4) + (2 if age < 23 else 0))
		var a3 := c99(avg + rr.call(-4, 4) + (4 if age > 31 else 0))
		var a4 := c99(avg + rr.call(-4, 4))
		return [age, a1, a2, a3, a4, maxi(avg, mini(98, pot)), tit, sea]
	var extra := func() -> String:
		var n := ""
		var q := 0
		while true:
			n = SURN[rr.call(0, SURN.size() - 1)]
			if not used.has(n):
				break
			q += 1
			if q > 400:
				break
		used[n] = 1
		return n
	var nm := func(t: Dictionary, sl: int) -> String:
		return t.drv[sl] if sl < t.drv.size() and t.drv[sl] else extra.call()
	for cat in WCATS:
		var tt := TEAMS(cat)
		var sp: int = SPT[cat]
		var n: int = tt.size() * sp
		if cat == "kart":
			var l: Array = []
			for i in n:
				var t: Dictionary = tt[i / sp]
				var sl: int = i % sp
				var st: Array
				var ts: Array = t.get("st", [])
				if sl < ts.size() and ts[sl]:
					st = [int(ts[sl][0]), int(ts[sl][1]), int(ts[sl][2]), int(ts[sl][3]), int(ts[sl][4])]
				else:
					var a: int = rr.call(62, 73)
					var s0: int = rr.call(13, 15)
					var s1 := c99(a + rr.call(-3, 3))
					var s2 := c99(a + rr.call(-3, 3))
					var s3 := c99(a + rr.call(-5, 2))
					var s4 := c99(a + rr.call(-3, 3))
					st = [s0, s1, s2, s3, s4]
				var name: String = nm.call(t, sl)
				var pot: int = mini(98, rnd((st[1] + st[2] + st[3] + st[4]) / 4.0) + rr.call(5, 18))
				var sea: int = rr.call(1, 2)
				l.append([name, st[0], st[1], st[2], st[3], st[4], pot, 0, sea])
			w[cat] = l
			continue
		var p: Array = []
		for k in n:
			var u := float(k) / n
			if cat == "promo":
				var a: int = rr.call(68, 84)
				var ag: int = rr.call(16, 20)
				var po: int = a + rr.call(3, 13)
				p.append(mk.call(ag, a, po, 0, rr.call(1, 2)))
			elif cat == "gp":
				if u < 0.2:
					var a: int = rr.call(86, 91)
					var ag: int = rr.call(34, 38)
					var ti: int = rr.call(1, 4)
					p.append(mk.call(ag, a, a, ti, rr.call(9, 16)))
				elif u < 0.75:
					var a: int = rr.call(83, 95)
					var ag: int = rr.call(24, 32)
					var po: int = a + rr.call(0, 3)
					var ti: int = 1 if r.call() < 0.15 else 0
					p.append(mk.call(ag, a, po, ti, rr.call(2, 9)))
				else:
					var a: int = rr.call(79, 86)
					var ag: int = rr.call(20, 23)
					p.append(mk.call(ag, a, a + rr.call(5, 12), 0, 1))
			elif cat == "gt":
				if u < 0.25:
					var a: int = rr.call(82, 88)
					var ag: int = rr.call(38, 46)
					var ti: int = rr.call(0, 3)
					p.append(mk.call(ag, a, a, ti, rr.call(8, 18)))
				else:
					var a: int = rr.call(80, 91)
					var ag: int = rr.call(23, 37)
					var po: int = a + rr.call(0, 4)
					var ti: int = 1 if r.call() < 0.12 else 0
					p.append(mk.call(ag, a, po, ti, rr.call(1, 8)))
			else:
				if u < 0.2:
					var a: int = rr.call(84, 90)
					var ag: int = rr.call(35, 41)
					var ti: int = rr.call(1, 3)
					p.append(mk.call(ag, a, a, ti, rr.call(8, 15)))
				elif u < 0.8:
					var a: int = rr.call(82, 93)
					var ag: int = rr.call(24, 33)
					var po: int = a + rr.call(0, 3)
					var ti: int = 1 if r.call() < 0.12 else 0
					p.append(mk.call(ag, a, po, ti, rr.call(2, 9)))
				else:
					var a: int = rr.call(78, 85)
					var ag: int = rr.call(21, 23)
					p.append(mk.call(ag, a, a + rr.call(5, 12), 0, 1))
		# los mejores, a los mejores coches (con algo de desorden)
		jsort(p, func(a, b): return (b[1] + b[2] + b[3] + b[4]) - (a[1] + a[2] + a[3] + a[4]) + (r.call() - 0.5) * 14)
		var seats := range(n)
		jsort(seats, func(a, b): return tier(tt[b / sp]) - tier(tt[a / sp]) + ((a % sp) - (b % sp)) * 0.5)
		var l: Array = []
		l.resize(n)
		for k in n:
			var sx: int = seats[k]
			var row: Array = [nm.call(tt[sx / sp], sx % sp)]
			row.append_array(p[k])
			l[sx] = row
		# pilotos con ficha propia (t.dv: edad, media, títulos, temporadas)
		for ti in tt.size():
			var dv: Array = tt[ti].get("dv", [])
			for sl in dv.size():
				if sl < sp and sl < tt[ti].drv.size() and tt[ti].drv[sl]:
					var age := int(dv[sl][0])
					var a := int(dv[sl][1])
					var b1 := c99(a + rr.call(-2, 2))
					var b2 := c99(a + rr.call(-2, 2) + (1 if age < 23 else 0))
					var b3 := c99(a + rr.call(-2, 2) + (2 if age > 33 else 0))
					var b4 := c99(a + rr.call(-2, 2))
					var po := maxi(a, mini(98, a + (rr.call(5, 10) if age < 22 else (rr.call(1, 5) if age < 26 else 0))))
					l[ti * sp + sl] = [tt[ti].drv[sl], age, b1, b2, b3, b4, po, int(dv[sl][2]), maxi(1, int(dv[sl][3]))]
		w[cat] = l
	return w


## partidas guardadas con parrillas de 20: se reparten los pilotos en los asientos nuevos y los que faltan llegan como debutantes
func migrate() -> void:
	if SV == null or g("sv", 0) >= 2 or g("w") == null:
		return
	var names := {}
	for c in WCATS:
		for d in SV.w.get(c, []):
			if d:
				names[d[0]] = 1
	var rookie := func(cat: String) -> Array:
		var q: Array = {"kart": [62, 73, 13, 15], "promo": [68, 78, 16, 19], "gp": [79, 85, 20, 23], "gt": [79, 86, 22, 30], "indy": [78, 85, 21, 25]}[cat]
		var a := ri(q[0], q[1])
		var n := ""
		var k := 0
		while true:
			n = SURN[ri(0, SURN.size() - 1)]
			if not names.has(n):
				break
			k += 1
			if k > 400:
				break
		names[n] = 1
		var ag := ri(q[2], q[3])
		var s1 := c99(a + ri(-3, 3))
		var s2 := c99(a + ri(-3, 3))
		var s3 := c99(a + ri(-4, 2))
		var s4 := c99(a + ri(-3, 3))
		return [n, ag, s1, s2, s3, s4, mini(98, a + ri(4, 14)), 0, 1]
	if SV.cat == "indy" and SV.liv > 8:
		SV.liv = 8
	for cat in WCATS:
		var old: Array = SV.w.get(cat, [])
		var sp: int = SPT[cat]
		var nw: Array = []
		for t in TEAMS(cat).size():
			for sl in sp:
				var mine: bool = cat == SV.cat and not on("tp") and t == SV.liv and sl == 0
				var src = old[t * 2 + sl] if t < 10 and sl < 2 and t * 2 + sl < old.size() else null
				nw.append(null if mine else (src if src else rookie.call(cat)))
		SV.w[cat] = nw
	var sp2: int = SPT[SV.cat]
	var o: Array = g("pts", [])
	var np: Array = []
	np.resize(TEAMS(SV.cat).size() * sp2)
	np.fill(0)
	for di in o.size():
		var k: int = (di / 2) * sp2 + di % 2
		if k < np.size():
			np[k] = o[di]
	SV["pts"] = np
	var sk: Array = []
	for i in np.size() - 1:
		sk.append(snappedf(0.8 + 0.18 * R(), 0.001))
	SV["sk"] = sk
	if g("tu") != null and SV.tu.size() != TEAMS(SV.cat).size():
		SV["tu"] = null
	SV["wr"] = {}
	SV["sv"] = 2


## el coche de cada equipo este año: el de la partida (SV.tc) o el de serie
func applyTC() -> void:
	for cat in WCATS:
		var tt := TEAMS(cat)
		var tc = g("tc", {}).get(cat) if SV != null else null
		for i in tt.size():
			tt[i].car = tc[i] if tc is Array and i < tc.size() and tc[i] else CAR0[cat][i]


func worldNow() -> Dictionary:
	return SV.w if SV != null and g("w") != null else DEFW


## ficha del piloto de un asiento de tu categoría (equipo, puesto)
func seatD(tm: int, sl: int) -> Array:
	var d = SV.w[SV.cat][tm * int(SPT[SV.cat]) + sl]
	if d:
		return d
	var dr: Array = catTeams()[tm].drv
	return [dr[sl] if sl < dr.size() and dr[sl] else "Piloto", 20, 75, 75, 75, 75, 75, 0, 1]


func mate() -> String:
	return seatD(SV.liv, 1)[0]


## equipo del rival i (0..): tu equipo va primero
func rivalLiv(i: int) -> int:
	var k: int = (i + 1) / int(SPT[SV.cat])
	if k == 0:
		return SV.liv
	return k - 1 if k - 1 < SV.liv else k


## asiento (índice en SV.w[cat]) del coche di de tu carrera (di ≥ 1)
func seatOf(di: int) -> int:
	return rivalLiv(di - 1) * int(SPT[SV.cat]) + di % int(SPT[SV.cat])


## clasificación de tu campeonato: [{i (0 = tú), p, liv, team, name, d}] ordenada
func standing() -> Array:
	var tt := catTeams()
	var sp: int = SPT[SV.cat]
	var o: Array = []
	for i in SV.pts.size():
		var liv: int = rivalLiv(i - 1) if i else int(SV.liv)
		var d = seatD(liv, i % sp) if i else null
		o.append({"i": i, "p": SV.pts[i], "liv": liv, "team": tt[liv], "name": d[0] if i else SV.name, "d": d})
	return jsort(o, func(a, b): return (b.p - a.p) if b.p != a.p else a.i - b.i)


## poles y vueltas rápidas de un piloto (15, 16): si faltan, se estiman con sus victorias
func dPF(d: Array) -> Array:
	if dnull(d, 15):
		var w = dg(d, 10)
		var a := rnd(w * (0.6 + R() * 0.7) + R() * 1.2)
		var b := rnd(w * (0.5 + R() * 0.7) + R() * 2)
		dset(d, 15, a)
		dset(d, 16, b)
	return d


func lPF(l: Dictionary) -> Dictionary:
	if l.get("q") == null:
		var a := rnd(l.w * (0.6 + R() * 0.7) + R() * 1.2)
		var b := rnd(l.w * (0.5 + R() * 0.7) + R() * 2)
		l["q"] = a
		l["f"] = b
	return l


func lV(l: Dictionary) -> int:
	if l.get("v") == null:
		var r: float = maxf(1, l.r)
		l["v"] = clampi(rnd(72 + minf(10, l.t * 1.6) + l.w / r * 20 + l.p / r * 8), 70, 97)
	return int(l.v)


## valoración visible de cualquier piloto por su nombre (0 si no se conoce)
func rateAny(cat: String, n: String) -> int:
	if SV == null or g("w") == null:
		return 0
	if n == SV.name:
		return myAvg()
	var cs: Array = [cat]
	cs.append_array(WCATS)
	for c in cs:
		for d in SV.w.get(c, []):
			if d and d[0] == n:
				return dAvg(d)
	var h = g("hof")
	if h != null:
		for l in h.leg:
			if l.n == n:
				return lV(l)
	return 0


func _wr(cat: String) -> Dictionary:
	if g("wr") == null:
		SV["wr"] = {}
	if not SV.wr.has(cat) or SV.wr[cat] == null:
		SV.wr[cat] = {"pts": {}, "res": []}
	return SV.wr[cat]


func wrGet(cat: String) -> Dictionary:
	var w = g("wr", {}).get(cat)
	return w if w is Dictionary else {"pts": {}, "res": []}


func wpts(cat: String, sx: int) -> Variant:
	return wrGet(cat).pts.get(str(sx), 0)


## una jornada de una categoría que no corres: resultado según el nivel de cada piloto y de su coche
func simRound(cat: String) -> void:
	var w: Array = SV.w[cat]
	var tt := TEAMS(cat)
	var st := _wr(cat)
	if st.res.size() >= NR:
		return
	var ord: Array = []
	for i in w.size():
		var d = w[i]
		if d:
			ord.append([i, dAvg(d) + tier(tt[tOf(cat, i)]) * 1.3 + (R() - 0.5) * 22])
	jsort(ord, func(a, b): return b[1] - a[1])
	var bon: Dictionary = BON[cat]
	var pick := func(n: int) -> int: return ord[mini(ord.size() - 1, int(floor(R() * n)))][0]
	var add := func(i: int, v) -> void: st.pts[str(i)] = st.pts.get(str(i), 0) + v
	var pl: int = pick.call(3)
	var fl: int = pick.call(5)
	dPF(w[pl])
	w[pl][15] += 1
	dPF(w[fl])
	w[fl][16] += 1
	if bon.has("pole"):
		add.call(pl, bon.pole)
	if bon.has("fl"):
		add.call(fl, bon.fl)
	if bon.has("led"):
		add.call(ord[0][0], bon.led + bon.most)
		add.call(pick.call(4), bon.led)
	var pc: Array = PTSC[cat]
	for k in ord.size():
		var i: int = ord[k][0]
		add.call(i, pc[k] if k < pc.size() else 0)
		var d: Array = w[i]
		if k < 3:
			dset(d, 11, dg(d, 11) + 1)
		if k == 0:
			dset(d, 10, dg(d, 10) + 1)
	st.res.append([ord[0][0], ord[1][0], ord[2][0]])


func worldRound(n: int = 1) -> void:
	for c in WCATS:
		if c != SV.cat or on("tp"):
			for k in n:
				simRound(c)


## orden actual del campeonato de una categoría: asientos, del primero al último
func curOrd(cat: String) -> Array:
	var w: Array = SV.w[cat]
	var o: Array = []
	if cat == SV.cat and not on("tp"):
		for x in standing():
			if x.i > 0:
				var sx := seatOf(x.i)
				if w[sx]:
					o.append(sx)
		return o
	var p: Dictionary = wrGet(cat).pts
	for sx in w.size():
		if w[sx]:
			o.append(sx)
	return jsort(o, func(a, b): return p.get(str(b), 0) - p.get(str(a), 0))


func _tn(cat: String, sx: int) -> String:
	return TEAMS(cat)[tOf(cat, sx)].name


func _findName(w: Array, n: String) -> int:
	for i in w.size():
		if w[i] and w[i][0] == n:
			return i
	return -1


## paddock vivo: tras cada jornada salen historias. SV.pad: [jornada, texto, tipo]. SV.mk: fichajes en el aire {c, a, b, st}
func paddock(r: int) -> void:
	if g("w") == null:
		return
	if g("pad") == null:
		SV["pad"] = []
	if g("padF") == null:
		SV["padF"] = {}
	if g("mk") == null:
		SV["mk"] = []
	var pd: Array = SV.pad
	var fl: Dictionary = SV.padF
	var mk: Array = SV.mk
	var add := func(t: String, k: int = 0) -> void: pd.append([r, T(t), k])
	var once := func(k: String) -> bool:
		if fl.has(k):
			return false
		fl[k] = 1
		return true
	var own_run: bool = not on("tp")
	for cat in ["gp", "gt", "indy", "promo"]:
		if cat == SV.cat and own_run:
			continue
		var res: Array = wrGet(cat).res
		var n := res.size()
		if n >= 3 and res[n - 1][0] == res[n - 2][0] and res[n - 2][0] == res[n - 3][0]:
			var d = SV.w[cat][res[n - 1][0]]
			if d and once.call("st" + cat + d[0]):
				add.call(d[0] + " encadena tres victorias seguidas en " + catName(cat), 1)
		if n:
			var sx: int = res[n - 1][0]
			var d = SV.w[cat][sx]
			if d and d[8] <= 1 and once.call("rk" + cat + d[0]):
				add.call("El debutante " + d[0] + " (" + str(d[1]) + " años) gana su primera carrera en " + catName(cat) + " (" + _tn(cat, sx) + ")", 1)
		if r == NR - 1 and cat != "promo" and once.call("fin" + cat):
			var o := curOrd(cat)
			var gp = (wpts(cat, o[0]) - wpts(cat, o[1])) if o.size() > 1 else 99
			if gp <= 12 and o.size() > 1:
				add.call(catName(cat) + ": " + SV.w[cat][o[0]][0] + " llega a la última carrera con solo " + str(gp) + (" punto sobre " if gp == 1 else " puntos sobre ") + SV.w[cat][o[1]][0], 0)
	if r >= 2:
		for cat in ["gp", "gt", "indy"]:
			if not once.call("ret" + cat):
				continue
			var lim := 40 if cat == "gt" else 34
			var nr := 0
			var lst: Array = []
			for sx in SV.w[cat].size():
				if SV.w[cat][sx]:
					lst.append([SV.w[cat][sx], sx])
			jsort(lst, func(a, b): return b[0][1] - a[0][1])
			for x in lst:
				var d: Array = x[0]
				if nr < 2 and d[1] + 1 >= lim and R() < minf(0.55, (d[1] + 2 - lim) * 0.11):
					nr += 1
					dset(d, 13, 1)
					add.call(d[0] + " (" + _tn(cat, x[1]) + ") anuncia que esta será su última temporada" + ((": se va con " + str(d[7]) + (" títulos" if d[7] > 1 else " título")) if d[7] else ""), 2)
	if r >= 2 and r <= NR - 2 and mk.size() < 3 and R() < 0.75:
		var cs: Array = []
		for c in ["gp", "gt", "indy"]:
			var busy := false
			for m in mk:
				if m.c == c:
					busy = true
			if not busy and TEAMS(c)[0].get("car"):
				cs.append(c)
		if cs.size():
			var cat: String = cs[int(floor(R() * cs.size()))]
			var tt := TEAMS(cat)
			var o := curOrd(cat)
			var w: Array = SV.w[cat]
			var up := -1
			var dn := -1
			for k in mini(10, o.size()):
				var u: int = o[k]
				if dg(w[u], 13):
					continue
				var rest := o.slice(k + 3)
				rest.reverse()
				for x in rest:
					if tier(tt[tOf(cat, x)]) >= tier(tt[tOf(cat, u)]) + 2 and w[x][8] > 1 and not dg(w[x], 13):
						dn = x
						break
				if dn >= 0:
					up = u
					break
			if up >= 0 and dn >= 0:
				mk.append({"c": cat, "a": w[up][0], "b": w[dn][0], "st": 0})
				add.call("Rumor: " + _tn(cat, dn) + " quiere a " + w[up][0] + " (" + _tn(cat, up) + ") para el año que viene. El asiento de " + w[dn][0] + " peligra", 3)
	if r >= 3 and once.call("half"):
		for cat in ["gp", "promo"]:
			if cat == SV.cat and own_run:
				continue
			var o := curOrd(cat)
			if o.is_empty():
				continue
			var d: Array = SV.w[cat][o[0]]
			if cat == "gp":
				add.call(d[0] + " (" + _tn(cat, o[0]) + ") llega líder de la Fórmula 1 al ecuador del campeonato", 0)
			else:
				add.call("Los equipos de Fórmula 1 siguen de cerca a " + d[0] + " (" + str(d[1]) + " años), el mejor de la promoción", 0)
		if SV.cat != "kart" or not own_run:
			var ks: Array = SV.w.kart.filter(func(x): return x != null)
			jsort(ks, func(a, b): return b[6] - a[6])
			if ks.size():
				add.call("En el karting todos miran a " + ks[0][0] + " (" + str(ks[0][1]) + " años): dicen que tiene madera de campeón", 0)
		if own_run:
			var st := standing()
			var pos := _myPos(st)
			if pos <= 3:
				add.call("Tu nombre suena en el paddock: equipos más fuertes preguntan por " + str(SV.name), 6)
			elif pos > st.size() * 0.7:
				add.call("El paddock duda de " + str(SV.name) + ": necesita resultados en la segunda mitad del año", 6)
	if r >= 4 and once.call("dng") and not (SV.cat == "gp" and own_run):
		var o := curOrd("gp")
		var w: Array = SV.w.gp
		o.reverse()
		for x in o:
			var named := false
			for m in mk:
				if m.b == w[x][0]:
					named = true
			if w[x][8] > 2 and not dg(w[x], 13) and not named:
				add.call(_tn("gp", x) + " estudia no renovar a " + w[x][0] + ", colista de la Fórmula 1", 3)
				break
	if r >= NR - 1:
		for m in mk:
			if not m.st:
				var w: Array = SV.w[m.c]
				var ia := _findName(w, m.a)
				var ib := _findName(w, m.b)
				if ia < 0 or ib < 0:
					m.st = 2
					continue
				var ok := R() < 0.65
				m.st = 1 if ok else 2
				if ok:
					add.call("Oficial: " + m.a + " correrá con " + _tn(m.c, ib) + " la próxima temporada; " + m.b + " pasa a " + _tn(m.c, ia), 4)
				else:
					add.call(m.a + " renueva con " + _tn(m.c, ia) + ": " + _tn(m.c, ib) + " mantiene a " + m.b, 5)
	while pd.size() > 30:
		pd.pop_front()


func _myPos(st: Array) -> int:
	for k in st.size():
		if st[k].i == 0:
			return k + 1
	return 0


## avanza el mundo una temporada: clasificaciones, edad y evolución, coches nuevos, retiradas, mercado, ascensos y nuevos talentos.
## dest/destTeam: adónde vas tú; destTp: vas de probador. Deja las noticias en SV.news.
func advanceWorld(dest: String, destTeam: int, destTp: bool) -> void:
	hof()
	var w: Dictionary = SV.w
	var news: Array = []
	var ord := {}
	var names := {}
	var own_run: bool = not on("tp")
	for cat in WCATS:
		var tt := TEAMS(cat)
		var o: Array = []
		if cat == SV.cat and own_run:
			var st := standing()
			for x in st:
				if x.i > 0:
					o.append(seatOf(x.i))
			if st[0].i > 0 and w[cat][o[0]]:
				w[cat][o[0]][7] += 1
			hofCh(cat, st[0].name, st[0].team.name)
		else:
			for q in NR:
				simRound(cat)
			for i in w[cat].size():
				if w[cat][i]:
					o.append(i)
			jsort(o, func(a, b): return wpts(cat, b) - wpts(cat, a))
			var ch: Array = w[cat][o[0]]
			ch[7] += 1
			hofCh(cat, ch[0], tt[tOf(cat, o[0])].name)
			if cat != "kart":
				news.append(ch[0] + " (" + tt[tOf(cat, o[0])].name + ") gana el campeonato de " + catName(cat) + ((": ya suma " + str(ch[7]) + " títulos") if ch[7] > 1 else ""))
		ord[cat] = o
	# historial de cada piloto
	var mine := {}
	if own_run:
		var st := standing()
		for k in st.size():
			if st[k].i > 0:
				mine[seatOf(st[k].i)] = k + 1
	for cat in WCATS:
		for sx in w[cat].size():
			var d = w[cat][sx]
			if not d:
				continue
			var pos: int = mine.get(sx, 0) if cat == SV.cat and own_run else ord[cat].find(sx) + 1
			if dnull(d, 9):
				dset(d, 9, [])
			d[9].append([SV.season, d[1], WCATS.find(cat), tOf(cat, sx), pos if pos else nSeat(cat), dAvg(d)])
			if d[9].size() > 30:
				d[9].pop_front()
	# edad y evolución
	for cat in WCATS:
		for d in w[cat]:
			if not d:
				continue
			d[1] += 1
			d[8] += 1
			dset(d, 12, ((d[8] - 1) * NR if dnull(d, 12) else d[12]) + NR)
			names[d[0]] = 1
			var a: int = d[1]
			if a <= 25:
				var ps: int = d[9][d[9].size() - 1][4] if d[9].size() else 10
				var lo := 2 if ps <= 5 else (1 if ps <= 14 else 0)
				for k in range(2, 6):
					if dAvg(d) < d[6]:
						d[k] = mini(mini(97, d[6] + 3), d[k] + ri(lo, lo + 2))
			elif a <= 32:
				for k in range(2, 6):
					d[k] = clampi(d[k] + ri(-1, 1), 50, 99)
			else:
				var f := 2 if a >= 36 else 1
				d[2] = maxi(50, d[2] - ri(0, f))
				d[3] = maxi(50, d[3] - ri(0, f))
				d[5] = maxi(50, d[5] - ri(0, 1))
	# coche nuevo de cada equipo
	if g("tc") == null:
		SV["tc"] = {}
	for cat in WCATS:
		var tt := TEAMS(cat)
		if not tt[0].get("car"):
			continue
		var sc: Array = []
		sc.resize(tt.size())
		sc.fill(0)
		for k in ord[cat].size():
			sc[tOf(cat, ord[cat][k])] += nSeat(cat) - k
		if cat == SV.cat and own_run:
			sc[SV.liv] += 21 - SV.endPos
		var idx := range(tt.size())
		jsort(idx, func(x, y): return sc[y] - sc[x])
		for r in idx.size():
			var i: int = idx[r]
			var car: Array = tt[i].car.duplicate()
			var sum: int = car[0] + car[1] + car[2] + car[3]
			var dl := 0
			if r < 2:
				dl = 1 if R() < 0.6 else 0
			elif r > 7:
				dl = -1 if R() < 0.6 else 0
			if sum >= 6 and R() < 0.35:
				dl -= 1
			if sum <= 1 and R() < 0.35:
				dl += 1
			dl = signi(dl)
			if dl > 0 and sum >= 7:
				dl = 0
			var ks: Array = []
			for k in 4:
				if (car[k] < 3) if dl > 0 else (car[k] > 0):
					ks.append(k)
			if dl and ks.size():
				car[ks[ri(0, ks.size() - 1)]] += dl
				if cat == dest:
					news.append(tt[i].name + (" estrena un coche mejor que el del año pasado" if dl > 0 else " da un paso atrás con su coche nuevo"))
			tt[i].car = car
		var tcs: Array = []
		for t in tt:
			tcs.append(t.car)
		SV.tc[cat] = tcs
	var vac := {"kart": [], "promo": [], "gp": [], "gt": [], "indy": []}
	var pool: Array = []
	var drop := func(cat: String, s: int) -> Array:
		var d: Array = w[cat][s]
		w[cat][s] = null
		vac[cat].append(s)
		return d
	# fichajes firmados durante el año: se cumplen antes que nada
	var sgd := {}
	for m in g("mk", []):
		if m.st == 1:
			var cat: String = m.c
			var tt := TEAMS(cat)
			var ia := _findName(w[cat], m.a)
			var ib := _findName(w[cat], m.b)
			if ia < 0 or ib < 0 or tOf(cat, ia) == tOf(cat, ib) or dg(w[cat][ia], 13) == 1 or dg(w[cat][ib], 13) == 1:
				continue
			var a: Array = w[cat][ia]
			var b: Array = w[cat][ib]
			w[cat][ib] = a
			w[cat][ia] = b
			dset(a, 13, 2)
			dset(b, 13, 2)
			sgd[cat] = 1
			news.append(a[0] + " ficha por " + tt[tOf(cat, ib)].name + ", como estaba anunciado; " + b[0] + " pasa a " + tt[tOf(cat, ia)].name + " (" + catName(cat) + ")")
	# retiradas y asientos perdidos en las categorías profesionales
	for cat in ["gp", "gt", "indy"]:
		var lim := 40 if cat == "gt" else 34
		for s in w[cat].size():
			var d = w[cat][s]
			if d and (dg(d, 13) == 1 or (not dg(d, 13) and d[1] >= lim and R() < minf(0.9, (d[1] - lim + 1) * 0.17) * 0.5)):
				drop.call(cat, s)
				hofLeg(d, cat)
				news.append(d[0] + " se retira a los " + str(d[1]) + " años" + ((" con " + str(d[7]) + (" títulos" if d[7] > 1 else " título")) if d[7] else "") + " (" + catName(cat) + ")")
		var k: int = ord[cat].size() - 1
		while k >= 0 and vac[cat].size() < (2 if cat == "gp" else 1):
			var s: int = ord[cat][k]
			var d = w[cat][s]
			k -= 1
			if not d or d[8] <= 2 or dg(d, 13) == 2:
				continue
			drop.call(cat, s)
			if cat == "gp" and d[1] >= 27 and dAvg(d) >= 80:
				pool.append(d)
			else:
				news.append(d[0] + " pierde su asiento en " + _tn(cat, s) + " (" + catName(cat) + ")")
	# tu asiento: liberas el antiguo y ocupas el nuevo
	var moved: bool = dest != SV.cat or destTeam != SV.liv
	if own_run and (moved or destTp):
		vac[SV.cat].append(SV.liv * int(SPT[SV.cat]))
	if not destTp and (not own_run or moved):
		var s: int = destTeam * int(SPT[dest])
		var d = w[dest][s]
		if d:
			w[dest][s] = null
			if dest == "gp" and d[1] >= 27 and dAvg(d) >= 80:
				pool.append(d)
			else:
				news.append(d[0] + " deja " + _tn(dest, s) + " para hacerte sitio")
		vac[dest] = vac[dest].filter(func(x): return x != s)
	# mercado: los equipos fuertes cubren sus vacantes con los mejores de equipos más modestos
	for cat in ["gp", "gt", "indy", "promo"]:
		var tt := TEAMS(cat)
		var moves := 0
		for s in vac[cat].duplicate():
			var tl := tier(tt[tOf(cat, s)])
			if tl < 2 or moves >= 3:
				continue
			var c := -1
			for x in ord[cat]:
				if w[cat][x] and w[cat][x][8] > 1 and dg(w[cat][x], 13) != 2 and tier(tt[tOf(cat, x)]) < tl:
					c = x
					break
			if c < 0:
				continue
			var d: Array = w[cat][c]
			w[cat][c] = null
			w[cat][s] = d
			vac[cat] = vac[cat].filter(func(x): return x != s)
			vac[cat].append(c)
			moves += 1
			news.append(d[0] + " ficha por " + tt[tOf(cat, s)].name + " y deja " + tt[tOf(cat, c)].name + " (" + catName(cat) + ")")
		if not sgd.has(cat) and moves < 3 and R() < 0.7:
			var o: Array = ord[cat].filter(func(x): return w[cat][x] != null)
			var up := -1
			var dn := -1
			for x in o.slice(0, 8):
				if tier(tt[tOf(cat, x)]) <= 2:
					up = x
					break
			var tail := o.slice(-8) if o.size() > 8 else o.duplicate()
			tail.reverse()
			for x in tail:
				if tier(tt[tOf(cat, x)]) >= 4 and w[cat][x][8] > 1:
					dn = x
					break
			if up >= 0 and dn >= 0:
				var a: Array = w[cat][up]
				var b: Array = w[cat][dn]
				w[cat][dn] = a
				w[cat][up] = b
				news.append(a[0] + " ficha por " + tt[tOf(cat, dn)].name + "; " + b[0] + " pasa a " + tt[tOf(cat, up)].name + " (" + catName(cat) + ")")
	var place := func(cat: String, d: Array) -> int:
		var tt := TEAMS(cat)
		jsort(vac[cat], func(a, b): return tier(tt[tOf(cat, b)]) - tier(tt[tOf(cat, a)]))
		var s: int = vac[cat].pop_front()
		d[8] = 1
		w[cat][s] = d
		return s
	# pilotos de Fórmula 1 sin asiento que siguen en GT o en América
	for d in pool:
		var cs: Array = []
		for c in ["gt", "indy"]:
			if vac[c].size():
				cs.append(c)
		if cs.size():
			var c: String = cs[ri(0, cs.size() - 1)]
			var s: int = place.call(c, d)
			news.append(d[0] + " deja la Fórmula 1 y ficha por " + _tn(c, s) + " (" + catName(c) + ")")
		else:
			news.append(d[0] + " se queda sin asiento y deja la competición")
	# ascensos desde la promoción y desde el karting (nadie llega a profesional con menos de 18, ni a la promoción con menos de 15, salvo que falten candidatos)
	var byAge := func(cat: String, mn: int) -> Array:
		var a: Array = []
		var b: Array = []
		for s in ord[cat]:
			if w[cat][s]:
				if w[cat][s][1] >= mn:
					a.append(s)
				else:
					b.append(s)
		a.append_array(b)
		return a
	var q: Array = byAge.call("promo", 18)
	for cat in ["gp", "indy", "gt"]:
		while vac[cat].size() and q.size():
			var s0: int = q.pop_front()
			var d: Array = drop.call("promo", s0)
			var s: int = place.call(cat, d)
			news.append(d[0] + " (" + str(d[1]) + " años) asciende a " + catName(cat) + " con " + _tn(cat, s))
	for s in w.promo.size():
		var d = w.promo[s]
		if d and (d[1] >= 22 or d[8] > 4):
			drop.call("promo", s)
	q = byAge.call("kart", 15)
	var ups := 0
	while vac.promo.size() and q.size():
		var s0: int = q.pop_front()
		var d: Array = drop.call("kart", s0)
		var s: int = place.call("promo", d)
		if ups < 3:
			news.append(d[0] + " (" + str(d[1]) + " años) sube del karting a la Fórmula de promoción con " + _tn("promo", s))
		ups += 1
	for s in w.kart.size():
		var d = w.kart[s]
		if d and d[1] >= 17:
			drop.call("kart", s)
	# promesas nuevas en el karting
	var star = null
	while vac.kart.size():
		var n := ""
		while true:
			n = SURN[ri(0, SURN.size() - 1)]
			if not (names.has(n) and names.size() < SURN.size()):
				break
		names[n] = 1
		var age := ri(13, 14)
		var a := ri(63, 76)
		var s1 := c99(a + ri(-4, 4))
		var s2 := c99(a + ri(-3, 6))
		var s3 := c99(a + ri(-8, 2))
		var s4 := c99(a + ri(-4, 4))
		var d: Array = [n, age, s1, s2, s3, s4, mini(98, a + ri(10, 26)), 0, 1]
		place.call("kart", d)
		if star == null or d[6] > star[6]:
			star = d
	if star != null:
		news.append("Llega al karting " + star[0] + ", de " + str(star[1]) + " años, la promesa de la que todos hablan")
	for cat in WCATS:
		for d in w[cat]:
			if d and dg(d, 13):
				d[13] = 0
	SV["mk"] = []
	SV["pad"] = []
	SV["padF"] = {}
	var out: Array = []
	for x in news.slice(0, 18):
		out.append(T(x))
	SV["news"] = out


# ---------- historia del mundo ----------
## SV.hof.ch[cat]: campeones por año [año, piloto, equipo]; SV.hof.leg: retirados {n, c, t, r, w, p, a, z, (v, q, f)}; SV.hof.jr[nombre] = {k: [desde, hasta, [años de título]], p: […]}
var HOLD = null


func histTeam(cat: String, y: int, y1: int) -> String:
	var tt := TEAMS(cat)
	var o: Array = OLDT.get(cat, [])
	var age := y1 - y
	if o.is_empty() or R() > minf(0.92, (age - 10) / 22.0):
		return tt[int(floor(R() * tt.size()))].name
	var e: int = int(floor(float(y - HS[cat]) / maxi(1, y1 - 10 - HS[cat]) * o.size())) + int(floor(R() * 3)) - 1
	return o[clampi(e, 0, o.size() - 1)]


func _hofName(used: Dictionary) -> String:
	var n := ""
	var q := 0
	while true:
		n = SURN[ri(0, SURN.size() - 1)]
		if not used.has(n):
			break
		q += 1
		if q > 500:
			break
	if used.has(n):
		n = n + " " + INI[ri(0, 13)] + "."
	used[n] = 1
	return n


## partidas con la parrilla inspirada en la real (gv 2) o con historia antigua: se rehace el palmarés conservando lo ocurrido en la partida
func regrid() -> void:
	if SV == null or g("w") == null or g("gv") == 4:
		return
	if g("gv") == 2:
		var nw := genWorld(int(Time.get_unix_time_from_system() * 1000) % 1000000000)
		for cat in PROC:
			var w: Array = SV.w.get(cat, [])
			for i in w.size():
				if w[i] and i < nw[cat].size() and nw[cat][i]:
					w[i] = nw[cat][i]
		SV["riv"] = {}
	var o = g("hof")
	if o != null:
		var y1 := yr(1)
		var keep: Array = []
		for l in o.get("leg", []):
			if l.z >= y1 and g("gv") != 2:
				keep.append(l)
		HOLD = o.get("ch", {})
		SV.erase("hof")
		var h := hof()
		for l in keep:
			var dup := false
			for x in h.leg:
				if x.n == l.n:
					dup = true
			if not dup:
				h.leg.append(l)
		HOLD = null
	SV["gv"] = 4


func hof() -> Dictionary:
	if g("hof") != null:
		if SV.hof.get("jr") == null:
			hofJr(SV.hof)
		return SV.hof
	var h := {"ch": {}, "leg": []}
	SV["hof"] = h
	var y1 := yr(SV.season) - 1
	var used := {SV.name: 1}
	for c in WCATS:
		for d in SV.w.get(c, []):
			if d:
				used[d[0]] = 1
	for k in Game.teams:
		for t in Game.teams[k]:
			for n in t.drv:
				used[n] = 1
	for cat in PROC:
		var tt := TEAMS(cat)
		var w: Array = SV.w[cat]
		var tk := {}
		var y0: int = HS[cat]
		if HOLD != null and HOLD.get(cat) != null:
			for x in HOLD[cat]:
				if x[0] >= yr(1) and x[0] <= y1:
					tk[int(x[0])] = [x[1], x[2]]
		# pilotos en activo: sus títulos caen en años de su etapa, y se les reparte un historial de carreras, victorias y podios
		for sx in w.size():
			var d = w[sx]
			if not d:
				continue
			var sea: int = maxi(1, d[8] if d[8] else 1)
			var tn: String = tt[tOf(cat, sx)].name
			var left: int = d[7] if d[7] else 0
			var q := 0
			while left > 0 and q < 200:
				var y: int = y1 - ri(0, mini(sea, 24) - 1 + (6 if q > 60 else 0))
				if y >= y0 and not tk.has(y):
					tk[y] = [d[0], tn]
					left -= 1
				q += 1
			if dnull(d, 12):
				var done: int = maxi(0, sea - 1) * NR
				var av := dAvg(d)
				dset(d, 12, done)
				var w0: int = d[7] * ri(3, 5) + ri(0, maxi(0, rnd((sea - 1) * (av - 80) / 9.0)))
				var wn: int = mini(int(floor(done * 0.45)), w0)
				dset(d, 10, dg(d, 10) + wn)
				dset(d, 11, dg(d, 11) + mini(int(floor(done * 0.7)), wn + ri(wn, wn * 2 + maxi(0, sea - 1))))
		# el resto de años los ganaron pilotos ya retirados: cada leyenda encadena sus títulos en una época
		while true:
			var f: Array = []
			for y in range(y0, y1 + 1):
				if not tk.has(y):
					f.append(y)
			if f.is_empty():
				break
			var y: int = f[0]
			var k: int = [1, 1, 1, 2, 2, 2, 3, 3, 4, 5, 7][ri(0, 10)]
			var n := _hofName(used)
			var tn := histTeam(cat, y, y1)
			var win: Array = []
			for v in f:
				# como en la web: el margen se sortea para cada año
				if v <= y + k + ri(0, 4):
					win.append(v)
			win = win.slice(0, k)
			for v in win:
				tk[v] = [n, tn]
			var last: int = win[win.size() - 1]
			var a: int = maxi(y0, y - ri(2, 6))
			var z: int = mini(y1 - 1, maxi(last, last + ri(0, 6)))
			var sea: int = maxi(win.size(), z - a + 1)
			var r: int = sea * NR
			var w0: int = win.size() * ri(3, 5) + ri(0, sea)
			var wn: int = mini(int(floor(r * 0.5)), w0)
			h.leg.append({"n": n, "c": cat, "t": win.size(), "r": r, "w": wn, "p": mini(int(floor(r * 0.75)), wn + ri(wn, wn * 2 + sea)), "a": a, "z": z})
		# y unos cuantos que ganaron carreras pero nunca el título
		var nq: int = maxi(5, rnd((y1 - y0) / 5.0))
		for q in nq:
			var z: int = y1 - ri(1, maxi(2, y1 - y0 - 8))
			var sea: int = mini(ri(7, 15), z - y0 + 1)
			var r: int = sea * NR
			var wn := ri(2, 9)
			var n := _hofName(used)
			h.leg.append({"n": n, "c": cat, "t": 0, "r": r, "w": wn, "p": wn + ri(wn, wn * 2 + sea), "a": z - sea + 1, "z": z})
		var ys: Array = tk.keys()
		ys.sort()
		var chs: Array = []
		for y in ys:
			chs.append([y, tk[y][0], tk[y][1]])
		h.ch[cat] = chs
	if HOLD != null:
		for c in ["kart", "promo"]:
			if HOLD.get(c) != null:
				h.ch[c] = HOLD[c].filter(func(x): return x[0] >= yr(1))
	hofJr(h)
	return h


## paso por el karting y la promoción de cada leyenda y de cada piloto en activo, y campeones de esas dos categorías año a año
func hofJr(h: Dictionary) -> void:
	var y1 := yr(SV.season) - 1
	var y0 := 0
	var j := {}
	h["jr"] = j
	var p: Array = []
	var used := {SV.name: 1}
	for c in WCATS:
		for d in SV.w.get(c, []):
			if d:
				used[d[0]] = 1
	for l in h.leg:
		used[l.n] = 1
	for c in h.ch:
		for x in h.ch[c]:
			used[x[1]] = 1
	for l in h.leg:
		p.append({"n": l.n, "a": l.a, "t": l.t})
	for c in PROC:
		for d in SV.w.get(c, []):
			if d and not j.has(d[0]):
				p.append({"n": d[0], "a": y1 + 2 - (d[8] if d[8] else 1), "t": d[7] if d[7] else 0})
	for d in SV.w.get("promo", []):
		if d:
			p.append({"n": d[0], "a": y1 + 2 - (d[8] if d[8] else 1), "t": 0, "ko": 1})
	for q in p:
		if j.has(q.n):
			continue
		var pe = null
		var ps: int
		if q.has("ko"):
			ps = q.a
		else:
			pe = q.a - 1 - (1 if R() < 0.2 else 0)
			ps = pe - ri(1, 3) + 1
		var ke: int = ps - 1
		var ks: int = ke - ri(2, 4) + 1
		j[q.n] = {"k": null if ke < HS.kart else [maxi(HS.kart, ks), ke, []],
			"p": null if q.has("ko") or pe < HS.promo else [maxi(HS.promo, ps), pe, []]}
		q["j"] = j[q.n]
		for k in ["k", "p"]:
			var v = q.j[k]
			if v != null and v[1] < y0 and R() < minf(0.6, 0.2 + 0.1 * q.t):
				v[2].append(v[1])
	for pair in [["kart", "k"], ["promo", "p"]]:
		var cat: String = pair[0]
		var k: String = pair[1]
		if h.ch.get(cat) == null:
			h.ch[cat] = []
		var l: Array = h.ch[cat]
		var have := {}
		for x in l:
			have[int(x[0])] = 1
		for y in range(HS[cat], y1 + 1):
			if have.has(y):
				continue
			var c: Array = p.filter(func(q): return q.has("j") and q.j[k] != null and q.j[k][0] <= y and q.j[k][1] >= y and q.j[k][2].size() < 2)
			var n := ""
			if c.size() and R() < 0.85:
				var ws: Array = []
				var tot := 0.0
				for q in c:
					var wv: float = pow(q.t + 1, 1.5) * (2 if q.j[k][1] == y else 1)
					ws.append(wv)
					tot += wv
				var x := R() * tot
				var i := 0
				while i < ws.size() - 1:
					x -= ws[i]
					if not (x > 0):
						break
					i += 1
				n = c[i].n
				c[i].j[k][2].append(y)
			else:
				n = _hofName(used)
			l.append([y, n, histTeam(cat, y, y1)])
		jsort(l, func(a, b): return a[0] - b[0])
	# los datos de trabajo no se guardan
	for q in p:
		q.erase("j")


func hofCh(cat: String, name: String, team: String) -> void:
	var h := hof()
	if h.ch.get(cat) == null:
		h.ch[cat] = []
	h.ch[cat].append([yr(SV.season), name, team])


## un piloto que se retira pasa a leyenda (si ganó algo)
func hofLeg(d: Array, cat: String) -> void:
	if not (d[7] or dg(d, 10)):
		return
	var y := yr(SV.season)
	var h := hof()
	if not h.jr.has(d[0]):
		var sp := func(ci: int):
			var hh: Array = (d[9] if not dnull(d, 9) else []).filter(func(x): return x[2] == ci)
			if hh.is_empty():
				return null
			var ty: Array = []
			for x in hh:
				if x[4] == 1:
					ty.append(yr(x[0]))
			return [yr(hh[0][0]), yr(hh[hh.size() - 1][0]), ty]
		h.jr[d[0]] = {"k": sp.call(0), "p": sp.call(1)}
	dPF(d)
	h.leg.append({"v": rnd((dAvg(d) + maxi(dAvg(d), d[6] if d[6] else 0)) / 2.0), "q": d[15], "f": d[16], "n": d[0], "c": cat, "t": d[7] if d[7] else 0,
		"r": d[12] if not dnull(d, 12) else (d[8] if d[8] else 1) * NR, "w": dg(d, 10), "p": dg(d, 11), "a": y - (d[8] if d[8] else 1) + 1, "z": y})


## muro de los campeones de una categoría: retirados, en activo y tú, ordenados por títulos, victorias y podios.
## Cada fila: {n, t, r, w, p, a, z, act, me, sea, q, f, nat, v}
func hofWall(lc: String) -> Array:
	var h := hof()
	var y := yr(SV.season)
	var rows: Array = []
	for l in h.leg:
		if l.c == lc:
			lPF(l)
			var x: Dictionary = l.duplicate()
			x["sea"] = l.z - l.a + 1
			x["nat"] = natOf(l.n)
			x["v"] = lV(l)
			rows.append(x)
	for d in SV.w.get(lc, []):
		if d and (d[7] or dg(d, 10) >= 3):
			dPF(d)
			rows.append({"n": d[0], "t": d[7] if d[7] else 0, "r": d[12] if not dnull(d, 12) else (d[8] if d[8] else 1) * NR, "w": dg(d, 10), "p": dg(d, 11),
				"a": y - (d[8] if d[8] else 1) + 1, "act": 1, "sea": d[8] if d[8] else 1, "q": d[15], "f": d[16], "nat": natOf(d[0]), "v": dAvg(d)})
	if cnt("pod", lc) or cnt("ch", lc) or (lc == SV.cat and not on("tp")):
		var sea := 0
		for hh in g("hist", []):
			if hh.cat == lc and not hh.get("tp"):
				sea += 1
		rows.append({"n": SV.name, "t": cnt("ch", lc), "r": cnt("race", lc), "w": cnt("win", lc), "p": cnt("pod", lc), "a": y, "act": 1, "me": 1, "v": myAvg(),
			"q": cnt("pole", lc), "f": cnt("fl", lc), "nat": g("nat", "ES"), "sea": sea + (1 if lc == SV.cat and not on("tp") else 0)})
	return jsort(rows, func(a, b):
		if b.t != a.t:
			return b.t - a.t
		if b.w != a.w:
			return b.w - a.w
		if b.p != a.p:
			return b.p - a.p
		return b.r - a.r)
