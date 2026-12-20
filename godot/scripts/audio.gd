class_name RaceAudio
extends Node
## Sonido de la carrera, todo sintetizado como en la web (initAudio, fxInit, audio, fxTick, blip, burst, gunSound, crashSound, say):
## motor según la categoría (cilindros, marchas y vueltas), chirrido de neumáticos al límite, viento con la velocidad, lluvia,
## público en la recta (y su ovación en la salida y en la meta), el motor del rival más cercano, los pitidos del semáforo,
## las pistolas de boxes, el golpe de un accidente y la radio. La voz del ingeniero usa el sintetizador de voz del sistema si lo hay.
## El motor y el ambiente salen de un AudioStreamGenerator que se rellena en cada fotograma; los efectos cortos son muestras hechas al vuelo.

const SR := 16000.0
const SND := {
	"kart": {"cyl": 1, "two": 1, "rpm": [5200.0, 15500.0], "g": 1, "sub": 0.15, "hi": 0.75, "lp": 3600.0, "nz": 0.3, "ds": 9.0, "wh": 0.0, "vol": 0.9},
	"f4": {"cyl": 4, "two": 0, "rpm": [3600.0, 7400.0], "g": 6, "sub": 0.55, "hi": 0.3, "lp": 1900.0, "nz": 0.12, "ds": 3.0, "wh": 0.0, "vol": 1.0},
	"f1": {"cyl": 6, "two": 0, "rpm": [6500.0, 12500.0], "g": 8, "sub": 0.4, "hi": 0.35, "lp": 2700.0, "nz": 0.08, "ds": 2.5, "wh": 0.5, "vol": 1.0},
	"gt": {"cyl": 8, "two": 0, "rpm": [3000.0, 7600.0], "g": 6, "sub": 1.0, "hi": 0.18, "lp": 1150.0, "nz": 0.22, "ds": 11.0, "wh": 0.0, "vol": 1.15},
	"indy": {"cyl": 6, "two": 0, "rpm": [6200.0, 12800.0], "g": 6, "sub": 0.3, "hi": 0.6, "lp": 3500.0, "nz": 0.16, "ds": 6.0, "wh": 0.25, "vol": 1.0}}
const MASTER := 4.0             # la web suena por los altavoces del navegador con ganancias muy bajas; aquí se sube el conjunto

var race: Race
var muted := false
var voice := false
var on := false
var enabled := true
var player: AudioStreamPlayer
var pb: AudioStreamGeneratorPlayback
var pool: Array = []
var _t := 0.0
# valores a los que tiende cada cosa (setTargetAtTime de la web) y su valor actual
var tg := {}
var cu := {}
# fases de los osciladores y estados de los filtros
var p1 := 0.0
var p2 := 0.0
var p3 := 0.0
var p4 := 0.0
var pr := 0.0
var f_lp := [0.0, 0.0]
var f_nz := [0.0, 0.0]
var f_sq := [0.0, 0.0]
var f_sq2 := [0.0, 0.0]
var f_wind := [0.0, 0.0]
var f_rain := 0.0
var f_crowd := [0.0, 0.0]
var f_riv := 0.0
var voice_id := ""


func setup(r: Race) -> void:
	race = r
	var s := int(Game.opt.get("snd", 1))
	muted = s == 0
	voice = s == 2
	enabled = DisplayServer.get_name() != "headless"
	r.sfx.connect(_on_sfx)
	r.said.connect(say)
	for k in ["f", "g1", "g2", "g3", "gn", "g4", "f4", "lp", "gain", "sq", "sqf", "wind", "windf", "rain", "crowd", "crowdf", "rv", "rvf", "rvlp"]:
		tg[k] = 0.0
		cu[k] = 0.0
	if not enabled:
		return
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SR
	gen.buffer_length = 0.12
	player = AudioStreamPlayer.new()
	player.stream = gen
	add_child(player)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var lang := "en" if int(Game.opt.get("lang", 0)) == 1 else "es"
		var vs := DisplayServer.tts_get_voices_for_language(lang)
		if vs.size() > 0:
			voice_id = vs[0]


func set_muted(m: bool) -> void:
	muted = m
	Game.opt.snd = 0 if m else (2 if voice else 1)
	Game.save()
	if m and voice_id != "":
		DisplayServer.tts_stop()


func start() -> void:
	on = true
	if enabled and not player.playing:
		player.play()
		pb = player.get_stream_playback()


func stop() -> void:
	on = false


