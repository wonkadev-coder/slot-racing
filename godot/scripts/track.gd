class_name Track
extends Node3D
## Circuito: línea central, carriles y toda la geometría 3D (asfalto, pianos, grava, muros, césped, árboles y gradas).
## El trazado sale de los mismos puntos que la versión web (data/tracks.json) y se procesa igual:
## Catmull-Rom centrípeta, remuestreo cada 2 unidades y suavizado. Después se pasa a metros con U.

const U := 0.15                     # metros por unidad del juego web (un coche de 36 u mide 5,4 m)
const KERB_W := 1.1
const WALL_GAP := 11.0              # distancia del borde de la pista al muro, en metros
const PIT_LANE := 13.0               # ancho del carril de boxes, en metros
const KERB_K := 1.0 / 55.0          # curvatura a partir de la cual hay pianos (radio menor de 55 m)

var info: Dictionary
var n := 0
var length := 0.0                   # longitud de la línea central, en metros
var ds := 0.0                       # separación entre puntos
var len_u := 0.0                    # longitud en unidades web
var cum_u := PackedFloat64Array()   # distancia recorrida hasta cada punto (n + 1 valores), en unidades web
var k_u := PackedFloat64Array()     # curvatura en 1/u, idéntica a la de la web
var _lut := PackedInt32Array()
const LUT_Q := 0.25
var cx := PackedFloat32Array()
var cy := PackedFloat32Array()
var nx := PackedFloat32Array()
var ny := PackedFloat32Array()
var ang := PackedFloat32Array()
var k := PackedFloat32Array()       # curvatura (1/m), positiva si gira hacia +normal
var nl := 3
var lat := PackedFloat32Array()     # desplazamiento lateral de cada carril, en metros
var half_w := 0.0
var zone := PackedByteArray()       # rectas donde se puede cambiar de carril
var bounds := Rect2()
var asphalt_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var tree_count := 1400
var relief := 1.0                   # 0 = terreno llano
var run_mat: ShaderMaterial
var gantry_lights: Array[StandardMaterial3D] = []
var height_tex: ImageTexture        # alturas del terreno (para los efectos de cámara)
var height_rect := Rect2()
var _hn: FastNoiseLite
var _hn2: FastNoiseLite


func build(t: Dictionary) -> void:
	build_line(t)
	_meshes()


## solo el trazado (para el mapa del menú y los cálculos), sin geometría 3D
func build_line(t: Dictionary) -> void:
	info = t
	nl = int(t.get("nl", 3))
	var lat_u: Array = [-9.5, 9.5] if nl == 2 else ([-19.0, 0.0, 19.0] if nl == 3 else [-28.5, -9.5, 9.5, 28.5])
	lat = PackedFloat32Array()
	for v in lat_u:
		lat.append(v * U)
	half_w = (56.0 if nl == 2 else (74.0 if nl == 3 else 92.0)) * U * 0.5
	_centerline(t)
	_curvature()
	_zones()
	_hn = FastNoiseLite.new()
	_hn.seed = hash(t.get("name", "")) & 0xffff
	_hn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_hn.frequency = 0.0016
	_hn.fractal_octaves = 1
	_hn2 = FastNoiseLite.new()
	_hn2.seed = _hn.seed + 9
	_hn2.frequency = 0.0022
	_hn2.fractal_octaves = 3


## altura del terreno en cualquier punto: ondulación suave (la pista sube y baja con ella), llano en la recta de meta
## para la tribuna y los boxes, y colinas a lo lejos, fuera del circuito
func height(x: float, z: float) -> float:
	if _hn == null or relief <= 0.0:
		return 0.0
	var d0 := Vector2(x - cx[0], z - cy[0]).length()
	var base := _hn.get_noise_2d(x, z) * 9.0 * smoothstep(120.0, 420.0, d0)
	var ox := maxf(maxf(bounds.position.x - x, x - bounds.end.x), 0.0)
	var oz := maxf(maxf(bounds.position.y - z, z - bounds.end.y), 0.0)
	var far := smoothstep(150.0, 800.0, Vector2(ox, oz).length())
	return (base + far * (30.0 + 55.0 * (_hn2.get_noise_2d(x, z) * 0.5 + 0.5))) * relief


func normal_at(x: float, z: float) -> Vector3:
	var e := 2.0
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()


# ---------- trazado ----------
func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var d := func(a: Vector2, b: Vector2) -> float:
		var q := sqrt(a.distance_to(b))
		return q if q > 0.0 else 1e-4
	var t0 := 0.0
	var t1: float = d.call(p0, p1)
	var t2: float = t1 + d.call(p1, p2)
	var t3: float = t2 + d.call(p2, p3)
	var u := t1 + (t2 - t1) * t
	var a1 := ((t1 - u) * p0 + (u - t0) * p1) / (t1 - t0)
	var a2 := ((t2 - u) * p1 + (u - t1) * p2) / (t2 - t1)
	var a3 := ((t3 - u) * p2 + (u - t2) * p3) / (t3 - t2)
	var b1 := ((t2 - u) * a1 + (u - t0) * a2) / (t2 - t0)
	var b2 := ((t3 - u) * a2 + (u - t1) * a3) / (t3 - t1)
	return ((t2 - u) * b1 + (u - t1) * b2) / (t2 - t1)


func _centerline(t: Dictionary) -> void:
	# Todo en doble precisión y con las mismas cuentas que la web (buildTrack + makeLane): así la curvatura y la distancia
	# recorrida de cada punto salen idénticas y las vueltas duran lo mismo. Las copias de 32 bits son para dibujar.
	var raw: Array = t.pts
	var sc := float(t.sc)
	var N := raw.size()
	var dx := PackedFloat64Array()
	var dy := PackedFloat64Array()
	for i in N:
		var p0: Array = raw[(i - 1 + N) % N]
		var p1: Array = raw[i]
		var p2: Array = raw[(i + 1) % N]
		var p3: Array = raw[(i + 2) % N]
		for j in 120:
			var q := _crd(p0, p1, p2, p3, j / 120.0)
			dx.append(q[0] * sc)
			dy.append(q[1] * sc)
	var m := dx.size()
	var cum := PackedFloat64Array()
	cum.resize(m + 1)
	cum[0] = 0.0
	for i in range(1, m + 1):
		cum[i] = cum[i - 1] + sqrt((dx[i % m] - dx[i - 1]) ** 2 + (dy[i % m] - dy[i - 1]) ** 2)
	var total := cum[m]
	n = int(floor(total / 2.0))
	var X := PackedFloat64Array()
	var Y := PackedFloat64Array()
	X.resize(n)
	Y.resize(n)
	var j := 0
	for i in n:
		var s := i * total / n
		while cum[j + 1] < s:
			j += 1
		var f := (s - cum[j]) / (cum[j + 1] - cum[j])
		var j2 := (j + 1) % m
		X[i] = dx[j] + (dx[j2] - dx[j]) * f
		Y[i] = dy[j] + (dy[j2] - dy[j]) * f
	# suavizado: media de 17 puntos, tantas pasadas como diga el circuito
	for it in int(t.sm):
		X = _box64(X, 8)
		Y = _box64(Y, 8)
	# normales, distancia recorrida, rumbo y curvatura (con la separación real entre puntos, que no es del todo uniforme)
	var NX := PackedFloat64Array()
	var NY := PackedFloat64Array()
	NX.resize(n)
	NY.resize(n)
	for i in n:
		var ex := X[(i + 1) % n] - X[(i - 1 + n) % n]
		var ey := Y[(i + 1) % n] - Y[(i - 1 + n) % n]
		var l := sqrt(ex * ex + ey * ey)
		NX[i] = -ey / l
		NY[i] = ex / l
	cum_u.resize(n + 1)
	cum_u[0] = 0.0
	var A := PackedFloat64Array()
	A.resize(n)
	for i in n:
		var i2 := (i + 1) % n
		cum_u[i + 1] = cum_u[i] + sqrt((X[i2] - X[i]) ** 2 + (Y[i2] - Y[i]) ** 2)
		A[i] = atan2(Y[i2] - Y[i], X[i2] - X[i])
	len_u = cum_u[n]
	k_u.resize(n)
	for i in n:
		var ip := (i - 1 + n) % n
		var dsl := (cum_u[i + 1] - cum_u[i] + (cum_u[ip + 1] - cum_u[ip])) / 2.0
		k_u[i] = wrapf(A[i] - A[ip], -PI, PI) / dsl
	for p in 3:
		k_u = _box64(k_u, 4)
	# tabla para pasar de distancia a índice sin buscar: un casillero cada 0,25 u
	var cells := int(ceil(len_u / LUT_Q)) + 1
	_lut.resize(cells)
	var li := 0
	for c in cells:
		var sq := c * LUT_Q
		while li < n - 1 and cum_u[li + 1] <= sq:
			li += 1
		_lut[c] = li
	# copias para dibujar: en metros, con el circuito centrado en el origen
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for i in n:
		mn = Vector2(min(mn.x, X[i]), min(mn.y, Y[i]))
		mx = Vector2(max(mx.x, X[i]), max(mx.y, Y[i]))
	var c := (mn + mx) * 0.5
	cx.resize(n)
	cy.resize(n)
	nx.resize(n)
	ny.resize(n)
	ang.resize(n)
	k.resize(n)
	for i in n:
		cx[i] = (X[i] - c.x) * U
		cy[i] = (Y[i] - c.y) * U
		nx[i] = NX[i]
		ny[i] = NY[i]
		ang[i] = A[i]
		k[i] = k_u[i] / U
	bounds = Rect2((mn - c) * U, (mx - mn) * U)
	length = len_u * U
	ds = length / n


