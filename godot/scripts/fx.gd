class_name Fx
extends Node3D
## Efectos: humo de neumáticos, polvo, cortina de agua detrás de los coches y lluvia.
## Humo, polvo y agua son partículas propias (un MultiMesh por tipo, actualizado aquí) para poder soltarlas desde cualquier coche;
## la lluvia y las salpicaduras son partículas de GPU que siguen a la cámara.

const MAX := {"smoke": 700, "spray": 1100}

class P:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var age := 0.0
	var life := 1.0
	var s0 := 1.0
	var s1 := 3.0
	var a0 := 0.5
	var col := Color.WHITE
	var rot := 0.0

var pools := {"smoke": [], "spray": []}
var mms := {}
var rain := 0.0
var rain_p: GPUParticles3D
var splash_p: GPUParticles3D
var follow := Vector3.ZERO
var wind := Vector3(0.8, 0, 0.4)


func _ready() -> void:
	for kind in ["smoke", "spray"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		mm.mesh = q
		mm.instance_count = MAX[kind]
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _puff_material(kind == "spray")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4096.0
		add_child(mi)
		mms[kind] = mm


static func _soft_tex(seed_v: int) -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new()
	fn.seed = seed_v
	fn.frequency = 0.05
	fn.fractal_octaves = 4
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			var nz := fn.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a) * (0.45 + 0.75 * nz)
			img.set_pixel(x, y, Color(0.85 + 0.15 * nz, 0.85 + 0.15 * nz, 0.85 + 0.15 * nz, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _puff_material(water: bool) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float water = 0.0;
void vertex(){
  // siempre de cara a la cámara, conservando el tamaño y girada según la partícula
  float sc=length(MODEL_MATRIX[0].xyz);
  float r=INSTANCE_CUSTOM.x;
  vec2 v=vec2(cos(r)*VERTEX.x-sin(r)*VERTEX.y, sin(r)*VERTEX.x+cos(r)*VERTEX.y);
  vec3 wp=MODEL_MATRIX[3].xyz+(INV_VIEW_MATRIX[0].xyz*v.x+INV_VIEW_MATRIX[1].xyz*v.y)*sc;
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(wp,1.0);
  NORMAL=(VIEW_MATRIX*vec4(INV_VIEW_MATRIX[2].xyz,0.0)).xyz;
}
void fragment(){
  vec4 t=texture(tex,UV);
  ALBEDO=COLOR.rgb*t.rgb*mix(1.0,0.85,water);
  ALPHA=t.a*COLOR.a;
  ROUGHNESS=1.0; SPECULAR=0.0;
  BACKLIGHT=vec3(0.35*(1.0-water));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", _soft_tex(5 if water else 3))
	m.set_shader_parameter("water", 1.0 if water else 0.0)
	return m


## suelta una partícula: tipo, posición, velocidad, vida, tamaño inicial y final, opacidad y color
func emit(kind: String, pos: Vector3, vel: Vector3, life: float, s0: float, s1: float, a0: float, col: Color) -> void:
	var pool: Array = pools[kind]
	if pool.size() >= MAX[kind]:
		pool.pop_front()
	var p := P.new()
	p.pos = pos
	p.vel = vel
	p.life = life
	p.s0 = s0
	p.s1 = s1
	p.a0 = a0
	p.col = col
	p.rot = randf() * TAU
	pool.append(p)


func _process(dt: float) -> void:
	for kind in pools:
		var pool: Array = pools[kind]
		var alive: Array = []
		var mm: MultiMesh = mms[kind]
		var i := 0
		for p: P in pool:
			p.age += dt
			if p.age >= p.life:
				continue
			alive.append(p)
			var f := p.age / p.life
			# el humo se frena, sube y se lo lleva el viento; el agua cae
			p.vel = p.vel * exp(-2.2 * dt) + (wind * 0.6 + Vector3.UP * (0.6 if kind == "smoke" else -1.2)) * dt
			p.pos += p.vel * dt
			var s := lerpf(p.s0, p.s1, 1.0 - (1.0 - f) * (1.0 - f))
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), p.pos))
			var a := p.a0 * (1.0 - f) * minf(1.0, p.age * 8.0)
			mm.set_instance_color(i, Color(p.col.r, p.col.g, p.col.b, a))
			mm.set_instance_custom_data(i, Color(p.rot + f * 0.6, 0, 0, 0))
			i += 1
		pools[kind] = alive
		mm.visible_instance_count = i
	if rain_p:
		rain_p.global_position = follow + Vector3.UP * 12.0
		splash_p.global_position = follow + Vector3.UP * 0.06


## lluvia: gotas que caen alrededor de la cámara y salpicaduras en el suelo
func set_rain(r: float, hi: bool) -> void:
	rain = r
	# el clima puede cambiar en carrera: las partículas se crean una vez y luego solo cambia cuántas caen
	if rain_p != null:
		rain_p.emitting = r > 0.02
		rain_p.amount_ratio = clampf(r, 0.05, 1.0)
		splash_p.emitting = r > 0.02
		splash_p.amount_ratio = clampf(r, 0.05, 1.0)
		return
	if r <= 0.0:
		return
	rain_p = GPUParticles3D.new()
	rain_p.amount_ratio = clampf(r, 0.05, 1.0)
	rain_p.amount = 7000 if hi else 2000
	rain_p.lifetime = 0.7
	rain_p.preprocess = 1.0
	rain_p.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 60, 120))
	rain_p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(40, 6, 40)
	pm.direction = Vector3(0.08, -1, 0.04)
	pm.spread = 2.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	rain_p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.78, 0.84, 0.28)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	rain_p.draw_pass_1 = q
	rain_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain_p)
	# salpicaduras: anillos que se abren en el suelo
	splash_p = GPUParticles3D.new()
	splash_p.amount_ratio = clampf(r, 0.05, 1.0)
	splash_p.amount = 2500 if hi else 700
	splash_p.lifetime = 0.35
	splash_p.preprocess = 0.5
	splash_p.local_coords = false
	splash_p.visibility_aabb = AABB(Vector3(-50, -2, -50), Vector3(100, 4, 100))
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(38, 0, 38)
	sp.gravity = Vector3.ZERO
	sp.initial_velocity_min = 0.0
	sp.initial_velocity_max = 0.0
	sp.scale_min = 0.06
	sp.scale_max = 0.16
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.2))
	curve.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = curve
	sp.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.4))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	sp.color_ramp = gt
	splash_p.process_material = sp
	var sq := QuadMesh.new()
	sq.size = Vector2(1, 1)
	sq.orientation = PlaneMesh.FACE_Y
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment(){
  float d=length(UV-0.5)*2.0;
  float ring=smoothstep(0.7,0.85,d)*(1.0-smoothstep(0.9,1.0,d));
  ALBEDO=vec3(0.85,0.88,0.92);
  ALPHA=ring*COLOR.a;
}"""
	sm.shader = sh
	sq.material = sm
	splash_p.draw_pass_1 = sq
	splash_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splash_p)
