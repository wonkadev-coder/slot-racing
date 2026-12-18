class_name Race
extends Node3D
## Simulación de la carrera, con la misma idea que la versión web: cada coche va por su carril (como en un scalextric),
## mantener pulsado acelera, soltar levanta, y si entras en una curva más rápido de lo que agarra el coche, derrapas
## y al final te sales. Se cambia de carril en las rectas si hay hueco. Todas las medidas, en metros (U = 0,15 m por unidad web).

signal finished(order: Array)
signal msg(text: String, dur: float)   # avisos para la interfaz (safety car, abandonos)

const U := Track.U
const ACC := 2.2
const FLOOR_K := 0.3            # sin acelerar, el coche no baja de este porcentaje de la punta
const LT := 0.6                 # duración del cambio de carril, en segundos
const DRAFT := 170.0 * U        # distancia a la que empieza el rebufo
const LVL := {-1: [0.95, 0.97], 0: [0.9, 0.94], 1: [0.93, 0.975], 2: [0.955, 0.99]}
# modelo de cada categoría (si falta, se usa otro parecido hasta tenerlo)
const MODELS := {"f1": "f1", "f4": "f4", "indy": "indy", "gt": "gt", "kart": "kart"}

# prestaciones de la categoría (se rellenan en setup con data/classes.json, pasadas a metros)
var cls: Dictionary
var VMAX := 300.0 * U
var AMAX := 240.0 * U
var REL := 300.0 * U            # deceleración al soltar
var SLIDE := 2.2                # pérdida de velocidad derrapando
var AERO := 0.10
var TOL := 0.75                 # cuánto perdona un derrape antes de salirte
var KACC := 1.0
var CLEN := 38.0 * U            # largo de coche para el tráfico
var CAR_LEN := 5.4              # largo del modelo en pantalla, en metros
var solo := false
var fx: Fx                      # humo, polvo y agua (lo pone main)
var wet := 0.0                  # pista mojada: 0 seca, 1 empapada

var track: Track
var cars: Array = []
var me: Car
var phase := "grid"             # grid · lights · race · done
var lights_t := 0.0
var lights_go := 4.0
var race_t := 0.0
var laps := 5
var finish_order: Array = []
var auto_me := false            # para pruebas: tu coche conduce solo
var gas := false
var vlim := []                  # velocidad límite por carril y punto (para la IA)
var car_scene: PackedScene
var cine := true                # los coches son imágenes calculadas con calidad de cine (vista desde arriba)
var sun_dir := Vector3(0.4, 0.74, -0.54)   # hacia el sol (lo pone main)
var overcast := false
var light_level := 1.0

# ---------- safety car (igual que en la web) ----------
# sc_ph: 0 sale de boxes y alcanza al líder · 1 fila detrás · 2 entra esta vuelta · 3 relanzada
const PIT_IN := -90.0           # entrada de boxes (metros antes de la meta), por el lado de los boxes
const PIT_OUT := 60.0           # salida de boxes, después de la meta
const PIT_SIDE := -1.0          # los boxes están a la izquierda de la recta
var sc_on := false
var sc_mode := "sc"             # sc · vsc (virtual)
var sc_ph := 0
var sc_t := 0.0
var sc_n := 0
var sc_vis := false
var sc_s := 0.0
var sc_lat := 0.0
var sc_v := 0.0                 # ritmo del safety car en recta
var sc_cur := 0.0               # velocidad real (frena en las curvas)
var sc_dist := 0.0
var sc_dur := 0.0
var sc_pitd := -1.0
var sc_t3 := 0.0
var sc_go := 0.0
var sc_end := false
var sc_green := false
var sc_node: Node3D
var sc_bar: Array = []          # las dos mitades de la barra de luces y sus focos
var force_sc := -1.0            # pruebas: sale el safety car en ese segundo de carrera
var force_mode := ""


class Car:
	extends RefCounted
	var name := ""
	var tag := ""
	var team := 0
	var color := Color.RED
	var color2 := Color.BLACK
	var is_me := false
	var s := 0.0                # distancia recorrida en la vuelta actual
	var lap := 0
	var lane := 0
	var lat := 0.0
	var lat0 := 0.0             # carril de partida del cambio
	var chg := 0.0              # progreso del cambio de carril (0 = sin cambio)
	var v := 0.0
	var kv := 1.0               # motor
	var ka := 1.0               # agarre
	var margin := 0.97          # lo cerca del límite que va la IA
	var state := "slot"         # slot · off
	var off_t := 0.0
	var off_vel := Vector2.ZERO
	var off_pos := Vector3.ZERO
	var off_yaw := 0.0
	var spin := 0.0
	var load := 0.0
	var over := 0.0
	var sliding := false
	var slip := 0.0
	var lap_t0 := 0.0
	var last := 0.0
	var best := 0.0
	var done := false
	var finish_t := 0.0
	var node: Node3D
	var yaw := 0.0
	var want := 0
	var want_t := 0.0
	var react := 0.0
	var wheels: Array = []      # [nodo, posición del buje, delantera]
	var wheel_r := 0.35
	var wspin := 0.0
	var steer := 0.0
	var scv := -1.0             # tope de velocidad con safety car (-1 = sin tope)
	var in_train := false
	var sc_free := false
	var why := ""               # motivo del abandono

	func total(len: float) -> float:
		return lap * len + s


