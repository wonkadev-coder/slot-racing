class_name Race
extends Node3D
## Simulación de la carrera, portada 1:1 de la versión web (index.html, «Física», «Estado», «Conducción», «Tráfico»):
## cada coche va por su carril, mantener pulsado acelera, soltar levanta, y si entras en una curva más rápido de lo que
## agarra el coche, derrapas y al final te sales. Neumáticos, gasolina, boxes, clima, DRS/push, sanciones, pinchazos,
## restos, aceite, daños, safety car y radio del ingeniero, con los mismos números que la web.
## TODA la simulación va en unidades de la web (u); solo al colocar los coches se pasa a metros (U = 0,15 m por unidad).
##
## Game.race_cfg (todas opcionales salvo track/cls):
##   mode   "free" | "career" | "test"      track  índice del circuito        cls  índice de categoría (classes.json)
##   kv     multiplicador de punta de la categoría (CATS[cat].kv de la web; 1 por defecto)
##   team   equipo del jugador (opt.car)     laps   vueltas (opt.laps)         dist  ajuste de distancia 0..4 (RD)
##   diff   -1 solo · 0 fácil · 1 normal · 2 difícil (modo libre)              lvl   nivel de rivales de la trayectoria 0..2
##   grid   -1 clasificación · 0.. puesto de salida (modo libre)
##   wx     0 seco · 1 lluvia · 2 al azar (rollWx de la web) · o un Dictionary {p,w0,at,to,t} ya sorteado (strat.wx)
##   rain   (antiguo) true = lluvia fija
##   strat  {stops, plan:[c0,c1,c2], wx} estrategia ya elegida (si falta, se pregunta en la pantalla de estrategia)
##   Q      {sk:[...], t:[puesto de parrilla por di] o null} resultado de la clasificación (Q de la web)
##   skip_quali / skip_strat  true = no enseñar esas pantallas
##   test_multi (3 vueltas), test_ps (usar SV.up), test_ses {best,ref,pb} (sectores de referencia) para mode "test"
##   on_done  escena a la que ir al acabar (trayectoria y tests); el resultado queda en Game.race_cfg.result
##   me {name, perf{kv,kaF,kaS,kc}}, rivals [{di, liv, name, skill, qsk, amp, agg, rival, perf}] y perf (tests): formato de Career.careerRace()
##       y de los tests de career_flow.gd; si vienen, mandan sobre lo que se lee de Game.sv
## En mode "career" lee de Game.sv lo mismo que la web lee de SV: name, liv, up, tu, riv, pts, race, w, sk.

signal finished(order: Array)                 # toca enseñar los resultados (showResults de la web)
signal msg(text: String, dur: float)          # toast
signal evb(kind: String, a: String, b: String, dur: float)   # rótulo de retransmisión
signal sfx(what: String, a: float)            # sonidos: light, go, crash, gun, radio, ask, cheer
signal said(text: String)                     # frase de radio (para la voz)
signal out_banner(why: String)                # cartel de abandono del jugador
signal sector(i: int, t: float, col: String, delta: Variant)   # sector de clasificación terminado
signal sec_reset
signal pos_flash(up: bool)

const U := Track.U
const ACC := 2.2
const REL1 := 300.0             # 1 dedo: retención al soltar
const COAST := 60.0             # gas+freno: inercia
const BRK2 := 480.0             # gas+freno: freno
const DEC := [300.0, 480.0]
const LSP := 19.0
const LT := 0.6                 # lo que dura un cambio de carril a ritmo de carrera (s), medido en distancia
const GRID0 := 14.0
const GRIDSP := 30.0
const LVL := [0.0, 0.03, 0.05]
const DIFF := [[0.74, 0.90], [0.82, 0.985], [0.88, 1.01]]
const PACE := [-0.004, 0.005, 0.012]
const QBST := 0.007
const TWT := 0.06
const PITV := 0.36
const PITT := 2.5
const PE := 150.0               # la maniobra de entrada a boxes empieza estas unidades antes de la boca del carril
const TY := [
	{"n": "Blando", "g": 1.05, "r": 1.7, "col": "#ff5a4f", "d": "El más rápido, pero es el que antes se gasta: al final de la carrera agarra mucho menos."},
	{"n": "Medio", "g": 1.0, "r": 1.0, "col": "#ffd43a", "d": "Equilibrio entre agarre y duración."},
	{"n": "Duro", "g": 0.98, "r": 0.62, "col": "#f2f2f2", "d": "Menos agarre al principio, pero aguanta casi igual toda la carrera."},
	{"n": "Lluvia", "g": 0.84, "r": 0.8, "col": "#4aa3ff", "d": "Solo para pista mojada: en seco agarra poco y se destroza enseguida."}]
const MAPN := ["AHORRO", "NORMAL", "ATAQUE"]
const MAPP := [0.985, 1.0, 1.015]
const MAPA := [0.9, 1.0, 1.1]
const MAPF := [0.82, 1.0, 1.22]
const QNAMES := {"f1": ["Q1", "Q2", "Q3"], "indy": ["Grupo 1", "Fast 12", "Fast 6"], "oval": ["Clasificación"], "one": ["Clasificación"]}
# modelo de cada categoría
const MODELS := {"f1": "f1", "f4": "f4", "indy": "indy", "gt": "gt", "kart": "kart"}

# ---------- categoría y circuito (setClass, buildTrack) ----------
var cls: Dictionary             # KL de la web
var KL: Dictionary
var VMAX := 300.0
var AMAX := 240.0
var FLOOR := 90.0
var CLEN := 38.0
var NCARS := 20
var CARS: Array = []            # equipos de la categoría
var KS := 2                     # pilotos por equipo
var NL := 3
var LAT: Array = [-19.0, 0.0, 19.0]
var TRACK_W := 74.0
var TL := 1.0                   # largo de la línea central (center.len), en unidades web
var n := 0
var dsu := 1.0
var K := PackedFloat64Array()   # curvatura del centro (1/u)
var KA: Array = []              # |curvatura| que ve cada carril
var FWA: Array = []             # peso de curva rápida (fastW) de cada carril
var DRS := PackedByteArray()
var kM := -1.0
var wr0 := -1.0                 # desgaste del circuito (center.wr)
var pit_inf: Dictionary = {}
var CAR_LEN := 5.4              # largo del modelo en pantalla, en metros
const CAR_VIS := 0.78           # tamaño con que se dibuja el coche respecto a la pista (1 = como la web)

# ---------- opciones (opt de la web) ----------
var mode := "free"
var o_ctrl := 0
var o_aid := 1
var o_rails := 0
var o_lvl := 1
var o_diff := 1
var laps := 5                   # opt.laps
var solo := false               # opt.solo
var o_car := 0
var o_grid := 9
var o_track := 0
var RD := 1
var quali := false
var Q = null                    # {sk, t}
var QS = null                   # sesión de clasificación
var TEST = null                 # {multi, ps, ses}
var strat := {"ty": 1, "stops": 1, "plan": [1, 2, 1], "wx": null, "auto": 0}
var WX := {"w": 0.0, "tgt": 0.0, "at": 1e9, "to": 0}
var cfg: Dictionary = {}

# ---------- estado ----------
var track: Track
var cars: Array = []
var me: Car
var phase := "menu"             # menu · lights · race · done
var raceT := 0.0
var lightsT := 0.0
var lightsGo := 4.0
var finishOrder: Array = []
var resultTimer := -1.0
var markS := -1.0               # dónde hay que frenar (ayuda de frenada), -1 = nada
var maxLap := 0
var FLB := -1.0
var lastPos := 0
var OIL: Array = []
var DEB: Array = []
var SC := {"on": false, "mode": "sc", "ph": 0, "s": 0.0, "v": 0.0, "t": 0.0, "n": 0, "vis": false, "lat": 0.0, "dist": 0.0, "dur": 0.0, "pitd": -1.0, "green": 0, "t3": 0.0, "go": 0.0, "end": 0}
var input := {"gas": false, "brk": false, "sp": false}
var auto_me := false            # window.__auto: tu coche conduce solo
var skip := false               # tick.skip: «Ver resultado» tras abandonar
var cheer := 0.0
var rv0: Array = []
var _ff := false
var _qn := 0
var _res_done := false
var hudN := 0
# radio del ingeniero
var RQ: Array = []
var radio_txt := ""
var radio_on := false
var radEnd := 0.0
var RDQ := {"q": null, "done": {}, "rev": null, "note": null, "fake": -1.0, "stuck": 0.0, "k": 0.0, "n": 0}
# pruebas
var force_sc := -1.0
var force_mode := ""
var stats := {"pits": [], "pen": [], "punc": 0, "outs": [], "laps": []}   # laps: tus vueltas [n, tiempo, desgaste, gasolina, compuesto]

# ---------- vista ----------
var fx: Fx
var car_scene: PackedScene
var cine := true
var sun_dir := Vector3(0.4, 0.74, -0.54)
var overcast := false
var light_level := 1.0
var sc_node: Node3D
var sc_bar: Array = []
var _deco: Array = []           # manchas de aceite y restos a la vista
var wet: float:
	get: return float(WX.w)


class Car:
	extends RefCounted
	var liv := 0
	var team: int:
		get: return liv
	var color := Color.RED
	var color2 := Color.BLACK
	var name := ""
	var tag := ""
	var ai := true
	var is_me := false
	var lane := 1
	var lat := 0.0
	var s := 0.0
	var v := 0.0
	var slip := 0.0
	var over := 0.0
	var load := 0.0
	var sliding := false
	var state := "slot"         # slot · off · wait · out · pit
	var started := false
	var laps := 0
	var lapT0 := 0.0
	var last := -1.0            # -1 = sin tiempo (null en la web)
	var best := -1.0
	var pos := Vector2.ZERO     # x, y en metros (fuera de la pista)
	var h := 0.0
	var fv := Vector2.ZERO      # fvx, fvy en metros/s
	var fw := 0.0
	var wait := 0.0
	var offS := 0.0
	var skill := 0.95
	var margin := 0.95
	var react := 0.0
	var al := 300.0
	var thr := 0.0
	var done := false
	var finishT := 0.0
	var deslots := 0
	var di := 0
	var kv := 1.0
	var kaF := 1.0
	var kaS := 1.0
	var kc := 1.0
	var kb := 1.0
	var ty := 1
	var tw := 0.0
	var tg := 1.0
	var map := 1
	var fuel := 1.03
	var fm := 0.0
	var pit := -1
	var stops := 0
	var err := 0.0
	var out := ""               # motivo del abandono ("" = sigue en carrera)
	var wr := 1.0
	var rel := 1.0
	var want := 0
	var wantT := 0.0
	var tgt := -1               # carril de destino pedido por el jugador (-1 = ninguno)
	var chg := 0
	var draft := 0.0
	var hitCd := 0.0
	var ahead: Car = null
	var gapA := 1e9
	# lo que la web va añadiendo sobre la marcha
	var yw := 0.0
	var cp := -1.0              # progreso de la maniobra de carril (-1 = ninguna)
	var e0 := 0.0
	var Dl := 1.0
	var amp := 0.0
	var qsk := 0.0
	var agg := 0.0
	var st: Array = []
	var rival := false
	var plan = null             # {c: compuestos de cada parada, laps: vueltas de parada}
	var p2p := 0.0
	var dT0 := 0.0
	var dA := 0.0
	var dE := 0.0
	var dl := 0.0
	var dOv := 0.0
	var dOn := false
	var inTrain := false
	var scFree := false
	var dWarn := false
	var scv := -1.0             # tope de velocidad con safety car (-1 = sin tope)
	var pen := 0
	var penW: Array = []
	var punc := 0
	var loose := 0.0
	var dmg := 0.0
	var crI := 0.0
	var smk := 0.0
	var bo := 1.0
	var spOn := false
	var spOK := false
	var pw := 1.0
	var pa := 1.0
	var spReq := false
	var drsOK := false
	var drK := 1.0
	var braking := false
	var oil := 1.0
	var oilT := false
	var tf := 1.0
	var w30 := false
	var w10 := false
	var w0 := false
	var tl := 0
	var hits := 0
	var led := 0
	var limT := false
	var pth := 0.0
	var pd := 0.0
	var pph := 0
	var lat0 := 0.0
	var pbx := 0.0
	var pitT := 0.0
	var pitT0 := 0.0
	var fastS := false
	var gunB := false
	var offT := 0.0
	var atkCd := 0.0
	var lift := false
	var dbl := false
	var gh = null               # coche «fantasma» de la clasificación {ph, kv, sk}
	var sec = null              # sectores de la vuelta simulada
	var sq := -1
	var sT0 := 0.0
	var secT: Array = [0.0, 0.0, 0.0]
	var secOld := false
	var qT0 := 0.0
	var eA: Car = null
	var egA := 0.0
	var eB: Car = null
	var egB := 0.0
	var eLast := -1.0
	var tA := 0.0
	var tB := 0.0
	var pA: Car = null
	var pgA := 0.0
	var pB: Car = null
	var pgB := 0.0
	var bx: Array = []
	var spk := 0.0
	var pitlog: Array = []      # [vuelta, compuesto, segundos parado]
	# vista
	var node: Node3D
	var yaw := 0.0
	var wheels: Array = []
	var wheel_r := 0.35
	var wspin := 0.0
	var steer := 0.0
	var off_y := 0.0


static func R() -> float:
	return randf()


# ---------- vueltas de referencia sin escena (para la trayectoria) ----------
var det := false                 # como «Math.random = () => 0.5» de la web: el margen del piloto no varía (solo en el laboratorio)
static var _lab: Race = null     # carrera «de laboratorio»: solo tablas del circuito, sin nodos ni coches a la vista
static var _lab_key := ""
static var _lab_memo := {}


## Vuelta lanzada de un coche de referencia con la misma física que la carrera (simLap de la web con el azar fijo), sin abrir ninguna escena.
## ti circuito, ci categoría (índice de Game.classes), skill habilidad, pf prestaciones {kv, kaF, kaS, kc} ya con el ritmo aplicado.
## how: "" vuelta limpia (claves del circuito, como en la pantalla de trayectoria) · "test" con el desgaste de los tests ·
##      "multi" tres vueltas de test (jornada de pruebas inicial). kv: multiplicador de punta de la categoría.
## Devuelve {t (última vuelta o 400 si no acaba), best (la mejor), sec (sectores de la última o null)}
static func refLap(ti: int, ci: int, skill: float, pf: Dictionary, how := "", kv := 1.0) -> Dictionary:
	var key := "%d:%d:%s" % [ti, ci, str(kv)]
	# la misma vuelta se pide muchas veces (pilotos con la misma ficha, pantallas que se repintan): se recuerda
	var mk := "%s:%s:%d:%.6f:%.6f:%.6f:%.6f:%.6f" % [key, how, int(Game.opt.get("ctrl", 0)), skill, float(pf.get("kv", 1.0)), float(pf.get("kaF", 1.0)), float(pf.get("kaS", 1.0)), float(pf.get("kc", 1.0))]
	if _lab_memo.has(mk):
		return _lab_memo[mk]
	if _lab == null or _lab_key != key or not is_instance_valid(_lab):
		if _lab != null and is_instance_valid(_lab):
			_lab.free()
		_lab = Race.new()
		_lab.setup(Game.line(ti), {"mode": "free", "track": ti, "cls": ci, "diff": -1, "kv": kv, "lab": true})
		_lab_key = key
	var res := _lab.labLap(int(Game.opt.get("ctrl", 0)), skill, pf, how)
	if _lab_memo.size() > 4000:
		_lab_memo.clear()
	_lab_memo[mk] = res
	return res


## una vuelta de referencia con este objeto de laboratorio (ver refLap)
func labLap(ctrl: int, skill: float, pf: Dictionary, how := "") -> Dictionary:
	o_ctrl = ctrl
	mode = "test" if how != "" else "career"
	TEST = {"multi": how == "multi", "ps": false, "ses": null} if how != "" else null
	QS = null
	var c := makeCar(0, "", true)
	c.skill = skill
	c.kv = float(pf.get("kv", 1.0))
	c.kaF = float(pf.get("kaF", 1.0))
	c.kaS = float(pf.get("kaS", 1.0))
	c.kc = float(pf.get("kc", 1.0))
	det = true
	var t := simLap(c, false)
	det = false
	return {"t": t, "best": c.best if c.best >= 0.0 else 400.0, "sec": c.sec}


## Muchas vueltas de referencia de una vez, pensado para lanzarlo en un hilo aparte (jornada de pruebas: 30 pilotos × 3 vueltas)
## sin congelar la pantalla. Usa su propio objeto, no toca nada compartido. jobs: [[etiqueta, skill, pf], …]; devuelve
## [[etiqueta, tiempo], …] (la mejor vuelta si how es "multi"). Mismos tiempos que refLap.
static func refBatch(tr: Track, ti: int, ci: int, kv: float, ctrl: int, how: String, jobs: Array) -> Array:
	var r := Race.new()
	r.setup(tr, {"mode": "free", "track": ti, "cls": ci, "diff": -1, "kv": kv, "lab": true})
	var memo := {}
	var out: Array = []
	for j in jobs:
		var pf: Dictionary = j[2]
		var mk := "%.6f:%.6f:%.6f:%.6f:%.6f" % [float(j[1]), float(pf.get("kv", 1.0)), float(pf.get("kaF", 1.0)), float(pf.get("kaS", 1.0)), float(pf.get("kc", 1.0))]
		if not memo.has(mk):
			var q := r.labLap(ctrl, float(j[1]), pf, how)
			memo[mk] = q.best if how == "multi" else q.t
		out.append([j[0], memo[mk]])
	r.free()
	return out


