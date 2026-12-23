class_name Submarine
extends RigidBody3D
## Player vessel. Physics is planar (z locked); the hull model turns, pitches and animates on top.

signal bumped(strength: float)
signal died(cause: String)

var def: Dictionary
var id := "minnow"
var rig := {}                  # measurements written by art/blender/shipyard.py
var facing := 1.0             # -1..1 eased yaw
var face_dir := 1
var throttle := Vector2.ZERO
var trim := 0.0
var boosting := false
var braking := false
var silent := false
var lights := true
var battery := 100.0
var oxygen := 100.0
var hull := 100.0
var aim := Vector2.RIGHT * 10
var control := true
var docked := false
var current := Vector2.ZERO   # water flow sampled by the environment
var noise := 0.0              # 0..1 acoustic signature, read by wildlife

var model: Node3D
var parts := {}
var spot: SpotLight3D
var beams: Array[MeshInstance3D] = []
var bubbles: GPUParticles3D
var _beam_mat: ShaderMaterial
var hull_mat: ShaderMaterial
var _lens_mat: ShaderMaterial
var _beacon_mat: ShaderMaterial
var _spin := 0.0
var _halos: Array[MeshInstance3D] = []
var _beacon_halo: MeshInstance3D
var _vel_prev := Vector2.ZERO
var _ant := 0.0
var _antv := 0.0
var _hit_cd := 0.0
var _t := 0.0
var _head_y := 0.0
var _boost_cd := 0.0
var cruise := 0.0             # 0..1: builds while boosting steadily through open water

signal dashed(dir: Vector2)
const DASH := 27.0
var dashes := 3.0
var dash_t := 0.0              # the shove itself
var safe := 0.0                # nothing touches the hull while this lasts

## In a fight the boat answers at once: full speed in a tenth of a second, still in another, and a dash that goes exactly where it was pointed.
const QUICK := 15.0
var stagger := 0.0             # thrown about: the motors have no say yet
var _dash_v := Vector2.ZERO
var _sq := Vector2.ZERO        # how far it is stretched along its length, and how fast that changes
func _snap(inp: Vector2, dt: float) -> Vector2:
	stagger -= dt; var v := velocity()
	if dash_t > 0 and _dash_v != Vector2.ZERO: return (_dash_v - v) * mass / dt
	if _dash_v != Vector2.ZERO: _dash_v = Vector2.ZERO; return (v.limit_length(QUICK * 1.15) - v) * mass / dt          # and it stops where it was meant to
	return ((inp * QUICK * (1.3 if boosting else 1.0) + current - v) * (1.5 if stagger > 0 else 12.0 if inp.length() > .1 else 9.0)).limit_length(190.0) * mass
## In the open sea the same boat with a little more way on it: as fast as its motors and hull allow, there in a third of a second, and it coasts to a stop.
var towed := false             # a load on the line: then the old weight
func _top(k: float) -> float: var a: float = def.drag_quad; var b: float = def.drag_lin; return (sqrt(b * b + 4.0 * a * float(def.thrust) * k) - b) / (2.0 * a)
func _sail(inp: Vector2, dt: float) -> Vector2:
	stagger -= dt; var v := velocity(); if dash_t > 0: return (v.normalized() * 27.0 - v) * mass * 6.0
	var top := _top((float(def.boost) * (1.0 + cruise * .7) if boosting else 1.0) * (.42 if silent else 1.0)); var on_ := inp.length() > .1
	var to := inp * Vector2(1.0, sqrt(float(def.vertical))) * top + current; if to.y > 0: to.y *= clampf((-position.y - .2) / 3.0, 0, 1)          # and never out of it
	return ((to - v) * (1.2 if stagger > 0 else 9.0 if braking else 6.5 if on_ else 2.2)).limit_length(110.0) * mass
func squash(k: float) -> void: _sq.y += k * 9.0
func _dash(inp: Vector2) -> void:
	var d := inp.normalized() if inp.length() > .1 else Vector2(face_dir, 0); var v := d * maxf(DASH, velocity().dot(d) + 9.0)
	dashes -= 1.0; dash_t = .22; safe = .42; battery -= 1.2; linear_velocity = Vector3(v.x, v.y, 0); if absf(d.x) > .3: face_dir = int(signf(d.x))
	if def.get("crisp", false): dash_t = .19; _dash_v = d * 31.0; stagger = 0.0; squash(.5)
	dashed.emit(d)