func _crd(p0: Array, p1: Array, p2: Array, p3: Array, t: float) -> Array:
	var d := func(a: Array, b: Array) -> float:
		var q := sqrt(sqrt((float(b[0]) - float(a[0])) ** 2 + (float(b[1]) - float(a[1])) ** 2))
		return q if q > 0.0 else 1e-4
	var t1: float = d.call(p0, p1)
	var t2: float = t1 + d.call(p1, p2)
	var t3: float = t2 + d.call(p2, p3)
	var u := t1 + (t2 - t1) * t
	var L := func(P: Array, Q: Array, a: float, b: float) -> Array:
		return [((b - u) * float(P[0]) + (u - a) * float(Q[0])) / (b - a), ((b - u) * float(P[1]) + (u - a) * float(Q[1])) / (b - a)]
	var a1: Array = L.call(p0, p1, 0.0, t1)
	var a2: Array = L.call(p1, p2, t1, t2)
	var a3: Array = L.call(p2, p3, t2, t3)
	return L.call(L.call(a1, a2, 0.0, t2), L.call(a2, a3, t1, t3), t1, t2)


func _box64(a: PackedFloat64Array, w: int) -> PackedFloat64Array:
	var m := a.size()
	var out := PackedFloat64Array()
	out.resize(m)
	var inv := 1.0 / (2 * w + 1)
	for i in m:
		var acc := 0.0
		for d in range(-w, w + 1):
			acc += a[(i + d + m) % m]
		out[i] = acc * inv
	return out


## índice del punto de la línea central en la distancia s (en unidades web), como idxAt de la web
func idx_u(s: float) -> int:
	s = fposmod(s, len_u)
	var i := _lut[int(s / LUT_Q)]
	if i < n - 1 and cum_u[i + 1] <= s:
		i += 1
	return i


func _box(a: PackedFloat32Array, w: int) -> PackedFloat32Array:
	var m := a.size()
	var out := PackedFloat32Array()
	out.resize(m)
	var acc := 0.0
	for d in range(-w, w + 1):
		acc += a[(d + m) % m]
	var inv := 1.0 / (2 * w + 1)
	for i in m:
		out[i] = acc * inv
		acc += a[(i + w + 1) % m] - a[(i - w + m) % m]
	return out


func _curvature() -> void:
	pass    # la curvatura ya sale de _centerline (k_u, y k en 1/m)


func _zones() -> void:
	# rectas de más de 39 m (260 u): ahí se puede cambiar de carril
	zone.resize(n)
	zone.fill(0)
	var run := 0
	for i in 2 * n:
		var j := i % n
		if absf(k_u[j]) < 1.0 / 1500.0:
			run += 1
		else:
			if run * 2 >= 260:
				for q in range(1, mini(run, n) + 1):
					zone[(i - q + 2 * n) % n] = 1
			run = 0


# ---------- consultas ----------
func idx(s: float) -> int:
	return idx_u(s / U)


## índice con decimales (parte entera = punto, decimales = cuánto falta hasta el siguiente)
func fidx(s: float) -> float:
	var su := fposmod(s / U, len_u)
	var i := idx_u(su)
	return i + clampf((su - cum_u[i]) / (cum_u[i + 1] - cum_u[i]), 0.0, 0.999999)


func point(s: float, l: float) -> Vector3:
	var f := fidx(s)
	var i := int(f) % n
	var b := (i + 1) % n
	var t := f - floorf(f)
	var x := lerpf(cx[i], cx[b], t) + lerpf(nx[i], nx[b], t) * l
	var y := lerpf(cy[i], cy[b], t) + lerpf(ny[i], ny[b], t) * l
	return Vector3(x, height(x, y), y)


func heading(s: float) -> float:
	var f := fidx(s)
	var i := int(f) % n
	return lerp_angle(ang[i], ang[(i + 1) % n], f - floorf(f))


## curvatura que ve un coche desplazado l metros del centro
func k_at(s: float, l: float) -> float:
	var q := k[idx(s)]
	return q / maxf(0.2, 1.0 - q * l)


# ---------- geometría ----------
func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _noise_tex(freq: float, seed_v: int, size: int = 512) -> NoiseTexture2D:
	var fn := FastNoiseLite.new()
	fn.seed = seed_v
	fn.frequency = freq
	fn.fractal_octaves = 5
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = fn
	t.generate_mipmaps = true
	return t


## franja a lo largo del circuito entre dos desplazamientos laterales (arrays de n valores); mask decide qué tramos se dibujan.
## UV.x = distancia recorrida (m), UV.y = desplazamiento lateral (m)
func _ribbon(la: PackedFloat32Array, lb: PackedFloat32Array, ya: float, yb: float, mat: Material, mask := PackedByteArray()) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	var ids := PackedInt32Array()
	var prev_ok := false
	for i in n + 1:
		var j := i % n
		var ok := mask.is_empty() or mask[j] == 1
		if ok:
			var base := verts.size()
			for side in 2:
				var l := la[j] if side == 0 else lb[j]
				var vx := cx[j] + nx[j] * l
				var vz := cy[j] + ny[j] * l
				verts.append(Vector3(vx, (ya if side == 0 else yb) + height(vx, vz), vz))
				uvs.append(Vector2(i * ds, l))
				norms.append(Vector3.UP)
			if prev_ok:
				var a := base - 2
				# las dos orientaciones según el lado, para que la cara quede hacia arriba
				if la[j] < lb[j]:
					ids.append_array([a, base, a + 1, a + 1, base, base + 1])
				else:
					ids.append_array([a, a + 1, base, a + 1, base + 1, base])
		prev_ok = ok
	var mi := MeshInstance3D.new()
	if ids.is_empty():
		return mi
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	mi.mesh = mesh
	add_child(mi)
	return mi