# ---------- efectos cortos ----------
func _on_sfx(what: String, _a: float) -> void:
	match what:
		"light":
			blip(520.0, 0.14, 0.05, "triangle")
		"go":
			blip(1040.0, 0.5, 0.05, "triangle")
		"crash":
			crashSound()
		"gun":
			gunSound()
		"radio", "ask":
			blip(1250.0, 0.08, 0.035)
			blip(1650.0, 0.1, 0.035, "sine", 0.11)
			burst(0.1, 0.03, 3200.0, 0.6, 0.07)


func _play(data: PackedFloat32Array, when := 0.0) -> void:
	if not enabled or muted:
		return
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = int(SR)
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i] * MASTER, -1.0, 1.0) * 32767.0))
	st.data = bytes
	var go := func():
		for p: AudioStreamPlayer in pool:
			if not p.playing:
				p.stream = st
				p.play()
				return
	if when > 0.0:
		get_tree().create_timer(when).timeout.connect(go)
	else:
		go.call()


## tono corto (pitidos del semáforo y de la radio)
func blip(f: float, d: float, v: float, type := "sine", when := 0.0) -> void:
	if not enabled or muted:
		return
	var n := int((d + 0.02) * SR)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := i / SR
		var e := minf(1.0, t / 0.012) * clampf((d - t) / 0.03, 0.0, 1.0)
		var ph := fposmod(t * f, 1.0)
		var x := sin(ph * TAU) if type == "sine" else ((4.0 * absf(ph - 0.5) - 1.0) if type == "triangle" else (2.0 * ph - 1.0))
		o[i] = x * v * e
	_play(o, when)


## ráfaga de ruido filtrado (pistola de boxes, chasquido de la radio); am: frecuencia del traqueteo
func burst(d: float, v: float, f: float, q: float, when := 0.0, am := 0.0) -> void:
	if not enabled or muted:
		return
	var n := int((d + 0.05) * SR)
	var o := PackedFloat32Array()
	o.resize(n)
	var fc := 2.0 * sin(PI * minf(f, SR * 0.24) / SR)
	var lo := 0.0
	var bd := 0.0
	for i in n:
		var t := i / SR
		var e := minf(1.0, t / 0.015) * clampf((d - t) / 0.04, 0.0, 1.0)
		var hi := (randf() * 2.0 - 1.0) - lo - bd / q
		bd += fc * hi
		lo += fc * bd
		var a := (0.5 + 0.5 * (1.0 if fposmod(t * am, 1.0) < 0.5 else -1.0)) if am > 0.0 else 1.0
		o[i] = bd * v * e * a
	_play(o, when)


func gunSound() -> void:
	if race.KL.id == "kart":
		return
	for i in 2:
		burst(0.3, 0.07, 2600.0, 1.2, i * 0.42, 36.0)
		blip(185.0, 0.3, 0.014, "sawtooth", i * 0.42)


func crashSound() -> void:
	if not enabled or muted:
		return
	var n := int(SR * 0.25)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		o[i] = (randf() * 2.0 - 1.0) * pow(1.0 - float(i) / n, 3.0) * 0.25
	_play(o)


## sonido de menú: un toque corto en cada botón y dos notas en los botones principales
func uiSnd(big := false) -> void:
	if big:
		blip(520.0, 0.07, 0.07, "triangle")
		blip(780.0, 0.11, 0.07, "triangle", 0.06)
	else:
		blip(640.0, 0.045, 0.045, "triangle")


## voz del ingeniero (ajuste Sonido: Voz)
func say(m: String) -> void:
	if not voice or muted or voice_id == "":
		return
	var en := int(Game.opt.get("lang", 0)) == 1
	var rx := RegEx.new()
	rx.compile("(\\d) s\\b")
	var t := rx.sub(Game.T(m), "$1 " + ("seconds" if en else "segundos"), true)
	rx.compile("\\bP(\\d)")
	t = rx.sub(t, ("P " if en else "posición ") + "$1", true)
	rx.compile("[^\\p{L}\\p{N}\\s.,:;+\\-%!?¡¿']")
	t = rx.sub(t, " ", true)
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(t, voice_id, 100, 0.95, 1.18)


