class_name Track
extends Node3D
## Circuito: línea central, carriles y toda la geometría 3D (asfalto, pianos, grava, muros, césped, árboles y gradas).
## El trazado sale de los mismos puntos que la versión web (data/tracks.json) y se procesa igual:
## Catmull-Rom centrípeta, remuestreo cada 2 unidades y suavizado. Después se pasa a metros con U.

const U := 0.15                     # metros por unidad del juego web (un coche de 36 u mide 5,4 m)
const KERB_W := 1.1
const WALL_GAP := 11.0              # distancia del borde de la pista al muro, en metros
const KERB_K := 1.0 / 55.0          # curvatura a partir de la cual hay pianos (radio menor de 55 m)

var info: Dictionary
var n := 0
var length := 0.0                   # longitud de la línea central, en metros
var ds := 0.0                       # separación entre puntos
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
	var raw: Array = t.pts
	var sc := float(t.sc)
	var N := raw.size()
	var P: Array[Vector2] = []
	for p in raw:
		P.append(Vector2(p[0], p[1]))
	var dense := PackedVector2Array()
	for i in N:
		var p0 := P[(i - 1 + N) % N]
		var p1 := P[i]
		var p2 := P[(i + 1) % N]
		var p3 := P[(i + 2) % N]
		for j in 120:
			dense.append(_cr(p0, p1, p2, p3, j / 120.0) * sc)
	var m := dense.size()
	var cum := PackedFloat32Array()
	cum.resize(m + 1)
	cum[0] = 0.0
	for i in range(1, m + 1):
		cum[i] = cum[i - 1] + dense[i - 1].distance_to(dense[i % m])
	var total := cum[m]
	n = int(floor(total / 2.0))
	cx.resize(n)
	cy.resize(n)
	var j := 0
	for i in n:
		var s := i * total / n
		while cum[j + 1] < s:
			j += 1
		var f := (s - cum[j]) / (cum[j + 1] - cum[j])
		var q := dense[j].lerp(dense[(j + 1) % m], f)
		cx[i] = q.x
		cy[i] = q.y
	# suavizado: media de 17 puntos, tantas pasadas como diga el circuito (con sumas acumuladas)
	for it in int(t.sm):
		cx = _box(cx, 8)
		cy = _box(cy, 8)
	# a metros, con el circuito centrado en el origen
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for i in n:
		mn = Vector2(min(mn.x, cx[i]), min(mn.y, cy[i]))
		mx = Vector2(max(mx.x, cx[i]), max(mx.y, cy[i]))
	var c := (mn + mx) * 0.5
	for i in n:
		cx[i] = (cx[i] - c.x) * U
		cy[i] = (cy[i] - c.y) * U
	bounds = Rect2((mn - c) * U, (mx - mn) * U)
	nx.resize(n)
	ny.resize(n)
	ang.resize(n)
	length = 0.0
	for i in n:
		var a := (i - 1 + n) % n
		var b := (i + 1) % n
		var d := Vector2(cx[b] - cx[a], cy[b] - cy[a]).normalized()
		nx[i] = -d.y
		ny[i] = d.x
		var e := Vector2(cx[b] - cx[i], cy[b] - cy[i])
		ang[i] = atan2(e.y, e.x)
		length += Vector2(cx[b] - cx[i], cy[b] - cy[i]).length()
	ds = length / n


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
	k.resize(n)
	for i in n:
		var p := (i - 1 + n) % n
		k[i] = wrapf(ang[i] - ang[p], -PI, PI) / ds
	for p in 3:
		k = _box(k, 4)


func _zones() -> void:
	# rectas de más de 39 m (260 u): ahí se puede cambiar de carril
	zone.resize(n)
	zone.fill(0)
	var run := 0
	for i in 2 * n:
		var j := i % n
		if absf(k[j]) < 1.0 / (1500.0 * U):
			run += 1
		else:
			if run * ds >= 260.0 * U:
				for q in range(1, mini(run, n) + 1):
					zone[(i - q + 2 * n) % n] = 1
			run = 0


# ---------- consultas ----------
func idx(s: float) -> int:
	return int(fposmod(s, length) / ds) % n


