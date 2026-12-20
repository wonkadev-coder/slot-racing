extends Node
## Trayectoria · base: datos, constantes y utilidades (portado de index.html). Lo heredan career_world.gd y career.gd.
## La partida es Game.sv (misma forma que SV en la web). Aquí se accede con SV y con g("campo", valor_por_defecto).

const U := 0.15
const SPT := {"kart": 3, "promo": 3, "gp": 2, "gt": 2, "indy": 3}
const CATCLS := {"kart": "kart", "promo": "f4", "gp": "f1", "gt": "gt", "indy": "indy"}
const WCATS := ["kart", "promo", "gp", "gt", "indy"]
const PROC := ["gp", "gt", "indy"]
const NR := 6
const RET := 40
const PTS := [25, 18, 15, 12, 10, 8, 6, 4, 2, 1]
const PTSC := {"kart": [25, 20, 16, 13, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1], "promo": PTS, "gp": PTS, "gt": PTS,
	"indy": [50, 40, 35, 32, 30, 28, 26, 24, 22, 20, 19, 18, 17, 16, 15, 14, 13, 12, 11, 10]}
const BON := {"kart": {"pole": 2, "fl": 1}, "promo": {"pole": 2, "fl": 1, "top": 10}, "gp": {}, "gt": {"pole": 1}, "indy": {"pole": 1, "led": 1, "most": 2}}
const LAPS := {"kart": 5, "promo": 8, "gp": 10, "gt": 10, "indy": 10}
const CATS := {
	"kart": {"name": "Karting", "trk": [8, 3, 4, 9, 6, 5, 2, 7], "cls": 2, "kv": 1, "sk": [0.74, 0.94], "next": ["promo"], "info": "Donde empieza todo"},
	"promo": {"name": "Fórmula de promoción", "trk": [10, 11, 12, 13, 14, 15, 16], "cls": 3, "kv": 1, "sk": [0.78, 0.96], "next": ["gp", "gt", "indy"], "info": "Tu primer monoplaza"},
	"gp": {"name": "Fórmula 1", "trk": [1, 17, 18, 19, 20, 21, 22, 23], "cls": 0, "kv": 1, "sk": [0.86, 1.0], "next": [], "info": "La cima de los monoplazas"},
	"gt": {"name": "GT", "trk": [24, 25, 26, 27, 28, 29, 30, 18], "cls": 1, "kv": 1, "sk": [0.86, 1.0], "next": [], "info": "Resistencia y turismos"},
	"indy": {"name": "IndyCar", "trk": [36, 31, 32, 37, 33, 34, 35, 27], "cls": 4, "kv": 1, "sk": [0.86, 1.0], "next": [], "info": "Óvalo y circuitos americanos"}}
const UPS := [["m", "Motor", "Más velocidad punta: rinde en circuitos de rectas largas"], ["a", "Aerodinámica", "Más agarre en curvas rápidas"],
	["c", "Chasis", "Más agarre en curvas lentas"], ["t", "Tracción", "Acelera antes al salir de las curvas: rinde en circuitos de parar y arrancar"]]
const UPK := ["m", "a", "c", "t"]
const ZCOL := {"m": "#ff3b30", "a": "#2ea8ff", "c": "#ffd400", "t": "#2fd16b"}
const CKT := {"m": ["rectas largas", "Velocidad en las rectas"], "a": ["curvas rápidas", "Agarre en curvas rápidas"],
	"c": ["curvas lentas", "Agarre en curvas lentas"], "t": ["parar y arrancar", "Salida de las curvas"]}
const REQ := {"kart": 74, "promo": 79, "gp": 88, "gt": 85, "indy": 86}
const SALB := {"kart": 6000, "promo": 45000, "gp": 1800000, "gt": 350000, "indy": 800000}
const PSN := {"promo": 1, "gp": 2, "gt": 2, "indy": 2}
const POPP := {"m": "a", "a": "m", "c": "t", "t": "c"}
const PDN := {"m": "Motor", "a": "Aerodinámica", "c": "Chasis", "t": "Tracción", "eq": "Equilibrado"}
const LVL := [0.0, 0.03, 0.05]
const PACE := [-0.004, 0.005, 0.012]
const DISTN := ["3 vueltas", "5 vueltas", "25 %", "50 %", "100 %"]
const CATSHORT := {"kart": "Karting", "promo": "Promoción", "gp": "F1", "gt": "GT", "indy": "IndyCar"}
const CN := {"kart": "Kart", "promo": "Promo", "gp": "F1", "gt": "GT", "indy": "Indy"}
const PK := ["Paddock", "En racha", "Retirada", "Rumor", "Oficial", "Mercado", "Sobre ti"]
## estilo de vida: [clave, nombre, precio, descripción, afición, equipo]
const LIFE := [["sim", "Simulador", 40000, "+0,5 de valoración al empezar cada temporada", 0, 0], ["fis", "Preparador físico", 150000, "El declive por la edad empieza dos años más tarde", 0, 0],
	["man", "Mánager", 300000, "Negocia tus contratos: sueldos un 15 % más altos", 0, 0], ["car", "Deportivo", 450000, "Afición +5", 5, 0],
	["fun", "Fundación benéfica", 600000, "Afición +8 y equipo +5", 8, 5], ["ati", "Ático en la costa", 2500000, "Afición +10", 10, 0],
	["yat", "Yate", 9000000, "Afición +15, pero el equipo cree que te distraes: equipo −6", 15, -6]]