func setup(sub_id: String, d: Dictionary) -> void:
	id = sub_id; def = d
	rig = JSON.parse_string(FileAccess.get_file_as_string("res://models/%s.rig.json" % id))
	mass = d.mass; gravity_scale = 0; linear_damp = 0; angular_damp = 0; can_sleep = false; continuous_cd = true
	axis_lock_linear_z = true; axis_lock_angular_x = true; axis_lock_angular_y = true
	collision_layer = 2; collision_mask = 1 | 8; contact_monitor = true; max_contacts_reported = 4
	var pm := PhysicsMaterial.new(); pm.friction = .15; pm.bounce = .25; physics_material_override = pm
	var cs := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = rig.radius * 1.06; cp.height = maxf(rig.length, cp.radius * 2.0); cs.shape = cp
	cs.rotation.z = PI / 2; cs.position = Vector3((rig.bow + rig.stern) * .5, -.1, 0); add_child(cs)
	_build_model()

static func rig_mat(params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/creature.gdshader")
	for k in params: m.set_shader_parameter(k, params[k])
	return m

func _build_model() -> void:
	model = (load("res://models/%s.glb" % id) as PackedScene).instantiate(); add_child(model)
	var hullm := rig_mat({"grain": .10}); hull_mat = hullm
	for c in model.find_children("*", "MeshInstance3D", true, false):
		parts[String(c.name)] = c; c.material_override = hullm
	_head_y = parts.Head.position.y; _build_skin()
	_lens_mat = rig_mat(); parts.Lens.material_override = _lens_mat
	_beacon_mat = rig_mat(); parts.Beacon.material_override = _beacon_mat
	var g := ShaderMaterial.new(); g.shader = load("res://shaders/glass.gdshader"); g.set_shader_parameter("dome", Vector4(rig.sill[0], rig.sill[1], rig.bow - .65, rig.radius)); g.set_shader_parameter("smoked", 1.0 if id == "ghost" else 0.0); parts.Glass.material_override = g
	parts.Glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mat = ShaderMaterial.new(); _beam_mat.shader = load("res://shaders/beam.gdshader")
	for y in painted.lamps:
		var b := MeshInstance3D.new(); var im := QuadMesh.new(); im.size = Vector2(17, 9.6); im.center_offset = Vector3(8.5, 0, 0); b.mesh = im
		b.position = Vector3(rig.bow, y, .4); b.material_override = _beam_mat; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(b); beams.append(b)
	for y in painted.lamps:
		var h := halo(Color(1, .78, .42), 1.9); h.position = Vector3(rig.bow + .05, y, .75); model.add_child(h); _halos.append(h)
	_beacon_halo = halo(Color(1, .08, .1), 1.7); _beacon_halo.position = Vector3(painted.beacon[0], painted.beacon[1], .6); skin.add_child(_beacon_halo)
	spot = SpotLight3D.new(); spot.position = Vector3(rig.bow - .2, -.2, 1.0); spot.rotation_degrees = Vector3(0, -90 + 4, 0); spot.spot_range = 17; spot.spot_angle = 21
	spot.spot_attenuation = .7; spot.spot_angle_attenuation = .6; spot.light_color = Color("ffdf9c"); spot.light_energy = 9.0; spot.shadow_enabled = true; spot.shadow_bias = .15
	model.add_child(spot)
	var glow := OmniLight3D.new(); glow.position = Vector3(rig.sill[0] + .8, .5, 1.6); glow.omni_range = 2.4; glow.light_color = Color("8ff0ff"); glow.light_energy = .8; model.add_child(glow)
	bubbles = make_bubbles(46, 2.6); bubbles.position = Vector3(rig.stern, 0, .2); model.add_child(bubbles)

## The boat as painted (art/paint/fleet.py). The modelled one stays as the frame that lamps, claw and cargo hang from.
static var _fleet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fleet/fleet.json"))
var skin: Node3D
var blades: MeshInstance3D
var blades_b: MeshInstance3D
func _blade(k: float) -> float: return k if absf(k) > .1 else .1
var painted: Dictionary
func _build_skin() -> void:
	painted = _fleet[id]; for k in parts: parts[k].visible = false
	skin = Node3D.new(); add_child(skin); _sheet(id, painted.hull, .15)
	if painted.has("prop"): blades = _sheet(id + "_prop", painted.prop, .10); blades_b = _sheet(id + "_prop", painted.prop, .05)
func _sheet(file: String, q: Dictionary, z: float) -> MeshInstance3D:
	var u: float = painted.mpp; var m := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(q.size[0], q.size[1]) * u; qm.center_offset = Vector3((q.size[0] * .5 - q.pivot[0]) * u, (q.pivot[1] - q.size[1] * .5) * u, 0); m.mesh = qm; m.position = Vector3(0, q.y, z)
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/painted.gdshader"); mt.set_shader_parameter("art", load("res://art/fleet/%s.png" % file)); mt.set_shader_parameter("day", 0.0); mt.set_shader_parameter("hide_tint", 0.0); mt.set_shader_parameter("page", Vector2(q.size[0], q.size[1])); mt.set_shader_parameter("wake", 1.0); mt.set_shader_parameter("near", 1.0)
	m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; skin.add_child(m); return m

static func halo(c: Color, sz: float) -> MeshInstance3D:
	var h := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(sz, sz); h.mesh = q
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/halo.gdshader"); m.set_shader_parameter("tint", c); h.material_override = m
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return h

static func make_bubbles(n: int, life: float, spread := 16.0, speed := Vector2(1.2, 3.4), dir := Vector3(-1, .1, 0)) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.local_coords = false; p.randomness = .4
	var m := ParticleProcessMaterial.new(); m.direction = dir; m.spread = spread; m.initial_velocity_min = speed.x; m.initial_velocity_max = speed.y
	m.gravity = Vector3(0, 1.5, 0); m.damping_min = 1.0; m.damping_max = 1.8; m.scale_min = .12; m.scale_max = .52; m.flatness = .8
	m.turbulence_enabled = true; m.turbulence_noise_strength = .5; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .03; m.turbulence_influence_max = .10
	var c := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, .35)); cv.add_point(Vector2(.3, 1)); cv.add_point(Vector2(.9, .9)); cv.add_point(Vector2(1, 0)); c.curve = cv; m.scale_curve = c
	p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2.ONE; p.draw_pass_1 = q
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/bubble.gdshader"); p.material_override = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-30, -30, -5), Vector3(60, 60, 10))
	return p

