class_name QualiScreen
extends Control
## Clasificación (goQuali, qPrep, qRun, garMap, garPts, renderGar, qOut y showQuali de la web).
## Formato según la categoría: karting, promoción y GT, una vuelta. Fórmula 1: Q1 (caen 5), Q2 (caen 5) y Q3 con los diez mejores.
## IndyCar: dos grupos, pasan seis de cada uno al Fast 12 y los seis mejores al Fast 6; en el óvalo, cuatro vueltas y cuenta la media.
## Sesión: cinco minutos y un solo intento. Cada rival marca su tiempo en un momento distinto y la pista mejora con los minutos
## (los primeros tiempos son hasta un 0,6 % más lentos). Desde el garaje ves la tabla y decides cuándo salir; allí el reloj corre a x4.
##
## La sesión vive en race.QS (QS de la web): {fmt, stage, in:[di…], pos:{di:puesto}, tm:{di:tiempo}, nm:{di:[nombre, equipo]}, grp,
##   cache:{di:tiempo}, rel:{di:segundo en que marca}, len, clk, noLap, live, best, ref, pb, gh}. Las claves di son enteros.
## El resultado queda en race.Q = {sk:[…], t:[puesto de parrilla por di]} (Q de la web).

signal to_track                 # sales del garaje a dar tu vuelta (qOut)
signal to_strat                 # «Preparar la estrategia» (qrace)

var race: Race
var body: VBoxContainer
var gtop: VBoxContainer
var gmap: Control
var b_out: Button
var b_ff: Array = []
var garIv := false
var _sec := -1
var _busy := false
## sorteo del clima al acabar (lo pone main; si no, race.rollWx)
var roll_wx := Callable()
## trayectoria: on_stage(Q, qs) al pasar de ronda (SV.qmid) y on_done({Q, wx, pos, grid, pdi}) al acabar (SV.qres, SV.pdi, puntos de pole)
var on_stage := Callable()
var on_done := Callable()
var pole_pts := 0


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
	body.add_theme_constant_override("separation", 9)
	m.add_child(body)


func _clear() -> void:
	for c in body.get_children():
		c.queue_free()
	gtop = null
	gmap = null
	b_out = null
	b_ff = []


func qFmt() -> String:
	var id: String = race.KL.id
	return "f1" if id == "f1" else (("oval" if race.o_track == 31 else "indy") if id == "indy" else "one")


## empieza la clasificación desde cero
func goQuali() -> void:
	var r: Array = Race.DIFF[race.o_diff]
	var sk: Array = []
	for i in race.NCARS - 1:
		sk.append(r[0] + (r[1] - r[0]) * randf())
	race.Q = {"sk": sk, "t": null}
	var all: Array = range(race.NCARS)
	var S := {"fmt": qFmt(), "stage": 0, "in": all, "pos": {}, "tm": {}, "nm": {}, "grp": null}
	if S.fmt == "indy":
		S.grp = [all.filter(func(i): return i % 2 == 0), all.filter(func(i): return i % 2 == 1)]
		S["in"] = S.grp[0]
	race.QS = S
	qRun()


## sigue una clasificación a medias guardada (SV.qmid.qs de la web, tal como sale del JSON)
func resume(qs: Dictionary) -> void:
	var S := {"fmt": str(qs.fmt), "stage": int(qs.stage), "in": _ints(qs["in"]), "pos": {}, "tm": {}, "nm": {}, "grp": null}
	for k in qs.get("pos", {}):
		S.pos[int(k)] = int(qs.pos[k])
	for k in qs.get("tm", {}):
		S.tm[int(k)] = float(qs.tm[k])
	for k in qs.get("nm", {}):
		S.nm[int(k)] = [str(qs.nm[k][0]), int(qs.nm[k][1])]
	if qs.get("grp") is Array:
		S.grp = [_ints(qs.grp[0]), _ints(qs.grp[1])]
	race.QS = S
	qRun()