# ---------- categoría y circuito ----------
## setClass + buildTrack de la web: prestaciones de la categoría y tablas del circuito en unidades web
func setup(t: Track, c: Dictionary) -> void:
	track = t
	cfg = c
	mode = str(c.get("mode", "free"))
	var ci := int(c.get("cls", 0))
	cls = Game.cls(ci)
	KL = cls
	VMAX = float(KL.vmax) * float(c.get("kv", 1.0))
	AMAX = float(KL.amax)
	FLOOR = VMAX * float(KL.fl)
	CLEN = float(KL.clen)
	CARS = Game.team_list(ci)
	KS = int(Game.SPT[KL.id])
	NCARS = CARS.size() * KS
	CAR_LEN = 5.4 * float(KL.clen) / 38.0
	o_ctrl = int(Game.opt.get("ctrl", 0))
	o_aid = int(Game.opt.get("aid", 1))
	o_rails = int(Game.opt.get("rails", 0))
	o_lvl = int(c.get("lvl", Game.opt.get("lvl", 1)))
	var d := int(c.get("diff", 1))
	solo = d < 0
	o_diff = maxi(0, d)
	if mode == "career":
		o_diff = 1
		solo = false
	if mode == "test":
		solo = false
	laps = int(c.get("laps", 5))
	RD = int(c.get("dist", Game.opt.get("dist", 1) if mode == "career" else Game.fr.get("dist", 1)))
	o_car = int(c.get("team", 0))
	o_grid = int(c.get("grid", 9))
	o_track = int(c.get("track", 0))
	Q = c.get("Q", null)
	if mode == "test":
		# también vale el formato de career_flow.gd: test = {multi, ps, tp…}
		var tc = c.get("test", null)
		var td: Dictionary = tc if tc is Dictionary else {}
		TEST = {"multi": bool(c.get("test_multi", td.get("multi", 0))), "ps": bool(c.get("test_ps", td.get("ps", 0) or td.get("tp", 0))), "ses": c.get("test_ses", td.get("ses", null))}
	# circuito
	NL = t.nl
	LAT = [-9.5, 9.5] if NL == 2 else ([-19.0, 0.0, 19.0] if NL == 3 else [-28.5, -9.5, 9.5, 28.5])
	TRACK_W = 56.0 if NL == 2 else (74.0 if NL == 3 else 92.0)
	n = t.n
	TL = t.len_u
	dsu = TL / n
	K.resize(n)
	for i in n:
		K[i] = t.k_u[i]
	KA.clear()
	FWA.clear()
	for l in NL:
		var a := PackedFloat64Array()
		var w := PackedFloat64Array()
		a.resize(n)
		w.resize(n)
		for i in n:
			var k: float = absf(K[i] / (1.0 - K[i] * LAT[l] * 0.5))
			a[i] = k
			w[i] = fastW(k)
		KA.append(a)
		FWA.append(w)
	# zonas de DRS y de botón de potencia: las dos rectas más largas, dejando fuera su primer tramo
	DRS.resize(n)
	DRS.fill(0)
	var rr: Array = []
	for i in n:
		if t.zone[i] == 1 and t.zone[(i - 1 + n) % n] == 0:
			var l := 0
			while t.zone[(i + l) % n] == 1 and l < n:
				l += 1
			rr.append([i, l])
	rr.sort_custom(func(a, b): return a[1] > b[1])
	for q in mini(2, rr.size()):
		var i0: int = rr[q][0]
		var l: int = rr[q][1]
		if l >= 250:
			for j in range(int(floor(l * 0.12)), l):
				DRS[(i0 + j) % n] = 1
	kM = -1.0
	wr0 = -1.0
	pit_inf = {}
	if not c.get("lab", false):
		cine = cine and not sprite_meta(MODELS[cls.id]).is_empty()
		if not cine:
			car_scene = load(model_path(cls.id))
	# estrategia y clima
	if c.has("strat") and c.strat is Dictionary:
		strat = c.strat
	var wx = c.get("wx", null)
	if wx is Dictionary:
		strat.wx = wx
	elif c.get("rain", false) or (wx != null and int(wx) == 1):
		strat.wx = {"p": 0.9, "w0": 1, "at": 9.0, "to": 0, "t": 20}
		strat.plan = [3, 1, 1]
	elif wx != null and int(wx) == 0:
		strat.wx = {"p": 0.0, "w0": 0, "at": 9.0, "to": 1, "t": 30}
	if not solo and sc_node == null:
		_make_sc()


func _make_car_node(c: Car) -> Node3D:
	if cine:
		var sp := build_sprite(MODELS[cls.id], c.color, c.color2, CAR_LEN * CAR_VIS)
		var lp := "res://assets/decoraciones/%s-%d.png" % [cls.id, c.liv]
		if ResourceLoader.exists(lp):
			set_livery(sp, load(lp))
		return sp
	var nd := build_car(car_scene, c.color, c.color2, CAR_LEN * CAR_VIS)
	c.wheels = nd.get_meta("wheels", [])
	c.wheel_r = nd.get_meta("wheel_r", 0.35)
	return nd


static func model_path(id: String) -> String:
	var path := "res://assets/%s.glb" % id
	return path if ResourceLoader.exists(path) else "res://assets/%s.glb" % MODELS[id]


static var _spr_sh: Shader
static var _spr_meta := {}