func planar() -> Vector2: return Vector2(position.x, position.y)
func velocity() -> Vector2: return Vector2(linear_velocity.x, linear_velocity.y)
func depth() -> float: return Data.depth_of(position.y)
func nose() -> Vector2: return to2(model.global_transform * Vector3(rig.bow, -.2, 0))
static func to2(v: Vector3) -> Vector2: return Vector2(v.x, v.y)

func _physics_process(dt: float) -> void:
	var v0 := velocity(); _t += dt; _hit_cd -= dt; _boost_cd -= dt
	var inp := Vector2.ZERO
	if control and not docked and battery > 0.0:
		inp = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_down", "move_up")).limit_length()
		trim = clampf(trim + Input.get_axis("rotate_left", "rotate_right") * dt * -.9, -.5, .5)
		if is_zero_approx(Input.get_axis("rotate_left", "rotate_right")): trim = move_toward(trim, 0, dt * .25)
	dash_t -= dt; safe -= dt; dashes = minf(dashes + dt * float(def.get("dash_rate", .55)), float(def.get("dash", 3)))
	if control and not docked and not silent and battery > 4 and dashes >= 1.0 and Input.is_action_just_pressed("boost"): _dash(inp)
	boosting = control and not docked and Input.is_action_pressed("boost") and inp.length() > .1 and battery > 4 and not silent
	cruise = move_toward(cruise, 1.0 if boosting and v0.length() > 13.0 else 0.0, dt * (.5 if boosting and v0.length() > 13.0 else 2.0))
	braking = control and Input.is_action_pressed("brake")
	# motors spool: weight you can feel, but response starts on the first frame
	throttle.x = move_toward(throttle.x, inp.x, dt * (5.0 if absf(inp.x) > absf(throttle.x) or inp.x * throttle.x < 0 else 2.4))
	throttle.y = move_toward(throttle.y, inp.y, dt * 4.4)
	if absf(inp.x) > .15: face_dir = 1 if inp.x > 0 else -1
	facing = move_toward(facing, face_dir, dt * float(def.turn))
	var v := velocity(); var rel := v - current
	var power: float = def.thrust * (def.boost * (1.0 + cruise * .7) if boosting else 1.0) * (.42 if silent else 1.0)
	var ax := Vector2.RIGHT.rotated(rotation.z)
	var f := ax * throttle.x * power + Vector2.UP * -1.0 * throttle.y * power * float(def.vertical)
	# anisotropic hull drag: slips along its axis, resists sideways; brake flares it
	var along := ax * rel.dot(ax); var side := rel - along
	var br := 4.6 if braking else 1.0
	if dash_t > 0: br = .2
	f -= (along * (def.drag_lin + def.drag_quad * along.length()) + side * (def.drag_lin * 1.7 + def.drag_quad * 1.5 * side.length())) * br
	if def.get("crisp", false): f = _snap(inp, dt)
	elif not docked and battery > 0 and not towed: f = _sail(inp, dt)
	f.y += sin(_t * .9) * mass * .06    # breathing buoyancy
	if position.y > -1.6: f.y -= (position.y + 1.6) * mass * 14.0 + maxf(v.y, 0) * mass * 2.0
	apply_central_force(Vector3(f.x, f.y, 0))
	# attitude: lean into thrust and climb, spring back with a soft overshoot
	var acc := (v - _vel_prev) / dt; _vel_prev = v
	var want := clampf(trim * 1.0 + throttle.y * .14 * face_dir + v.y * .022 * face_dir - clampf(acc.x, -9, 9) * -.004 - throttle.x * .05, -.6, .6)
	apply_torque(Vector3(0, 0, (angle_difference(rotation.z, want) * 26.0 - angular_velocity.z * 7.5) * mass * .9))
	_systems(dt, inp)