static func _ints(a: Array) -> Array:
	var o: Array = []
	for x in a:
		o.append(int(x))
	return o


func _oval_k() -> float:
	return 1.0 + (randf() - 0.5) * 0.004 if race.QS.fmt == "oval" else 1.0


## las vueltas de los rivales de esta ronda: se simulan con la misma física (aquí tarda, así que se reparte entre fotogramas)
func qPrep() -> void:
	var S: Dictionary = race.QS
	var list: Array = (S.grp[0] + S.grp[1]) if (S.fmt == "indy" and int(S.stage) == 0) else S["in"]
	var best: Array = [9e9, 9e9, 9e9]
	var pole = null
	S["cache"] = {}
	var wait := is_inside_tree() and not race.auto_me and DisplayServer.get_name() != "headless"
	var bar: ColorRect = null
	var w := 0.0
	if wait:
		_clear()
		visible = true
		body.add_child(Hud.lab((Game.T(Race.QNAMES[S.fmt][int(S.stage)]) + " · " + str(race.track.info.name)).to_upper(), 14, Hud.f_sb, Hud.MUTE))
		body.add_child(Hud.lab(Game.T("Clasificación"), 40, Hud.f_xb))
		body.add_child(StratScreen.note(Game.T("Los equipos preparan los coches…")))
		var back := ColorRect.new()
		back.color = Color(1, 1, 1, 0.1)
		back.custom_minimum_size = Vector2(0, 8)
		bar = ColorRect.new()
		bar.color = Hud.ACC
		bar.size = Vector2(0, 8)
		back.add_child(bar)
		body.add_child(back)
		await get_tree().process_frame
		await get_tree().process_frame
		w = back.size.x
	var k := 0
	for di in list:
		di = int(di)
		k += 1
		if di == 0:
			continue
		var c := race.makeRival(di - 1)
		S.nm[di] = [c.name, c.liv]
		var t := race.simLap(c, true) * _oval_k()
		S.cache[di] = t
		if c.sec is Array:
			for i in 3:
				if c.sec[i] < best[i]:
					best[i] = c.sec[i]
			if pole == null or t < pole.t:
				pole = {"t": t, "sec": c.sec}
		if wait:
			bar.size.x = w * k / list.size()
			await get_tree().process_frame
	S["best"] = best
	S["ref"] = pole.sec if pole != null else null
	if not (S.get("pb") is Array):
		S["pb"] = []
	S["live"] = 1


func qRun() -> void:
	if _busy:
		return
	_busy = true
	await qPrep()
	_busy = false
	var S: Dictionary = race.QS
	S["len"] = 300.0
	S["clk"] = 0.0
	S["rel"] = {}
	S["noLap"] = 0
	for di in S.cache:
		S.rel[di] = 8.0 + randf() * 270.0
		S.cache[di] *= 1.0 + 0.006 * (1.0 - S.rel[di] / S.len)
	if race.auto_me:
		qOut()
		return
	_clear()
	visible = true
	gtop = VBoxContainer.new()
	gtop.add_theme_constant_override("separation", 8)
	body.add_child(gtop)
	body.add_child(StratScreen.note(Game.T("Una sola vuelta. La pista mejora con los minutos, pero hay tráfico: los que ruedan despacio van por el carril izquierdo.")))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sp)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for v in [30, 60]:
		var b := Hud.btn(Game.T("Avanzar 30 s" if v == 30 else "Avanzar 1 min").to_upper(), qff.bind(float(v)), false, 18)
		b.custom_minimum_size = Vector2(0, 46)
		h.add_child(b)
		b_ff.append(b)
	body.add_child(h)
	b_out = Hud.btn(Game.T("Salir a pista").to_upper(), qOut, true, 22)
	b_out.custom_minimum_size = Vector2(0, 58)
	body.add_child(b_out)
	_sec = -1
	garIv = true
	renderGar()


func qff(v: float) -> void:
	var S = race.QS
	if S != null and garIv:
		S.clk = minf(S.len - 14.0, S.clk + v)
		renderGar()


