class_name Svg
extends RefCounted
## Gráficos generados por código de la web (todo lo que no es la pista): escudos, dorsales, casco, banderas,
## iconos, logotipos de patrocinadores, mapas de circuito, copas y miniaturas de coche.
##
## Cada generador tiene dos funciones: la que devuelve la MISMA cadena SVG que la web (mismo nombre que en
## index.html: logo, numSvg, helmetSvg, trackSvg, trackMap…) y la que devuelve una textura lista para un
## TextureRect (logo_tex, num_tex, helmet_tex, track_tex…). Las texturas se guardan en caché.
##
## El rasterizador de Godot (ThorVG) no pinta <text>, ni filtros, ni CSS: compat() convierte el SVG de la web
## en uno que sí entiende (el texto pasa a trazados con las fuentes Barlow, los resplandores a trazos apilados).

const UI := "res://assets/ui/"

# ---- constantes de la web (mismos nombres)
const HCOL := ["#e10600", "#ff7a00", "#ffd400", "#2fd16b", "#00b8c4", "#1f6bff", "#7a2cff", "#ff3fa4", "#f3f4f6", "#16181c"]
const HCOL2 := ["#e10600", "#ff7a00", "#ffd400", "#2fd16b", "#00b8c4", "#1f6bff", "#7a2cff", "#ff3fa4", "#f3f4f6", "#16181c", "#7a1022", "#c9a227", "#0f6b3a", "#1b2a6b", "#8a919c"]
const HPAT := ["Liso", "Franja", "Llamas", "Rayo", "Diagonal", "Cuadros", "Estrellas", "Olas", "Bandera", "Degradado", "Mitades", "Banda", "3 franjas", "Chevron", "Flecha", "Rombos", "Lunares", "Cebra", "Sol", "Corona", "Garras", "Bañado", "Cometa", "Tablero", "Camuflaje", "Láser", "Escudo", "Diagonal 2"]
const HVIS := [["Oscura", "#11141a", "#3b4250"], ["Azul", "#0b2a5c", "#5fb7ff"], ["Dorada", "#5a3c00", "#ffcf4a"], ["Iridio", "#3a0f55", "#ff6ad5"], ["Verde", "#0c3b22", "#59e08a"], ["Roja", "#4a0808", "#ff5a4a"], ["Naranja", "#5a2600", "#ff9a3c"], ["Plata", "#3c424c", "#eef2f7"], ["Clara", "#5b6f84", "#dff1ff"], ["Cian", "#063c44", "#4be3f0"], ["Morada", "#24104f", "#a98bff"], ["Rosa", "#4f0f33", "#ff8fc8"], ["Limón", "#4f4500", "#fff06a"]]
const NSTY := ["Clásico", "Recto", "Círculo", "Placa", "Rombo", "Sombra", "Borde", "Escudo", "Franja", "Anillo"]
const SPC := ["#e10600", "#0b5fff", "#00a36c", "#f2a900", "#111418", "#7a2cff", "#00a7c7", "#e8e8ea", "#ff5a1f", "#0d3b66"]
const ZCOL := {"m": "#ff3b30", "a": "#2ea8ff", "c": "#ffd400", "t": "#2fd16b"}
const UPS := [["m", "Motor"], ["a", "Aerodinámica"], ["c", "Chasis"], ["t", "Tracción"]]
## piloto nuevo por defecto (ND de la web)
const ND := {"nat": "ES", "a": "#e10600", "b": "#ffd400", "c": "#f3f4f6", "p": 2, "v": 0, "ns": {"s": 0, "a": "#ffffff", "b": "#16181c"}}
const INK := "#f3f4f6"
const FD := "Barlow Condensed,Arial Narrow,sans-serif"

## píxeles de textura por cada píxel CSS de la web (nitidez de las texturas)
static var DPI := 3.0

static var _data: Dictionary = {}
static var _cache: Dictionary = {}
static var _nlogo := 0
static var _nhelm := 0
static var _tracks: Array = []


## datos grandes (iconos, emblemas, marcas): assets/ui/svg_data.json, sacado tal cual de la web
static func D() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(UI + "svg_data.json"))
	return _data


static func TRACKS() -> Array:
	if _tracks.is_empty():
		_tracks = JSON.parse_string(FileAccess.get_file_as_string("res://data/tracks.json"))
	return _tracks


# =====================================================================================================
#  utilidades: números como los escribe JavaScript, escapes, colores
# =====================================================================================================

## número → texto igual que en JS ('' + x): enteros sin decimales y el resto con los mínimos dígitos
static func n(v: Variant) -> String:
	if v is String:
		return v
	if v is int:
		return str(v)
	var x := float(v)
	if x == floorf(x) and absf(x) < 1e15:
		return str(int(x))
	for p in range(1, 18):
		var s := String.num(x, p)
		if float(s) == x:
			return s
	return String.num(x, 17)


## x.toFixed(1) de JS (los empates exactos .25/.75 redondean alejándose de cero, no al par)
static func f1(v: float) -> String:
	var a := absf(v)
	var q := a - floorf(a)
	if q == 0.25 or q == 0.75:
		return ("-" if v < 0.0 else "") + ("%.1f" % (floorf(a) + q + 0.05))
	return "%.1f" % v


static func esc(s: Variant) -> String:
	return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;").replace("'", "&#39;")


static func _unesc(s: String) -> String:
	return s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", '"').replace("&#39;", "'").replace("&amp;", "&")


static func _hx(h: String, i: int) -> int:
	return h.substr(i, 2).hex_to_int()


## luminosidad aproximada de un color (la de logo() en la web) y tinta que contrasta con él
static func _lum(h: String) -> float:
	return (_hx(h, 1) * 3 + _hx(h, 3) * 6 + _hx(h, 5)) / 2550.0


static func _ink(h: String) -> String:
	return "#16181c" if _lum(h) > 0.55 else "#fff"


# =====================================================================================================
#  texto → trazados (ThorVG no pinta <text>)
# =====================================================================================================

const _TS := 1000    # tamaño al que se piden los contornos (luego se escalan)
static var _fonts: Dictionary = {}
static var _glyphs: Dictionary = {}


## fuente Barlow según familia y peso, como las carga la web (Barlow 600 · Barlow Condensed 600/700/800)
static func _font(fam: String, weight: int) -> FontFile:
	var f := "BarlowCondensed-ExtraBold"
	var p := "res://assets/fonts/"
	if fam.begins_with("Barlow,") or fam == "Barlow":
		f = "Barlow-SemiBold"
	elif weight <= 600:
		f = "BarlowCondensed-SemiBold"
	elif weight == 700:
		f = "BarlowCondensed-Bold"
		p = UI + "fonts/"
	if _fonts.has(f):
		return _fonts[f]
	var ff: FontFile = null
	if ResourceLoader.exists(p + f + ".ttf"):
		ff = load(p + f + ".ttf") as FontFile
	if ff == null:     # sin importar todavía: se lee el archivo tal cual
		ff = FontFile.new()
		ff.data = FileAccess.get_file_as_bytes(p + f + ".ttf")
	_fonts[f] = ff
	return ff


## contornos de un glifo como lista de órdenes [tipo, x, y…] en unidades de _TS (y hacia abajo)
static func _glyph(ts: TextServer, rid: RID, gi: int) -> Array:
	var key := str(rid.get_id()) + ":" + str(gi)
	if _glyphs.has(key):
		return _glyphs[key]
	var out: Array = []
	var c: Dictionary = ts.font_get_glyph_contours(rid, _TS, gi)
	var pts: PackedVector3Array = c.get("points", PackedVector3Array())
	var ends: PackedInt32Array = c.get("contours", PackedInt32Array())
	var a := 0
	for e in ends:
		var m := e - a + 1
		if m >= 2:
			var q: Array = []
			for i in m:
				q.append(pts[a + i])
			# punto de partida sobre la curva
			var st: Vector2
			var i0 := 0
			if q[0].z == 1.0:
				st = Vector2(q[0].x, q[0].y)
				i0 = 1
			elif q[m - 1].z == 1.0:
				st = Vector2(q[m - 1].x, q[m - 1].y)
			else:
				st = (Vector2(q[0].x, q[0].y) + Vector2(q[m - 1].x, q[m - 1].y)) * 0.5
			out.append(["M", st.x, st.y])
			var ctl := Vector2.ZERO
			var has := false
			for j in m:
				var v: Vector3 = q[(i0 + j) % m]
				var p2 := Vector2(v.x, v.y)
				if v.z == 1.0:
					if has:
						out.append(["Q", ctl.x, ctl.y, p2.x, p2.y])
						has = false
					elif p2 != st or j > 0 or i0 == 0:
						out.append(["L", p2.x, p2.y])
				else:
					if has:
						var mid := (ctl + p2) * 0.5
						out.append(["Q", ctl.x, ctl.y, mid.x, mid.y])
					ctl = p2
					has = true
			if has:
				out.append(["Q", ctl.x, ctl.y, st.x, st.y])
			out.append(["Z"])
		a = e + 1
	_glyphs[key] = out
	return out


## ancho de un texto (px) con su fuente, tamaño y separación entre letras
static func text_w(txt: String, fam: String, weight: int, fs: float, ls := 0.0) -> float:
	return float(_shape(txt, fam, weight, fs, ls).w)


static func _shape(txt: String, fam: String, weight: int, fs: float, ls: float) -> Dictionary:
	var ts := TextServerManager.get_primary_interface()
	var font := _font(fam, weight)
	var st := ts.create_shaped_text()
	ts.shaped_text_add_string(st, txt, font.get_rids(), _TS)
	ts.shaped_text_shape(st)
	var gl: Array = ts.shaped_text_get_glyphs(st)
	var k := fs / _TS
	var w := 0.0
	var L: Array = []
	for g in gl:
		L.append([g.font_rid, int(g.index), w, Vector2(g.offset)])
		w += float(g.advance) * k + ls
	ts.free_rid(st)
	return {"g": L, "w": w, "k": k}


## trazado SVG (atributo d) de un texto. x,y: ancla y línea base. anchor: start/middle/end. italic: cursiva
## sintética del navegador (inclinación 0,25). tlen: textLength (estira siempre) · maxw: ancho máximo de canvas
static func text_path(txt: String, fam: String, weight: int, fs: float, x: float, y: float, anchor := "middle", italic := false, ls := 0.0, tlen := 0.0, maxw := 0.0) -> String:
	var ts := TextServerManager.get_primary_interface()
	var sh := _shape(txt, fam, weight, fs, ls)
	var k: float = sh.k
	var w: float = sh.w
	var sx := 1.0
	if tlen > 0.0 and w > 0.0:
		sx = tlen / w
		w = tlen
	elif maxw > 0.0 and w > maxw:
		sx = maxw / w
		w = maxw
	var x0 := x
	if anchor == "middle":
		x0 = x - w * 0.5
	elif anchor == "end":
		x0 = x - w
	var sk := 0.25 if italic else 0.0
	var d := PackedStringArray()
	for g in sh.g:
		var off: Vector2 = g[3]
		var px: float = g[2]
		for op in _glyph(ts, g[0], g[1]):
			var t: String = op[0]
			if t == "Z":
				d.append("Z")
				continue
			var s := t
			var i := 1
			while i < op.size():
				var gx: float = (float(op[i]) + off.x) * k
				var gy: float = (float(op[i + 1]) + off.y) * k
				s += "%.3f %.3f " % [x0 + (px + gx - sk * gy) * sx, y + gy]
				i += 2
			d.append(s)
	return "".join(d)


static var _re_text: RegEx
static var _re_attr: RegEx


static func _attrs(s: String) -> Dictionary:
	if _re_attr == null:
		_re_attr = RegEx.create_from_string("([\\w:-]+)=\"([^\"]*)\"")
	var o := {}
	for m in _re_attr.search_all(s):
		o[m.get_string(1)] = m.get_string(2)
	return o