func point(s: float, l: float) -> Vector3:
	var f := fposmod(s, length) / ds
	var i := int(f) % n
	var b := (i + 1) % n
	var t := f - floorf(f)
	var x := lerpf(cx[i], cx[b], t) + lerpf(nx[i], nx[b], t) * l
	var y := lerpf(cy[i], cy[b], t) + lerpf(ny[i], ny[b], t) * l
	return Vector3(x, 0.0, y)


func heading(s: float) -> float:
	var f := fposmod(s, length) / ds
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
				verts.append(Vector3(cx[j] + nx[j] * l, ya if side == 0 else yb, cy[j] + ny[j] * l))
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


func _meshes() -> void:
	var noise_big := _noise_tex(0.012, 7)
	var noise_fine := _noise_tex(0.09, 11, 256)

	# --- césped: franjas de corte y manchas
	var grass := _shader("""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float a=texture(nb,wp.xz*0.004).r, b=texture(nf,wp.xz*0.35).r, c=texture(nb,wp.xz*0.03).r;
  float stripe=step(0.5,fract((wp.x*0.8+wp.z*0.6)/14.0));
  vec3 g=mix(vec3(0.16,0.27,0.09),vec3(0.27,0.37,0.13),a);
  g*=0.92+0.12*stripe; g*=0.85+0.3*b; g=mix(g,vec3(0.33,0.33,0.16),smoothstep(0.62,0.8,c)*0.35);
  ALBEDO=g; ROUGHNESS=0.95; SPECULAR=0.2;
}""")
	grass.set_shader_parameter("nb", noise_big)
	grass.set_shader_parameter("nf", noise_fine)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = bounds.size + Vector2(500, 500)
	ground.mesh = pm
	ground.position = Vector3(bounds.get_center().x, -0.03, bounds.get_center().y)
	ground.material_override = grass
	add_child(ground)

	# --- asfalto: grano, goma en los carriles, líneas blancas, parrilla y línea de meta
	var asph := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