const LCH := {"sim": ["+0,5 valoración / temporada"], "fis": ["Declive 2 años más tarde"], "man": ["Sueldos +15 %"]}
## patrocinadores personales: [nombre, sector, afición mínima, pago, objetivo, prima]
const PSP := [["Pixela", "videojuegos", 0, 0.5, "fin", 0.5], ["Voltio", "bebida energética", 0, 0.7, "tm", 0.8], ["Brava", "ropa deportiva", 8, 0.9, "pts", 0.8],
	["Nimbus", "gafas de sol", 15, 1.1, "pts", 1.0], ["Lumen", "internet", 20, 1.3, "tm", 1.0], ["Ruta 9", "ropa", 25, 1.6, "top5", 1.2], ["Krono", "relojes", 35, 2.2, "pod", 1.5],
	["Atlas Bank", "banca", 45, 3.2, "pts", 0.6], ["Zenit Pay", "pagos", 50, 3.6, "top5", 1.0], ["Solaris", "energía", 58, 4.6, "pod", 1.2], ["Orbia", "telefonía", 65, 5.4, "win", 2.5],
	["Aerolink", "aerolínea", 72, 6.5, "win", 2.0]]
const POBJ := {"fin": "acabar la carrera", "pts": "puntuar", "tm": "ganar a tu compañero", "top5": "acabar entre los cinco primeros", "pod": "subir al podio", "win": "ganar la carrera"}
const TRKNAT := ["", "ES", "ES", "IT", "BE", "IT", "FR", "GB", "ES", "ES", "ES", "PT", "IT", "GB", "FR", "DE", "BE", "IT", "BE", "GB", "MC", "JP", "BR", "IT", "DE", "US", "AU",
	"US", "US", "US", "US", "US", "US", "US", "US", "US", "US", "US"]
const NATCOL := {"ES": ["#ffc400", "#c60b1e", "#c60b1e"], "GB": ["#ffffff", "#012169", "#c8102e"], "FR": ["#ffffff", "#0055a4", "#ef4135"], "IT": ["#ffffff", "#009246", "#ce2b37"],
	"DE": ["#dd0000", "#111111", "#ffce00"], "PT": ["#da291c", "#046a38", "#ffd700"], "JP": ["#bc002d", "#ffffff", "#ffffff"], "BR": ["#ffdf00", "#009c3b", "#002776"],
	"US": ["#ffffff", "#3c3b6e", "#b22234"], "AU": ["#ffffff", "#00008b", "#e4002b"]}
## países que se pueden elegir (la web los ordena por nombre)
const NATS0 := [["ES", "España"], ["MX", "México"], ["AR", "Argentina"], ["CO", "Colombia"], ["CL", "Chile"], ["BR", "Brasil"], ["US", "EE. UU."], ["GB", "Reino Unido"], ["FR", "Francia"],
	["IT", "Italia"], ["DE", "Alemania"], ["NL", "Países Bajos"], ["PT", "Portugal"], ["JP", "Japón"], ["AU", "Australia"], ["FI", "Finlandia"], ["BE", "Bélgica"], ["MC", "Mónaco"],
	["CH", "Suiza"], ["AT", "Austria"], ["SE", "Suecia"], ["DK", "Dinamarca"], ["NO", "Noruega"], ["PL", "Polonia"], ["IE", "Irlanda"], ["CA", "Canadá"], ["VE", "Venezuela"], ["PE", "Perú"],
	["UY", "Uruguay"], ["EC", "Ecuador"], ["NZ", "Nueva Zelanda"], ["CN", "China"], ["IN", "India"], ["TH", "Tailandia"], ["KR", "Corea del Sur"], ["ZA", "Sudáfrica"], ["MA", "Marruecos"], ["TR", "Turquía"]]
