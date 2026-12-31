class_name CareerUiHubExtra
extends RefCounted
## Ajustes (renderSet de la web: los usa la Trayectoria y también la portada, scripts/menu.gd), importar / exportar / borrar
## la partida, y las pantallas de reserva por si CareerUiFlow no tuviera alguna del flujo.

const VER := "189"
## los mismos ajustes que SETS en la web: [clave de Game.opt, título, opciones]
const SETS := [
	["lang", "Idioma", ["Español", "English"]],
	["lvl", "Dificultad", ["Fácil", "Medio", "Difícil"]],
	["dist", "Distancia de carrera", ["3 v.", "5 v.", "25 %", "50 %", "100 %"]],
	["ctrl", "Control", ["1 dedo", "Gas + freno"]],
	["cam", "Cámara", ["Girada", "Fija", "Completa"]],
	["aid", "Frenada", ["No", "Sí"]],
	["snd", "Sonido", ["No", "Sí", "Voz"]],
	["rails", "Guías", ["No", "Sí"]],
	["gfx", "Gráficos", ["Alta", "Baja"]],
]

static var wipe_sure := false


static func T(s: String) -> String:
	return Game.T(s)


# =====================================================================================================
#  Ajustes
# =====================================================================================================

## pinta los ajustes en la pantalla sc. on_back: «‹ Volver» · on_repaint: volver a pintar (tras cambiar un ajuste) ·
## on_gone: la partida se ha borrado o se ha cargado otra (la Trayectoria sale a la portada; la portada se repinta)
static func settings(sc: Ui.Screen, on_back: Callable, on_repaint: Callable, on_gone: Callable) -> void:
	sc.add(Ui.top(T("Ajustes"), Ui.lnk(T("‹ Volver"), func() -> void:
		wipe_sure = false
		on_back.call())))
	var n := SETS.size()
	for i in n - 4:
		sc.add(_one(SETS[i], false, on_repaint))
	var row := Ui.hbox(5)
	var ratio := [1.0, 1.35, 1.0, 1.25]
	for i in 4:
		var p := _one(SETS[n - 4 + i], true, on_repaint)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_stretch_ratio = ratio[i]
		row.add_child(p)
	sc.add(row)
	sc.add(Ui.note(T("1 dedo: mantén pulsado para acelerar; al soltar, el coche frena solo." if int(Game.opt.get("ctrl", 0)) == 0 else "Gas + freno: gas a la derecha y freno a la izquierda.") + T(" Para cambiar de carril, desliza un poco el dedo hacia ese lado.")))
	sc.add(Ui.sp(0))
	var has: bool = Game.sv is Dictionary
	if has:
		# añadido de Godot (la web guarda en la nube): copiar el código de la partida para llevarla a otro dispositivo
		var ex := Ui.lnk(T("Exportar partida"), Callable(), Ui.MUTE, 11.5)
		ex.pressed.connect(func() -> void:
			Career.persist()
			DisplayServer.clipboard_set(JSON.stringify(Game.sv))
			Ui.toast(sc.over, T("Código copiado"), "g"))
		var im := Ui.lnk(T("Importar partida"), func() -> void: import_sheet(sc.over, on_gone), Ui.MUTE, 11.5)
		var r2 := Ui.hbox(12, [ex, im])
		r2.alignment = BoxContainer.ALIGNMENT_CENTER
		sc.add(r2)
	var upd := Ui.lnk("v" + VER + " · " + T("Actualizar"), Callable(), Ui.MUTE, 11.5)
	upd.pressed.connect(func() -> void: Ui.toast(sc.over, T("Ya tienes la última versión"), "g"))
	var pf := Ui.lnk(T("Medidor: ") + T("sí" if int(Game.opt.get("pf", 0)) else "no"), func() -> void:
		Game.opt["pf"] = 0 if int(Game.opt.get("pf", 0)) else 1
		Game.save()
		on_repaint.call(), Ui.MUTE, 11.5)
	var last: Ui.Tap
	if has:
		last = Ui.lnk(T("Pulsa otra vez para borrarla" if wipe_sure else "Borrar trayectoria"), func() -> void:
			if not wipe_sure:
				wipe_sure = true
				on_repaint.call()
				return
			wipe_sure = false
			Career.wipe()
			on_gone.call(), Ui.BAD if wipe_sure else Ui.MUTE, 11.5)
	else:
		last = Ui.lnk(T("Importar partida"), func() -> void: import_sheet(sc.over, on_gone), Ui.MUTE, 11.5)
	var links := Ui.hbox(12, [upd, pf, last])
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	sc.add(links)