uniform float hw;
uniform float lanes[4];
uniform int nl;
uniform float len;
uniform float grid0;
uniform float gridsp;
uniform int gridn;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float s=UV.x, l=UV.y;
  float a=texture(nb,wp.xz*0.02).r, b=texture(nf,wp.xz*0.9).r, c=texture(nf,wp.xz*0.11).r;
  vec3 col=vec3(0.205,0.21,0.22)*(0.86+0.28*a)*(0.88+0.24*b);
  float rub=0.0;
  for(int i=0;i<4;i++){ if(i<nl){ rub=max(rub,1.0-smoothstep(0.25,1.05,abs(l-lanes[i]))); } }
  col*=1.0-0.33*rub*(0.55+0.45*c);
  float ea=abs(l);
  float edge=step(hw-0.42,ea)*step(ea,hw-0.12);
  col=mix(col,vec3(0.86,0.86,0.84)*(0.9+0.1*b),edge);
  // línea de meta a cuadros
  float d=min(s,len-s);
  if(d<0.9){ float ch=mod(floor(s/0.45+len)+floor((l+hw)/0.45),2.0); col=mix(vec3(0.92),vec3(0.05),ch); }
  // cajones de parrilla: una marca en «[» por coche, alternando lados
  float back=len-s;
  if(back>0.0 && back<grid0+float(gridn)*gridsp){
    float kk=floor((back-grid0+gridsp*0.5)/gridsp);
    if(kk>=0.0 && kk<float(gridn)){
      float side=mod(kk,2.0)<0.5?-1.0:1.0;
      float lc=side*lanes[nl-1];
      float y0=grid0+kk*gridsp-2.9;
      float bar=step(abs(back-y0),0.12)*step(abs(l-lc),1.25);
      float leg=step(abs(abs(l-lc)-1.25),0.12)*step(y0-0.12,back)*step(back,y0+1.1);
      col=mix(col,vec3(0.9),max(bar,leg));
    }
  }
  ALBEDO=col;
  ROUGHNESS=clamp(0.86-0.22*rub+0.08*b,0.4,1.0);
  SPECULAR=0.38;
}""")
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
	_ribbon(_const(-half_w), _const(half_w), 0.0, 0.0, asph)

	# --- pianos: donde la curva es cerrada, a los dos lados, con franjas rojas y blancas
	var kerb := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float st=step(0.5,fract(UV.x/2.2));
  vec3 col=mix(vec3(0.78,0.06,0.05),vec3(0.9,0.9,0.88),st);
  col*=0.85+0.2*texture(nf,wp.xz*0.8).r;
  ALBEDO=col; ROUGHNESS=0.55; SPECULAR=0.45;
}""")
	kerb.set_shader_parameter("nf", noise_fine)
	var km := PackedByteArray()
	km.resize(n)
	km.fill(0)
	for i in n:
		if absf(k[i]) > KERB_K:
			for d in range(-14, 15):
				km[(i + d + n) % n] = 1
	var in_a := _const(-half_w - KERB_W)
	var in_b := _const(-half_w)
	_ribbon(in_a, in_b, 0.035, 0.035, kerb, km)
	_ribbon(_const(half_w), _const(half_w + KERB_W), 0.035, 0.035, kerb, km)

	# --- escapatorias: grava por fuera de las curvas cerradas, asfalto pintado en el resto
	var grav := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float b=texture(nf,wp.xz*2.2).r, a=texture(nb,wp.xz*0.05).r;
  ALBEDO=vec3(0.62,0.55,0.42)*(0.78+0.35*b)*(0.9+0.15*a); ROUGHNESS=1.0; SPECULAR=0.1;
}""")
	grav.set_shader_parameter("nf", noise_fine)
	grav.set_shader_parameter("nb", noise_big)
	var run := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float b=texture(nf,wp.xz*0.9).r;
  ALBEDO=vec3(0.25,0.26,0.28)*(0.85+0.25*b); ROUGHNESS=0.9; SPECULAR=0.3;
}""")
	run.set_shader_parameter("nf", noise_fine)
	for side: float in [-1.0, 1.0]:
		var gm := PackedByteArray()
		gm.resize(n)
		var rm := PackedByteArray()
		rm.resize(n)
		for i in n:
			var outside: bool = signf(k[i]) == -side and absf(k[i]) > KERB_K * 0.7
			gm[i] = 1 if outside else 0
		gm = _dilate(gm, 22)
		for i in n:
			rm[i] = 0 if gm[i] == 1 else 1
		var edge := _const(side * half_w)
		var a1 := _safe(side * (half_w + WALL_GAP))
		var mid := _safe(side * (half_w + 2.6))
		# franja de asfalto de 2,6 m pegada a la pista en todas partes (los pianos van encima) y grava por fuera de las curvas
		_ribbon(edge, mid, 0.008, 0.008, run)
		_ribbon(mid, a1, 0.012, 0.012, grav, gm)

	# --- muros con paneles de publicidad
	var wall := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
void fragment(){
  float p=floor(UV.x/12.0);
  float h=fract(sin(p*12.9898)*43758.5453);
  vec3 c1=h<0.25?vec3(0.06,0.18,0.55):h<0.5?vec3(0.85,0.12,0.08):h<0.75?vec3(0.95,0.75,0.1):vec3(0.08,0.5,0.25);
  float band=step(0.35,fract(UV.x/12.0))*step(fract(UV.x/12.0),0.65);
  vec3 col=mix(c1,vec3(0.95),band*0.85);
  col*=0.9+0.1*texture(nf,UV*0.3).r;
  ALBEDO=col; ROUGHNESS=0.6;
}""")
	wall.set_shader_parameter("nf", noise_fine)
	for side: float in [-1.0, 1.0]:
		_wall(_safe(side * (half_w + WALL_GAP)), 1.1, wall)

	_trees()
	_stands()


func _dilate(m: PackedByteArray, r: int) -> PackedByteArray:
	var o := PackedByteArray()
	o.resize(n)
	o.fill(0)
	for i in n:
		if m[i] == 1:
			for d in range(-r, r + 1):
				o[(i + d + n) % n] = 1
	return o


func _wall(off: PackedFloat32Array, h: float, mat: Material) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	var st := 3
	var i := 0
	while i <= n:
		var j := i % n
		var p := Vector3(cx[j] + nx[j] * off[j], 0.0, cy[j] + ny[j] * off[j])
		var b := verts.size()
		verts.append(p)
		verts.append(p + Vector3(0, h, 0))
		uvs.append(Vector2(i * ds, 0))
		uvs.append(Vector2(i * ds, 1))
		if b >= 2:
			ids.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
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


func _trees() -> void:
	var cell := 30.0
	var grid := {}
	for i in range(0, n, 2):
		var p := Vector2(cx[i], cy[i])
		var key := Vector2i(floori(p.x / cell), floori(p.y / cell))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(info.get("name", ""))
	var pts: Array[Transform3D] = []
	var area := bounds.grow(120.0)
	var tries := 0
	while pts.size() < 900 and tries < 9000:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		# los árboles se agrupan en bosquecillos
		if rng.randf() < 0.55 and pts.size() > 0:
			var o: Transform3D = pts[rng.randi() % pts.size()]
			p = Vector2(o.origin.x, o.origin.z) + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9))
		if _near_track(p, half_w + WALL_GAP + 8.0, grid, cell):
			continue
		var s := rng.randf_range(0.8, 1.5)
		var b := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.1), s))
		pts.append(Transform3D(b, Vector3(p.x, 0, p.y)))
	var canopy := SphereMesh.new()
	canopy.radius = 3.2
	canopy.height = 5.2
	canopy.radial_segments = 10
	canopy.rings = 6
	var tm := _shader("""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D nf : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying float hue;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; hue=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(12.9898,78.233)))*43758.5453); VERTEX.y+=2.8; }