# el reloj del garaje corre a x4 y de forma continua: el mapa se mueve en cada fotograma y la tabla se repinta una vez por segundo
func _process(dt: float) -> void:
	if not garIv or race == null or race.QS == null:
		return
	var S: Dictionary = race.QS
	S.clk = minf(S.len, S.clk + minf(0.1, dt) * 4.0)
	if S.clk >= S.len:
		garIv = false
		S.noLap = 1
		showQuali()
		return
	if int(S.clk) != _sec:
		_sec = int(S.clk)
		renderGar()
	elif gmap != null:
		gmap.queue_redraw()


## rivales que están ahora en pista: [[di, {ph, f}]…]
func garOn() -> Array:
	var S: Dictionary = race.QS
	var on: Array = []
	for di in S["in"]:
		if int(di) == 0:
			continue
		var q = Race.qPhase(S, int(di), S.clk)
		if q != null:
			on.append([int(di), q])
	return on


## mapa del circuito con un punto por coche en pista (borde blanco: en vuelta rápida)
func _draw_map() -> void:
	var t := race.track
	var st := maxi(1, t.n / 150)
	var pts := PackedVector2Array()
	var b := Rect2(t.cx[0], t.cy[0], 0, 0)
	for i in range(0, t.n, st):
		var p := Vector2(t.cx[i], t.cy[i])
		pts.append(p)
		b = b.expand(p)
	pts.append(pts[0])
	var big := maxf(b.size.x, b.size.y)
	var m := big * 0.07
	var rr := big * 0.035
	b = b.grow(m)
	var sz := gmap.size
	var sc := minf(sz.x / b.size.x, sz.y / b.size.y)
	var off := (sz - b.size * sc) * 0.5 - b.position * sc
	for i in pts.size():
		pts[i] = pts[i] * sc + off
	gmap.draw_polyline(pts, Color("#3a4050"), rr * 1.5 * sc, true)
	gmap.draw_polyline(pts, Color("#e9eaec"), rr * 0.5 * sc, true)
	var S: Dictionary = race.QS
	for x in garOn():
		var q: Dictionary = x[1]
		var u: float = fposmod(q.f, 1.0) * t.n
		var i := int(u) % t.n
		var j := (i + 1) % t.n
		var k: float = u - floor(u)
		var p := Vector2(lerpf(t.cx[i], t.cx[j], k), lerpf(t.cy[i], t.cy[j], k)) * sc + off
		gmap.draw_circle(p, rr * sc * 1.15, Color.WHITE if int(q.ph) == 1 else Color.BLACK)
		gmap.draw_circle(p, rr * sc * 0.85, Color(str(race.CARS[int(S.nm[x[0]][1])].col)))


static func clk(t: float) -> String:
	var s := int(maxf(0.0, ceil(t)))
	return "%d:%02d" % [s / 60, s % 60]


static func gain(cells: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for c in cells:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -3)
		var a := Hud.lab(str(c[0]), 24, Hud.f_xb)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := Hud.lab(str(c[1]), 13, null, Hud.MUTE)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.clip_text = true
		v.add_child(a)
		v.add_child(b)
		var p := Hud.panel(Hud.glass(10, 0.6, 8), v)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(p)
	return h