## cambia cada <text> por trazados. def: atributos heredados (los que en la web pone el CSS)
static func text_to_paths(svg: String, def := {}) -> String:
	if svg.find("<text") < 0:
		return svg
	if _re_text == null:
		_re_text = RegEx.create_from_string("<text([^>]*)>([^<]*)</text>")
	var out := ""
	var pos := 0
	for m in _re_text.search_all(svg):
		out += svg.substr(pos, m.get_start() - pos)
		pos = m.get_end()
		var a: Dictionary = def.duplicate()
		a.merge(_attrs(m.get_string(1)), true)
		var fs := float(a.get("font-size", "16"))
		var d := text_path(_unesc(m.get_string(2)), a.get("font-family", FD), int(a.get("font-weight", "400")), fs,
			float(a.get("x", "0")), float(a.get("y", "0")), a.get("text-anchor", "start"), a.get("font-style", "") == "italic",
			float(a.get("letter-spacing", "0")), float(a.get("textLength", "0")))
		var com := ""
		if a.has("opacity"):
			com += ' opacity="' + a["opacity"] + '"'
		var fill: String = '<path d="' + d + '" fill="' + a.get("fill", "#000") + '"' + com + '/>'
		if a.has("stroke"):
			var sk: String = '<path d="' + d + '" fill="none" stroke="' + a["stroke"] + '" stroke-width="' + a.get("stroke-width", "1") + '"'
			if a.has("stroke-linejoin"):
				sk += ' stroke-linejoin="' + a["stroke-linejoin"] + '"'
			if a.has("stroke-opacity"):
				sk += ' stroke-opacity="' + a["stroke-opacity"] + '"'
			sk += com + '/>'
			out += (sk + fill) if a.get("paint-order", "") == "stroke" else (fill + sk)
		else:
			out += fill
	return out + svg.substr(pos)


# =====================================================================================================
#  CSS de la web que afecta a los SVG (.trk, .tmap) y resplandores (filter:drop-shadow)
# =====================================================================================================

static func _erf(x: float) -> float:
	var s := signf(x)
	x = absf(x)
	var t := 1.0 / (1.0 + 0.3275911 * x)
	var y := 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-x * x)
	return s * y


static func _phi(x: float) -> float:
	return 0.5 * (1.0 + _erf(x / sqrt(2.0)))


## color CSS (#rgb, #rrggbb, #rrggbbaa, rgba()) → ["#rrggbb", alfa]
static func _css_col(c: String) -> Array:
	c = c.strip_edges()
	if c.begins_with("rgb"):
		var p := c.substr(c.find("(") + 1).trim_suffix(")").split(",")
		var al := float(p[3]) if p.size() > 3 else 1.0
		return ["#%02x%02x%02x" % [int(p[0]), int(p[1]), int(p[2])], al]
	if c.length() == 9:
		return [c.substr(0, 7), c.substr(7, 2).hex_to_int() / 255.0]
	if c.length() == 4:
		return ["#" + c[1] + c[1] + c[2] + c[2] + c[3] + c[3], 1.0]
	return [c, 1.0]


## capas que imitan filter:drop-shadow(0 0 R color) detrás de un trazo de ancho sw (o de una forma rellena):
## el mismo trazado con trazos cada vez más anchos y tenues, siguiendo el perfil del desenfoque gaussiano
static func _glow(d: String, tr: String, sw: float, filled: bool, rad: float, col: String, extra := "") -> String:
	var cc := _css_col(col)
	var sg := maxf(rad * 0.5, 1e-4)
	var K := 6
	var T: Array = []
	for k in K:
		var dm := (k + 0.5) * 0.5 * sg       # centro de la banda k (bandas de medio sigma hasta 3 sigma)
		var v := 1.0 - _phi(dm / sg) if filled else _phi((dm + sw) / sg) - _phi(dm / sg)
		T.append(clampf(v * float(cc[1]), 0.0, 0.999))
	var out := ""
	var prev := 0.0     # cobertura acumulada de las capas de fuera
	var lay: Array = []
	for k in range(K - 1, -1, -1):
		var a := 1.0 - (1.0 - float(T[k])) / (1.0 - prev)
		prev = float(T[k])
		if a > 0.003:
			lay.append('<path d="' + d + '"' + tr + ' fill="' + (cc[0] if filled else "none") + '" stroke="' + cc[0] + '" stroke-width="' + ("%.3f" % ((0.0 if filled else sw) + (k + 1) * sg)) + '" stroke-linejoin="round" stroke-linecap="round" opacity="' + ("%.4f" % a) + '"' + extra + '/>')
	for s in lay:
		out += s
	return out


static var _re_path: RegEx
static var _re_ds: RegEx


## SVG de clase .trk / .tmap de la web → SVG sin CSS (los estilos pasan a atributos y los resplandores a capas)
static func _trk_css(svg: String) -> String:
	var tmap := svg.begins_with('<svg class="trk tmap"')
	if _re_path == null:
		_re_path = RegEx.create_from_string("<path([^>]*)/>")
		_re_ds = RegEx.create_from_string("drop-shadow\\(0 0 ([0-9.]+)px ([^)]*\\)|[^)]*)\\)")
	var out := ""
	var pos := 0
	for m in _re_path.search_all(svg):
		out += svg.substr(pos, m.get_start() - pos)
		pos = m.get_end()
		var a := _attrs(m.get_string(1))
		var st := {"fill": "none", "stroke": INK, "stroke-width": "3", "stroke-linejoin": "round", "stroke-linecap": "round"}
		if not tmap:
			st["filter"] = "drop-shadow(0 0 5px rgba(255,255,255,.28))"
		for kv: String in str(a.get("style", "")).split(";", false):
			var i: int = kv.find(":")
			if i > 0:
				st[kv.substr(0, i).strip_edges()] = kv.substr(i + 1).strip_edges()
		var tr: String = (' transform="' + a["transform"] + '"') if a.has("transform") else ""
		var fl: String = st.get("filter", "none")
		st.erase("filter")
		if fl != "none":
			var q := _re_ds.search(fl)
			if q:
				out += _glow(a.get("d", ""), tr, float(st["stroke-width"]) if st["stroke"] != "none" else 0.0, st["fill"] != "none", float(q.get_string(1)), q.get_string(2),
					' stroke-linecap="butt"' if st["stroke-linecap"] == "butt" else "")
		var e: String = '<path d="' + a.get("d", "") + '"' + tr
		for k in st:
			if k == "stroke" or k == "fill":
				var cc := _css_col(st[k]) if st[k] != "none" else ["none", 1.0]
				e += ' ' + k + '="' + cc[0] + '"'
				if float(cc[1]) < 1.0:
					e += ' ' + k + '-opacity="' + n(cc[1]) + '"'
			else:
				e += ' ' + k + '="' + st[k] + '"'
		out += e + "/>"
	out += svg.substr(pos)
	if tmap:
		out = text_to_paths(out, {"fill": "#aab2c0", "font-family": FD, "font-weight": "700", "text-anchor": "middle"})
	return out


## SVG de la web → SVG que ThorVG pinta igual
static func compat(svg: String) -> String:
	if svg.begins_with('<svg class="trk'):
		svg = _trk_css(svg)
	return text_to_paths(svg)


# =====================================================================================================
#  de SVG a imagen y textura
# =====================================================================================================

## imagen de un SVG de la web. escala: píxeles por unidad de su tamaño (width/height o viewBox)
static func img(svg: String, escala := 2.0) -> Image:
	var im := Image.new()
	var err := im.load_svg_from_string(compat(svg), escala)
	if err != OK:
		push_warning("Svg.img: SVG no válido")
		return Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	return im


## textura de un SVG de la web (con caché)
static func tex(svg: String, escala := 2.0) -> ImageTexture:
	var key := str(escala) + "|" + svg
	if _cache.has(key):
		return _cache[key]
	var t := ImageTexture.create_from_image(img(svg, escala))
	_put(key, t)
	return t


static func _put(key: String, t: Variant) -> void:
	if _cache.size() > 900:
		_cache.clear()
	_cache[key] = t


## TextureRect de tamaño fijo (px de Godot) con una textura, sin deformarla
static func rect(t: Texture2D, w: float, h: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(w, h)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## sombra difuminada bajo una imagen (filter:drop-shadow de CSS). Devuelve la imagen ampliada con margen m
## por cada lado (m = ceil(desenfoque*1,5 + desplazamiento)); col con su alfa
static func sombra(src: Image, ox: float, oy: float, blur: float, col: Color) -> Image:
	var m := int(ceil(blur * 1.5 + maxf(absf(ox), absf(oy))))
	var w := src.get_width() + 2 * m
	var h := src.get_height() + 2 * m
	var al := PackedFloat32Array()
	al.resize(w * h)
	var sx := int(roundf(ox))
	var sy := int(roundf(oy))
	for y in src.get_height():
		for x in src.get_width():
			al[(y + m + sy) * w + x + m + sx] = src.get_pixel(x, y).a
	# tres pasadas de caja ≈ gaussiana de sigma = blur/2
	var r := int(roundf(blur * 0.5 * 0.94))
	if r > 0:
		var tmp := PackedFloat32Array()
		tmp.resize(w * h)
		for pass_i in 3:
			for hz in 2:
				var len1 := w if hz == 0 else h
				var len2 := h if hz == 0 else w
				var stp := 1 if hz == 0 else w
				for j in len2:
					var base := j * w if hz == 0 else j
					var acc := 0.0
					for i in range(-r, r + 1):
						if i >= 0 and i < len1:
							acc += al[base + i * stp]
					for i in len1:
						tmp[base + i * stp] = acc / (2 * r + 1)
						var i_out := i - r
						var i_in := i + r + 1
						if i_out >= 0:
							acc -= al[base + i_out * stp]
						if i_in < len1:
							acc += al[base + i_in * stp]
				var sw := al
				al = tmp
				tmp = sw
	var out := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var a := al[y * w + x] * col.a
			if a > 0.002:
				out.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	out.blend_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(m, m))
	return out


# =====================================================================================================
#  escudo del equipo (logo) — t: equipo de teams.json
# =====================================================================================================

static func _M1(mo: String, s: float, x: float, y: float, f: String, o: float) -> String:
	return '<g transform="translate(' + n(x) + ' ' + n(y) + ') scale(' + n(s) + ') translate(-24 -22)" fill="' + f + '"' + ((' opacity="' + n(o) + '"') if o != 0.0 else '') + '>' + mo + '</g>'


static func _M(mo: String, s: float, x: float, y: float, f: String, o := 0.0) -> String:
	return ('' if o != 0.0 else _M1(mo, s, x + 0.7 * s, y + 1.1 * s, '#000', 0.28)) + _M1(mo, s, x, y, f, o)


static func _T(s: String, y: float, z: float, f: String, sk := "", up := false) -> String:
	return '<text x="24" y="' + f1(y) + '" text-anchor="middle" font-family="' + FD + '" font-weight="800"' + (' letter-spacing=".6"' if up else ' font-style="italic"') + ' font-size="' + n(z) + '" fill="' + f + '"' + ((' stroke="' + sk + '" stroke-width="2.400" paint-order="stroke" stroke-linejoin="round"') if sk != "" else '') + '>' + s + '</text>'


## iniciales del escudo (las de t.lg[3] o las de las dos primeras palabras largas del nombre)
static func _ini(t: Dictionary, L: Array) -> String:
	if str(L[3]) != "":
		return str(L[3])
	var s := ""
	var k := 0
	for w in str(t.name).replace("-", " ").split(" ", false):
		if w.length() > 2 and k < 2:
			s += w[0]
			k += 1
	s = s.to_upper()
	return s if s != "" else str(t.tag)[0]