## cfg: track, cls, team, laps, diff (-1 solo · 0 fácil · 1 normal · 2 difícil), grid (-1 clasificación · posición 0..)
func setup(t: Track, cfg: Dictionary) -> void:
	track = t
	cls = Game.cls(int(cfg.get("cls", 0)))
	VMAX = float(cls.vmax) * U
	AMAX = float(cls.amax) * U
	SLIDE = float(cls.sl)
	AERO = float(cls.aero)
	TOL = float(cls.tol)
	KACC = float(cls.acc) / 1.25
	REL = 300.0 * U * float(cls.brk) / 1.3
	CLEN = float(cls.clen) * U
	CAR_LEN = 5.4 * float(cls.clen) / 38.0
	wet = 1.0 if cfg.get("rain", false) else 0.0
	if wet > 0.0:
		AMAX *= 0.8
		VMAX *= 0.97
	var diff := int(cfg.get("diff", 1))
	solo = diff < 0
	laps = 9999 if solo else int(cfg.get("laps", 5))
	cine = cine and not sprite_meta(MODELS[cls.id]).is_empty()
	if not cine:
		car_scene = load(model_path(cls.id))
	var ci := int(cfg.get("cls", 0))
	var me_team := int(cfg.get("team", 0))
	var teams: Array = Game.team_list(ci)
	var sp: int = Game.SPT[cls.id]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lv: Array = LVL[diff]
	var grid: Array = []
	for ti in teams.size():
		var tm: Dictionary = teams[ti]
		var dl: Array = Game.team_drivers(ci, ti)
		for d in sp:
			var mine: bool = ti == me_team and d == 0
			if solo and not mine:
				continue
			var c := Car.new()
			c.team = ti
			var dv: Array = dl[d] if d < dl.size() else ["Piloto", 20, 75, 75, 75, 75]
			c.name = String(dv[0])
			c.tag = c.name.substr(0, 3).to_upper()
			c.color = Color(tm.col)
			c.color2 = Color(tm.c2)
			var cr: Array = tm.car
			c.kv = 0.985 + 0.006 * float(cr[0]) + rng.randf_range(-0.004, 0.004)
			c.ka = 0.985 + 0.005 * (float(cr[1]) + float(cr[2])) * 0.5
			# el piloto cuenta: los mejores van más cerca del límite
			c.margin = clampf(rng.randf_range(lv[0], lv[1]) + (Game.drv_avg(dv) - 85) * 0.0015, 0.86, 0.995)
			c.react = rng.randf_range(0.1, 0.35)
			if mine:
				c.is_me = true
				c.name = "Tú"
				c.tag = "TÚ"
				me = c
			grid.append(c)
	# parrilla: los mejores coches y pilotos delante (como una clasificación rápida) o el puesto que hayas elegido
	grid.sort_custom(func(a: Car, b: Car): return a.kv + a.ka + a.margin * 0.6 > b.kv + b.ka + b.margin * 0.6)
	var gpos := int(cfg.get("grid", -1))
	if gpos >= 0:
		grid.erase(me)
		grid.insert(mini(gpos, grid.size()), me)
	cars = grid
	var nlane := track.nl
	for i in cars.size():
		var c: Car = cars[i]
		c.lane = 0 if i % 2 == 0 else nlane - 1
		c.lat = track.lat[c.lane]
		c.s = track.length - (14.0 * U * 2.0 + i * 30.0 * U * 1.6 * float(cls.clen) / 38.0)
		c.lap = -1
		c.node = _make_car_node(c)
		add_child(c.node)
	_build_limits()
	if not solo:
		_make_sc()
	_place_all(0.0)


func _make_car_node(c: Car) -> Node3D:
	if cine:
		var sp := build_sprite(MODELS[cls.id], c.color, c.color2, CAR_LEN)
		var lp := "res://assets/decoraciones/%s-%d.png" % [cls.id, c.team]
		if ResourceLoader.exists(lp):
			set_livery(sp, load(lp))
		return sp
	var n := build_car(car_scene, c.color, c.color2, CAR_LEN)
	c.wheels = n.get_meta("wheels", [])
	c.wheel_r = n.get_meta("wheel_r", 0.35)
	return n


static func model_path(id: String) -> String:
	var path := "res://assets/%s.glb" % id
	return path if ResourceLoader.exists(path) else "res://assets/%s.glb" % MODELS[id]


static var _spr_sh: Shader
static var _spr_meta := {}