const NATX := {"RS": "Serbia", "BG": "Bulgaria", "HU": "Hungría", "CZ": "Chequia", "NG": "Nigeria"}
const NATSUR := {"JP": "Ito Kato Kobayashi Nakano Sato Takeda Yamada Tanaka Hoshino Imai Ishikawa Nakamoto",
	"DE": "Bauer Becker Fischer Haas Hoffman Klein Lange Meier Schmitt Weber Adler Albrecht Baumann Engel Hartmann Keller Kessel Kramer Reinhardt Voss", "AT": "Gruber",
	"FR": "Blanc Fabre Girard Martel Moreau Beaumont Delacroix Dorval Duval Leclair Lemaire Morel", "IT": "Amato Bellini Conti Marchetti Ricci Romano Bianchini Falcone Fontana Lazzari Rinaldi Rossetti Santoro",
	"BR": "Barros Borges Farias Marques Nunes Carvalho Ferreira Oliveira Pereira Tavares", "PT": "Pinto Silva Duarte Costa",
	"GB": "Ashcroft Dawson Ellis Greaves Hayes Holloway Irving Jennings Mercer Prescott Ramsey Stroud Sutton Thackeray Whitaker Whitlock Hask", "US": "Abbott Brennan Calloway Foster Grayson Jacobs Lawson Nolan Odell Parker",
	"AU": "Mackenzie", "IE": "Gallagher Halloran", "SE": "Ekstrom Lindqvist Nyberg Svensson", "DK": "Eriksen Rasmus", "NL": "Jansen",
	"RS": "Dragovic", "BG": "Ivanov Petrov", "HU": "Kovacs", "PL": "Kowalski", "CZ": "Novak", "NG": "Okafor"}
const HCOL := ["#e10600", "#ff7a00", "#ffd400", "#2fd16b", "#00b8c4", "#1f6bff", "#7a2cff", "#ff3fa4", "#f3f4f6", "#16181c"]
const HPAT := ["Liso", "Franja", "Llamas", "Rayo", "Diagonal", "Cuadros", "Estrellas", "Olas", "Bandera", "Degradado", "Mitades", "Banda", "3 franjas", "Chevron", "Flecha", "Rombos", "Lunares",
	"Cebra", "Sol", "Corona", "Garras", "Bañado", "Cometa", "Tablero", "Camuflaje", "Láser", "Escudo", "Diagonal 2"]
const HVIS := [["Oscura", "#11141a", "#3b4250"], ["Azul", "#0b2a5c", "#5fb7ff"], ["Dorada", "#5a3c00", "#ffcf4a"], ["Iridio", "#3a0f55", "#ff6ad5"], ["Verde", "#0c3b22", "#59e08a"],
	["Roja", "#4a0808", "#ff5a4a"], ["Naranja", "#5a2600", "#ff9a3c"], ["Plata", "#3c424c", "#eef2f7"], ["Clara", "#5b6f84", "#dff1ff"], ["Cian", "#063c44", "#4be3f0"],
	["Morada", "#24104f", "#a98bff"], ["Rosa", "#4f0f33", "#ff8fc8"], ["Limón", "#4f4500", "#fff06a"]]
const NSTY := ["Clásico", "Recto", "Círculo", "Placa", "Rombo", "Sombra", "Borde", "Escudo", "Franja", "Anillo"]
const HS := {"kart": 1964, "promo": 2014, "gp": 1950, "gt": 1997, "indy": 1996}
const OLDT := {"gp": ["Scuderia Tiberina", "Écurie Bleue", "Lancaster Motors", "Bergmann Rennsport", "Team Albion", "Equipe Solane", "Castellane GP", "Marlow Engineering", "Northfield Racing", "Vittoria Corse", "Team Kyoto", "Arden Grand Prix"],
	"gt": ["Viper Lane Racing", "Scuderia Adriatica", "Team Lorraine", "Hartmann Motorsport", "Silverline GT", "Alba Endurance"],
	"indy": ["Heartland Racing", "Hoosier Speed", "Great Lakes Racing", "Riverside Autosport", "Canyon Motorsports", "Lone Star Speed"],
	"kart": ["Kart Vesubio", "Tifón Kart", "Ventisca Kart", "Lombarda Kart", "Kart Tirreno", "Rhein Kart", "Mistral Karting", "Boreal KT", "Scirocco Kart", "Ponent Kart", "Kart Meseta", "Kart Levante"], "promo": []}
const PQ := [["Coche perfecto y carrera redonda. Hoy no había quien nos ganara", "He sufrido con los neumáticos al final, pero la victoria es nuestra", "Gracias al equipo: llevamos semanas trabajando para esto"],
	["Segundo sabe a poco, pero son puntos importantes", "Me ha faltado una vuelta para atacar al líder", "Hemos dado un paso adelante: la victoria llegará"],
	["Subir al podio con este coche es un premio", "Carrera durísima: me quedo con el trofeo y con los puntos", "No tenía ritmo para más, hay que seguir mejorando"]]