# ---------- motor y ambiente ----------
func engF(c: Race.Car, P: Dictionary, extra := 0.0) -> float:
	var u := clampf(c.v / race.VMAX, 0.0, 1.08)
	var G := int(P.g)
	var gr := mini(G - 1, int(u * G))
	var fr := (u * G - gr) if G > 1 else u
	var rpm: float = P.rpm[0] + (P.rpm[1] - P.rpm[0]) * ((0.42 + 0.58 * minf(1.0, fr)) if (G > 1 and gr > 0) else minf(1.0, fr)) + extra
	return rpm / 60.0 * int(P.cyl) / (1.0 if int(P.two) == 1 else 2.0)


## objetivos de cada fotograma (audio y fxTick de la web)
func _targets(off: bool) -> void:
	var c: Race.Car = race.me
	var P: Dictionary = SND.get(race.KL.id, SND.f1)
	var u := clampf(c.v / race.VMAX, 0.0, 1.08)
	var th := c.thr if c.state == "slot" else 0.0
	var f := engF(c, P, 600.0 if c.sliding else 0.0)
	tg.f = f
	tg.g1 = 0.5
	tg.g2 = 0.5 * P.sub
	tg.g3 = 0.3 * P.hi * (0.4 + 0.6 * th)
	tg.gn = P.nz * (0.3 + 0.7 * th)
	tg.g4 = 0.0 if off else P.wh * 0.012 * u * (0.4 + 0.6 * th)
	tg.f4 = 900.0 + u * 3200.0
	tg.lp = P.lp * (0.45 + 0.55 * th) * (0.6 + 0.5 * u)
	tg.gain = 0.0 if off else P.vol * ((0.02 + 0.05 * th + 0.02 * u) if c.state == "slot" else 0.006)
	var k := 0.0 if off else 1.0
	var sl := c.state == "slot" and not c.done
	var wet: float = race.WX.w
	var kart: bool = race.KL.id == "kart"
	var sq := minf(1.2, maxf(0.0, (c.load - 0.72) / 0.28) * 0.4 + (0.75 if c.sliding else 0.0)) * (1.0 - 0.75 * wet) if (sl and c.v > race.VMAX * 0.12) else 0.0
	tg.sq = k * 0.05 * sq
	tg.sqf = (1450.0 if kart else 1050.0) + u * 420.0 + (140.0 if c.sliding else 0.0)
	tg.wind = k * (0.036 * u * u + 0.022 * wet * u)
	tg.windf = 250.0 + u * 1300.0
	tg.rain = k * 0.022 * wet * (0.6 + 0.6 * u)
	var ds := minf(c.s, race.TL - c.s)
	var near := 0.0 if (race.quali or race.solo) else maxf(0.0, 1.0 - ds / 420.0)
	tg.crowd = k * (0.014 * near + 0.06 * race.cheer) * (0.8 + 0.2 * sin(_t * 2.3) + 0.15 * sin(_t * 5.1))
	tg.crowdf = 650.0 + 250.0 * race.cheer + 80.0 * sin(_t * 0.9)
	# el motor del rival más cercano
	var b: Race.Car = null
	var bd := 1e9
	if c.node != null:
		for o: Race.Car in race.cars:
			if o == c or (o.state != "slot" and o.state != "pit") or o.done or o.node == null:
				continue
			var d := o.node.position.distance_to(c.node.position) / Race.U
			if d < bd:
				bd = d
				b = o
	var rv := 1.0 - bd / 190.0 if (b != null and bd < 190.0) else 0.0
	if b != null and rv > 0.0:
		tg.rvf = engF(b, P) * (1.0 if kart else 0.5)
		tg.rvlp = P.lp * 0.7
	tg.rv = k * 0.028 * rv * rv * P.vol