static func sprite_meta(id: String) -> Dictionary:
	if not _spr_meta.has(id):
		var f := FileAccess.open("res://assets/cine/%s.json" % id, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_spr_meta[id] = d if d is Dictionary else {}
	return _spr_meta[id]


## coche como imagen calculada de antemano con calidad de cine (Blender Cycles), vista desde arriba:
## una imagen por cada rumbo del sol respecto al coche, con su sombra, y la pintura teñida con los colores del equipo
static func build_sprite(id: String, col: Color, col2: Color, car_len: float) -> Node3D:
	if not _spr_sh:
		_spr_sh = Shader.new()
		_spr_sh.code = """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D ta : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tb : source_color, hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform float ang = 0.0;        // rumbo del sol visto desde el coche, en vueltas
uniform float n = 32.0;
uniform vec2 grid = vec2(6.0, 6.0);
uniform float gain = 5.0;
uniform float cover = 0.0;      // cielo cubierto (lluvia): la imagen sin sol
uniform float level = 1.0;
uniform sampler2D liv : source_color, filter_linear_mipmap, repeat_disable;   // decoración del equipo vista desde arriba
uniform float use_liv = 0.0;
uniform vec4 lrect = vec4(0.0,0.0,1.0,1.0);   // de la imagen del coche a la imagen de la decoración
vec2 fuv(float i, vec2 uv){ return (vec2(mod(i,grid.x), floor(i/grid.x)) + uv) / grid; }
void fragment(){
  float f=fract(ang)*n;
  float i0=floor(f), k=f-i0;
  float i1=mod(i0+1.0,n);
  if(cover>0.5){ i0=n; i1=n; }
  vec2 u0=fuv(i0,UV), u1=fuv(i1,UV);
  vec4 a=mix(texture(ta,u0),texture(ta,u1),k);
  vec3 b=mix(texture(tb,u0).rgb,texture(tb,u1).rgb,k);
  vec3 lt=mix(vec3(1.0,0.96,0.9),vec3(0.92,0.96,1.0),cover);
  // la pintura real refleja menos luz que el color puro del equipo: así no se quema ni se lava con el sol
  vec3 paint=c1.rgb*b.r+c2.rgb*b.g;
  if(use_liv>0.5) paint=texture(liv,lrect.xy+UV*lrect.zw).rgb*(b.r+b.g);
  ALBEDO=min((a.rgb+paint*lt*0.68)*gain*level,vec3(4.5));
  ALPHA=a.a;
}"""
	var md := sprite_meta(id)
	var root := Node3D.new()
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(float(md.fw), float(md.fh)) * car_len
	q.mesh = pm
	q.position = Vector3(float(md.get("cx", 0.0)) * car_len, 0.2, float(md.get("cz", 0.0)) * car_len)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = _spr_sh
	m.set_shader_parameter("ta", load("res://assets/cine/%s_a.png" % id))
	if md.get("paint", false):
		m.set_shader_parameter("tb", load("res://assets/cine/%s_b.png" % id))
	m.set_shader_parameter("c1", col)
	m.set_shader_parameter("c2", col2)
	m.set_shader_parameter("n", float(md.n))
	m.set_shader_parameter("grid", Vector2(float(md.cols), float(md.rows)))
	m.set_shader_parameter("gain", float(md.gain))
	q.material_override = m
	root.add_child(q)
	root.set_meta("mat", m)
	root.set_meta("md", md)
	root.set_meta("h", float(md.get("h", 0.25)) * car_len)
	return root


## decoración del equipo (la misma imagen que usa la web, vista desde arriba: 40 × 20 unidades con el coche de 37 de largo)
static func set_livery(n: Node3D, tex: Texture2D) -> void:
	var m: ShaderMaterial = n.get_meta("mat", null)
	if m == null or tex == null:
		return
	var md: Dictionary = n.get_meta("md")
	var k := float(md.get("L", 1.903)) * 18.5      # unidades de la decoración por largo de coche
	var cx := float(md.get("cx", 0.0)) * k
	var cz := float(md.get("cz", 0.0)) * k
	var w := float(md.fw) * k
	var h := float(md.fh) * k
	m.set_shader_parameter("liv", tex)
	m.set_shader_parameter("use_liv", 1.0)
	m.set_shader_parameter("lrect", Vector4((cx - w * 0.5 + 20.0) / 40.0, (cz - h * 0.5 + 10.0) / 20.0, w / 40.0, h / 20.0))


## el rumbo del sol visto desde el coche elige la imagen que toca
func _sprite_light(n: Node3D) -> void:
	var m: ShaderMaterial = n.get_meta("mat", null)
	if m == null:
		return
	var l := n.global_transform.basis.inverse() * sun_dir
	m.set_shader_parameter("ang", atan2(-l.z, l.x) / TAU)
	m.set_shader_parameter("cover", 1.0 if overcast else 0.0)
	m.set_shader_parameter("level", light_level)


## coche con la decoración del equipo (también lo usa el menú)
static func build_car(scene: PackedScene, col: Color, col2: Color, car_len: float) -> Node3D:
	var root := Node3D.new()
	var model: Node3D = scene.instantiate()
	# el modelo va con el morro hacia -X: se escala al largo de la categoría y se apoya en el suelo
	var box := _aabb(model, Transform3D.IDENTITY)
	var sc := car_len / maxf(0.1, box.size.x)
	model.scale = Vector3(sc, sc, sc)
	model.position.y = -box.position.y * sc
	root.add_child(model)
	# ruedas sueltas (rueda_di, rueda_dd, rueda_ti, rueda_td) para que giren
	var wl: Array = []
	var wr := 0.35
	for w in model.find_children("rueda_*", "", true, false):
		var wn := w as Node3D
		wl.append([wn, wn.position, wn.position.x < 0.0])
		if wn is MeshInstance3D:
			wr = (wn as MeshInstance3D).mesh.get_aabb().size.y * 0.5 * sc
	root.set_meta("wheels", wl)
	root.set_meta("wheel_r", wr)
	# sombra de contacto bajo el coche: lo «pega» al asfalto aunque la sombra del sol caiga hacia otro lado
	var blob := MeshInstance3D.new()
	var bq := PlaneMesh.new()
	bq.size = Vector2(car_len * 1.12, box.size.z * sc * 1.25)
	blob.mesh = bq
	blob.position.y = 0.02
	blob.material_override = _contact_mat()
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(blob)
	# decoración por zonas del propio modelo (coordenadas del modelo: X largo con el morro en -X, Y alto, Z ancho)
	var body := ShaderMaterial.new()
	body.shader = _livery_shader()
	body.set_shader_parameter("c1", col)
	body.set_shader_parameter("c2", col2)
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color(0.05, 0.055, 0.06)
	carbon.roughness = 0.45
	carbon.metallic = 0.2
	var tyre := StandardMaterial3D.new()
	tyre.albedo_color = Color(0.035, 0.035, 0.038)
	tyre.roughness = 0.78
	var rim := StandardMaterial3D.new()
	rim.albedo_color = col2.lerp(Color(0.12, 0.12, 0.13), 0.4)
	rim.metallic = 0.8
	rim.roughness = 0.3
	var mats := {"body": body, "carbon": carbon, "tyre": tyre, "rim": rim}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for si in m.mesh.get_surface_count():
			var orig := m.mesh.surface_get_material(si)
			var key := orig.resource_name if orig else "body"
			if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture:
				# modelo con sus propias texturas: la pintura blanca toma los colores del equipo
				m.set_surface_override_material(si, _textured(orig, col, col2, key != "carroceria"))
			elif mats.has(key) or orig == null:
				m.set_surface_override_material(si, mats.get(key, body))
	return root


static var _contact: ShaderMaterial


static func _contact_mat() -> ShaderMaterial:
	if not _contact:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_back, fog_disabled;
void fragment(){
  vec2 d=abs(UV-0.5)*2.0;
  float m=(1.0-smoothstep(0.45,0.95,d.x))*(1.0-smoothstep(0.25,0.95,d.y));
  ALBEDO=vec3(1.0-0.62*m);
}"""
		_contact = ShaderMaterial.new()
		_contact.shader = sh
	return _contact


static var _tex_sh: Shader


## material de un modelo texturizado (color, metal/rugosidad y relieve originales) con la decoración del equipo
static func _textured(src: StandardMaterial3D, col: Color, col2: Color, wheel: bool) -> ShaderMaterial:
	if not _tex_sh:
		_tex_sh = Shader.new()
		_tex_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_nrm = false;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform float paint = 1.0;
varying vec3 lp;
void vertex(){ lp=VERTEX; }
void fragment(){
  vec3 t=texture(alb,UV).rgb;
  vec4 o=texture(orm,UV);
  float l=dot(t,vec3(0.2126,0.7152,0.0722));
  float sat=max(t.r,max(t.g,t.b))-min(t.r,min(t.g,t.b));
  // zonas blancas o gris claro sin color: es la pintura que cambia con el equipo
  float pm=paint*smoothstep(0.22,0.5,l)*(1.0-smoothstep(0.06,0.16,sat));
  float stripe=step(abs(lp.z),0.035)*step(lp.x,0.7)*step(0.0,lp.y);
  float wing=clamp(step(lp.x,-0.82)+step(0.82,lp.x),0.0,1.0);
  vec3 tc=mix(c1.rgb,c2.rgb,max(stripe,wing*0.85));
  vec3 painted=tc*clamp(l/0.75,0.35,1.15);
  ALBEDO=mix(t,painted,pm);
  float rough=o.g, metal=o.b;
  ROUGHNESS=mix(rough,0.28,pm);
  METALLIC=mix(metal,0.45,pm);
  CLEARCOAT=pm;
  CLEARCOAT_ROUGHNESS=0.05;
  if(has_nrm) NORMAL_MAP=texture(nrm,UV).rgb;
}"""
	var m := ShaderMaterial.new()
	m.shader = _tex_sh
	m.set_shader_parameter("alb", src.albedo_texture)
	var orm_t: Texture2D = src.roughness_texture if src.roughness_texture else src.metallic_texture
	if orm_t:
		m.set_shader_parameter("orm", orm_t)
	if src.normal_enabled and src.normal_texture:
		m.set_shader_parameter("nrm", src.normal_texture)
		m.set_shader_parameter("has_nrm", true)
	m.set_shader_parameter("c1", col)
	m.set_shader_parameter("c2", col2)
	m.set_shader_parameter("paint", 0.0 if wheel else 1.0)
	return m


static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t: Transform3D = xf * ((n as Node3D).transform if n is Node3D else Transform3D.IDENTITY)
	if n is MeshInstance3D:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for ch in n.get_children():
		var b := _aabb(ch, t)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


static var _liv: Shader


static func _livery_shader() -> Shader:
	if _liv:
		return _liv
	_liv = Shader.new()
	_liv.code = """
shader_type spatial;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void vertex(){ lp=VERTEX; ln=NORMAL; }
void fragment(){
  float h=lp.y, x=lp.x, w=abs(lp.z);
  vec3 col=c1.rgb;
  float carbon=step(h,-0.118);
  float wing=clamp(step(x,-0.80)+step(0.80,x),0.0,1.0);
  float stripe=step(w,0.032)*step(-0.06,h)*step(x,0.75);
  float pod=step(0.13,w)*step(0.05,x)*step(x,0.42)*step(-0.105,h)*step(h,-0.02);
  col=mix(col,c2.rgb,max(stripe,pod));
  col=mix(col,mix(c2.rgb,vec3(0.05),0.35),wing);
  // fibra de carbono: tejido en sarga visto según la cara (proyección triplanar sencilla)
  vec3 an=abs(ln);
  vec2 q=an.y>0.6?lp.xz:(an.x>an.z?lp.yz:lp.xy);
  vec2 g=floor(q*260.0);
  float tw=mod(g.x+g.y,4.0)<2.0?1.0:0.0;
  vec3 cf=vec3(0.03,0.032,0.036)*(0.75+0.5*tw);
  col=mix(col,cf,carbon);
  // pintura metalizada: destellos finos y barniz
  float fl=h21(floor(lp.xz*900.0)+floor(lp.y*900.0));
  ALBEDO=col*(1.0+(fl-0.5)*0.06*(1.0-carbon));
  METALLIC=mix(0.55,0.25,carbon);
  ROUGHNESS=mix(0.32+0.1*fl,0.38+0.12*tw,carbon);
  CLEARCOAT=1.0;
  CLEARCOAT_ROUGHNESS=mix(0.04,0.15,carbon);
  ANISOTROPY=carbon*0.4;
}"""
	return _liv


# velocidad máxima segura en cada punto de cada carril, contando la frenada que hace falta antes de cada curva
func _build_limits() -> void:
	vlim.clear()
	var n := track.n
	for l in track.nl:
		var a := PackedFloat32Array()
		a.resize(n)
		for i in n:
			var kk := absf(track.k[i] / maxf(0.2, 1.0 - track.k[i] * track.lat[l]))
			a[i] = VMAX if kk < 1e-5 else minf(VMAX * 1.2, sqrt(AMAX * (1.0 + AERO) / kk))
		# hacia atrás: hay que llegar frenando (soltando) a la curva
		for rep in 2:
			for q in range(n - 1, -1, -1):
				var i := q
				var nxt := (i + 1) % n
				a[i] = minf(a[i], sqrt(a[nxt] * a[nxt] + 2.0 * REL * 0.9 * track.ds))
		vlim.append(a)


func grip(c: Car) -> float:
	return c.ka * (1.0 + AERO * clampf(c.v / VMAX, 0.0, 1.0))


func start() -> void:
	phase = "lights"
	lights_t = 0.0
	lights_go = 0.68 * 5.0 + randf_range(0.3, 1.2)


func step(dt: float) -> void:
	if phase == "lights":
		lights_t += dt
		if lights_t >= lights_go:
			phase = "race"
			race_t = 0.0
	elif phase == "race" or phase == "done":
		race_t += dt
		_failures(dt)
		if force_sc >= 0.0 and race_t > force_sc and sc_n == 0:
			sc_call(true)
		if sc_on:
			_sc_tick(dt)
		_order_ahead()
		for c in cars:
			_step_car(c, dt)
	_place_all(dt)


func lights_on() -> int:
	if phase != "lights":
		return 0
	return mini(5, int(lights_t / 0.68))


# ---------- un coche ----------
func _step_car(c: Car, dt: float) -> void:
	var L := track.length
	if c.state == "off" or c.state == "out":
		c.off_t += dt
		c.off_pos += Vector3(c.off_vel.x, 0, c.off_vel.y) * dt
		c.off_vel *= exp(-2.6 * dt)
		c.spin *= exp(-2.2 * dt)
		c.off_yaw += c.spin * dt
		if c.state == "off" and c.off_t > 1.6 and _lane_free(c, c.lane, CLEN * 1.2, CLEN * 4.0):
			c.state = "slot"
			c.v = 0.0
			c.lat = track.lat[c.lane]
		return
	var racing := phase == "race" or phase == "done"
	if c.done:
		c.v += (VMAX * 0.45 - c.v) * (1.0 - exp(-3.0 * dt))
	elif racing:
		_drive(c, dt)
	# cambio de carril: curva suave de LT segundos
	if c.want != 0:
		c.want_t -= dt
		var l := c.lane + c.want
		if l < 0 or l >= track.nl or c.want_t <= 0.0:
			c.want = 0
		elif c.chg == 0.0 and _lane_free(c, l, CLEN * 0.92, CLEN * 0.95):
			c.lat0 = c.lat
			c.lane = l
			c.chg = 0.0001
			c.want = 0
	if c.chg > 0.0:
		c.chg = minf(1.0, c.chg + dt / LT)
		var e := c.chg * c.chg * (3.0 - 2.0 * c.chg)
		c.lat = lerpf(c.lat0, track.lat[c.lane], e)
		if c.chg >= 1.0:
			c.chg = 0.0
	# carga lateral: velocidad² × curvatura frente a lo que agarra
	var kl := track.k_at(c.s, c.lat)
	c.load = c.v * c.v * absf(kl) / (AMAX * grip(c))
	if c.load > 1.0:
		c.sliding = true
	elif c.load < 0.88:
		c.sliding = false
	if c.sliding:
		c.v -= c.v * SLIDE * dt
	if c.load > 1.12:
		c.over += dt
	else:
		c.over = maxf(0.0, c.over - dt * 1.5)
	if c.load > 1.12 + 0.38 + 0.15 * TOL or c.over > 0.85 * TOL:
		_deslot(c, kl)
		return
	var slip_t := signf(kl) * (maxf(0.0, (c.load - 0.6) / 0.4) * 0.25 + (0.35 if c.sliding else 0.0)) * 0.8
	c.slip += (slip_t - c.slip) * (1.0 - exp(-9.0 * dt))
	# avance y vueltas
	c.s += c.v * dt
	if c.s >= L:
		c.s -= L
		c.lap += 1
		if c.lap >= 1:
			var t := race_t - c.lap_t0
			c.last = t
			if c.best == 0.0 or t < c.best:
				c.best = t
		c.lap_t0 = race_t
		if sc_on and sc_mode == "sc" and sc_ph == 3 and not c.sc_free:
			# relanzada: al cruzar la meta ya se puede adelantar
			c.sc_free = true
			if not sc_green:
				sc_green = true
				msg.emit("¡BANDERA VERDE!", 2.5)
		if solo:
			pass
		elif c.lap >= laps and not c.done:
			_finish(c)
		elif finish_order.size() > 0 and not c.done and c.lap >= 1:
			_finish(c)


func _finish(c: Car) -> void:
	c.done = true
	c.finish_t = race_t
	finish_order.append(c)
	var running := 0
	for o in cars:
		running += 0 if o.state == "out" else 1
	if c.is_me or finish_order.size() >= running:
		phase = "done"
		finished.emit(order())


func _drive(c: Car, dt: float) -> void:
	var dr := 1.0
	var ah: Car = c.get_meta("ahead") if c.has_meta("ahead") else null
	var gap: float = c.get_meta("gap") if c.has_meta("gap") else 1e9
	if ah != null and gap < DRAFT:
		dr = 1.0 + 0.09 * pow(clampf(1.0 - (gap - CLEN) / (DRAFT - CLEN), 0.0, 1.0), 1.4)
	var vm := VMAX * c.kv * dr
	var floor_v := VMAX * FLOOR_K
	var g := gas
	if not c.is_me or auto_me:
		# IA: mira la velocidad segura un poco por delante y acelera si va por debajo
		var lim := _ai_limit(c)
		g = c.v < lim - 0.3 and race_t >= c.react
		if ah != null and gap < CLEN + 26.0 * U and c.v > ah.v - 0.75:
			g = false
		_ai_lanes(c, ah, gap)
	if sc_on and c.scv >= 0.0 and c.v >= c.scv:
		g = false
	if g:
		var hi := c.v > VMAX * 0.88
		var target := VMAX * (1.14 if hi else 1.06) * dr
		c.v = maxf(c.v, minf(vm, c.v + (target - c.v) * (1.0 - exp(-ACC * 1.25 * KACC * (0.38 if hi else 1.0) * dt))))
	elif c.v > floor_v:
		c.v = maxf(floor_v, c.v - REL * 1.3 * dt)
	else:
		c.v = minf(floor_v, c.v + (VMAX - c.v) * (1.0 - exp(-ACC * dt)))
	# nadie atraviesa al de delante en su carril
	if ah != null and gap < CLEN and c.v > ah.v:
		c.v = ah.v * 0.98
	# con safety car nadie pasa de la velocidad que le toca
	if sc_on and c.scv >= 0.0 and c.v > c.scv:
		c.v = maxf(c.scv, c.v - 950.0 * U * dt)


func _ai_limit(c: Car) -> float:
	var a: PackedFloat32Array = vlim[c.lane]
	var i := track.idx(c.s)
	var look := int(maxf(2.0, c.v * 0.12 / track.ds))
	var m := 1e9
	for d in range(0, look + 1, 2):
		m = minf(m, a[(i + d) % track.n])
	return m * c.margin


func _ai_lanes(c: Car, ah: Car, gap: float) -> void:
	if c.want != 0 or c.chg > 0.0 or ah == null or gap > 120.0 * U:
		return
	if sc_on and not c.sc_free:
		return
	if track.zone[track.idx(c.s)] == 0:
		return
	if ah.v < c.v - 1.0 or ah.v < _ai_limit(c) - 3.0:
		var ops: Array = []
		for l in [c.lane - 1, c.lane + 1]:
			if l >= 0 and l < track.nl and _lane_free(c, l, 150.0 * U, CLEN * 1.5):
				ops.append(l)
		if ops.size() > 0:
			c.want = int(ops[randi() % ops.size()]) - c.lane
			c.want_t = 3.0


func request_lane(dir: int) -> void:
	if me == null or me.state != "slot":
		return
	me.want = dir
	me.want_t = 1.6


func _lane_free(c: Car, l: int, ahead: float, back: float) -> bool:
	var L := track.length
	for o in cars:
		if o == c or o.state != "slot" or o.done:
			continue
		if o.lane != l and absf(o.lat - track.lat[l]) > 19.0 * U * 0.55:
			continue
		var d := fposmod(o.s - c.s + L * 0.5, L) - L * 0.5
		if d > -back and d < ahead:
			return false
	return true


func _deslot(c: Car, kl: float) -> void:
	c.state = "off"
	c.off_t = 0.0
	c.sliding = false
	c.chg = 0.0
	c.want = 0
	c.lat = track.lat[c.lane]
	var h := track.heading(c.s)
	c.off_pos = track.point(c.s, c.lat)
	c.off_vel = Vector2(cos(h), sin(h)) * c.v * 0.8 + Vector2(track.nx[track.idx(c.s)], track.ny[track.idx(c.s)]) * -signf(kl) * c.v * 0.25
	c.off_yaw = h
	c.spin = (signf(kl) if kl != 0.0 else 1.0) * randf_range(5.0, 11.0) * -1.0
	# accidente fuerte de un rival: se queda fuera y puede salir el safety car
	if phase == "race" and not solo and not c.is_me and c.v > VMAX * 0.6 and randf() < 0.3:
		c.state = "out"
		c.why = "accidente"
		c.off_vel *= 1.15
		msg.emit("%s abandona · accidente" % c.name, 2.5)
		sc_call(false)
	c.v = 0.0
	c.over = 0.0


# averías de los rivales: de vez en cuando se rompe un motor (más o menos una de cada cuatro carreras)
func _failures(dt: float) -> void:
	if solo or phase != "race":
		return
	var est := track.length / (VMAX * 0.75) * float(laps)
	for c in cars:
		if c.is_me or c.state != "slot" or c.done or race_t < 8.0:
			continue
		if randf() < dt * 0.25 / est / float(cars.size()):
			retire(c, "motor")


func retire(c: Car, why: String) -> void:
	var h := track.heading(c.s)
	var i := track.idx(c.s)
	var out := signf(c.lat) if c.lat != 0.0 else 1.0
	c.state = "out"
	c.why = why
	c.off_t = 0.0
	c.chg = 0.0
	c.want = 0
	c.off_pos = track.point(c.s, c.lat)
	c.off_vel = Vector2(cos(h), sin(h)) * c.v * 0.55 + Vector2(track.nx[i], track.ny[i]) * out * maxf(6.0, c.v * 0.2)
	c.off_yaw = h
	c.spin = 0.25 * out
	c.v = 0.0
	msg.emit("%s abandona · %s" % [c.name, "motor roto" if why == "motor" else why], 2.5)
	sc_call(false)


# ---------- safety car ----------
func sc_call(forced: bool) -> void:
	if solo or sc_on or sc_n >= 2 or phase != "race" or finish_order.size() > 0:
		return
	var ld: Car = order()[0]
	if ld == null or (laps - ld.lap <= 1 and not forced) or (not forced and randf() > 0.65):
		return
	var dur := 10.0 + randf() * 30.0
	var is_sc := dur >= 22.0 and laps - ld.lap > 3
	if forced:
		is_sc = force_mode != "vsc"
		dur = maxf(dur, 25.0)
	sc_on = true
	sc_mode = "sc" if is_sc else "vsc"
	sc_ph = 0
	sc_t = 0.0
	sc_vis = false
	sc_dist = 0.0
	sc_dur = dur if is_sc else minf(dur, 20.0)
	sc_v = VMAX * 0.55
	sc_cur = sc_v
	sc_pitd = -1.0
	sc_green = false
	sc_end = false
	sc_n += 1
	for c in cars:
		c.in_train = false
		c.sc_free = false
		c.scv = -1.0
	msg.emit("SAFETY CAR · sigue el ritmo hasta alcanzar la fila" if is_sc else "VIRTUAL SAFETY CAR · baja el ritmo", 3.5)


func _sc_off() -> void:
	sc_on = false
	sc_vis = false
	for c in cars:
		c.scv = -1.0
		c.in_train = false
	if sc_node:
		sc_node.visible = false


static func _crossed(s0: float, s1: float, p: float) -> bool:
	return (s0 < p and s1 >= p) or (s1 < s0 and (p > s0 or p <= s1))


## velocidad segura en el centro de la pista (para el safety car y la referencia de la neutralización)
func _lim_at(s: float, lane: int) -> float:
	var a: PackedFloat32Array = vlim[clampi(lane, 0, track.nl - 1)]
	var i := track.idx(s)
	var m := 1e9
	for d in range(0, int(maxf(2.0, 40.0 / track.ds)) + 1, 2):
		m = minf(m, a[(i + d) % track.n])
	return m


func sc_text() -> String:
	if not sc_on or phase != "race":
		return ""
	if sc_mode == "vsc":
		return "VSC · TERMINA" if sc_end else "VIRTUAL SAFETY CAR"
	match sc_ph:
		2: return "SAFETY CAR · ENTRA ESTA VUELTA"
		3: return "RELANZADA · NO ADELANTES HASTA META"
	return "SAFETY CAR"


func _sc_tick(dt: float) -> void:
	sc_t += dt
	var L := track.length
	var ref := VMAX * (0.55 if sc_mode == "vsc" else 0.68)
	var ld: Car = null
	for c in order():
		if c.state == "slot" and not c.done:
			ld = c
			break
	if finish_order.size() > 0:
		_sc_off()
		return
	if sc_mode == "vsc":
		if not sc_end and sc_t > sc_dur - 4.0:
			sc_end = true
			msg.emit("El virtual safety car termina · prepárate", 2.5)
		if sc_t > sc_dur:
			_sc_off()
			msg.emit("¡BANDERA VERDE!", 2.5)
			return
	else:
		var ex := fposmod(PIT_OUT, L)
		var pit_lat := PIT_SIDE * (track.half_w + 4.0)
		if sc_ph == 0 and not sc_vis and ld != null:
			var d := fposmod(ex - ld.s, L)
			# sale por la salida de boxes si el líder llega pronto; si no, se incorpora delante de él desde la vía de servicio
			var far := d / ref > 20.0
			if sc_t > 2.0 and ((d > 120.0 * U and d < 420.0 * U) or far):
				sc_vis = true
				sc_s = ex if not far else fposmod(ld.s + 70.0, L)
				sc_lat = pit_lat if not far else -signf(track.k[track.idx(sc_s)] + 1e-6) * (track.half_w + 4.0)
				sc_cur = sc_v * 0.6
				if ld == me:
					msg.emit("El safety car sale de boxes delante de ti", 2.5)
		if sc_vis:
			var s0 := sc_s
			var want := minf(sc_v, _lim_at(sc_s, track.nl / 2) * 0.92)
			sc_cur += (want - sc_cur) * (1.0 - exp(-2.5 * dt))
			sc_s = fposmod(sc_s + sc_cur * dt, L)
			sc_dist += sc_cur * dt
			if sc_pitd >= 0.0:
				sc_pitd += sc_cur * dt
				sc_lat += (pit_lat - sc_lat) * (1.0 - exp(-3.0 * dt))
				if sc_pitd > 260.0 * U:
					sc_vis = false
					sc_ph = 3
					sc_t3 = sc_t
					sc_go = randf()
					msg.emit("El safety car entra en boxes · prepara la relanzada", 3.0)
			else:
				sc_lat *= exp(-2.2 * dt)
				if sc_ph == 0 and ld != null and fposmod(sc_s - ld.s, L) < 75.0 * U:
					sc_ph = 1
				if sc_ph == 1 and sc_dist >= L * 0.4 and sc_t > sc_dur:
					sc_ph = 2
					msg.emit("El safety car entra en esta vuelta", 3.5)
				if sc_ph == 2 and _crossed(s0, sc_s, fposmod(PIT_IN, L)):
					sc_pitd = 0.0
		if sc_ph == 3:
			var all_free := true
			for c in cars:
				if c.state == "slot" and not c.done and not c.sc_free:
					all_free = false
			if sc_t - sc_t3 > 30.0 or all_free:
				_sc_off()
				return
	# tope de cada coche
	for c in cars:
		c.scv = -1.0
		if c.state != "slot" or c.done:
			continue
		var bot: bool = not c.is_me or auto_me
		var dm := fposmod(sc_s - c.s, L) if sc_vis and sc_pitd < 0.0 else 1e9
		if dm <= 0.0:
			dm = 1e9
		var vr := sc_cur
		var ah: Car = null
		for o in cars:
			if o == c or o.state != "slot" or o.done:
				continue
			var d := fposmod(o.s - c.s, L)
			if d > 0.0 and d < dm:
				dm = d
				vr = o.v
				ah = o
		if sc_mode == "sc" and sc_ph == 3:
			# relanzada: el primero marca el ritmo; los demás no pasan hasta cruzar la meta
			if c.sc_free:
				c.scv = -1.0
			elif ah != null and not ah.sc_free and dm < 46.0 * U:
				c.scv = maxf(vr * 0.98, sc_v * 0.6)
			elif ah != null and not ah.sc_free and dm < 90.0 * U:
				c.scv = maxf(vr * 1.06, sc_v) if bot else -1.0
			else:
				c.scv = sc_v if bot and sc_t - sc_t3 < 0.8 + sc_go * 3.5 else -1.0
			continue
		if sc_mode == "sc" and sc_vis and not c.in_train and dm < 80.0 * U and (ah == null or ah.in_train):
			c.in_train = true
		if sc_mode == "sc" and c.in_train:
			if dm < 46.0 * U:
				c.scv = minf(vr, sc_cur) * 0.92
			elif dm < 70.0 * U:
				c.scv = minf(maxf(vr, sc_cur * 0.8), sc_cur * 1.1)
			else:
				c.scv = sc_cur * 1.3
			continue
		# ritmo de neutralización hasta llegar a la fila (o durante todo el VSC)
		c.scv = minf(ref, _lim_at(c.s, c.lane)) * (1.0 if bot else 1.05)
		if ah != null and dm < 40.0 * U:
			c.scv = minf(c.scv, maxf(vr, ref * 0.5))
	# nadie gana posiciones: quien alcanza al de delante en carrera se queda a su velocidad
	var O: Array = []
	for c in order():
		if c.state == "slot" and not c.done:
			O.append(c)
	for k2 in range(1, O.size()):
		var q: Car = O[k2 - 1]
		var c: Car = O[k2]
		if c.sc_free and q.sc_free:
			continue
		var g := q.total(L) - c.total(L)
		if g < 34.0 * U:
			var lim := q.v * 0.75 if g < 14.0 * U else q.v * 0.94
			c.scv = lim if c.scv < 0.0 else minf(c.scv, lim)


## coche de seguridad con su barra de luces
func _make_sc() -> void:
	var box: AABB
	if cine and not sprite_meta("sc").is_empty():
		sc_node = build_sprite("sc", Color.WHITE, Color.WHITE, 4.9)
		box = AABB(Vector3(-2.45, 0, -1), Vector3(4.9, float(sc_node.get_meta("h")), 2))
	else:
		var scene: PackedScene = load("res://assets/entorno/safety_car.glb")
		sc_node = build_car(scene, Color(0.8, 0.81, 0.83), Color(0.06, 0.06, 0.07), 4.9)
		box = _aabb(sc_node, Transform3D.IDENTITY)
	for side in 2:
		var lamp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.09, 0.5)
		lamp.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.6, 0.05)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.55, 0.02)
		m.emission_energy_multiplier = 6.0
		lamp.material_override = m
		lamp.position = Vector3(box.get_center().x + 0.15, box.end.y + 0.03, (side - 0.5) * 0.52)
		sc_node.add_child(lamp)
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.6, 0.1)
		li.omni_range = 9.0
		li.light_energy = 2.5
		li.position = lamp.position + Vector3(0, 0.2, 0)
		sc_node.add_child(li)
		sc_bar.append([lamp, m, li])
	sc_node.visible = false
	add_child(sc_node)