static func sprite_meta(id: String) -> Dictionary:
	if not _spr_meta.has(id):
		var f := FileAccess.open("res://assets/cine/%s.json" % id, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_spr_meta[id] = d if d is Dictionary else {}
	return _spr_meta[id]


## coche como imagen calculada de antemano con calidad de cine (Blender Cycles), vista desde arriba:
## una imagen por cada rumbo del sol respecto al coche, con su sombra, y la pintura teñida con los colores del equipo
static func build_sprite(id: String, col: Color, col2: Color, car_len: float) -> Node3D:
	if not _spr_sh:
		_spr_sh = Shader.new()
		_spr_sh.code = """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D ta : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tb : source_color, hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform float ang = 0.0;        // rumbo del sol visto desde el coche, en vueltas
uniform float n = 32.0;
uniform vec2 grid = vec2(6.0, 6.0);
uniform float gain = 5.0;
uniform float cover = 0.0;      // cielo cubierto (lluvia): la imagen sin sol
uniform float level = 1.0;
uniform sampler2D liv : source_color, filter_linear_mipmap, repeat_disable;   // decoración del equipo vista desde arriba
uniform float use_liv = 0.0;
uniform vec4 lrect = vec4(0.0,0.0,1.0,1.0);   // de la imagen del coche a la imagen de la decoración
vec2 fuv(float i, vec2 uv){ return (vec2(mod(i,grid.x), floor(i/grid.x)) + uv) / grid; }
void fragment(){
  float f=fract(ang)*n;
  float i0=floor(f), k=f-i0;
  float i1=mod(i0+1.0,n);
  if(cover>0.5){ i0=n; i1=n; }
  vec2 u0=fuv(i0,UV), u1=fuv(i1,UV);
  vec4 a=mix(texture(ta,u0),texture(ta,u1),k);
  vec3 b=mix(texture(tb,u0).rgb,texture(tb,u1).rgb,k);
  vec3 lt=mix(vec3(1.0,0.96,0.9),vec3(0.92,0.96,1.0),cover);
  // la pintura real refleja menos luz que el color puro del equipo: así no se quema ni se lava con el sol
  vec3 paint=c1.rgb*b.r+c2.rgb*b.g;
  if(use_liv>0.5) paint=texture(liv,lrect.xy+UV*lrect.zw).rgb*(b.r+b.g);
  ALBEDO=min((a.rgb+paint*lt*0.68)*gain*level,vec3(4.5));
  ALPHA=a.a;
}"""
	var md := sprite_meta(id)
	var root := Node3D.new()
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(float(md.fw), float(md.fh)) * car_len
	q.mesh = pm
	q.position = Vector3(float(md.get("cx", 0.0)) * car_len, 0.2, float(md.get("cz", 0.0)) * car_len)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = _spr_sh
	m.set_shader_parameter("ta", load("res://assets/cine/%s_a.png" % id))
	if md.get("paint", false):
		m.set_shader_parameter("tb", load("res://assets/cine/%s_b.png" % id))
	m.set_shader_parameter("c1", col)
	m.set_shader_parameter("c2", col2)
	m.set_shader_parameter("n", float(md.n))
	m.set_shader_parameter("grid", Vector2(float(md.cols), float(md.rows)))
	m.set_shader_parameter("gain", float(md.gain))
	q.material_override = m
	root.add_child(q)
	root.set_meta("mat", m)
	root.set_meta("md", md)
	root.set_meta("h", float(md.get("h", 0.25)) * car_len)
	return root


## decoración del equipo (la misma imagen que usa la web, vista desde arriba: 40 × 20 unidades con el coche de 37 de largo)
static func set_livery(n: Node3D, tex: Texture2D) -> void:
	var m: ShaderMaterial = n.get_meta("mat", null)
	if m == null or tex == null:
		return
	var md: Dictionary = n.get_meta("md")
	var k := float(md.get("L", 1.903)) * 18.5      # unidades de la decoración por largo de coche
	var cx := float(md.get("cx", 0.0)) * k
	var cz := float(md.get("cz", 0.0)) * k
	var w := float(md.fw) * k
	var h := float(md.fh) * k
	m.set_shader_parameter("liv", tex)
	m.set_shader_parameter("use_liv", 1.0)
	m.set_shader_parameter("lrect", Vector4((cx - w * 0.5 + 20.0) / 40.0, (cz - h * 0.5 + 10.0) / 20.0, w / 40.0, h / 20.0))


## el rumbo del sol visto desde el coche elige la imagen que toca
func _sprite_light(n: Node3D) -> void:
	var m: ShaderMaterial = n.get_meta("mat", null)
	if m == null:
		return
	var l := n.global_transform.basis.inverse() * sun_dir
	m.set_shader_parameter("ang", atan2(-l.z, l.x) / TAU)
	m.set_shader_parameter("cover", 1.0 if overcast else 0.0)
	m.set_shader_parameter("level", light_level)


## coche con la decoración del equipo (también lo usa el menú)
static func build_car(scene: PackedScene, col: Color, col2: Color, car_len: float) -> Node3D:
	var root := Node3D.new()
	var model: Node3D = scene.instantiate()
	# el modelo va con el morro hacia -X: se escala al largo de la categoría y se apoya en el suelo
	var box := _aabb(model, Transform3D.IDENTITY)
	var sc := car_len / maxf(0.1, box.size.x)
	model.scale = Vector3(sc, sc, sc)
	model.position.y = -box.position.y * sc
	root.add_child(model)
	# ruedas sueltas (rueda_di, rueda_dd, rueda_ti, rueda_td) para que giren
	var wl: Array = []
	var wr := 0.35
	for w in model.find_children("rueda_*", "", true, false):
		var wn := w as Node3D
		wl.append([wn, wn.position, wn.position.x < 0.0])
		if wn is MeshInstance3D:
			wr = (wn as MeshInstance3D).mesh.get_aabb().size.y * 0.5 * sc
	root.set_meta("wheels", wl)
	root.set_meta("wheel_r", wr)
	# sombra de contacto bajo el coche: lo «pega» al asfalto aunque la sombra del sol caiga hacia otro lado
	var blob := MeshInstance3D.new()
	var bq := PlaneMesh.new()
	bq.size = Vector2(car_len * 1.12, box.size.z * sc * 1.25)
	blob.mesh = bq
	blob.position.y = 0.02
	blob.material_override = _contact_mat()
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(blob)
	# decoración por zonas del propio modelo (coordenadas del modelo: X largo con el morro en -X, Y alto, Z ancho)
	var body := ShaderMaterial.new()
	body.shader = _livery_shader()
	body.set_shader_parameter("c1", col)
	body.set_shader_parameter("c2", col2)
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color(0.05, 0.055, 0.06)
	carbon.roughness = 0.45
	carbon.metallic = 0.2
	var tyre := StandardMaterial3D.new()
	tyre.albedo_color = Color(0.035, 0.035, 0.038)
	tyre.roughness = 0.78
	var rim := StandardMaterial3D.new()
	rim.albedo_color = col2.lerp(Color(0.12, 0.12, 0.13), 0.4)
	rim.metallic = 0.8
	rim.roughness = 0.3
	var mats := {"body": body, "carbon": carbon, "tyre": tyre, "rim": rim}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for si in m.mesh.get_surface_count():
			var orig := m.mesh.surface_get_material(si)
			var key := orig.resource_name if orig else "body"
			if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture:
				# modelo con sus propias texturas: la pintura blanca toma los colores del equipo
				m.set_surface_override_material(si, _textured(orig, col, col2, key != "carroceria"))
			elif mats.has(key) or orig == null:
				m.set_surface_override_material(si, mats.get(key, body))
	return root


static var _contact: ShaderMaterial


static func _contact_mat() -> ShaderMaterial:
	if not _contact:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_back, fog_disabled;
void fragment(){
  vec2 d=abs(UV-0.5)*2.0;
  float m=(1.0-smoothstep(0.45,0.95,d.x))*(1.0-smoothstep(0.25,0.95,d.y));
  ALBEDO=vec3(1.0-0.62*m);
}"""
		_contact = ShaderMaterial.new()
		_contact.shader = sh
	return _contact


static var _tex_sh: Shader


## material de un modelo texturizado (color, metal/rugosidad y relieve originales) con la decoración del equipo
static func _textured(src: StandardMaterial3D, col: Color, col2: Color, wheel: bool) -> ShaderMaterial:
	if not _tex_sh:
		_tex_sh = Shader.new()
		_tex_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_nrm = false;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform float paint = 1.0;
varying vec3 lp;
void vertex(){ lp=VERTEX; }
void fragment(){
  vec3 t=texture(alb,UV).rgb;
  vec4 o=texture(orm,UV);
  float l=dot(t,vec3(0.2126,0.7152,0.0722));
  float sat=max(t.r,max(t.g,t.b))-min(t.r,min(t.g,t.b));
  // zonas blancas o gris claro sin color: es la pintura que cambia con el equipo
  float pm=paint*smoothstep(0.22,0.5,l)*(1.0-smoothstep(0.06,0.16,sat));
  float stripe=step(abs(lp.z),0.035)*step(lp.x,0.7)*step(0.0,lp.y);
  float wing=clamp(step(lp.x,-0.82)+step(0.82,lp.x),0.0,1.0);
  vec3 tc=mix(c1.rgb,c2.rgb,max(stripe,wing*0.85));
  vec3 painted=tc*clamp(l/0.75,0.35,1.15);
  ALBEDO=mix(t,painted,pm);
  float rough=o.g, metal=o.b;
  ROUGHNESS=mix(rough,0.28,pm);
  METALLIC=mix(metal,0.45,pm);
  CLEARCOAT=pm;
  CLEARCOAT_ROUGHNESS=0.05;
  if(has_nrm) NORMAL_MAP=texture(nrm,UV).rgb;
}"""
	var m := ShaderMaterial.new()
	m.shader = _tex_sh
	m.set_shader_parameter("alb", src.albedo_texture)
	var orm_t: Texture2D = src.roughness_texture if src.roughness_texture else src.metallic_texture
	if orm_t:
		m.set_shader_parameter("orm", orm_t)
	if src.normal_enabled and src.normal_texture:
		m.set_shader_parameter("nrm", src.normal_texture)
		m.set_shader_parameter("has_nrm", true)
	m.set_shader_parameter("c1", col)
	m.set_shader_parameter("c2", col2)
	m.set_shader_parameter("paint", 0.0 if wheel else 1.0)
	return m


static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t: Transform3D = xf * ((n as Node3D).transform if n is Node3D else Transform3D.IDENTITY)
	if n is MeshInstance3D:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for ch in n.get_children():
		var b := _aabb(ch, t)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


static var _liv: Shader


static func _livery_shader() -> Shader:
	if _liv:
		return _liv
	_liv = Shader.new()
	_liv.code = """
shader_type spatial;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void vertex(){ lp=VERTEX; ln=NORMAL; }
void fragment(){
  float h=lp.y, x=lp.x, w=abs(lp.z);
  vec3 col=c1.rgb;
  float carbon=step(h,-0.118);
  float wing=clamp(step(x,-0.80)+step(0.80,x),0.0,1.0);
  float stripe=step(w,0.032)*step(-0.06,h)*step(x,0.75);
  float pod=step(0.13,w)*step(0.05,x)*step(x,0.42)*step(-0.105,h)*step(h,-0.02);
  col=mix(col,c2.rgb,max(stripe,pod));
  col=mix(col,mix(c2.rgb,vec3(0.05),0.35),wing);
  // fibra de carbono: tejido en sarga visto según la cara (proyección triplanar sencilla)
  vec3 an=abs(ln);
  vec2 q=an.y>0.6?lp.xz:(an.x>an.z?lp.yz:lp.xy);
  vec2 g=floor(q*260.0);
  float tw=mod(g.x+g.y,4.0)<2.0?1.0:0.0;
  vec3 cf=vec3(0.03,0.032,0.036)*(0.75+0.5*tw);
  col=mix(col,cf,carbon);
  // pintura metalizada: destellos finos y barniz
  float fl=h21(floor(lp.xz*900.0)+floor(lp.y*900.0));
  ALBEDO=col*(1.0+(fl-0.5)*0.06*(1.0-carbon));
  METALLIC=mix(0.55,0.25,carbon);
  ROUGHNESS=mix(0.32+0.1*fl,0.38+0.12*tw,carbon);
  CLEARCOAT=1.0;
  CLEARCOAT_ROUGHNESS=mix(0.04,0.15,carbon);
  ANISOTROPY=carbon*0.4;
}"""
	return _liv


# ---------- consultas del trazado (en unidades web) ----------
func idxAt(s: float) -> int:
	return track.idx_u(s)


# curvatura que ve un coche desplazado lat del centro (lat>0: lado derecho)
func kAt(s: float, lat: float) -> float:
	var k: float = K[idxAt(s)]
	return k / (1.0 - k * lat * 0.5)


# Agarre del coche según la curva: la aerodinámica (kaF) cuenta en las rápidas y el chasis (kaS) en las lentas.
func fastW(k: float) -> float:
	return clampf((sqrt(AMAX / (k + 1e-9)) / VMAX - 0.55) / 0.35, 0.0, 1.0)


func grip(c: Car, k: float) -> float:
	var w := fastW(k)
	return (1.0 + (c.kaF - 1.0) * w + (c.kaS - 1.0) * (1.0 - w)) * (1.0 + float(KL.aero) * w) * c.tg


func vlimAt(s: float, lat: float, m: float, c: Car) -> float:
	var k := absf(kAt(s, lat))
	return minf(VMAX * (c.kv if c else 1.0), sqrt(AMAX * (grip(c, k) if c else 1.0) * (oilF(s, lat) if OIL.size() > 0 else 1.0) * m / (k + 1e-6)))


var look_sl := INF               # distancia a la que hay que empezar a frenar (salida de look)
var look_dB := 0.0


## mirada hacia delante: velocidad que admite lo que viene (al) y dónde empieza la frenada (look_sl)
func look(c: Car, dec: float, m: float) -> float:
	var lat: float = LAT[c.lane]
	dec *= c.kb * float(KL.brk)
	var vmx := VMAX * c.kv
	var al := vmx
	var sl := INF
	var dB := 0.0
	var ka: PackedFloat64Array = KA[c.lane]
	var fw: PackedFloat64Array = FWA[c.lane]
	var aero := float(KL.aero)
	var gf := c.kaF - 1.0
	var gs := c.kaS - 1.0
	var am := AMAX * c.tg * m
	var s0 := fposmod(c.s, TL)
	var v2 := c.v * c.v
	var oil := OIL.size() > 0
	var d := 0.0
	while d <= 600.0:
		var i := track.idx_u(s0 + d)
		var w := fw[i]
		var g := (1.0 + gf * w + gs * (1.0 - w)) * (1.0 + aero * w)
		if oil:
			g *= oilF(c.s + d, lat)
		var vl := minf(vmx, sqrt(am * g / (ka[i] + 1e-6)))
		var a := sqrt(vl * vl + 2.0 * dec * d)
		if a < al:
			al = a
		if vl < c.v:
			var x := d - (v2 - vl * vl) / (2.0 * dec)
			if x < sl:
				sl = x
				dB = d
		d += 8.0
	look_sl = sl
	look_dB = dB
	return al


func wrapS(d: float) -> float:
	d = fposmod(d, TL)
	return d - TL if d > TL * 0.5 else d


func gridLane(k: int) -> int:
	if NL == 2:
		return k % 2
	return 2 if k % 2 == 1 else (0 if NL == 3 else 1)


func estLap() -> float:
	return TL / (VMAX * 0.86)


# ---------- coches ----------
static func SKF(v: float) -> float:
	return 0.84 + (v - 60.0) * 0.0045


func makeCar(liv: int, nm: String, ai: bool) -> Car:
	var c := Car.new()
	c.liv = liv
	c.color = Color(CARS[liv].col)
	c.color2 = Color(CARS[liv].c2)
	c.name = nm
	c.tag = nm.substr(0, 3).to_upper()
	c.ai = ai
	c.al = VMAX
	c.wr = 0.8 + ((liv * 7 + 3) % 10) * 0.05
	c.rel = 0.6 + ((liv * 3 + 1) % 10) * 0.11
	return c


func newMargin(c: Car) -> void:
	c.margin = c.skill + ((0.5 if det else randf()) - 0.5) * 2.0 * (c.amp if c.amp != 0.0 else 0.015)


static func baseUp(t: Dictionary) -> Dictionary:
	if t.has("car") and t.car is Array:
		return {"m": t.car[0], "a": t.car[1], "c": t.car[2], "t": t.car[3]}
	return {"m": 0, "a": 0, "c": 0, "t": 0}


static func perfOf(u) -> Dictionary:
	if not (u is Dictionary):
		u = {}
	return {"kv": 1.0 + 0.0032 * float(u.get("m", 0)), "kaF": 1.0 + 0.05 * float(u.get("a", 0)), "kaS": 1.0 + 0.05 * float(u.get("c", 0)), "kc": 1.0 + 0.13 * float(u.get("t", 0))}


func _apply_perf(c: Car, p: Dictionary) -> void:
	c.kv = p.kv
	c.kaF = p.kaF
	c.kaS = p.kaS
	c.kc = p.kc


## Ritmo de un rival: su habilidad y el nivel de dificultad se traducen en agarre, tracción y punta
func pace(c: Car) -> Car:
	var q: float = ((c.skill + (c.qsk if c.qsk != 0.0 else c.skill)) / 2.0 - 0.95) * 0.1 + ([-0.01, 0.003, 0.012][o_diff] if mode == "free" else PACE[o_lvl])
	c.kaF *= 1.0 + 5.0 * q
	c.kaS *= 1.0 + 5.0 * q
	c.kc *= 1.0 + 5.0 * q
	c.kv *= 1.0 + 0.6 * q
	return c


func _sv() -> Dictionary:
	return Game.sv if Game.sv is Dictionary else {}


## mundo en uso: el de la partida en la trayectoria, el fijo en modo libre
func worldNow() -> Array:
	var key: String = Game.CATKEY[KL.id]
	if mode == "career" and _sv().has("w"):
		return _sv().w.get(key, [])
	return Game.drivers.get(key, [])


func _team_ups(tm: int) -> Dictionary:
	var sv := _sv()
	if tm == int(sv.get("liv", -1)):
		return sv.get("up", {})
	var tu = cfg.get("team_ups", sv.get("tu", null))
	if tu is Array and tu.size() == CARS.size() and tu[tm] is Dictionary:
		return tu[tm]
	return baseUp(CARS[tm])


## rival i (0..N-2): equipo, piloto y habilidad
func makeRival(i: int) -> Car:
	var liv: Array = [o_car]
	for j in CARS.size():
		if j != o_car:
			liv.append(j)
	var tm: int = liv[int((i + 1) / KS)]
	var W := worldNow()
	var wi := tm * KS + (i + 1) % KS
	var wd = W[wi] if wi < W.size() else null
	var drv: Array = CARS[tm].get("drv", [])
	var nm: String = str(wd[0]) if wd is Array else (str(drv[(i + 1) % KS]) if (i + 1) % KS < drv.size() else "Piloto")
	# configuración de Career.careerRace(): la lista rivals ya trae equipo, nombre, habilidad y prestaciones (con el ritmo aplicado)
	var rl = cfg.get("rivals")
	if rl is Array and i < rl.size() and rl[i] is Dictionary:
		var d: Dictionary = rl[i]
		var cr := makeCar(int(d.get("liv", tm)), str(d.get("name", nm)), true)
		cr.di = i + 1
		cr.skill = float(d.get("skill", 0.95))
		cr.qsk = float(d.get("qsk", 0.0))
		cr.amp = float(d.get("amp", 0.0))
		cr.agg = float(d.get("agg", 0.0))
		cr.rival = bool(d.get("rival", false))
		if d.get("d") is Array and d.d.size() >= 6:
			cr.st = d.d.slice(1, 6)
		if d.get("perf") is Dictionary:
			_apply_perf(cr, d.perf)
			return cr
		_apply_perf(cr, perfOf(d.get("up", {})))
		return pace(cr)
	var c := makeCar(tm, nm, true)
	var r: Array = DIFF[o_diff]
	c.di = i + 1
	var sv := _sv()
	if mode == "career" and sv.get("sk") is Array and i < sv.sk.size():
		c.skill = float(sv.sk[i])
	elif Q != null and Q.get("sk") is Array and i < Q.sk.size():
		c.skill = float(Q.sk[i])
	else:
		c.skill = r[0] + (r[1] - r[0]) * randf()
	# ficha del piloto [edad, ritmo, qualy, regularidad, adelantamiento]
	if wd is Array and wd.size() >= 6:
		var st: Array = wd.slice(1, 6)
		var add: float = LVL[o_lvl] if mode == "career" else [-0.04, 0.0, 0.03][o_diff]
		c.st = st
		c.skill = minf(1.005, SKF(float(st[1])) + add)
		c.qsk = minf(1.005, SKF(float(st[2])) + add)
		c.amp = 0.012 + (90.0 - float(st[3])) * 0.0013
		c.agg = clampf(0.01 + (float(st[4]) - 60.0) * 0.006, 0.01, 0.2)
	if mode == "career" and sv.get("riv") is Dictionary and float(sv.riv.get(c.name, 0)) >= 3.0:
		c.rival = true
		c.agg = minf(0.35, (c.agg if c.agg != 0.0 else 0.05) * 2.5)
	if mode == "career":
		_apply_perf(c, perfOf(_team_ups(tm)))
	else:
		_apply_perf(c, perfOf(baseUp(CARS[tm])))
	return pace(c)


# vuelta lanzada: la clasificación sale de dentro de la última curva, para cruzar la meta ya en velocidad
func qStart() -> float:
	var d := 0
	while d < n / 2 and absf(K[n - 1 - d]) < 1.0 / 400.0:
		d += 1
	return clampf(d * 2.0 + 110.0, 350.0, 3000.0)


var _mute := false


## vuelta de clasificación de un rival: se simula su vuelta en solitario con la misma física que la carrera
func simLap(c: Car, qb := false) -> float:
	if qb:
		c.kaF *= 1.0 + 5.0 * QBST
		c.kaS *= 1.0 + 5.0 * QBST
		c.kc *= 1.0 + 5.0 * QBST
		c.kv *= 1.0 + 0.6 * QBST
	var keep := [cars, phase, raceT, finishOrder, resultTimer, quali]
	cars = [c]
	phase = "race"
	raceT = 0.0
	finishOrder = []
	quali = true
	_mute = true
	c.react = 0.1
	if c.qsk != 0.0:
		c.skill = c.qsk
		c.amp *= 0.5
	newMargin(c)
	c.lane = gridLane(0)
	c.lat = LAT[c.lane]
	c.yw = 0.0
	c.cp = -1.0
	c.s = TL - qStart()
	var dec: float = (REL1 if o_ctrl == 0 else BRK2) * 0.85
	var dt := 1.0 / 60.0
	var sk := -1
	var ts := 0.0
	var sec: Array = []
	var q := 0
	while q < 60 * 400 and not c.done:
		raceT += dt
		if c.state == "slot":
			c.al = look(c, dec, c.margin)
		for i in 3:
			stepCar(c, dt / 3.0)
		if c.started and not c.done:
			if sk < 0:
				sk = 0
				ts = c.lapT0
			var k := mini(2, int(c.s / TL * 3.0))
			if k > sk:
				sec.append(raceT - ts)
				ts = raceT
				sk = k
		q += 1
	var t := c.last if c.done else 400.0
	c.sec = [sec[0], sec[1], t - sec[0] - sec[1]] if c.done and sec.size() == 2 else null
	cars = keep[0]
	phase = keep[1]
	raceT = keep[2]
	finishOrder = keep[3]
	resultTimer = keep[4]
	quali = keep[5]
	_mute = false
	return t


func toast(m: String, d := 1.4) -> void:
	if not _mute:
		msg.emit(m, d)


func _evb(k: String, a: String, b: String, d := 3.2) -> void:
	if not _mute:
		evb.emit(k, a, b, d)


func _free_cars() -> void:
	for c: Car in cars:
		if c.node != null:
			c.node.queue_free()
			c.node = null
	cars = []
	for o in OIL + DEB:
		if o.get("node") != null:
			o.node.queue_free()
	OIL.clear()
	DEB.clear()


func _add_node(c: Car) -> void:
	c.node = _make_car_node(c)
	add_child(c.node)


## prepara la parrilla (startRace de la web). q = true: vuelta de clasificación (tú solo)
func startRace(q := false) -> void:
	_free_cars()
	quali = q
	skip = false
	_res_done = false
	var car := mode == "career"
	var sv := _sv()
	rv0 = []
	if car and sv.get("riv") is Dictionary:
		var e: Array = []
		for k in sv.riv:
			if float(sv.riv[k]) >= 3.0:
				e.append([k, float(sv.riv[k])])
		e.sort_custom(func(a, b): return a[1] > b[1])
		for x in e.slice(0, 2):
			rv0.append(x[0])
	var ai: Array = []
	me = makeCar(o_car, str(sv.get("name", "Tú")) if car else "Tú", false)
	me.is_me = true
	me.tag = str(sv.get("name", "Tú")).substr(0, 3).to_upper() if car else "TÚ"
	var cme = cfg.get("me")
	if cme is Dictionary and cme.has("name"):
		me.name = str(cme.name)
		me.tag = me.name.substr(0, 3).to_upper()
	if cme is Dictionary and cme.get("perf") is Dictionary:
		_apply_perf(me, cme.perf)
	elif cfg.get("perf") is Dictionary:
		_apply_perf(me, cfg.perf)
	elif car or (mode == "test" and TEST != null and TEST.ps):
		_apply_perf(me, perfOf(sv.get("up", {})))
	else:
		_apply_perf(me, perfOf(baseUp(CARS[o_car])))
	if not (solo or quali):
		for i in NCARS - 1:
			var c := makeRival(i)
			var x := randf()
			c.ty = 0 if x < 0.3 else (1 if x < 0.75 else 2)
			c.react = 0.08 + randf() * 0.3
			newMargin(c)
			ai.append(c)
	# parrilla: en modo libre, los rápidos delante y tú en el puesto elegido; en la trayectoria, por orden del campeonato
	var slot := o_grid
	if Q != null and Q.get("t") is Array:
		var all: Array = [me] + ai
		var qt: Array = Q.t
		all.sort_custom(func(a: Car, b: Car): return float(qt[a.di]) < float(qt[b.di]))
		slot = all.find(me)
		ai = all.filter(func(c: Car): return c != me)
	elif car and int(sv.get("race", 0)) > 0:
		var pts: Array = sv.get("pts", [])
		var pt := func(c: Car) -> float: return float(pts[c.di]) if c.di < pts.size() else 0.0
		ai.sort_custom(func(a: Car, b: Car):
			var pa: float = pt.call(a)
			var pb: float = pt.call(b)
			return pa > pb if pa != pb else a.skill > b.skill)
		var p0: float = float(pts[0]) if pts.size() > 0 else 0.0
		slot = ai.filter(func(c: Car): return pt.call(c) > p0).size()
	else:
		ai.sort_custom(func(a: Car, b: Car): return a.skill > b.skill)
		if car:
			slot = 9
	var g: Array = ai.duplicate()
	g.insert(clampi(slot, 0, g.size()), me)
	for k in g.size():
		var c: Car = g[k]
		c.lane = gridLane(k)
		c.lat = LAT[c.lane]
		c.yw = 0.0
		c.cp = -1.0
		c.s = TL - (qStart() if quali else GRID0 + k * GRIDSP)
	# clima y neumáticos de salida
	var x = strat.get("wx") if (not quali and not solo and strat.get("wx") is Dictionary) else {"w0": 0, "at": 9.0, "to": 0}
	WX.w = float(x.w0)
	WX.tgt = float(x.w0)
	WX.to = int(x.to)
	WX.at = float(x.at) * laps * estLap() if float(x.at) < 1.0 else 1e9
	if WX.w > 0.5:
		for c: Car in ai:
			c.ty = 3
	elif not quali and not solo:
		# en seco y con desgaste: cada rival sale con el compuesto más blando que le aguanta toda la carrera; si ninguno llega, se reparten
		for c: Car in ai:
			var one := -1
			for i in 3:
				if laps / (float(TY[i].r) * trackWear() * wearK() * c.wr * 0.8) * 0.95 >= laps:
					one = i
					break
			var r := randf()
			c.ty = one if one >= 0 else (0 if r < 0.3 else (1 if r < 0.85 else 2))
	me.ty = int(strat.plan[0])
	me.plan = null if (solo or quali) else {"c": strat.plan.slice(1, int(strat.stops) + 1), "laps": planLaps()}
	cars = [me] + ai
	input.gas = false
	input.brk = false
	input.sp = false
	for c: Car in cars:
		c.p2p = maxf(10.0, laps * 6.0)
		_add_node(c)
	maxLap = 0
	stats.laps = []
	sec_reset.emit()
	decReset()
	SC.on = false
	SC.vis = false
	SC.n = 0
	finishOrder = []
	raceT = 0.0
	lightsT = 0.0
	lightsGo = 3.4 + randf() * 1.2
	resultTimer = -1.0
	markS = -1.0
	FLB = -1.0
	lastPos = 0
	cheer = 0.0
	RQ.clear()
	radio_on = false
	radEnd = 0.0
	phase = "grid"
	_place_all(0.0)


## arranca el semáforo
func start() -> void:
	phase = "lights"
	lightsT = 0.0


func lights_on() -> int:
	if phase != "lights":
		return 0
	return mini(5, int(lightsT / 0.68))


# ---------- neumáticos, clima y estrategia ----------
# temperatura de pista: se sortea con el clima, baja cuando la pista se moja y cambia el desgaste
func trackT() -> int:
	var x = strat.get("wx")
	var t: float = float(x.get("t", 30)) if x is Dictionary else 30.0
	if t == 0.0:
		t = 30.0
	return int(round(t - (t - 17.0) * 0.6 * minf(1.0, WX.w)))


func tempK() -> float:
	return 1.0 if (quali or solo) else 1.0 + (trackT() - 32) * 0.008


## sorteo del clima antes de la carrera (y plan por defecto)
func rollWx() -> void:
	strat.auto = 0
	strat.stops = 0 if RD < 2 else 1
	var pr: float = [0.0, 0.0, 0.1, 0.1, 0.3, 0.3, 0.6, 0.9][int(randf() * 8.0) % 8]
	var w0 := 1 if randf() < pr * 0.6 else 0
	var chg := randf() < 0.4 if w0 == 1 else randf() < pr
	strat.wx = {"p": pr, "w0": w0, "at": 0.2 + randf() * 0.5 if chg else 9.0, "to": 0 if w0 == 1 else 1,
		"t": int(round(18.0 + randf() * 12.0 if pr >= 0.6 else 22.0 + randf() * 24.0))}
	strat.plan = [3, 1, 1] if w0 == 1 else [1, 2, 1]


# desgaste que provoca el circuito (según cuánta curva tiene)
func trackWear() -> float:
	if wr0 < 0.0:
		var q := 0
		for i in n:
			if absf(K[i]) > 1.0 / 260.0:
				q += 1
		var f := float(q) / n
		wr0 = clampf(0.35 + (f - 0.24) * 6.0, 0.4, 1.1) if KL.id == "kart" else clampf(0.3 + f * 5.5, 0.3, 1.45)
	return wr0 * tempK()


static func lvl(v: float) -> String:
	return "alto" if v > 1.05 else ("bajo" if v < 0.65 else "medio")


func wearK() -> float:
	return 1.0 if RD < 2 else 2.9


func tyLife(i: int) -> float:
	return laps / (float(TY[i].r) * trackWear() * wearK() * (0.8 + ((o_car * 7 + 3) % 10) * 0.05) * 0.8)


func bestTy(c: Car) -> int:
	var L := laps - c.laps - 1
	for i in 3:
		if tyLife(i) * 0.92 >= L + 1:
			return i
	return 2


func planLaps() -> Array:
	var np := int(strat.stops) + 1
	var lv: Array = []
	var tot := 0.0
	for k in np:
		lv.append(tyLife(int(strat.plan[k])))
		tot += lv[k]
	var out: Array = []
	var cum := 0.0
	for k in np - 1:
		cum += lv[k] / tot * laps
		out.append(maxi(k + 1, mini(laps - (np - 1 - k), int(round(cum)))))
	return out


## plan por defecto según lo que dura cada compuesto en este circuito con tu coche
func autoPlan() -> void:
	var wx = strat.get("wx")
	var L := float(laps)
	if wx is Dictionary and int(wx.get("w0", 0)) == 1:
		return
	var l: Array = [tyLife(0), tyLife(1), tyLife(2)]
	var one := -1
	for i in 3:
		if l[i] * 0.95 >= L:
			one = i
			break
	if one >= 0 or RD < 2:
		strat.stops = 0
		strat.plan = [one if one >= 0 else 2, 2, 1]
	elif l[1] + l[2] >= L * 1.03:
		strat.stops = 1
		strat.plan = [0, 2, 1] if l[0] + l[2] >= L * 1.05 else [1, 2, 1]
	else:
		strat.stops = 2
		strat.plan = [1, 2, 1] if l[1] * 2.0 + l[2] >= L * 1.03 else [2, 2, 2]


# ---------- boxes ----------
## Calle de boxes: corre pegada a la recta de meta, por fuera del muro. sE: dónde empieza, L: largo, P: distancia lateral del carril,
## PB: distancia lateral de los boxes, box[i]: distancia desde la entrada hasta el box del equipo i.
## Largo, rampas y posiciones de los boxes como en la web (Track.pit_web); el lado y la distancia lateral son los del edificio de boxes de Godot.
func pitInfo() -> Dictionary:
	if pit_inf.is_empty():
		var hw := TRACK_W / 2.0
		var W := track.pit_web()
		pit_inf = {"sE": W.sE, "L": W.L, "P": hw + (Track.WALL_GAP + 1.0 + 4.5) / U, "PB": hw + (Track.WALL_GAP + 1.0 + 9.0) / U,
			"side": W.side, "gen": W.gen, "R": W.R, "box": W.box}
	return pit_inf


# al llegar a la entrada: la IA decide si para (neumático que no vale para el clima o acabado) y el coche entra si tiene parada pedida
func pitCall(c: Car) -> bool:
	var L := laps - c.laps - 1
	var w: float = WX.w
	if L < 1 or finishOrder.size() > 0:
		return false
	if c == me and c.plan != null and c.pit < 0 and c.stops < c.plan.laps.size() and c.laps + 1 >= int(c.plan.laps[c.stops]):
		c.pit = int(c.plan.c[c.stops])      # parada prevista en tu estrategia
	if c.ai or (auto_me and c.plan == null):
		var pick := func() -> int:
			for i in 3:
				if tyLife(i) * 0.92 >= L + 1:
					return i
			return 2
		if c.ty < 3 and w > 0.55:
			c.pit = 3
		elif c.ty == 3 and w < 0.3:
			c.pit = pick.call()
		elif (L >= 2 and c.tw > 0.8) or (SC.on and c.tw > 0.45) or (L >= 2 and c.dmg > 0.5):
			c.pit = pick.call()
	if c.punc != 0 and c.pit < 0:
		c.pit = 3 if w > 0.5 else c.ty
	return c.pit >= 0


func enterPit(c: Car) -> void:
	var P := pitInfo()
	c.state = "pit"
	c.limT = false
	c.pth = _hd(c)
	c.pd = -PE
	c.pph = 0
	c.lat0 = c.lat
	c.pbx = P.box[c.liv % P.box.size()]
	c.stops += 1
	c.sliding = false
	c.chg = 0
	c.want = 0
	c.yw = 0.0
	c.cp = -1.0
	c.slip = 0.0
	if c == me:
		toast("Entras en boxes")


# ---------- safety car ----------
# SC.ph: 0 delta · 1 fila tras el safety car · 2 entra esta vuelta · 3 relanzada
func scRef() -> float:
	return VMAX * (0.55 if SC.mode == "vsc" else 0.68)


func scCall(forced := false) -> void:
	if quali or solo or SC.on or SC.n >= 2 or phase != "race" or finishOrder.size() > 0:
		return
	var ld: Car = order()[0]
	if ld == null or ld.out != "" or (laps - ld.laps <= 1 and not forced) or (not forced and randf() > 0.65):
		return
	var dur := 10.0 + randf() * 30.0
	var sc: bool = dur >= 22.0 and laps - ld.laps > 3
	if forced:
		sc = force_mode != "vsc"
		dur = maxf(dur, 25.0)
	SC.on = true
	SC.mode = "sc" if sc else "vsc"
	SC.ph = 0
	SC.t = 0.0
	SC.vis = false
	SC.dist = 0.0
	SC.dur = dur if sc else minf(dur, 20.0)
	SC.v = VMAX * 0.55
	SC.green = 0
	SC.pitd = -1.0
	SC.lat = 0.0
	SC.end = 0
	SC.n += 1
	for c: Car in cars:
		c.dT0 = raceT + 2.5
		c.dA = 0.0
		c.dE = 0.0
		c.dl = 0.0
		c.dOv = 0.0
		c.dOn = false
		c.inTrain = false
		c.scFree = false
		c.dWarn = false
	toast("SAFETY CAR · sigue el delta hasta alcanzar la fila" if sc else "VIRTUAL SAFETY CAR · sigue el delta", 3.5)


func sc_text() -> String:
	if not SC.on or phase != "race":
		return ""
	if SC.mode == "vsc":
		return "VSC · TERMINA" if SC.end == 1 else "VIRTUAL SAFETY CAR"
	if SC.ph == 2:
		return "SAFETY CAR · ENTRA ESTA VUELTA"
	if SC.ph == 3:
		return "RELANZADA · NO ADELANTES HASTA META"
	return "SAFETY CAR"


func scTick(dt: float) -> void:
	SC.t += dt
	var P := pitInfo()
	var ref := scRef()
	var ld: Car = null
	var O := order()
	for c: Car in O:
		if c.state == "slot" and not c.done and c.out == "":
			ld = c
			break
	if finishOrder.size() > 0:
		SC.on = false
		return
	if SC.mode == "vsc":
		if SC.end == 0 and SC.t > SC.dur - 4.0:
			SC.end = 1
			toast("El virtual safety car termina · prepárate", 2.5)
		if SC.t > SC.dur:
			SC.on = false
			toast("¡BANDERA VERDE!", 2.5)
			return
	else:
		var ex: float = fposmod(P.sE + P.L, TL)
		if SC.ph == 0 and not SC.vis and ld != null:
			var d := wrapS(ex - ld.s)
			if SC.t > 2.0 and d > 120.0 and d < 420.0:
				SC.vis = true
				SC.s = ex
				SC.lat = P.side * P.P
				if ld == me:
					toast("El safety car sale de boxes delante de ti", 2.5)
		if SC.vis:
			var s0: float = SC.s
			SC.s = fposmod(SC.s + SC.v * dt, TL)
			SC.dist += SC.v * dt
			if SC.pitd >= 0.0:
				SC.pitd += SC.v * dt
				SC.lat += (P.side * P.P - SC.lat) * (1.0 - exp(-3.0 * dt))
				if SC.pitd > 260.0:
					SC.vis = false
					SC.ph = 3
					SC.t3 = SC.t
					SC.go = randf()
					toast("El safety car entra en boxes · prepara la relanzada", 3.0)
			else:
				SC.lat *= exp(-2.2 * dt)
				if SC.ph == 0 and ld != null and wrapS(SC.s - ld.s) > 0.0 and wrapS(SC.s - ld.s) < 75.0:
					SC.ph = 1
				if SC.ph == 1 and SC.dist >= TL * 0.4 and SC.t > SC.dur:
					SC.ph = 2
					toast("El safety car entra en esta vuelta", 3.5)
				if SC.ph == 2 and ((s0 < P.sE and SC.s >= P.sE) or (s0 > SC.s and P.sE < SC.s)):
					SC.pitd = 0.0
		if SC.ph == 3:
			var all_free := true
			for c: Car in cars:
				if not (c.state != "slot" or c.done or c.scFree):
					all_free = false
					break
			if SC.t - SC.t3 > 30.0 or all_free:
				SC.on = false
				return
	for c: Car in cars:
		c.dOn = false
		if c.state != "slot" or c.done:
			c.scv = -1.0
			continue
		var bot: bool = c.ai or auto_me
		var dm: float = wrapS(SC.s - c.s) if SC.vis and SC.pitd < 0.0 else 1e9
		var vr: float = SC.v
		var ah: Car = null
		if dm <= 0.0:
			dm = 1e9
		for o: Car in cars:
			if o == c or o.state != "slot" or o.done:
				continue
			var d := wrapS(o.s - c.s)
			if d > 0.0 and d < dm:
				dm = d
				vr = o.v
				ah = o
		if SC.mode == "sc" and SC.ph == 3:
			# relanzada: el primero marca el ritmo; los demás no pueden pasar hasta cruzar la meta
			if c.scFree:
				c.scv = -1.0
			elif ah != null and not ah.scFree and dm < 46.0:
				c.scv = maxf(vr * 0.98, SC.v * 0.6)
			elif ah != null and not ah.scFree and dm < 90.0:
				c.scv = maxf(vr * 1.06, SC.v) if bot else -1.0
			else:
				c.scv = SC.v if (bot and SC.t - SC.t3 < 0.8 + SC.go * 3.5) else -1.0
			continue
		if SC.mode == "sc" and SC.vis and not c.inTrain and dm < 80.0 and (ah == null or ah.inTrain):
			c.inTrain = true
		if SC.mode == "sc" and c.inTrain:
			c.scv = minf(vr, SC.v) * 0.92 if dm < 46.0 else (minf(maxf(vr, SC.v * 0.8), SC.v * 1.1) if dm < 70.0 else SC.v * 1.3)
			continue
		# delta: distancia recorrida frente a la que permite el ritmo de referencia
		var vl := minf(ref, vlimAt(c.s, c.lat, 0.8, c))
		c.dOn = true
		if raceT >= c.dT0:
			c.dA += c.v * dt
			c.dE += vl * dt
			if c.dA < c.dE - 0.5 * ref:
				c.dE = c.dA + 0.5 * ref
			c.dl = (c.dA - c.dE) / ref
		if bot:
			c.scv = vl * (1.12 if c.dl < -0.2 else (0.9 if c.dl > 0.05 else 1.0)) if raceT >= c.dT0 else ref * 1.15
		else:
			c.scv = vl * 1.15
			if ah != null and dm < 40.0:
				c.scv = minf(c.scv, maxf(vr, ref * 0.5))
			# sanción solo si se va más de 1 s por delante del delta durante 2,5 s seguidos; antes, aviso
			c.dOv = c.dOv + dt if c.dl > 1.0 else 0.0
			if c.dOv > 2.5:
				penal(c, 5, "no respetar el delta")
				c.dA = 0.0
				c.dE = 0.0
				c.dl = 0.0
				c.dOv = 0.0
				c.dWarn = false
			elif c.dl > 0.4 and not c.dWarn:
				c.dWarn = true
				toast("Vas por delante del delta: levanta", 2.2)
			elif c.dl < 0.15:
				c.dWarn = false
	# nadie gana posiciones: quien llega a la altura del que tiene delante en carrera, queda limitado a su velocidad
	var OO: Array = []
	for c: Car in O:
		if c.state == "slot" and not c.done and c.out == "":
			OO.append(c)
	for k in range(1, OO.size()):
		var q: Car = OO[k - 1]
		var c: Car = OO[k]
		if c.scFree and q.scFree:
			continue
		var g := (progress(q) - progress(c)) * TL
		if g < 34.0:
			var lim := q.v * 0.75 if g < 14.0 else q.v * 0.94
			c.scv = lim if c.scv < 0.0 else minf(c.scv, lim)


# ---------- sanciones, pinchazos, restos y aceite ----------
# Sanciones de tiempo: se suman al tiempo final. Salida anticipada, causar colisiones y salirse de la pista repetidamente.
func penal(c: Car, sec: int, why: String) -> void:
	if quali or solo or c.done or c.out != "":
		return
	c.pen += sec
	c.penW.append(why)
	toast("SANCIÓN de %d s · %s" % [sec, why] if c == me else "%s: %d s de sanción · %s" % [c.name, sec, why], 4.0 if c == me else 1.6)


# Pinchazo: por neumático muy gastado, por pisar restos o por una rueda mal apretada.
func puncture(c: Car, why := "") -> void:
	if c.punc != 0 or quali or solo or c.done or c.out != "" or c.state != "slot":
		return
	c.punc = -1 if randf() < 0.5 else 1
	c.loose = 0.0
	stats.punc += 1
	if c.pit < 0 and laps - c.laps > 1:
		c.pit = 3 if WX.w > 0.5 else (bestTy(c) if c == me else c.ty)
	if c == me:
		sfx.emit("crash", 0.0)
		radio("¡Rueda mal apretada! Vuelve a boxes despacio" if why == "loose" else ("¡Pinchazo por los restos! Vuelve a boxes despacio" if why == "deb" else "¡Pinchazo! El neumático no ha aguantado. A boxes despacio"), 5.0)
	else:
		toast(c.name + " · pinchazo", 1.6)


# Restos de un accidente: quedan en el carril del golpe algo más de un minuto.
func debris(c: Car) -> void:
	if quali or solo or phase != "race":
		return
	DEB.append({"s": c.s, "lat": c.lat, "t": 75.0, "h": {}, "col": c.color})
	if DEB.size() > 5:
		var o: Dictionary = DEB.pop_front()
		if o.get("node") != null:
			o.node.queue_free()
	if c != me and me != null and me.out == "":
		radio("Restos en pista tras el accidente de " + c.name + ": evita ese carril, puedes pinchar", 4.5)


func debHit(c: Car) -> void:
	for o: Dictionary in DEB:
		if o.h.has(c.di):
			continue
		var d := wrapS(c.s - o.s)
		if d < -6.0 or d > 36.0 or absf(c.lat - o.lat) > 11.0:
			continue
		o.h[c.di] = 1
		var r := randf()
		if r < (0.12 if c.ai else 0.25):
			puncture(c, "deb")
		elif r < 0.6:
			hurt(c, 0.06 + randf() * 0.08)
			if c == me:
				toast("Has pisado restos: daños en el coche", 2.5)


func oilF(s: float, lat: float) -> float:
	var f := 1.0
	for o: Dictionary in OIL:
		var d := wrapS(s - o.s)
		if d >= 0.0 and d < o.len and absf(lat - o.lat) < 13.0:
			f = minf(f, 1.0 - 0.42 * minf(1.0, o.t / 25.0))
	return f


func retire(c: Car, why: String) -> void:
	if c.out != "":
		return
	c.out = why
	stats.outs.append([c.name, why])
	if why == "Motor roto" and c.state == "slot" and not quali and not solo:
		c.smk = 4.0
		OIL.append({"s": c.s, "lat": c.lat, "len": 150.0 + randf() * 90.0, "t": 75.0})
		if OIL.size() > 4:
			var o: Dictionary = OIL.pop_front()
			if o.get("node") != null:
				o.node.queue_free()
	if c.state == "slot":
		var h := _hd(c)
		var i := idxAt(c.s)
		c.pos = _xy(c)
		c.h = h
		c.state = "off"
		c.offS = c.s
		c.sliding = false
		c.chg = 0
		c.want = 0
		c.yw = 0.0
		c.cp = -1.0
		c.fv = (Vector2(cos(h), sin(h)) * c.v * 0.7 + Vector2(track.nx[i], track.ny[i]) * 60.0) * U
		c.fw = 0.6
		c.v = 0.0
	if c == me:
		out_banner.emit(why)
	toast(why + ": abandonas la carrera" if c == me else c.name + " abandona · " + why.to_lower() + (" · aceite en pista" if why == "Motor roto" else ""))
	scCall()


# ---------- conducción ----------
func fuelOn() -> bool:
	return KL.id != "kart" and not quali and not solo


## Especialidad de la categoría. DRS (Fórmula 1): +6 % de punta en las zonas, solo a menos de 1 s del de delante y desde la
## segunda vuelta (libre en clasificación). Botón de potencia (IndyCar): +5 % mientras lo mantienes, con segundos limitados.
func special(c: Car, dt: float) -> void:
	var sp: String = KL.get("sp", "")
	var bot: bool = c.ai or auto_me
	c.bo = 1.0
	c.spOn = false
	c.spOK = false
	c.pw = 1.0
	c.pa = 1.0
	if fuelOn():
		c.fm = c.fuel * laps - (laps - ((c.laps + c.s / TL) if c.started else 0.0))
		if bot:
			c.map = 0 if c.fm < 0.0 else (2 if (c.fm > 0.12 and c.gapA < 220.0) else 1)
		if c.fuel <= 0.0:
			c.pw = 0.9
			c.pa = 0.6
		else:
			c.pw = MAPP[c.map]
			c.pa = MAPA[c.map]
	if sp == "":
		return
	var z := DRS[idxAt(c.s)] == 1
	if sp == "drs":
		var ok: bool = z and (quali or (c.laps >= 1 and c.drsOK))
		c.spOK = ok
		if not z:
			c.spReq = false
		if ok and (bot or c.spReq):
			c.bo = 1.06
			c.spOn = true
	elif not quali:
		c.spOK = c.p2p > 0.0
		var want: bool = (z and (c.gapA < 220.0 or c.di % 3 == 0)) if bot else (c == me and input.sp and input.gas)
		if want and c.p2p > 0.0:
			c.p2p -= dt
			c.bo = 1.05
			c.spOn = true


func drive(c: Car, dt: float, bot: bool) -> void:
	# aceleración en dos fases: fuerte hasta el 88 % de la punta y lenta desde ahí, con tope en la punta del coche.
	var m := o_ctrl
	var dr: float = (1.0 + 0.09 * c.drK if c.draft > 0.0 else 1.0) * c.bo * c.pw
	var vm: float = VMAX * c.kv * dr * (1.0 - 0.07 * c.dmg) * (0.36 if c.punc != 0 else 1.0)
	var gas := false
	var brk := false
	if bot:
		var lim: float = maxf(c.al, vm) if c.al >= VMAX * c.kv - 1.0 else c.al   # en recta, el rebufo, el DRS o el botón de potencia permiten pasar de la punta normal
		gas = c.v < lim - 2.0 and raceT >= c.react
		brk = m == 1 and c.v > lim + 5.0
		var o := c.ahead
		if o != null and c.gapA < CLEN + 26.0 and c.v > o.v - 5.0:
			gas = false
			if m == 1 and c.v > o.v + 20.0:
				brk = true
	else:
		gas = input.gas
		brk = m == 1 and input.brk
	if SC.on and c.scv >= 0.0 and c.v >= c.scv:
		gas = false                          # limitado por la neutralización: no acelera por encima de su tope
	if m == 0:
		c.thr = 1.0 if gas else 0.0
		if gas:
			c.v = _acc(c, vm, dr, dt)
		elif c.v > FLOOR:
			c.v = maxf(FLOOR, c.v - REL1 * (0.3 if (SC.on and c.dOn and not bot) else 1.0) * float(KL.brk) * c.kb * dt)
		else:
			c.v = minf(FLOOR, _acc(c, vm, dr, dt))
	else:
		if brk:
			c.v = maxf(0.0, c.v - BRK2 * float(KL.brk) * c.kb * dt)
		elif gas:
			c.v = _acc(c, vm, dr, dt)
		else:
			c.v = maxf(0.0, c.v - COAST * dt)
		c.thr = 1.0 if (gas and not brk) else 0.0
	if SC.on and c.scv >= 0.0 and c.v > c.scv:
		c.v = maxf(c.scv, c.v - 950.0 * dt)   # con safety car, nadie pasa de la velocidad que marca la fila


func _acc(c: Car, vm: float, dr: float, dt: float) -> float:
	var hi := c.v > VMAX * 0.88
	return maxf(c.v, minf(vm, c.v + (VMAX * (1.14 if hi else 1.06) * dr - c.v) * (1.0 - exp(-ACC * float(KL.acc) * (0.38 if hi else 1.0) * c.kc * c.pa * pow(c.tg * c.oil, 2.5) * dt))))


# ---------- tráfico ----------
func laneFree(c: Car, l: int, ahead: float, back := -1.0) -> bool:
	if back < 0.0:
		back = CLEN * 1.5
	for o: Car in cars:
		if o == c or o.state != "slot" or o.done:
			continue
		if absf(o.lat - LAT[l]) > LSP * 0.55 and o.lane != l:
			continue
		var d := wrapS(o.s - c.s)
		if d > -back and d < ahead:
			return false
	return true


func rejoinOK(c: Car) -> bool:
	for o: Car in cars:
		if o == c or o.state != "slot" or o.done or o.lane != c.lane:
			continue
		var d := wrapS(o.s - c.offS)
		if d > -CLEN * 4.0 and d < CLEN * 1.5:
			return false
	return true


# (backToLine de la web solo actúa con la trazada RL, que no está activa en ningún circuito: aquí solo baja los contadores)
func backToLine(c: Car, dt: float) -> void:
	c.atkCd = maxf(0.0, c.atkCd - dt)
	c.lift = false


# la IA pide cambiar de carril cuando el de delante le estorba y hay hueco al lado
func aiTraffic(c: Car) -> void:
	var o := c.ahead
	if o == null or c.want != 0 or c.chg != 0 or c.gapA > 120.0 or (c.agg != 0.0 and randf() > c.agg):
		return
	if o.v < c.al - 25.0 or o.v < c.v - 10.0:
		var ops: Array = []
		for l in [c.lane - 1, c.lane + 1]:
			if l >= 0 and l < NL and laneFree(c, l, 150.0):
				ops.append(l)
		if ops.size() > 0:
			c.want = int(ops[int(randf() * ops.size()) % ops.size()]) - c.lane
			c.wantT = 5.0


# quién va delante de quién en cada carril: rebufo, toques y que nadie atraviese a nadie
func pairs() -> void:
	var nc := cars.size()
	for c: Car in cars:
		c.ahead = null
		c.gapA = 1e9
	var half := TL * 0.5
	for a in nc:
		var A: Car = cars[a]
		if A.state != "slot" or A.done:
			continue
		for b in range(a + 1, nc):
			var B: Car = cars[b]
			if B.state != "slot" or B.done:
				continue
			var dl := absf(A.lat - B.lat)
			if dl > LSP * 0.6:
				continue
			var d := fposmod(B.s - A.s, TL)
			if d > half:
				d -= TL
			var rear := A if d > 0.0 else B
			var front := B if d > 0.0 else A
			var g := absf(d)
			var near := g < rear.gapA
			if near:
				rear.gapA = g
				rear.ahead = front
			# rebufo: pleno pegado al de delante y cada vez menor con la distancia, hasta desaparecer a unas 170 unidades
			if g < 170.0 and dl < 4.0 and (near or not (rear.draft > 0.28)):
				rear.draft = 0.3
				rear.drK = pow(clampf(1.0 - (g - CLEN) / (170.0 - CLEN), 0.0, 1.0), 1.4)
			if g < CLEN and phase == "race":
				var cl := rear.v - front.v
				if cl > 120.0 and rear.hitCd <= 0.0:
					if not quali:
						if rear == me and front.ai:
							rivAdd(front.name, 1.5)
						elif front == me and rear.ai:
							rivAdd(rear.name, 1.5)
					hurt(rear, 0.1 + 0.5 * cl / VMAX)
					hurt(front, 0.04 + 0.2 * cl / VMAX)
					rear.v = front.v * 0.7
					rear.hitCd = 1.2
					if rear == me:
						toast("¡Toque por detrás! Pierdes velocidad")
						sfx.emit("crash", 0.0)
					rear.hits += 1
					if rear.hits % 2 == 0:
						penal(rear, 5, "causar una colisión")
					elif rear == me:
						toast("Aviso por toque: el siguiente es sanción")
				elif cl > 0.0:
					rear.v = front.v
				rear.s = front.s - CLEN
				if rear.s < 0.0:
					rear.s += TL


func rivAdd(nm: String, v: float) -> void:
	if mode != "career" or not (Game.sv is Dictionary) or nm == str(Game.sv.get("name", "")):
		return
	if not (Game.sv.get("riv") is Dictionary):
		Game.sv["riv"] = {}
	Game.sv.riv[nm] = float(Game.sv.riv.get(nm, 0)) + v


func progress(c: Car) -> float:
	return (c.laps if c.started else -1) + c.s / TL


func order() -> Array:
	var fin: Array = finishOrder.duplicate()
	fin.sort_custom(func(x: Car, y: Car):
		if x.laps != y.laps:
			return x.laps > y.laps
		var tx := x.finishT + x.pen
		var ty := y.finishT + y.pen
		return tx < ty if tx != ty else x.di < y.di)
	var rest: Array = []
	for c: Car in cars:
		if not c.done:
			rest.append(c)
	rest.sort_custom(func(a: Car, b: Car):
		if (a.out != "") != (b.out != ""):
			return b.out != ""
		var pa := progress(a)
		var pb := progress(b)
		return pa > pb if pa != pb else a.di < b.di)
	return fin + rest


static func lapStr(t: float) -> String:
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)] if t >= 60.0 else "%.2f" % t