## un ajuste: rótulo y sus opciones. mini = los cuatro últimos, que van en una fila
static func _one(s: Array, mini_v: bool, on_repaint: Callable) -> PanelContainer:
	var k: String = s[0]
	var names: Array = []
	for o in s[2]:
		names.append(T(str(o)))
	var chs := Ui.ch(names, int(Game.opt.get(k, 0)), func(i: int) -> void:
		Game.opt[k] = i
		if k == "dist":
			Game.fr["dist"] = i
		Game.save()
		on_repaint.call(), 10, 14 if not mini_v else 13.5)
	if mini_v:
		chs.add_theme_constant_override("separation", roundi(3 * Ui.S))
	var p := Ui.pn([Ui.margin(Ui.eb(T(str(s[1]))), 0, 0, 0, 3), chs], "pn", 0, 3 + 8 * Ui.D())
	if mini_v:
		var st := p.get_theme_stylebox("panel")
		st.content_margin_left = 7 * Ui.S
		st.content_margin_right = 7 * Ui.S
	return p


## hoja «Importar partida»: pegar el código, Cargar o Cancelar. on_ok se llama con la partida ya cargada
static func import_sheet(parent: Control, on_ok: Callable) -> void:
	var ta := Ui.textarea()
	var err := Ui.t("", "b4 13 w", Ui.BAD)
	var holder: Array = []
	var ok := Ui.btn(T("Cargar partida"), func() -> void:
		var e := load_code(ta.text)
		if e != "":
			err.text = e
			return
		(holder[0] as Control).queue_free()
		on_ok.call())
	var no := Ui.btn(T("Cancelar"), func() -> void: (holder[0] as Control).queue_free(), "", true)
	holder.append(Ui.sheet(parent, T("Importar partida"), T("Pega aquí el código de la partida"), [ta, err, ok, no]))
	(holder[0] as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## carga una partida desde su código (el de la web vale tal cual). Devuelve "" o el mensaje de error.
## Si ya había partida queda como copia recuperable.
static func load_code(txt: String) -> String:
	var a := txt.find("{")
	var b := txt.rfind("}")
	var d = JSON.parse_string(txt.substr(a, b - a + 1)) if a >= 0 and b > a else null
	if not (d is Dictionary) or int(d.get("v", 0)) != 1 or not d.has("cat") or not d.has("name"):
		return T("El código no es válido o está incompleto")
	if Game.sv is Dictionary:
		Game.save()
		Career.bakSave()
	Game.sv = d
	Career.sync()
	Career.persist()
	return ""


# =====================================================================================================
#  reserva
# =====================================================================================================

## pantalla mínima para un nombre que nadie sabe pintar: lo dice y deja volver a la principal
static func fallback(nombre: String, ui: Node, _d: Dictionary) -> bool:
	var sc: Ui.Screen = ui.sc
	if not (Game.sv is Dictionary):
		ui.go.call_deferred("Home")
		return true
	sc.add(Ui.eb(T("Trayectoria")))
	sc.add(Ui.big(nombre))
	sc.add(Ui.note("Pantalla sin montar: «" + nombre + "»."))
	sc.add(Ui.sp())
	sc.add(Ui.btn(T("Continuar"), func() -> void: ui.go("Career")))
	return true
