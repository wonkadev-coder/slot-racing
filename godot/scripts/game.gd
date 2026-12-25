extends Node
## Estado global del juego (autoload «Game»): datos de circuitos, categorías, equipos y pilotos, ajustes,
## opciones del Modo libre y cambio de pantalla con fundido. Los datos salen de la versión web (index.html):
## data/tracks.json (TRACKS), data/classes.json (CLASSES), data/teams.json (TEAMS) y data/drivers.json (DEFW, genWorld(20260)).

const U := 0.15
const CLASS_ORDER := [2, 3, 0, 4, 1]          # como en la web: Kart, Promoción, Fórmula 1, IndyCar, GT
const SPT := {"kart": 3, "f4": 3, "f1": 2, "gt": 2, "indy": 3}
const CATKEY := {"kart": "kart", "f4": "promo", "f1": "gp", "gt": "gt", "indy": "indy"}
# vueltas de la carrera completa: por circuito (F1 e IndyCar) o por categoría [vueltas, vuelta de referencia en s]
const FULLT := {1: 66, 17: 53, 18: 44, 19: 52, 20: 78, 21: 53, 22: 71, 23: 63, 36: 85, 31: 200, 32: 55, 37: 100, 33: 80, 34: 90, 35: 110, 27: 95}
const FULLC := {"kart": [25, 50], "f4": [22, 58], "gt": [32, 68], "f1": [60, 62], "indy": [85, 62]}
const DIST_N := ["3 vueltas", "5 vueltas", "25 %", "50 %", "100 %"]
const DIFF_N := {-1: "Ninguno", 0: "Fácil", 1: "Normal", 2: "Difícil"}
const GRID_N := {-1: "Qualy", 0: "1.º", 4: "5.º", 9: "10.º", 14: "15.º", 19: "20.º"}
const CYC := {"dist": [0, 1, 2, 3, 4], "diff": [-1, 0, 1, 2], "grid": [-1, 0, 4, 9, 14, 19], "wx": [0, 1, 2]}
const WX_N := ["Seco", "Lluvia", "Al azar"]
const ACC := Color("#e10600")

var tracks: Array = []
var classes: Array = []
var teams: Dictionary = {}
var drivers: Dictionary = {}
## ajustes (los mismos que la web)
var opt := {"lang": 0, "lvl": 1, "dist": 1, "ctrl": 0, "cam": 0, "aid": 1, "snd": 1, "rails": 0, "gfx": 0}
## Modo libre: distancia, rivales, posición de salida, circuito, categoría y equipo
var fr := {"dist": 1, "diff": 1, "grid": -1, "track": 10, "cls": 0, "car": 0, "wx": 0}
## la carrera que se va a correr (la rellena el menú)
var race_cfg := {}
## trayectoria importada de la web (mismo JSON que localStorage['slot.save'])
var sv = null
## pantalla de la trayectoria a la que hay que volver al cargar scenes/career.tscn ("Results", "Test"…; vacío = Career.entry())
var career_screen := ""

var _fade: ColorRect
var _lines := {}                               # circuitos ya calculados (solo la línea, sin geometría)

var f_xb: FontFile = load("res://assets/fonts/BarlowCondensed-ExtraBold.ttf")
var f_sb: FontFile = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
var f_b: FontFile = load("res://assets/fonts/Barlow-SemiBold.ttf")


func _ready() -> void:
	tracks = _json("res://data/tracks.json")
	classes = _json("res://data/classes.json")
	teams = _json("res://data/teams.json")
	drivers = _json("res://data/drivers.json")
	_load()
	var cl := CanvasLayer.new()
	cl.layer = 100
	add_child(cl)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.025, 0.035, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_fade)