# ---------- física ----------
func onLine(c: Car) -> void:
	if c.gh != null:
		if c.gh.ph == 0:
			c.gh.ph = 1
			c.kv = c.gh.kv
			c.skill = c.gh.sk
			newMargin(c)
		elif c.gh.ph == 1:
			c.gh.ph = 2
			c.kv = c.gh.kv * 0.62
			c.skill = 0.8
			newMargin(c)
		return
	if not c.started:
		c.started = true
		c.lapT0 = raceT
		c.qT0 = raceT
		if c == me and quali:
			me.sq = 0
			me.sT0 = raceT
			me.secT = [0.0, 0.0, 0.0]
			sec_reset.emit()
		return
	if c == me and quali and me.sq >= 0 and not c.done:
		secDone(2, raceT - me.sT0)
		me.sq = 0
		me.sT0 = raceT
		me.secOld = true
	if c.done:
		return
	c.laps += 1
	var t := raceT - c.lapT0
	if c == me:
		stats.laps.append([c.laps, snappedf(t, 0.01), snappedf(c.tw, 0.001), snappedf(c.fuel, 0.001), c.ty])
	c.last = t
	if c.best < 0.0 or t < c.best:
		c.best = t
	c.lapT0 = raceT
	if not quali and c.laps > maxLap:
		maxLap = c.laps
		c.led += 1
	if c.ai:
		newMargin(c)
	if c == me:
		engLap(t)
	if not quali and not solo and me != null:
		if FLB < 0.0 or t < FLB:
			if FLB >= 0.0 and c.laps > 1:
				_evb("p", "VUELTA RÁPIDA", ("TÚ" if c == me else c.name) + " · " + lapStr(t))
			FLB = t
		if c == me and c.laps == laps - 1 and laps > 1:
			_evb("", "ÚLTIMA VUELTA", str(track.info.name), 2.6)
	if SC.on and SC.mode == "sc" and SC.ph == 3 and not quali:
		if SC.green == 0:
			SC.green = 1
			toast("¡BANDERA VERDE!", 2.5)
		c.scFree = true
	if c == me and c.plan != null and not quali and c.stops < c.plan.laps.size() and c.laps + 1 == int(c.plan.laps[c.stops]) and c.laps < laps - 1:
		toast("Vuelta de parada: entras en boxes al final · " + str(TY[int(c.plan.c[c.stops])].n).to_lower(), 3.5)
	# cuando el ganador cruza la meta, cada coche termina al completar la vuelta en la que va
	if quali:
		var need := (3 if (TEST != null and TEST.multi) else 1) if mode == "test" else (4 if (c == me and QS != null and QS.fmt == "oval") else 1)
		if c.laps < need:
			if c == me:
				toast("Vuelta %d de %d · %.2f s" % [c.laps, need, t])
			return
		if need == 4:
			c.last = (raceT - c.qT0) / 4.0
		c.done = true
		c.finishT = raceT
		finishOrder.append(c)
		if c == me:
			resultTimer = 1.5
		return
	if not solo and (c.laps >= laps or finishOrder.size() > 0):
		c.done = true
		c.finishT = raceT
		finishOrder.append(c)
		if c == me:
			cheer = 1.0 if finishOrder.size() <= 3 else 0.6
		elif finishOrder.size() == 1:
			cheer = maxf(cheer, 0.5)
		if c == me and resultTimer < 0.0:
			resultTimer = 2.5 + c.pen
		if c == me:
			_evb("c", "·", "BANDERA A CUADROS · P%d" % finishOrder.size(), 4.0)
		elif finishOrder.size() == 1 and me != null and me.out == "":
			_evb("c", "·", c.name + " gana la carrera", 3.0)


