class_name Helmet
extends RefCounted
## Casco en 3D, igual que la web (shadeHelm, bake3, helmTop): el dibujo del casco se pinta en una imagen, se
## proyecta sobre dos mapas renderizados del modelo (luz y posición de cada punto), se tiñe la visera y se
## aplica la luz. Todo en CPU, así sirve también sin ventana.
##
## La web lee casco/luz3.png + pos3.png (480×480, de lado) y luzT.png + posT.png (192×192, desde arriba).
## Aquí esos mapas ya vienen cocinados en tablas (assets/ui/casco/*.res): para cada píxel, su zona (tornillo,
## bisagra, visera, goma o pintura) y los coeficientes de luz, que no dependen del dibujo. Las tablas se
## generan con Helmet.make_tables() a partir de los mismos datos que usa la web.

const DIR := "res://assets/ui/casco/"
const HMS := 480      # lado de los mapas de lado
const HTS := 192      # lado de los mapas cenitales
# contorno de la visera y tornillos, vistos de lado (z hacia delante, y hacia arriba)
const HVP := [[0.90, 0.35], [0.171, 0.32], [0.06, 0.39], [-0.06, 0.43], [-0.17, 0.41], [-0.21, 0.33], [-0.15, 0.21], [-0.08, 0.09], [-0.05, 0], [-0.10, -0.12], [-0.07, -0.19], [0, -0.195], [0.09, -0.17], [0.90, -0.355]]
const HSC := [[0.03, 0.28, 0.035], [-0.048, 0.233, 0.028], [-0.126, 0.342, 0.05], [0.068, -0.048, 0.035], [-0.205, -0.11, 0.035]]

static var _S2L := PackedFloat32Array()
static var _L2S := PackedByteArray()
static var _tab: Dictionary = {}       # 'lado' / 'top' → {z: zonas y alfa, f: coeficientes}


## tablas de color: sRGB→lineal, y lineal→sRGB con un hombro suave para que los brillos no se quemen
static func _luts() -> void:
	if _S2L.size() > 0:
		return
	_S2L.resize(256)
	for i in 256:
		var c := i / 255.0
		_S2L[i] = c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)
	_L2S.resize(2048)
	for i in 2048:
		var x := i / 1400.0
		if x > 0.78:
			x = 0.78 + 0.22 * (1.0 - exp(-(x - 0.78) / 0.22))
		_L2S[i] = clampi(int(floorf(255.0 * (x * 12.92 if x <= 0.0031308 else 1.055 * pow(x, 1.0 / 2.4) - 0.055) + 0.5)), 0, 255)


static func _tables(k: String) -> Dictionary:
	if _tab.has(k):
		return _tab[k]
	var o := {}
	var pz := DIR + k + "_z.res"
	var pf := DIR + k + "_f.res"
	if ResourceLoader.exists(pz) and ResourceLoader.exists(pf):
		var iz := load(pz) as Image
		var jf := load(pf) as Image
		if iz != null and jf != null:
			o = {"z": iz.get_data(), "f": jf.get_data().to_float32_array(), "n": iz.get_width()}
	_tab[k] = o
	return o


## ¿están los mapas del casco 3D? (si no, usa Svg.helmetSvg)
static func ok() -> bool:
	return not _tables("lado").is_empty()


static func _vis(z: float, y: float) -> bool:
	var r := false
	var j := HVP.size() - 1
	for i in HVP.size():
		var a: Array = HVP[i]
		var b: Array = HVP[j]
		if (a[1] > y) != (b[1] > y) and z < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]:
			r = not r
		j = i
	return r


static func _scr(z: float, y: float) -> bool:
	for s in HSC:
		if (z - s[0]) * (z - s[0]) + (y - s[1]) * (y - s[1]) < s[2] * s[2]:
			return true
	return false


## la posición viene en 8 bits y deja escalones; se suaviza (media 5×5 dentro de la silueta). Port de posSmooth:
## Q son los bytes RGBA del mapa de posición; devuelve N*N*3 valores (solo se rellenan los canales 1 y 2)
static func posSmooth(Q: PackedByteArray, N: int) -> PackedFloat32Array:
	var A := PackedFloat32Array()
	A.resize(N * N * 3)
	for ch in [1, 2]:
		var t := PackedFloat32Array(); t.resize(N * N)
		var u := PackedFloat32Array(); u.resize(N * N)
		var w := PackedFloat32Array(); w.resize(N * N)
		var w2 := PackedFloat32Array(); w2.resize(N * N)
		for i in N * N:
			var a := 1.0 if Q[i * 4 + 3] > 200 else 0.0
			t[i] = Q[i * 4 + ch] * a
			w[i] = a
		for y in N:
			for x in N:
				var s := 0.0
				var c := 0.0
				for d in range(-2, 3):
					var xx := x + d
					if xx < 0 or xx >= N:
						continue
					s += t[y * N + xx]
					c += w[y * N + xx]
				u[y * N + x] = s
				w2[y * N + x] = c
		for y in N:
			for x in N:
				var s := 0.0
				var c := 0.0
				for d in range(-2, 3):
					var yy := y + d
					if yy < 0 or yy >= N:
						continue
					s += u[yy * N + x]
					c += w2[yy * N + x]
				var i := y * N + x
				A[i * 3 + ch] = s / c if c > 0.0 else float(Q[i * 4 + ch])
	return A