func _systems(dt: float, inp: Vector2) -> void:
	var use := .05 + inp.length() * (.16 if silent else .30) + (.75 if boosting else 0.0) + (.16 if lights else 0.0)
	if docked: battery = minf(battery + dt * 25, def.battery); oxygen = minf(oxygen + dt * 30, 100)
	else:
		battery = maxf(battery - use * dt, 0); oxygen = maxf(oxygen - dt * float(def.o2_use), 0)
		if position.y > -3.4: oxygen = minf(oxygen + dt * 14, 100); battery = minf(battery + dt * 1.4, def.battery)   # snorkel + deck cells
	noise = lerpf(noise, clampf((.08 if silent else .22) + inp.length() * (.12 if silent else .4) + (.6 if boosting else 0.0), 0, 1) * float(def.noise), dt * 2)
	var over := depth() / float(def.max_depth)
	if over > 1.0 and not docked:
		hurt(dt * (1.0 + (over - 1.0) * 22.0), "pressure", true)
	if oxygen <= 0: hurt(dt * 6.0, "oxygen", true)
	if battery <= 0 and not docked: apply_central_force(Vector3(0, mass * 2.2, 0))   # automatic ballast blow

func hurt(a: float, cause: String, quiet := false) -> void:
	if hull <= 0 or docked or cause == "collision" and safe > 0: return
	a *= float(def.get("tough", 1.0)); hull = maxf(hull - a, 0)
	if not quiet: bumped.emit(a)
	if hull <= 0: died.emit(cause)

func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	if _hit_cd > 0: return
	for i in st.get_contact_count():
		var imp := st.get_contact_impulse(i).length() / mass
		if imp > 2.4:
			_hit_cd = .35
			Game.puff.emit(to2(st.get_contact_collider_position(i)), clampf(imp / 6.0, .3, 1.5))
			if imp > 12.0 and not def.get("crisp", false): hurt.call_deferred((imp - 12.0) * 1.3, "collision")
			else: bumped.emit.call_deferred(0.0)
			break

## The water it has pushed: follows the boat, swings back past rest. Plants, chains and lanterns lean with it.
var _washed := Vector2.ZERO
var _wash := Vector2.ZERO
var _wash_v := Vector2.ZERO
func wash_at(p: Vector2) -> Vector2: return _wash * exp(-p.distance_squared_to(_washed) / 14.0)
## Drawn this far from where it is, so that it sits on whole texels.
func nudge(o: Vector2) -> void: var q := o.rotated(-rotation.z); skin.position = Vector3(q.x, q.y, 0); model.position = skin.position