const INI := "ABCDEFGJLMPRST"

var SURN: PackedStringArray = "Abad Aguirre Alonso Amato Andrade Aranda Baeza Barros Bauer Becker Bellini Benítez Blanc Borges Bosch Bravo Caballero Calvo Campos Cano Carrasco Castro Cervera Chávez Conti Costa Cruz Dalmau Dávila Delgado Díaz Domingo Duarte Escobar Espinosa Estrada Fabre Farias Fischer Flores Fuentes Galán Gallego Gil Giménez Girard Gómez Guerra Haas Heras Herrero Hidalgo Hoffman Iglesias Ito Jiménez Kato Klein Kobayashi Lange Lara Leal León Llorente Lozano Luna Maldonado Marchetti Marín Marques Martel Medina Meier Méndez Mendoza Molina Montes Mora Moreau Muñoz Nakano Navas Nieto Nunes Ochoa Olmos Ortiz Pacheco Palacios Pardo Paredes Pascual Peña Peralta Pinto Prieto Ramos Rey Ricci Rivas Robles Roca Rojas Romano Rubio Ruiz Sáez Salas Salvador Sanz Sato Schmitt Segura Serra Silva Simón Soto Suárez Takeda Toledo Torres Trujillo Uribe Valero Varela Vega Vera Vidal Villar Weber Yamada Zamora Zapata".split(" ")
var NATS: Array = []                  # NATS0 ordenado por nombre
var NATM := {}                        # apellido → país
var CAR0 := {}                        # coche de serie de cada equipo (para deshacer applyTC)
var DEFW := {}                        # mundo fijo del Modo libre: genWorld(20260)

## la partida (Game.sv). null si no hay
var SV:
	get:
		return Game.sv
	set(v):
		Game.sv = v

## generador de números al azar: por defecto randf(); en las pruebas se pone uno con semilla (rng(n)) para comparar con la web
var rnd_fn: Callable = Callable()
## simulador de vuelta de la carrera real, si otro módulo lo ofrece: func(ti, ci, skill, perf) -> segundos. Si no, se usa una estimación propia
var lap_fn: Callable = Callable()
## nombres de sección elegidos en las pantallas (como SG en la web); no se guarda
var SG := {}
## test en marcha (como TEST en la web)
var TEST = null
var rv0: Array = []                   # rivales que tenías al empezar la carrera
var lastSpW = null                    # patrocinadores cuyo objetivo cumpliste en la última carrera: [nombres, dinero]
var _prof := {}
var _ach: Array = []
var _seen = null                      # la partida ya revisada (migrate, números enteros…)


func R() -> float:
	return rnd_fn.call() if rnd_fn.is_valid() else randf()


func ri(a: int, b: int) -> int:
	return a + int(floor(R() * (b - a + 1)))


## generador con semilla idéntico al de la web (mulberry32): mismos números
func rng(seed_v: int) -> Callable:
	var st := [seed_v & 0xFFFFFFFF]
	return func() -> float:
		st[0] = (st[0] + 0x6D2B79F5) & 0xFFFFFFFF
		var a: int = st[0]
		var t: int = _imul(a ^ (a >> 15), 1 | a)
		t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t
		return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


func _imul(a: int, b: int) -> int:
	a &= 0xFFFFFFFF
	b &= 0xFFFFFFFF
	return ((a & 0xFFFF) * b + ((((a >> 16) * b) & 0xFFFF) << 16)) & 0xFFFFFFFF


## Math.round de JavaScript (los medios hacia arriba, también en negativo)
func rnd(x: float) -> int:
	return int(floor(x + 0.5))


func c99(v) -> int:
	return int(clamp(v, 50, 99))


func c100(v) -> Variant:
	return clamp(v, 0, 100)


## Array.sort de JavaScript (V8, listas de menos de 64: inserción binaria): mismo orden y mismas comparaciones, por si el comparador usa el azar.
## cmp(a, b) devuelve un número: negativo si a va antes.
func jsort(a: Array, cmp: Callable) -> Array:
	var n := a.size()
	if n < 2:
		return a
	var run := 2
	var desc: bool = cmp.call(a[1], a[0]) < 0
	var prev = a[1]
	var idx := 2
	while idx < n:
		var cur = a[idx]
		var o = cmp.call(cur, prev)
		if desc:
			if o >= 0:
				break
		elif o < 0:
			break
		prev = cur
		run += 1
		idx += 1
	if desc:
		var lo := 0
		var hi := run - 1
		while lo < hi:
			var tmp = a[lo]
			a[lo] = a[hi]
			a[hi] = tmp
			lo += 1
			hi -= 1
	for start in range(run, n):
		var left := 0
		var right := start
		var pivot = a[start]
		while left < right:
			var mid := left + ((right - left) >> 1)
			if cmp.call(pivot, a[mid]) < 0:
				right = mid
			else:
				left = mid + 1
		var p := start
		while p > left:
			a[p] = a[p - 1]
			p -= 1
		a[left] = pivot
	return a