func _place_sc() -> void:
	if sc_node == null:
		return
	sc_node.visible = sc_on and sc_vis
	if not sc_node.visible:
		return
	var yaw := track.heading(sc_s)
	var sp := track.point(sc_s, sc_lat)
	var up := track.normal_at(sp.x, sp.z)
	var fw := Vector3(cos(yaw), 0, sin(yaw))
	var rt := fw.cross(up).normalized()
	fw = up.cross(rt)
	sc_node.transform = Transform3D(Basis(-fw, up, -rt), sp)
	_sprite_light(sc_node)
	# luces ámbar alternas
	var on := int(race_t / 0.22) % 2
	for k2 in sc_bar.size():
		var lit: bool = k2 == on
		(sc_bar[k2][1] as StandardMaterial3D).emission_energy_multiplier = 8.0 if lit else 0.3
		(sc_bar[k2][2] as OmniLight3D).light_energy = 3.0 if lit else 0.0
	var wl: Array = sc_node.get_meta("wheels", [])
	var wr: float = sc_node.get_meta("wheel_r", 0.33)
	var spin := fmod(race_t * sc_cur / maxf(0.1, wr), TAU)
	for w: Array in wl:
		(w[0] as Node3D).transform = Transform3D(Basis(Vector3.FORWARD, -spin), w[1])