## SVG del escudo, igual que logo(t,sz) de la web
static func logo(t: Dictionary, sz: Variant) -> String:
	var dd := D()
	var L: Array = t["lg"] if t.has("lg") else [t.g, "m", (int(t.g) * 3 + int(t.id)) % 8, "", ""]
	var si := int(L[0])
	var st := str(L[1])
	var has_em: bool = dd.TEM.has(t.name)
	var mo: String = ('<g transform="translate(24 22) scale(.2) translate(-128 -128)">' + dd.PHI[dd.TEM[t.name]] + '</g>') if has_em else (str(dd.MOTIF[int(L[2])]) if int(L[2]) < dd.MOTIF.size() else "")
	var h: String = t.col
	var c2: String = t.c2
	var c3: String = t.c3
	var fg := _ink(h)
	var f2 := _ink(c2)
	var sh: String = dd.LSH[si]
	var cy := float(dd.LCY[si])
	_nlogo += 1
	var id := "lg" + str(_nlogo)
	var ini := _ini(t, L)
	var fs: float = [0, 25, 20, 15.5, 12.5, 10.5, 9][mini(ini.length(), 6)]
	var mc := c3 if absf(_lum(c3) - _lum(h)) > 0.28 else fg
	var b := ""
	if st == "e":
		b = _M(mo, 0.66 if has_em else 0.8, 24, cy + (1 if has_em else 0), mc)
	elif st == "r":
		b = '<rect width="48" height="48" fill="' + c2 + '"/><g transform="translate(24 24) scale(.72) translate(-24 -24)" fill="' + h + '" stroke="' + c3 + '" stroke-width="1.400">' + sh + '</g>' + (_M(mo, 0.52 if has_em else 0.5, 24, cy + (1.2 if has_em else 0.0), mc) if mo != "" else _T(ini, cy + fs * 0.3, fs * 0.86, fg))
	elif st == "d":
		b = '<path d="M48 0v48H0z" fill="' + c2 + '"/><path d="M48 0L0 48" stroke="' + c3 + '" stroke-width="1.600"/>' + _T(ini, cy + fs * 0.34, fs, fg, h)
	elif st == "s":
		b = '<path d="M27 0h9L23 48h-9z" fill="' + c2 + '"/><path d="M38 0h4L29 48h-4z" fill="' + c3 + '"/>' + _T(ini, cy + fs * 0.34, fs, fg, h)
	elif st == "w":
		var z := minf(fs, 14)
		b = '<rect x="0" y="' + n(cy - 4) + '" width="48" height="14" fill="' + c2 + '"/><rect x="0" y="' + n(cy - 5) + '" width="48" height="1" fill="' + c3 + '"/><rect x="0" y="' + n(cy + 10) + '" width="48" height="1" fill="' + c3 + '"/>' + _M(mo, 0.4, 24, cy - 12, mc) + _T(ini, cy + 3 + z * 0.36, z, f2, "", true)
	elif st == "h":
		var z2 := minf(fs, 11)
		b = '<rect x="0" y="' + n(cy + 3) + '" width="48" height="48" fill="' + c2 + '"/><rect x="0" y="' + n(cy + 2) + '" width="48" height="1.200" fill="' + c3 + '"/>' + _M(mo, 0.52, 24, cy - 8, mc) + _T(ini, cy + 9 + z2 * 0.36, z2, f2, "", true)
	else:
		b = _M(mo, 1, 24, cy, c2, 0.45) + _T(ini, cy + fs * 0.34, fs, fg, h)
	var fl := ""
	if dd.LFL.has(str(L[4])):
		var F: Array = dd.LFL[str(L[4])]
		var fy := n(dd.LFY[si])
		fl = '<g stroke="#000" stroke-opacity=".35" stroke-width=".4"><rect x="17.500" y="' + fy + '" width="13" height="2.800" rx=".6" fill="' + F[1] + '"/></g><rect x="17.500" y="' + fy + '" width="4.400" height="2.800" fill="' + F[0] + '"/><rect x="26.100" y="' + fy + '" width="4.400" height="2.800" fill="' + F[2] + '"/>'
	return '<svg width="' + n(sz) + '" height="' + n(sz) + '" viewBox="0 0 48 48" aria-hidden="true" style="flex:none"><defs><clipPath id="' + id + '">' + sh + '</clipPath><linearGradient id="' + id + 'g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".2"/><stop offset=".55" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".3"/></linearGradient></defs>' \
		+ '<g fill="' + h + '">' + sh + '</g><g clip-path="url(#' + id + ')">' + b + fl + '<rect width="48" height="48" fill="url(#' + id + 'g)"/></g>' \
		+ '<g fill="none" stroke="' + (c3 if (st == "r" or absf(_lum(c2) - _lum(h)) < 0.12) else c2) + '" stroke-width="' + ("1.6" if st == "r" else "2.6") + '">' + sh + '</g>' + ('' if st == "r" else '<g transform="translate(24 24) scale(.82) translate(-24 -24)" fill="none" stroke="' + c3 + '" stroke-width=".7" opacity=".55">' + sh + '</g>') + '</svg>'


## los identificadores (clipPath, degradados) cambian en cada llamada, como en la web: para la caché se normalizan
static func _key(pre: String, parts: Array) -> String:
	return pre + "|" + "|".join(PackedStringArray(parts.map(func(x: Variant) -> String: return str(x))))


## textura del escudo de un equipo. sz: lado en px de la web
static func logo_tex(t: Dictionary, sz := 34.0) -> ImageTexture:
	var key := _key("logo", [t.name, t.col, t.c2, t.c3, t.get("lg", ""), sz, DPI])
	if not _cache.has(key):
		_put(key, ImageTexture.create_from_image(img(logo(t, sz), DPI)))
	return _cache[key]


# =====================================================================================================
#  dorsal (numSvg) — ns: {s: estilo 0-9, a: color del número, b: color del borde o la placa}
# =====================================================================================================

static func numSvg(num: Variant, ns: Variant, sz: Variant) -> String:
	if ns == null or (ns is Dictionary and ns.is_empty()):
		ns = ND.ns
	var a: String = ns.a
	var b: String = ns.b
	var st := int(ns.get("s", 0))
	var nn := esc(_numstr(num))
	var two := _numstr(num).length() > 1
	var it := 'font-style="italic" '
	var T := func(x: float, y: float, fs: float, ex: String) -> String:
		return '<text x="' + n(x) + '" y="' + n(y) + '" text-anchor="middle" font-family="' + FD + '" font-weight="800" font-size="' + n(fs) + '" ' + ex + '>' + nn + '</text>'
	var plate := ""
	match st:
		2: plate = '<circle cx="32" cy="32" r="29" fill="' + b + '"/>'
		3: plate = '<rect x="5" y="7" width="54" height="50" rx="9" fill="' + b + '"/>'
		4: plate = '<path d="M32 1l31 31-31 31L1 32z" fill="' + b + '"/>'
		7: plate = '<path d="M6 5h52v28c0 15-26 27-26 27S6 48 6 33z" fill="' + b + '"/>'
		8: plate = '<path d="M0 46L46 0h18L18 64H0z" fill="' + b + '"/>'
		9: plate = '<circle cx="32" cy="32" r="27" fill="none" stroke="' + b + '" stroke-width="5"/>'
	var fs := 0.0
	if st == 4:
		fs = 26.0 if two else 32.0
	elif st == 9 or st == 2 or st == 7:
		fs = 34.0 if two else 40.0
	else:
		fs = 46.0 if two else 52.0
	var y := 32 + fs * 0.35
	var body := ""
	match st:
		0: body = T.call(32, y, fs, it + 'fill="' + a + '" stroke="' + b + '" stroke-width="3.5" paint-order="stroke" stroke-linejoin="round"')
		1: body = T.call(32, y, fs, 'fill="' + a + '" stroke="' + b + '" stroke-width="3.5" paint-order="stroke" stroke-linejoin="round"')
		5: body = T.call(35, y + 3, fs, it + 'fill="' + b + '"') + T.call(32, y, fs, it + 'fill="' + a + '"')
		6: body = T.call(32, y, fs, 'fill="' + a + '" stroke="' + a + '" stroke-width="9" paint-order="stroke" stroke-linejoin="round"') + T.call(32, y, fs, 'fill="' + a + '" stroke="' + b + '" stroke-width="5" paint-order="stroke" stroke-linejoin="round"')
		8: body = T.call(32, y, fs, it + 'fill="' + a + '" stroke="#000" stroke-opacity=".35" stroke-width="2" paint-order="stroke"')
		_: body = T.call(32, y, fs, 'fill="' + a + '"')
	return '<svg class="nbg" width="' + n(sz) + '" height="' + n(sz) + '" viewBox="0 0 64 64" aria-hidden="true">' + plate + body + '</svg>'


static func _numstr(num: Variant) -> String:
	if num is float:
		return str(int(num))
	return str(num)


## textura del dorsal. sombra: con la sombra de la clase .nbg de la web (drop-shadow 0 2px 3px rgba(0,0,0,.45));
## en ese caso la textura lleva un margen de 7 px de la web por cada lado (ver num_margen)
static func num_tex(num: Variant, ns: Variant = null, sz := 62.0, con_sombra := false) -> ImageTexture:
	if ns == null:
		ns = ND.ns
	var key := _key("num", [_numstr(num), ns.get("s", 0), ns.a, ns.b, sz, DPI, con_sombra])
	if not _cache.has(key):
		var im := img(numSvg(num, ns, sz), DPI)
		if con_sombra:
			im = sombra(im, 0, 2 * DPI, 3 * DPI, Color(0, 0, 0, 0.45))
		_put(key, ImageTexture.create_from_image(im))
	return _cache[key]


## margen (px de la web) que num_tex(…, true) añade por cada lado para la sombra
static func num_margen() -> float:
	return ceil(3 * DPI * 1.5 + 2 * DPI) / DPI


## dorsal de cada coche de la parrilla (numAssign): el tuyo y, para cada rival, uno fijo según su nombre sin repetir.
## names: nombres en el orden de la parrilla · mi: tu índice (-1 si no corres) · my: tu dorsal
static func numAssign(names: Array, mi := -1, my := "1") -> Array:
	var used := {}
	var out: Array = []
	out.resize(names.size())
	if mi >= 0:
		out[mi] = my
		used[my] = true
	for i in names.size():
		if i == mi:
			continue
		var h := 7
		for ch in str(names[i]):
			h = (h * 31 + _utf16(ch)) % 9973
		var k := h % 98 + 2
		while used.has(str(k)):
			k = k % 99 + 1
		out[i] = str(k)
		used[str(k)] = true
	return out


## código UTF-16 de un carácter (charCodeAt de JS; los nombres del juego no pasan del plano básico)
static func _utf16(ch: String) -> int:
	return ch.unicode_at(0)


## placa de un rival a juego con su equipo (numStyle): {a: cifra, b: fondo}
static func numStyle(t: Dictionary) -> Dictionary:
	var b: String = t.get("c2", "#f4f4f4")
	var v := b.substr(1).hex_to_int()
	var lum := (0.299 * ((v >> 16) & 255) + 0.587 * ((v >> 8) & 255) + 0.114 * (v & 255)) / 255.0
	return {"b": b, "a": "#101114" if lum > 0.55 else "#ffffff"}


# =====================================================================================================
#  casco: dibujo (helmPat), casco plano de lado (helmetSvg) y cascos de los pilotos
# =====================================================================================================

static func _circ(x: float, y: float, r: float) -> String:
	return 'M' + n(x - r) + ' ' + n(y) + 'a' + n(r) + ' ' + n(r) + ' 0 1 0 ' + n(2 * r) + ' 0a' + n(r) + ' ' + n(r) + ' 0 1 0 ' + n(-2 * r) + ' 0z'


static func _Rc(x: float, y: float, w: float, hh: float) -> String:
	return 'M' + n(x) + ' ' + n(y) + 'h' + n(w) + 'v' + n(hh) + 'h' + n(-w) + 'z'