## cocina las tablas de un par de mapas (L: bytes RGBA del mapa de luz · PS: posición suavizada, N*N*3):
## devuelve [imagen RG8 (zona, alfa), imagen RGBAF (coeficientes)]. Es la parte de shadeHelm que no depende
## del dibujo. Zonas: 1 tornillo · 2 placa de la bisagra · 3 visera · 4 goma del borde · 5 pintura
static func make_tables(L: PackedByteArray, PS: PackedFloat32Array, N: int) -> Array:
	var zb := PackedByteArray()
	zb.resize(N * N * 2)
	var fb := PackedFloat32Array()
	fb.resize(N * N * 4)
	for p in N * N:
		var i := p * 4
		var al := L[i + 3]
		if al == 0:
			continue
		var dl := L[i] / 255.0
		var dif := dl * dl * 1.6
		var rl := L[i + 1] / 255.0
		var rf := rl * rl * 2.2
		var ao := L[i + 2] / 255.0
		var y := PS[p * 3 + 1] / 255.0 * 1.871 - 0.936
		var z := PS[p * 3 + 2] / 255.0 * 1.899 - 0.95
		var yl := y * 0.9664 + z * 0.2571
		var zl := z * 0.9664 - y * 0.2571
		var zone := 5
		var f0 := 0.0
		var f1 := 0.0
		var f2 := 0.0
		var f3 := 0.0
		if _scr(z, y):
			zone = 1
			f0 = 0.05 * dif + rf * 1.6 + 0.06 * ao
		elif z < 0.165 and _vis(z, y):
			zone = 2
			f0 = dif * 1.25 * pow(ao, 1.6)
			f1 = rf * 0.8
		elif _vis(z, y):
			zone = 3
			var gb := maxf(0.45, minf(1.0, (0.33 - y) / 0.18))
			f0 = (0.07 + 0.2 * dif) * gb
			f1 = rf * 1.7 + 0.015
			f2 = rf * 0.22
		elif yl < -0.555:
			zone = 4
			f0 = 0.022 * dif * ao + rf * 0.22
		else:
			f0 = dif * 1.3 * pow(ao, 1.6)
			f1 = rf * 0.85
			f2 = maxf(0.0, minf(254.99, (8 + (zl + 0.95) / 1.9 * 51) * 4 - 0.5))
			f3 = maxf(0.0, minf(214.99, (47 - (yl + 0.6) / 1.55 * 41) * 4 - 0.5))
		zb[p * 2] = zone
		zb[p * 2 + 1] = al
		fb[p * 4] = f0
		fb[p * 4 + 1] = f1
		fb[p * 4 + 2] = f2
		fb[p * 4 + 3] = f3
	return [Image.create_from_data(N, N, false, Image.FORMAT_RG8, zb), Image.create_from_data(N, N, false, Image.FORMAT_RGBAF, fb.to_byte_array())]


static func _hx(c: String) -> Array:
	return [_S2L[c.substr(1, 2).hex_to_int()], _S2L[c.substr(3, 2).hex_to_int()], _S2L[c.substr(5, 2).hex_to_int()]]


## dibujo del casco en una imagen de 256×216 (el lienzo de 64×54 de la web a escala 4), con los patrocinadores
static func pattern(h: Dictionary) -> Image:
	var sp: Array = h.get("sp", []) if h.get("sp") else []
	var s: String = '<svg width="64" height="54" viewBox="0 0 64 54"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="64" y2="54"><stop offset=".15" stop-color="' + h.a + '"/><stop offset=".85" stop-color="' + h.b + '"/></linearGradient></defs><rect width="64" height="54" fill="' + h.a + '"/>'
	for q in Svg.helmPat(h):
		s += '<rect width="64" height="54" fill="url(#g)"/>' if q[0] == 'GRAD' else ('<path d="' + q[0] + '" fill="' + q[1] + '"/>')
	var T := [[27, 21, 5, '#fff', '#11141a', 21], [33, 41, 4.6, '#111', '#f3f4f6', 19], [50, 43.5, 3.8, '#fff', '#11141a', 15]]
	for i in 3:
		if i < sp.size() and sp[i] != null and str(sp[i]) != "":
			var t: Array = T[i]
			var x: float = t[0]
			var y: float = t[1]
			var z: float = t[2]
			var w: float = t[5]
			s += '<rect x="' + Svg.n(x - w / 2) + '" y="' + Svg.n(y - z * 0.9) + '" width="' + Svg.n(w) + '" height="' + Svg.n(z * 1.25) + '" fill="' + t[4] + '"/>'
			s += '<path d="' + Svg.text_path(str(sp[i]).to_upper(), Svg.FD, 800, z, x, y, "middle", false, 0.0, 0.0, w - 2) + '" fill="' + t[3] + '"/>'
	s += '</svg>'
	var im := Image.new()
	im.load_svg_from_string(s, 4.0)
	if im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	return im