void fragment(){
  float b=texture(nf,wp.xz*0.55+wp.y*0.3).r;
  vec3 c=mix(vec3(0.08,0.2,0.06),vec3(0.2,0.33,0.1),hue);
  ALBEDO=c*(0.55+0.7*b); ROUGHNESS=0.95; SPECULAR=0.15;
}""")
	tm.set_shader_parameter("nf", _noise_tex(0.08, 23, 256))
	canopy.material = tm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = canopy
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, pts[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _stands() -> void:
	# tribuna a lo largo de la recta de meta, por el lado de fuera, y edificio de boxes enfrente
	var mat := _shader("""
shader_type spatial;
render_mode cull_disabled;
void fragment(){
  vec2 c=floor(UV*vec2(90.0,14.0));
  float h=fract(sin(dot(c,vec2(12.9898,78.233)))*43758.5453);
  vec3 seat=vec3(0.75,0.78,0.82);
  vec3 ppl=h<0.2?vec3(0.85,0.1,0.1):h<0.35?vec3(0.95,0.85,0.2):h<0.5?vec3(0.1,0.3,0.8):h<0.62?vec3(0.95):vec3(0.25,0.22,0.2);
  ALBEDO=mix(seat,ppl,step(0.18,h)); ROUGHNESS=0.8;
}""")
	var roof := StandardMaterial3D.new()
	roof.albedo_color = Color(0.82, 0.84, 0.88)
	roof.roughness = 0.4
	roof.metallic = 0.5
	var pit := StandardMaterial3D.new()
	pit.albedo_color = Color(0.9, 0.9, 0.92)
	pit.roughness = 0.5
	var s0 := length - 60.0
	for side: float in [1.0, -1.0]:
		var off: float = side * (half_w + WALL_GAP + 9.0)
		var tribune: bool = side > 0
		var span := 120.0
		var s := s0
		while s < s0 + span:
			var p := point(s + 6.0, off)
			var h := heading(s + 6.0)
			var node := MeshInstance3D.new()
			var bm := BoxMesh.new()
			if tribune:
				bm.size = Vector3(12.2, 6.0, 12.0)
				node.material_override = mat
			else:
				bm.size = Vector3(12.2, 7.0, 14.0)
				node.material_override = pit
			node.mesh = bm
			node.position = p + Vector3(0, bm.size.y * 0.5, 0)
			node.rotation.y = -h
			add_child(node)
			if tribune:
				var r := MeshInstance3D.new()
				var rb := BoxMesh.new()
				rb.size = Vector3(12.2, 0.3, 7.0)
				r.mesh = rb
				r.material_override = roof
				r.position = p + Vector3(0, 7.5, 0) + Vector3(nx[idx(s)], 0, ny[idx(s)]) * side * 3.0
				r.rotation.y = -h
				add_child(r)
			s += 12.2