static func _star(x: float, y: float, r: float) -> String:
	var d := ""
	for i in 10:
		var q := i * PI / 5 - PI / 2
		var rr := r * 0.42 if i % 2 else r
		d += ('L' if i else 'M') + f1(x + cos(q) * rr) + ' ' + f1(y + sin(q) * rr)
	return d + 'z'


## dibujo del casco como lista de formas [trazado, color] (helmPat de la web). h: {a,b,c,p,v}
static func helmPat(h: Dictionary) -> Array:
	var b: String = h.b
	var c: String = h.c if h.get("c") else "#f3f4f6"
	var o: Array = []
	match int(h.get("p", 0)):
		1: o = [['M20 4c14 2 26 10 30 28h-9C37 18 28 11 14 9z', b], ['M14 9c14 2 23 9 27 23h-3C34 20 26 13 11 11z', c]]
		2: o = [['M64 36c-9-1-13-8-22-7 5 3 5 7 1 8-7-3-11-10-22-9 6 3 8 8 4 10-6-2-10-8-19-7v22h58z', b], ['M64 42c-8-1-12-5-19-4 4 2 4 5 0 6-6-2-10-7-19-6 5 2 6 6 3 8-5-2-9-6-17-5v13h52z', c]]
		3: o = [['M40 0L18 26h11L16 54h6l24-33H34L50 0z', b], ['M47 0L29 21h4L49 0zM20 54l22-30h-3L16 54z', c]]
		4: o = [['M0 54L48 0h16v54z', b], ['M-4 54L44 0h4L0 54z', c]]
		5:
			for i in 8:
				for j in 2:
					if (i + j) % 2 == 0:
						o.append([_Rc(i * 8, 38 + j * 7, 8, 7), b])
			o.append([_Rc(0, 34, 64, 3), c])
			o.append(['M22 4c12 1 22 7 27 18h-4C40 14 32 9 20 8z', b])
		6: o = [['M0 0h30l-8 54H0z', b], [_star(14, 18, 6), c], [_star(12, 36, 4.5), c], [_star(22, 29, 3.2), c], [_star(26, 12, 3), c]]
		7: o = [['M0 26c8-7 16-7 24 0s16 7 24 0 12-5 16-3v10c-5-3-10-2-16 3-8 7-16 7-24 0S8 29 0 36z', b], ['M0 40c8-7 16-7 24 0s16 7 24 0 12-5 16-3v6c-5-3-10-2-16 3-8 7-16 7-24 0S8 39 0 46z', c]]
		8: o = [[_Rc(0, 0, 64, 18), b], [_Rc(0, 36, 64, 18), c]]
		9: o = [['GRAD', b], [_Rc(6, 44, 54, 3), c]]
		10: o = [[_Rc(32, 0, 32, 54), b], [_Rc(30, 0, 3, 54), c]]
		11: o = [[_Rc(0, 13, 64, 11), b], [_Rc(0, 11, 64, 2), c], [_Rc(0, 24, 64, 2), c]]
		12: o = [[_Rc(0, 9, 64, 4), b], [_Rc(0, 16, 64, 4), c], [_Rc(0, 23, 64, 4), b]]
		13: o = [['M0 22L32 8l32 14v9L32 17 0 31z', b], ['M0 34L32 20l32 14v5L32 25 0 39z', c]]
		14: o = [['M64 22L34 6v9H0v14h34v9z', b], ['M0 31h30v2H0z', c]]
		15:
			for i in 6:
				o.append(['M' + n(2 + i * 11) + ' 26l5.5-8 5.5 8-5.5 8z', c if i % 2 else b])
			o.append([_Rc(0, 38, 64, 2), b])
		16:
			for j in 4:
				for i in 6:
					o.append([_circ(5 + i * 12 + (6 if j % 2 else 0), 9 + j * 12, 3.2), b if (i + j) % 3 else c])
		17:
			for i in 7:
				o.append(['M' + n(i * 14 - 6) + ' 0h7L' + n(i * 14 - 23) + ' 54h-7z', c if i == 3 else b])
		18:
			for i in [0, 2, 4, 6, 8, 10]:
				var q: float = i * PI / 6
				var w := 0.13
				var P := func(t: float) -> String: return f1(22 + cos(t) * 80) + ' ' + f1(30 + sin(t) * 80)
				o.append(['M22 30L' + P.call(q - w) + 'L' + P.call(q + w) + 'z', b])
			o.append([_circ(22, 30, 7.5), c])
		19: o = [['M0 36l5.3-9 5.3 9 5.4-9 5.3 9 5.3-9 5.4 9 5.3-9 5.3 9 5.4-9 5.3 9 5.3-9 5.4 9v9H0z', b], [_Rc(0, 45, 64, 2.5), c]]
		20: o = [['M20 6h6L14 46H9z', b], ['M32 6h6L26 46h-5z', b], ['M44 6h6L38 46h-5z', b], ['M53 10h3L47 40h-2z', c]]
		21: o = [[_Rc(0, 31, 64, 23), b], ['M0 31c8-6 16 6 24 0s16-6 24 0 12 4 16 0v4c-4 4-8 2-16 0s-16-6-24 0-16 6-24 0z', c]]
		22: o = [['M0 40C22 38 42 26 64 4v13C44 34 22 45 0 49z', b], ['M0 51C24 47 44 37 64 20v3C44 41 24 50 0 54z', c]]
		23:
			for j in 8:
				for i in 8:
					if (i + j) % 2 == 0:
						o.append([_Rc(i * 8, j * 7, 8, 7), b])
		24: o = [['M4 10c6-5 14-2 15 4s-6 9-12 8-8-8-3-12z', b], ['M30 4c8-2 14 3 12 9s-12 6-16 2-2-9 4-11z', c], ['M44 24c7-3 16 1 15 8s-10 9-16 6-5-11 1-14z', b], ['M10 30c7-2 13 3 11 9s-10 7-15 3-2-10 4-12z', c], ['M28 36c6-3 13 1 12 7s-9 8-14 5-3-10 2-12z', b], ['M48 6c5-2 11 1 10 6s-8 6-11 3-3-7 1-9z', b]]
		25: o = [[_Rc(0, 10, 40, 1.6), c], [_Rc(10, 15, 54, 2.4), b], [_Rc(0, 21, 30, 1.6), b], [_Rc(22, 26, 42, 1.6), c], [_Rc(0, 36, 48, 2.4), b], [_Rc(30, 41, 34, 1.6), c]]
		26: o = [['M20 8h22v15c0 9-11 15-11 15S20 32 20 23z', b], [_star(31, 21, 7), c]]
		27: o = [['M10 54L42 0h9L19 54z', b], ['M26 54L58 0h5L31 54z', c]]
	return o


## casco plano de lado (helmetSvg de la web). h: {a,b,c,p,v,sp}
static func helmetSvg(h: Dictionary, sz: Variant) -> String:
	_nhelm += 1
	var id := "hm" + str(_nhelm)
	var a: String = h.a
	var b: String = h.b
	var V: Array = HVIS[int(h.get("v", 0))]
	var sp: Array = h.get("sp", []) if h.get("sp") else []
	var sh := 'M8 34c-2-16 9-28 25-28 14 0 24 9 25 22l1 12c0 4-3 7-7 7H24c-9 0-15-5-16-13z'
	var pat := ""
	for q in helmPat(h):
		pat += ('<rect width="64" height="54" fill="url(#' + id + 'd)"/>') if q[0] == 'GRAD' else ('<path d="' + q[0] + '" fill="' + q[1] + '"/>')
	var tx := func(t: Variant, x: float, y: float, sz2: float, fg: String, bg: String, w: float) -> String:
		if t == null or str(t) == "":
			return ''
		return '<rect x="' + n(x - w / 2) + '" y="' + n(y - sz2 * 0.9) + '" width="' + n(w) + '" height="' + n(sz2 * 1.25) + '" rx="1" fill="' + bg + '"/><text x="' + n(x) + '" y="' + n(y) + '" text-anchor="middle" font-family="' + FD + '" font-weight="800" font-size="' + n(sz2) + '" fill="' + fg + '" textLength="' + n(w - 2) + '" lengthAdjust="spacingAndGlyphs">' + esc(str(t).to_upper()) + '</text>'
	return '<svg xmlns="http://www.w3.org/2000/svg" width="' + n(sz) + '" height="' + n(roundf(float(sz) * 0.84)) + '" viewBox="0 0 64 54" aria-hidden="true"><defs><clipPath id="' + id + '"><path d="' + sh + '"/></clipPath><linearGradient id="' + id + 'd" x1="0" y1="0" x2="1" y2="1"><stop offset=".15" stop-color="' + a + '"/><stop offset=".85" stop-color="' + b + '"/></linearGradient>' \
		+ '<linearGradient id="' + id + 'v" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="' + V[2] + '"/><stop offset=".55" stop-color="' + V[1] + '"/><stop offset="1" stop-color="' + V[1] + '"/></linearGradient><radialGradient id="' + id + 's" cx=".42" cy=".2" r=".9"><stop offset="0" stop-color="#fff" stop-opacity=".34"/><stop offset=".45" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".42"/></radialGradient></defs>' \
		+ '<ellipse cx="33" cy="51" rx="24" ry="2.500" fill="#000" opacity=".35"/><path d="' + sh + '" fill="' + a + '"/><g clip-path="url(#' + id + ')">' + pat + tx.call(sp[1] if sp.size() > 1 else null, 21, 40, 5, '#111', '#f3f4f6', 20) + tx.call(sp[2] if sp.size() > 2 else null, 45, 43.5, 4.2, '#fff', '#11141a', 18) + '<rect width="64" height="54" fill="url(#' + id + 's)"/></g>' \
		+ '<path d="M32 20h26l1.500 12c-9 2.500-19 2-27.500-1z" fill="#0b0d11"/><path d="M33.500 23.500h23.500l.9 7c-8 2-16 1.600-24.400-.6z" fill="url(#' + id + 'v)"/><path d="M36 24.500h12l-5 4.500h-7z" fill="#fff" opacity=".22"/>' \
		+ '<path d="M32 15.500h24.500l1.200 4.500H32z" fill="#0b0d11"/>' \
		+ '<path d="' + sh + '" fill="none" stroke="rgba(0,0,0,.6)" stroke-width="1.400"/><path d="M10 40c3 6 8 9 15 9h27" fill="none" stroke="#000" stroke-opacity=".5" stroke-width="2.200"/></svg>'


## casco propio de cada piloto, fijo para su nombre (drvHelm). Para tu piloto usa myHelm
static func drvHelm(name: String) -> Dictionary:
	var h := 7
	for ch in name:
		h = (h * 33 + _utf16(ch)) & 0xFFFFFFFF
	var a := h % 10
	var b := (a + 1 + (h >> 4) % 9) % 10
	var c := (h >> 9) % 10
	return {"a": HCOL[a], "b": HCOL[b], "c": HCOL[8 if c == a else c], "p": (h >> 13) % HPAT.size(), "v": (h >> 18) % HVIS.size()}


## casco de un rival en carrera, a juego con su equipo (rivHelm). t: su equipo
static func rivHelm(name: String, t: Dictionary) -> Dictionary:
	var hh := 11
	for ch in name:
		hh = (hh * 33 + _utf16(ch)) % 100003
	var c3: String = t.get("c3", "")
	var a: String = t.get("c2", "#ffd400") if (c3 == "#ffffff" or c3 == "#16181c" or c3 == "") else c3
	return {"a": a, "b": t.get("col", "#e10600") if hh % 3 else "#f3f4f6", "c": "#f3f4f6" if hh % 2 else "#16181c", "p": 1 + hh % (HPAT.size() - 1), "v": (hh >> 3) % HVIS.size()}