# Daños (c.dmg, de 0 a 1): restan agarre y velocidad punta. Llegan por toques y salidas de pista; en boxes se reparan a cambio de tiempo.
func hurt(c: Car, d: float) -> void:
	if quali or solo or c.out != "" or c.done:
		return
	var a := c.dmg
	c.dmg = minf(1.0, a + d)
	if c == me:
		if c.dmg >= 0.3 and a < 0.3:
			var asked := laps - c.laps >= 2 and c.pit < 0 and ask("dmg", "Tenemos daños: el coche corre menos. Reparar son %.1f s más de parada. ¿Entramos?" % (5.0 * c.dmg), "BOX: REPARAR", "SEGUIR",
				func(): me.pit = me.ty if (me.ty == 3 or me.tw <= 0.3) else bestTy(me), true)
			if not asked:
				radio("Tenemos daños: el coche agarra y corre menos. Si entras en boxes lo reparamos", 5.0)
		elif c.dmg >= 0.65 and a < 0.65:
			radio("Daños graves. Entra en boxes o cuida mucho las curvas", 5.0)
	if c.dmg >= 1.0 and c.state == "slot":
		debris(c)
		retire(c, "Accidente")


# riesgo de lesión de un accidente: muy bajo, y crece con la velocidad del golpe y con la zona
func injRisk(c: Car, v0: float) -> float:
	if kM < 0.0:
		var m := 0.0
		for i in n:
			m = maxf(m, absf(K[i]))
		kM = m if m > 0.0 else 1.0
	var sv := clampf((v0 / VMAX - 0.55) / 0.45, 0.0, 1.0)
	var kk := absf(K[idxAt(c.s)]) / kM
	var zone := 1.0 - 0.65 * minf(1.0, kk / 0.5)
	return 0.003 + 0.035 * sv * sv * zone


func deslot(c: Car, k: float) -> void:
	var v0 := c.v
	if not quali and not solo and phase == "race" and not c.done and c.v > VMAX * 0.55 and randf() < (0.35 if c.err > 0.0 else 0.1):
		c.out = "Accidente"                  # una salida a alta velocidad puede acabar en abandono
		stats.outs.append([c.name, "Accidente"])
		c.crI = injRisk(c, v0)
		debris(c)
	var h := _hd(c)
	c.pos = _xy(c)
	c.h = h
	c.state = "off"
	c.offS = c.s
	c.deslots += 1
	c.sliding = false
	c.chg = 0
	c.want = 0
	c.yw = 0.0
	c.cp = -1.0
	c.lat = LAT[c.lane]
	c.fv = Vector2(cos(h), sin(h)) * c.v * U
	c.fw = (signf(k) if k != 0.0 else 1.0) * (5.0 + randf() * 6.0)
	c.v = 0.0
	c.over = 0.0
	if c.out != "":
		toast("Accidente: abandonas la carrera" if c == me else c.name + " abandona · accidente")
		if c == me:
			out_banner.emit(c.out)
		scCall()
	else:
		if c == me:
			toast("¡Fuera de la guía!" if o_rails == 1 else "¡Te has salido!")
		hurt(c, 0.06 + 0.3 * pow(v0 / VMAX, 2.0))
	if c == me and not _mute:
		sfx.emit("crash", 0.0)
	if c.out == "" and phase == "race" and not quali and not solo and not c.done:
		c.tl += 1
		if c.tl % 3 == 0:
			penal(c, 5, "límites de pista (3 salidas)")
		elif c == me and c.tl % 3 == 2:
			toast("Aviso: una salida más y hay sanción")


func _hd(c: Car) -> float:
	return track.heading(c.s * U) + c.slip + c.yw


