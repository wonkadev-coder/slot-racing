class_name Race
extends Node3D
## Simulación de la carrera, con la misma idea que la versión web: cada coche va por su carril (como en un scalextric),
## mantener pulsado acelera, soltar levanta, y si entras en una curva más rápido de lo que agarra el coche, derrapas
## y al final te sales. Se cambia de carril en las rectas si hay hueco. Todas las medidas, en metros (U = 0,15 m por unidad web).

signal finished(order: Array)

const U := Track.U
# Fórmula 1 de la versión web, pasada a metros
const VMAX := 300.0 * U
const AMAX := 240.0 * U
const ACC := 2.2
const REL := 300.0 * U          # deceleración al soltar
const FLOOR_K := 0.3            # sin acelerar, el coche no baja de este porcentaje de la punta
const SLIDE := 2.2              # pérdida de velocidad derrapando
const AERO := 0.10
const CLEN := 38.0 * U          # largo de coche para el tráfico
const LT := 0.6                 # duración del cambio de carril, en segundos
const DRAFT := 170.0 * U        # distancia a la que empieza el rebufo
const CAR_LEN := 5.4            # largo del modelo en pantalla, en metros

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

	func total(len: float) -> float:
		return lap * len + s


func setup(t: Track, teams: Array, me_team: int, nlaps: int) -> void:
	track = t
	laps = nlaps
	car_scene = load("res://assets/f1.glb")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var grid: Array = []
	for ti in teams.size():
		var tm: Dictionary = teams[ti]
		for d in 2:
			var c := Car.new()
			c.team = ti
			c.name = tm.drv[d]
			c.tag = String(tm.drv[d]).substr(0, 3).to_upper()
			c.color = Color(tm.col)
			c.color2 = Color(tm.c2)
			var cr: Array = tm.car
			c.kv = 0.985 + 0.006 * float(cr[0]) + rng.randf_range(-0.004, 0.004)
			c.ka = 0.985 + 0.005 * (float(cr[1]) + float(cr[2])) * 0.5
			c.margin = rng.randf_range(0.93, 0.975)
			c.react = rng.randf_range(0.1, 0.35)
			if ti == me_team and d == 0:
				c.is_me = true
				c.name = "Tú"
				c.tag = "TÚ"
				me = c
			grid.append(c)
	# parrilla: los mejores coches delante; tú sales décimo
	grid.sort_custom(func(a: Car, b: Car): return a.kv + a.ka > b.kv + b.ka)
	grid.erase(me)
	grid.insert(mini(9, grid.size()), me)
	cars = grid
	var nlane := track.nl
	for i in cars.size():
		var c: Car = cars[i]
		c.lane = 0 if i % 2 == 0 else nlane - 1
		c.lat = track.lat[c.lane]
		c.s = track.length - (14.0 * U * 2.0 + i * 30.0 * U * 1.6)
		c.lap = -1
		c.node = _make_car_node(c)
		add_child(c.node)
	_build_limits()
	_place_all(0.0)


func _make_car_node(c: Car) -> Node3D:
	var root := Node3D.new()
	var model: Node3D = car_scene.instantiate()
	# el modelo mide 1,9 m de largo con el morro hacia -X: se escala al tamaño del juego
	var sc := CAR_LEN / 1.9
	model.scale = Vector3(sc, sc, sc)
	model.position.y = 0.231 * sc
	root.add_child(model)
	# decoración por zonas del propio modelo (coordenadas del modelo: X largo con el morro en -X, Y alto, Z ancho)
	var body := ShaderMaterial.new()
	body.shader = _livery_shader()
	body.set_shader_parameter("c1", c.color)
	body.set_shader_parameter("c2", c.color2)
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color(0.05, 0.055, 0.06)
	carbon.roughness = 0.45
	carbon.metallic = 0.2
	var tyre := StandardMaterial3D.new()
	tyre.albedo_color = Color(0.045, 0.045, 0.05)
	tyre.roughness = 0.92
	var rim := StandardMaterial3D.new()
	rim.albedo_color = c.color2.lerp(Color(0.12, 0.12, 0.13), 0.4)
	rim.metallic = 0.8
	rim.roughness = 0.3
	var mats := {"body": body, "carbon": carbon, "tyre": tyre, "rim": rim}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for si in m.mesh.get_surface_count():
			var orig := m.mesh.surface_get_material(si)
			var key := orig.resource_name if orig else "body"
			m.set_surface_override_material(si, mats.get(key, body))
	return root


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
void vertex(){ lp=VERTEX; }
void fragment(){
  float h=lp.y, x=lp.x, w=abs(lp.z);
  vec3 col=c1.rgb;
  float carbon=step(h,-0.118);
  float wing=clamp(step(x,-0.80)+step(0.80,x),0.0,1.0);
  float stripe=step(w,0.032)*step(-0.06,h)*step(x,0.75);
  float pod=step(0.13,w)*step(0.05,x)*step(x,0.42)*step(-0.105,h)*step(h,-0.02);
  col=mix(col,c2.rgb,max(stripe,pod));
  col=mix(col,mix(c2.rgb,vec3(0.05),0.35),wing);
  col=mix(col,vec3(0.035,0.037,0.04),carbon);
  ALBEDO=col;
  METALLIC=mix(0.3,0.15,carbon);
  ROUGHNESS=mix(0.28,0.5,carbon);
  CLEARCOAT=1.0-carbon;
  CLEARCOAT_ROUGHNESS=0.12;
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
	if c.state == "off":
		c.off_t += dt
		c.off_pos += Vector3(c.off_vel.x, 0, c.off_vel.y) * dt
		c.off_vel *= exp(-2.6 * dt)
		c.spin *= exp(-2.2 * dt)
		c.off_yaw += c.spin * dt
		if c.off_t > 1.6 and _lane_free(c, c.lane, CLEN * 1.2, CLEN * 4.0):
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
	if c.load > 1.12 + 0.38 + 0.15 * 0.75 or c.over > 0.85 * 0.75:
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
		if c.lap >= laps and not c.done:
			_finish(c)
		elif finish_order.size() > 0 and not c.done and c.lap >= 1:
			_finish(c)


func _finish(c: Car) -> void:
	c.done = true
	c.finish_t = race_t
	finish_order.append(c)
	if c.is_me or finish_order.size() == cars.size():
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
	if g:
		var hi := c.v > VMAX * 0.88
		var target := VMAX * (1.14 if hi else 1.06) * dr
		c.v = maxf(c.v, minf(vm, c.v + (target - c.v) * (1.0 - exp(-ACC * 1.25 * (0.38 if hi else 1.0) * dt))))
	elif c.v > floor_v:
		c.v = maxf(floor_v, c.v - REL * 1.3 * dt)
	else:
		c.v = minf(floor_v, c.v + (VMAX - c.v) * (1.0 - exp(-ACC * dt)))
	# nadie atraviesa al de delante en su carril
	if ah != null and gap < CLEN and c.v > ah.v:
		c.v = ah.v * 0.98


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
	c.v = 0.0
	c.over = 0.0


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
		if c.state == "off":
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
		n3.position = p
		n3.rotation.y = PI - yaw
		c.yaw = yaw