## tu casco (myHelm): el de la partida, el de serie con los colores de tu equipo o el especial de la carrera de casa.
## sv: la partida (Game.sv) · t: tu equipo
static func myHelm(sv: Dictionary, t: Dictionary) -> Dictionary:
	var h: Dictionary = sv["helm"] if sv.get("helm") else {"a": t.c2 if t.c3 == "#ffffff" else t.c3, "b": t.col, "c": "#f3f4f6", "p": 1, "v": 0}
	var sph: Variant = sv.get("sph")
	var nc: Dictionary = D().NATCOL
	if sph is Dictionary and int(sph.get("s", -1)) == int(sv.get("season", 0)) and int(sph.get("r", -1)) == int(sv.get("race", 0)) and nc.has(sv.get("nat", "")):
		var q: Array = nc[sv.nat]
		return {"a": q[0], "b": q[1], "c": q[2], "p": 8, "v": 2, "sp": h.get("sp", []) if h.get("sp") else []}
	return h


## textura del casco plano de lado (el dibujo de reserva de la web). Para el casco 3D usa helmet_tex
static func helmet_svg_tex(h: Dictionary, sz := 64.0) -> ImageTexture:
	var key := _key("hsvg", [_hkey(h), sz, DPI])
	if not _cache.has(key):
		_put(key, ImageTexture.create_from_image(img(helmetSvg(h, sz), DPI)))
	return _cache[key]


static func _hkey(h: Dictionary) -> String:
	return ",".join(PackedStringArray([h.a, h.b, str(h.get("c", "")), str(int(h.get("p", 0))), str(int(h.get("v", 0))), "|".join(PackedStringArray(h.get("sp", []) if h.get("sp") else []))]))


## casco 3D de lado, como helmet(h,sz) de la web: 400×336 (o menos si sz es pequeño; st: 1, 2 o 4 fuerza el paso).
## La textura tiene proporción 1:0,84, igual que la etiqueta <img> de la web
static func helmet_tex(h: Dictionary, sz := 96.0, st := 0) -> ImageTexture:
	if st <= 0:
		st = 1 if sz * DPI > 200.0 else (2 if sz * DPI > 100.0 else 4)
	var key := "h3|" + _hkey(h) + "@" + str(st)
	if not _cache.has(key):
		var im: Image = Helmet.bake3(h, st)
		_put(key, ImageTexture.create_from_image(im if im != null else img(helmetSvg(h, 64), 4.0)))
	return _cache[key]


## casco visto desde arriba (helmTop): 192×192, para el coche en carrera (mira hacia +x, como en la web)
static func helm_top_tex(h: Dictionary) -> ImageTexture:
	var key := "htop|" + _hkey(h)
	if not _cache.has(key):
		_put(key, ImageTexture.create_from_image(Helmet.helmTop(h)))
	return _cache[key]


# =====================================================================================================
#  circuito: silueta (trackSvg) y mapa con sectores y curvas numeradas (trackMap)
# =====================================================================================================

## Catmull-Rom centrípeto (cr de la web)
static func cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t1 := _crd(p0, p1)
	var t2 := t1 + _crd(p1, p2)
	var t3 := t2 + _crd(p2, p3)
	var u := t1 + (t2 - t1) * t
	var A1 := _crL(p0, p1, 0.0, t1, u)
	var A2 := _crL(p1, p2, t1, t2, u)
	var A3 := _crL(p2, p3, t2, t3, u)
	return _crL(_crL(A1, A2, 0.0, t2, u), _crL(A2, A3, t1, t3, u), t1, t2, u)


static func _crd(p: Vector2, q: Vector2) -> float:
	var d := pow(_hyp(q.x - p.x, q.y - p.y), 0.5)
	return d if d != 0.0 else 1e-4


static func _hyp(x: float, y: float) -> float:
	return sqrt(x * x + y * y)


static func _crL(A: Vector2, B: Vector2, a: float, b: float, u: float) -> Vector2:
	return Vector2(((b - u) * A.x + (u - a) * B.x) / (b - a), ((b - u) * A.y + (u - a) * B.y) / (b - a))


## puntos del eje con doble precisión (Vector2 de Godot es de 32 bits): [xs, ys]
static func _spline(i: int, sub: int) -> Array:
	var Q: Array = TRACKS()[i].pts
	var N := Q.size()
	var xs := PackedFloat64Array()
	var ys := PackedFloat64Array()
	for a in N:
		var p0: Array = Q[(a - 1 + N) % N]
		var p1: Array = Q[a]
		var p2: Array = Q[(a + 1) % N]
		var p3: Array = Q[(a + 2) % N]
		for j in sub:
			var r := _cr64(float(p0[0]), float(p0[1]), float(p1[0]), float(p1[1]), float(p2[0]), float(p2[1]), float(p3[0]), float(p3[1]), float(j) / sub)
			xs.append(r[0])
			ys.append(r[1])
	return [xs, ys]


static func _cr64(x0: float, y0: float, x1: float, y1: float, x2: float, y2: float, x3: float, y3: float, t: float) -> Array:
	var d01 := pow(_hyp(x1 - x0, y1 - y0), 0.5)
	if d01 == 0.0: d01 = 1e-4
	var d12 := pow(_hyp(x2 - x1, y2 - y1), 0.5)
	if d12 == 0.0: d12 = 1e-4
	var d23 := pow(_hyp(x3 - x2, y3 - y2), 0.5)
	if d23 == 0.0: d23 = 1e-4
	var t1 := d01
	var t2 := t1 + d12
	var t3 := t2 + d23
	var u := t1 + (t2 - t1) * t
	var a1x := ((t1 - u) * x0 + (u - 0.0) * x1) / (t1 - 0.0)
	var a1y := ((t1 - u) * y0 + (u - 0.0) * y1) / (t1 - 0.0)
	var a2x := ((t2 - u) * x1 + (u - t1) * x2) / (t2 - t1)
	var a2y := ((t2 - u) * y1 + (u - t1) * y2) / (t2 - t1)
	var a3x := ((t3 - u) * x2 + (u - t2) * x3) / (t3 - t2)
	var a3y := ((t3 - u) * y2 + (u - t2) * y3) / (t3 - t2)
	var b1x := ((t2 - u) * a1x + (u - 0.0) * a2x) / (t2 - 0.0)
	var b1y := ((t2 - u) * a1y + (u - 0.0) * a2y) / (t2 - 0.0)
	var b2x := ((t3 - u) * a2x + (u - t1) * a3x) / (t3 - t1)
	var b2y := ((t3 - u) * a2y + (u - t1) * a3y) / (t3 - t1)
	return [((t2 - u) * b1x + (u - t1) * b2x) / (t2 - t1), ((t2 - u) * b1y + (u - t1) * b2y) / (t2 - t1)]


## silueta del circuito i (trackSvg de la web; sin la hoja del kart, que la web ya no usa)
static func trackSvg(i: int) -> String:
	var sp := _spline(i, 5)
	var xs: PackedFloat64Array = sp[0]
	var ys: PackedFloat64Array = sp[1]
	var x0 := 1e9
	var y0 := 1e9
	var x1 := -1e9
	var y1 := -1e9
	for k in xs.size():
		x0 = minf(x0, xs[k]); x1 = maxf(x1, xs[k]); y0 = minf(y0, ys[k]); y1 = maxf(y1, ys[k])
	var rot := (y1 - y0) > (x1 - x0)
	var w := (y1 - y0) if rot else (x1 - x0)
	var h := (x1 - x0) if rot else (y1 - y0)
	var pad := w * 0.04
	var d := PackedStringArray()
	for k in xs.size():
		d.append((n(ys[k] - y0) + ' ' + n(x1 - xs[k])) if rot else (n(xs[k] - x0) + ' ' + n(ys[k] - y0)))
	return '<svg class="trk" viewBox="' + n(-pad) + ' ' + n(-pad) + ' ' + n(w + 2 * pad) + ' ' + n(h + 2 * pad) + '" preserveAspectRatio="xMidYMid meet" style="--k:' + n(w) + '"><path style="stroke-width:' + n(w / 70) + '" d="M' + 'L'.join(d) + 'Z"/></svg>'


static func _wrapA(a: float) -> float:
	while a > PI:
		a -= 2 * PI
	while a < -PI:
		a += 2 * PI
	return a


## número de curvas de cada circuito (trackMap.n de la web; se rellena al dibujar su mapa)
static var trackMap_n: Dictionary = {}