## pinta el casco sobre unas tablas ('lado' o 'top') con paso st (shadeHelm de la web). Imagen de (N/st)²
static func shadeHelm(h: Dictionary, k := "lado", st := 1) -> Image:
	_luts()
	var tb := _tables(k)
	if tb.is_empty():
		return null
	var N: int = tb.n
	var Z: PackedByteArray = tb.z
	var F: PackedFloat32Array = tb.f
	var P := pattern(h).get_data()
	var S := _S2L
	var O := _L2S
	var V: Array = Svg.HVIS[int(h.get("v", 0))]
	var vt := _hx(V[1])
	var vh := _hx(V[2])
	var dc := _hx(h.c if h.get("c") else "#f3f4f6")
	var vt0: float = vt[0]; var vt1: float = vt[1]; var vt2: float = vt[2]
	var vh0: float = vh[0]; var vh1: float = vh[1]; var vh2: float = vh[2]
	var dc0: float = dc[0]; var dc1: float = dc[1]; var dc2: float = dc[2]
	var W := N / st
	var D := PackedByteArray()
	D.resize(W * W * 4)
	var r := 0.0
	var g := 0.0
	var b := 0.0
	for row in W:
		var src := row * st * N
		var j := row * W * 4
		for col in W:
			var p := src + col * st
			var zone := Z[p * 2]
			if zone != 0:
				var q := p * 4
				var f0 := F[q]
				if zone == 5:
					var fu := F[q + 2]
					var fv := F[q + 3]
					var u0 := int(fu)
					var v0 := int(fv)
					var a := fu - u0
					var bb := fv - v0
					var q00 := (v0 * 256 + u0) * 4
					var w00 := (1.0 - a) * (1.0 - bb)
					var w01 := a * (1.0 - bb)
					var w10 := (1.0 - a) * bb
					var w11 := a * bb
					var c := F[q + 1]
					r = (S[P[q00]] * w00 + S[P[q00 + 4]] * w01 + S[P[q00 + 1024]] * w10 + S[P[q00 + 1028]] * w11) * f0 + c
					g = (S[P[q00 + 1]] * w00 + S[P[q00 + 5]] * w01 + S[P[q00 + 1025]] * w10 + S[P[q00 + 1029]] * w11) * f0 + c
					b = (S[P[q00 + 2]] * w00 + S[P[q00 + 6]] * w01 + S[P[q00 + 1026]] * w10 + S[P[q00 + 1030]] * w11) * f0 + c
				elif zone == 3:
					var m := F[q + 1]
					var w := F[q + 2]
					r = vt0 * f0 + vh0 * m + w
					g = vt1 * f0 + vh1 * m + w
					b = vt2 * f0 + vh2 * m + w
				elif zone == 2:
					var c2 := F[q + 1]
					r = dc0 * f0 + c2
					g = dc1 * f0 + c2
					b = dc2 * f0 + c2
				elif zone == 1:
					r = f0
					g = f0
					b = f0 * 1.03
				else:
					r = f0
					g = f0
					b = f0 * 1.08
				D[j] = O[mini(2047, int(r * 1400.0))]
				D[j + 1] = O[mini(2047, int(g * 1400.0))]
				D[j + 2] = O[mini(2047, int(b * 1400.0))]
				D[j + 3] = Z[p * 2 + 1]
			j += 4
	return Image.create_from_data(W, W, false, Image.FORMAT_RGBA8, D)


## casco 3D de lado recortado como en la web (bake3): imagen de (400/st)×(336/st). null si faltan los mapas
static func bake3(h: Dictionary, st := 1) -> Image:
	var oc := shadeHelm(h, "lado", st)
	if oc == null:
		return null
	var f := HMS / 360.0
	# recorte de la web: (18f, 40f, 324f, 272f)/st, reducido con suavizado a 400×336 /st
	var x0 := int(roundf(18 * f / st))
	var y0 := int(roundf(40 * f / st))
	var cw := int(roundf(324 * f / st))
	var chh := int(roundf(272 * f / st))
	oc.fix_alpha_edges()
	var cc := oc.get_region(Rect2i(x0, y0, cw, chh))
	cc.resize(400 / st, 336 / st, Image.INTERPOLATE_LANCZOS)
	return cc


## casco visto desde arriba para el coche en carrera (helmTop): 192×192
static func helmTop(h: Dictionary) -> Image:
	var im := shadeHelm(h, "top", 1)
	if im == null:
		im = Image.create_empty(HTS, HTS, false, Image.FORMAT_RGBA8)
	return im
