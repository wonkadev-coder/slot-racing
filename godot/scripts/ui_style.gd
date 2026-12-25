class_name UiStyle
extends StyleBox
## Caja de estilo del kit de interfaz: hace lo que el CSS de la web y StyleBoxFlat no sabe hacer.
## Fondos por capas (degradados lineales con ángulo CSS, radiales, rayado, cuadrícula), esquinas redondas o
## cortadas en chaflán (clip-path de .btn), borde, franja lateral de color, sombras interiores de un lado
## (inset 0 1px 0 …), sombra exterior difusa y halo. Se usa como cualquier StyleBox (panel de PanelContainer).
## Todas las medidas van ya en píxeles de Godot (Ui las multiplica por Ui.S).

## capas de fondo, de abajo arriba. Cada una es un diccionario:
##  {t="solid", c=Color}
##  {t="lin", a=grados CSS, stops=[[0.0, Color], [1.0, Color]]}
##  {t="rad", cx, cy, rx, ry (fracciones de la caja), stops=[[0.0, Color], …]}
##  {t="hatch", step, w, c}   rayas en diagonal (repeating-linear-gradient a 135°)
##  {t="grid", step, c}       cuadrícula de líneas finas (fondo .hero)
##  {t="bar", h, stops=[[x0, x1, Color], …]}  barra horizontal arriba (línea roja de .scr)
var layers: Array = []
## radios de las esquinas: arriba-izq, arriba-der, abajo-der, abajo-izq
var radius: Array = [0.0, 0.0, 0.0, 0.0]
## chaflanes de las esquinas (mismo orden); si hay chaflán no hay radio
var cut: Array = [0.0, 0.0, 0.0, 0.0]
var border_w := 0.0
var border_c := Color(0, 0, 0, 0)
## franjas pegadas a un lado por dentro: [[dx, dy, Color], …] (inset dx dy 0 color del CSS)
var edges: Array = []
## borde lateral de color que sigue la forma: ["l"|"t"|"r"|"b", ancho, Color]
var accent: Array = []
## sombra exterior difusa: [dx, dy, desenfoque, Color]; halo: igual
var shadows: Array = []
## inclinación horizontal de la caja (tangente del ángulo; skewX(-8deg) → 0.14)
var skew_x := 0.0
## aro exterior fino (box-shadow 0 0 0 Npx color): [ancho, Color]
var ring: Array = []

static var _tex: Dictionary = {}
static var _sb: Dictionary = {}


func set_radius(r: float) -> UiStyle:
	radius = [r, r, r, r]
	return self


func pad(l: float, t: float, r: float = -1.0, b: float = -1.0) -> UiStyle:
	content_margin_left = l
	content_margin_top = t
	content_margin_right = l if r < 0 else r
	content_margin_bottom = t if b < 0 else b
	return self


