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
var asphalt_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var tree_count := 1400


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
  g=mix(g,lum*vec3(0.62,1.25,0.38),0.6);
  AO=texture(ga,p/2.5).r;
  // franjas de corte que cambian de tono con la dirección del césped
  float stripe=step(0.5,fract((p.x*0.8+p.y*0.6)/11.0));
  g*=0.85+0.2*stripe;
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
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = bounds.size + Vector2(2400, 2400)
	ground.mesh = pm
	ground.position = Vector3(bounds.get_center().x, -0.03, bounds.get_center().y)
	ground.material_override = grass
	add_child(ground)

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
  vec3 col=tex*1.15*(0.85+0.15*a)*(0.93+0.14*patch);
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
  vec3 col=mix(vec3(0.62,0.04,0.03),vec3(0.86,0.86,0.84),st);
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
	var run := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ac : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D an : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nb : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  vec2 p=wp.xz;
  vec3 c=texture(ac,p/2.0+0.21).rgb*(0.9+0.2*texture(nb,p*0.03).r);
  // tierra y polvo que se acumulan en el borde exterior
  float out_=smoothstep(1.6,2.6,abs(UV.y)-0.0);
  ALBEDO=mix(c,c*vec3(1.15,1.05,0.85),out_*0.35);
  NORMAL_MAP=texture(an,p/2.0).rgb;
  ROUGHNESS=0.88; SPECULAR=0.4;
}""")
	run.set_shader_parameter("ac", _tex("escapatoria_color"))
	run.set_shader_parameter("an", _tex("escapatoria_normal"))
	run.set_shader_parameter("nb", noise_big)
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
		_ribbon(edge, mid, 0.008, 0.008, run)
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
		_wall(off, 1.1, wall, 0.0)
		_wall(off, 3.2, fence, 1.1, 2)
		_posts(off, post)

	_trees()
	_stands()
	_boards()
	_tyre_walls()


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


func _wall(off: PackedFloat32Array, h: float, mat: Material, y0 := 0.0, st := 3) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	var i := 0
	while i <= n:
		var j := i % n
		var p := Vector3(cx[j] + nx[j] * off[j], y0, cy[j] + ny[j] * off[j])
		var b := verts.size()
		verts.append(p)
		verts.append(p + Vector3(0, h, 0))
		uvs.append(Vector2(i * ds, 0) if y0 == 0.0 else Vector2(i * ds, 0) / 1.0)
		uvs.append(Vector2(i * ds, 1) if y0 == 0.0 else Vector2(i * ds, h))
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


func _posts(off: PackedFloat32Array, mat: Material) -> void:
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
		xs.append(Transform3D(Basis(), Vector3(cx[i] + nx[i] * off[i], 2.15, cy[i] + ny[i] * off[i])))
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
	while pts.size() < tree_count and tries < tree_count * 12:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		# los árboles se agrupan en bosquecillos
		if rng.randf() < 0.7 and pts.size() > 0:
			var o: Transform3D = pts[rng.randi() % pts.size()]
			p = Vector2(o.origin.x, o.origin.z) + Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
		if _near_track(p, half_w + WALL_GAP + 9.0, grid, cell):
			continue
		var s := rng.randf_range(0.75, 1.45)
		var b := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s))
		pts.append(Transform3D(b, Vector3(p.x, 0, p.y)))
	# árboles de verdad (roble, pino y pino piñonero) renderizados desde sus modelos 3D, en tres planos cruzados
	var kinds := [["arbol", 9.5], ["pino", 15.0], ["pinonero", 13.0]]
	var lists: Array = [[], [], []]
	for t in pts:
		var r := rng.randf()
		lists[0 if r < 0.45 else (1 if r < 0.75 else 2)].append(t)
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
	for side: float in [1.0, -1.0]:
		var tribune: bool = side > 0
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
			var p := point(s + piece * 0.5, side * (half_w + WALL_GAP + 2.5 + depth * 0.5))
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
			s += piece + 1.0
			count += 1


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
	for side: float in [-1.0, 1.0]:
		var off := _safe(side * (half_w + WALL_GAP + 1.6))
		var s := rng.randf_range(10.0, 60.0)
		while s < length - 90.0:
			var b := _facing(s, side)
			var i := idx(s)
			var p := Vector3(cx[i] + nx[i] * off[i], 0, cy[i] + ny[i] * off[i])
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
		var step := maxi(1, int(round(0.64 / ds)))
		for row in 2:
			var off := side * (half_w + WALL_GAP - 0.35 - row * 0.6)
			for i in range(0, n, step):
				if gm[i] == 1:
					xs.append(Transform3D(Basis(), Vector3(cx[i] + nx[i] * off, 0.42, cy[i] + ny[i] * off)))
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