## mapa del circuito i (trackMap de la web): asfalto, tres sectores, meta a cuadros, flecha y curvas numeradas.
## zn: para el mapa por zonas del coche pasa el eje de la carrera {x, y, k (curvatura), len, amax, vmax}
## (center, AMAX y VMAX de la web); vacío = mapa de sectores
static func trackMap(i: int, zn := {}) -> String:
	var px := PackedFloat64Array()
	var py := PackedFloat64Array()
	var Z: Array = []
	var N: int = TRACKS()[i].pts.size()
	if not zn.is_empty():
		var cn: int = zn.x.size()
		var Mz: int = mini(cn, maxi(120, N * 6))
		var stp := float(cn) / Mz
		var cl: Array = []
		for q in Mz:
			var a := int(floorf(q * stp))
			var b := int(floorf((q + 1) * stp))
			px.append(zn.x[a]); py.append(zn.y[a])
			var kk := 0.0
			for j in range(a, maxi(a + 1, b)):
				kk = maxf(kk, absf(zn.k[j % cn]))
			var r: float = sqrt(float(zn.amax) / (kk + 1e-9)) / float(zn.vmax)
			cl.append('m' if r >= 1.5 else ('a' if r >= 0.72 else 'c'))
		for p in 2:
			for q in Mz:
				var a2: String = cl[(q - 1 + Mz) % Mz]
				var b2: String = cl[(q + 1) % Mz]
				if a2 == b2 and cl[q] != a2:
					cl[q] = a2
		for q in Mz:
			var a3: String = cl[(q - 1 + Mz) % Mz]
			var b3: String = cl[(q + 2) % Mz]
			if a3 == b3 and cl[q] != a3 and cl[(q + 1) % Mz] != a3:
				cl[q] = a3
				cl[(q + 1) % Mz] = a3
		var dT: float = float(zn.vmax) * 0.8 / (float(zn.len) / Mz)
		for q in Mz:
			if cl[q] == 'c' and cl[(q + 1) % Mz] != 'c':
				var j2 := 1
				while j2 <= dT:
					var e := (q + j2) % Mz
					if cl[e] == 'c':
						break
					cl[e] = 't'
					j2 += 1
		Z = cl
	else:
		var sp := _spline(i, 6)
		px = sp[0]
		py = sp[1]
	var x0 := 1e9
	var y0 := 1e9
	var x1 := -1e9
	var y1 := -1e9
	var M := px.size()
	for k in M:
		x0 = minf(x0, px[k]); x1 = maxf(x1, px[k]); y0 = minf(y0, py[k]); y1 = maxf(y1, py[k])
	var rot := (y1 - y0) > (x1 - x0) * 1.15
	var w := (y1 - y0) if rot else (x1 - x0)
	var h := (x1 - x0) if rot else (y1 - y0)
	var pad := w * 0.075
	var X := PackedFloat64Array()
	var Y := PackedFloat64Array()
	for k in M:
		X.append((py[k] - y0) if rot else (px[k] - x0))
		Y.append((x1 - px[k]) if rot else (py[k] - y0))
	var d := PackedFloat64Array([0.0])
	var ang := PackedFloat64Array()
	for k in M:
		var kb := (k + 1) % M
		d.append(d[k] + _hyp(X[kb] - X[k], Y[kb] - Y[k]))
		ang.append(atan2(Y[kb] - Y[k], X[kb] - X[k]))
	var tlen := d[M]
	var seg := func(a: float, b: float) -> String:
		var o := ''
		for k in M + 1:
			if d[k] < a - 1e-6 or d[maxi(0, k - 1)] > b:
				continue
			if d[k] > b + tlen / M:
				break
			o += ('L' if o != '' else 'M') + f1(X[k % M]) + ' ' + f1(Y[k % M])
		return o
	var fp := PackedStringArray()
	for k in M:
		fp.append(f1(X[k]) + ' ' + f1(Y[k]))
	var full := 'M' + 'L'.join(fp) + 'Z'
	var SC := ['#ff3b30', '#2ea8ff', '#ffd400']
	# curvas: tramos seguidos girando hacia el mismo lado; cuentan las que giran más de 28°
	var tr := PackedFloat64Array()
	for k in M:
		tr.append(_wrapA(ang[(k + 1) % M] - ang[k]))
	var sm := PackedFloat64Array()
	for k in M:
		sm.append((tr[(k - 1 + M) % M] + tr[k] + tr[(k + 1) % M]) / 3)
	var th := 0.035
	var cs: Array = []
	var k0 := 0
	while k0 < M and absf(sm[k0]) > th:
		k0 += 1
	var q := 0
	while q < M:
		var k := (k0 + q) % M
		if absf(sm[k]) <= th:
			q += 1
			continue
		var sg := signf(sm[k])
		var tot := 0.0
		var bk := k
		var bv := 0.0
		while q < M:
			var j := (k0 + q) % M
			if absf(sm[j]) <= th or signf(sm[j]) != sg:
				break
			tot += sm[j]
			if absf(sm[j]) > bv:
				bv = absf(sm[j])
				bk = j
			q += 1
		if absf(tot) > 0.49:
			cs.append([bk, sg])
	cs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	trackMap_n[i] = cs.size()
	var fs := w / 30
	var lab := ''
	if cs.size() <= 22:
		for ci in cs.size():
			var k: int = cs[ci][0]
			var sg: float = cs[ci][1]
			var a := ang[k] + tr[k] / 2
			var o := w * 0.05
			var x := X[(k + 1) % M] + sin(a) * sg * o
			var y := Y[(k + 1) % M] - cos(a) * sg * o
			lab += '<text x="' + f1(x) + '" y="' + f1(y + fs * 0.36) + '" font-size="' + f1(fs) + '">' + str(ci + 1) + '</text>'
	var a0 := ang[0]
	var nx := -sin(a0)
	var ny := cos(a0)
	var L := w / 26
	var ai := mini(M - 1, 5)
	var aa := ang[ai] * 180 / PI
	var az := w / 42
	var mid := ''
	if not Z.is_empty():
		var q2 := 0
		while q2 < M:
			var e := q2
			while e < M and Z[e] == Z[q2]:
				e += 1
			var dd := ''
			for j in range(q2, e + 1):
				dd += ('L' if dd != '' else 'M') + f1(X[j % M]) + ' ' + f1(Y[j % M])
			mid += '<path d="' + dd + '" style="stroke:' + ZCOL[Z[q2]] + ';stroke-width:' + f1(w / 70) + ';stroke-linecap:butt;filter:drop-shadow(0 0 ' + f1(w / 100) + 'px ' + ZCOL[Z[q2]] + '88)"/>'
			q2 = e
	else:
		for s in 3:
			mid += '<path d="' + seg.call(tlen * s / 3, tlen * (s + 1) / 3) + '" style="stroke:' + SC[s] + ';stroke-width:' + f1(w / 78) + ';filter:drop-shadow(0 0 ' + f1(w / 90) + 'px ' + SC[s] + '99)"/>'
		for s in [1, 2]:
			var k := 0
			while d[k] < tlen * s / 3:
				k += 1
			var a := ang[k % M]
			var sx := -sin(a) * w / 40
			var sy := cos(a) * w / 40
			mid += '<path d="M' + f1(X[k % M] - sx) + ' ' + f1(Y[k % M] - sy) + 'L' + f1(X[k % M] + sx) + ' ' + f1(Y[k % M] + sy) + '" style="stroke:#fff;stroke-width:' + f1(w / 160) + ';filter:none;opacity:.8"/>'
	return '<svg class="trk tmap" viewBox="' + f1(-pad) + ' ' + f1(-pad) + ' ' + f1(w + 2 * pad) + ' ' + f1(h + 2 * pad) + '" preserveAspectRatio="xMidYMid meet">' \
		+ '<path d="' + full + '" style="stroke:rgba(255,255,255,.13);stroke-width:' + f1(w / 22) + ';filter:none"/><path d="' + full + '" style="stroke:#0c0e13;stroke-width:' + f1(w / 30) + ';filter:none"/>' \
		+ mid \
		+ '<path d="M' + f1(X[0] - nx * L) + ' ' + f1(Y[0] - ny * L) + 'L' + f1(X[0] + nx * L) + ' ' + f1(Y[0] + ny * L) + '" style="stroke:#fff;stroke-width:' + f1(w / 48) + ';stroke-linecap:butt;filter:none"/>' \
		+ '<path d="M' + f1(X[0] - nx * L) + ' ' + f1(Y[0] - ny * L) + 'L' + f1(X[0] + nx * L) + ' ' + f1(Y[0] + ny * L) + '" style="stroke:#0c0e13;stroke-width:' + f1(w / 48) + ';stroke-linecap:butt;stroke-dasharray:' + f1(L / 3) + ';filter:none;opacity:.85"/>' \
		+ '<path transform="translate(' + f1(X[ai]) + ' ' + f1(Y[ai]) + ') rotate(' + f1(aa) + ')" d="M' + f1(-az) + ' ' + f1(-az * 0.75) + 'L' + f1(az) + ' 0L' + f1(-az) + ' ' + f1(az * 0.75) + 'Z" style="fill:#fff;stroke:none;filter:drop-shadow(0 0 ' + f1(w / 120) + 'px rgba(0,0,0,.8))"/>' \
		+ '<g class="tn">' + lab + '</g></svg>'


## tamaño del viewBox de un SVG: Vector2(ancho, alto)
static func view_size(svg: String) -> Vector2:
	var i := svg.find('viewBox="')
	if i < 0:
		return Vector2(64, 64)
	var p := svg.substr(i + 9, svg.find('"', i + 9) - i - 9).split(" ", false)
	return Vector2(float(p[2]), float(p[3]))


## textura de un SVG sin tamaño propio (los circuitos) para que quepa en w×h px de la web (como
## preserveAspectRatio="xMidYMid meet": se centra en un TextureRect con STRETCH_KEEP_ASPECT_CENTERED)
static func tex_fit(svg: String, w: float, h: float) -> ImageTexture:
	var v := view_size(svg)
	return tex(svg, minf(w / v.x, h / v.y) * DPI)


## silueta del circuito i que cabe en w×h px de la web (por defecto el hueco .trk: 340×96)
static func track_tex(i: int, w := 340.0, h := 96.0) -> ImageTexture:
	var key := _key("trk", [i, w, h, DPI])
	if not _cache.has(key):
		_put(key, tex_fit(trackSvg(i), w, h))
	return _cache[key]


## mapa del circuito i (sectores, o zonas si pasas zn) que cabe en w×h px de la web
static func track_map_tex(i: int, w := 340.0, h := 200.0, zn := {}) -> ImageTexture:
	if not zn.is_empty():
		return tex_fit(trackMap(i, zn), w, h)
	var key := _key("tmap", [i, w, h, DPI])
	if not _cache.has(key):
		_put(key, tex_fit(trackMap(i), w, h))
	return _cache[key]


# =====================================================================================================
#  banderas
# =====================================================================================================

## bandera de la grada (natFlag de la web, que la pinta en un lienzo): aquí como SVG de (w+5)×(h+9) con su
## sombra, sus pliegues y el palo; la tela ocupa el rectángulo (2,1,w,h). solo: nada más que la tela, w×h
static func natFlagSvg(nat: String, w := 31.0, h := 19.0, solo := false) -> String:
	var x := 0.0 if solo else 2.0
	var y := 0.0 if solo else 1.0
	var o := ""
	var R := func(c: String, rx: float, ry: float, rw: float, rh: float) -> String:
		return '<rect x="' + n(rx) + '" y="' + n(ry) + '" width="' + n(rw) + '" height="' + n(rh) + '" fill="' + c + '"/>'
	var B := func(cols: Array, v: bool) -> String:
		var s := ""
		for i in cols.size():
			s += R.call(cols[i], x + w * i / cols.size(), y, w / cols.size() + 0.3, h) if v else R.call(cols[i], x, y + h * i / cols.size(), w, h / cols.size() + 0.3)
		return s
	var Dc := func(cx: float, cy: float, r: float, c: String) -> String:
		return '<circle cx="' + n(x + w * cx) + '" cy="' + n(y + h * cy) + '" r="' + n(r * h) + '" fill="' + c + '"/>'
	var UJ := func(X: float, Y: float, W: float, H: float, id: String) -> String:
		var L := func(lw: float, c: String, dg: bool) -> String:
			return '<path d="' + (('M' + n(X) + ' ' + n(Y) + 'L' + n(X + W) + ' ' + n(Y + H) + 'M' + n(X + W) + ' ' + n(Y) + 'L' + n(X) + ' ' + n(Y + H)) if dg else ('M' + n(X + W / 2) + ' ' + n(Y) + 'L' + n(X + W / 2) + ' ' + n(Y + H) + 'M' + n(X) + ' ' + n(Y + H / 2) + 'L' + n(X + W) + ' ' + n(Y + H / 2))) + '" stroke="' + c + '" stroke-width="' + n(lw) + '" fill="none"/>'
		return '<defs><clipPath id="' + id + '"><rect x="' + n(X) + '" y="' + n(Y) + '" width="' + n(W) + '" height="' + n(H) + '"/></clipPath></defs><g clip-path="url(#' + id + ')">' + R.call('#1f3b8c', X, Y, W, H) + L.call(H * 0.22, '#fff', true) + L.call(H * 0.08, '#c8102e', true) + L.call(H * 0.34, '#fff', false) + L.call(H * 0.2, '#c8102e', false) + '</g>'
	if not solo:
		o += '<rect x="' + n(x + 3) + '" y="' + n(y + 5) + '" width="' + n(w) + '" height="' + n(h) + '" fill="#000" fill-opacity=".3"/>'
	o += '<defs><clipPath id="nfc"><rect x="' + n(x) + '" y="' + n(y) + '" width="' + n(w + (0.0 if solo else 0.3)) + '" height="' + n(h + (0.0 if solo else 0.3)) + '"/></clipPath></defs><g clip-path="url(#nfc)">'
	match nat:
		"ES": o += R.call('#c8102e', x, y, w, h) + R.call('#f4d430', x, y + h * 0.27, w, h * 0.46)
		"IT": o += B.call(['#1f8f4d', '#f4f4f0', '#cf2b37'], true)
		"BE": o += B.call(['#15151a', '#f6d23a', '#e0303a'], true)
		"FR": o += B.call(['#1f3f9c', '#f4f4f0', '#e0303a'], true)
		"DE": o += B.call(['#15151a', '#d6202a', '#f4c820'], false)
		"MC": o += B.call(['#d6202a', '#f4f4f0'], false)
		"PT": o += R.call('#d6202a', x, y, w, h) + R.call('#1c7a3c', x, y, w * 0.4, h) + Dc.call(0.4, 0.5, 0.2, '#f4d430')
		"JP": o += R.call('#f6f6f2', x, y, w, h) + Dc.call(0.5, 0.5, 0.3, '#c8102e')
		"BR": o += R.call('#1f9a48', x, y, w, h) + '<path d="M' + n(x + w * 0.1) + ' ' + n(y + h / 2) + 'L' + n(x + w / 2) + ' ' + n(y + h * 0.12) + 'L' + n(x + w * 0.9) + ' ' + n(y + h / 2) + 'L' + n(x + w / 2) + ' ' + n(y + h * 0.88) + 'z" fill="#f6d23a"/>' + Dc.call(0.5, 0.5, 0.21, '#1f3b8c')
		"GB": o += UJ.call(x, y, w, h, "nfu")
		"US":
			for i in 7:
				o += R.call('#f4f4f0' if i & 1 else '#c0283a', x, y + h * i / 7, w, h / 7 + 0.3)
			o += R.call('#27336e', x, y, w * 0.42, h * 0.57)
			for i in 6:
				o += R.call('#fff', x + w * 0.05 + (i % 3) * w * 0.12, y + h * 0.1 + int(i / 3) * h * 0.22, 1.6, 1.6)
		"AU":
			o += R.call('#1f3b8c', x, y, w, h) + UJ.call(x, y, w / 2, h / 2, "nfu")
			for q in [[0.25, 0.76, 0.1], [0.75, 0.2, 0.06], [0.62, 0.48, 0.06], [0.88, 0.42, 0.06], [0.76, 0.8, 0.06]]:
				o += Dc.call(q[0], q[1], q[2], '#fff')
		_:
			for i in 5:
				for j in 3:
					o += R.call('#f4f4f0' if (i + j) & 1 else '#15151a', x + w * i / 5, y + h * j / 3, w / 5 + 0.3, h / 3 + 0.3)
	o += '</g>'
	if not solo:
		o += '<rect x="' + n(x + w * 0.3) + '" y="' + n(y) + '" width="' + n(w * 0.12) + '" height="' + n(h) + '" fill="#fff" fill-opacity=".16"/><rect x="' + n(x + w * 0.62) + '" y="' + n(y) + '" width="' + n(w * 0.14) + '" height="' + n(h) + '" fill="#000" fill-opacity=".14"/><rect x="' + n(x - 2) + '" y="' + n(y - 1) + '" width="2" height="' + n(h + 9) + '" fill="#d8d8d8"/>'
	var W := w if solo else w + 5
	var H := h if solo else h + 9
	return '<svg width="' + n(W) + '" height="' + n(H) + '" viewBox="0 0 ' + n(W) + ' ' + n(H) + '">' + o + '</svg>'