func tick(dt: float, paused: bool) -> void:
	if not enabled or pb == null or race == null or race.me == null:
		return
	_t += dt
	var off := muted or paused or not on or race.phase == "menu" or race.phase == "done"
	_targets(off)
	var n := mini(pb.get_frames_available(), int(SR * 0.1))
	if n <= 0:
		return
	# con todo callado no hace falta calcular nada
	if off and cu.gain < 0.0005 and cu.sq < 0.0005 and cu.wind < 0.0005 and cu.crowd < 0.0005 and cu.rv < 0.0005:
		var z := PackedVector2Array()
		z.resize(n)
		pb.push_buffer(z)
		for k in cu:
			cu[k] = lerpf(cu[k], tg[k], 0.5)
		return
	var P: Dictionary = SND.get(race.KL.id, SND.f1)
	var dsK: float = P.ds
	var norm := 1.0 / tanh(dsK)
	var buf := PackedVector2Array()
	buf.resize(n)
	# los objetivos se alcanzan poco a poco (unos 50 ms), por tramos de 64 muestras
	var i := 0
	var a := 1.0 - exp(-64.0 / SR / 0.05)
	while i < n:
		for k in cu:
			cu[k] += (tg[k] - cu[k]) * a
		var f: float = cu.f
		var d1 := f / SR
		var d2 := f * 0.5 / SR
		var d3 := f * 2.01 / SR
		var d4: float = cu.f4 / SR
		var dr: float = cu.rvf / SR
		var g1: float = cu.g1
		var g2: float = cu.g2
		var g3: float = cu.g3
		var gn: float = cu.gn
		var g4: float = cu.g4
		var gain: float = cu.gain
		var c_nz := 2.0 * sin(PI * minf(f * 3.0, SR * 0.2) / SR)
		var c_lp := 2.0 * sin(PI * minf(cu.lp, SR * 0.2) / SR)
		var sq: float = cu.sq
		var c_sq := 2.0 * sin(PI * minf(cu.sqf, SR * 0.2) / SR)
		var c_sq2 := 2.0 * sin(PI * minf(cu.sqf * 1.52, SR * 0.2) / SR)
		var wind: float = cu.wind
		var c_w := 2.0 * sin(PI * minf(cu.windf, SR * 0.2) / SR)
		var rain: float = cu.rain
		var crowd: float = cu.crowd
		var c_cr := 2.0 * sin(PI * minf(cu.crowdf, SR * 0.2) / SR)
		var rv: float = cu.rv
		var c_rv := 1.0 - exp(-TAU * minf(cu.rvlp, SR * 0.4) / SR)
		var use_fx := sq > 0.0004 or wind > 0.0004 or rain > 0.0004 or crowd > 0.0004
		var e := mini(n, i + 64)
		while i < e:
			var nz := randf() * 2.0 - 1.0
			p1 = fposmod(p1 + d1, 1.0)
			p2 = fposmod(p2 + d2, 1.0)
			p3 = fposmod(p3 + d3, 1.0)
			# ruido del escape: paso de banda alrededor del tercer armónico
			var hb: float = nz - f_nz[0] - f_nz[1] * 1.25
			f_nz[1] += c_nz * hb
			f_nz[0] += c_nz * f_nz[1]
			var x: float = (2.0 * p1 - 1.0) * g1 + (1.0 if p2 < 0.5 else -1.0) * g2 + (2.0 * p3 - 1.0) * g3 + f_nz[1] * gn
			x = tanh(x * dsK) * norm
			# paso bajo que se abre con el gas y la velocidad
			var hl: float = x - f_lp[0] - f_lp[1] * 1.4
			f_lp[1] += c_lp * hl
			f_lp[0] += c_lp * f_lp[1]
			var y: float = f_lp[0] * gain
			if g4 > 0.00005:
				p4 = fposmod(p4 + d4, 1.0)
				y += sin(p4 * TAU) * g4 * gain
			if use_fx:
				if sq > 0.0004:
					var h1: float = nz - f_sq[0] - f_sq[1] * 0.09
					f_sq[1] += c_sq * h1
					f_sq[0] += c_sq * f_sq[1]
					var h2: float = nz - f_sq2[0] - f_sq2[1] * 0.07
					f_sq2[1] += c_sq2 * h2
					f_sq2[0] += c_sq2 * f_sq2[1]
					y += (f_sq[1] * 0.09 + f_sq2[1] * 0.07 * 0.56) * sq
				if wind > 0.0004:
					var hw: float = nz - f_wind[0] - f_wind[1] * 2.0
					f_wind[1] += c_w * hw
					f_wind[0] += c_w * f_wind[1]
					y += f_wind[0] * wind
				if rain > 0.0004:
					f_rain += 0.72 * (nz - f_rain)
					y += (nz - f_rain) * rain
				if crowd > 0.0004:
					var hc: float = nz - f_crowd[0] - f_crowd[1] * 1.43
					f_crowd[1] += c_cr * hc
					f_crowd[0] += c_cr * f_crowd[1]
					y += f_crowd[1] * crowd
			if rv > 0.0004:
				pr = fposmod(pr + dr, 1.0)
				f_riv += c_rv * ((2.0 * pr - 1.0) - f_riv)
				y += f_riv * rv
			y = clampf(y * MASTER, -1.0, 1.0)
			buf[i] = Vector2(y, y)
			i += 1
	pb.push_buffer(buf)
