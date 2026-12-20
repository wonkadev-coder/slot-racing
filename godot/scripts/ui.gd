class_name Ui
extends RefCounted
## KIT DE INTERFAZ: los componentes del CSS de la web (index.html, líneas 114–395) hechos con nodos Control.
## Todo son funciones estáticas que crean y devuelven un nodo ya con su aspecto; las pantallas se montan
## igual que el HTML de la web: Ui.screen() + s.add(Ui.top(...)) + s.add(Ui.pn([...])) …
##
## MEDIDAS: todas las funciones reciben PÍXELES CSS de la web y los multiplican por Ui.S (1,5).
## La web trabaja sobre 360 px de ancho (fitUI: zoom = ancho/360) y Godot sobre 540, así que S = 540/360.
## Ui.D() es la «densidad» --d de la web (0 en pantallas de 620 px CSS de alto, 1 a partir de 810): añade
## aire a paneles y filas en móviles altos. Godot 540×960 equivale a la web en 360×640 (d = 0,105).
##
## TEXTO: Ui.t(texto, "d8 24/1 ls.04 U", color) — fuente+peso, tamaño CSS, /interlineado, espaciado en em y
## marcas: U mayúsculas · c centrado · r derecha · w varias líneas · e recorta con puntos suspensivos.
## Fuentes: d6 d7 d8 = Barlow Condensed 600/700/800 (--fd) · d8i cursiva · b4 b5 b6 = Barlow 400/500/600 (--fb)
## · b7 b8 = Barlow 600 (la web no carga pesos mayores y el navegador usa la 600) · s4 s7 = serif del periódico (Georgia en la web).

const UiStyleS := preload("res://scripts/ui_style.gd")

# ---- variables CSS de :root
const BG := Color("#0e1014")
const PANEL := Color("#181b22")
const PANEL2 := Color("#20242d")
const INK := Color("#f3f4f6")
const MUTE := Color("#8e96a4")
const LINE := Color("#2b303a")
const ACC := Color("#e10600")
const ACC2 := Color("#b14bf4")
const OK := Color("#2fd16b")
# ---- otros colores que la web repite
const GOLD := Color("#ffd43a")      # fila «tú», oro del podio
const YEL := Color("#ffd400")
const ME := Color("#ffe14a")        # tu nombre en resultados
const BAD := Color("#ff6b60")
const SOFT := Color("#c9ced6")      # texto secundario claro
const SILVER := Color("#c9ced6")
const BRONZE := Color("#c98a4b")
const BLUE := Color("#2ea8ff")
const PAPER := Color("#efe9da")
const PAPER_INK := Color("#16181c")
const NONE := Color(0, 0, 0, 0)

## píxeles de Godot por píxel CSS de la web
static var S := 1.5
static var _d := -1.0
static var _fonts: Dictionary = {}
static var _fv: Dictionary = {}

const _FONT_FILES := {
	"d6": "res://assets/fonts/BarlowCondensed-SemiBold.ttf",
	"d7": "res://assets/ui/kit/BarlowCondensed-Bold.ttf",
	"d8": "res://assets/fonts/BarlowCondensed-ExtraBold.ttf",
	"d8i": "res://assets/ui/kit/BarlowCondensed-ExtraBoldItalic.ttf",
	"b4": "res://assets/ui/kit/Barlow-Regular.ttf",
	"b5": "res://assets/ui/kit/Barlow-Medium.ttf",
	"b6": "res://assets/fonts/Barlow-SemiBold.ttf",
	"s4": "res://assets/ui/kit/Gelasio.ttf",
}


# =====================================================================================================
#  medidas
# =====================================================================================================

## píxeles CSS → píxeles de Godot
static func px(v: float) -> float:
	return v * S


## densidad --d de la web (0..1) según el alto de la ventana. Se calcula sola; Ui.set_view() la fuerza.
static func D() -> float:
	if _d < 0.0:
		var tree := Engine.get_main_loop() as SceneTree
		if tree and tree.root:
			set_view(tree.root.get_visible_rect().size)
		else:
			_d = 0.105
	return _d


## recalcula S y D para un tamaño de ventana (llámalo si cambia el tamaño; Ui.screen() ya lo hace)
static func set_view(size: Vector2) -> void:
	S = clampf(minf(size.x / 360.0, size.y / 620.0), 1.0, 1.5) if size.x > 0 else 1.5
	_d = clampf((size.y / S - 620.0) / 190.0, 0.0, 1.0)


## calc(a + b*var(--d)) del CSS, ya en píxeles de Godot
static func dpx(a: float, b: float) -> float:
	return (a + b * D()) * S


# =====================================================================================================
#  fuentes y texto
# =====================================================================================================

static func _base_font(fk: String) -> Font:
	if _fonts.has(fk):
		return _fonts[fk]
	var f: Font = null
	if _FONT_FILES.has(fk):
		f = load(_FONT_FILES[fk])
	elif fk == "s7":
		var v := FontVariation.new()
		v.base_font = load(_FONT_FILES["s4"])
		v.variation_opentype = {"wght": 700}
		f = v
	elif fk == "b7" or fk == "b8":
		# la web solo carga Barlow 400/500/600: lo que pide 700 u 800 se pinta con la 600, sin engordar
		f = load(_FONT_FILES["b6"])
	elif fk.ends_with("i"):
		# cursiva sintética (la del navegador cuando no hay archivo en cursiva)
		var v3 := FontVariation.new()
		v3.base_font = _base_font(fk.trim_suffix("i"))
		v3.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.21, 1), Vector2.ZERO)
		f = v3
	else:
		f = load(_FONT_FILES["b4"])
	_fonts[fk] = f
	return f


## fuente lista para un tamaño CSS: fk (d6 d7 d8 d8i b4 b5 b6 b7 b8 s4 s7), espaciado entre letras en em
## e interlineado CSS (0 = el natural de la fuente, 1,2)
static func font(fk: String, size: float, ls := 0.0, lh := 0.0) -> Font:
	var sp := roundi(ls * size * S)
	var fs := roundi(size * S)
	var top := 0
	var bot := 0
	var base := _base_font(fk)
	if lh > 0.0:
		var nat := base.get_height(fs)
		var extra := lh * size * S - nat
		top = floori(extra * 0.5)
		bot = roundi(extra) - top
	if sp == 0 and top == 0 and bot == 0:
		return base
	var key := "%s|%d|%d|%d" % [fk, sp, top, bot]
	if _fv.has(key):
		return _fv[key]
	var v := FontVariation.new()
	v.base_font = base
	if base is FontVariation:
		# las variaciones no se anidan: se copian los ajustes de la de dentro
		var bv := base as FontVariation
		v.base_font = bv.base_font
		v.variation_opentype = bv.variation_opentype
		v.variation_transform = bv.variation_transform
		v.variation_embolden = bv.variation_embolden
	v.spacing_glyph = sp
	v.spacing_top = top
	v.spacing_bottom = bot
	_fv[key] = v
	return v


## descompone "d8 24/1 ls.04 U c w e" → {fk, size, lh, ls, U, c, r, w, e}
static func spec(sp: String) -> Dictionary:
	var o := {"fk": "b4", "size": 14.0, "lh": 0.0, "ls": 0.0}
	var first := true
	for tk in sp.split(" ", false):
		if first:
			o.fk = tk
			first = false
		elif tk.begins_with("ls"):
			o.ls = float(tk.substr(2))
		elif tk[0].is_valid_int() or tk[0] == ".":
			var sl := tk.split("/")
			o.size = float(sl[0])
			if sl.size() > 1:
				o.lh = float(sl[1])
		else:
			o[tk] = true
	return o