func _xy(c: Car) -> Vector2:
	var p := track.point(c.s * U, c.lat * U)
	return Vector2(p.x, p.z)


func stepCar(c: Car, dt: float) -> void:
	if c.hitCd > 0.0:
		c.hitCd -= dt
	if c.draft > 0.0:
		c.draft -= dt
	if c.state == "slot":
		var racing := phase == "race"
		if not racing:
			c.v = 0.0
			c.thr = 0.0
		elif c.done:
			c.v += (VMAX * 0.45 - c.v) * (1.0 - exp(-3.0 * dt))
			c.thr = 0.3
		else:
			var v0 := c.v
			special(c, dt)
			drive(c, dt, c.ai or auto_me)
			c.braking = c.v < v0 - 100.0 * dt
		var i := track.idx_u(c.s)
		var k: float = K[i]
		var kl := k / (1.0 - k * c.lat * 0.5)
		var oil: float = oilF(c.s, c.lat) if OIL.size() > 0 else 1.0
		var akl := absf(kl)
		var load := c.v * c.v * akl / (AMAX * grip(c, akl) * oil)
		c.load = load
		c.oil = oil
		if oil < 0.95 and c == me and not c.oilT:
			c.oilT = true
			toast("¡Aceite! Resbala")
		elif oil >= 0.95:
			c.oilT = false
		# zona de derrape: por encima del 100 % de agarre el coche colea y pierde velocidad; solo se sale si entra muy pasado o insiste
		if load > 1.0:
			c.sliding = true
		elif load < 0.88:
			c.sliding = false
		# neumáticos y gasolina: el desgaste sube con la distancia y con lo que exprimes el agarre; la gasolina, con la distancia y el mapa de motor
		if racing and not c.done:
			if quali and mode == "test":
				# test: neumático blando que se gasta de verdad, igual para todos (solo cuenta la distancia)
				c.tw = minf(1.6, c.tw + TWT * c.v * dt / TL)
				c.tg = float(TY[0].g) * (1.0 - 0.3 * c.tw * c.tw)
			elif quali or solo:
				c.tg = float(TY[0 if quali else c.ty].g)
			else:
				var ds := c.v * dt / (laps * TL)
				var T: Dictionary = TY[c.ty]
				var l := minf(load, 1.3)
				var w: float = WX.w
				var wm := trackWear() * wearK() * c.wr * ((3.0 if w < 0.3 else 1.0) if c.ty == 3 else (0.6 if w > 0.5 else 1.0))
				c.tw = minf(1.6, c.tw + float(T.r) * wm * ds * (0.45 + 1.4 * l * l) + (dt * 0.004 * float(T.r) if c.sliding else 0.0))
				c.tg = (float(T.g) - 0.22 * w if c.ty == 3 else float(T.g) * (1.0 - 0.55 * w)) * (1.0 - 0.3 * c.tw * c.tw) * (1.0 - 0.4 * minf(1.0, (c.tw - 1.0) / 0.2) if c.tw > 1.0 else 1.0) * (1.0 - 0.2 * c.dmg)
				if c.punc != 0:
					c.tg *= 0.72
				elif c.tw > 0.92 and randf() < dt * 0.004 * minf(3.0, (c.tw - 0.92) / 0.1):
					puncture(c)
				if c.loose > 0.0:
					c.loose -= dt
					if c.loose <= 0.0:
						puncture(c, "loose")
				if DEB.size() > 0:
					debHit(c)
				if c == me:
					var lf := 1.0 - c.tw
					if lf <= 0.3 and not c.w30:
						c.w30 = true
						toast("Neumático al 30 %: ve pensando en entrar a boxes", 3.5)
					elif lf <= 0.1 and not c.w10:
						c.w10 = true
						toast("Neumático al 10 %: entra en boxes", 3.5)
					elif lf <= 0.0 and not c.w0:
						c.w0 = true
						toast("¡Neumático acabado! Patina muchísimo: a boxes", 4.0)
				if KL.id != "kart":
					c.fuel = maxf(0.0, c.fuel - ds * MAPF[c.map])
				# rotura de motor: poco probable, más con el mapa de ataque y en los coches menos fiables
				if randf() < 0.03 * c.rel * ds * (1.0 if KL.id == "kart" else [0.6, 1.0, 2.0][c.map]):
					retire(c, "Motor roto")
					return
		if c.sliding:
			c.v -= c.v * float(KL.sl) * dt
		if c.punc != 0 and c.v > VMAX * 0.37:
			c.v = maxf(VMAX * 0.37, c.v - 340.0 * dt)
		if load > 1.12:
			c.over += dt
		else:
			c.over = maxf(0.0, c.over - dt * 1.5)
		var tf: float = 1.0 if c.ai else (1.0 - 0.55 * clampf((c.tw - 0.45) / 0.55, 0.0, 1.0)) * (1.0 - 0.35 * (0.0 if (quali or solo) else float(WX.w)))
		c.tf = tf
		var tol := float(KL.tol)
		if load > 1.12 + (0.38 + 0.15 * tol) * tf or c.over > 0.85 * tol * tf:
			deslot(c, kl)
			return
		var slipT: float = signf(kl) * (maxf(0.0, (load - 0.6) / 0.4) * 0.25 + (0.35 if c.sliding else 0.0)) * float(KL.sv) + (c.punc * (0.16 + 0.07 * sin(raceT * 9.0 + c.di)) if c.punc != 0 else 0.0)
		c.slip += (slipT - c.slip) * (1.0 - exp(-9.0 * dt))
		# cambio de carril: solo en zona (con guías) y con hueco; si no, la petición espera unos segundos y caduca
		if c.want != 0:
			c.wantT -= dt
			var l := c.lane + c.want
			if l < 0 or l >= NL or c.wantT <= 0.0:
				c.want = 0
			elif c.chg == 0 and (o_rails == 0 or track.zone[i] == 1) and laneFree(c, l, CLEN * 0.92, CLEN * 0.95):
				var l2 := l + c.want
				c.lane = l2 if (c.dbl and l2 >= 0 and l2 < NL and laneFree(c, l2, CLEN * 0.92, CLEN * 0.95)) else l
				c.dbl = false
				c.chg = c.want
				c.want = 0
				c.cp = -1.0
		# cambio de carril como un piloto de verdad: una sola maniobra suave medida en metros, no en segundos
		var ln: float = LAT[c.lane]
		var e := c.lat - ln
		if (c.cp < 0.0 or c.cp >= 1.0) and absf(e) > 0.3:
			c.cp = 0.0
			c.e0 = e
			c.Dl = maxf(maxf(c.v, 150.0) * LT * minf(1.0, 0.45 + absf(e) / LSP * 0.55), (8.0 if absf(e) > LSP * 1.5 else 11.0) * absf(e))
		if c.cp >= 0.0 and c.cp < 1.0:
			c.cp = minf(1.0, c.cp + c.v * dt / c.Dl)
			var p := c.cp
			var S := p * p * p * (10.0 + p * (6.0 * p - 15.0))
			var dS := 30.0 * p * p * (1.0 - p) * (1.0 - p)
			c.lat = ln + c.e0 * (1.0 - S)
			c.yw = atan(-c.e0 * dS / c.Dl)
		else:
			c.lat = ln
			c.yw = 0.0
			c.cp = -1.0
		if c.chg != 0 and c.cp >= 1.0:
			c.chg = 0
		var sP := c.s
		c.s += c.v * dt / (1.0 - k * c.lat)
		if racing and not quali and not solo and c.started and not c.done:
			var P := pitInfo()
			var s2: float = fposmod(P.sE - PE, TL)
			if sP < s2 and c.s >= s2 and pitCall(c):
				enterPit(c)
				return
		if c.s >= TL:
			c.s -= TL
			if racing:
				onLine(c)
	elif c.state == "off":
		c.pos += c.fv * dt
		if c.smk > 0.0:
			c.smk -= dt
		var f := exp(-2.6 * dt)
		c.fv *= f
		c.fw *= exp(-2.2 * dt)
		c.h += c.fw * dt
		var b := track.bounds.grow((TRACK_W / 2.0 + 30.0) * U)
		if c.pos.x < b.position.x or c.pos.x > b.end.x:
			c.fv.x *= -0.4
			c.pos.x = clampf(c.pos.x, b.position.x, b.end.x)
		if c.pos.y < b.position.y or c.pos.y > b.end.y:
			c.fv.y *= -0.4
			c.pos.y = clampf(c.pos.y, b.position.y, b.end.y)
		if c.fv.length() < 14.0 * U:
			c.state = "out" if c.out != "" else "wait"
			c.wait = 1.1
	elif c.state == "wait":
		c.wait -= dt
		if c.wait <= 0.0 and rejoinOK(c):
			c.state = "slot"
			c.v = 0.0
			c.slip = 0.0
			c.s = c.offS
	elif c.state == "pit":
		_stepPit(c, dt)