## fila de tabla: puesto, color del equipo, piloto y equipo, tiempo
func line(di: int, k: int, t: float, dim := false) -> PanelContainer:
	var S: Dictionary = race.QS
	var nm: Array = S.nm[di]
	var mine := di == 0
	var yc := Color("#ffe14a") if mine else Color.WHITE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var n_l := Hud.lab(str(k + 1), 16, Hud.f_xb, yc if mine else Hud.MUTE)
	n_l.custom_minimum_size = Vector2(24, 0)
	h.add_child(n_l)
	var bar := ColorRect.new()
	bar.color = Color(str(race.CARS[int(nm[1])].col))
	bar.custom_minimum_size = Vector2(6, 20)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	var a := Hud.lab(str(nm[0]), 17, Hud.f_xb, yc)
	h.add_child(a)
	var b := Hud.lab(str(race.CARS[int(nm[1])].name), 13, null, Hud.MUTE)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	h.add_child(b)
	h.add_child(Hud.lab("–" if t >= 399.0 else "%.2f" % t, 17, Hud.f_sb, yc))
	var p := Hud.panel(Hud.flat(Color(1, 0.88, 0.29, 0.12) if mine else Color(1, 1, 1, 0.03), 6, 8, 3), h)
	if dim:
		p.modulate.a = 0.45
	return p


func renderGar() -> void:
	if gtop == null:
		return
	var S: Dictionary = race.QS
	var N: Array = Race.QNAMES[S.fmt]
	var left := int(ceil(S.len - S.clk))
	var ids: Array = S["in"].filter(func(di): return int(di) != 0)
	var done: Array = []
	for di in ids:
		if S.rel.has(int(di)) and S.rel[int(di)] <= S.clk:
			done.append({"di": int(di), "t": S.cache[int(di)]})
	done.sort_custom(func(a, b): return a.t < b.t)
	var on := garOn()
	var fly := on.filter(func(x): return int(x[1].ph) == 1).size()
	var nin: int = S["in"].size()
	var stg := int(S.stage)
	var cutN := 0
	if S.fmt == "f1":
		cutN = (nin - (6 if nin > 20 else 5)) if stg == 0 else (10 if stg == 1 else 0)
	elif S.fmt == "indy" and stg < 2:
		cutN = 6
	var cut = done[cutN - 1] if (cutN > 0 and done.size() >= cutN) else null
	for c in gtop.get_children():
		gtop.remove_child(c)
		c.queue_free()
	gtop.add_child(Hud.lab((Game.T(N[stg]) + " · " + str(race.track.info.name) + " · " + Game.T("en el garaje")).to_upper(), 14, Hud.f_sb, Hud.MUTE))
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 12)
	gmap = Control.new()
	gmap.custom_minimum_size = Vector2(230, 170)
	gmap.draw.connect(_draw_map)
	gh.add_child(gmap)
	var gv := VBoxContainer.new()
	gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gv.add_child(Hud.lab(clk(left), 44, Hud.f_xb))
	gv.add_child(StratScreen.kv(Game.T("En pista"), str(on.size())))
	gv.add_child(StratScreen.kv(Game.T("En vuelta rápida"), str(fly)))
	gv.add_child(StratScreen.kv(Game.T("En boxes"), str(ids.size() - on.size())))
	gh.add_child(gv)
	gtop.add_child(gh)
	gtop.add_child(gain([["%d / %d" % [done.size(), ids.size()], Game.T("con tiempo")],
		["%.2f s" % done[0].t if done.size() > 0 else "–", Game.T("mejor tiempo")],
		["%.2f s" % cut.t if cut != null else "%d %%" % int(S.clk / S.len * 100.0), (Game.T("corte") + " · P%d" % cutN) if cut != null else Game.T("goma en pista")]]))
	var rows: Array = []
	for k in mini(7, done.size()):
		rows.append(line(done[k].di, k, done[k].t))
	if rows.is_empty():
		rows.append(StratScreen.note(Game.T("Nadie ha marcado tiempo todavía")))
	gtop.add_child(StratScreen.box(rows))
	b_out.disabled = left < 12
	for b: Button in b_ff:
		b.disabled = left <= 16


## sales a pista: tu vuelta con el agarre que tenga la pista en ese minuto y el tráfico de ese momento
func qOut() -> void:
	garIv = false
	var S: Dictionary = race.QS
	race.startRace(true)
	var g: float = 1.0 - 0.014 * (1.0 - S.clk / S.len)
	race.me.kaF *= g
	race.me.kaS *= g
	S["gh"] = {}
	race.qTraffic(true)
	visible = false
	to_track.emit()
	race.toast(Game.T(Race.QNAMES[S.fmt][int(S.stage)]) + " · " + Game.T("4 vueltas, cuenta la media" if S.fmt == "oval" else "una sola vuelta lanzada") + " · " + Game.T("neumático blando nuevo"), 3.0)