func _const(v: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(n)
	a.fill(v)
	return a


## desplazamiento lateral sin cruzarse en las curvas cerradas: por el lado de dentro no se pasa del radio
func _safe(off: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var r := 1.0 / maxf(absf(k[i]), 1e-5)
		var inside := signf(k[i]) == signf(off)
		a[i] = signf(off) * minf(absf(off), r * 0.85) if inside else off
	return _box(a, 6)


func _tex(nm: String) -> Texture2D:
	# texturas fotográficas de Poly Haven (CC0), ver assets/tex/LICENCIA.txt
	return load("res://assets/tex/%s.jpg" % nm)


func _meshes() -> void:
	var noise_big := _noise_tex(0.012, 7)
	var noise_fine := _noise_tex(0.09, 11, 256)

	# --- césped: textura de briznas a dos escalas (para que no se note la repetición), franjas de corte y manchas
	var grass := _shader("""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D gc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ga : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
uniform float wet = 0.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  vec2 p=wp.xz;
  float a=texture(nb,p*0.004).r, c=texture(nb,p*0.021+0.3).r;
  vec3 t1=texture(gc,p/2.5).rgb, t2=texture(gc,p/8.3+0.37).rgb;
  vec3 g=mix(t1,t2,0.35);
  // foto de hierba real; se le da el verde de un césped de circuito cuidado, manteniendo el detalle de la foto
  float lum=dot(g,vec3(0.3,0.59,0.11));
  g=mix(g,lum*vec3(0.46,1.22,0.3),0.72);
  AO=texture(ga,p/2.5).r;
  // franjas de corte que cambian de tono con la dirección del césped
  float sf=fract((p.x*0.8+p.y*0.6)/7.0);
  float stripe=smoothstep(0.0,0.04,sf)*(1.0-smoothstep(0.5,0.54,sf));
  g*=0.9+0.13*stripe;
  g*=0.72+0.34*a;
  g=mix(g,g*vec3(1.25,1.12,0.7),smoothstep(0.6,0.85,c)*0.5);
  ALBEDO=g*(1.0-0.3*wet);
  NORMAL_MAP=texture(gn,p/2.5).rgb;
  NORMAL_MAP_DEPTH=1.0;
  ROUGHNESS=0.92-0.35*wet; SPECULAR=0.25;
}""")
	grass_mat = grass
	grass.set_shader_parameter("gc", _tex("hierba_color"))
	grass.set_shader_parameter("gn", _tex("hierba_normal"))
	grass.set_shader_parameter("ga", _tex("hierba_arm"))
	grass.set_shader_parameter("nb", noise_big)
	_terrain(grass)

	# --- asfalto: árido con relieve, goma oscura y más lisa en la trazada de cada carril, líneas blancas, parrilla y meta
	var asph := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ac : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D an : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ar : repeat_enable, filter_linear_mipmap_anisotropic;   // arm: oclusión, rugosidad, metal
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
uniform float hw;
uniform float lanes[4];
uniform int nl;
uniform float len;
uniform float grid0;
uniform float gridsp;
uniform int gridn;
uniform float wet = 0.0;
uniform sampler2D brk : filter_linear;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float s=UV.x, l=UV.y;
  vec2 p=wp.xz;
  vec3 tex=mix(texture(ac,p/2.0).rgb,texture(ac,p/7.7+0.5).rgb,0.3);
  float a=texture(nb,p*0.02).r, c=texture(nf,p*0.11).r, patch=texture(nb,p*0.006+0.2).r;
  vec3 col=tex*1.3*(0.8+0.2*a)*(0.86+0.28*patch);
  // parches de asfalto más nuevo (más oscuro) y juntas selladas con alquitrán, como se ven desde el aire
  vec2 pc=vec2(floor(s/34.0),floor((l+hw)/(hw*0.667)));
  float ph0=fract(sin(dot(pc,vec2(41.3,289.1)))*43758.5453);
  vec2 pf=vec2(fract(s/34.0),fract((l+hw)/(hw*0.667)));
  float inpatch=step(0.86,ph0)*step(0.04,pf.x)*step(pf.x,0.3+0.6*fract(ph0*7.3));
  col*=1.0-0.2*inpatch;
  float wob=(texture(nf,vec2(s*0.02,0.3)).r-0.5)*0.25;
  float seam=1.0-smoothstep(0.02,0.06,abs(abs(l+wob)-hw*0.333));
  float tj=1.0-smoothstep(0.03,0.08,abs(fract(s/34.0)-0.5)*34.0+ (texture(nf,vec2(l*0.05,s*0.001)).r-0.5)*0.3);
  col*=1.0-0.38*max(seam,tj)*smoothstep(0.3,0.5,texture(nb,p*0.05).r);
  vec3 arm=texture(ar,p/2.0).rgb;
  AO=arm.r;
  // marcas de frenada: rayas negras a lo largo de cada carril antes de las curvas
  float br=texture(brk,vec2(s/len,0.5)).r;
  float skid=0.0;
  for(int i=0;i<4;i++){ if(i<nl){
    float dl=l-lanes[i];
    float tyre=max(1.0-smoothstep(0.1,0.28,abs(dl-0.8)),1.0-smoothstep(0.1,0.28,abs(dl+0.8)));
    float streak=smoothstep(0.35,0.75,texture(nf,vec2(s*0.012,dl*2.2+float(i)*3.1)).r);
    skid=max(skid,tyre*streak);
  } }
  col*=1.0-0.55*skid*br;
  // goma: la trazada de cada carril se oscurece y se pule
  float rub=0.0;
  for(int i=0;i<4;i++){ if(i<nl){ rub=max(rub,1.0-smoothstep(0.2,1.15,abs(l-lanes[i]))); } }
  rub*=0.6+0.4*c;
  col*=1.0-0.42*rub;
  float rough=arm.g;
  rough=mix(rough,0.55,rub*0.6);
  // pintura blanca de los bordes, con algo de desgaste
  float ea=abs(l);
  float edge=smoothstep(hw-0.46,hw-0.43,ea)*(1.0-smoothstep(hw-0.15,hw-0.12,ea));
  float worn=smoothstep(0.25,0.5,texture(nf,p*0.7).r);
  vec3 paint=vec3(0.82,0.82,0.8);
  col=mix(col,paint*(0.88+0.12*tex.r*4.0),edge*worn);
  rough=mix(rough,0.5,edge*worn);
  // línea de meta a cuadros
  float d=min(s,len-s);
  if(d<0.9){ float ch=mod(floor(s/0.45+len)+floor((l+hw)/0.45),2.0); col=mix(paint,vec3(0.03),ch)*(0.9+0.2*tex.r); rough=0.5; }
  // cajones de parrilla
  float back=len-s;
  if(back>0.0 && back<grid0+float(gridn)*gridsp){
    float kk=floor((back-grid0+gridsp*0.5)/gridsp);
    if(kk>=0.0 && kk<float(gridn)){
      float side=mod(kk,2.0)<0.5?-1.0:1.0;
      float lc=side*lanes[nl-1];
      float y0=grid0+kk*gridsp-2.9;
      float bar=step(abs(back-y0),0.12)*step(abs(l-lc),1.25);
      float leg=step(abs(abs(l-lc)-1.25),0.12)*step(y0-0.12,back)*step(back,y0+1.1);
      col=mix(col,paint,max(bar,leg)*worn);
    }
  }
  // mojado: más oscuro, brillante, con charcos de espejo y anillos de las gotas
  float pud=smoothstep(0.55,0.68,texture(nb,p*0.035+0.7).r)*(1.0-rub*0.7)*wet;
  col*=1.0-0.5*wet-0.2*pud;
  vec2 cell=floor(p*3.0);
  float rnd=fract(sin(dot(cell,vec2(12.9898,78.233)))*43758.5453);
  float ph=fract(TIME*1.6+rnd);
  float rr=length(fract(p*3.0)-0.5);
  float ring=(1.0-smoothstep(0.0,0.035,abs(rr-ph*0.45)))*(1.0-ph)*wet;
  ALBEDO=col;
  NORMAL_MAP=mix(texture(an,p/2.0).rgb,vec3(0.5,0.5,1.0),max(wet*0.65,pud))+vec3(ring*0.06,ring*0.06,0.0);
  NORMAL_MAP_DEPTH=mix(1.0,0.4,rub);
  ROUGHNESS=mix(mix(rough,0.07,wet),0.0,pud);
  SPECULAR=0.5+0.3*wet;
}""")
	asph.set_shader_parameter("ac", _tex("asfalto_color"))
	asph.set_shader_parameter("an", _tex("asfalto_normal"))
	asph.set_shader_parameter("ar", _tex("asfalto_arm"))
	asph.set_shader_parameter("nb", noise_big)
	asph.set_shader_parameter("nf", noise_fine)
	asph.set_shader_parameter("hw", half_w)
	var lanes4 := PackedFloat32Array([0, 0, 0, 0])
	for i in nl:
		lanes4[i] = lat[i]
	asph.set_shader_parameter("lanes", lanes4)
	asph.set_shader_parameter("nl", nl)
	asph.set_shader_parameter("len", length)
	asph.set_shader_parameter("grid0", 14.0 * U * 2.0)
	asph.set_shader_parameter("gridsp", 30.0 * U * 1.6)
	asph.set_shader_parameter("gridn", 22)
	asph.set_shader_parameter("brk", _brake_tex())
	asphalt_mat = asph
	_ribbon(_const(-half_w), _const(half_w), 0.0, 0.0, asph)

	# --- pianos: hormigón pintado en rojo y blanco, con relieve (sube hacia fuera) y estrías
	var kerb := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float st=step(0.5,fract(UV.x/2.0));
  vec3 col=mix(vec3(0.5,0.018,0.014),vec3(0.8,0.8,0.78),st);
  float dirt=texture(nf,wp.xz*0.6).r;
  vec3 conc=texture(cc,wp.xz/2.0).rgb;
  col*=0.75+0.5*conc.r;
  col=mix(col,col*vec3(0.55,0.52,0.5),smoothstep(0.55,0.8,dirt)*0.6);
  // estrías transversales
  float rib=sin(UV.x*TAU/0.25);
  NORMAL_MAP=normalize(vec3(rib*0.35,0.0,1.0))*0.5+0.5;
  ALBEDO=col; ROUGHNESS=0.5+0.2*dirt; SPECULAR=0.5;
}""")
	kerb.set_shader_parameter("cc", _tex("hormigon_color"))
	kerb.set_shader_parameter("nf", noise_fine)
	var km := PackedByteArray()
	km.resize(n)
	km.fill(0)
	for i in n:
		if absf(k[i]) > KERB_K:
			for d in range(-14, 15):
				km[(i + d + n) % n] = 1
	for side: float in [-1.0, 1.0]:
		# dos tiras: de la pista sube hasta 7 cm y baja un poco por fuera
		_ribbon(_const(side * half_w), _const(side * (half_w + KERB_W * 0.65)), 0.005, 0.07, kerb, km)
		_ribbon(_const(side * (half_w + KERB_W * 0.65)), _const(side * (half_w + KERB_W)), 0.07, 0.03, kerb, km)

	# --- escapatorias: grava por fuera de las curvas cerradas, asfalto más claro en el resto
	var grav := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D gc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  vec2 p=wp.xz;
  float a=texture(nb,p*0.05).r;
  vec3 c=mix(texture(gc,p/2.25).rgb,texture(gc,p/6.7+0.3).rgb,0.3);
  // rastrillado: surcos paralelos a la pista
  float rake=0.5+0.5*sin(UV.y*TAU/0.35);
  ALBEDO=c*(0.88+0.18*a)*(0.94+0.08*rake);
  NORMAL_MAP=texture(gn,p/2.25).rgb;
  NORMAL_MAP_DEPTH=1.4;
  ROUGHNESS=0.95; SPECULAR=0.2;
}""")
	grav.set_shader_parameter("gc", _tex("grava_color"))
	grav.set_shader_parameter("gn", _tex("grava_normal"))
	grav.set_shader_parameter("nb", noise_big)
	run_mat = _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ac : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D an : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
uniform float hw = -100.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  vec2 p=wp.xz;
  vec3 c=texture(ac,p/2.0+0.21).rgb*(0.9+0.2*texture(nb,p*0.03).r);
  // tierra y polvo que se acumulan en el borde exterior
  float out_=smoothstep(1.6,2.6,abs(UV.y)-0.0);
  vec3 col=mix(c,c*vec3(1.15,1.05,0.85),out_*0.35);
  // banda pintada de verde por fuera del borde, gastada, como en los circuitos modernos
  float e=abs(UV.y)-hw;
  float band=smoothstep(1.2,1.26,e)*(1.0-smoothstep(2.3,2.36,e));
  float wear=smoothstep(0.2,0.55,texture(nb,p*0.45).r);
  float lumc=dot(c,vec3(0.33))*4.0;
  col=mix(col,vec3(0.025,0.17,0.06)*(0.8+0.25*lumc),band*(0.8+0.18*wear));
  ALBEDO=col;
  NORMAL_MAP=texture(an,p/2.0).rgb;
  ROUGHNESS=mix(0.88,0.6,band); SPECULAR=0.4;
}""")
	run_mat.set_shader_parameter("ac", _tex("escapatoria_color"))
	run_mat.set_shader_parameter("an", _tex("escapatoria_normal"))
	run_mat.set_shader_parameter("nb", noise_big)
	run_mat.set_shader_parameter("hw", half_w)
	for side: float in [-1.0, 1.0]:
		var gm := PackedByteArray()
		gm.resize(n)
		for i in n:
			var outside: bool = signf(k[i]) == -side and absf(k[i]) > KERB_K * 0.7
			gm[i] = 1 if outside else 0
		gm = _dilate(gm, 22)
		var edge := _const(side * half_w)
		var a1 := _safe(side * (half_w + WALL_GAP))
		var mid := _safe(side * (half_w + 2.6))
		_ribbon(edge, mid, 0.008, 0.008, run_mat)
		_ribbon(mid, a1, 0.012, 0.012, grav, gm)

	# --- muro de hormigón con paneles de publicidad, y valla de seguridad encima
	var wall := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cc : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