func _process(dt: float) -> void:
	var yaw := (1.0 - facing) * PI * .5
	model.rotation.y = yaw
	model.rotation.x = sin(yaw) * .12
	_sq.y += (-_sq.x * 260.0 - _sq.y * 15.0) * minf(dt, .03); _sq.x = clampf(_sq.x + _sq.y * minf(dt, .03), -.3, .3); model.scale = Vector3(1.0 + _sq.x, 1.0 - _sq.x * .8, 1)
	var c := cos(yaw); skin.scale.x = signf(c + .001) * maxf(absf(c), .30)          # a sheet turns over without showing its edge
	_spin += dt * (4.0 + (absf(throttle.x) * 22.0 + (26.0 if boosting else 0.0)) * (.4 if silent else 1.0)) * (1.0 if throttle.x * face_dir >= 0 else -1.0) * (0.0 if battery <= 0 else 1.0)
	if blades: blades.scale.y = _blade(cos(_spin)); blades_b.scale.y = _blade(sin(_spin))
	# springy antenna reacts to acceleration
	var acc := (velocity() - _vel_prev).x * face_dir + throttle.x * face_dir * .5
	_antv += (-_ant * 120.0 - _antv * 7.0 + acc * -22.0) * dt; _ant += _antv * dt
	var bl := .55 + .9 * pow(maxf(0, sin(_t * 2.6)), 6)
	_beacon_mat.set_shader_parameter("glow", bl + .3); _beacon_halo.material_override.set_shader_parameter("power", bl)
	# pilot: head tracks the aim point, arms steer, body bobs
	var local := (aim - planar()).normalized() * Vector2(face_dir, 1)
	parts.Head.rotation.z = lerp_angle(parts.Head.rotation.z, clampf(local.angle() if local.x > 0 else signf(local.y) * .5, -.45, .5), dt * 6)
	parts.Head.rotation.y = lerpf(parts.Head.rotation.y, -.5 if local.x < -.2 else 0.0, dt * 4)
	parts.Head.position.y = _head_y + sin(_t * 1.7) * .008
	parts.Arms.rotation.z = lerpf(parts.Arms.rotation.z, throttle.y * .16 + sin(_t * 1.7) * .02, dt * 8)
	var on := lights and battery > 0
	var flick := 1.0 if battery > 12 or fmod(_t * 7.3, 1.0) > .3 else .3
	spot.visible = on; spot.light_energy = 9.0 * flick
	_lens_mat.set_shader_parameter("glow", flick if on else .12)
	_beam_mat.set_shader_parameter("power", flick)
	var tilt := clampf(local.angle(), -.22, .22) if local.x > 0 else 0.0
	var dark := smoothstep(-60.0, -200.0, position.y); hull_mat.set_shader_parameter("key", .62 * dark); _beam_mat.set_shader_parameter("len", lerpf(11.0, 17.0, dark))
	for h in _halos: h.visible = on; h.material_override.set_shader_parameter("power", flick)
	for i in beams.size():
		beams[i].visible = on; beams[i].rotation.z = lerpf(beams[i].rotation.z, tilt + (.045 if i == 0 else -.045), dt * 5)
	spot.rotation.x = lerpf(spot.rotation.x, tilt, dt * 5)
	bubbles.emitting = absf(throttle.x) > .1 or boosting
	bubbles.amount_ratio = 1.0 if boosting else clampf(absf(throttle.x) * .6, .1, .6)
	var here := planar(); _washed = _washed.lerp(here, minf(dt * 5.0, 1.0)) if _washed.distance_to(here) < 12.0 else here; _wash_v += ((velocity().limit_length(24.0) * .055 - _wash) * 42.0 - _wash_v * 4.2) * minf(dt, .03); _wash += _wash_v * minf(dt, .03)
	RenderingServer.global_shader_parameter_set("g_wash", Vector4(_washed.x, _washed.y, _wash.x, _wash.y))
	RenderingServer.global_shader_parameter_set("g_sub", Vector4(position.x, position.y, velocity().length(), 0))