## Etiqueta de texto. sp = "fuente tamaño[/interlineado] [ls.NN] [U] [c|r] [w] [e]" (ver cabecera)
static func t(txt: String, sp := "b4 14", col: Color = INK) -> Label:
	var o := spec(sp)
	var l := Label.new()
	l.text = txt
	l.uppercase = o.has("U")
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font(o.fk, o.size, o.ls, o.lh))
	l.add_theme_font_size_override("font_size", roundi(float(o.size) * S))
	l.add_theme_color_override("font_color", col)
	if o.has("c"):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif o.has("r"):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if o.has("w"):
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 10
	if o.has("e"):
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 10
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Texto con formato (BBCode: [b] [color=#..] [i] [font_size]): párrafos con negritas o colores dentro.
## [b] usa Barlow 600 salvo que pases otra fuente en bold_fk.
static func rich(bb: String, sp := "b4 14/1.4", col: Color = INK, bold_fk := "b6") -> RichTextLabel:
	var o := spec(sp)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fs := roundi(float(o.size) * S)
	for k in ["normal_font", "italics_font"]:
		r.add_theme_font_override(k, font(o.fk, o.size, o.ls))
	for k in ["bold_font", "bold_italics_font"]:
		r.add_theme_font_override(k, font(bold_fk, o.size, o.ls))
	for k in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
		r.add_theme_font_size_override(k, fs)
	r.add_theme_color_override("default_color", col)
	if float(o.lh) > 0.0:
		r.add_theme_constant_override("line_separation", roundi(float(o.lh) * float(o.size) * S - _base_font(o.fk).get_height(fs)))
	var pre := ""
	if o.has("c"):
		pre = "[center]"
	elif o.has("r"):
		pre = "[right]"
	r.text = pre + bb
	return r


## color → "#rrggbb" para BBCode
static func hex(c: Color) -> String:
	return "#" + c.to_html(c.a < 1.0)


# =====================================================================================================
#  estilos (cajas)
# =====================================================================================================

static func style() -> UiStyle:
	return UiStyleS.new()


## degradado lineal CSS: lin(180, [c0, c1]) o con paradas lin(160, [[0, c0], [0.6, c1]])
static func lin(angle: float, cols: Array) -> Dictionary:
	return {"t": "lin", "a": angle, "stops": _stops(cols)}


## degradado radial CSS «radial-gradient(RX% RY% at CX% CY%, …)» en fracciones de la caja
static func rad(cx: float, cy: float, rx: float, ry: float, cols: Array) -> Dictionary:
	return {"t": "rad", "cx": cx, "cy": cy, "rx": rx, "ry": ry, "stops": _stops(cols)}


static func solid(c: Color) -> Dictionary:
	return {"t": "solid", "c": c}


static func _stops(cols: Array) -> Array:
	var o := []
	for i in cols.size():
		if cols[i] is Array:
			o.append(cols[i])
		else:
			o.append([float(i) / maxf(1.0, cols.size() - 1.0), cols[i]])
	return o


## estilo rápido: capas de fondo, radio CSS, borde (1 px CSS) y relleno CSS [izq, arriba, der, abajo]
static func st(layers: Array, radius := 0.0, border: Color = NONE, padding: Array = []) -> UiStyle:
	var s: UiStyle = UiStyleS.new()
	s.layers = layers
	s.set_radius(radius * S)
	if border.a > 0.0:
		s.border_w = S
		s.border_c = border
	if padding.size() == 2:
		s.pad(float(padding[0]) * S, float(padding[1]) * S)
	elif padding.size() == 4:
		s.pad(float(padding[0]) * S, float(padding[1]) * S, float(padding[2]) * S, float(padding[3]) * S)
	else:
		s.pad(0, 0)
	return s


## .pn — panel: degradado #1d212b→#151820, borde #2e3440, radio 10, brillo arriba y sombra
static func st_pn() -> UiStyle:
	var s := st([lin(180, [Color("#1d212b"), Color("#151820")])], 10, Color("#2e3440"), [14, 14 + 8 * D()])
	s.edges = [[0.0, S, Color(1, 1, 1, 0.06)]]
	s.shadows = [[0.0, 8 * S, 22 * S, Color(0, 0, 0, 0.32)]]
	return s


## .pn.hero — panel destacado: cuadrícula tenue y resplandor rojo en el centro
static func st_hero() -> UiStyle:
	var s := st_pn()
	s.layers = [lin(160, [[0.0, Color("#242a38")], [0.62, Color("#151820")], [1.0, Color("#151820")]]),
		{"t": "grid", "step": 22 * S, "c": Color(1, 1, 1, 0.028)},
		rad(0.5, 0.42, 0.8, 0.62, [[0.0, Color(225 / 255.0, 6 / 255.0, 0, 0.13)], [0.72, Color(225 / 255.0, 6 / 255.0, 0, 0)], [1.0, Color(225 / 255.0, 6 / 255.0, 0, 0)]])]
	return s


## fondo de .scr: la línea roja de arriba, los dos resplandores, el rayado en diagonal y el degradado
static func st_screen() -> UiStyle:
	var s := st([lin(180, [Color("#11141a"), Color("#0b0d11")]),
		{"t": "hatch", "step": 7 * S, "w": 2 * S, "c": Color(1, 1, 1, 0.016)},
		rad(-0.1, 1.04, 0.8, 0.4, [[0.0, Color(47 / 255.0, 123 / 255.0, 1, 0.09)], [0.7, Color(47 / 255.0, 123 / 255.0, 1, 0)], [1.0, Color(47 / 255.0, 123 / 255.0, 1, 0)]]),
		rad(0.88, -0.06, 0.95, 0.46, [[0.0, Color(225 / 255.0, 6 / 255.0, 0, 0.2)], [0.62, Color(225 / 255.0, 6 / 255.0, 0, 0)], [1.0, Color(225 / 255.0, 6 / 255.0, 0, 0)]]),
		{"t": "bar", "h": 3 * S, "stops": [[0.0, 0.3, ACC], [0.3, 0.34, Color(225 / 255.0, 6 / 255.0, 0, 0.35)]]}])
	return s


# =====================================================================================================
#  contenedores básicos
# =====================================================================================================

static func _add(parent: Node, kids: Array) -> void:
	for k in kids:
		if k != null:
			parent.add_child(k)


## columna (flex-direction:column) con separación CSS
static func vbox(gap := 0.0, kids: Array = []) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", roundi(gap * S))
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	_add(v, kids)
	return v


## fila (display:flex;align-items:center) con separación CSS. Los hijos se centran en vertical; para que uno
## ocupe todo el alto (align-items:stretch) usa Ui.grow(hijo) o Ui.align(hijo, "t"/"b") después de crear la fila.
static func hbox(gap := 0.0, kids: Array = []) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", roundi(gap * S))
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	for k in kids:
		if k != null:
			if k is Control and (k as Control).size_flags_vertical == Control.SIZE_FILL:
				(k as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(k)
	return h


## rejilla de N columnas iguales (display:grid;grid-template-columns:repeat(N,1fr))
static func grid(cols: int, kids: Array = [], gap := 6.0, vgap := -1.0) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", roundi(gap * S))
	g.add_theme_constant_override("v_separation", roundi((gap if vgap < 0 else vgap) * S))
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	for k in kids:
		if k != null:
			(k as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(k)
	return g


## .sp — muelle que empuja lo que viene detrás hacia abajo (flex:1)
static func sp(min_h := 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, min_h * S)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## hueco fijo (ancho y alto CSS)
static func gap(w := 0.0, h := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w * S, h * S)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## hace que un nodo se estire (flex:1). ratio = flex-grow. vertical=false para estirar en horizontal
static func grow(c: Control, ratio := 1.0, vertical := true) -> Control:
	if vertical:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	return c


## márgenes CSS alrededor de un nodo (margin / padding)
static func margin(c: Control, l := 0.0, top := 0.0, r := 0.0, b := 0.0) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", roundi(l * S))
	m.add_theme_constant_override("margin_top", roundi(top * S))
	m.add_theme_constant_override("margin_right", roundi(r * S))
	m.add_theme_constant_override("margin_bottom", roundi(b * S))
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	if c:
		m.add_child(c)
	return m


## caja con estilo y un hijo dentro (el relleno lo da el estilo)
static func box(s: StyleBox, child: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	if child:
		p.add_child(child)
	return p


## rectángulo de color liso (ancho/alto CSS; 0 = se estira)
static func rect(c: Color, w := 0.0, h := 0.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(w * S, h * S)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## línea separadora de 1 px CSS (border-bottom:1px solid var(--line))
static func line(c: Color = LINE) -> ColorRect:
	var r := rect(c, 0, 1)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


## imagen a tamaño CSS (w,h). Si h=0 conserva la proporción de la textura. tex puede ser null (hueco).
static func img(tex: Texture2D, w: float, h := 0.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if h <= 0.0 and tex:
		h = w * tex.get_height() / maxf(1.0, tex.get_width())
	r.custom_minimum_size = Vector2(w * S, (h if h > 0.0 else w) * S)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## apila nodos uno encima de otro ocupando el mismo hueco (position:relative + absolute)
static func stack(kids: Array = []) -> Container:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	_add(m, kids)
	return m


## alinea un nodo dentro de su hueco: "l" "c" "r" en horizontal y "t" "m" "b" en vertical (p. ej. "rt")
static func align(c: Control, how: String) -> Control:
	if how.contains("l"):
		c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	elif how.contains("c"):
		c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	elif how.contains("r"):
		c.size_flags_horizontal = Control.SIZE_SHRINK_END
	if how.contains("t"):
		c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	elif how.contains("m"):
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	elif how.contains("b"):
		c.size_flags_vertical = Control.SIZE_SHRINK_END
	return c


# =====================================================================================================
#  zona pulsable
# =====================================================================================================

## Caja pulsable: emite «pressed» al soltar sin haber arrastrado (así el dedo puede desplazar la pantalla
## empezando encima de un botón). Al pulsar se encoge y se aclara como los botones de la web.
class Tap extends PanelContainer:
	signal pressed
	var disabled := false:
		set(v):
			disabled = v
			modulate.a = 0.4 if v and dim_off else 1.0
	var dim_off := true     # .btn:disabled{opacity:.4}
	var feedback := true
	var _down := false
	var _p0 := Vector2.ZERO
	var _tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	func _gui_input(e: InputEvent) -> void:
		if disabled:
			return
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := e as InputEventMouseButton
			if mb.pressed:
				_down = true
				_p0 = mb.global_position
				_anim(true)
			elif _down:
				_down = false
				_anim(false)
				if mb.global_position.distance_to(_p0) < 14.0 and Rect2(Vector2.ZERO, size).has_point(mb.position):
					pressed.emit()
		elif e is InputEventMouseMotion and _down:
			if (e as InputEventMouseMotion).global_position.distance_to(_p0) > 14.0:
				_down = false
				_anim(false)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT and _down:
			_down = false
			_anim(false)

	func _anim(on: bool) -> void:
		if not feedback or not is_inside_tree():
			return
		pivot_offset = size * 0.5
		if _tw:
			_tw.kill()
		_tw = create_tween().set_parallel(true)
		_tw.tween_property(self, "scale", Vector2.ONE * (0.965 if on else 1.0), 0.09).set_ease(Tween.EASE_OUT)
		_tw.tween_property(self, "self_modulate", Color(1.22, 1.22, 1.22) if on else Color.WHITE, 0.12)


## caja pulsable con estilo; cb se llama al pulsar. Mete dentro lo que quieras con add_child.
static func tap(s: StyleBox, cb: Callable = Callable(), child: Control = null) -> Tap:
	var b := Tap.new()
	if s:
		b.add_theme_stylebox_override("panel", s)
	if cb.is_valid():
		b.pressed.connect(cb)
	if child:
		b.add_child(child)
	return b


# =====================================================================================================
#  pantalla (.scr + .wrap) con desplazamiento, fondo, pie fijo y transición de entrada
# =====================================================================================================

## Pantalla completa de menú. Uso:
##   var s := Ui.screen(); add_child(s); s.add(Ui.top("Ajustes", Ui.lnk("‹ Volver", volver))); …; s.enter()
## s.wrap es la columna (.wrap) · s.foot el pie fijo (pestañas) · s.over la capa de encima (confeti, hojas).
class Screen extends Control:
	var bg: Panel
	var scroll: ScrollContainer
	var pad: MarginContainer
	var wrap: VBoxContainer
	var foot: VBoxContainer
	var over: Control
	var _anim: Array = []
	var _warned := false

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		bg = Panel.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.add_theme_constant_override("separation", 0)
		add_child(col)
		scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		col.add_child(scroll)
		pad = MarginContainer.new()
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(pad)
		wrap = VBoxContainer.new()
		pad.add_child(wrap)
		foot = VBoxContainer.new()
		foot.add_theme_constant_override("separation", 0)
		col.add_child(foot)
		over = Control.new()
		over.set_anchors_preset(Control.PRESET_FULL_RECT)
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(over)
		resized.connect(_fit)
		wrap.sort_children.connect(_resorted)

	func _ready() -> void:
		_fit()

	func _fit() -> void:
		var sz := size
		if sz.x < 1.0 and is_inside_tree():
			sz = get_viewport_rect().size
		if sz.x < 1.0:
			return
		Ui.set_view(sz)
		bg.add_theme_stylebox_override("panel", Ui.st_screen())
		var side := maxf(16.0 * Ui.S, (sz.x - 440.0 * Ui.S) * 0.5)
		pad.add_theme_constant_override("margin_left", roundi(side))
		pad.add_theme_constant_override("margin_right", roundi(side))
		pad.add_theme_constant_override("margin_top", roundi(13 * Ui.S))
		pad.add_theme_constant_override("margin_bottom", roundi(13 * Ui.S))
		wrap.add_theme_constant_override("separation", roundi(Ui.dpx(10, 8)))

	## añade un bloque a la columna y lo devuelve
	func add(c: Control) -> Control:
		wrap.add_child(c)
		return c

	## vacía la columna (para volver a pintar la pantalla, como innerHTML=…)
	func clear() -> void:
		_anim.clear()
		_warned = false
		for c in wrap.get_children():
			wrap.remove_child(c)
			c.queue_free()
		for c in over.get_children():
			over.remove_child(c)
			c.queue_free()

	## pone el pie fijo (barra de pestañas)
	func set_foot(c: Control) -> void:
		for k in foot.get_children():
			foot.remove_child(k)
			k.queue_free()
		if c:
			foot.add_child(c)

	## Transición de entrada de la web (.scr.ent): cada bloque aparece con 0,04 s de retraso sobre el
	## anterior, bajando 9 px mientras se hace visible (0,34 s, cubic-bezier(.2,.8,.2,1)).
	func enter() -> void:
		_anim.clear()
		var i := 0
		for c in wrap.get_children():
			if not (c is Control):
				continue
			var it := {"c": c, "off": 0.0}
			_anim.append(it)
			(c as Control).modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			var delay := minf(i * 0.04, 0.2)
			tw.tween_property(c, "modulate:a", 1.0, 0.34).set_delay(delay).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			tw.tween_method(_slide.bind(it), -9.0 * Ui.S, 0.0, 0.34).set_delay(delay).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			i += 1

	func _slide(v: float, it: Dictionary) -> void:
		var c: Control = it.c
		if is_instance_valid(c):
			c.position.y += v - float(it.off)
			it.off = v

	func _check_width() -> void:
		# en CSS lo que no cabe se recorta; aquí ensancharía toda la pantalla: se avisa para arreglar la fila
		var avail := size.x - 2.0 * float(pad.get_theme_constant("margin_left"))
		if size.x > 1.0 and wrap.get_combined_minimum_size().x > avail + 1.0:
			for c in wrap.get_children():
				if c is Control and (c as Control).get_combined_minimum_size().x > avail + 1.0:
					push_warning("Ui.Screen: el bloque %d (%s) mide %d px de ancho mínimo y solo caben %d: acorta textos o usa la marca «e»" % [c.get_index(), c.get_class(), int((c as Control).get_combined_minimum_size().x), int(avail)])

	func _resorted() -> void:
		if not _warned:
			_warned = true
			_check_width.call_deferred()
		# el contenedor acaba de recolocar a los hijos: se vuelve a aplicar el desplazamiento de la animación
		for it: Dictionary in _anim:
			if is_instance_valid(it.c) and float(it.off) != 0.0:
				(it.c as Control).position.y += float(it.off)


## crea una pantalla (ver clase Screen)
static func screen() -> Screen:
	return Screen.new()


# =====================================================================================================
#  cabeceras y rótulos
# =====================================================================================================

## las dos barritas rojas inclinadas delante de los títulos (.top h2:before, .tdh h2:before)
class Mark extends Control:
	var w := 5.0
	var h := 18.0
	var second := true

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y0 := (size.y - h) * 0.5
		var sk := h * 0.2867     # tan(16°)
		var acc := Color("#e10600")
		draw_colored_polygon(PackedVector2Array([Vector2(sk, y0), Vector2(sk + w, y0), Vector2(w, y0 + h), Vector2(0, y0 + h)]), acc)
		if second:
			var x := w + 2.0 * Ui.S + (1.0 if w > 9 else 0.0)
			var hh := h - 2.0 * Ui.S
			var y1 := y0 + Ui.S
			var s2 := hh * 0.2867
			var w2 := w - 2.0 * Ui.S
			draw_colored_polygon(PackedVector2Array([Vector2(x + s2 + Ui.S * 0.3, y1), Vector2(x + s2 + w2 + Ui.S * 0.3, y1), Vector2(x + w2, y1 + hh), Vector2(x, y1 + hh)]), Color(acc.r, acc.g, acc.b, 0.4))


## título con las barritas rojas (h2 de .top). size = tamaño CSS (24 en .top; 30+6d en .tdh, en cursiva)
static func h2(title: String, size := 24.0, italic := false) -> HBoxContainer:
	var m := Mark.new()
	m.w = (7.0 if italic else 5.0) * S
	m.h = size * (0.72 if italic else 0.78) * S
	m.custom_minimum_size = Vector2(m.w + (12.0 if italic else 9.0) * S + m.h * 0.2867, m.h)
	var l := t(title, ("d8i " if italic else "d8 ") + str(size) + ("/0.95 ls.02 U" if italic else "/1 ls.04 U"))
	return hbox(0, [m, l])


## .top — cabecera de pantalla: título a la izquierda y, a la derecha, un enlace (‹ Volver) o lo que pases
static func top(title: String, right: Control = null) -> HBoxContainer:
	var h := hbox(10, [h2(title), sp(0), right])
	(h.get_child(1) as Control).size_flags_vertical = Control.SIZE_FILL
	return h


## .lnk — enlace de texto (‹ Volver, Guardar, Salir). size CSS 14 por defecto
static func lnk(txt: String, cb: Callable = Callable(), col: Color = MUTE, size := 14.0) -> Tap:
	var b := tap(st([], 0, NONE, [4, 8]), cb, t(txt, "d7 %s ls.06 U" % size, col))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## .eb — antetítulo pequeño en mayúsculas grises
static func eb(txt: String, col: Color = MUTE) -> Label:
	return t(txt, "d7 11.5 ls.09 U", col)


## .big — titular grande de las pantallas de resultado (28 px CSS)
static func big(txt: String, col: Color = INK) -> Label:
	return t(txt, "d8 28/1 ls.03 U w", col)


## .note — párrafo de ayuda gris (acepta BBCode: [b], [color=…])
static func note(bb: String, col: Color = MUTE, size := 12.5) -> RichTextLabel:
	return rich(bb, "b4 %s/1.4" % size, col)


## .tv — rótulo de directo: punto rojo que parpadea + etiqueta roja + texto (PADDOCK TV · rueda de prensa)
static func tv(tag: String, txt := "", live := true) -> HBoxContainer:
	var kids := []
	if live:
		var dot := box(st([solid(Color("#ff3b30"))], 4))
		dot.custom_minimum_size = Vector2(8, 8) * S
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.ready.connect(func() -> void:
			var tw := dot.create_tween().set_loops()
			tw.tween_property(dot, "modulate:a", 0.25, 0.55)
			tw.tween_property(dot, "modulate:a", 1.0, 0.55))
		kids.append(dot)
	kids.append(align(box(st([solid(ACC)], 3, NONE, [8, 3]), t(tag, "d7 12.5 ls.1 U", Color.WHITE)), "m"))
	if txt != "":
		kids.append(t(txt, "d7 12.5 ls.1 U", MUTE))
	return hbox(8, kids)


# =====================================================================================================
#  paneles
# =====================================================================================================

## .pn — panel con una columna dentro. kind: "pn" normal · "hero" destacado. gap = separación CSS entre hijos.
## pad_v = padding-block CSS si la web lo cambia con style="padding-block:5px" (por defecto 14+8d).
## Devuelve el PanelContainer; Ui.body(panel) da la columna interior para añadir más cosas.
static func pn(kids: Array = [], kind := "pn", gap := 0.0, pad_v := -1.0) -> PanelContainer:
	var s := st_hero() if kind == "hero" else st_pn()
	if pad_v >= 0.0:
		s.content_margin_top = pad_v * S
		s.content_margin_bottom = pad_v * S
	return box(s, vbox(gap, kids))


## columna interior de un panel creado con Ui.pn / Ui.fold / Ui.news…
static func body(p: Control) -> Container:
	if p.has_meta("body"):
		return p.get_meta("body")
	return p.get_child(0) as Container


## estilo de tarjeta secundaria (.fold, .step, .ans, .prw…): mismo degradado que .pn, sombra más corta
static func st_card(radius := 10.0, padding: Array = [13, 10]) -> UiStyle:
	var s := st([lin(180, [Color("#1d212b"), Color("#151820")])], radius, LINE, padding)
	s.edges = [[0.0, S, Color(1, 1, 1, 0.05)]]
	s.shadows = [[0.0, 6 * S, 16 * S, Color(0, 0, 0, 0.25)]]
	return s


## .fold — sección plegable (details/summary): título, texto gris opcional a la derecha y contenido
static func fold(title: String, em: String, content: Control, open := false) -> PanelContainer:
	var sign := t("–" if open else "+", "b4 22", MUTE)
	var head := hbox(10, [t(title, "d7 15 ls.07 U"), sp(0), t(em, "b5 13", MUTE) if em != "" else null, sign])
	var inner := margin(content, 0, 0, 0, 0)
	inner.visible = open
	var hd := tap(st([], 0, NONE, [14, 14]), Callable(), head)
	hd.feedback = false
	var col := vbox(0, [hd, margin(inner, 14, 0, 14, 13)])
	(col.get_child(1) as Control).visible = open
	hd.pressed.connect(func() -> void:
		var m := col.get_child(1) as Control
		m.visible = not m.visible
		inner.visible = m.visible
		sign.text = "–" if m.visible else "+")
	var p := box(st_card(10, [0, 0]), col)
	p.set_meta("body", inner)
	return p


# =====================================================================================================
#  botones
# =====================================================================================================

## brillo que cruza los botones rojos cada 3,8 s (.btn:after, animación shn)
class Shine extends Control:
	var ph := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(dt: float) -> void:
		ph = fmod(ph + dt / 3.8, 1.0)
		if ph > 0.6:
			queue_redraw()

	func _draw() -> void:
		if ph < 0.62:
			return
		var f := (ph - 0.62) / 0.38
		f = f * f * (3.0 - 2.0 * f)
		var bw := size.x * 0.26
		var x := lerpf(-1.6 * bw, 5.2 * bw, f)
		var sk := size.y * 0.364
		var mid := Color(1, 1, 1, 0.3)
		var cl := Color(1, 1, 1, 0)
		var pts := PackedVector2Array([Vector2(x + sk, 0), Vector2(x + bw * 0.5 + sk, 0), Vector2(x + bw + sk, 0), Vector2(x + bw, size.y), Vector2(x + bw * 0.5, size.y), Vector2(x, size.y)])
		draw_polygon(PackedVector2Array([pts[0], pts[1], pts[4], pts[5]]), PackedColorArray([cl, mid, mid, cl]))
		draw_polygon(PackedVector2Array([pts[1], pts[2], pts[3], pts[4]]), PackedColorArray([mid, cl, cl, mid]))


static func st_btn(sec := false, pad_v := -1.0) -> UiStyle:
	var pv := (15 + 4 * D()) if pad_v < 0 else pad_v
	var s: UiStyle
	if sec:
		s = st([lin(180, [Color("#2b303c"), Color("#1c2028")])], 0, NONE, [14, pv])
		s.edges = [[0.0, S, Color(1, 1, 1, 0.08)], [3 * S, 0.0, ACC]]
	else:
		s = st([lin(180, [[0.0, Color("#ff3a2a")], [0.42, Color("#e10600")], [1.0, Color("#b30500")]])], 0, NONE, [14, pv])
		s.edges = [[0.0, S, Color(1, 1, 1, 0.3)]]
	s.cut = [0.0, 13 * S, 0.0, 13 * S]
	return s


static func _shadowed(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(1, roundi(S)))
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l


## .btn — botón grande con las esquinas en chaflán. sub = línea pequeña de debajo (<small>).
## sec=true → .btn.sec (gris con filo rojo). pad_v = padding-block CSS (15+4d por defecto; 9 en los compactos).
static func btn(txt: String, cb: Callable = Callable(), sub := "", sec := false, pad_v := -1.0) -> Tap:
	var col := vbox(2, [_shadowed(t(txt, "d8 20/1.2 ls.04 U c", Color.WHITE))])
	if sub != "":
		var sm := _shadowed(t(sub, "b5 12.5 c w", Color(1, 1, 1, 0.85)))
		col.add_child(sm)
	var b := tap(st_btn(sec, pad_v), cb)
	b.add_child(col)
	if not sec:
		b.add_child(Shine.new())
	return b


## .plus — botón rojo pequeño de comprar/mejorar (54×46 mínimo). Desactivado: gris
static func plus(txt: String, cb: Callable = Callable(), enabled := true, h := 46.0) -> Tap:
	var s := st([solid(ACC if enabled else PANEL2)], 5, NONE, [6, 0])
	var b := tap(s, cb, t(txt, "d8 17 c", Color.WHITE if enabled else MUTE))
	b.custom_minimum_size = Vector2(54, h) * S
	b.dim_off = false
	b.disabled = not enabled
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


static func _st_key(radius := 5.0) -> UiStyle:
	# .ch button, .st2 button, .pgr button
	var s := st([lin(180, [Color("#272c37"), Color("#1d2129")])], radius)
	s.edges = [[0.0, S, Color(1, 1, 1, 0.06)]]
	return s


static func _st_on(radius := 7.0) -> UiStyle:
	# .seg button.on, .ch button.on
	var s := st([lin(180, [Color.WHITE, Color("#d5d9e0")])], radius)
	s.shadows = [[0.0, 2 * S, 9 * S, Color(0, 0, 0, 0.45)]]
	s.ring = [S, Color(1, 1, 1, 0.5)]
	return s


static func _badge(n: Variant, ring_c: Color) -> PanelContainer:
	# globo rojo con número (.seg button u, .tabs button u)
	var s := st([solid(Color("#ff2d20"))], 8, NONE, [3.5, 0])
	s.ring = [2 * S, ring_c]
	var b := box(s, t(str(n), "d8 10.5/1.5 c", Color.WHITE))
	b.custom_minimum_size = Vector2(16, 16) * S
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## .seg — selector de sub-pestañas. cb(i) al pulsar. badges = [0, 2, 0…] globos rojos con número
static func seg(names: Array, sel: int, cb: Callable = Callable(), badges: Array = []) -> PanelContainer:
	var row := hbox(5)
	for i in names.size():
		var on := i == sel
		var b := tap(_st_on(7) if on else st([], 7), cb.bind(i) if cb.is_valid() else Callable(), margin(t(str(names[i]), "d7 13.5/1.2 ls.05 U c", BG if on else MUTE), 2, 8, 2, 8))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 38 * S     # .seg button{min-height:38px} (regla antigua que sigue valiendo)
		if i < badges.size() and badges[i]:
			var u := _badge(badges[i], BG)
			u.size_flags_horizontal = Control.SIZE_SHRINK_END
			u.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var mm := margin(u, 0, -5, -2, 0)
			mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(mm)
		row.add_child(b)
	var s := st([solid(Color(22 / 255.0, 25 / 255.0, 32 / 255.0, 0.85))], 10, LINE, [4, 4])
	s.edges = [[0.0, S, Color(1, 1, 1, 0.04)]]
	return box(s, row)


## .ch — fila de opciones (Ajustes: Fácil/Medio/Difícil). cb(i)
static func ch(names: Array, sel: int, cb: Callable = Callable(), pad_v := 10.0, size := 14.0) -> HBoxContainer:
	var row := hbox(6)
	for i in names.size():
		var on := i == sel
		var b := tap(_st_on(5) if on else _st_key(5), cb.bind(i) if cb.is_valid() else Callable(), margin(t(str(names[i]), "d7 %s/1.2 ls.04 U c" % size, BG if on else MUTE), 2, pad_v, 2, pad_v))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	return row


## .chips — píldoras que saltan de línea. sel = índice o lista de índices marcados. cb(i)
static func chips(names: Array, sel: Variant = -1, cb: Callable = Callable()) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", roundi(6 * S))
	f.add_theme_constant_override("v_separation", roundi(6 * S))
	f.mouse_filter = Control.MOUSE_FILTER_PASS
	for i in names.size():
		var on: bool = (sel is Array and (sel as Array).has(i)) or (sel is int and sel == i)
		var s := st([solid(Color.WHITE if on else PANEL2)], 18, Color.WHITE if on else LINE, [10, 6])
		if on:
			s.shadows = [[0.0, 2 * S, 8 * S, Color(0, 0, 0, 0.4)]]
		f.add_child(tap(s, cb.bind(i) if cb.is_valid() else Callable(), t(str(names[i]), "b6 13", Color("#111111") if on else INK)))
	return f


## .st2 — paso −/+ con el valor en medio. cb(-1) o cb(+1)
static func st2(value: String, cb: Callable = Callable(), minus := "‹", plus_txt := "›") -> HBoxContainer:
	var mk := func(tx: String, d: int) -> Tap:
		var b := tap(_st_key(5), cb.bind(d) if cb.is_valid() else Callable(), t(tx, "d7 18 c"))
		b.custom_minimum_size = Vector2(36, 34) * S
		return b
	var v := t(value, "d7 17 ls.04 U c")
	v.custom_minimum_size.x = 74 * S
	return hbox(4, [mk.call(minus, -1), v, mk.call(plus_txt, 1)])


## .pgw/.pgr — paginador: muestra una página cada vez y debajo «‹  1 / 4  ›». pages = lista de nodos.
## El paginador se oculta si solo hay una página. start = página inicial. Devuelve la columna.
static func pager(pages: Array, start := 0, gap := 8.0) -> VBoxContainer:
	var w := vbox(gap)
	var n := pages.size()
	for i in n:
		(pages[i] as Control).visible = i == start
		w.add_child(pages[i])
	if n > 1:
		var lab := t("%d / %d" % [start + 1, n], "d7 14 ls.06 c", MUTE)
		lab.custom_minimum_size.x = 52 * S
		var st8 := {"i": start}
		var go := func(d: int) -> void:
			st8.i = (int(st8.i) + d + n) % n
			for k in n:
				(pages[k] as Control).visible = k == int(st8.i)
			lab.text = "%d / %d" % [int(st8.i) + 1, n]
		var mk := func(tx: String, d: int) -> Tap:
			var b := tap(_st_key(8), go.bind(d), t(tx, "d7 19 c"))
			b.custom_minimum_size = Vector2(44, 32) * S
			return b
		var r := hbox(14, [mk.call("‹", -1), lab, mk.call("›", 1)])
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		w.add_child(r)
	return w


## reparte una lista de nodos en páginas de «per» elementos (cada página es una columna con separación gap)
static func pages(items: Array, per: int, gap := 10.0) -> Array:
	var out := []
	var i := 0
	while i < items.size():
		out.append(vbox(gap, items.slice(i, i + per)))
		i += per
	if out.is_empty():
		out.append(vbox())
	return out


## filas extra que caben en pantallas altas (xRows de la web): rh = alto CSS de una fila
static func x_rows(rh := 44.0) -> int:
	var tree := Engine.get_main_loop() as SceneTree
	var uih := tree.root.get_visible_rect().size.y / S if tree else 640.0
	return maxi(0, floori((uih - 620.0 - 130.0 * D()) / (rh + 8.0 * D())))


## .tabs — barra de pestañas del pie. items = [{txt, icon:Texture2D, badge:int, icon_w, icon_h, icon_rot, icon_dy}], cb(i).
## El icono se dibuja a icon_w×icon_h px CSS (27×27 por defecto) centrado en un hueco de 34×27 del que puede
## salirse. Medidas de la web: SVG 27×27 · coche 48×48 girado −90° (62 si no es kart) · volante 48×33 ·
## casco 38×32 · escudo 28×28. Los iconos los da Svg (tab_tex, car_web_tex, volante_tex, helmet_tex, logo_tex).
static func tabs(items: Array, sel: int, cb: Callable = Callable()) -> PanelContainer:
	var row := hbox(0)
	for i in items.size():
		var it: Dictionary = items[i]
		var on := i == sel
		var s := st([lin(0, [[0.0, Color(225 / 255.0, 6 / 255.0, 0, 0.26)], [0.72, Color(225 / 255.0, 6 / 255.0, 0, 0)], [1.0, Color(225 / 255.0, 6 / 255.0, 0, 0)]])] if on else [], 0, NONE, [2, 9])
		if on:
			s.edges = [[0.0, -3 * S, ACC]]
		var ic := gap(34, 27)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if it.get("icon") != null:
			# el icono se centra en un hueco de 34×27 y puede salirse de él (como el coche y el casco de la web)
			var iw := float(it.get("icon_w", 27)) * S
			var ih := float(it.get("icon_h", 27)) * S
			var tr := TextureRect.new()
			tr.texture = it.icon
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.size = Vector2(iw, ih)
			tr.position = Vector2(34 * S - iw, 27 * S - ih) * 0.5 + Vector2(0, float(it.get("icon_dy", 0)) * S)
			tr.pivot_offset = tr.size * 0.5
			tr.rotation_degrees = float(it.get("icon_rot", 0))
			tr.modulate = Color.WHITE if on else Color(0.8, 0.8, 0.8, 0.72)
			ic.add_child(tr)
		var col := vbox(2, [ic, t(str(it.get("txt", "")), "d7 11.5/1.2 ls.06 U c", INK if on else MUTE)])
		var b := tap(s, cb.bind(i) if cb.is_valid() else Callable(), col)
		b.feedback = false
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if int(it.get("badge", 0)) > 0:
			var u := _badge(it.badge, PANEL)
			u.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			u.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var mm := margin(u, 31, 4, 0, 0)
			mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(mm)
		row.add_child(b)
	var bar := st([solid(Color(17 / 255.0, 19 / 255.0, 25 / 255.0, 0.94))])
	bar.edges = [[0.0, S, Color("#333a47")]]
	bar.shadows = [[0.0, -10 * S, 24 * S, Color(0, 0, 0, 0.35)]]
	return box(bar, row)


# =====================================================================================================
#  filas clave-valor, cifras y listas
# =====================================================================================================

## lista de filas con una línea entre ellas (border-bottom … :last-child{border:0}). pad_v = padding-block CSS
static func rows(kids: Array, pad_v := 0.0, col: Color = LINE) -> VBoxContainer:
	var v := vbox(0)
	var first := true
	for k in kids:
		if k == null:
			continue
		if not first:
			v.add_child(line(col))
		first = false
		v.add_child(margin(k, 0, pad_v, 0, pad_v) if pad_v > 0.0 else k)
	return v


## .kv — una fila «clave ……… VALOR». v puede ser texto o un nodo (un Ui.st2, un enlace…). vcol = color del valor
static func kv(k: String, v: Variant, vcol: Color = INK, vsize := 17.0) -> HBoxContainer:
	var kl := t(k, "b4 14 e", MUTE)
	var vl: Control = v if v is Control else t(str(v), "d7 %s ls.04 U" % vsize, vcol)
	var h := hbox(8, [kl, vl])
	h.custom_minimum_size.y = 0
	return h


## varias .kv seguidas con sus líneas: pares [[clave, valor(, color)], …]
static func kvs(pairs: Array) -> VBoxContainer:
	var ks := []
	for p: Array in pairs:
		ks.append(kv(str(p[0]), p[1], p[2] if p.size() > 2 else INK))
	return rows(ks, 7 + 5 * D())


## .gain — cajas de cifras con filo rojo. items = [[valor, etiqueta(, color)], …].
## kind: "" normal · "slim" (valor y etiqueta en línea) · "g4" (centradas, compactas) · "stg"
static func gain(items: Array, kind := "") -> HBoxContainer:
	var row := hbox(8 if kind == "" or kind == "slim" else 6)
	for it: Array in items:
		var col: Color = it[2] if it.size() > 2 else INK
		var pd := [12, 11 + 7 * D()]
		var inner: Control
		match kind:
			"slim":
				pd = [10, 7, 10, 6]
				var h := hbox(6, [t(str(it[0]), "d8 17.5/1 U", col), t(str(it[1]), "b4 11.5 e", MUTE)])
				(h.get_child(0) as Control).size_flags_vertical = Control.SIZE_SHRINK_END
				(h.get_child(1) as Control).size_flags_vertical = Control.SIZE_SHRINK_END
				inner = h
			"g4", "stg":
				pd = [6, 9, 6, 8] if kind == "g4" else [8, 7]
				inner = vbox(2, [t(str(it[0]), "d8 20/1 U c", col), t(str(it[1]), "b4 10.5 c e", MUTE)])
			_:
				inner = vbox(1, [t(str(it[0]), "d8 22/1 U", col), t(str(it[1]), "b4 12 e", MUTE)])
		var s := st([lin(180, [Color("#272c37"), Color("#1b1f27")])], 10, NONE, pd)
		s.edges = [[0.0, 2 * S, Color(225 / 255.0, 6 / 255.0, 0, 0.8)]]
		s.shadows = [[0.0, 6 * S, 14 * S, Color(0, 0, 0, 0.25)]]
		var b := box(s, inner)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	return row


## .fx — píldoras de efecto (Afición +3 en verde, Equipo −2 en rojo). items = [[texto, "up"|"dn"|""], …]
static func fx(items: Array) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", roundi(7 * S))
	f.add_theme_constant_override("v_separation", roundi(7 * S))
	for it: Array in items:
		var k: String = it[1] if it.size() > 1 else ""
		f.add_child(box(st([solid(PANEL2)], 14, NONE, [10, 5]), t(str(it[0]), "d7 13/1.2 ls.06 U", OK if k == "up" else BAD if k == "dn" else INK)))
	return f


# =====================================================================================================
#  etiquetas pequeñas
# =====================================================================================================

## color con alfa (color-mix(in srgb, c N%, transparent))
static func mix(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


## color de la valoración de un piloto (vcol de la web)
static func vcol(v: float) -> Color:
	return YEL if v >= 86 else OK if v >= 78 else BLUE if v >= 70 else MUTE


## .wvl — cajita con la valoración (color según vcol). small=true → .wvl.s (la de las tablas)
static func wvl(v: Variant, col: Variant = null, small := true) -> PanelContainer:
	var c: Color = col if col is Color else vcol(float(v))
	var b := box(st([solid(mix(c, 0.15))], 4, NONE, [3, 0] if small else [4, 1]), t(str(v), "d8 12/1.25 c" if small else "d8 15/1.2 c", c))
	b.custom_minimum_size.x = (22 if small else 30) * S
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## .tg — etiqueta gris mini. kind: "" · "rk" (novato, verde) · "hs" (dorada)
static func tg(txt: String, kind := "") -> PanelContainer:
	var bgc := PANEL2
	var fg := MUTE
	if kind == "rk":
		bgc = Color("#1f5f3a")
		fg = Color("#bff5d2")
	elif kind == "hs":
		bgc = Color("#6a4a12")
		fg = Color("#ffe2a0")
	return align(box(st([solid(bgc)], 3, NONE, [5, 1]), t(txt, "d7 10.5/1.2 ls.06 U", fg)), "m") as PanelContainer


## .bdg — insignia morada (o del color que pases)
static func bdg(txt: String, bgc: Color = ACC2, fg: Color = Color("#08090c")) -> PanelContainer:
	return align(box(st([solid(bgc)], 4, NONE, [8, 3]), t(txt, "d7 12/1.2 ls.07 U", fg)), "lm") as PanelContainer


## .flp — «VR» morado de vuelta rápida
static func flp(txt := "VR") -> PanelContainer:
	return align(box(st([solid(Color("#8a3ffc"))], 3, NONE, [4, 1]), t(txt, "d8 9.5/1.2 ls.05", Color.WHITE)), "m") as PanelContainer


## etiqueta con borde de color (.ckt u). filled=true → fondo blanco y texto oscuro (la elegida)
static func tagbox(txt: String, col: Color = INK, filled := false) -> PanelContainer:
	var s := st([solid(Color.WHITE)] if filled else [], 4, Color.WHITE if filled else col, [7, 1, 7, 0])
	return align(box(s, t(txt, "d8 11.5/1.3 ls.08 U", BG if filled else col)), "m") as PanelContainer


## etiqueta roja inclinada (.rbh em: «RONDA 6 DE 6», «KARTING», «VALORACIÓN»)
static func slant(txt: String, bgc: Color = ACC, fg: Color = Color.WHITE) -> PanelContainer:
	var s := st([solid(bgc)], 3, NONE, [8, 2, 8, 1])
	s.skew_x = 0.14     # skewX(-8deg)
	var b := box(s, t(txt, "d7i 11/1.3 ls.12 U", fg))
	return align(b, "lm") as PanelContainer


## .tyc — círculo del compuesto de neumático (B, M, D, L)
static func tyc(letter: String, col: Color, size := 15.0) -> PanelContainer:
	var s := st([solid(Color(0, 0, 0, 0.45))], size * 0.5)
	s.border_w = 1.5 * S
	s.border_c = col
	var b := box(s, t(letter, "d8 %s/1 c" % (size * 0.57), col))
	b.custom_minimum_size = Vector2(size, size) * S
	return align(b, "cm") as PanelContainer


## punto de color con borde (.tb i, .chip): el color de un equipo
static func dot(col: Color, size := 11.0) -> PanelContainer:
	var s := st([solid(col)], size * 0.5)
	s.border_w = 1.5 * S
	s.border_c = Color(1, 1, 1, 0.5)
	var b := box(s)
	b.custom_minimum_size = Vector2(size, size) * S
	return align(b, "cm") as PanelContainer


## círculo con un número dentro (.wrr>i rojo, .ckr>i del color de la zona con halo)
static func num_dot(n: Variant, bgc: Color = ACC, fg: Color = Color.WHITE, glow := false) -> PanelContainer:
	var s := st([solid(bgc)], 12)
	if glow:
		s.shadows = [[0.0, 0.0, 8 * S, bgc]]
	var b := box(s, t(str(n), "d8 13.5/1 c", fg))
	b.custom_minimum_size = Vector2(24, 24) * S
	return align(b, "cm") as PanelContainer


## .psc — cajitas de color con rótulo pequeño encima: items = [[rótulo, valor, Color], …]
static func psc(items: Array) -> HBoxContainer:
	var row := hbox(5)
	for it: Array in items:
		var c: Color = it[2]
		var b := box(st([solid(mix(c, 0.14))], 5, mix(c, 0.45), [0, 3, 0, 2]), vbox(0, [t(str(it[0]), "d7 9 ls.1 U c", MUTE), t(str(it[1]), "d7 10.5 ls.06 U c", c)]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	return row


## .psu / .cxn i — cifras mini con fondo del color de su zona: items = [[texto, Color], …]
static func psu(items: Array) -> HBoxContainer:
	var row := hbox(3)
	for it: Array in items:
		var c: Color = it[1]
		var b := box(st([solid(mix(c, 0.16))], 3), t(str(it[0]), "d7 12/1.4 c", c))
		b.custom_minimum_size.x = 22 * S
		row.add_child(b)
	return row


# =====================================================================================================
#  barras
# =====================================================================================================

## barra de progreso lisa (.meter div, .tmb): frac 0..1, alto CSS, color y fondo
static func bar(frac: float, col: Color = OK, h := 7.0, bgc: Color = PANEL2, glow := true) -> Control:
	var back := box(st([solid(bgc)], h * 0.5))
	back.custom_minimum_size.y = h * S
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fs := st([solid(col)], h * 0.5)
	if glow:
		fs.shadows = [[0.0, 0.0, 8 * S, mix(col, 0.45)]]
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", fs)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_right = clampf(frac, 0.0, 1.0)
	fill.anchor_bottom = 1.0
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)
	back.add_child(holder)
	return back


## .meter — «Afición ▬▬▬▬ 40»: etiqueta (74 px), barra y valor
static func meter(label: String, frac: float, value: String, col: Color = OK) -> HBoxContainer:
	var a := t(label, "b4 14", MUTE)
	a.custom_minimum_size.x = 74 * S
	var v := t(value, "d7 16 r")
	v.custom_minimum_size.x = 30 * S
	return hbox(10, [a, bar(frac, col), v])


## .lv — barra de niveles a trozos: on encendidos de total. rq = trozos en amarillo a partir de «on» (requisito)
static func lv(on: int, total: int, col: Color = OK, h := 8.0, rq := 0, gap_px := 3.0, radius := 2.0, off: Color = PANEL2) -> HBoxContainer:
	var row := hbox(gap_px)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in total:
		var c := col if i < on else GOLD if i < on + rq else off
		var s := st([solid(c)], radius)
		if i < on:
			s.shadows = [[0.0, 0.0, 8 * S, mix(col, 0.45)]]
		var p := box(s)
		p.custom_minimum_size.y = h * S
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
	return row


## .lvl — rayitas amarillas del nivel de un equipo (16×5 px cada una)
static func lvl(on: int, total := 5) -> HBoxContainer:
	var row := hbox(3)
	for i in total:
		var s := st([solid(Color("#ffcc00") if i < on else PANEL2)], 2)
		if i < on:
			s.shadows = [[0.0, 0.0, 6 * S, Color(1, 0.8, 0, 0.5)]]
		var p := box(s)
		p.custom_minimum_size = Vector2(16, 5) * S
		row.add_child(p)
	return align(row, "l") as HBoxContainer


## .prof — fila «Ritmo ▬▬▬▬▬▬ 84» de la ficha de piloto (etiqueta 104 px, niveles, cifra verde)
static func prof(label: String, on: int, total: int, value: String, col: Color = OK) -> HBoxContainer:
	var a := t(label, "b4 12.5", MUTE)
	a.custom_minimum_size.x = 104 * S
	var v := t(value, "d7 15 r", col)
	v.custom_minimum_size.x = 18 * S
	return hbox(8, [a, lv(on, total, col), v])


# =====================================================================================================
#  tablas (.tb)
# =====================================================================================================

## fila genérica de tabla: posición (34 px, gris), centro (cualquier nodo, se estira) y valor a la derecha.
## me=true → tu fila: fondo dorado tenue y filo dorado a la izquierda. val puede ser texto o nodo.
static func trow(pos: Variant, mid: Control, val: Variant = null, me := false, pad_v := -1.0) -> PanelContainer:
	var pv := (4 + 4 * D()) if pad_v < 0 else pad_v
	var s := st([solid(mix(GOLD, 0.09))] if me else [], 0, NONE, [2, pv])
	if me:
		s.edges = [[3 * S, 0.0, GOLD]]
	var row := hbox(0)
	var pl := t(str(pos), "b7 13.5" if me else "b4 13.5", GOLD if me else MUTE)
	pl.custom_minimum_size.x = 24 * S
	row.add_child(margin(pl, 8, 0, 0, 0))
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mid)
	var vc: Control = val if val is Control else (t(str(val), "b7 13.5 r", GOLD if me else INK) if val != null else null)
	if vc:
		row.add_child(vc)
	var p := box(s, row)
	p.set_meta("val", vc)
	return p


## fila de clasificación (td.lg): escudo, nombre y debajo el equipo en gris; puntos a la derecha
static func trow_lg(pos: Variant, logo: Texture2D, name: String, sub: String, val: Variant, me := false) -> PanelContainer:
	var names := vbox(0, [t(name, ("b7" if me else "b6") + " 13.5/1.15 e", GOLD if me else INK), t(sub, "b4 11/1.15 e", MUTE)])
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return trow(pos, hbox(9, [img(logo, 24, 24) if logo else null, names]), val, me)


## fila de resultados (.l1): escudo, nombre, valoración, equipo pequeño y tiempo. rating<=0 → sin cajita.
## extra = nodo que va tras el nombre (p. ej. Ui.flp() de vuelta rápida)
static func trow_l1(pos: Variant, logo: Texture2D, name: String, rating: float, team: String, val: Variant, me := false, extra: Control = null) -> PanelContainer:
	var nm := t(name, "b6 13.5 e", ME if me else INK)
	var tm := t(team, "b4 11 e", MUTE)
	tm.size_flags_stretch_ratio = 1.6
	var mid := hbox(7, [img(logo, 22, 22) if logo else null, nm, extra, wvl(int(rating)) if rating > 0 else null, tm])
	return trow(pos, mid, val, me, 5)


## fila con punto de color: nombre y, en pequeño, el equipo en la misma línea (tabla del fin de temporada)
static func trow_dot(pos: Variant, col: Color, name: String, sub: String, val: Variant, me := false) -> PanelContainer:
	var mid := hbox(7, [dot(col), t(name, ("b7" if me else "b4") + " 13.5", GOLD if me else INK), t(sub, "b4 11 e", MUTE)])
	return trow(pos, mid, val, me)


## .tb — tabla: filas (Ui.trow…) separadas por líneas
static func tb(tr_rows: Array) -> VBoxContainer:
	_even_vals(tr_rows)
	return rows(tr_rows)


## la columna de la derecha mide lo mismo en todas las filas (como las columnas de una tabla HTML)
static func _even_vals(tr_rows: Array) -> void:
	var w := 0.0
	for r in tr_rows:
		if r is Control and (r as Control).has_meta("val") and (r as Control).get_meta("val") != null:
			w = maxf(w, ((r as Control).get_meta("val") as Control).get_combined_minimum_size().x)
	for r in tr_rows:
		if r is Control and (r as Control).has_meta("val") and (r as Control).get_meta("val") != null:
			((r as Control).get_meta("val") as Control).custom_minimum_size.x = w


## tabla paginada como pager(...,{table:1}) de la web: per filas por página (+ las que quepan), empieza
## en la página que tiene tu fila si me_index >= 0
static func tb_pager(tr_rows: Array, per: int, me_index := -1) -> VBoxContainer:
	per += x_rows(44)
	_even_vals(tr_rows)
	var pgs := []
	var i := 0
	while i < tr_rows.size():
		pgs.append(rows(tr_rows.slice(i, i + per)))
		i += per
	if pgs.is_empty():
		pgs.append(vbox())
	return pager(pgs, maxi(0, me_index / per) if me_index >= 0 else 0)


## .hfh — cabecera de columnas de las tablas del salón de la fama: «CAMPEÓN ……… AÑOS  TÍT.»
static func hfh(left: String, cols: Array, col_w := 38.0) -> HBoxContainer:
	var a := t(left, "d6 10 ls.08 U", MUTE)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := hbox(0, [margin(a, 28, 0, 0, 3)])
	(h.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c in cols:
		var l := t(str(c), "d6 10 ls.08 U r", MUTE)
		l.custom_minimum_size.x = col_w * S
		h.add_child(l)
	return h


## td.hn — cifra de columna de esas tablas (38 px a la derecha). top=true → dorada y más grande
static func hn(v: Variant, top := false, col_w := 38.0) -> Label:
	var l := t(str(v), "d7 %s r" % (18 if top else 15), GOLD if top else INK)
	l.custom_minimum_size.x = col_w * S
	return l


# =====================================================================================================
#  piloto, equipo y coche
# =====================================================================================================

## .drv — cabecera de piloto: casco, nombre grande y línea gris. right = nodo a la derecha (dorsal, enlaces).
## name_size 23 (21 en la cabecera de Trayectoria, .hd0). sub puede llevar un nodo delante (bandera) con sub_pre.
static func drv(helmet: Texture2D, name: String, sub: String, right: Control = null, name_size := 23.0, helmet_w := 50.0, sub_pre: Control = null) -> HBoxContainer:
	var line2: Control = t(sub, "b4 13 e", MUTE)
	if sub_pre:
		line2 = hbox(5, [sub_pre, line2])
	var txt := vbox(3, [t(name, "d8 %s/1 ls.04 U e" % name_size), line2])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return hbox(12, [img(helmet, helmet_w, helmet_w * 0.86) if helmet else null, txt, right])


## cabecera de la pantalla Trayectoria (.drv.hd0): casco, nombre, «Karting · Equipo», ⚙ y Guardar/Salir
static func drv_head(helmet: Texture2D, name: String, sub: String, on_set: Callable, on_save: Callable, on_exit: Callable, flag: Texture2D = null) -> HBoxContainer:
	var links := vbox(0, [lnk("Guardar", on_save, OK, 12), lnk("Salir", on_exit, MUTE, 12)])
	for l in links.get_children():
		(l as Tap).add_theme_stylebox_override("panel", st([], 0, NONE, [2, 3]))
		(l as Control).size_flags_horizontal = Control.SIZE_SHRINK_END
	var gear := lnk("⚙", on_set, MUTE, 19)
	return drv(helmet, name, sub, hbox(4, [gear, links]), 21, 50, img(flag, 15.5, 11) if flag else null)


## .lic — carné de piloto: casco, nombre (pequeño) y apellido (grande), dos líneas grises y el dorsal sobre
## la banda roja inclinada de la derecha
static func lic(helmet: Texture2D, first: String, last: String, line1: String, line2: String, num: Texture2D = null, flag: Texture2D = null, num_w := 44.0) -> PanelContainer:
	var s := st([lin(135, [[0.0, Color("#242a38")], [0.7, Color("#171a21")], [1.0, Color("#171a21")]])], 14, Color("#3a4152"), [12, 12])
	s.edges = [[0.0, S, Color(1, 1, 1, 0.08)]]
	var band := Skew.new()
	band.col = mix(ACC, 0.9)
	var l1: Control = t(line1, "b4 13 e", SOFT)
	if flag:
		l1 = hbox(4, [img(flag, 15.5, 11), l1])
	var txt := vbox(0, [t(first, "d6 16/1.1 ls.08 U e", SOFT) if first != "" else null, t(last, "d8 30/0.95 ls.02 U e"), gap(0, 5), l1, t(line2, "b4 13 e", SOFT)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := hbox(14, [img(helmet, 96, 80) if helmet else gap(96, 80), txt, gap(56, 0)])
	var p := box(s, row)
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.add_child(band)
	p.move_child(band, 0)
	if num:
		p.add_child(margin(align(img(num, num_w), "rb"), 0, 0, -2, -8))
	return p


## banda inclinada de color pegada a la derecha (.lic:after, .ctm .ctb). Se dibuja sobre toda la caja
## (el padre la recorta a su forma con clip_children).
class Skew extends Control:
	var col := Color("#e10600")
	var col2 := Color(0, 0, 0, 0)
	var ctm := false    # false: banda roja del carné · true: banda de dos colores del contrato
	var padc := 12.0    # relleno CSS del panel padre (la banda se mide sobre la caja entera)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _band(x0: float, x1: float, k: float, cy: float, y0: float, y1: float, c: Color) -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(x0 + k * (cy - y0), y0), Vector2(x1 + k * (cy - y0), y0), Vector2(x1 + k * (cy - y1), y1), Vector2(x0 + k * (cy - y1), y1)]), c)

	func _draw() -> void:
		var p := padc * Ui.S
		var W := size.x + 2.0 * p
		var H := size.y + 2.0 * p
		var y0 := -p
		var y1 := size.y + p
		if not ctm:
			# right:-30px; top:-10px; width:120px; height:200px; skewX(-20deg)
			_band(W - 90.0 * Ui.S - p, W + 30.0 * Ui.S - p, 0.364, 90.0 * Ui.S - p, y0, y1, col)
		else:
			# franja del 42 % derecho con linear-gradient(105deg, tc 30%–64%, t2 64%–76%)
			var w := W * 0.42
			var L := 0.966 * w + 0.259 * H
			var cx := W - w * 0.5 - p
			var cy := H * 0.5 - p
			_band(cx - 0.2 * L / 0.966, cx + 0.14 * L / 0.966, 0.268, cy, y0, y1, col)
			_band(cx + 0.14 * L / 0.966, cx + 0.26 * L / 0.966, 0.268, cy, y0, y1, col2)


## .carbox — caja con el coche en el centro sobre foco gris. h = alto CSS (92+80d por defecto)
static func carbox(car: Texture2D, h := -1.0, car_w := 127.0) -> PanelContainer:
	var s := st([rad(0.5, 0.6, 0.75, 0.9, [[0.0, Color("#444955")], [0.75, Color("#1c1f26")], [1.0, Color("#1c1f26")]])], 5, LINE)
	var p := box(s, img(car, car_w) if car else null)
	p.custom_minimum_size.y = (92 + 80 * D() if h < 0 else h) * S
	return p


## .offer dentro de .pn.tcard — tarjeta de oferta de un equipo: escudo, nombre, nivel (rayitas), texto gris,
## miniatura del coche arriba a la derecha y debajo lo que pases en kids (p. ej. Ui.btn("Ver contrato", …, true))
static func tcard(logo: Texture2D, name: String, level: int, sub: String, col: Color, thumb: Texture2D = null, kids: Array = []) -> PanelContainer:
	var s := st_pn()
	s.accent = ["l", 5 * S, col]
	s.content_margin_left = 18 * S
	var info := vbox(0, [t(name, "d8 19/1.15 ls.04 U e"), margin(lvl(level), 0, 5, 0, 2), t(sub, "b4 12.5 w", MUTE)])
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := hbox(12, [img(logo, 44) if logo else null, info, img(thumb, 52) if thumb else null])
	if thumb:
		(head.get_child(head.get_child_count() - 1) as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return box(s, vbox(8, [head] + kids))


## .pn.ctm — cabecera de equipo del contrato: franja lateral y banda diagonal con los dos colores del equipo
static func ctm(logo: Texture2D, name: String, sub: String, level: int, col: Color, col2: Color) -> PanelContainer:
	var s := st_pn()
	s.shadows = []
	s.accent = ["l", 5 * S, col]
	s.content_margin_left = 18 * S
	var band := Skew.new()
	band.col = mix(col, 0.22)
	band.col2 = mix(col2, 0.22)
	band.ctm = true
	band.padc = 14.0
	var info := vbox(0, [t(name, "d8 20/1.15 ls.02 U e"), t(sub, "b4 12.5 e", MUTE), margin(lvl(level), 0, 5, 0, 0)])
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := box(s, hbox(12, [img(logo, 44) if logo else null, info]))
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.add_child(band)
	p.move_child(band, 0)
	return p


## .tdd — tarjeta de piloto apaisada (jornada de pruebas): casco, línea pequeña, apellido y rótulo; dorsal a la derecha
static func tdd(helmet: Texture2D, small: String, name: String, em: String, right: Control = null, flag: Texture2D = null) -> PanelContainer:
	var s := st([lin(100, [[0.0, Color("#262b37")], [0.7, Color("#171a21")], [1.0, Color("#171a21")]])], 12, Color("#343b4a"), [12, 4 + 4 * D()])
	s.accent = ["l", 4 * S, ACC]
	s.content_margin_left = 14 * S
	var sm: Control = t(small, "b6 13", SOFT)
	if flag:
		sm = hbox(4, [img(flag, 15.5, 11), sm])
	var txt := vbox(0, [sm, t(name, "d8 26/1 ls.03 U e"), t(em, "d7 12 ls.08 U", MUTE)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box(s, hbox(12, [img(helmet, 52, 40) if helmet else null, txt, right]))


## .tdr — fila con filo de color: rótulo grande a la izquierda (P1–9), título, texto gris e iconos a la derecha
static func tdr(tag: String, title: String, sub: String, col: Color, icons: Array = []) -> PanelContainer:
	var s := st([lin(90, [Color("#1f232c"), Color("#161920")])], 9, Color("#2e3440"), [10, 6])
	s.accent = ["l", 4 * S, col]
	s.content_margin_left = 13 * S
	var tl := t(tag, "d8 19 ls.02", col)
	tl.custom_minimum_size.x = 58 * S
	var txt := vbox(0, [t(title, "d7 14.5/1.15 ls.03 U e"), t(sub, "b4 11.5 e", MUTE)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ic := hbox(2)
	for tx in icons:
		ic.add_child(img(tx, 20 + 6 * D()))
	return box(s, hbox(8, [tl, txt, ic]))


## .tdc — píldoras oscuras «[b]3[/b] vueltas»: items = [[negrita, texto], …] (cualquiera de los dos puede ir vacío)
static func tdc(items: Array) -> HBoxContainer:
	var row := hbox(6)
	for it: Array in items:
		var kids := []
		for j in 2:
			if str(it[j]) != "":
				var bold: bool = (j == 0) != bool(it[2] if it.size() > 2 else false)
				kids.append(t(str(it[j]), "d8 14 ls.03" if bold else "b6 12", Color.WHITE if bold else SOFT))
		row.add_child(box(st([solid(Color(10 / 255.0, 12 / 255.0, 16 / 255.0, 0.75))], 14, Color("#343b4a"), [10, 4]), hbox(4, kids)))
	return row


## .tmv — duelo con tu compañero: dos columnas (casco, nombre, texto, puntos), «+60» en medio y barra debajo.
## a y b = {helmet:Texture2D, name, sub, pts, me:bool}; frac = tu parte de los puntos
static func tmv(a: Dictionary, b: Dictionary, mid: String, frac: float, col: Color) -> VBoxContainer:
	var mk := func(d: Dictionary) -> VBoxContainer:
		var me := bool(d.get("me", false))
		var v := vbox(0, [img(d.get("helmet"), 44, 38) if d.get("helmet") else null, margin(t(str(d.get("name", "")), "d8 15/1.1 ls.03 U c e", YEL if me else INK), 0, 2, 0, 0), t(str(d.get("sub", "")), "b4 11 c", MUTE), margin(t(str(d.get("pts", "")), "d8 24/1 c"), 0, 3, 0, 0)])
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.modulate.a = 1.0 if me else 0.82
		return v
	var x := align(box(st([solid(Color(1, 1, 1, 0.06))], 4, NONE, [6, 2]), t(mid, "d8 15", MUTE)), "cm")
	return vbox(6, [hbox(4, [mk.call(a), x, mk.call(b)]), margin(bar(frac, col, 5, Color(1, 1, 1, 0.14)), 6, 0, 6, 0)])


## .spz — patrocinadores de un equipo: logo principal + texto, y debajo los demás logos
static func spz(main: Texture2D, txt_bb: String, others: Array = []) -> VBoxContainer:
	var r2 := HFlowContainer.new()
	r2.add_theme_constant_override("h_separation", roundi(6 * S))
	r2.add_theme_constant_override("v_separation", roundi(6 * S))
	for o in others:
		r2.add_child(img(o, 0.0 if o == null else float(o.get_width()) / 3.0))
	return vbox(7, [hbox(10, [img(main, float(main.get_width()) / 3.0) if main else null, rich(txt_bb, "b5 12/1.25", MUTE)]), r2])


## .tms — rejilla de escudos para elegir equipo (6 por fila). cb(i)
static func tms(logos: Array, sel: int, cb: Callable = Callable()) -> GridContainer:
	var kids := []
	for i in logos.size():
		var on := i == sel
		var s := st([solid(Color("#2c313c") if on else PANEL2)], 5, NONE, [0, 4])
		s.border_w = 2 * S
		s.border_c = INK if on else NONE
		kids.append(tap(s, cb.bind(i) if cb.is_valid() else Callable(), img(logos[i], 34)))
	return grid(6, kids, 5)


# =====================================================================================================
#  carrera: cabeceras de ronda, mapa, estrategia, resultados
# =====================================================================================================

## .rbh — cabecera de bloque: etiqueta inclinada + título a la izquierda y cifra grande con rótulo a la derecha.
## pre = nodo delante del título (bandera, escudo). tag_bg = color de la etiqueta.
static func rbh(tag: String, title: String, big_val := "", big_label := "", pre: Control = null, tag_bg: Color = ACC) -> HBoxContainer:
	var ttl: Control = t(title, "d8 21/1.05 ls.02 U e")
	if pre:
		ttl = hbox(6, [pre, ttl])
	var left := vbox(5, [slant(tag, tag_bg) if tag != "" else null, ttl])
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kids := [left]
	if big_val != "":
		var r := vbox(2, [t(big_val, "d8 30/0.9 r"), t(big_label, "d6 10.5 ls.1 U r", MUTE)])
		r.size_flags_vertical = Control.SIZE_SHRINK_END
		kids.append(r)
	var h := hbox(10)
	_add(h, kids)
	return h


## .rbg — columna de cifras a la derecha del mapa: stats = [[valor, rótulo], …]
static func rbg(stats: Array, w := 82.0) -> PanelContainer:
	var col := vbox(0)
	for i in stats.size():
		if i > 0:
			col.add_child(line(Color(1, 1, 1, 0.07)))
		var c := vbox(0, [t(str(stats[i][0]), "d8 18/1 ls.02 U c"), t(str(stats[i][1]), "d6 9 ls.08 U c", MUTE)])
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(margin(c, 4, 4, 4, 4))
		(col.get_child(col.get_child_count() - 1) as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var s := st([solid(Color(0, 0, 0, 0.25))])
	s.radius = [0.0, 8 * S, 8 * S, 0.0]
	s.edges = [[S, 0.0, Color(1, 1, 1, 0.07)]]
	var p := box(s, col)
	p.custom_minimum_size.x = w * S
	return p


## .rbs — leyenda de sectores bajo el mapa: items = [["S1", Color], …]
static func rbs(items: Array) -> HBoxContainer:
	var row := hbox(8)
	for it: Array in items:
		var s := st([solid(it[1])], 2)
		s.shadows = [[0.0, 0.0, 6 * S, it[1]]]
		var d := box(s)
		d.custom_minimum_size = Vector2(12, 3) * S
		row.add_child(hbox(4, [align(d, "m"), t(str(it[0]), "d7 10 ls.08", SOFT)]))
	return row


## .rbm — recuadro del mapa del circuito con cuadrícula, leyenda de sectores y columna de cifras.
## content = el mapa (Ui.img(Svg.track_map_tex(...)) o cualquier nodo). min_h = alto mínimo CSS
static func rbm(content: Control, legend: Array = [], stats: Array = [], min_h := 70.0) -> PanelContainer:
	var s := st([{"t": "grid", "step": 22 * S, "c": Color(1, 1, 1, 0.028)}, rad(0.5, 0.45, 0.7, 0.7, [[0.0, Color(1, 1, 1, 0.055)], [0.7, Color(1, 1, 1, 0)], [1.0, Color(1, 1, 1, 0)]])], 8, Color(1, 1, 1, 0.06))
	var area := stack([content])
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if content:
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not legend.is_empty():
		area.add_child(margin(align(rbs(legend), "lb"), 8, 0, 0, 6))
	var row := hbox(0, [area, rbg(stats) if not stats.is_empty() else null])
	for k in row.get_children():
		(k as Control).size_flags_vertical = Control.SIZE_FILL
	var p := box(s, row)
	p.custom_minimum_size.y = min_h * S
	return p


## .ssn — tira de rondas de la temporada: items = [[rótulo, valor, tipo]], tipo "" pendiente · "dn" hecha ·
## "p1" "p2" "p3" podio · "now" la de hoy
static func ssn(items: Array) -> HBoxContainer:
	var row := hbox(5)
	for it: Array in items:
		var k: String = it[2] if it.size() > 2 else ""
		var bc := LINE
		var vc := MUTE
		var lc := MUTE
		var layers := [solid(Color(22 / 255.0, 25 / 255.0, 32 / 255.0, 0.85))]
		match k:
			"dn": vc = INK
			"p1":
				bc = Color("#ffcc00")
				vc = bc
			"p2":
				bc = SILVER
				vc = Color("#dfe3ea")
			"p3":
				bc = Color("#c77b3b")
				vc = Color("#e39a5c")
			"now":
				bc = ACC
				vc = Color.WHITE
				lc = Color.WHITE
				layers = [lin(180, [Color(225 / 255.0, 6 / 255.0, 0, 0.3), Color(225 / 255.0, 6 / 255.0, 0, 0.08)])]
		var b := box(st(layers, 6, bc, [0, 4, 0, 3]), vbox(0, [t(str(it[0]), "d6 9/1.2 ls.1 c", lc), t(str(it[1]), "d8 14/1.1 U c", vc)]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	return row


## .duel — línea de dos textos enfrentados (BBCode; usa [color] para ▲ verde / ▼ rojo)
static func duel(left_bb: String, right_bb: String) -> HBoxContainer:
	var a := rich(left_bb, "b4 12.5", MUTE)
	var b := rich(right_bb, "b4 12.5 r", MUTE)
	return hbox(10, [a, b])


## .rps — recuadro con tu posición final (P15). 1, 2 y 3 salen en oro, plata y bronce
static func rps(pos: int) -> PanelContainer:
	var g := [Color("#2b303a"), Color("#181b22")]
	var bc := Color("#3a4150")
	var fg := Color("#e9ecf1")
	if pos == 1:
		g = [Color("#ffe27a"), Color("#e0a800")]
		bc = g[0]
		fg = Color("#1a1400")
	elif pos == 2:
		g = [Color("#eef1f5"), Color("#a9b0bb")]
		bc = g[0]
		fg = Color("#14171c")
	elif pos == 3:
		g = [Color("#e9b07a"), Color("#b06f33")]
		bc = g[0]
		fg = Color("#1c1005")
	var pl := margin(t("P", "d7 16/1", mix(fg, 0.7)), 0, 0, 0, 11)
	pl.size_flags_vertical = Control.SIZE_SHRINK_END
	var row := hbox(1, [pl, t(str(pos), "d8 40/1", fg)])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := box(st([lin(180, g)], 12, bc, [10, 0]), row)
	p.custom_minimum_size = Vector2(64, 64) * S
	return align(p, "m") as PanelContainer


## .rhd — cabecera de resultados: titular y nota a la izquierda; recuadro de posición a la derecha
static func rhd(title: String, note_bb := "", pos := 0) -> HBoxContainer:
	var left := vbox(5, [big(title), note(note_bb) if note_bb != "" else null])
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return hbox(10, [left, rps(pos) if pos > 0 else null])


## .ckr — fila de lista con círculo numerado de color: título del color, texto gris y algo a la derecha
static func ckr(n: Variant, title: String, sub: String, col: Color, right: Control = null) -> HBoxContainer:
	var txt := vbox(0, [t(title, "d7 15.5/1.2 ls.03 U", col), t(sub, "b4 11.5 e", MUTE)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return hbox(10, [num_dot(n, col, BG, true), txt, right])


## .wrr — fila de resultados del mundo: nº de ronda, título (con bandera), línea gris y ganador con escudo.
## kind: "" disputada · "no" sin disputar (apagada) · "nx" la próxima (línea verde)
static func wrr(n: Variant, title: String, sub: String, winner := "", logo: Texture2D = null, kind := "", flag: Texture2D = null) -> HBoxContainer:
	var tl: Control = t(title, "b6 13.5 e")
	if flag:
		tl = hbox(5, [img(flag, 15.5, 11), tl])
	var txt := vbox(0, [tl, t(sub, "b4 11.5 e", OK if kind == "nx" else MUTE)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right: Control = null
	if winner != "":
		right = hbox(6, [img(logo, 22, 22) if logo else null, t(winner, "d7 14 ls.03 U", YEL)])
	var h := hbox(10, [num_dot(n, ACC if kind == "" else Color(1, 1, 1, 0.12)), txt, right])
	if kind == "no":
		h.modulate.a = 0.42
	return h


## .upc — fila de mejora del coche: título del color de la zona, descripción, niveles y botón de coste
static func upc(title: String, desc: String, level: int, col: Color, cost: String, cb: Callable = Callable(), enabled := true, total := 5) -> PanelContainer:
	var txt := vbox(0, [t(title, "d7 15.5/1.2 ls.03 U", col), t(desc, "b4 11.5 e", MUTE), margin(lv(level, total, col, 8), 0, 4, 0, 0)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := st([], 0, NONE, [10, 7, 0, 7])
	s.edges = [[3 * S, 0.0, col]]
	return box(s, hbox(12, [txt, plus(cost, cb, enabled, 42)]))


# =====================================================================================================
#  prensa: entrevista, periódico, noticias
# =====================================================================================================

## .rpt + .bub — bocadillo de la pregunta del reportero. reporter = textura del reportero (66×81) o null
static func bub(small: String, txt: String, reporter: Texture2D = null, size := 17.5) -> HBoxContainer:
	var s := st([solid(INK)], 16, NONE, [15, 13])
	s.radius = [16 * S, 16 * S, 16 * S, 4 * S]
	var b := box(s, vbox(4, [t(small, "d7 11 ls.1 U", Color("#6b7280")) if small != "" else null, t(txt, "b6 %s/1.3 w" % size, Color("#14161a"))]))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := hbox(10, [img(reporter, 66, 81) if reporter else null, b])
	for k in h.get_children():
		(k as Control).size_flags_vertical = Control.SIZE_SHRINK_END
	return h


## .ans — respuesta elegible: filo de color, rótulo pequeño del tono (HUMILDE…) y la frase. cb al pulsar
static func ans(small: String, txt: String, col: Color, cb: Callable = Callable()) -> Tap:
	var s := st_card(10, [13, 10])
	s.accent = ["l", 5 * S, col]
	s.content_margin_left = 17 * S
	return tap(s, cb, vbox(3, [t(small, "d7 11 ls.1 U", col), t(txt, "b5 15.5/1.3 w")]))


## .paper — recorte de periódico girado: cabecera, edición, titular en serif y texto
static func paper(mast: String, edition: String, headline: String, text: String) -> Control:
	var s := st([solid(PAPER)], 5, NONE, [16, 14, 16, 16])
	s.shadows = [[0.0, 10 * S, 26 * S, Color(0, 0, 0, 0.45)]]
	var p := box(s, vbox(0, [_masthead(mast, edition, 5), gap(0, 10), t(headline, "s7 22/1.15 w", PAPER_INK), gap(0, 6), t(text, "s4 13/1.4 w", Color("#3a3d44"))]))
	p.ready.connect(func() -> void:
		p.pivot_offset = p.size * 0.5
		p.rotation_degrees = -1.2)
	p.resized.connect(func() -> void: p.pivot_offset = p.size * 0.5)
	return p


static func _masthead(mast: String, small: String, pb: float) -> VBoxContainer:
	var a := t(mast, "d8 19/1.2 ls.08 U", PAPER_INK)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := hbox(8, [a, t(small, "b6 10.5", Color("#5b5f66"))])
	(h.get_child(1) as Control).size_flags_vertical = Control.SIZE_SHRINK_END
	return vbox(pb, [h, rect(PAPER_INK, 0, 2)])


## .nr — una noticia del diario: etiqueta de categoría (KART, F1…), titular y línea de detalle. my = es tuya (roja)
static func nr(tag: String, title: String, sub: String, my := false) -> VBoxContainer:
	var b := box(st([solid(ACC if my else PAPER_INK)], 3, NONE, [0, 3]), t(tag, "d8 12/1.2 ls.07 U c", Color.WHITE))
	b.custom_minimum_size.x = 54 * S
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var txt := vbox(0, [t(title, "b7 14/1.2 w", PAPER_INK), t(sub, "b4 11.5/1.3 w", Color("#4b4f57")) if sub != "" else null])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return vbox(0, [rect(Color("#cfc8b6"), 0, 1), margin(hbox(9, [b, txt]), 0, 6 + 6 * D(), 0, 6 + 6 * D())])


## .news — hoja del diario: cabecera + fecha, titular en serif, entradilla y filas Ui.nr
static func news(mast: String, small: String, headline: String, lead: String, nr_rows: Array = []) -> PanelContainer:
	var col := vbox(0, [_masthead(mast, small, 4), gap(0, 8), t(headline, "s7 21/1.12 w", PAPER_INK), gap(0, 2), t(lead, "s4 12.5/1.35 w", Color("#3a3d44")) if lead != "" else null, gap(0, 6)])
	_add(col, nr_rows)
	return box(st([solid(Color("#f1ede2"))], 8, NONE, [14, 11, 14, 6]), col)


## .prw — declaración en la rueda de prensa: casco, nombre, «P1 · Equipo» y la frase
static func prw(helmet: Texture2D, name: String, small: String, quote: String) -> PanelContainer:
	var head := hbox(6, [t(name, "d7 16"), t(small, "b5 11.5 e", MUTE)])
	(head.get_child(1) as Control).size_flags_vertical = Control.SIZE_SHRINK_END
	var txt := vbox(2, [head, t(quote, "b4 14/1.3 w", Color("#d5d9e0"))])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := hbox(10, [img(helmet, 38, 33) if helmet else null, txt])
	if helmet:
		(h.get_child(0) as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return box(st([solid(PANEL)], 10, LINE, [11, 8 + 5 * D()]), h)


# =====================================================================================================
#  logros, vitrina, podio, escalera
# =====================================================================================================

## .achr — logro: copa, título, descripción y premio en verde. on=false → apagado
static func achr(cup: Texture2D, title: String, desc: String, reward := "", on := true) -> HBoxContainer:
	var txt := vbox(0, [t(title, "d7 15/1.2 e"), t(desc, "b4 12/1.2 w", MUTE)])
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := hbox(9, [img(cup, 26, 30) if cup else null, txt, t(reward, "d7 14", OK) if reward != "" else null])
	if not on:
		h.modulate = Color(0.75, 0.75, 0.75, 0.45)
	return h


## .vit + .shelf — vitrina de madera. shelves = [[título, [[textura, rótulo], …]], …]; estante vacío → «vacío»
static func vit(shelves: Array, item_h := 46.0) -> PanelContainer:
	var col := vbox(0)
	var wood := Color("#5a3d22")
	for i in shelves.size():
		var sh: Array = shelves[i]
		var items := hbox(10)
		items.alignment = BoxContainer.ALIGNMENT_CENTER
		items.custom_minimum_size.y = 54 * S
		items.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if (sh[1] as Array).is_empty():
			items.add_child(t("vacío", "b4 12.5", Color("#7d6a55")))
		for it: Array in sh[1]:
			var c := vbox(0, [img(it[0], item_h * 0.8, item_h) if it[0] else gap(item_h * 0.8, item_h), t(str(it[1]), "d7 12 c", Color("#e9dcc8"))])
			c.size_flags_vertical = Control.SIZE_SHRINK_END
			items.add_child(c)
		var s := st([lin(180, [[0.0, Color(1, 1, 1, 0.05)], [0.4, Color(1, 1, 1, 0)], [1.0, Color(1, 1, 1, 0)]])], 0, NONE, [8, 5, 8, 3])
		var shelf := box(s, vbox(0, [t(str(sh[0]), "d6 10 ls.12 U", Color("#b89a78")), items]))
		shelf.custom_minimum_size.y = (82 + 40 * D()) * S
		shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(shelf)
		if i < shelves.size() - 1:
			col.add_child(rect(wood, 0, 6))
	var vs := st([lin(180, [Color("#2a1c10"), Color("#170f08")])], 8, NONE, [3, 3])
	vs.border_w = 3 * S
	vs.border_c = wood
	return box(vs, col)


## .pdm.x — podio: tres columnas (2.º, 1.º, 3.º). Cada puesto = {name, team, helmet, cup, logo, time, me, flag}
## (texturas opcionales). El orden de la lista es 1.º, 2.º, 3.º. h = alto CSS de la zona de cajones.
static func pdm(places: Array, h := 290.0) -> HBoxContainer:
	var row := hbox(7)
	row.custom_minimum_size.y = h * S
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var frac := [0.42, 0.33, 0.26]
	var cols := [GOLD, SILVER, BRONZE]
	for k in [1, 0, 2]:
		if k >= places.size():
			continue
		var d: Dictionary = places[k]
		var me := bool(d.get("me", false))
		var s := st([lin(180, [[0.0, Color("#3a3320")], [0.7, Color("#181b22")], [1.0, Color("#181b22")]]) if k == 0 else lin(180, [Color("#2b303a"), Color("#181b22")])], 0)
		s.radius = [8 * S, 8 * S, 0.0, 0.0]
		s.edges = [[0.0, 3 * S, cols[k]]]
		if me:
			s.ring = [S, mix(ME, 0.55)]
			s.shadows = [[0.0, 0.0, 26 * S, mix(ME, 0.18)]]
		else:
			s.shadows = [[0.0, 10 * S, 24 * S, Color(0, 0, 0, 0.35)]]
		var blk := vbox(7, [t(str(k + 1), "d8 46/1 c", cols[k]), img(d.get("logo"), 34 if k == 0 else 28) if d.get("logo") else null, t(str(d.get("time", "")), "d6 12 ls.03 c", MUTE) if str(d.get("time", "")) != "" else null])
		blk.alignment = BoxContainer.ALIGNMENT_CENTER
		var ped := box(s, blk)
		ped.custom_minimum_size.y = h * S * float(frac[k])
		var nm: Control = t(str(d.get("name", "")), "d7 17 e c", ME if me else INK)
		if d.get("flag"):
			nm = hbox(5, [img(d.flag, 17, 12), t(str(d.get("name", "")), "d7 17", ME if me else INK)])
			(nm as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		var colm := vbox(0, [sp(0),
			img(d.get("cup"), 44 if k == 0 else 35, 70 if k == 0 else 56) if d.get("cup") else null,
			margin(img(d.get("helmet"), 92 if k == 0 else 74, 79 if k == 0 else 64), 0, 3, 0, 0) if d.get("helmet") else null,
			margin(nm, 0, 5, 0, 0), t(str(d.get("team", "")), "b4 11.5 c e", MUTE), gap(0, 6), ped])
		colm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(colm)
	return row


## .cf — confeti que cae sin parar (mismos colores, posiciones y ritmos que confetti(n) de la web).
## Añádelo a screen.over:  s.over.add_child(Ui.confetti(34))
class Confetti extends Control:
	const C := [Color("#ffd43a"), Color("#e10600"), Color("#2fd16b"), Color("#4aa3ff"), Color("#ffffff"), Color("#b14bf4")]
	var n := 26
	var tm := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(dt: float) -> void:
		tm += dt
		queue_redraw()

	func _draw() -> void:
		var w := 7.0 * Ui.S
		var h := 11.0 * Ui.S
		for i in n:
			var dur := 2.4 + (i % 5) * 0.35
			var f := fmod(tm + fmod(i * 0.37, 3.0), dur) / dur
			var p := Vector2(size.x * float(i * 37 % 100) / 100.0 + w * 0.5, -14.0 * Ui.S + f * size.y * 1.05 + h * 0.5)
			draw_set_transform(p, f * TAU * 2.0, Vector2.ONE)
			draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), C[i % 6])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func confetti(n := 26) -> Confetti:
	var c := Confetti.new()
	c.n = n
	return c


## .step — peldaño de la escalera de categorías. state: "" · "now" (borde rojo) · "lock" (apagado) · "done" (✓ verde)
static func step(title: String, sub: String, state := "", size := 16.0) -> PanelContainer:
	var s := st_card(5, [11, 7])
	if state == "now":
		s.border_c = ACC
		s.border_w = 2 * S
	var ttl: Control = t(title, "d8 %s/1.2 ls.04 U e" % size)
	if state == "done":
		ttl = hbox(4, [t(title, "d8 %s/1.2 ls.04 U" % size), t("✓", "b6 %s" % (size - 2), OK)])
	var p := box(s, vbox(0, [ttl, t(sub, "b4 12.5 w", MUTE)]))
	if state == "lock":
		p.modulate.a = 0.5
	return p


## .lk — palito que une dos peldaños
static func lk() -> Control:
	return align(rect(LINE, 2, 13), "c")


## .fork — tres peldaños en fila (las tres cimas: Fórmula 1, GT, IndyCar)
static func fork(steps: Array) -> GridContainer:
	return grid(3, steps, 6)


# =====================================================================================================
#  formularios: campos, países, colores, diseños
# =====================================================================================================

## .fld — campo de texto con su rótulo. Devuelve la columna; el LineEdit está en get_meta("input").
## cb(texto) en cada cambio. numeric=true solo deja cifras.
static func fld(label: String, value := "", placeholder := "", maxlen := 0, cb: Callable = Callable(), numeric := false) -> VBoxContainer:
	var e := LineEdit.new()
	e.text = value
	e.placeholder_text = placeholder
	e.max_length = maxlen
	e.context_menu_enabled = false
	e.caret_blink = true
	if numeric:
		e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	e.add_theme_font_override("font", font("b6", 18))
	e.add_theme_font_size_override("font_size", roundi(18 * S))
	e.add_theme_color_override("font_color", INK)
	e.add_theme_color_override("font_placeholder_color", mix(MUTE, 0.7))
	e.add_theme_color_override("caret_color", INK)
	var sn := st([solid(PANEL2)], 9, LINE, [12, 11])
	var sf := st([solid(PANEL2)], 9, ACC, [12, 11])
	sf.ring = [3 * S, mix(ACC, 0.25)]
	e.add_theme_stylebox_override("normal", sn)
	e.add_theme_stylebox_override("focus", sf)
	e.add_theme_stylebox_override("read_only", sn)
	if cb.is_valid():
		e.text_changed.connect(cb)
	var v := vbox(5, [eb(label) if label != "" else null, e])
	v.set_meta("input", e)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


## .natr — fila de país: bandera, nombre y ✓ verde si es el elegido. cb al pulsar
static func natr(flag: Texture2D, name: String, on := false, cb: Callable = Callable()) -> Tap:
	var pv := 8 + 4 * D()
	var nm := t(name, "b6 15 e", Color.WHITE if on else INK)
	var b := tap(st([solid(Color(1, 1, 1, 0.06))] if on else [], 0, NONE, [4, pv]), cb, hbox(10, [img(flag, 22, 16) if flag else gap(22, 16), nm, t("✓", "b8 15", OK) if on else null]))
	b.feedback = false
	return b


## marca ✓ blanca con borde oscuro centrada (la de los colores elegidos)
static func _tick(size := 15.0) -> Label:
	var l := t("✓", "b8 %s c" % size, Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", roundi(3 * S))
	return l


static func _gloss(c: Color, to := 0.45) -> Array:
	# linear-gradient(165deg, rgba(255,255,255,.4), rgba(255,255,255,0) 45%, rgba(0,0,0,.3)) sobre el color
	return [solid(c), lin(165, [[0.0, Color(1, 1, 1, 0.4)], [to, Color(1, 1, 1, 0)], [to + 0.001, Color(0, 0, 0, 0)], [1.0, Color(0, 0, 0, 0.3)]])]


## .sw — muestras de color cuadradas (10 por fila). colors = lista de Color; cb(i)
static func sw(colors: Array, sel: int, cb: Callable = Callable(), cols := 10) -> GridContainer:
	var kids := []
	for i in colors.size():
		var on := i == sel
		var s := st(_gloss(colors[i]), 7)
		if on:
			s.border_w = 2.5 * S
			s.border_c = Color.WHITE
			s.ring = [1.5 * S, Color.BLACK]
		var b := tap(s, cb.bind(i) if cb.is_valid() else Callable(), _tick(13) if on else null)
		b.custom_minimum_size.y = (360.0 - 32 - 28 - 5 * (cols - 1)) / cols * S
		kids.append(b)
	return grid(cols, kids, 5)


## .pal — paleta grande de colores con esquinas en chaflán (5 por fila). cb(i)
static func pal(colors: Array, sel: int, cb: Callable = Callable(), cols := 5) -> GridContainer:
	var kids := []
	for i in colors.size():
		var on := i == sel
		var s := st(_gloss(colors[i], 0.42))
		s.cut = [0.0, 9 * S, 0.0, 9 * S]
		if on:
			s.border_w = 3 * S
			s.border_c = Color.WHITE
		var b := tap(s, cb.bind(i) if cb.is_valid() else Callable(), _tick(15) if on else null)
		b.custom_minimum_size.y = (30 + 14 * D()) * S
		kids.append(b)
	return grid(cols, kids, 6)


## .hsl — selector de qué color se edita (BASE · DIBUJO · DETALLE): items = [[rótulo, Color], …]; cb(i)
static func hsl(items: Array, sel: int, cb: Callable = Callable()) -> GridContainer:
	var kids := []
	for i in items.size():
		var on := i == sel
		var s := st([lin(180, [Color("#414756"), Color("#272c37")] if on else [Color("#272c37"), Color("#1b1f27")])], 9, Color.WHITE if on else Color("#2e3440"), [8, 6])
		if on:
			s.shadows = [[0.0, 3 * S, 10 * S, Color(0, 0, 0, 0.4)]]
		var cs := st(_gloss(items[i][1]), 5)
		cs.border_w = 1.5 * S
		cs.border_c = Color(1, 1, 1, 0.6)
		var chip := box(cs)
		chip.custom_minimum_size = Vector2(20, 20) * S
		kids.append(tap(s, cb.bind(i) if cb.is_valid() else Callable(), hbox(7, [align(chip, "m"), t(str(items[i][0]), "d7 12.5 ls.06 U e", Color.WHITE if on else MUTE)])))
	return grid(items.size(), kids, 6)


## .ht — ficha de opción con dibujo y rótulo (diseños de casco, estilos de dorsal, viseras). content = nodo
## o textura del dibujo. on → borde rojo, halo y ✓ en la esquina. cb al pulsar
static func ht(content: Variant, label: String, on := false, cb: Callable = Callable()) -> Tap:
	var g := [[0.0, Color("#55292d")], [0.82, Color("#1d1315")], [1.0, Color("#1d1315")]] if on else [[0.0, Color("#363c4a")], [0.78, Color("#181b22")], [1.0, Color("#181b22")]]
	var s := st([rad(0.5, 0.34, 0.75, 0.62, g)], 9, ACC if on else Color("#2e3440"), [2, 5, 2, 4])
	if on:
		s.ring = [S, ACC]
		s.shadows = [[0.0, 0.0, 14 * S, mix(ACC, 0.5)]]
	var c: Control = content if content is Control else (img(content, 50 + 22 * D()) if content is Texture2D else null)
	var b := tap(s, cb, vbox(1, [c, t(label, "d7 10.5 ls.06 U c e", Color.WHITE if on else MUTE) if label != "" else null]))
	if on:
		var ks := st([solid(ACC)])
		ks.radius = [0.0, 8 * S, 0.0, 7 * S]
		var k := box(ks, t("✓", "b8 10/1 c", Color.WHITE))
		k.custom_minimum_size = Vector2(16, 15) * S
		b.add_child(margin(align(k, "rt"), 0, -5, -2, 0))
	return b


## .hgrid — rejilla de botones de texto (4 por fila) con uno marcado en blanco. cb(i)
static func hgrid(names: Array, sel: int, cb: Callable = Callable(), cols := 4) -> GridContainer:
	var kids := []
	for i in names.size():
		var on := i == sel
		kids.append(tap(st([solid(Color.WHITE if on else PANEL2)], 8, Color.WHITE if on else LINE, [2, 2 + 5 * D()]), cb.bind(i) if cb.is_valid() else Callable(), t(str(names[i]), "d7 13 ls.02 c e", Color("#111111") if on else INK)))
	return grid(cols, kids, 4 + 3 * D())


# =====================================================================================================
#  estilo de vida
# =====================================================================================================

## chip pequeño de efecto (.lfb .ch i): kind "" verde · "bad" rojo · "n" azul
static func lchip(txt: String, kind := "") -> PanelContainer:
	var c := BAD if kind == "bad" else Color("#6cc3ff") if kind == "n" else OK
	var bgc := Color(1, 107 / 255.0, 96 / 255.0, 0.16) if kind == "bad" else Color(46 / 255.0, 168 / 255.0, 1, 0.16) if kind == "n" else Color(47 / 255.0, 209 / 255.0, 107 / 255.0, 0.15)
	return box(st([solid(bgc)], 9, NONE, [6, 3]), t(txt, "d6 11.5/1 ls.02", c))


## .lfc — tarjeta de compra con foto: precio arriba a la derecha (botón blanco; gris si no llega el dinero;
## «TUYO» en verde si own), nombre y chips de efecto. chips = [[texto, kind], …]. cb al pulsar el precio
static func lfc(photo: Texture2D, price: String, title: String, chips_: Array = [], own := false, can := true, cb: Callable = Callable(), photo_h := 60.0) -> PanelContainer:
	var ph := TextureRect.new()
	ph.texture = photo
	ph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := box(st([lin(180, [[0.0, Color(0, 0, 0, 0.28)], [0.38, Color(0, 0, 0, 0)], [0.62, Color(24 / 255.0, 27 / 255.0, 34 / 255.0, 0)], [1.0, Color(24 / 255.0, 27 / 255.0, 34 / 255.0, 0.85)]])]))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := st([solid(OK if own else Color.WHITE if can else Color(14 / 255.0, 16 / 255.0, 20 / 255.0, 0.9))], 14, NONE, [9, 6])
	ps.shadows = [[0.0, 2 * S, 6 * S, Color(0, 0, 0, 0.4)]]
	var pill := tap(ps, cb, t("Tuyo" if own else price, "d8 13/1 ls.04" + (" U" if own else ""), Color("#06210f") if own else BG if can else Color("#b9c0cc")))
	pill.disabled = own or not can
	pill.dim_off = false
	pill.modulate.a = 1.0
	var area := stack([ph, shade, margin(align(pill, "rt"), 0, 6, 6, 0)])
	area.custom_minimum_size.y = photo_h * S
	area.clip_contents = true
	var chs := hbox(4)
	chs.clip_contents = true
	for c: Array in chips_:
		chs.add_child(lchip(str(c[0]), c[1] if c.size() > 1 else ""))
	var info := margin(vbox(4, [t(title, "d7 15/1.05 ls.03 U e"), chs]), 9, 6, 9, 8)
	var s := st([solid(PANEL)], 12, mix(OK, 0.65) if own else LINE)
	s.shadows = [[0.0, 3 * S, 10 * S, Color(0, 0, 0, 0.25)]]
	var p := box(st([], 12), vbox(0, [area, info]))
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.add_theme_stylebox_override("panel", st([solid(PANEL)], 12))
	var outer := box(s)
	outer.add_child(p)
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", st([], 12, mix(OK, 0.65) if own else LINE))
	outer.add_child(frame)
	return outer


## .lfc.sum — tarjeta resumen sin foto: rótulo, cifra grande, texto y barra de progreso a trozos
static func lfc_sum(small: String, strong: String, txt: String, on := 0, total := 0) -> PanelContainer:
	var s := st([lin(160, [Color("#20242d"), Color("#14171d")])], 12, LINE, [11, 8])
	s.shadows = [[0.0, 3 * S, 10 * S, Color(0, 0, 0, 0.25)]]
	var col := vbox(2, [t(small, "d6 10 ls.12 U", MUTE), t(strong, "d8 24/1"), t(txt, "b5 11/1.2 w", MUTE)])
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	if total > 0:
		col.add_child(margin(lv(on, total, OK, 5, 0, 3, 3, Color(1, 1, 1, 0.12)), 0, 6, 0, 2))
	return box(s, col)


# =====================================================================================================
#  avisos, hojas y capas
# =====================================================================================================

## #toast — aviso breve con barrita de color a la izquierda. kind: "" blanco · "y" · "g" · "r" · "o".
## Se añade solo a parent (p. ej. screen.over), aparece, espera secs y se borra.
static func toast(parent: Control, txt: String, kind := "", secs := 2.0) -> PanelContainer:
	var bc := {"y": Color("#ffd400"), "g": Color("#1fd35f"), "r": Color("#ff3b30"), "o": Color("#ff9d1c")}
	var tc := {"y": Color("#ffe98a"), "g": Color("#a9f5c4"), "r": Color("#ffc0ba")}
	var s := st([lin(180, [Color(26 / 255.0, 29 / 255.0, 37 / 255.0, 0.96), Color(9 / 255.0, 11 / 255.0, 15 / 255.0, 0.96)])], 5, NONE, [18, 8, 13, 7])
	s.accent = ["l", 7 * S, bc.get(kind, Color("#e9ecf1"))]
	s.shadows = [[0.0, 8 * S, 22 * S, Color(0, 0, 0, 0.5)]]
	var p := box(s, t(txt, "d7 14.5 ls.06 U", tc.get(kind, INK)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.position.y = 372 * S - 6 * S
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(p, "position:y", 372 * S, 0.25).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_interval(secs)
	tw.tween_property(p, "modulate:a", 0.0, 0.2)
	tw.tween_callback(p.queue_free)
	return p


## #outb — cuadro de aviso con borde rojo, título, texto, nota y un botón (centrado en parent)
static func alert(parent: Control, title: String, txt: String, small: String, btn_txt: String, cb: Callable = Callable()) -> PanelContainer:
	var s := st([solid(Color(14 / 255.0, 16 / 255.0, 22 / 255.0, 0.94))], 14, Color("#ff4a3d"), [18, 14])
	s.border_w = 2 * S
	s.shadows = [[0.0, 10 * S, 40 * S, Color(0, 0, 0, 0.6)]]
	var b := tap(st([solid(Color("#ff4a3d"))], 9, NONE, [18, 10]), cb, t(btn_txt, "d8 15 ls.05 U c", Color.WHITE))
	var p := box(s, vbox(6, [t(title, "d8 24/1 ls.06 U c", BAD), t(txt, "b7 16 c w"), t(small, "b4 13 c w", MUTE), margin(align(b, "c"), 0, 6, 0, 0)]))
	p.custom_minimum_size.x = 300 * S
	parent.add_child(p)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	return p


## Hoja a pantalla completa sobre lo demás (como «Importar partida»): fondo oscuro, título, texto gris y
## una columna con lo que pases. Devuelve la capa (bórrala con queue_free al cerrar).
static func sheet(parent: Control, title: String, sub: String, kids: Array = []) -> PanelContainer:
	var col := vbox(10, [t(title, "b7 18"), t(sub, "b4 13 w", MUTE) if sub != "" else null])
	_add(col, kids)
	var p := box(st([solid(Color(8 / 255.0, 10 / 255.0, 14 / 255.0, 0.94))], 0, NONE, [16, 18]), col)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(p)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	return p


## área de texto de varias líneas con el aspecto de la hoja de importar (fondo #12151b, borde, radio 10)
static func textarea(value := "") -> TextEdit:
	var e := TextEdit.new()
	e.text = value
	e.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", roundi(12 * S))
	e.add_theme_color_override("font_color", Color.WHITE)
	var s := st([solid(Color("#12151b"))], 10, Color("#2a2f3a"), [10, 10])
	e.add_theme_stylebox_override("normal", s)
	e.add_theme_stylebox_override("focus", s)
	return e


## .tdh — cabecera grande en cursiva de la jornada de pruebas: rótulo de directo + título con barritas
static func tdh(tag: String, txt: String, title: String) -> VBoxContainer:
	return vbox(4, [tv(tag, txt), h2(title, 30 + 6 * D(), true)])


## .tdt — rótulo rojo pequeño y nombre debajo (TANDA DE TESTS / KARTÓDROMO LA HOYA)
static func tdt(em: String, title: String) -> VBoxContainer:
	return vbox(1, [t(em, "d7 11 ls.1 U", ACC), t(title, "d8 19 ls.04 U e")])


## etiqueta de texto estilo «<b style=…>» de la web para valores sueltos en mayúsculas (tag() de renderCareer)
static func tag(txt: String, col: Color = MUTE) -> Label:
	return t(txt, "d7 15 ls.05 U", col)