## tiempos de una lista de pilotos, ordenados
func _run(list: Array, my: float) -> Array:
	var S: Dictionary = race.QS
	var rows: Array = []
	for di in list:
		di = int(di)
		if di == 0:
			rows.append({"di": 0, "t": my})
		elif S.get("cache") is Dictionary and S.cache.has(di):
			rows.append({"di": di, "t": S.cache[di]})
		else:
			var c := race.makeRival(di - 1)
			S.nm[di] = [c.name, c.liv]
			rows.append({"di": di, "t": race.simLap(c, true) * _oval_k()})
	rows.sort_custom(func(a, b): return a.t < b.t)
	return rows


func _fix(rows: Array, from: int, step := 1) -> void:
	var S: Dictionary = race.QS
	for k in rows.size():
		S.pos[rows[k].di] = from + k * step
		S.tm[rows[k].di] = rows[k].t


func _proc(list: Array, my: float) -> Dictionary:
	var S: Dictionary = race.QS
	var f: String = S.fmt
	var rows := _run(list, my)
	for r in rows:
		S.tm[r.di] = r.t
	var adv: Array = []
	var stg := int(S.stage)
	if f == "f1":
		if stg == 0:
			var q := rows.size() - (6 if rows.size() > 20 else 5)
			adv = rows.slice(0, q)
			_fix(rows.slice(q), q + 1)
		elif stg == 1:
			adv = rows.slice(0, 10)
			_fix(rows.slice(10), 11)
		else:
			_fix(rows, 1)
	elif f == "indy":
		if stg == 0:
			var B := _run(S.grp[1], my)
			for r in B:
				S.tm[r.di] = r.t
			adv = rows.slice(0, 6) + B.slice(0, 6)
			_fix(rows.slice(6), 13, 2)
			_fix(B.slice(6), 14, 2)
		elif stg == 1:
			adv = rows.slice(0, 6)
			_fix(rows.slice(6), 7)
		else:
			_fix(rows, 1)
	else:
		_fix(rows, 1)
	return {"rows": rows, "adv": adv}