static func nat_flag_tex(nat: String, w := 31.0, h := 19.0, solo := false) -> ImageTexture:
	return tex(natFlagSvg(nat, w, h, solo), DPI)


## bandera de un país (código de dos letras) tal como la web la enseña en los menús: el emoji de bandera
## (flag(c) de la web), aquí la imagen de Noto Color Emoji guardada en assets/ui/flags. null si no hay
static func flag_tex(code: String) -> Texture2D:
	if code == "":
		return null
	return _load_tex(UI + "flags/" + code + ".png")


# =====================================================================================================
#  imágenes sueltas: copas, trofeos, reportero, vida, volantes
# =====================================================================================================

## textura de un archivo de imagen del proyecto, esté o no importado todavía por el editor (null si no existe)
static func _load_tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null and FileAccess.file_exists(path):
		var im := Image.load_from_file(ProjectSettings.globalize_path(path))
		if im != null:
			t = ImageTexture.create_from_image(im)
	if t != null:
		_cache[path] = t
	return t


## imagen (para leer píxeles) de un archivo del proyecto, importado o no
static func _load_img(path: String) -> Image:
	var im: Image = null
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			im = t.get_image()
	if (im == null or im.is_empty()) and FileAccess.file_exists(path):
		im = Image.load_from_file(ProjectSettings.globalize_path(path))
	if im != null and im.is_compressed():
		im.decompress()
	return im


## copa de campeón (champ) o trofeo de carrera en oro 'g', plata 's' o bronce 'b' (cup de la web).
## Proporciones de la web: copa 260×500, trofeo 252×329
static func cup_tex(k := "g", champ := false) -> Texture2D:
	return _load_tex(UI + ("copa.png" if champ else "trofeo-" + k + ".png"))


## tamaño en px de la web de cup(k,sz,champ): Vector2(ancho, alto)
static func cup_size(sz: float, champ := false) -> Vector2:
	return Vector2(roundf(sz * 260.0 / 500.0) if champ else roundf(sz * 252.0 / 329.0), sz)


## copa de campeón con la placa de la peana grabada (cupP de la web). Devuelve un Control de roundf(sz*0,52)×sz
static func cupP(sz: float, txt: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(roundf(sz * 0.52), sz)
	c.size = c.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := rect(cup_tex("g", true), roundf(sz * 260.0 / 500.0), sz)
	c.add_child(r)
	var l := Label.new()
	l.text = txt.to_upper()
	l.position = Vector2(c.size.x * 0.335, sz * 0.852)
	l.size = Vector2(c.size.x * 0.33, sz * 0.074)
	l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font(FD, 800))
	l.add_theme_font_size_override("font_size", maxi(1, int(roundf(sz * 0.024))))
	l.add_theme_color_override("font_color", Color("#ffe9a0"))
	l.add_theme_color_override("font_shadow_color", Color("#2a1700"))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(l)
	return c


## otras imágenes de la web copiadas a assets/ui: 'reportero', 'vida/ati' (car, fis, fun, man, sim, yat),
## 'volantes/f1-f' (f4, gt, indy, kart), 'sc0', 'sc1'
static func foto(nombre: String) -> Texture2D:
	for e in [".png", ".jpg", ".webp"]:
		var t := _load_tex(UI + nombre + e)
		if t != null:
			return t
	return null


## volante de una categoría (id de clase: f1, f4, gt, indy, kart): el icono de la pestaña Piloto
static func volante_tex(cls_id: String) -> Texture2D:
	return _load_tex(UI + "volantes/" + cls_id + "-f.webp")


# =====================================================================================================
#  iconos y logotipos de marcas
# =====================================================================================================

## nombres de los iconos de PHI (Phosphor): anchor, cactus, cat, crown, fire, lightning, star, sun, wind…
static func icon_names() -> Array:
	return D().PHI.keys()


## SVG de un icono de PHI (256×256) relleno de un color
static func iconSvg(nombre: String, color := "#f3f4f6", sz := 24.0) -> String:
	return '<svg width="' + n(sz) + '" height="' + n(sz) + '" viewBox="0 0 256 256"><g fill="' + color + '">' + str(D().PHI.get(nombre, "")) + '</g></svg>'


static func icon_tex(nombre: String, color := "#f3f4f6", sz := 24.0) -> ImageTexture:
	return tex(iconSvg(nombre, color, sz), DPI)


## icono del tiempo del HUD (hic de la web): sun, cloud, rain, drop, gauge, wrench
static func hic(k: String, c: String, sz := 16.0) -> String:
	return '<svg width="' + n(sz) + '" height="' + n(sz) + '" viewBox="0 0 256 256"><g fill="' + c + '">' + str(D().HI.get(k, "")).replace("'", '"') + '</g></svg>'


static func hic_tex(k: String, c: String, sz := 16.0) -> ImageTexture:
	return tex(hic(k, c, sz), DPI)


## icono de serie de una pestaña de la trayectoria (0 Carrera, 1 Coche, 2 Piloto, 3 Casco, 4 Equipo, 5 Mundo),
## con el CSS de la web aplicado: color gris (--mute) y opacidad .8, o rojo (--acc) si está activa
static func tabSvg(i: int, on := false, sz := 27.0) -> String:
	var col := "#e10600" if on else "#8e96a4"
	var s := str(D().TABS[i][0])
	s = s.replace('class="a"', 'fill="' + col + '"').replace('class="k"', 'fill="#0e1014" opacity=".78"').replace('class="h"', 'fill="none" stroke="#fff" stroke-opacity=".38" stroke-width="1.300" stroke-linecap="round"').replace("currentColor", col)
	return '<svg width="' + n(sz) + '" height="' + n(sz) + '" viewBox="0 0 32 32"><g fill="#000"' + ('' if on else ' opacity=".8"') + '>' + s + '</g></svg>'


static func tab_tex(i: int, on := false, sz := 27.0) -> ImageTexture:
	return tex(tabSvg(i, on, sz), DPI)


static func tab_name(i: int) -> String:
	return str(D().TABS[i][1])


## patrocinadores de un equipo como en la web v189: [[marca, sector] × 4] (el primero es el principal).
## OJO: data/teams.json trae en «sp» nombres antiguos que la web ya no usa; estos son los que ella calcula al cargar
static func team_sp(cls_id: String, team_index: int) -> Array:
	var S: Dictionary = D().SP
	if S.has(cls_id) and team_index < S[cls_id].size():
		return S[cls_id][team_index]
	return []


## logotipo de una marca (blogo de la web, que es HTML+CSS): aquí un SVG con la misma placa, símbolo y rótulo.
## px: tamaño de letra de la web (17 el patrocinador principal, 10,5 los secundarios)
static func blogoSvg(nombre: String, px: float) -> String:
	var q: Array = D().BRD.get(nombre, ['', 2, '#20242d', '#f3f4f6', 'hex', 0])
	var w := int(q[5])
	var bg: String = q[2]
	var fg: String = q[3]
	var k := nombre.find(" ")
	var em := px
	# líneas de texto: [texto, familia, peso, tamaño, separación, cursiva, opacidad]
	var fam := FD
	var wt := 800
	var fs := em
	var ls := 0.06
	var it := false
	var txt := nombre.to_upper()
	match w:
		1:
			it = true
			ls = 0.02
		2:
			fam = "Barlow"
			wt = 600
			fs = em * 1.02
			ls = -0.01
			txt = nombre.to_lower()
		3:
			wt = 600
			ls = 0.22
		4:
			wt = 600
		5:
			fs = em * 1.08
			ls = 0.03
	ls *= fs
	var parts: Array = []      # [d del trazado, opacidad]
	var tw := 0.0
	var bh := fs
	var ts := TextServerManager.get_primary_interface()
	var base := func(f: String, wg: int, z: float) -> float:
		# línea base dentro de una caja de line-height:1
		var rid: RID = _font(f, wg).get_rids()[0]
		var asc := ts.font_get_ascent(rid, _TS) * z / _TS
		var des := ts.font_get_descent(rid, _TS) * z / _TS
		return (z - (asc + des)) * 0.5 + asc
	if (w == 4 or w == 5) and k > 0:
		var t1 := nombre.substr(0, k).to_upper()
		var t2 := nombre.substr(k + 1).to_upper()
		if w == 4:
			var w1 := text_w(t1, fam, 800, fs, ls)
			var gap := 0.28 * fs
			parts.append([t1, fam, 800, fs, ls, 0.0, base.call(fam, 800, fs), 1.0])
			parts.append([t2, fam, 600, fs, ls, w1 + gap, base.call(fam, 600, fs), 1.0])
			tw = w1 + gap + text_w(t2, fam, 600, fs, ls)
		else:
			var z := fs * 0.5
			var l1 := 0.16 * z
			parts.append([t1, fam, 600, z, l1, 0.0, base.call(fam, 600, z), 0.85])
			parts.append([t2, fam, 800, fs, ls, 0.0, z + 0.18 * z + base.call(fam, 800, fs), 1.0])
			tw = maxf(text_w(t1, fam, 600, z, l1), text_w(t2, fam, 800, fs, ls))
			bh = z + 0.18 * z + fs
	else:
		parts.append([txt, fam, wt, fs, ls, 0.0, base.call(fam, wt, fs), 1.0])
		tw = text_w(txt, fam, wt, fs, ls)
	var ch := maxf(1.4 * em, bh)
	var W := 0.6 * em + 1.4 * em + 0.42 * em + tw + 0.72 * em
	var H := ch + 0.88 * em
	var o := '<rect width="' + ("%.2f" % W) + '" height="' + ("%.2f" % H) + '" rx="' + n(0.42 * em) + '" fill="' + bg + '"/>'
	o += '<rect x=".5" y=".5" width="' + ("%.2f" % (W - 1)) + '" height="' + ("%.2f" % (H - 1)) + '" rx="' + n(0.42 * em - 0.5) + '" fill="none" stroke="#fff" stroke-opacity=".14" stroke-width="1"/>'
	o += '<g transform="translate(' + n(0.6 * em) + ' ' + n(0.44 * em + (ch - 1.4 * em) * 0.5) + ') scale(' + n(1.4 * em / 24.0) + ')" fill="' + fg + '">' + str(D().BMK[q[4]]).replace("currentColor", fg) + '</g>'
	var tx := 0.6 * em + 1.4 * em + 0.42 * em
	var ty := 0.44 * em + (ch - bh) * 0.5
	for p in parts:
		o += '<path d="' + text_path(p[0], p[1], p[2], p[3], tx + float(p[5]), ty + float(p[6]), "start", it, p[4]) + '" fill="' + fg + '"' + ((' opacity="' + n(p[7]) + '"') if float(p[7]) < 1.0 else '') + '/>'
	return '<svg width="' + ("%.2f" % W) + '" height="' + ("%.2f" % H) + '" viewBox="0 0 ' + ("%.2f" % W) + ' ' + ("%.2f" % H) + '">' + o + '</svg>'