## contorno de la caja (polígono convexo, sentido horario)
func outline(rect: Rect2, inset := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	var x0 := rect.position.x + inset
	var y0 := rect.position.y + inset
	var x1 := rect.end.x - inset
	var y1 := rect.end.y - inset
	var lim := minf(x1 - x0, y1 - y0) * 0.5
	var cs := [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
	var dx := [1.0, -1.0, -1.0, 1.0]
	var dy := [1.0, 1.0, -1.0, -1.0]
	for i in 4:
		var c: Vector2 = cs[i]
		var k: float = minf(float(cut[i]), lim)
		var r: float = minf(maxf(float(radius[i]) - inset, 0.0), lim)
		if k > 0.0:
			# chaflán: dos puntos
			if i == 0 or i == 2:
				p.append(c + Vector2(0, dy[i] * k))
				p.append(c + Vector2(dx[i] * k, 0))
			else:
				p.append(c + Vector2(dx[i] * k, 0))
				p.append(c + Vector2(0, dy[i] * k))
		elif r > 0.5:
			var n := clampi(int(r / 1.5), 4, 14)
			var o := c + Vector2(dx[i] * r, dy[i] * r)
			var a0 := PI + i * PI * 0.5
			for j in n + 1:
				var a := a0 + PI * 0.5 * j / n
				p.append(o + Vector2(cos(a), sin(a)) * r)
		else:
			p.append(c)
	if skew_x != 0.0:
		var cy := (y0 + y1) * 0.5
		for i in p.size():
			p[i] = Vector2(p[i].x + (cy - p[i].y) * skew_x, p[i].y)
	return p


static func _fan(n: int) -> PackedInt32Array:
	var ix := PackedInt32Array()
	for i in range(1, n - 1):
		ix.append(0)
		ix.append(i)
		ix.append(i + 1)
	return ix


## color de un degradado en t (0..1). Las paradas transparentes toman el tono de la vecina (como el CSS)
static func _grad(stops: Array, t: float) -> Color:
	var n := stops.size()
	if t <= float(stops[0][0]):
		return _fix(stops, 0)
	for i in range(1, n):
		var b: float = stops[i][0]
		if t <= b:
			var a: float = stops[i - 1][0]
			var f := 0.0 if b - a < 0.00001 else (t - a) / (b - a)
			var ca := _fix(stops, i - 1)
			var cb := _fix(stops, i)
			# mezcla premultiplicada
			var al := lerpf(ca.a, cb.a, f)
			if al < 0.0001:
				return Color(ca.r, ca.g, ca.b, 0)
			return Color(lerpf(ca.r * ca.a, cb.r * cb.a, f) / al, lerpf(ca.g * ca.a, cb.g * cb.a, f) / al, lerpf(ca.b * ca.a, cb.b * cb.a, f) / al, al)
	return _fix(stops, n - 1)


static func _fix(stops: Array, i: int) -> Color:
	var c: Color = stops[i][1]
	if c.a > 0.0:
		return c
	var j := i + 1 if i + 1 < stops.size() and (stops[i + 1][1] as Color).a > 0.0 else i - 1
	if j >= 0 and j < stops.size():
		var o: Color = stops[j][1]
		return Color(o.r, o.g, o.b, 0)
	return c


static func _lin_tex(stops: Array) -> Texture2D:
	var key := "L" + str(stops)
	if _tex.has(key):
		return _tex[key]
	var im := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for x in 256:
		im.set_pixel(x, 0, _grad(stops, x / 255.0))
	var t := ImageTexture.create_from_image(im)
	_tex[key] = t
	return t


static func _rad_tex(stops: Array) -> Texture2D:
	var key := "R" + str(stops)
	if _tex.has(key):
		return _tex[key]
	var n := 96
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var h := (n - 1) * 0.5
	for y in n:
		for x in n:
			im.set_pixel(x, y, _grad(stops, minf(1.0, Vector2(x - h, y - h).length() / h)))
	var t := ImageTexture.create_from_image(im)
	_tex[key] = t
	return t


static func _shadow_box(blur: float, c: Color, r: Array) -> StyleBoxFlat:
	var key := "%s|%s|%s" % [blur, c, r]
	if _sb.has(key):
		return _sb[key]
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.shadow_color = c
	s.shadow_size = int(ceil(blur))
	s.corner_radius_top_left = int(r[0])
	s.corner_radius_top_right = int(r[1])
	s.corner_radius_bottom_right = int(r[2])
	s.corner_radius_bottom_left = int(r[3])
	_sb[key] = s
	return s


func _draw(ci: RID, rect: Rect2) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var white := PackedColorArray([Color.WHITE])
	# sombras exteriores
	for sh: Array in shadows:
		var sb := _shadow_box(float(sh[2]) * 0.6, sh[3], radius)
		var rr := Rect2(rect.position + Vector2(sh[0], sh[1]), rect.size)
		sb.draw(ci, rr)
	if not ring.is_empty():
		var rw: float = ring[0]
		var po := outline(rect, -rw * 0.5)
		po.append(po[0])
		RenderingServer.canvas_item_add_polyline(ci, po, PackedColorArray([ring[1]]), rw, true)
	var pts := outline(rect)
	var ix := _fan(pts.size())
	var w := rect.size.x
	var h := rect.size.y
	var cen := rect.position + rect.size * 0.5
	var first := Color(0, 0, 0, 0)
	var ecol := PackedColorArray()
	for L: Dictionary in layers:
		match L.t:
			"solid":
				RenderingServer.canvas_item_add_triangle_array(ci, ix, pts, PackedColorArray([L.c]))
				if first.a == 0.0:
					first = L.c
					ecol = PackedColorArray([first])
			"lin":
				var a := deg_to_rad(float(L.a))
				var d := Vector2(sin(a), -cos(a))
				var len := absf(w * d.x) + absf(h * d.y)
				var uv := PackedVector2Array()
				for p in pts:
					uv.append(Vector2((p - cen).dot(d) / len + 0.5, 0.5))
				RenderingServer.canvas_item_add_triangle_array(ci, ix, pts, white, uv, PackedInt32Array(), PackedFloat32Array(), _lin_tex(L.stops).get_rid())
				if first.a == 0.0:
					first = _grad(L.stops, 0.5)
					var ins := outline(rect, 0.5)
					for p in ins:
						ecol.append(_grad(L.stops, (p - cen).dot(d) / len + 0.5))
					ecol.append(ecol[0])
			"rad":
				var c := rect.position + Vector2(w * float(L.cx), h * float(L.cy))
				var rx := maxf(1.0, w * float(L.rx))
				var ry := maxf(1.0, h * float(L.ry))
				var uv2 := PackedVector2Array()
				for p in pts:
					uv2.append(Vector2((p.x - c.x) / (2.0 * rx) + 0.5, (p.y - c.y) / (2.0 * ry) + 0.5))
				RenderingServer.canvas_item_add_triangle_array(ci, ix, pts, white, uv2, PackedInt32Array(), PackedFloat32Array(), _rad_tex(L.stops).get_rid())
			"hatch":
				var st: float = float(L.step) * 1.41421356
				var k := st
				while k < w + h:
					var p0 := rect.position + Vector2(maxf(0.0, k - h), minf(k, h))
					var p1 := rect.position + Vector2(minf(k, w), maxf(0.0, k - w))
					RenderingServer.canvas_item_add_line(ci, p0, p1, L.c, float(L.w), true)
					k += st
			"grid":
				var g: float = L.step
				var x := g
				while x < w:
					RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position.x + floorf(x), rect.position.y, 1.0, h), L.c)
					x += g
				var y := g
				while y < h:
					RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position.x, rect.position.y + floorf(y), w, 1.0), L.c)
					y += g
			"bar":
				for sgm: Array in L.stops:
					RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position.x + w * float(sgm[0]), rect.position.y, w * (float(sgm[1]) - float(sgm[0])), float(L.h)), sgm[2])
	# franjas interiores de un lado
	var n := pts.size()
	var chamfer := false
	for i in 4:
		if float(cut[i]) > 0.0:
			chamfer = true
	for e: Array in edges:
		var sft := Vector2(e[0], e[1])
		if chamfer:
			# con chaflanes (clip-path) la franja es recta y el chaflán la corta
			var cp := PackedVector2Array()
			for p in pts:
				if sft.x > 0.0:
					cp.append(Vector2(minf(p.x, rect.position.x + sft.x), p.y))
				elif sft.x < 0.0:
					cp.append(Vector2(maxf(p.x, rect.end.x + sft.x), p.y))
				elif sft.y > 0.0:
					cp.append(Vector2(p.x, minf(p.y, rect.position.y + sft.y)))
				else:
					cp.append(Vector2(p.x, maxf(p.y, rect.end.y + sft.y)))
			RenderingServer.canvas_item_add_triangle_array(ci, ix, cp, PackedColorArray([e[2]]))
			continue
		var qp := PackedVector2Array()
		var qi := PackedInt32Array()
		for i in n:
			var a2 := pts[i]
			var b2 := pts[(i + 1) % n]
			var nrm := Vector2(b2.y - a2.y, a2.x - b2.x)   # normal hacia fuera (horario, y hacia abajo)
			if nrm.dot(sft) >= -0.0001:
				continue
			var base := qp.size()
			qp.append(a2)
			qp.append(b2)
			qp.append(b2 + sft)
			qp.append(a2 + sft)
			qi.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
		if qi.size() > 0:
			RenderingServer.canvas_item_add_triangle_array(ci, qi, qp, PackedColorArray([e[2]]))
	# borde lateral de color: el contorno recortado a una banda
	if not accent.is_empty():
		var aw: float = accent[1]
		var ap := PackedVector2Array()
		for p in pts:
			match accent[0]:
				"l": ap.append(Vector2(minf(p.x, rect.position.x + aw), p.y))
				"r": ap.append(Vector2(maxf(p.x, rect.end.x - aw), p.y))
				"t": ap.append(Vector2(p.x, minf(p.y, rect.position.y + aw)))
				_: ap.append(Vector2(p.x, maxf(p.y, rect.end.y - aw)))
		RenderingServer.canvas_item_add_triangle_array(ci, ix, ap, PackedColorArray([accent[2]]))
	# borde (o un filo del color del fondo para suavizar el diente de sierra de las esquinas)
	var curved := false
	for i in 4:
		if float(radius[i]) > 0.5 or float(cut[i]) > 0.0:
			curved = true
	if border_w > 0.0 and border_c.a > 0.0:
		var bp := outline(rect, border_w * 0.5)
		bp.append(bp[0])
		bp.append(bp[1])
		RenderingServer.canvas_item_add_polyline(ci, bp, PackedColorArray([border_c]), border_w, true)
	elif curved and first.a > 0.9 and accent.is_empty() and edges.is_empty():
		var bp2 := outline(rect, 0.5)
		bp2.append(bp2[0])
		RenderingServer.canvas_item_add_polyline(ci, bp2, ecol if ecol.size() == bp2.size() else PackedColorArray([first]), 1.0, true)