void fragment(){
  float seg=UV.x/12.0;
  float p=floor(seg);
  float h=fract(sin(p*12.9898)*43758.5453);
  vec3 c1=h<0.2?vec3(0.04,0.12,0.4):h<0.4?vec3(0.7,0.06,0.04):h<0.55?vec3(0.85,0.62,0.05):h<0.7?vec3(0.03,0.35,0.16):h<0.85?vec3(0.02,0.02,0.025):vec3(0.85);
  vec3 c2=h<0.7?vec3(0.92):vec3(0.8,0.06,0.04);
  float f=fract(seg);
  // logo sencillo: banda clara con un bloque, separados por juntas grises
  float band=step(0.18,f)*step(f,0.82)*step(0.3,UV.y)*step(UV.y,0.72);
  float blk=step(0.24,f)*step(f,0.38)*step(0.36,UV.y)*step(UV.y,0.66);
  vec3 conc=texture(cc,UV*vec2(0.5,0.5)).rgb;
  vec3 col=mix(c1,c2,band*0.9);
  col=mix(col,c1,blk);
  float joint=step(f,0.012)+step(0.988,f);
  float panel=step(0.12,UV.y)*step(UV.y,0.9);
  col=mix(conc*0.9,col,panel*(1.0-joint));
  col*=0.9+0.1*texture(nf,UV*0.3).r;
  ALBEDO=col; ROUGHNESS=mix(0.9,0.45,panel); SPECULAR=0.4;
}""")
	wall.set_shader_parameter("cc", _tex("hormigon_color"))
	wall.set_shader_parameter("nf", noise_fine)
	var fence := _shader("""
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
void fragment(){
  // malla de alambre: rombos de 10 cm
  vec2 q=UV*vec2(10.0,10.0);
  vec2 g=abs(fract(vec2(q.x+q.y,q.x-q.y)*0.5)-0.5);
  float wire=1.0-smoothstep(0.0,0.06,min(g.x,g.y));
  float cable=step(abs(fract(UV.y*1.0)-0.02),0.012);
  ALBEDO=vec3(0.55,0.57,0.6);
  METALLIC=0.8; ROUGHNESS=0.4;
  ALPHA=max(wire*0.75,cable);
  ALPHA_SCISSOR_THRESHOLD=0.4;
}""")
	var post := StandardMaterial3D.new()
	post.albedo_color = Color(0.5, 0.52, 0.55)
	post.metallic = 0.85
	post.roughness = 0.35
	for side: float in [-1.0, 1.0]:
		var off := _safe(side * (half_w + WALL_GAP))
		# en el lado de boxes el muro se abre en la entrada y en la salida del carril
		var gap := wall_gaps(side, off)
		_wall(off, 1.1, wall, 0.0, 3, gap)
		_wall(off, 3.2, fence, 1.1, 2, gap)
		_posts(off, post, gap)

	_trees()
	_stands()
	_boards()
	_tyre_walls()
	_gantry()


## dónde se frena: los 70 m antes de cada curva cerrada (para las marcas de neumático)
## pista mojada (0..1): asfalto oscuro y como un espejo con charcos, hierba más oscura
func set_wet(w: float) -> void:
	if asphalt_mat:
		asphalt_mat.set_shader_parameter("wet", w)
	if grass_mat:
		grass_mat.set_shader_parameter("wet", w)


func _brake_tex() -> ImageTexture:
	var img := Image.create(n, 1, false, Image.FORMAT_R8)
	var ahead := int(70.0 / ds)
	var v := PackedFloat32Array()
	v.resize(n)
	for i in n:
		if absf(k[i]) > KERB_K * 1.2:
			for d in range(1, ahead):
				var j := (i - d + n) % n
				v[j] = maxf(v[j], 1.0 - float(d) / ahead)
	for i in n:
		img.set_pixel(i, 0, Color(v[i] * (1.0 if absf(k[i]) < KERB_K else 0.5), 0, 0))
	return ImageTexture.create_from_image(img)


func _dilate(m: PackedByteArray, r: int) -> PackedByteArray:
	var o := PackedByteArray()
	o.resize(n)
	o.fill(0)
	for i in n:
		if m[i] == 1:
			for d in range(-r, r + 1):
				o[(i + d + n) % n] = 1
	return o


## circuitos sin recta de meta con edificio en la web (noSt): su calle de boxes es la genérica
const NO_ST := ["Karting Riva Sud", "Karting Limburgo", "Kartódromo Vesubio", "Karting La Sarthe", "Karting Lincoln", "Kartódromo La Hoya",
	"Karting Guadalteba", "Badenring", "Circuit du Rocher", "Autódromo Paulista", "Autodromo del Santerno", "Monterey Hills", "Buckeye Park",
	"Alabama Hills", "Pacific Shoreline", "Bayfront Streets"]
var _pit := {}


## Calle de boxes con las medidas de la web (pitInfo), en unidades web: sE dónde empieza, L largo, R rampa de entrada y de salida,
## box[i] distancia desde la entrada hasta el box del equipo i, gen 1 si es la genérica.
## Con recta de meta (curvatura < 1/1400 alrededor de la salida, más de 700 u): va de hasta 780 u antes de la meta a 660 u después,
## con los boxes cada 46 u. Sin ella (o en los circuitos noSt): empieza 460 u antes de la meta y mide 880 u como mucho.
func pit_web() -> Dictionary:
	if not _pit.is_empty():
		return _pit
	var tl := len_u
	var a := 0
	var b := 0
	while a > -n / 2 and absf(k_u[(a - 1 + n) % n]) < 1.0 / 1400.0:
		a -= 1
	while b < n / 2 and absf(k_u[(b + 1) % n]) < 1.0 / 1400.0:
		b += 1
	var box: Array = []
	if (b - a) * 2 > 700 and not NO_ST.has(str(info.get("name", ""))) and not info.get("noSt", false):
		var ia := (maxi(a + 25, -390) + n) % n
		var ib := mini(b - 25, 330)
		var ln := Vector2(cx[ib] - cx[ia], cy[ib] - cy[ia]).length() / U
		var nb := int(floor((ln - 192.0) / 46.0))
		var o := int(floor((nb - 12) / 2.0)) if nb >= 12 else 0
		for i in 12:
			box.append(96.0 + 23.0 + 46.0 * ((i + o) if nb >= 12 else int(floor(i * nb / 12.0))) - 8.0)
		_pit = {"sE": fposmod(cum_u[ia] + 8.0, tl), "L": ln - 16.0, "gen": 0, "box": box, "R": clampf(box[0] - 50.0, 55.0, 170.0), "side": 1.0}
	else:
		var A := minf(460.0, tl * 0.22)
		var L := minf(880.0, tl * 0.42)
		var rr := minf(170.0, L * 0.2)
		for i in 12:
			box.append(rr + 50.0 + i * (L - 2.0 * rr - 100.0) / 11.0)
		# lado: como la web, el de fuera de la curva más cerrada que haya a lo largo de la calle
		var m0 := 0.0
		var m1 := 0.0
		var d := 0.0
		while d < L:
			var kk := k[idx((tl - A + d) * U)]
			m0 = maxf(m0, kk)
			m1 = maxf(m1, -kk)
			d += 8.0
		_pit = {"sE": tl - A, "L": L, "gen": 1, "box": box, "R": rr, "side": 1.0 if m0 <= m1 else -1.0}
	return _pit


## 1 en los puntos de la pista que quedan a la altura de la calle de boxes (con margen en metros por delante y por detrás)
## lado de la pista (+1 o -1, en el sentido de la normal) donde están la calle y el edificio de boxes; la tribuna va enfrente
func pit_side() -> float:
	return pit_web().side


func pit_zone(margin := 0.0) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(n)
	g.fill(0)
	var P := pit_web()
	var s: float = P.sE * U - margin
	var e: float = (P.sE + P.L) * U + margin
	while s <= e:
		g[idx(s)] = 1
		s += ds * 0.5
	return g


var _pit_c: PackedVector2Array


## ¿está el punto (x, z) dentro del carril de boxes (a menos de r metros de su eje)? Sirve para no poner muros, vallas ni
## neumáticos de otro tramo de pista que pase al lado encima del carril
func in_pit(x: float, z: float, r := 6.5) -> bool:
	if _pit_c.is_empty():
		var P := pit_web()
		var s: float = P.sE * U - 4.0
		while s <= (P.sE + P.L) * U + 4.0:
			var i := idx(s)
			var o: float = P.side * (half_w + WALL_GAP + 1.0 + PIT_LANE * 0.5)
			_pit_c.append(Vector2(cx[i] + nx[i] * o, cy[i] + ny[i] * o))
			s += 2.0
	var a := _pit_c[0]
	var b := _pit_c[_pit_c.size() - 1]
	var p := Vector2(x, z)
	var far := a.distance_to(b) + r + 40.0
	if p.distance_to(a) > far and p.distance_to(b) > far:
		return false
	for q in _pit_c:
		if p.distance_squared_to(q) < r * r:
			return true
	return false


## los huecos de un muro o valla que va a off[i] metros del eje en el lado side: la entrada y la salida de boxes en el lado
## del carril, y cualquier trozo que caiga encima del carril
func wall_gaps(side: float, off: PackedFloat32Array) -> PackedByteArray:
	var g := pit_gaps() if side == pit_side() else PackedByteArray()
	if g.is_empty():
		g.resize(n)
		g.fill(0)
	for i in n:
		if g[i] == 0 and in_pit(cx[i] + nx[i] * off[i], cy[i] + ny[i] * off[i]):
			g[i] = 1
	return g


## Huecos del muro para entrar y salir de boxes (1 = sin muro): el coche cruza el muro hacia la mitad de cada rampa.
func pit_gaps() -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(n)
	g.fill(0)
	var P := pit_web()
	var s_in: float = P.sE * U
	var lp: float = P.L * U
	var r: float = P.R * U
	for q in [[s_in - 6.0, s_in + r * 0.95], [s_in + lp - r * 1.05, s_in + lp - r * 0.2]]:
		var s: float = q[0]
		while s <= q[1]:
			g[idx(s)] = 1
			s += ds * 0.5
	return g


func _wall(off: PackedFloat32Array, h: float, mat: Material, y0 := 0.0, st := 3, skip := PackedByteArray()) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	var i := 0
	var cut := true
	while i <= n:
		var j := i % n
		if skip.size() == n and skip[j] == 1:
			cut = true
			i += st
			continue
		var p := Vector3(cx[j] + nx[j] * off[j], y0, cy[j] + ny[j] * off[j])
		p.y += height(p.x, p.z)
		var b := verts.size()
		verts.append(p)
		verts.append(p + Vector3(0, h, 0))
		uvs.append(Vector2(i * ds, 0) if y0 == 0.0 else Vector2(i * ds, 0) / 1.0)
		uvs.append(Vector2(i * ds, 1) if y0 == 0.0 else Vector2(i * ds, h))
		if b >= 2 and not cut:
			ids.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
		cut = false
		i += st
	var st_tool := SurfaceTool.new()
	st_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in ids:
		st_tool.set_uv(uvs[q])
		st_tool.add_vertex(verts[q])
	st_tool.generate_normals()
	var mesh := st_tool.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)


func _near_track(p: Vector2, r: float, grid: Dictionary, cell: float) -> bool:
	var c := Vector2i(floori(p.x / cell), floori(p.y / cell))
	for gx in range(c.x - 1, c.x + 2):
		for gy in range(c.y - 1, c.y + 2):
			var key := Vector2i(gx, gy)
			if grid.has(key):
				for q in grid[key]:
					if p.distance_squared_to(q) < r * r:
						return true
	return false


func _posts(off: PackedFloat32Array, mat: Material, skip := PackedByteArray()) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.06
	cyl.height = 4.3
	cyl.radial_segments = 6
	cyl.rings = 1
	cyl.material = mat
	var xs: Array[Transform3D] = []
	var step := maxi(1, int(4.0 / ds))
	for i in range(0, n, step):
		if skip.size() == n and skip[i] == 1:
			continue
		var px := cx[i] + nx[i] * off[i]
		var pz := cy[i] + ny[i] * off[i]
		xs.append(Transform3D(Basis(), Vector3(px, 2.15 + height(px, pz), pz)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cyl
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _track_grid(cell: float) -> Dictionary:
	var grid := {}
	for i in range(0, n, 2):
		var p := Vector2(cx[i], cy[i])
		var key := Vector2i(floori(p.x / cell), floori(p.y / cell))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(p)
	return grid


func _trees() -> void:
	var cell := 30.0
	var grid := _track_grid(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(info.get("name", ""))
	var pts: Array[Transform3D] = []
	var area := bounds.grow(160.0)
	var tries := 0
	# la calle de boxes (por fuera del muro, a la izquierda) queda libre de árboles
	var pit_pts: Array[Vector2] = []
	var pzt := pit_zone(10.0)
	var pit_box := Rect2()
	for i in range(0, n, maxi(1, int(5.0 / ds))):
		if pzt[i] == 1:
			var q := Vector2(cx[i], cy[i]) + Vector2(nx[i], ny[i]) * pit_side() * (half_w + WALL_GAP + 8.0)
			pit_box = Rect2(q, Vector2.ZERO) if pit_pts.is_empty() else pit_box.expand(q)
			pit_pts.append(q)
	pit_box = pit_box.grow(15.0)
	while pts.size() < tree_count and tries < tree_count * 12:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		# los árboles se agrupan en bosquecillos
		if rng.randf() < 0.7 and pts.size() > 0:
			var o: Transform3D = pts[rng.randi() % pts.size()]
			p = Vector2(o.origin.x, o.origin.z) + Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
		if _near_track(p, half_w + WALL_GAP + 9.0, grid, cell):
			continue
		if pit_box.has_point(p):
			var hit := false
			for q in pit_pts:
				if p.distance_squared_to(q) < 14.0 * 14.0:
					hit = true
					break
			if hit:
				continue
		var s := rng.randf_range(0.75, 1.45)
		var b := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s))
		pts.append(Transform3D(b, Vector3(p.x, height(p.x, p.y) - 0.15, p.y)))
	# árboles de verdad (roble, pino y pino piñonero) renderizados desde sus modelos 3D
	var kinds := [["arbol", 9.5], ["pino", 15.0], ["pinonero", 13.0]]
	var lists: Array = [[], [], []]
	for t in pts:
		var r := rng.randf()
		lists[0 if r < 0.45 else (1 if r < 0.75 else 2)].append(t)
	if _trees_top(lists, rng):
		return
	for kk in 3:
		var tex: Texture2D = load("res://assets/entorno/%s.png" % kinds[kk][0])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _impostor(tex, kinds[kk][1])
		var lst: Array = lists[kk]
		mm.instance_count = lst.size()
		for i in lst.size():
			mm.set_instance_transform(i, lst[i])
			mm.set_instance_color(i, Color.from_hsv(0.0, 0.0, rng.randf_range(0.8, 1.1)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


## árboles vistos desde arriba: copa y sombra calculadas de antemano con calidad de cine (Blender Cycles).
## Dos capas: las sombras pegadas al terreno y, por encima, las copas (cada árbol en 4 giros para que no se repitan)
func _trees_top(lists: Array, rng: RandomNumberGenerator) -> bool:
	var f := FileAccess.open("res://assets/cine/arboles.json", FileAccess.READ)
	var md: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not (md is Dictionary):
		return false
	var rot := int(md.rot)
	var total := 0
	for l: Array in lists:
		total += l.size()
	var quad := PlaneMesh.new()
	quad.size = Vector2(1, 1)
	var code := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled%s;
uniform sampler2D tex : %s, filter_linear_mipmap, repeat_disable;
uniform vec2 grid;
uniform float gain = 5.0;
varying vec4 cu;
void vertex(){ cu=INSTANCE_CUSTOM; }
void fragment(){
  vec4 c=texture(tex,(cu.xy+UV)/grid);
%s
}"""
	var sh_shadow := Shader.new()
	sh_shadow.code = code % [", depth_draw_never", "hint_default_black", "  ALBEDO=vec3(0.0); ALPHA=c.r*0.82;"]
	var sh_top := Shader.new()
	sh_top.code = code % ["", "source_color", "  ALBEDO=c.rgb*gain*cu.z; ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=0.5;"]
	for layer in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = total
		var i := 0
		for kk in lists.size():
			var kd: Dictionary = md.kinds[kk]
			for t: Transform3D in lists[kk]:
				var sc := t.basis.get_scale().x
				var size := float(kd.size) * sc
				var o := t.origin + Vector3(float(kd.ox), 0, float(kd.oz)) * sc
				var b := Basis.from_scale(Vector3(size, 1, size))
				if layer == 0:
					# la sombra se apoya en la pendiente del terreno
					var up := normal_at(o.x, o.z)
					var rt := (Vector3.RIGHT - up * up.x).normalized()
					b = Basis(rt, up, rt.cross(up)) * b
					o.y = height(o.x, o.z) + 0.3
				else:
					o.y = t.origin.y + float(kd.h) * sc * 0.55
				mm.set_instance_transform(i, Transform3D(b, o))
				var hsh := hash(Vector2i(int(t.origin.x * 10.0), int(t.origin.z * 10.0)))
				mm.set_instance_custom_data(i, Color(float(hsh % rot), float(kk), 0.85 + 0.3 * float((hsh >> 4) % 100) / 100.0, 0))
				i += 1
		var mat := ShaderMaterial.new()
		mat.shader = sh_shadow if layer == 0 else sh_top
		mat.set_shader_parameter("tex", load("res://assets/cine/arboles_sombra.png" if layer == 0 else "res://assets/cine/arboles.png"))
		mat.set_shader_parameter("grid", Vector2(rot, lists.size()))
		mat.set_shader_parameter("gain", float(md.gain))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	return true