static func _sm(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


# por la calle de boxes: frena hasta su box, cambio de neumáticos y vuelta a la pista cuando hay hueco
func _stepPit(c: Car, dt: float) -> void:
	var P := pitInfo()
	var vl := VMAX * PITV
	var PL: float = P.L
	var PR: float = P.R
	var edge: int = NL - 1 if P.side > 0.0 else 0
	# tráfico en la calle de boxes: nadie atraviesa al de delante (ni a su compañero parado en el mismo box, detrás del que hace cola)
	var gA := 1e9
	for o: Car in cars:
		if o != c and o.state == "pit":
			var d := o.pd - c.pd
			if d > 0.0 and d < gA and ((o.pbx == c.pbx and c.pph == 0 and o.pph < 2) or o.pph == 2 or (o.pph == 0 and o.pbx - o.pd > 30.0)):
				gA = d
	var vG := 0.0 if gA < 32.0 else sqrt(700.0 * (gA - 32.0))
	if c.pph == 0:
		var rem := c.pbx - c.pd
		var Lin := clampf(c.pbx - 70.0, 0.0, PR * 0.8)
		var pre := c.pd < Lin
		var vt := minf(minf(minf(maxf(c.v, vl), sqrt(vl * vl + 2.0 * 430.0 * (Lin - c.pd))) if pre else vl, sqrt(900.0 * maxf(0.0, rem)) + 6.0), 1e9 if c.pd < 0.0 else vG)
		if c == me and not pre and not c.limT:
			c.limT = true
			toast("Limitador de boxes")
		c.v += signf(vt - c.v) * minf(absf(vt - c.v), 700.0 * dt)
		if rem <= 1.5:
			c.v = 0.0
			c.pph = 1
			var r := randf()
			var fast := r < 0.1
			var slow := 1.0 + randf() * 3.5 if r > 0.88 else 0.0
			c.pitT = (PITT - 0.6 + randf() * 0.25 if fast else PITT - 0.15 + randf() * 0.7) + slow + 5.0 * c.dmg
			c.pitT0 = c.pitT
			c.loose = 3.0 + randf() * 4.0 if (slow == 0.0 and randf() < 0.025) else 0.0
			if c == me:
				if slow > 0.0:
					radio("Problema con una rueda: la parada se alarga", 3.5)
				elif fast:
					c.fastS = true
				c.gunB = false
				sfx.emit("gun", 0.0)
			if c.dmg > 0.02 and c == me:
				radio("Reparamos los daños: %.1f s más de parada" % (5.0 * c.dmg), 4.0)
			c.dmg = 0.0
			if c.pit >= 0:
				c.ty = c.pit
			c.pit = -1
			c.tw = 0.0
			c.punc = 0
			c.w30 = false
			c.w10 = false
			c.w0 = false
			c.pitlog.append([c.laps + 1, c.ty, c.pitT0, raceT])
			if c == me:
				toast("Cambio a neumático " + str(TY[c.ty].n).to_lower())
	elif c.pph == 1:
		c.pitT -= dt
		if c == me and c.pitT < 0.95 and not c.gunB:
			c.gunB = true
			sfx.emit("gun", 0.0)
		if c.pitT <= 0.0:
			var blocked := false
			for o: Car in cars:
				if o != c and o.state == "pit" and o.pph != 1 and o.pbx != c.pbx and o.v > 5.0 and o.pd > c.pd - 85.0 and o.pd < c.pd + 30.0:
					blocked = true
					break
			if not blocked:
				c.pph = 2
				c.pitlog[-1][2] = c.pitT0 - c.pitT
				if c == me:
					toast(("¡Parada perfecta! " if c.fastS else "Parada: ") + ("%.1f" % (c.pitT0 - c.pitT)).replace(".", ",") + " s", 2.2)
					c.fastS = false
	else:
		c.lane = edge
		c.offS = fposmod(P.sE + PL, TL)
		var rem := PL - c.pd
		var vt := minf(vG, minf(vl, sqrt(700.0 * maxf(0.0, rem - 4.0))) if (rem < 170.0 and not rejoinOK(c)) else (VMAX * 0.72 if rem < PR * 0.62 else vl))
		c.v += signf(vt - c.v) * minf(absf(vt - c.v), (620.0 if vt < c.v else 420.0) * dt)
	var p0 := _xy(c)
	var d := c.pd + c.v * dt
	if d >= PL:
		c.lane = edge
		c.offS = fposmod(P.sE + PL, TL)
		if rejoinOK(c):
			c.state = "slot"
			c.lat = LAT[c.lane]
			c.yw = 0.0
			c.cp = -1.0
			c.s = c.offS
			return
		d = PL - 0.5
		c.v = 0.0
	c.pd = d
	var sN: float = fposmod(P.sE + d, TL)
	var wrap := sN < c.s - TL / 2.0
	c.s = sN
	if wrap and phase == "race":
		onLine(c)
	var e := minf(1.0, (d + PE) / (PR + PE))
	var x := minf(1.0, (PL - d) / PR)
	var bx := maxf(0.0, 1.0 - absf(d - c.pbx) / 55.0)
	var lt: float = P.side * (P.P + (P.PB - P.P) * _sm(bx))
	if e < 1.0:
		lt = c.lat0 + (lt - c.lat0) * _sm(e)
	elif x < 1.0:
		var ed: float = LAT[edge]
		lt = ed + (lt - ed) * _sm(x)
	c.lat = lt
	c.thr = 0.3
	c.braking = c.pph == 0 and (c.pbx - c.pd < 90.0 or c.v > vl + 4.0)
	# el morro sigue la trayectoria real
	var h0 := track.heading(c.s * U)
	var dp := _xy(c) - p0
	if c.pph == 1 or (c.pph == 0 and c.pbx - c.pd < 14.0):
		c.pth += wrapf(h0 - c.pth, -PI, PI) * minf(1.0, dt * 9.0)
	elif dp.length_squared() > 0.02 * U * U:
		c.pth += wrapf(atan2(dp.y, dp.x) - c.pth, -PI, PI) * minf(1.0, dt * 14.0)


# ---------- bucle (tick y loop de la web) ----------
var _now := 0.0


## un fotograma: simulación, radio y colocación de los coches
func step(dt: float) -> void:
	_now += dt
	if skip and me != null and me.out != "":
		for i in 80:
			if phase == "race":
				tick(1.0 / 60.0)
	tick(dt)
	cheer = maxf(0.0, cheer - dt / 5.0)
	radioTick()
	if o_aid == 1 and me != null and phase == "race" and me.state == "slot" and not me.done:
		look(me, DEC[o_ctrl], 0.95)
		markS = me.s + look_sl if (look_sl > 0.0 and look_sl < 420.0) else -1.0
	else:
		markS = -1.0
	_place_all(dt)


func tick(dt: float) -> void:
	if phase == "lights":
		var l0 := int(lightsT / 0.68)
		lightsT += dt
		var l1 := int(lightsT / 0.68)
		if l1 > l0 and l1 <= 5 and lightsT < lightsGo:
			sfx.emit("light", 0.0)
		if lightsT >= lightsGo:
			phase = "race"
			raceT = 0.0
			sfx.emit("go", 0.0)
			cheer = 0.8
			engStart()
	if phase != "race" and phase != "lights":
		return
	if phase == "race":
		raceT += dt
		if force_sc >= 0.0 and raceT > force_sc and SC.n == 0:
			scCall(true)
		if quali and QS != null and QS.get("live", 0) == 1 and QS.get("clk") != null and mode != "test":
			QS.clk += dt
			_qn += 1
			if _qn % 30 == 0:
				qTraffic(false)
				for c: Car in cars:
					if c.gh != null and c.state == "slot" and c.want == 0 and c.chg == 0 and NL > 1:
						if c.gh.ph != 1 and c.lane > 0:
							c.want = -1
							c.wantT = 20.0
						elif c.gh.ph == 1 and c.lane == 0:
							c.want = 1
							c.wantT = 20.0
				var keep: Array = []
				for c: Car in cars:
					if c.gh != null and c.gh.ph == 2 and c.s > 0.15 * TL and c.s < 0.5 * TL:
						if c.node != null:
							c.node.queue_free()
					else:
						keep.append(c)
				cars = keep
		var dec: float = (REL1 if o_ctrl == 0 else BRK2) * 0.85
		if not quali and not solo:
			if raceT > WX.at:
				WX.at = 1e9
				WX.tgt = float(WX.to)
				toast("Empieza a llover" if WX.to == 1 else "Deja de llover: la pista se seca")
				if me != null and me.out == "" and not me.done:
					radio(("Empieza a llover: entra a por neumáticos de lluvia cuando lo veas claro" if me.ty < 3 else "Empieza a llover: llevas el neumático bueno") if WX.to == 1 else "Deja de llover: en un par de vueltas tocará poner liso", 5.5)
			WX.w += signf(WX.tgt - WX.w) * minf(absf(WX.tgt - WX.w), dt / 14.0)
			var pe := dt * 0.002 * minf(1.0, 200.0 / (laps * estLap())) * (1.0 + float(WX.w) * 1.5)
			for c: Car in cars:
				if c.ai and c.state == "slot" and not c.done:
					if c.err > 0.0:
						c.err -= dt
					elif not SC.on and randf() < pe * (1.0 + (90.0 - (float(c.st[3]) if c.st.size() > 3 else 80.0)) / 12.0):
						c.err = 1.0
						if c.load > 0.6 and randf() < 0.3:
							deslot(c, kAt(c.s, c.lat))
		for i in range(OIL.size() - 1, -1, -1):
			OIL[i].t -= dt
			if OIL[i].t <= 0.0:
				if OIL[i].get("node") != null:
					OIL[i].node.queue_free()
				OIL.remove_at(i)
		for i in range(DEB.size() - 1, -1, -1):
			DEB[i].t -= dt
			if DEB[i].t <= 0.0:
				if DEB[i].get("node") != null:
					DEB[i].node.queue_free()
				DEB.remove_at(i)
		decTick(dt)
		if SC.on:
			scTick(dt)
		if me != null and me.out != "" and resultTimer < 0.0:
			var all := true
			for c: Car in cars:
				if not (c.done or c.out != "" or c.state == "out"):
					all = false
					break
			if all:
				resultTimer = 1.5
		if me != null and me.tgt >= 0 and me.state == "slot" and not me.done and me.chg == 0:
			me.want = signi(me.tgt - me.lane)
			me.wantT = 40.0
			me.dbl = absi(me.tgt - me.lane) > 1
		for c: Car in cars:
			backToLine(c, dt)
			if c.state == "slot" and not c.done and (c.ai or auto_me):
				c.al = look(c, dec, (c.margin if c.ai else 0.95) * (1.7 if c.err > 0.0 else 1.0))
				aiTraffic(c)
	if KL.get("sp", "") == "drs" and phase == "race":
		var a: Array = []
		for c: Car in cars:
			if c.state == "slot" and not c.done:
				a.append(c)
		a.sort_custom(func(x: Car, y: Car): return x.s < y.s)
		var na := a.size()
		for k in na:
			var c: Car = a[k]
			var f: Car = a[(k + 1) % na]
			var d := fposmod(f.s - c.s, TL)
			c.drsOK = na > 1 and d > 0.0 and d < maxf(c.v, 120.0)
	for i in 3:
		for c: Car in cars:
			stepCar(c, dt / 3.0)
			if phase == "done":
				return
		pairs()
	if quali and me != null and me.started and not me.done and me.sq >= 0 and me.state == "slot":
		var k := mini(2, int(me.s / TL * 3.0))
		if k > me.sq:
			secDone(me.sq, raceT - me.sT0)
			me.sq = k
			me.sT0 = raceT
	if resultTimer >= 0.0:
		resultTimer -= dt
		if resultTimer < 0.0:
			showResults()
			return
	if me != null and me.out != "" and phase == "race" and not _ff:
		# si abandonas, el resto de la carrera pasa a cámara rápida
		_ff = true
		for i in 3:
			if phase == "race":
				tick(dt)
		_ff = false


func showResults() -> void:
	phase = "done"
	if _res_done:
		return
	_res_done = true
	finished.emit(order())


# ---------- radio del ingeniero ----------
func radio(m: String, d := 4.5) -> void:
	if RQ.size() < 3 and not _mute:
		RQ.append([m, d])


func decReset() -> void:
	RDQ.q = null
	RDQ.done = {}
	RDQ.rev = null
	RDQ.note = null
	RDQ.stuck = 0.0
	RDQ.n = 0
	var x = strat.get("wx")
	RDQ.fake = 0.25 + randf() * 0.4 if (x is Dictionary and int(x.w0) == 0 and float(x.at) >= 1.0 and float(x.p) >= 0.3 and randf() < 0.5) else -1.0
	radEnd = 0.0
	radio_on = false


## decisión por radio: dilema con dos salidas y cuenta atrás. fa: qué hacer si se elige la primera.
func ask(id: String, m: String, a: String, b: String, fa = null, rev := false, ra := "", rb := "") -> bool:
	if RDQ.q != null or RDQ.done.has(id) or me == null or me.done or me.out != "" or me.state != "slot" or quali or solo or mode == "test" or phase != "race" or finishOrder.size() > 0:
		return false
	RDQ.done[id] = 1
	RDQ.n += 1
	RDQ.q = {"id": id, "msg": m, "a": a, "b": b, "fa": fa, "rev": rev, "ra": ra, "rb": rb, "t": 10.0, "T": 10.0}
	RQ.clear()
	radEnd = 0.0
	radio_on = false
	sfx.emit("ask", 0.0)
	said.emit(m)
	return true


func answer(k: int) -> void:
	var q = RDQ.q
	if q == null or me == null:
		return
	RDQ.q = null
	radEnd = 0.0
	if k == 0 and q.fa != null:
		(q.fa as Callable).call()
	if q.rev:
		RDQ.rev = {"lap": me.laps + 2, "pos": order().find(me) + 1}
	radio((q.ra if q.ra != "" else "Recibido: box esta vuelta") if k == 0 else ((q.rb if q.rb != "" else "Recibido: seguimos en pista") if k == 1 else "Sin respuesta: seguimos en pista"), 3.0)


static func _pc(a: float, b: float) -> int:
	return int(round((a + randf() * (b - a)) / 5.0)) * 5


func decTick(dt: float) -> void:
	if me == null or quali or solo or phase != "race":
		return
	var q = RDQ.q
	if q != null:
		q.t -= dt
		if me.state != "slot" or me.done or me.out != "":
			RDQ.q = null
		elif q.t <= 0.0:
			answer(2)
		elif auto_me and q.t < q.T - 1.5:
			answer(0 if randf() < 0.5 else 1)
		return
	if RDQ.note != null and raceT > RDQ.note[0]:
		radio(RDQ.note[1], 4.5)
		RDQ.note = null
	RDQ.k += dt
	if RDQ.k < 0.5:
		return
	RDQ.k = 0.0
	var L := laps - me.laps
	var el := estLap()
	RDQ.stuck = RDQ.stuck + 0.5 if (not SC.on and me.gapA < 130.0 and me.state == "slot") else 0.0
	if me.pit >= 0 or me.state != "slot" or L < 2 or me.done or me.out != "":
		return
	if WX.at < 1e9 and WX.to == 1 and me.ty < 3 and raceT > WX.at - el * 0.9:
		ask("rain", "Radar: %d %% de lluvia en menos de una vuelta. ¿Montamos lluvia ya?" % _pc(55, 90), "BOX: LLUVIA", "SEGUIR", func(): me.pit = 3, true)
		return
	if RDQ.fake > 0.0 and WX.at >= 1e9 and WX.w < 0.1 and me.ty < 3 and raceT > RDQ.fake * laps * el:
		RDQ.fake = -1.0
		if ask("rain", "Radar: %d %% de lluvia en menos de una vuelta. ¿Montamos lluvia ya?" % _pc(40, 70), "BOX: LLUVIA", "SEGUIR", func(): me.pit = 3, true):
			RDQ.note = [raceT + el * 1.1, "Falsa alarma: la nube ha pasado de largo, no llueve"]
		return
	if WX.tgt == 0.0 and WX.w < 0.45 and WX.w > 0.05 and me.ty == 3:
		ask("dry", "La pista se está secando. ¿Montamos liso ya? Las primeras curvas serán delicadas", "BOX: LISO", "SEGUIR", func(): me.pit = bestTy(me), true)
		return
	if SC.on and SC.t > 1.5 and me.tw > 0.3 and L >= 3:
		ask("sc%d" % SC.n, "Neutralización: parar ahora cuesta menos tiempo. ¿Entramos a por neumáticos nuevos?", "BOX", "SEGUIR", func(): me.pit = 3 if WX.w > 0.55 else bestTy(me), true)
		return
	var planned: bool = me.plan != null and me.stops < me.plan.laps.size()
	if me.tw > 0.78 and L >= 3 and not planned and not SC.on:
		ask("wear", "Neumáticos muy gastados: vas a perder ritmo. ¿Paramos o aguantas hasta el final?", "BOX", "AGUANTO", func(): me.pit = 3 if WX.w > 0.55 else bestTy(me), true, "", "Recibido: cuida las tracciones y llegamos")
		return
	if planned and RDQ.stuck > el * 1.2 and int(me.plan.laps[me.stops]) > me.laps + 1 and me.tw > 0.25 and me.ahead != null:
		ask("under", "Llevas más de una vuelta detrás de " + me.ahead.name + ". ¿Adelantamos la parada para pasarle en boxes?", "BOX YA", "SEGUIR PLAN", func(): me.pit = int(me.plan.c[me.stops]), true, "", "Recibido: seguimos con el plan")
		return
	if fuelOn() and me.fm < -0.04 and me.map > 0 and me.laps >= 1:
		ask("fuel", "A este ritmo no llegamos de gasolina. ¿Pasamos a mapa de ahorro?", "AHORRO", "SIGO ASÍ", func(): me.map = 0, false, "Recibido: mapa de ahorro", "Recibido: tú decides cuándo levantar")


func radioTick() -> void:
	if RDQ.q != null:
		if phase != "race":
			RDQ.q = null
		return
	if radEnd > 0.0 and _now > radEnd:
		radio_on = false
		radEnd = 0.0
	if radEnd == 0.0 and RQ.size() > 0 and phase == "race":
		var q: Array = RQ.pop_front()
		radio_txt = q[0]
		radio_on = true
		radEnd = _now + float(q[1])
		sfx.emit("radio", 0.0)
		said.emit(radio_txt)


# al apagarse el semáforo: parte del tiempo. Al acabar cada vuelta: lo más relevante entre el de detrás, el de delante y tu ritmo.
func engStart() -> void:
	RQ.clear()
	if quali or solo or me == null or mode == "test":
		return
	if mode == "career":
		var O := order()
		for r: Car in O:
			if r.rival:
				radio("Tu rival %s sale P%d. Tú, P%d" % [r.name, O.find(r) + 1, O.find(me) + 1], 4.5)
				break
	var x = strat.get("wx")
	var pc: int = int(round(float(x.p) * 100.0)) if x is Dictionary else 0
	if x is Dictionary and float(x.at) < 1.0:
		var L := clampi(int(floor(float(x.at) * laps)) + 1, 1, laps)
		var a := maxi(1, L - 1)
		var b := mini(laps, L + 1)
		radio("Radar: %d %% de probabilidad de lluvia entre las vueltas %d y %d" % [maxi(pc, 40), a, b] if int(x.to) == 1 else "Radar: puede dejar de llover entre las vueltas %d y %d" % [a, b], 6.0)
	elif x is Dictionary and int(x.w0) == 1:
		radio("Radar: la lluvia no afloja, pista mojada toda la carrera", 5.5)
	elif pc > 0:
		radio("Radar: %d %% de lluvia, pero de momento no hay agua cerca" % pc, 5.5)
	else:
		radio("Cielo despejado, sin lluvia a la vista. Cuida los neumáticos", 5.0)


func _gsec(a: Car, b: Car) -> float:
	return (progress(a) - progress(b)) * TL / (VMAX * 0.77)


static func _f1(x: float) -> String:
	return "%.1f" % absf(x)


func engLap(t: float) -> void:
	if quali or solo or me.done or me.out != "":
		return
	if RDQ.rev != null and me.laps >= int(RDQ.rev.lap) and me.state == "slot":
		var a0: int = RDQ.rev.pos
		var b0 := order().find(me) + 1
		RDQ.rev = null
		radio("La decisión salió bien: de P%d a P%d" % [a0, b0] if b0 < a0 else ("La decisión nos ha costado: de P%d a P%d" % [a0, b0] if b0 > a0 else "Tras la decisión seguimos igual: P%d" % b0), 4.0)
	var O := order()
	var k := O.find(me)
	var A: Car = O[k - 1] if (k > 0 and O[k - 1].out == "" and O[k - 1].state != "out") else null
	var B: Car = O[k + 1] if (k + 1 < O.size() and O[k + 1].out == "" and O[k + 1].state != "out") else null
	var gA := _gsec(A, me) if A != null else 0.0
	var gB := _gsec(me, B) if B != null else 0.0
	var L := laps - me.laps
	var m := ""
	var fastest := me.laps > 1 and t == me.best
	if fastest:
		for c: Car in cars:
			if not (c == me or c.best < 0.0 or t <= c.best):
				fastest = false
				break
	if L == 1:
		m = "Última vuelta" + (": %s está a %s s, defiéndete" % [B.name, _f1(gB)] if (B != null and gB < 1.5) else (": %s está a %s s, a por él" % [A.name, _f1(gA)] if (A != null and gA < 1.5) else ": tráelo a casa"))
	elif SC.on or L < 1:
		m = ""
	elif B != null and me.eB == B and gB < 2.5 and me.egB - gB > 0.15:
		m = "%s te ha recortado %s s: lo tienes a %s" % [B.name, _f1(me.egB - gB), _f1(gB)]
	elif A != null and me.eA == A and gA < 4.0 and me.egA - gA > 0.15:
		m = "Le has recortado %s s a %s: está a %s" % [_f1(me.egA - gA), A.name, _f1(gA)]
	elif fastest:
		m = "Vuelta rápida de carrera: %.2f s" % t
	elif B != null and me.eB == B and gB - me.egB > 0.15:
		m = "Buen ritmo: le has sacado %s s a %s, lo tienes a %s" % [_f1(gB - me.egB), B.name, _f1(gB)]
	elif A != null and me.eA == A and gA - me.egA > 0.15:
		m = "%s se escapa: %s s más rápido que tú en esta vuelta" % [A.name, _f1(gA - me.egA)]
	elif me.eLast >= 0.0:
		m = "Vuelta en %.2f s: " % t + (_f1(me.eLast - t) + " s más rápido que la anterior" if t < me.eLast else _f1(t - me.eLast) + " s más lento que la anterior")
	me.eA = A
	me.egA = gA
	me.eB = B
	me.egB = gB
	me.eLast = t
	if m != "":
		radio(m)


## diferencia entre dos coches: en vueltas si es más de una, si no en segundos (distancia a ritmo medio)
func gapTxt(a: Car, b: Car) -> String:
	var d := progress(a) - progress(b)
	return "+%d v" % int(floor(d)) if d >= 1.0 else "+%.1f" % (d * TL / (VMAX * 0.77))


# ---------- clasificación en pista ----------
## Sectores de tu vuelta: morado si es el mejor de la sesión, verde si mejora tu mejor sector y amarillo si no
func secDone(i: int, t: float) -> void:
	var S = (TEST.ses if TEST != null else null) if mode == "test" else (QS if (QS != null and QS.get("live", 0) == 1) else null)
	var col := "g"
	if S is Dictionary:
		if not (S.get("pb") is Array):
			S["pb"] = []
		var pb: Array = S.pb
		while pb.size() < 3:
			pb.append(null)
		if t < float(S.best[i]):
			col = "p"
			S.best[i] = t
		elif pb[i] != null and t >= float(pb[i]):
			col = "y"
		if pb[i] == null or t < float(pb[i]):
			pb[i] = t
	var old := me.secOld and i == 0
	if old:
		me.secOld = false
	me.secT[i] = t
	var delta = null
	if S is Dictionary and S.get("ref") is Array:
		var d := 0.0
		for k in i + 1:
			d += float(me.secT[k]) - float(S.ref[k])
		delta = d
	if not _mute:
		sector.emit(i, t, col + (" old" if old else ""), delta)


# Dónde está cada rival en un momento de la sesión: sale de boxes, da su vuelta lanzada y vuelve. f: fracción de vuelta recorrida.
static func qPhase(S: Dictionary, di: int, T: float):
	var cache = S.get("cache")
	if not (cache is Dictionary) or not cache.has(di) or not S.rel.has(di):
		return null
	var L: float = cache[di]
	var r: float = S.rel[di]
	if L >= 399.0 or T < r - 1.45 * L or T > r + 0.1 * L:
		return null
	if T < r - L:
		return {"ph": 0, "f": 1.0 - (r - L - T) / L}
	if T < r:
		return {"ph": 1, "f": (T - (r - L)) / L}
	return {"ph": 2, "f": (T - r) / L}


func qGhost(di: int, f: float, ph: int) -> Car:
	var c := makeRival(di - 1)
	c.di = di
	c.gh = {"ph": ph, "kv": c.kv, "sk": c.skill}
	c.react = 0.0
	c.started = true
	c.lane = 1 + di % (NL - 1) if (ph == 1 and NL > 1) else 0
	c.lat = LAT[c.lane]
	c.s = fposmod(f, 1.0) * TL
	c.v = VMAX * 0.45
	if ph != 1:
		c.kv = c.gh.kv * 0.62
		c.skill = 0.8
	newMargin(c)
	_add_node(c)
	return c


# Tráfico durante tu intento: los rivales que en ese momento están rodando aparecen en pista
func qTraffic(first: bool) -> void:
	var S = QS
	if S == null or S.get("live", 0) != 1 or not (S.get("rel") is Dictionary) or not (S.get("cache") is Dictionary) or mode == "test":
		return
	if not (S.get("gh") is Dictionary):
		S["gh"] = {}
	var P := pitInfo()
	var far := func(s: float) -> bool:
		for o: Car in cars:
			if absf(wrapS(o.s - s)) <= 110.0:
				return false
		return true
	for di in S["in"]:
		di = int(di)
		if di == 0 or S.gh.has(di):
			continue
		var q = qPhase(S, di, S.clk)
		if q == null:
			continue
		var f: float = q.f
		if not first:
			if q.ph != 0:
				continue
			f = fposmod(P.sE + P.L, TL) / TL
		var ok: bool = far.call(f * TL)
		var k := 0
		while not ok and first and k < 6:
			f += 0.03
			ok = far.call(fposmod(f, 1.0) * TL)
			k += 1
		if not ok:
			continue
		S.gh[di] = 1
		cars.append(qGhost(di, f, q.ph))


# ---------- control del jugador ----------
func setTgt(l: int) -> void:
	if me == null or phase != "race" or me.done:
		return
	me.tgt = clampi(l, 0, NL - 1)


## teclado y gesto: pide un carril a la izquierda (-1) o a la derecha (+1)
func lane(d: int) -> void:
	if me != null and phase == "race" and me.state == "slot":
		setTgt((me.tgt if me.tgt >= 0 else me.lane) + d)


func request_lane(dir: int) -> void:
	lane(dir)


func press_box() -> void:
	if me != null and me.state != "pit":
		me.pit = -1 if me.pit >= 3 else me.pit + 1


func press_map() -> void:
	if me != null:
		me.map = (me.map + 1) % 3


func press_sp(on: bool) -> void:
	input.sp = on
	if on and me != null:
		me.spReq = true


# ---------- resultados ----------
func _car_res(c: Car) -> Dictionary:
	return {"di": c.di, "liv": c.liv, "name": c.name, "tag": c.tag, "ai": c.ai, "me": c == me, "out": c.out,
		"done": c.done, "laps": c.laps, "finishT": c.finishT, "pen": c.pen, "penW": c.penW.duplicate(), "best": c.best if c.best >= 0.0 else null,
		"last": c.last if c.last >= 0.0 else null, "led": c.led, "stops": c.stops, "deslots": c.deslots, "rival": c.rival, "dmg": c.dmg,
		"crI": c.crI, "hits": c.hits, "tl": c.tl, "ty": c.ty, "tw": c.tw, "fuel": c.fuel, "progress": progress(c), "state": c.state,
		"pitlog": c.pitlog.duplicate(true), "bx": c.bx, "time": ""}


## texto de tiempo de la tabla de resultados (tt de showResults): tiempo del ganador, diferencia, vueltas perdidas o motivo del abandono
func timeTxt(c: Car, k: int, win: Car) -> String:
	if c.out != "":
		return c.out
	var ft := func(x: Car) -> float: return x.finishT + x.pen
	var s := ""
	if k == 0:
		s = "%.2f s" % ft.call(c) if c.done else "en pista"
	elif c.done and win.done and c.laps == win.laps:
		s = "+%.2f" % (ft.call(c) - ft.call(win))
	elif c.done:
		s = "+%d v" % (win.laps - c.laps)
	elif win.done:
		var p := progress(c)
		var dn := maxi(0, laps - int(ceil(p + 1e-6)))
		s = "+%d v" % dn if dn > 0 else "+%.1f" % maxf(0.1, raceT + (ceil(p + 1e-6) - p) * TL / (VMAX * 0.77) - ft.call(win))
	else:
		s = "en pista"
	return s + (" +%d s" % c.pen if c.pen > 0 else "")


## todo lo que la web lee al terminar la carrera (showResults / careerRace), con los mismos nombres:
##   ord: coches en orden final (cada uno: di, liv, name, tag, ai, me, out ("" o motivo), time (texto de la tabla), done, laps, finishT, pen, penW, best, last, led, stops,
##        deslots, rival, dmg, crI, hits, tl, ty, tw, fuel, progress, state, pitlog [[vuelta, compuesto, segundos, raceT]…])
##   me: la entrada del jugador · pos: su puesto (1..) · win: la entrada del ganador · fb: di del autor de la vuelta rápida (-1 si no hay)
##   laps (opt.laps), raceT, FLB, maxLap, WX_w (WX.w), wx (strat.wx), SC_n (SC.n), gp (Q.t[0] o 0), Q, rv0, n (coches),
##   track, cls, mode, quali, solo, len (center.len), VMAX, strat {stops, plan}, time (tiempo de vuelta en clasificación/test o null),
##   ctx {gp, wet, sc}: lo que pide Career.raceResults(ord, ctx)
func result() -> Dictionary:
	var O := order()
	var ord: Array = []
	var mi := -1
	for c: Car in O:
		if c == me:
			mi = ord.size()
		var e := _car_res(c)
		e.time = timeTxt(c, ord.size(), O[0])
		ord.append(e)
	var fb := -1
	var fbt := 1e9
	for c: Car in O:
		if c.out == "" and c.best >= 0.0 and c.best < fbt:
			fbt = c.best
			fb = c.di
	var gp := 0
	if Q != null and Q.get("t") is Array and Q.t.size() > 0:
		gp = int(Q.t[0])
	return {"ord": ord, "me": ord[mi] if mi >= 0 else null, "pos": mi + 1, "win": ord[0] if ord.size() > 0 else null, "fb": fb,
		"laps": laps, "raceT": raceT, "FLB": FLB if FLB >= 0.0 else null, "maxLap": maxLap, "WX_w": float(WX.w), "wx": strat.get("wx"),
		"SC_n": int(SC.n), "gp": gp, "Q": Q, "rv0": rv0, "n": ord.size(), "track": o_track, "cls": int(cfg.get("cls", 0)), "mode": mode,
		"quali": quali, "solo": solo, "len": TL, "VMAX": VMAX, "strat": {"stops": strat.stops, "plan": strat.plan},
		"time": (me.last if (me != null and me.done and me.last >= 0.0) else null) if quali else null,
		"best": (me.best if (me != null and me.best >= 0.0) else null),
		"ctx": {"gp": gp, "wet": float(WX.w) > 0.5, "sc": int(SC.n)}}


## resumen de texto para las pruebas (--quit)
func summary() -> String:
	var O := order()
	var s := "circuito=%s cat=%s largo=%.0f u n=%d fase=%s t=%.1f vueltas=%d coches=%d clima w=%.2f (%s) SC=%d\n" % [track.info.name, KL.id, TL, n, phase, raceT, laps, cars.size(), float(WX.w), str(strat.get("wx")), int(SC.n)]
	var k := 0
	for c: Car in O:
		k += 1
		var pl := ""
		for p in c.pitlog:
			pl += " [v%d %s %.1fs]" % [p[0], str(TY[p[1]].n)[0], p[2]]
		s += "  P%-2d %-12s v=%d mejor=%s neum=%s %3d%% gas=%.2f paradas=%d%s pen=%d dmg=%.2f sal=%d %s\n" % [k, c.name, c.laps, ("%.2f" % c.best) if c.best >= 0.0 else "–", str(TY[c.ty].n)[0], int(round(100.0 - c.tw * 100.0)), c.fuel, c.stops, pl, c.pen, c.dmg, c.deslots, c.out if c.out != "" else c.state]
	if me != null:
		s += "  YO P%d vuelta %d mejor %.2f última %.2f plan=%s paradas=%s sanciones=%s FLB=%.2f pinchazos=%d\n  mis vueltas [n, t, desgaste, gasolina, neum]=%s\n" % [O.find(me) + 1, me.laps, me.best, me.last, str(me.plan), str(me.pitlog), str(me.penW), FLB, stats.punc, str(stats.laps)]
	return s


# ---------- dibujo ----------
## coche de seguridad con su barra de luces
func _make_sc() -> void:
	var box: AABB
	if cine and not sprite_meta("sc").is_empty():
		sc_node = build_sprite("sc", Color.WHITE, Color.WHITE, 4.9 * CAR_VIS)
		box = AABB(Vector3(-2.45, 0, -1), Vector3(4.9, float(sc_node.get_meta("h")), 2))
	else:
		var scene: PackedScene = load("res://assets/entorno/safety_car.glb")
		sc_node = build_car(scene, Color(0.8, 0.81, 0.83), Color(0.06, 0.06, 0.07), 4.9 * CAR_VIS)
		box = _aabb(sc_node, Transform3D.IDENTITY)
	for side in 2:
		var lamp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.09, 0.5)
		lamp.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.6, 0.05)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.55, 0.02)
		m.emission_energy_multiplier = 6.0
		lamp.material_override = m
		lamp.position = Vector3(box.get_center().x + 0.15, box.end.y + 0.03, (side - 0.5) * 0.52)
		sc_node.add_child(lamp)
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.6, 0.1)
		li.omni_range = 9.0
		li.light_energy = 2.5
		li.position = lamp.position + Vector3(0, 0.2, 0)
		sc_node.add_child(li)
		sc_bar.append([lamp, m, li])
	sc_node.visible = false
	add_child(sc_node)


