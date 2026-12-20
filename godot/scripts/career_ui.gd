extends Control
## Escena anfitriona del modo Trayectoria (scenes/career.tscn): una sola pantalla Ui.screen() y un enrutador.
## go(nombre, datos) vacía la pantalla y la vuelve a montar: las pantallas «del día a día» las pinta CareerUiHub
## (Career, Drv, Leg, Set) y el resto se le pide a CareerUiFlow.build(nombre, self, datos).
## Al arrancar: go(Game.career_screen) si la carrera dejó dicho a dónde volver; si no, go(Career.entry()).
## Argumentos para pruebas (después de --):
##   --save=ruta.json|txt  carga esa partida (no toca la guardada si además pasas --nosave)
##   --screen=Nombre  --tab=0..5  --sub=N (sub-pestaña)  --sub2=N (segundo selector: Equipos, Por año, Radio paddock)
##   --wc=kart|promo|gp|gt|indy (categoría de Mundo)  --drv=asiento  --leg=fila  --pg=N (pulsa «›» N veces en el paginador)
##   --shot=ruta.png  --wait=segundos  --simrace (botón de pruebas que inventa el resultado de la carrera o del test)
##   --inj=N (fuerza lesión)  --noent (sin animación de entrada)  --quit (sale tras montar la pantalla, para pruebas sin ventana)

const MENU := "res://scenes/menu.tscn"
const SELF := "res://scenes/career.tscn"

var sc: Ui.Screen
var args := {}
var cur := ""
var cur_data := {}
var hist: Array = []          # pantallas anteriores (para back())
var nosave := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	sc = Ui.screen()
	add_child(sc)
	if args.has("save"):
		_load_arg(str(args.save))
	var first := str(args.get("screen", ""))
	if first == "":
		first = Game.career_screen
		# se salió de la carrera sin terminarla: no hay resultado que enseñar
		if (first == "Results" or first == "Test") and not (Game.race_cfg.get("result") is Dictionary):
			first = ""
	Game.career_screen = ""
	var ent := Career.entry()
	if first == "":
		first = ent
	if Game.sv is Dictionary:
		if args.has("inj"):
			Game.sv["inj"] = int(args.inj)
		for k in ["tab", "wc"]:
			if args.has(k):
				Career.SG[k] = int(args[k]) if k == "tab" else str(args[k])
		if args.has("sub"):
			for k in ["c0", "c0t", "c1", "c2", "c3", "c4", "c5", "dr"]:
				Career.SG[k] = int(args.sub)
		if args.has("sub2"):
			for k in ["c0s", "lgv", "pad", "hk"]:
				Career.SG[k] = int(args.sub2)
	var d := {}
	if args.has("drv"):
		d = {"cat": str(args.get("wc", Game.sv.cat)), "sx": int(args.drv)}
	if args.has("leg"):
		d = {"lc": str(args.get("wc", "gp")), "q": int(args.leg)}
	go(first, d)
	if args.has("pg"):
		await get_tree().process_frame
		for i in int(args.pg):
			_press_next(sc)
	if args.has("quit"):
		await get_tree().process_frame
		await get_tree().process_frame
		print("pantalla ", cur, " ok")
		get_tree().quit()
	elif args.has("shot"):
		await get_tree().create_timer(float(args.get("wait", "1.6"))).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args.shot)
		print("captura ", args.shot)
		get_tree().quit()


## carga una partida de un archivo (el mismo texto que exporta la web) sin pasar por el menú
func _load_arg(path: String) -> void:
	var txt := FileAccess.get_file_as_string(path)
	var a := txt.find("{")
	var b := txt.rfind("}")
	var d = JSON.parse_string(txt.substr(a, b - a + 1)) if a >= 0 and b > a else null
	if d is Dictionary:
		Game.sv = d
		Career.sync()
	else:
		push_error("career_ui: no se pudo leer la partida " + path)


func _press_next(n: Node) -> bool:
	# pulsa el «›» del primer paginador visible (para capturar la página 2, 3…)
	for c in n.get_children():
		if c is Ui.Tap and c.is_visible_in_tree() and c.get_child_count() > 0 and c.get_child(0) is Label and (c.get_child(0) as Label).text == "›":
			(c as Ui.Tap).pressed.emit()
			return true
		if _press_next(c):
			return true
	return false


## cambia de pantalla. Los nombres son los que devuelve Career ("Career", "Pre", "Season", "News", "Podium"…) y además
## "Home" (portada), "Set" (ajustes), "Drv" (ficha de piloto), "Leg" (leyenda), "SimRes" (carrera vista desde casa)
func go(nombre: String, datos: Dictionary = {}) -> void:
	if nombre == "Home":
		Game.goto(MENU)
		return
	if cur != "" and cur != nombre:
		hist.append([cur, cur_data])
		if hist.size() > 12:
			hist.pop_front()
	cur = nombre
	cur_data = datos
	_build(true)


## vuelve a montar la pantalla actual (lo que hace la web al llamar otra vez a renderX): sin animación de entrada
func repaint() -> void:
	_build(false)


## vuelve a la pantalla anterior (o a la principal si no hay)
func back() -> void:
	if hist.is_empty():
		go("Career")
		return
	var h: Array = hist.pop_back()
	cur = ""
	go(h[0], h[1])


func _build(anim: bool) -> void:
	var y := sc.scroll.scroll_vertical
	sc.clear()
	sc.set_foot(null)
	var ok := CareerUiHub.build(cur, self, cur_data)
	if not ok:
		ok = CareerUiFlow.build(cur, self, cur_data)
	if not ok:
		ok = CareerUiHub.fallback(cur, self, cur_data)
	if anim and not args.has("noent"):
		sc.scroll.scroll_vertical = 0
		sc.enter()
	else:
		sc.scroll.set_deferred("scroll_vertical", y)


## lo llama CareerUiFlow para mandar al jugador a la pista (tests de pretemporada). Con --simrace se inventa la vuelta
func start_race(cfg: Dictionary, vuelta: String) -> void:
	if args.has("simrace"):
		CareerUiHub.sim_test(self, cfg)
		return
	cfg["on_done"] = SELF
	cfg["on_quit"] = SELF
	Game.race_cfg = cfg
	Game.career_screen = vuelta
	Game.goto("res://scenes/main.tscn")


## guarda la partida (Career.persist), salvo en las pruebas con --nosave
func save() -> void:
	if not args.has("nosave"):
		Career.persist()