# ---------- acceso a la partida ----------
func g(k: String, d = null) -> Variant:
	var v = Game.sv.get(k)
	return d if v == null else v


func on(k: String) -> bool:
	var v = Game.sv.get(k)
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return v != ""
	return true


## elemento i de la ficha de un piloto (0 si falta: las fichas crecen según hace falta)
func dg(d: Array, i: int) -> Variant:
	return 0 if i >= d.size() or d[i] == null else d[i]


func dnull(d: Array, i: int) -> bool:
	return i >= d.size() or d[i] == null


func dset(d: Array, i: int, v) -> void:
	while d.size() <= i:
		d.append(null)
	d[i] = v


func aset(a: Array, i: int, v) -> void:
	while a.size() <= i:
		a.append(null)
	a[i] = v


## convierte en enteros los números sin decimales (al leer JSON en Godot todo son float)
func norm(v) -> Variant:
	if v is float:
		return int(v) if v == floor(v) and absf(v) < 1e15 else v
	if v is Array:
		for i in v.size():
			var x = v[i]
			if x is float or x is Array or x is Dictionary:
				v[i] = norm(x)
		return v
	if v is Dictionary:
		for k in v.keys():
			var x = v[k]
			if x is float or x is Array or x is Dictionary:
				v[k] = norm(x)
		return v
	return v


func T(s: String) -> String:
	return Game.T(s)


# ---------- datos básicos ----------
func TEAMS(cat: String) -> Array:
	return Game.teams[CATCLS[cat]]


func catTeams() -> Array:
	return TEAMS(SV.cat)


func clsIdx(cat: String) -> int:
	return int(CATS[cat].cls)


func tOf(cat: String, sx: int) -> int:
	return sx / int(SPT[cat])


func nSeat(cat: String) -> int:
	return TEAMS(cat).size() * int(SPT[cat])


func NCARS(cat: String = "") -> int:
	return nSeat(SV.cat if cat == "" else cat)


func dAvg(d: Array) -> int:
	return rnd((d[2] + d[3] + d[4] + d[5]) / 4.0)


func tier(t: Dictionary) -> int:
	var c = t.get("car")
	return int(c[0] + c[1] + c[2] + c[3]) if c is Array else 0


func catName(c: String) -> String:
	return CATS[c].name


func dTag(d: Array, cat: String) -> String:
	if d[8] <= 1 and cat != "kart":
		return "Rookie"
	if (cat == "gp" or cat == "gt" or cat == "indy") and (d[1] >= 34 or (d[7] >= 2 and d[8] >= 4)):
		return "Histórico"
	return "" if cat == "kart" or cat == "promo" else "Consolidado"


func baseUp(t: Dictionary) -> Dictionary:
	var c = t.get("car")
	return {"m": int(c[0]), "a": int(c[1]), "c": int(c[2]), "t": int(c[3])} if c is Array else {"m": 0, "a": 0, "c": 0, "t": 0}


func upSum(u: Dictionary) -> int:
	return int(u.get("m", 0)) + int(u.get("a", 0)) + int(u.get("c", 0)) + int(u.get("t", 0))


func perfOf(u: Dictionary) -> Dictionary:
	return {"kv": 1 + 0.0032 * u.get("m", 0), "kaF": 1 + 0.05 * u.get("a", 0), "kaS": 1 + 0.05 * u.get("c", 0), "kc": 1 + 0.13 * u.get("t", 0)}


func rankOf(cat: String) -> Array:
	var tt := TEAMS(cat)
	var a := range(tt.size())
	return jsort(a, func(x, y): return (tier(tt[y]) - tier(tt[x])) if tier(tt[y]) != tier(tt[x]) else x - y)


func SKF(v) -> float:
	return 0.84 + (v - 60) * 0.0045


## 1.234.567 € · 1,25 M€
func eur(n) -> String:
	var v := rnd(float(n))
	if absi(v) >= 1000000:
		return ("%.2f" % (v / 1e6)).replace(".", ",") + " M€"
	var s := str(absi(v))
	var o := ""
	while s.length() > 3:
		o = "." + s.substr(s.length() - 3) + o
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + o + " €"


## redondea a dos cifras significativas
func r2(n) -> int:
	var q := pow(10.0, maxf(0.0, floor(log(maxf(1.0, n)) / log(10.0) + 1e-12) - 1))
	return int(rnd(n / q) * q)