static var _imp_sh: Shader


## árbol en tres planos verticales cruzados con la imagen del modelo (sombras con su silueta)
func _impostor(tex: Texture2D, h: float) -> ArrayMesh:
	if not _imp_sh:
		_imp_sh = Shader.new()
		_imp_sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
varying float shade;
void vertex(){ shade=COLOR.r; }
void fragment(){
  vec4 c=texture(tex,UV);
  ALBEDO=c.rgb*shade*1.05;
  ALPHA=c.a;
  ALPHA_SCISSOR_THRESHOLD=0.5;
  // normal casi hacia arriba: la imagen ya lleva su propio sombreado y así no se oscurece el plano por detrás
  NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz,0.6));
  ROUGHNESS=0.9; SPECULAR=0.2;
  BACKLIGHT=vec3(0.25,0.3,0.12);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = _imp_sh
	mat.set_shader_parameter("tex", tex)
	var w := h * float(tex.get_width()) / float(tex.get_height())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in 3:
		var a := q * PI / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var c := [[-d, Vector2(0, 1)], [d, Vector2(1, 1)], [d + Vector3(0, h, 0), Vector2(1, 0)], [-d + Vector3(0, h, 0), Vector2(0, 0)]]
		for ix in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3(-sin(a), 0, cos(a)))
			st.set_uv(c[ix][1])
			st.add_vertex(c[ix][0])
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