func _json(p: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


# ---------- guardado ----------
func _load() -> void:
	var d = _json_user("user://ajustes.json")
	if d is Dictionary:
		for k in d.get("opt", {}):
			opt[k] = int(d.opt[k])
		for k in d.get("fr", {}):
			fr[k] = int(d.fr[k])
	fr.track = clampi(fr.track, 0, tracks.size() - 1)
	fr.cls = clampi(fr.cls, 0, classes.size() - 1)
	fr.car = clampi(fr.car, 0, team_list(fr.cls).size() - 1)
	var s = _json_user("user://partida.json")
	if s is Dictionary and s.get("v", 0) == 1:
		sv = s


func _json_user(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(p))


func save() -> void:
	var f := FileAccess.open("user://ajustes.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"opt": opt, "fr": fr}))
	if sv != null:
		var g := FileAccess.open("user://partida.json", FileAccess.WRITE)
		if g:
			g.store_string(JSON.stringify(sv))


var _en = null


## texto en el idioma elegido: en español se devuelve tal cual; en inglés se busca en el mismo diccionario que usa la web
func T(s: String) -> String:
	if int(opt.get("lang", 0)) == 0 or s == "":
		return s
	if _en == null:
		_en = _json("res://data/en.json")
		if not (_en is Dictionary):
			_en = {}
	var t := s.strip_edges()
	if _en.has(t):
		return s.replace(t, _en[t])
	return s


## importa la partida de la web (el mismo texto que acepta «Importar partida» allí)
func import_save(txt: String) -> String:
	# como en la web: vale el texto entero aunque lleve algo antes o después de las llaves
	var a := txt.find("{")
	var b := txt.rfind("}")
	var d = JSON.parse_string(txt.substr(a, b - a + 1)) if a >= 0 and b > a else null
	if not (d is Dictionary) or d.get("v", 0) != 1 or not d.has("cat"):
		return "El código no es una partida válida."
	sv = d
	save()
	return ""


# ---------- datos ----------
func cls(i: int = -1) -> Dictionary:
	return classes[fr.cls if i < 0 else i]


func team_list(ci: int = -1) -> Array:
	return teams[cls(ci).id]


func team_drivers(ci: int, ti: int) -> Array:
	var id: String = cls(ci).id
	var sp: int = SPT[id]
	var w: Array = drivers.get(CATKEY[id], [])
	return w.slice(ti * sp, ti * sp + sp)


func drv_avg(d: Array) -> int:
	return int(round((float(d[2]) + float(d[3]) + float(d[4]) + float(d[5])) / 4.0))


func line(ti: int) -> Track:
	if not _lines.has(ti):
		var t := Track.new()
		t.build_line(tracks[ti])
		_lines[ti] = t
	return _lines[ti]


## vuelta aproximada (como la web: largo / (punta × 0,86))
func est_lap(ti: int, ci: int) -> float:
	return line(ti).length / (float(cls(ci).vmax) * U * 0.86)


func track_wear(ti: int, ci: int) -> float:
	var t := line(ti)
	var q := 0
	for i in t.n:
		if absf(t.k[i]) > 1.0 / (260.0 * U):
			q += 1
	var f := float(q) / t.n
	if cls(ci).id == "kart":
		return clampf(0.35 + (f - 0.24) * 6.0, 0.4, 1.1)
	return clampf(0.3 + f * 5.5, 0.3, 1.45)


func lvl_name(v: float) -> String:
	return "alto" if v > 1.05 else ("bajo" if v < 0.65 else "medio")


func full_laps(ti: int, ci: int) -> int:
	var id: String = cls(ci).id
	if (id == "f1" or id == "indy") and FULLT.has(ti):
		return FULLT[ti]
	var fc: Array = FULLC[id]
	return int(round(fc[0] * clampf(fc[1] / est_lap(ti, ci), 0.8, 1.25)))


func race_laps(d: int, ti: int, ci: int) -> int:
	if d < 2:
		return [3, 5][d]
	return maxi(3, int(round(full_laps(ti, ci) * [0.25, 0.5, 1.0][d - 2])))


## prepara la carrera del Modo libre y va a la parrilla
func start_free() -> void:
	race_cfg = {
		"mode": "free", "track": fr.track, "cls": fr.cls, "team": fr.car,
		"laps": race_laps(fr.dist, fr.track, fr.cls), "diff": fr.diff, "grid": fr.grid,
		# clima: al azar llueve una de cada cuatro carreras
		"rain": fr.wx == 1 or (fr.wx == 2 and randf() < 0.25),
	}
	save()
	goto("res://scenes/main.tscn")


# ---------- pantallas ----------
func goto(path: String) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.22)
	tw.tween_callback(func(): get_tree().change_scene_to_file(path))
	tw.tween_interval(0.12)
	tw.tween_property(_fade, "color:a", 0.0, 0.35)


# ---------- estilo común de la interfaz ----------
func glass(radius := 14, alpha := 0.82, border := 0.1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.08, 0.1, alpha)
	s.set_corner_radius_all(radius)
	s.border_color = Color(1, 1, 1, border)
	s.set_border_width_all(1)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	return s


func label(txt: String, size: int, font: FontFile = null, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font if font else f_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l