func _xf(p: Vector3, yaw: float) -> Transform3D:
	var up := track.normal_at(p.x, p.z)
	var fw := Vector3(cos(yaw), 0, sin(yaw))
	var rt := fw.cross(up).normalized()
	fw = up.cross(rt)
	return Transform3D(Basis(-fw, up, -rt), p)


func _place_sc() -> void:
	if sc_node == null:
		return
	sc_node.visible = SC.on and SC.vis
	if not sc_node.visible:
		return
	var yaw := track.heading(SC.s * U)
	sc_node.transform = _xf(track.point(SC.s * U, SC.lat * U), yaw)
	_sprite_light(sc_node)
	# luces ámbar alternas
	var on := int(raceT / 0.22) % 2
	for k2 in sc_bar.size():
		var lit: bool = k2 == on
		(sc_bar[k2][1] as StandardMaterial3D).emission_energy_multiplier = 8.0 if lit else 0.3
		(sc_bar[k2][2] as OmniLight3D).light_energy = 3.0 if lit else 0.0


func _place_all(dt: float) -> void:
	for c: Car in cars:
		var n3: Node3D = c.node
		if n3 == null:
			continue
		var p: Vector3
		var yaw: float
		if c.state == "slot":
			p = track.point(c.s * U, c.lat * U)
			yaw = track.heading(c.s * U) + c.slip + c.yw
		elif c.state == "pit":
			p = track.point(c.s * U, c.lat * U)
			yaw = c.pth
		else:
			p = Vector3(c.pos.x, 0.0, c.pos.y)
			p.y = track.height(p.x, p.z)
			yaw = c.h
		n3.transform = _xf(p, yaw)
		c.yaw = yaw
		_sprite_light(n3)
		_wheels(c, dt)
		if fx != null and dt > 0.0:
			_effects(c, dt)
	_place_sc()
	_deco_sync()


# manchas de aceite, restos y marca de frenada, a la vista
var _mark: MeshInstance3D


func _flat_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _deco_sync() -> void:
	for o: Dictionary in OIL:
		if o.get("node") == null:
			var root := Node3D.new()
			var m := _flat_mat(Color(0.02, 0.02, 0.03, 0.6))
			var steps := int(ceil(float(o.len) * U / 2.5))
			for q in steps:
				var s: float = (float(o.s) + (q + 0.5) * float(o.len) / steps) * U
				var mi := MeshInstance3D.new()
				var pm := PlaneMesh.new()
				pm.size = Vector2(3.0, (20.0 + 6.0 * sin(q * 2.3)) * U)
				mi.mesh = pm
				mi.material_override = m
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.transform = _xf(track.point(s, float(o.lat) * U) + Vector3(0, 0.04, 0), track.heading(s))
				root.add_child(mi)
			root.set_meta("mat", m)
			add_child(root)
			o["node"] = root
		(o.node.get_meta("mat") as StandardMaterial3D).albedo_color.a = 0.6 * minf(1.0, float(o.t) / 25.0)
	for o: Dictionary in DEB:
		if o.get("node") == null:
			var root := Node3D.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = int(float(o.s) * 7.0)
			for q in 9:
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(rng.randf_range(0.15, 0.55), 0.06, rng.randf_range(0.1, 0.4))
				mi.mesh = bm
				var m := StandardMaterial3D.new()
				m.albedo_color = (o.col as Color) if q % 3 == 0 else Color(0.06, 0.06, 0.07)
				mi.material_override = m
				var s: float = (float(o.s) + rng.randf_range(-4.0, 32.0)) * U
				var p := track.point(s, (float(o.lat) + rng.randf_range(-9.0, 9.0)) * U) + Vector3(0, 0.05, 0)
				mi.transform = _xf(p, rng.randf() * TAU)
				root.add_child(mi)
			add_child(root)
			o["node"] = root
	# ayuda de frenada: una raya en tu carril donde hay que soltar
	if markS >= 0.0 and me != null:
		if _mark == null:
			_mark = MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(0.7, LSP * U * 0.86)
			_mark.mesh = pm
			_mark.material_override = _flat_mat(Color(1.0, 0.23, 0.19, 0.85))
			_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_mark)
		_mark.visible = true
		_mark.transform = _xf(track.point(markS * U, float(LAT[me.lane]) * U) + Vector3(0, 0.05, 0), track.heading(markS * U))
	elif _mark != null:
		_mark.visible = false


# ruedas (solo con coches 3D): giran según la velocidad y las delanteras giran el volante
func _wheels(c: Car, dt: float) -> void:
	if c.wheels.is_empty():
		return
	var v := c.v * U if (c.state == "slot" or c.state == "pit") else c.fv.length() * 0.5
	c.wspin = fmod(c.wspin + v / maxf(0.1, c.wheel_r) * dt, TAU)
	var want := 0.0
	if c.state == "slot":
		want = clampf(atan(kAt(c.s, c.lat) / U * CAR_LEN * 0.65) * 2.2, -0.45, 0.45) - c.yw - c.slip * 1.5
	c.steer = lerpf(c.steer, want, 1.0 - exp(-10.0 * dt))
	for w: Array in c.wheels:
		var wn: Node3D = w[0]
		var b := Basis(Vector3.FORWARD, -c.wspin)
		if w[2]:
			b = Basis(Vector3.UP, -c.steer) * b
		wn.transform = Transform3D(b, w[1])


# humo al derrapar y en la salida, polvo o humo al salirse, y cortina de agua con la pista mojada
func _effects(c: Car, dt: float) -> void:
	var p := c.node.position
	if p.distance_squared_to(fx.follow) > 180.0 * 180.0:
		return
	var dir := Vector3(cos(c.yaw), 0, sin(c.yaw))
	var rear := p - dir * CAR_LEN * 0.33
	var side := Vector3(-dir.z, 0, dir.x)
	var jit := func(r: float) -> Vector3: return Vector3(randf_range(-r, r), randf_range(0, r * 0.5), randf_range(-r, r))
	var fv3 := Vector3(c.fv.x, 0, c.fv.y)
	if c.smk > 0.0 and randf() < 30.0 * dt:
		# motor roto: humo gris saliendo de la parte de atrás
		fx.emit("smoke", rear + Vector3.UP * 0.6, fv3 * 0.3 + jit.call(0.8), 3.0, 0.8, 6.0, 0.45, Color(0.45, 0.45, 0.47))
	if c.state != "slot" and c.state != "pit":
		var sp := c.fv.length()
		if c.state == "off" and sp > 2.0 and randf() < 55.0 * dt:
			var i := track.idx(c.offS * U)
			var l := (p - track.point(c.offS * U, 0.0)).dot(Vector3(track.nx[i], 0, track.ny[i]))
			var dirt := absf(l) > track.half_w + 2.6
			var col := Color(0.58, 0.5, 0.39) if dirt else Color(0.88, 0.88, 0.9)
			fx.emit("smoke", rear + side * randf_range(-1, 1) + Vector3.UP * 0.3, fv3 * 0.3 + jit.call(1.5), 2.6, 1.0, 6.5, 0.6 if dirt else 0.4, col)
		return
	var vm := c.v * U
	var slide := clampf((c.load - 0.92) / 0.25, 0.0, 1.0) if c.sliding else 0.0
	var launch := 1.0 if phase == "race" and raceT < 1.4 and c.v < VMAX * 0.5 else 0.0
	# desde arriba el humo tapa el coche: solo un velo fino cuando derrapa de verdad o en la salida
	slide = clampf((slide - 0.45) / 0.55, 0.0, 1.0)
	var rate := 22.0 * slide + 10.0 * launch + (8.0 if (c.punc != 0 and c.v > 40.0) else 0.0)
	var w: float = WX.w
	if w > 0.2:
		rate *= 0.3
	if rate > 0.0 and randf() < rate * dt:
		var wp := rear + side * (0.9 if randf() < 0.5 else -0.9) + Vector3.UP * 0.25
		fx.emit("smoke", wp, dir * vm * 0.25 + jit.call(0.5), 1.3, 0.5, 2.4, 0.1 + 0.1 * slide, Color(0.92, 0.92, 0.94))
	if w > 0.2 and vm > 8.0:
		var r2 := 45.0 * w * (c.v / VMAX)
		var cnt := int(r2 * dt) + (1 if randf() < fmod(r2 * dt, 1.0) else 0)
		for q in cnt:
			var wp := p - dir * CAR_LEN * randf_range(0.45, 0.7) + side * randf_range(-0.9, 0.9) + Vector3.UP * randf_range(0.2, 0.9)
			fx.emit("spray", wp, dir * vm * 0.45 + side * randf_range(-1.8, 1.8) + Vector3.UP * randf_range(0.5, 2.0), randf_range(0.6, 1.1), 1.2, 5.0, 0.2 * w, Color(0.82, 0.85, 0.9))