func _model(path: String) -> Array:
	var sc: PackedScene = load(path)
	var node: Node3D = sc.instantiate()
	var box := Race._aabb(node, Transform3D.IDENTITY)
	return [node, box]


## orientación a lo largo de la pista en s: X en el sentido de la marcha, +Z mirando hacia la pista desde el lado side
func _facing(s: float, side: float) -> Basis:
	var i := idx(s)
	var z := Vector3(-nx[i], 0, -ny[i]) * side
	var x := Vector3.UP.cross(z).normalized()
	return Basis(x, Vector3.UP, z)


func _stands() -> void:
	# tribuna cubierta a lo largo de la recta de meta por fuera, y edificio de boxes enfrente
	var grid := _track_grid(30.0)
	var s0 := length - 70.0
	var crowd: Array = []
	var props := {"people": [], "boxes": [], "tyres": []}
	# carril de boxes: asfalto entre el muro y los garajes
	var pm := PackedByteArray()
	pm.resize(n)
	var pz := pit_zone(8.0)
	for i in n:
		var si := i * ds
		pm[i] = 1 if (si > s0 - 25.0 or si < 3.0 * 47.0 - 70.0 + 25.0 or pz[i] == 1) else 0
	var psd := pit_side()
	_ribbon(_const(psd * (half_w + WALL_GAP + 0.25)), _const(psd * (half_w + WALL_GAP + 1.0 + PIT_LANE)), 0.02, 0.02, run_mat, pm)
	# rampas de entrada y de salida: asfalto entre la pista y el carril por donde cruza el coche
	_ribbon(_const(psd * (half_w - 0.2)), _const(psd * (half_w + WALL_GAP + 0.3)), 0.016, 0.02, run_mat, pit_gaps())
	for side: float in [-psd, psd]:
		var tribune: bool = side != psd
		var piece := 34.0 if tribune else 46.0
		var s := s0
		var count := 0
		while count < (4 if tribune else 3):
			var m := _model("res://assets/entorno/%s.glb" % ("tribuna" if tribune else "boxes"))
			var node: Node3D = m[0]
			var box: AABB = m[1]
			var sc := piece / box.size.x
			var depth := box.size.z * sc
			var b := _facing(s + piece * 0.5, side)
			# delante de los boxes queda el carril de boxes (PIT_LANE m de asfalto entre el muro y los garajes)
			var front := 2.5 if tribune else 1.0 + PIT_LANE
			var p := point(s + piece * 0.5, side * (half_w + WALL_GAP + front + depth * 0.5))
			# si la pista vuelve a pasar cerca (horquilla al final de la recta) esta pieza no se pone
			var clash := false
			for fx in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				for fz in [-0.5, 0.0, 0.5]:
					var q: Vector3 = p + b.x * piece * float(fx) + b.z * depth * float(fz)
					if _near_track(Vector2(q.x, q.z), half_w + WALL_GAP + 1.0, grid, 30.0):
						clash = true
			if clash:
				node.free()
				s += piece + 1.0
				count += 1
				continue
			node.transform = Transform3D(b * Basis.from_scale(Vector3(sc, sc, sc)), p - b * (box.get_center() * sc) + Vector3(0, box.size.y * 0.5 * sc, 0))
			add_child(node)
			if tribune:
				_crowd(node.transform, crowd)
			else:
				_pit_props(s, piece, side, props)
			s += piece + 1.0
			count += 1
	_commit_people(crowd, true)
	_commit_people(props.people, false)
	_commit_boxes(props.boxes)
	_commit_tyres(props.tyres)


## vallas publicitarias detrás del muro, con marcas de varios colores
func _boards() -> void:
	var m := _model("res://assets/entorno/valla.glb")
	var node: Node3D = m[0]
	var box: AABB = m[1]
	var mi: MeshInstance3D = node.find_children("*", "MeshInstance3D", true, false)[0]
	var sc := 8.0 / box.size.x
	var mat := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D alb : source_color, filter_linear_mipmap;