## resultado de la ronda: o pasas a la siguiente, o queda la parrilla hecha
func showQuali() -> void:
	race.phase = "done"
	race.quali = false
	garIv = false
	var S: Dictionary = race.QS
	var me: Race.Car = race.me
	var f: String = S.fmt
	var N: Array = Race.QNAMES[f]
	var no_lap := int(S.get("noLap", 0)) == 1
	var my: float = 400.0 if (no_lap or me == null or not me.done or me.last < 0.0) else me.last
	var stg := int(S.stage)
	var myT := Game.T("sin tiempo") if my >= 399.0 else "%.2f s" % my
	var car := race.mode == "career"
	S.nm[0] = [str(race._sv().get("name", "Tú")) if car else "Tú", race.o_car] if (no_lap or me == null) else [me.name, me.liv]
	var cur := _proc(S["in"], my)
	S["cache"] = null
	S["live"] = 0
	var through := false
	for r in cur.adv:
		if r.di == 0:
			through = true
	_clear()
	visible = true
	var tn := str(race.track.info.name)
	if through:
		var rows: Array = cur.rows
		var k := 0
		for q in rows.size():
			if rows[q].di == 0:
				k = q
		var nA: int = 6 if (f == "indy" and stg == 0) else cur.adv.size()
		var cutT: float = rows[nA].t if nA < rows.size() else my
		S.stage = stg + 1
		S["in"] = cur.adv.map(func(r): return r.di)
		if on_stage.is_valid():
			on_stage.call(race.Q, {"fmt": S.fmt, "stage": S.stage, "in": S["in"], "pos": S.pos, "tm": S.tm, "nm": S.nm, "grp": S.grp})
		body.add_child(Hud.lab((Game.T(N[stg]) + " · " + tn).to_upper(), 14, Hud.f_sb, Hud.MUTE))
		body.add_child(Hud.lab(Game.T("Pasas a ") + Game.T(N[S.stage]), 40, Hud.f_xb))
		body.add_child(gain([["P%d" % (k + 1), Game.T("en ") + Game.T(N[stg])], [myT, Game.T("tu vuelta")], ["%.2f" % (my - cutT), Game.T("sobre el corte")]]))
		var lines: Array = []
		for q in rows.size():
			lines.append(line(rows[q].di, q, rows[q].t, q >= nA))
		body.add_child(_table(lines, k))
		body.add_child(StratScreen.note(Game.T(("Los últimos quedan eliminados y salen desde el fondo de la parrilla." if stg == 0 else "Los diez mejores se juegan la pole en la Q3.") if f == "f1" else ("Pasan los seis mejores de cada grupo." if stg == 0 else "Los seis mejores se juegan la pole en el Fast 6."))))
		var b := Hud.btn((Game.T("Salir a ") + Game.T(N[S.stage])).to_upper(), qRun, true, 22)
		b.custom_minimum_size = Vector2(0, 58)
		body.add_child(b)
		race.phase = "done"
		return
	while cur.adv.size() > 0:
		S.stage = int(S.stage) + 1
		S["in"] = cur.adv.map(func(r): return r.di)
		cur = _proc(S["in"], my)
	var qt: Array = []
	for di in race.NCARS:
		qt.append(int(S.pos.get(di, race.NCARS)))
	race.Q.t = qt
	var grid: Array = S.pos.keys()
	grid.sort_custom(func(a, b): return S.pos[a] < S.pos[b])
	var pos := int(S.pos[0])
	var out := N.size() > 1 and stg < N.size() - 1
	if roll_wx.is_valid():
		roll_wx.call()
	else:
		race.rollWx()
	if on_done.is_valid():
		on_done.call({"Q": race.Q, "wx": race.strat.get("wx"), "pos": pos, "grid": grid, "pdi": grid[0]})
	body.add_child(Hud.lab(((Game.T("Eliminado en ") + Game.T(N[stg])) if out else Game.T(N[stg])).to_upper() + " · " + tn.to_upper(), 14, Hud.f_sb, Hud.MUTE))
	body.add_child(Hud.lab(Game.T("¡Pole position!") if pos == 1 else Game.T("Sales P%d" % pos), 40, Hud.f_xb))
	body.add_child(gain([[myT, Game.T("tu media de 4 vueltas" if f == "oval" else "tu vuelta")], ["%.2f s" % S.tm[grid[0]], Game.T("pole") + " · " + str(S.nm[grid[0]][0])]]))
	var lines2: Array = []
	for k in grid.size():
		lines2.append(line(grid[k], k, S.tm[grid[k]]))
	body.add_child(_table(lines2, pos - 1))
	if car and pole_pts > 0:
		body.add_child(StratScreen.note(Game.T("La pole da %d %s de campeonato" % [pole_pts, "puntos" if pole_pts > 1 else "punto"]) + (Game.T(": son tuyos.") if pos == 1 else ".")))
	var b2 := Hud.btn(Game.T("Preparar la estrategia").to_upper(), func(): to_strat.emit(), true, 22)
	b2.custom_minimum_size = Vector2(0, 58)
	body.add_child(b2)
	race.phase = "done"


## tabla con desplazamiento, colocada para que se vea tu fila
func _table(lines: Array, mine: int) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	for l in lines:
		v.add_child(l)
	sc.add_child(v)
	if mine > 8:
		sc.ready.connect(func():
			await sc.get_tree().process_frame
			if is_instance_valid(sc):
				sc.scroll_vertical = maxi(0, (mine - 5) * 32))
	return sc