# quién lleva delante a quién en su carril (rebufo y tráfico)
func _order_ahead() -> void:
	var L := track.length
	for c in cars:
		c.set_meta("ahead", null)
		c.set_meta("gap", 1e9)
	for c in cars:
		if c.state != "slot":
			continue
		var best := 1e9
		var who: Car = null
		for o in cars:
			if o == c or o.state != "slot":
				continue
			if absf(o.lat - c.lat) > 19.0 * U * 0.55:
				continue
			var d := fposmod(o.s - c.s, L)
			if d > 0.0 and d < best:
				best = d
				who = o
		c.set_meta("ahead", who)
		c.set_meta("gap", best)


func order() -> Array:
	var L := track.length
	var a := cars.duplicate()
	a.sort_custom(func(x: Car, y: Car):
		if (x.state == "out") != (y.state == "out"):
			return y.state == "out"
		if x.done and y.done:
			return x.finish_t < y.finish_t
		if x.done != y.done:
			return x.done
		return x.total(L) > y.total(L))
	return a


# ---------- dibujo ----------
func _place_all(dt: float) -> void:
	for c in cars:
		var n3: Node3D = c.node
		var p: Vector3
		var yaw: float
		if c.state != "slot":
			p = c.off_pos
			yaw = c.off_yaw
		else:
			p = track.point(c.s, c.lat)
			yaw = track.heading(c.s)
			if c.chg > 0.0:
				# el morro apunta hacia donde va durante el cambio de carril
				var dl: float = (track.lat[c.lane] - c.lat0) * 6.0 * c.chg * (1.0 - c.chg) / LT
				yaw += atan2(dl, maxf(c.v, 5.0)) * 0.9
			yaw += c.slip
		p.y = track.height(p.x, p.z)
		# el coche se apoya en la pendiente del terreno
		var up := track.normal_at(p.x, p.z)
		var fw := Vector3(cos(yaw), 0, sin(yaw))
		var rt := fw.cross(up).normalized()
		fw = up.cross(rt)
		n3.transform = Transform3D(Basis(-fw, up, -rt), p)
		c.yaw = yaw
		_sprite_light(n3)
		_wheels(c, dt)
		if fx != null and dt > 0.0:
			_effects(c, dt)
	_place_sc()