varying vec3 lp;
varying float brand;
void vertex(){ lp=VERTEX; brand=INSTANCE_CUSTOM.x; }
float h1(float x){ return fract(sin(x*91.17)*43758.55); }
void fragment(){
  vec3 t=texture(alb,UV).rgb;
  float l=dot(t,vec3(0.3,0.59,0.11));
  float face=smoothstep(0.45,0.6,l);
  // cartel: fondo de color de la marca, franja y letras sencillas en bloque
  vec3 bg=brand<0.2?vec3(0.75,0.04,0.03):brand<0.4?vec3(0.02,0.1,0.42):brand<0.55?vec3(0.95,0.7,0.02):brand<0.7?vec3(0.02,0.02,0.025):brand<0.85?vec3(0.0,0.38,0.2):vec3(0.92);
  vec3 fg=brand<0.55||(brand>=0.7&&brand<0.85)?vec3(0.95):(brand<0.7?vec3(0.95,0.2,0.1):vec3(0.8,0.05,0.04));
  float u=lp.x*0.52+0.5, v=fract(lp.y*3.0);
  float cell=floor(u*14.0);
  float letter=step(0.25,u)*step(u,0.85)*step(0.3,h1(cell+brand*37.0))*step(0.12,fract(u*14.0))*step(abs(lp.y-0.12),0.07);
  float band=step(abs(lp.y-0.0),0.14)*step(0.1,u)*step(u,0.2);
  vec3 ad=mix(bg,fg,max(letter,band));
  ALBEDO=mix(t,ad,face);
  ROUGHNESS=mix(0.6,0.35,face);
  SPECULAR=0.4;
}""")
	var src := mi.mesh.surface_get_material(0) as StandardMaterial3D
	if src:
		mat.set_shader_parameter("alb", src.albedo_texture)
	var xs: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(info.get("name", "")) + 5
	var pzb := pit_zone(12.0)
	for side: float in [-1.0, 1.0]:
		var off := _safe(side * (half_w + WALL_GAP + 1.6))
		var s := rng.randf_range(10.0, 60.0)
		while s < length - 90.0:
			var b := _facing(s, side)
			var i := idx(s)
			if side == pit_side() and pzb[i] == 1:
				s += rng.randf_range(35.0, 110.0)      # en la calle de boxes no hay vallas
				continue
			var p := Vector3(cx[i] + nx[i] * off[i], 0, cy[i] + ny[i] * off[i])
			if in_pit(p.x, p.z, 11.0):
				s += rng.randf_range(35.0, 110.0)      # valla de otro tramo que caería en el carril
				continue
			p.y = height(p.x, p.z)
			xs.append(Transform3D(b * Basis.from_scale(Vector3(sc, sc, sc)), p - b * (box.get_center() * sc) + Vector3(0, box.size.y * 0.5 * sc, 0)))
			s += rng.randf_range(35.0, 110.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mi.mesh
	mm.instance_count = xs.size()
	for k2 in xs.size():
		mm.set_instance_transform(k2, xs[k2])
		mm.set_instance_custom_data(k2, Color(rng.randf(), 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	node.free()


## barreras de neumáticos delante del muro en el exterior de las curvas cerradas, con la cinta roja y blanca
func _tyre_walls() -> void:
	var tyre := _shader("""
shader_type spatial;
varying vec3 lp;
void vertex(){ lp=VERTEX; }
void fragment(){
  // tres neumáticos apilados: surcos entre ellos y dibujo de la banda de rodadura
  float y=lp.y+0.42;
  float gap=smoothstep(0.02,0.0,abs(fract(y/0.28)-0.5)-0.46);
  float tread=0.5+0.5*sin(atan(lp.z,lp.x)*40.0);
  ALBEDO=vec3(0.03,0.03,0.032)*(1.0-gap*0.6)*(0.85+0.3*tread);
  ROUGHNESS=0.8; SPECULAR=0.3;
}""")
	var belt := _shader("""
shader_type spatial;
render_mode cull_disabled;
void fragment(){
  float st=step(0.5,fract(UV.x/1.6));
  ALBEDO=mix(vec3(0.75,0.04,0.03),vec3(0.9),st);
  ROUGHNESS=0.55; SPECULAR=0.4;
}""")
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.31
	cyl.bottom_radius = 0.31
	cyl.height = 0.84
	cyl.radial_segments = 12
	cyl.rings = 1
	cyl.material = tyre
	var xs: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var gm := PackedByteArray()
		gm.resize(n)
		for i in n:
			gm[i] = 1 if (signf(k[i]) == -side and absf(k[i]) > KERB_K * 0.7) else 0
		gm = _dilate(gm, 26)
		# sin neumáticos en la entrada y la salida de boxes ni encima del carril
		var tg := wall_gaps(side, _const(side * (half_w + WALL_GAP - 0.65)))
		for i in n:
			if tg[i] == 1:
				gm[i] = 0
		var step := maxi(1, int(round(0.64 / ds)))
		for row in 2:
			var off := side * (half_w + WALL_GAP - 0.35 - row * 0.6)
			for i in range(0, n, step):
				if gm[i] == 1:
					var tx := cx[i] + nx[i] * off
					var tz := cy[i] + ny[i] * off
					xs.append(Transform3D(Basis(), Vector3(tx, 0.42 + height(tx, tz), tz)))
		# cinta delante de los neumáticos
		var fo := side * (half_w + WALL_GAP - 0.35 - 0.6 - 0.33)
		_belt(fo, gm, belt)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cyl
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _belt(off: float, mask: PackedByteArray, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var j := (i + 1) % n
		if mask[i] == 0 or mask[j] == 0:
			continue
		var a := Vector3(cx[i] + nx[i] * off, 0.05, cy[i] + ny[i] * off)
		var b := Vector3(cx[j] + nx[j] * off, 0.05, cy[j] + ny[j] * off)
		a.y += height(a.x, a.z)
		b.y += height(b.x, b.z)
		var h := Vector3(0, 0.78, 0)
		var u0 := i * ds
		var u1 := u0 + ds
		for v in [[a, u0, 0.0], [b, u1, 0.0], [a + h, u0, 1.0], [b, u1, 0.0], [b + h, u1, 1.0], [a + h, u0, 1.0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	st.generate_normals()
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)


# ---------- terreno ----------
func _terrain(mat: Material) -> void:
	# malla fina (10 m) alrededor del circuito y cada vez más gruesa hasta las colinas del fondo
	var inner := bounds.grow(260.0)
	var outer := bounds.grow(1500.0)
	var ax := _axis(outer.position.x, inner.position.x, inner.end.x, outer.end.x)
	var az := _axis(outer.position.y, inner.position.y, inner.end.y, outer.end.y)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var ids := PackedInt32Array()
	for z in az:
		for x in ax:
			verts.append(Vector3(x, height(x, z) - 0.07, z))
			norms.append(normal_at(x, z))
	var w := ax.size()
	for j in az.size() - 1:
		for i in w - 1:
			var a := j * w + i
			ids.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	# mapa de alturas para los efectos de cámara
	height_rect = bounds.grow(400.0)
	var res := Vector2i(int(height_rect.size.x / 8.0) + 1, int(height_rect.size.y / 8.0) + 1)
	var img := Image.create(res.x, res.y, false, Image.FORMAT_RF)
	for y in res.y:
		for x in res.x:
			var q := height_rect.position + Vector2(x, y) / Vector2(res - Vector2i.ONE) * height_rect.size
			img.set_pixel(x, y, Color(height(q.x, q.y), 0, 0))
	height_tex = ImageTexture.create_from_image(img)


func _axis(o0: float, i0: float, i1: float, o1: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	var x := o0
	while x < i0 - 1.0:
		a.append(x)
		x += clampf((i0 - x) * 0.3, 10.0, 160.0)
	x = i0
	while x < i1:
		a.append(x)
		x += 10.0
	x = i1
	while x < o1:
		a.append(x)
		x += clampf((x - i1) * 0.3 + 10.0, 10.0, 160.0)
	a.append(o1)
	return a


# ---------- público y boxes ----------
static var _person: ArrayMesh
static var _person_mat: ShaderMaterial


## persona sencilla (piernas, torso con brazos y cabeza); el color de la ropa va por instancia
func _person_mesh() -> ArrayMesh:
	if _person:
		return _person
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var legs := BoxMesh.new()
	legs.size = Vector3(0.3, 0.86, 0.2)
	st.append_from(legs, 0, Transform3D(Basis(), Vector3(0, 0.43, 0)))
	var torso := BoxMesh.new()
	torso.size = Vector3(0.46, 0.6, 0.24)
	st.append_from(torso, 0, Transform3D(Basis(), Vector3(0, 1.16, 0)))
	var head := SphereMesh.new()
	head.radius = 0.115
	head.height = 0.25
	head.radial_segments = 8
	head.rings = 4
	st.append_from(head, 0, Transform3D(Basis(), Vector3(0, 1.6, 0)))
	st.generate_normals()
	_person = st.commit()
	_person_mat = _shader("""