func fx1(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


func flag(c: String) -> String:
	var s := ""
	for i in c.length():
		s += String.chr(0x1F1E6 + c.unicode_at(i) - 65)
	return s


func natOf(n: String) -> String:
	var b: String = n.split(" ")[0] if n != "" else ""
	if NATM.has(b):
		return NATM[b]
	var h := 0
	for i in b.length():
		h = (h * 31 + _cu(b, i)) & 0xFFFFFFFF
	return ["ES", "ES", "ES", "MX", "AR", "CO", "CL", "ES", "MX", "AR", "VE", "PE", "UY"][h % 13]


## código UTF-16 de un carácter (los nombres del juego no usan pares sustitutos)
func _cu(s: String, i: int) -> int:
	return s.unicode_at(i)


func natName(c: String) -> String:
	for x in NATS0:
		if x[0] == c:
			return x[1]
	return NATX.get(c, c)


## casco de un piloto del mundo, fijo para su nombre: {a, b, c (colores), p (dibujo), v (visera)}
func drvHelm(n: String) -> Dictionary:
	if SV != null and n == SV.name:
		return myHelm()
	var h := 7
	for i in n.length():
		h = (h * 33 + _cu(n, i)) & 0xFFFFFFFF
	var a := h % 10
	var b := (a + 1 + (h >> 4) % 9) % 10
	var c := (h >> 9) % 10
	return {"a": HCOL[a], "b": HCOL[b], "c": HCOL[8 if c == a else c], "p": (h >> 13) % HPAT.size(), "v": (h >> 18) % HVIS.size()}


func myHelm() -> Dictionary:
	var h = g("helm")
	if h == null:
		var t: Dictionary = catTeams()[SV.liv]
		h = {"a": t.c2 if t.c3 == "#ffffff" else t.c3, "b": t.col, "c": "#f3f4f6", "p": 1, "v": 0}
	if sphOn() and NATCOL.has(g("nat", "")):
		var q: Array = NATCOL[SV.nat]
		return {"a": q[0], "b": q[1], "c": q[2], "p": 8, "v": 2, "sp": h.get("sp", [])}
	return h


func fullName() -> String:
	return (str(SV.fname) + " " if on("fname") else "") + str(SV.name)


func sphOn() -> bool:
	var s = g("sph")
	return s != null and s.s == SV.season and s.r == SV.race


func vcol(v) -> String:
	return "#ffd400" if v >= 86 else ("#2fd16b" if v >= 78 else ("#2ea8ff" if v >= 70 else "#8e96a4"))


# ---------- reputación, personalidad, rivales, estilo de vida ----------
func rep() -> Dictionary:
	if g("rep") == null:
		SV["rep"] = {"fans": 30, "team": 50}
	return SV.rep


func per() -> Dictionary:
	if g("per") == null:
		SV["per"] = {"ego": 0, "agr": 0}
	return SV.per


func addRep(f = 0, t = 0) -> void:
	var r := rep()
	r.fans = c100(r.fans + (f if f != null else 0))
	r.team = c100(r.team + (t if t != null else 0))


func persona() -> String:
	var q := per()
	var e := 1 if q.ego >= 3 else (-1 if q.ego <= -3 else 0)
	var a := 1 if q.agr >= 3 else (-1 if q.agr <= -3 else 0)
	if e > 0 and a > 0:
		return "Polémico"
	if e > 0 and a < 0:
		return "Estrella fría"
	if e < 0 and a > 0:
		return "Luchador querido"
	if e < 0 and a < 0:
		return "Caballero del paddock"
	if e > 0:
		return "Arrogante"
	if e < 0:
		return "Humilde"
	if a > 0:
		return "Guerrero"
	if a < 0:
		return "Calculador"
	return "Por definir"


func rivAdd(n: String, v) -> void:
	if SV == null or n == SV.name:
		return
	if g("riv") == null:
		SV["riv"] = {}
	SV.riv[n] = SV.riv.get(n, 0) + v


## tus rivales (como mucho dos): nombres
func rivals() -> Array:
	var e: Array = []
	var rv: Dictionary = g("riv", {})
	for k in rv:
		if rv[k] >= 3:
			e.append([k, rv[k]])
	jsort(e, func(a, b): return b[1] - a[1])
	var o: Array = []
	for x in e.slice(0, 2):
		o.append(x[0])
	return o


func has(k: String) -> bool:
	return g("life", []).has(k)


func upkeep() -> int:
	var s := 0
	for l in LIFE:
		if has(l[0]):
			s += int(l[2])
	return rnd(s * 0.05)


func myVal() -> float:
	if g("val") == null:
		var st = g("st")
		var b := 65.0
		if st is Array and st.size() > 0:
			b = 0.0
			for x in st:
				b += x
			b /= 4.0
		SV["val"] = minf(99.0, b + g("xp", 0) * 0.25)
		SV["v0"] = SV.val
		SV.erase("st")
		SV["xp"] = 0
	return float(SV.val)


func myAvg() -> int:
	return rnd(myVal())


## d > 0 se frena al acercarse al techo de la categoría
func addVal(d: float) -> void:
	var v := myVal()
	var cap: float = REQ[SV.cat] + 8
	SV["val"] = clampf(v + (d * clampf((cap - v) / 10.0, 0.0, 1.0) if d > 0 else d), 50.0, 99.0)


func ageMe() -> void:
	var d0 := 36 if has("fis") else 34
	myVal()
	if SV.age < 26:
		SV["val"] = minf(99.0, SV.val + 1)
	elif SV.age >= d0:
		SV["val"] = maxf(50.0, SV.val - (2 if SV.age >= d0 + 3 else 1))
	SV["v0"] = SV.val


func isLead() -> bool:
	var l = Game.sv.get("lead")
	return not (l is bool and l == false)


func upL(k: String) -> int:
	return int(SV.up.get(k, 0))


func devFor(pos: int) -> int:
	return 4 if pos == 1 else (3 if pos <= 3 else (2 if pos <= 6 else 1))


func PT() -> Array:
	return PTSC.get(SV.cat, PTS)


func ptAt(k: int) -> int:
	var p := PT()
	return int(p[k]) if k >= 0 and k < p.size() else 0


## año natural de una temporada: la primera es el año en que empezó la partida
func yr(n = 1) -> int:
	if not on("y0"):
		SV["y0"] = int(Time.get_date_dict_from_system().year) - (int(g("season", 1)) - 1)
	return int(SV.y0) + int(n if n else 1) - 1


func calendar(r: int) -> int:
	var t: Array = CATS[SV.cat].trk
	return t[(r + (SV.season - 1) * NR) % t.size()]


func trkOf(k: String, r: int) -> int:
	var t: Array = CATS[k].trk
	return t[(r + (SV.season - 1) * NR) % t.size()]


func trackName(ti: int) -> String:
	return Game.tracks[ti].name


# ---------- contadores y dinero ----------
func cntAdd(k: String) -> void:
	if g("cnt") == null:
		SV["cnt"] = {}
	if not SV.cnt.has(k):
		SV.cnt[k] = {}
	SV.cnt[k][SV.cat] = SV.cnt[k].get(SV.cat, 0) + 1


func cnt(k: String, cat: String) -> int:
	return int(g("cnt", {}).get(k, {}).get(cat, 0))


func cntAll(k: String) -> int:
	var s := 0
	for v in g("cnt", {}).get(k, {}).values():
		s += int(v)
	return s


func mySp() -> Array:
	var h = g("helm")
	return h.get("sp", []) if h is Dictionary and h.get("sp") is Array else []


func pspFind(n: String) -> Variant:
	for q in PSP:
		if q[0] == n:
			return q
	return null


func pspLoy(n: String) -> int:
	return mini(10, int(g("spl", {}).get(n, 0)))


func pspPay(n: String) -> int:
	var q = pspFind(n)
	return r2(SALB[SV.cat] * 0.012 * q[3] * (1 + pspLoy(n) * 0.03)) if q != null else 0


func pspBonus(n: String) -> int:
	var q = pspFind(n)
	return r2(SALB[SV.cat] * 0.012 * q[3] * q[5]) if q != null else 0


func pspTotal() -> int:
	var s := 0
	for n in mySp():
		s += pspPay(n)
	return s


func pObjOK(k: String, pos: int, mp: int, out) -> bool:
	if out:
		return false
	return k == "fin" or (k == "pts" and ptAt(pos - 1) > 0) or (k == "tm" and pos < mp) or (k == "top5" and pos <= 5) or (k == "pod" and pos <= 3) or (k == "win" and pos == 1)


func teamSp() -> int:
	return r2(SALB[SV.cat] * 0.03 * rep().fans / 50.0)


func sphCost() -> int:
	return r2(SALB[SV.cat] * 0.1)


func homeRace() -> bool:
	return not on("tp") and NATCOL.has(g("nat", "")) and TRKNAT[calendar(mini(SV.race, NR - 1))] == SV.nat


func inCt() -> bool:
	var c = g("ct")
	return c != null and c.end > SV.season


func clause() -> int:
	return rnd(SV.ct.sal * (SV.ct.end - SV.season) * 0.5) if inCt() else 0


func seasonPay() -> int:
	var c = g("ct")
	return rnd(c.sal * (1.5 if not on("tp") and g("endPos", 0) == 1 else 1.0)) if c != null else 0


func trainCost() -> int:
	return rnd(SALB[SV.cat] * 0.15 * (1 + g("tr", 0)))


func testCost() -> int:
	return rnd(SALB[SV.cat] * 0.1)


## objetivo del patrocinador principal para la temporada: {s, l, c, pos, amt} o null
func tsObj() -> Variant:
	if SV == null or on("tp") or g("ct") == null:
		return null
	var o = g("tso")
	if o == null or o.s != SV.season or o.l != SV.liv or o.c != SV.cat:
		var r: int = rankOf(SV.cat).find(SV.liv) + 1
		SV["tso"] = {"s": SV.season, "l": SV.liv, "c": SV.cat, "pos": clampi(r * 2, 3, 16), "amt": r2(SALB[SV.cat] * 0.3)}
	return SV.tso


func tsBonus() -> int:
	var o = g("tso")
	return int(o.amt) if o != null and not on("tp") and on("endPos") and SV.endPos <= o.pos else 0


# ---------- ritmo: vuelta simulada y perfil del circuito ----------
## ajuste de ritmo de un rival (como pace() en la web): devuelve el perf modificado
func pace(skill: float, pf: Dictionary) -> Dictionary:
	var q: float = (skill - 0.95) * 0.1 + PACE[int(Game.opt.get("lvl", 1))]
	return {"kv": pf.kv * (1 + 0.6 * q), "kaF": pf.kaF * (1 + 5 * q), "kaS": pf.kaS * (1 + 5 * q), "kc": pf.kc * (1 + 5 * q)}


## vuelta lanzada simulada, en segundos. ti: circuito, ci: categoría (índice de Game.classes), skill: lo cerca del límite (≈0,8–1), pf: perfOf(mejoras)
func simLap(ti: int, ci: int, skill: float, pf: Dictionary) -> float:
	if lap_fn.is_valid():
		return lap_fn.call(ti, ci, skill, pf)
	var tr: Track = Game.line(ti)
	var c: Dictionary = Game.classes[ci]
	var v0: float = float(c.vmax) * U
	var vm: float = v0 * float(pf.get("kv", 1.0))
	var amax: float = float(c.amax) * U
	var aero: float = float(c.aero)
	var kacc: float = float(c.acc) / 1.25 * float(pf.get("kc", 1.0))
	var rel: float = 300.0 * U * float(c.brk) / 1.3
	var ka_f: float = float(pf.get("kaF", 1.0))
	var ka_s: float = float(pf.get("kaS", 1.0))
	var n := tr.n
	var lim := PackedFloat32Array()
	lim.resize(n)
	for i in n:
		var kk := absf(tr.k[i])
		var b: float = v0 * 1.2 if kk < 1e-5 else minf(v0 * 1.2, sqrt(amax * (1.0 + aero) / kk))
		# curvas rápidas: manda la aerodinámica; lentas: el chasis
		var w := clampf((b / v0 - 0.45) / 0.3, 0.0, 1.0)
		lim[i] = minf(vm * 1.2, b * sqrt(lerpf(ka_s, ka_f, w))) * skill
	for q in 2:
		for i in range(n - 1, -1, -1):
			var nx := (i + 1) % n
			lim[i] = minf(lim[i], sqrt(lim[nx] * lim[nx] + 2.0 * rel * 1.3 * tr.ds))
	var v := minf(vm, lim[0])
	var t := 0.0
	for lap in 2:
		for i in n:
			var dt := tr.ds / maxf(v, 1.0)
			var hi := v > v0 * 0.88
			var tgt := v0 * (1.14 if hi else 1.06)
			v = maxf(v, minf(vm, v + (tgt - v) * (1.0 - exp(-2.2 * 1.25 * kacc * (0.38 if hi else 1.0) * dt))))
			v = minf(v, lim[(i + 1) % n])
			if lap == 1:
				t += dt
	return t


## qué pide el circuito, de 1 a 5 en cada aspecto (m, a, c, t) y lo que gana por vuelta en % (mg, ag, cg, tg)
func trackProfile(ti: int = -1, ci: int = -1) -> Dictionary:
	if ti < 0:
		ti = curTrack()
	if ci < 0:
		ci = clsIdx(SV.cat)
	var key := "%d:%d" % [ti, ci]
	if _prof.has(key):
		return _prof[key]
	var b := simLap(ti, ci, 0.93, perfOf({}))
	var p := {}
	for k in UPK:
		var gn := (b - simLap(ti, ci, 0.93, perfOf({k: 5}))) / b * 100.0
		p[k] = clampi(rnd(gn / 0.3), 1, 5)
		p[k + "g"] = gn
	_prof[key] = p
	return p


## circuito que toca ahora en la pantalla de trayectoria
func curTrack() -> int:
	var tp = g("tp")
	return calendar(mini(tp.done, 2) * 2 if tp != null else mini(SV.race, NR - 1))