# ruedas: giran según la velocidad y las delanteras giran el volante en las curvas y al cambiar de carril
func _wheels(c: Car, dt: float) -> void:
	if c.wheels.is_empty():
		return
	var v := c.v if c.state == "slot" else c.off_vel.length() * 0.5
	c.wspin = fmod(c.wspin + v / maxf(0.1, c.wheel_r) * dt, TAU)
	var want := 0.0
	if c.state == "slot":
		want = clampf(atan(track.k_at(c.s, c.lat) * CAR_LEN * 0.65) * 2.2, -0.45, 0.45)
		if c.chg > 0.0:
			want += signf(track.lat[c.lane] - c.lat0) * sin(c.chg * PI) * 0.18 * (1.0 if c.chg < 0.5 else -1.0)
		want -= c.slip * 1.5
	c.steer = lerpf(c.steer, want, 1.0 - exp(-10.0 * dt))
	for w: Array in c.wheels:
		var wn: Node3D = w[0]
		# el modelo va con el morro hacia -X y los ejes en Z: girar en +Z hace rodar hacia delante
		var b := Basis(Vector3.FORWARD, -c.wspin)
		if w[2]:
			b = Basis(Vector3.UP, -c.steer) * b
		wn.transform = Transform3D(b, w[1])


# humo al derrapar y en la salida, polvo o humo al salirse, y cortina de agua con la pista mojada
func _effects(c: Car, dt: float) -> void:
	var p := c.node.position
	if p.distance_squared_to(fx.follow) > 180.0 * 180.0:
		return
	var dir := Vector3(cos(c.yaw), 0, sin(c.yaw))
	var rear := p - dir * CAR_LEN * 0.33
	var side := Vector3(-dir.z, 0, dir.x)
	var jit := func(r: float) -> Vector3: return Vector3(randf_range(-r, r), randf_range(0, r * 0.5), randf_range(-r, r))
	if c.state == "out" and c.why == "motor" and c.off_t < 7.0 and randf() < 30.0 * dt:
		# motor roto: humo gris saliendo de la parte de atrás
		fx.emit("smoke", rear + Vector3.UP * 0.6, Vector3(c.off_vel.x, 0, c.off_vel.y) * 0.3 + jit.call(0.8), 3.0, 0.8, 6.0, 0.45, Color(0.45, 0.45, 0.47))
	if c.state != "slot":
		var sp := c.off_vel.length()
		if sp > 2.0 and randf() < 55.0 * dt:
			var l := (p - track.point(c.s, 0.0)).dot(Vector3(track.nx[track.idx(c.s)], 0, track.ny[track.idx(c.s)]))
			var dirt := absf(l) > track.half_w + 2.6
			var col := Color(0.58, 0.5, 0.39) if dirt else Color(0.88, 0.88, 0.9)
			fx.emit("smoke", rear + side * randf_range(-1, 1) + Vector3.UP * 0.3, Vector3(c.off_vel.x, 0, c.off_vel.y) * 0.3 + jit.call(1.5), 2.6, 1.0, 6.5, 0.6 if dirt else 0.4, col)
		return
	var slide := clampf((c.load - 0.92) / 0.25, 0.0, 1.0) if c.sliding else 0.0
	var launch := 1.0 if phase == "race" and race_t < 1.4 and c.v < VMAX * 0.5 else 0.0
	# desde arriba el humo tapa el coche: solo un velo fino cuando derrapa de verdad o en la salida
	slide = clampf((slide - 0.45) / 0.55, 0.0, 1.0)
	var rate := 22.0 * slide + 10.0 * launch
	if wet > 0.0:
		rate *= 0.3
	if rate > 0.0 and randf() < rate * dt:
		var wp := rear + side * (0.9 if randf() < 0.5 else -0.9) + Vector3.UP * 0.25
		fx.emit("smoke", wp, dir * c.v * 0.25 + jit.call(0.5), 1.3, 0.5, 2.4, 0.1 + 0.1 * slide, Color(0.92, 0.92, 0.94))
	if wet > 0.0 and c.v > 8.0:
		var r2 := 45.0 * wet * (c.v / VMAX)
		var cnt := int(r2 * dt) + (1 if randf() < fmod(r2 * dt, 1.0) else 0)
		for q in cnt:
			var wp := p - dir * CAR_LEN * randf_range(0.45, 0.7) + side * randf_range(-0.9, 0.9) + Vector3.UP * randf_range(0.2, 0.9)
			fx.emit("spray", wp, dir * c.v * 0.45 + side * randf_range(-1.8, 1.8) + Vector3.UP * randf_range(0.5, 2.0), randf_range(0.6, 1.1), 1.2, 5.0, 0.2 * wet, Color(0.82, 0.85, 0.9))