shader_type spatial;
varying float hy;
varying float rnd;
varying float staff;
void vertex(){
  hy=VERTEX.y; rnd=INSTANCE_CUSTOM.x; staff=INSTANCE_CUSTOM.z;
  // el público se mueve un poco; de vez en cuando alguno se levanta
  float t=TIME*(1.2+rnd*1.5)+rnd*40.0;
  VERTEX.y+=INSTANCE_CUSTOM.y*(0.02*sin(t)+0.25*smoothstep(0.93,1.0,sin(t*0.23+rnd*9.0)));
  VERTEX.x+=INSTANCE_CUSTOM.y*0.02*sin(t*0.7)*step(0.9,hy);
}
void fragment(){
  vec3 skin=mix(vec3(0.78,0.58,0.45),vec3(0.36,0.24,0.17),step(0.72,fract(rnd*7.3)));
  vec3 hair=mix(vec3(0.07,0.05,0.04),vec3(0.5,0.38,0.2),step(0.8,fract(rnd*3.1)));
  vec3 c=COLOR.rgb;
  if(hy<0.86) c=mix(vec3(0.07,0.08,0.12),COLOR.rgb*0.5,staff);
  else if(hy>1.47) c=hy>1.66?mix(hair,COLOR.rgb,step(0.6,fract(rnd*5.7))):skin;
  ALBEDO=c; ROUGHNESS=0.85;
}""")
	_person.surface_set_material(0, _person_mat)
	return _person


## público sentado en las gradas de una tribuna (xf es la transformación del modelo)
func _crowd(xf: Transform3D, out: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(xf.origin)
	var sc := xf.basis.get_scale().x
	var rows := 10
	var cols := int(1.76 * sc / 0.62)
	var cl := [Color(0.82, 0.1, 0.08), Color(0.9, 0.9, 0.9), Color(0.1, 0.25, 0.7), Color(0.95, 0.75, 0.1), Color(0.12, 0.12, 0.14), Color(0.1, 0.5, 0.25), Color(0.9, 0.45, 0.1), Color(0.5, 0.75, 0.9)]
	for r in rows:
		# las gradas del modelo: una rampa desde delante abajo hasta atrás arriba (coordenadas del modelo)
		var fz := 0.285 - r * 0.0495
		var fy := -0.21 + (0.30 - fz) * 0.485
		for c in cols:
			if rng.randf() > 0.82:
				continue
			var fx := -0.88 + (c + 0.5) * 1.76 / cols + rng.randf_range(-0.004, 0.004)
			var p := xf * Vector3(fx, fy, fz)
			var b := Basis(Vector3.UP, atan2(xf.basis.z.x, xf.basis.z.z) + rng.randf_range(-0.25, 0.25))
			var h := rng.randf_range(0.92, 1.08)
			# sentados: las piernas quedan dentro del escalón
			out.append([Transform3D(b.scaled(Vector3(1, h, 1)), p - Vector3(0, 0.5, 0)), cl[rng.randi() % cl.size()].lerp(Color(rng.randf(), rng.randf(), rng.randf()), 0.25), Color(rng.randf(), 1.0, 0.0)])


func _commit_people(list: Array, seated: bool) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _person_mesh()
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
		mm.set_instance_custom_data(i, list[i][2])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if seated else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)


func _commit_boxes(list: Array) -> void:
	if list.is_empty():
		return
	var bm := BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.45
	m.metallic = 0.1
	bm.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bm
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _commit_tyres(list: Array) -> void:
	if list.is_empty():
		return
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.34
	cyl.bottom_radius = 0.34
	cyl.height = 0.36
	cyl.radial_segments = 14
	cyl.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.03, 0.033)
	m.roughness = 0.8
	cyl.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cyl
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


## lo que hay delante de cada garaje: mecánicos, carros de herramientas del color del equipo, pilas de neumáticos,
## y los puestos de los ingenieros en el muro
func _pit_props(s0: float, piece: float, side: float, props: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(info.get("name", "")) + int(s0)
	var teams := [Color(0.8, 0.06, 0.05), Color(0.05, 0.2, 0.6), Color(0.95, 0.5, 0.05), Color(0.05, 0.45, 0.35), Color(0.75, 0.77, 0.8), Color(0.1, 0.1, 0.12), Color(0.9, 0.75, 0.1), Color(0.2, 0.5, 0.85), Color(0.85, 0.3, 0.55)]
	var bays := 8
	var wall_off := half_w + WALL_GAP
	for g in bays:
		var s := s0 + (g + 0.5) * piece / bays
		var col: Color = teams[(g + int(s0 / 7.0)) % teams.size()]
		var b := _facing(s, side)
		var garage := point(s, side * (wall_off + 1.0 + PIT_LANE - 1.6))
		# carro de herramientas y armario del equipo
		props.boxes.append([Transform3D(b * Basis.from_scale(Vector3(1.3, 1.0, 0.6)), garage + b.x * 1.6 + Vector3(0, 0.5, 0)), col])
		props.boxes.append([Transform3D(b * Basis.from_scale(Vector3(0.7, 1.7, 0.5)), garage - b.x * 2.1 + Vector3(0, 0.85, 0)), col.lerp(Color(0.1, 0.1, 0.1), 0.5)])
		# dos pilas de cuatro neumáticos
		for k2 in 2:
			var tp := garage - b.x * (0.6 + k2 * 0.8) + b.z * 0.5
			for h in 4:
				props.tyres.append(Transform3D(Basis(), tp + Vector3(0, 0.18 + h * 0.37, 0)))
		# mecánicos con la ropa del equipo
		for k2 in 3:
			var mp := garage + b.x * rng.randf_range(-2.4, 2.4) + b.z * rng.randf_range(0.8, 3.0)
			props.people.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), mp), col, Color(rng.randf(), 0.0, 1.0)])
		# puesto de ingenieros en el muro (cada dos garajes): mesa con techo
		# (no en la entrada ni en la salida del carril: por ahí cruzan los coches)
		var pg := pit_gaps()
		var free := pg[idx(s - 4.0)] == 0 and pg[idx(s)] == 0 and pg[idx(s + 4.0)] == 0
		if g % 2 == 0 and free:
			var wp := point(s, side * (wall_off + 1.3))
			props.boxes.append([Transform3D(b * Basis.from_scale(Vector3(3.2, 1.1, 0.9)), wp + Vector3(0, 0.55, 0)), Color(0.16, 0.17, 0.2)])
			props.boxes.append([Transform3D(b * Basis.from_scale(Vector3(3.4, 0.08, 1.5)), wp + Vector3(0, 2.4, 0)), col])
			for e in [-1.5, 1.5]:
				props.boxes.append([Transform3D(b * Basis.from_scale(Vector3(0.07, 2.4, 0.07)), wp + b.x * float(e) + Vector3(0, 1.2, 0)), Color(0.5, 0.5, 0.52)])
			for k2 in 2:
				props.people.append([Transform3D(b, wp + b.x * (k2 - 0.5) * 1.2 - b.z * 0.75), col, Color(rng.randf(), 0.0, 1.0)])


## pórtico de salida con los cinco semáforos, sobre la parrilla
func _gantry() -> void:
	var s := 7.0
	var b := _facing(s, 1.0)
	var c := point(s, 0.0)
	var wdt := half_w + 1.6
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.16, 0.17, 0.19)
	steel.metallic = 0.7
	steel.roughness = 0.4
	var parts := [[Vector3(0.3, 7.0, 0.3), -b.z * wdt + Vector3(0, 3.5, 0)], [Vector3(0.3, 7.0, 0.3), b.z * wdt + Vector3(0, 3.5, 0)], [Vector3(0.5, 0.5, wdt * 2.0), Vector3(0, 6.9, 0)], [Vector3(0.25, 0.25, wdt * 2.0), Vector3(0, 6.1, 0)], [Vector3(0.2, 1.1, 5.2), Vector3(0, 6.3, 0)]]
	for q in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = q[0]
		bm.material = steel
		mi.mesh = bm
		mi.transform = Transform3D(b, c + q[1])
		add_child(mi)
	gantry_lights.clear()
	for k2 in 5:
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.26
		sm.height = 0.52
		lamp.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.12, 0.02, 0.02)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.05, 0.02)
		m.emission_energy_multiplier = 0.0
		lamp.material_override = m
		# los semáforos miran hacia la parrilla (hacia atrás)
		lamp.position = c + b.z * (k2 - 2.0) * 0.95 + Vector3(0, 6.3, 0) - b.x * 0.16
		add_child(lamp)
		gantry_lights.append(m)


## enciende los semáforos del pórtico (n de 0 a 5)
func set_lights(n_on: int) -> void:
	for k2 in gantry_lights.size():
		gantry_lights[k2].emission_energy_multiplier = 7.0 if k2 < n_on else 0.0