## textura del logotipo de una marca. Su tamaño en px de la web es get_size()/Svg.DPI
static func blogo_tex(nombre: String, px := 17.0) -> ImageTexture:
	var key := _key("blogo", [nombre, px, DPI])
	if not _cache.has(key):
		_put(key, ImageTexture.create_from_image(img(blogoSvg(nombre, px), DPI)))
	return _cache[key]


# =====================================================================================================
#  coche con sus zonas (carZones)
# =====================================================================================================

## capa de zonas sobre la caja del coche (carZones de la web). W,H: tamaño de la caja en px de la web ·
## L: largo del coche en la caja (kart 96, gt 118, resto 132) · tw: media vía (kart .27, gt .17, resto .145) ·
## lv: niveles {m,a,c,t} (SV.up) · fl: zona que parpadea ('' ninguna).
## Devuelve {svg: capa de brillos y líneas, lab: etiquetas [{k, txt, lvl, col, right, bottom}] (botones .czl de la
## web: a 6 px del borde izquierdo o derecho y 4 px del de arriba o abajo; vacío si la caja es pequeña)}
static func carZones(W: float, H: float, L: float, tw: float, lv: Dictionary, fl := "") -> Dictionary:
	var cidT := tw > 0.2
	var cx := W / 2
	var cy := H / 2
	var lab := H >= 104 and W >= 190
	var tx := -0.24 if cidT else -0.3
	var Zp := {"m": [[-0.33, 0.0]], "a": [[0.42, 0.0]], "c": [[0.06, 0.0]], "t": [[tx, -tw], [tx, tw]]}
	var C := {"m": [0, 0], "a": [1, 0], "t": [0, 1], "c": [1, 1]}
	var g := ''
	var ln := ''
	var lb: Array = []
	for u in UPS:
		var k: String = u[0]
		var nm: String = u[1]
		var l := int(lv.get(k, 0))
		var col: String = ZCOL[k]
		var op := (0.3 + 0.14 * l) if l else 0.0
		var r := L * (0.15 if k == 't' else (0.2 if k == 'c' else 0.19)) * (0.75 + 0.07 * l)
		for z in Zp[k]:
			var X: float = cx + z[0] * L
			var Y: float = cy + z[1] * L
			g += '<circle cx="' + f1(X) + '" cy="' + f1(Y) + '" r="' + f1(r) + '" fill="url(#cz' + k + ')" opacity="' + n(op) + '"' + (' class="fl"' if fl == k else '') + '/><circle cx="' + f1(X) + '" cy="' + f1(Y) + '" r="2.2" fill="' + col + '" opacity="' + ('1' if l else '0.45') + '"/>'
		if lab:
			var sx: int = C[k][0]
			var sy: int = C[k][1]
			var z2: Array = Zp[k][1 if (sy and k == 't') else 0]
			var X2: float = cx + z2[0] * L
			var Y2: float = cy + z2[1] * L
			var ax := (W - 8) if sx else 8.0
			var ay := (H - 15) if sy else 15.0
			var ex := (W - 62) if sx else 62.0
			ln += '<path d="M' + f1(ax) + ' ' + f1(ay) + 'L' + f1(ex) + ' ' + f1(ay) + 'L' + f1(X2) + ' ' + f1(Y2) + '" stroke="' + col + '" opacity="' + ('0.75' if l else '0.35') + '"/>'
			lb.append({"k": k, "txt": (nm.substr(0, 4) + "." if k == 'a' else nm), "lvl": l, "col": col, "right": sx == 1, "bottom": sy == 1})
	var defs := ''
	for u in UPS:
		defs += '<radialGradient id="cz' + u[0] + '"><stop offset="0" stop-color="' + ZCOL[u[0]] + '" stop-opacity=".95"/><stop offset=".55" stop-color="' + ZCOL[u[0]] + '" stop-opacity=".35"/><stop offset="1" stop-color="' + ZCOL[u[0]] + '" stop-opacity="0"/></radialGradient>'
	return {"svg": '<svg width="' + n(W) + '" height="' + n(H) + '"><defs>' + defs + '</defs><g fill="none" stroke-width="1">' + ln + '</g>' + g + '</svg>', "lab": lb}


static func car_zones_tex(W: float, H: float, L: float, tw: float, lv: Dictionary) -> ImageTexture:
	return tex(carZones(W, H, L, tw, lv).svg, DPI)


# =====================================================================================================
#  miniaturas de coche
# =====================================================================================================

## miniatura cenital del coche de un equipo con su decoración, morro a la derecha (arriba: morro hacia arriba).
## cls_id: f1, f4, gt, indy, kart · team_index: posición del equipo en teams.json · tam: ancho máximo en px de
## textura (0 = tamaño original, 448×288). Usa la imagen ya compuesta de assets/ui/coches si existe; si no,
## la compone en el momento con las imágenes de carrera (assets/cine) y la decoración (assets/decoraciones)
static func car_thumb(cls_id: String, team_index: int, tam := 0, arriba := false) -> Texture2D:
	var key := _key("car", [cls_id, team_index, tam, arriba])
	if _cache.has(key):
		return _cache[key]
	var im: Image = null
	var p := UI + "coches/%s-%d.png" % [cls_id, team_index]
	if ResourceLoader.exists(p) or FileAccess.file_exists(p):
		im = _load_img(p)
	if im == null or im.is_empty():
		im = car_compose(cls_id, team_index)
	if im == null:
		return null
	if im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	if arriba:
		im.rotate_90(COUNTERCLOCKWISE)
	if tam > 0 and maxi(im.get_width(), im.get_height()) > tam:
		var k := float(tam) / maxi(im.get_width(), im.get_height())
		im.resize(maxi(1, int(roundf(im.get_width() * k))), maxi(1, int(roundf(im.get_height() * k))), Image.INTERPOLATE_LANCZOS)
	var t := ImageTexture.create_from_image(im)
	_put(key, t)
	return t


## compone en CPU la imagen del coche como la pinta la carrera (Race.build_sprite + set_livery), con cielo
## cubierto (sin sombra del sol) y el morro a la derecha. Lenta (décimas de segundo): mejor car_thumb
static func car_compose(cls_id: String, team_index: int, col := Color.WHITE, col2 := Color.WHITE) -> Image:
	var jp := "res://assets/cine/%s.json" % cls_id
	if not FileAccess.file_exists(jp):
		return null
	var md: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(jp))
	var A := _load_img("res://assets/cine/%s_a.png" % cls_id)
	var Bm := _load_img("res://assets/cine/%s_b.png" % cls_id)
	if A == null:
		return null
	var cols := int(md.cols)
	var rows := int(md.rows)
	var fw := A.get_width() / cols
	var fh := A.get_height() / rows
	var fi := int(md.n)                      # la imagen sin sol va detrás de las n del sol
	var fr := Rect2i((fi % cols) * fw, int(fi / cols) * fh, fw, fh)
	var a := A.get_region(fr)
	a.convert(Image.FORMAT_RGBA8)
	var ad := a.get_data()
	var bd := PackedByteArray()
	if Bm != null:
		var b := Bm.get_region(fr)
		b.convert(Image.FORMAT_RGBA8)
		bd = b.get_data()
	# decoración: de la imagen del coche a la de la decoración (lrect de set_livery)
	var liv := _load_img("res://assets/decoraciones/%s-%d.png" % [cls_id, team_index])
	var ld := PackedByteArray()
	var lw := 0
	var lh := 0
	var lx := 0.0
	var ly := 0.0
	var lsx := 1.0
	var lsy := 1.0
	if liv != null and not liv.is_empty():
		liv.convert(Image.FORMAT_RGBA8)
		lw = liv.get_width()
		lh = liv.get_height()
		ld = liv.get_data()
		var k := float(md.get("L", 1.903)) * 18.5
		var w := float(md.fw) * k
		var h := float(md.fh) * k
		lx = (float(md.get("cx", 0.0)) * k - w * 0.5 + 20.0) / 40.0
		ly = (float(md.get("cz", 0.0)) * k - h * 0.5 + 10.0) / 20.0
		lsx = w / 40.0
		lsy = h / 20.0
	var s2l := PackedFloat32Array()
	s2l.resize(256)
	for i in 256:
		var c := i / 255.0
		s2l[i] = c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)
	var l2s := PackedByteArray()
	l2s.resize(1025)
	for i in 1025:
		var x := i / 1024.0
		l2s[i] = int(roundf(255.0 * (x * 12.92 if x <= 0.0031308 else 1.055 * pow(x, 1.0 / 2.4) - 0.055)))
	var gain := float(md.gain)
	var c1 := col.srgb_to_linear()
	var c2 := col2.srgb_to_linear()
	var out := PackedByteArray()
	out.resize(fw * fh * 4)
	var has_b := bd.size() > 0 and bool(md.get("paint", false))
	for y in fh:
		for x in fw:
			var i := (y * fw + x) * 4
			var al := ad[i + 3]
			if al == 0:
				continue
			var r := s2l[ad[i]]
			var g := s2l[ad[i + 1]]
			var bl := s2l[ad[i + 2]]
			if has_b:
				var br := s2l[bd[i]]
				var bg := s2l[bd[i + 1]]
				if br > 0.0 or bg > 0.0:
					var pr := c1.r * br + c2.r * bg
					var pg := c1.g * br + c2.g * bg
					var pb := c1.b * br + c2.b * bg
					if lw > 0:
						var u := clampi(int((lx + (x + 0.5) / fw * lsx) * lw), 0, lw - 1)
						var v := clampi(int((ly + (y + 0.5) / fh * lsy) * lh), 0, lh - 1)
						var j := (v * lw + u) * 4
						var m := br + bg
						pr = s2l[ld[j]] * m
						pg = s2l[ld[j + 1]] * m
						pb = s2l[ld[j + 2]] * m
					r += pr * 0.68
					g += pg * 0.96 * 0.68
					bl += pb * 0.9 * 0.68
			# la imagen va premultiplicada por su alfa: se deshace para guardarla normal
			var ka := gain * 255.0 / al
			# se guarda girada media vuelta (el morro de las imágenes de carrera mira a la izquierda)
			var o := ((fh - 1 - y) * fw + (fw - 1 - x)) * 4
			out[o] = l2s[mini(1024, int(r * ka * 1024.0))]
			out[o + 1] = l2s[mini(1024, int(g * ka * 1024.0))]
			out[o + 2] = l2s[mini(1024, int(bl * ka * 1024.0))]
			# la sombra suave llega al borde del cuadro: se apaga cerca de él para que no se vea el corte
			var dd := mini(mini(x, fw - 1 - x), mini(y, fh - 1 - y))
			out[o + 3] = al if (al >= 153 or dd >= 40) else int(al * dd / 40.0)
	return Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, out)


## la misma imagen de coche que usa la web en sus menús (primer cuadro de cars/<cls>-<id>.webp, cenital con su
## sombra, morro a la derecha), copiada a assets/ui/coches_web. null si no existe
static func car_web_tex(cls_id: String, team_index: int) -> Texture2D:
	return _load_tex(UI + "coches_web/%s-%d.png" % [cls_id, team_index])
