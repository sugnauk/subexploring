class_name Creature
extends Node3D
## One individually simulated animal: a small state machine over shared steering and senses.

const FRIENDLY := {"play": "playing", "rest": "resting", "roam": "roaming", "feed": "feeding", "hunt": "hunting", "hide": "camouflaged", "look": "investigating", "flee": "fleeing", "breathe": "breathing", "bury": "buried", "guard": "defending territory", "follow": "following", "pass": "migrating", "drift": "drifting"}

var eco: Ecosystem
var id: String
var def: Dictionary
var home: Vector2
var pos: Vector3
var vel := Vector2.ZERO
var state := "roam"
var t := 0.0                 # time in state
var goal := Vector2.ZERO
var facing := 1.0
var dir := 1
var size_k := 1.0            # individual size multiplier
var variant := 0             # 0 normal 1 albino 2 golden 3 melanistic
var camo := 0.0
var effort := 1.0
var calm := 0.0
var rng := RandomNumberGenerator.new()
var mesh: MeshInstance3D
var mat: ShaderMaterial
var prey: School
var _phase := 0.0
var _breath := 0.0
var _hop := 0.0

func setup(e: Ecosystem, sid: String, at: Vector2, sd: int) -> void:
	eco = e; id = sid; def = Data.species[sid]; home = at; rng.seed = sd
	size_k = clampf(rng.randfn(1.0, .10), .74, 1.42); variant = Ecosystem.roll_variant(rng)
	pos = Vector3(at.x, at.y, rng.randf_range(def.z[0], def.z[1])); _phase = rng.randf(); _breath = rng.randf_range(15, 45)
	mesh = MeshInstance3D.new(); mesh.mesh = eco.mesh_of(id); mesh.scale = Vector3.ONE * float(def.scale) * size_k; mesh.extra_cull_margin = 40
	mat = Submarine.rig_mat({"rig": int(def.rig), "body": def.body, "beat": def.get("beat", 5.0), "amp": def.get("amp", .16), "variant": float(variant), "grain": .12})
	if PaintedSkin.has(id): mat = PaintedSkin.dress(mesh, id, size_k); mat.set_shader_parameter("variant", float(variant))
	mesh.material_override = mat; add_child(mesh)
	dir = 1 if rng.randf() < .5 else -1; facing = dir
	match def.kind:
		"octopus": _enter("hide"); _seat()
		"crab": _seat()
		"ray": _enter("bury" if id == "eagle_ray" and rng.randf() < .6 else "roam")
		"jelly": _enter("drift")
		"whale": _enter("pass"); mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if state == "bury": _seat()
	_pick_goal()

func sub_lit() -> bool: return eco.sub.lights
func radius() -> float: return float(def.scale) * float(def.body) * .5 * size_k
func plan() -> Vector2: return Vector2(pos.x, pos.y)
func label() -> String: return FRIENDLY.get(state, state)

func _enter(s: String) -> void:
	if s != state: state = s; t = 0.0

func _seat() -> void:      # settle on the ground below home
	if PaintedScene.den(home): pos = Vector3(home.x, home.y, PaintedScene.DEN_Z); dir = 1; facing = 1.0; return
	for i in 80:
		if eco.stream.clearance(plan()) < .15: break
		pos.y -= .25
	home = plan()

func _pick_goal() -> void:
	for i in 8:
		var g := home + Vector2(rng.randf_range(-1, 1), rng.randf_range(-.45, .45)) * float(def.radius)
		if eco.pen.has_area(): g = eco.within(g, radius())
		elif absf(g.x - home.x) < 60 and home.y <= def.y[1] and home.y >= def.y[0]: g.y = clampf(g.y, def.y[0], def.y[1])
		if eco.stream.clearance(g) > radius() + .6: goal = g; return
	goal = home

func step(dt: float) -> void:
	t += dt
	var sub := eco.sub; var ds := plan().distance_to(sub.planar()); var threat := sub.noise * (1.6 if sub.boosting else 1.0)
	calm = calm + dt if threat < .34 or ds > 16 else 0.0
	match def.kind:
		"loner": _loner(dt, ds, threat)
		"turtle": _turtle(dt, ds, threat)
		"octopus": _octopus(dt, ds, threat)
		"crab": _crab(dt, ds)
		"ray": _ray(dt, ds, threat)
		"jelly": _jelly(dt, ds)
		"shark": _shark(dt, ds, threat)
		"whale": _whale(dt)
		"sealion": _sealion(dt, ds, threat)
	if def.kind != "whale":
		pos.x += vel.x * dt; pos.y += vel.y * dt
	if eco.pen.has_area(): var q := eco.within(plan(), radius() * .5); pos.x = q.x; pos.y = q.y
	if absf(vel.x) > .12: dir = 1 if vel.x > 0 else -1
	facing = move_toward(facing, dir, dt * (2.6 if def.kind != "whale" else .3))
	_present()

func _present() -> void:
	position = pos
	var pitch := clampf(vel.angle() if vel.x >= 0 else PI - vel.angle(), -PI, PI)
	pitch = wrapf(pitch, -PI, PI) if vel.length() > .25 else 0.0
	if def.kind in ["jelly", "crab"]: pitch = 0.0
	pitch = clampf(pitch, -.7, .7) * .8
	var yaw := (1.0 - facing) * PI * .5
	rotation = Vector3(0, yaw + (-.22 * facing if def.kind != "crab" else 0.0), 0)
	var flat := .38 if def.kind == "ray" else (.10 if def.kind == "turtle" else 0.0)
	mesh.rotation.z = lerp_angle(mesh.rotation.z, pitch + (vel.x * -.25 if def.kind == "jelly" else 0.0), .08)
	mesh.rotation.x = lerpf(mesh.rotation.x, flat * signf(facing + .001), .1)
	mat.set_shader_parameter("custom", Vector4(_phase, effort, .5, camo))
	if PaintedSkin.has(id): PaintedSkin.stir(mat, id, eco.time + _phase * 20.0, effort)

## Seek with arrival, terrain avoidance and separation from the hull.
func _steer(target: Vector2, speed: float, dt: float, k := 1.6) -> void:
	var to := target - plan(); var want := to.normalized() * speed * clampf(to.length() / 2.5, .0, 1.0)
	want += eco.avoid(plan(), radius() + 1.0) * speed * 1.6
	vel = vel.lerp(want, clampf(dt * k, 0, 1)); effort = lerpf(effort, clampf(vel.length() / float(def.speed), .15, 2.2), dt * 3)

func _flee_from(p: Vector2, speed: float, dt: float) -> void:
	_steer(plan() + (plan() - p).normalized() * 9 + Vector2(0, 1.0), speed, dt, 4.0)

func _loner(dt: float, ds: float, threat: float) -> void:
	var sp := float(def.speed); var sub := eco.sub
	var awake := eco.is_awake(def)
	match state:
		"roam":
			_steer(goal, sp * (.8 if awake else .3), dt)
			if plan().distance_to(goal) < 1.6 or t > 14:
				if def.get("graze", 0) and rng.randf() < .7: _enter("feed"); goal = _ground_near(plan())
				else: _enter("rest" if rng.randf() < .45 else "roam"); _pick_goal(); t = 0
			if def.has("hunts") and awake and rng.randf() < dt * .03: _seek_prey()
		"rest":
			_steer(goal if def.get("cave", 0) else plan(), sp * .3, dt)
			if t > 5.0: _enter("roam"); _pick_goal()
		"feed":
			_steer(goal, sp * .7, dt); mesh.rotation.z = -.35 + sin(t * 7.0) * .1
			if t > 8.0: _enter("roam"); _pick_goal()
		"hunt": _hunt(dt, 2.6)
		"guard":
			_steer(sub.planar() + Vector2(0, 0), sp * 2.4, dt, 3.0)
			if ds < radius() + 2.4: vel = (plan() - sub.planar()).normalized() * 5; Game.thump.emit(.15); _enter("flee")
			if t > 5.0 or home.distance_to(sub.planar()) > 13: _enter("roam"); goal = home
		"look":
			_steer(sub.planar() + (plan() - sub.planar()).normalized() * (4.5 + radius()), sp, dt); dir = 1 if sub.position.x > pos.x else -1
			if t > 9.0 or threat > .7: _enter("roam"); _pick_goal()
		"flee":
			_flee_from(sub.planar(), sp * 2.6, dt)
			if t > 2.2: _enter("roam"); _pick_goal()
	if state in ["roam", "rest", "feed"]:
		if float(def.skit) > 0 and threat * float(def.skit) * 9.0 > ds - 2.0: _enter("flee")
		elif id == "triggerfish" and ds < 7.0 and t > 2.0: _enter("guard")
		elif float(def.curious) > 0 and ds < 14 and ds > 6 and threat < .6 and rng.randf() < dt * .2 * (float(def.curious) + (float(def.light) if sub.lights else 0.0)): _enter("look")

func _seek_prey() -> void:
	prey = eco.nearest_school(plan(), 22.0)
	if prey: _enter("hunt")

func _hunt(dt: float, k: float) -> void:
	if prey == null or not is_instance_valid(prey) or t > 11.0: _enter("roam"); _pick_goal(); prey = null; return
	var lead := prey.center + prey.lead_vel * .5
	var stalk := t < 3.0 and plan().distance_to(lead) > 8.0
	_steer(lead, float(def.speed) * (.7 if stalk else k), dt, 1.6 if stalk else 3.2)
	prey.threat(plan(), 1.0)
	if plan().distance_to(prey.center) < 1.2: t = maxf(t, 9.0)

func _ground_near(p: Vector2) -> Vector2:
	var q := p
	for i in 40:
		if eco.stream.clearance(q + Vector2(0, -.5)) < radius() * .5 + .3: break
		q.y -= .5
	return q

func _turtle(dt: float, ds: float, threat: float) -> void:
	_breath -= dt; var sp := float(def.speed)
	match state:
		"roam":
			_steer(goal, sp, dt, .9)
			if _breath < 0 and not eco.pen.has_area(): _enter("breathe"); goal = Vector2(pos.x + dir * 8, -1.4)
			elif plan().distance_to(goal) < 2 or t > 18:
				if rng.randf() < .5: _enter("feed"); goal = _ground_near(plan() + Vector2(dir * 3, 0))
				else: _pick_goal(); t = 0
		"breathe":
			_steer(goal, sp * 1.2, dt, .9)
			if pos.y > -2.2 or t > 25: _breath = rng.randf_range(50, 90); _enter("roam"); _pick_goal()
		"feed":
			_steer(goal, sp * .6, dt); if t > 12: _enter("roam"); _pick_goal()
		"flee":
			_flee_from(eco.sub.planar(), sp * 2.4, dt); if t > 3: _enter("roam"); _pick_goal()
	if state != "flee" and threat > .75 and ds < 6: _enter("flee")

func _octopus(dt: float, ds: float, threat: float) -> void:
	match state:
		"hide":
			vel = vel.lerp(Vector2.ZERO, dt * 4); effort = move_toward(effort, 0, dt * 2); camo = move_toward(camo, .94, dt * .7)
			if ds < 3.0 + threat * 2.0 and threat > .30: _ink()
			elif calm > 4.0 or ds > 19: _enter("roam")
		"roam":    # exposed: strolling around the den, tasting the rock
			camo = move_toward(camo, 0.0, dt * .5); effort = move_toward(effort, 0, dt)
			var g := home + Vector2(sin(eco.time * .11 + _phase * 9.0) * 1.6, 0)
			vel = vel.lerp(Vector2(clampf(g.x - pos.x, -1, 1) * .35, clampf(home.y - pos.y, -1, 1)), dt * 2)
			if t > 14 and rng.randf() < dt * .3: _enter("feed")
			if threat > .42 and ds < 15: _enter("hide")
		"feed":
			vel = Vector2.ZERO; camo = move_toward(camo, .1, dt)
			if t > 8: _enter("roam")
			if threat > .42 and ds < 15: _enter("hide")
		"flee":
			camo = move_toward(camo, 0, dt * 3); effort = move_toward(effort, 1.0, dt * 6)
			_steer(goal, float(def.speed), dt, 4.0); effort = 1.0; dir = -1 if vel.x > 0 else 1   # jets mantle-first
			if t > 2.6 or plan().distance_to(goal) < 1.2: _seat(); vel = Vector2.ZERO; _enter("hide")

func _ink() -> void:
	Game.ink.emit(plan()); _enter("flee"); calm = 0
	var away := signf(pos.x - eco.sub.position.x); goal = plan() + Vector2(away * 8, 2)
	for i in 10:
		var g := plan() + Vector2(away * rng.randf_range(4, 11) * (1 if i < 7 else -1), rng.randf_range(0, 6))
		if eco.stream.clearance(g) > .9: goal = g; break

func _crab(dt: float, ds: float) -> void:
	if state == "roam": 
		vel.x = lerpf(vel.x, signf(goal.x - pos.x) * float(def.speed), dt * 4)
		if absf(goal.x - pos.x) < .4 or t > 6: _enter("feed"); goal.x = home.x + rng.randf_range(-4, 4)
	elif state == "feed":
		vel.x = lerpf(vel.x, 0, dt * 6); if t > 4: _enter("roam")
	elif state == "guard":
		vel.x = lerpf(vel.x, 0, dt * 6); if ds > 5: _enter("roam")
	if ds < 4 and state != "guard": _enter("guard")
	effort = clampf(absf(vel.x) / .6, 0, 1.4) if state != "guard" else .9
	# walk the surface; steps too tall turn it around
	var y := pos.y + 1.0; var nx := pos.x + vel.x * dt * 6
	while y > pos.y - 1.5 and eco.stream.clearance(Vector2(nx, y)) > .1: y -= .15
	if y >= pos.y + .85: goal.x = pos.x - signf(vel.x) * 3; vel.x = 0
	else: vel.y = clampf((y - pos.y) * 5, -2, 2)
	dir = 1

func _ray(dt: float, ds: float, threat: float) -> void:
	var sp := float(def.speed)
	match state:
		"bury":
			vel = vel.lerp(Vector2.ZERO, dt * 5); effort = move_toward(effort, 0.0, dt); camo = move_toward(camo, .85, dt * .5)
			if ds < 3.5 + threat * 5.0: Game.puff.emit(plan(), 1.4); _enter("flee")
			elif t > 60: _enter("roam"); _pick_goal()
		"roam":
			camo = move_toward(camo, 0, dt); _steer(goal, sp * .8, dt, .8)
			if plan().distance_to(goal) < 2 or t > 16:
				if id == "eagle_ray" and rng.randf() < .4: _enter("feed"); goal = _ground_near(plan())
				else: _pick_goal(); t = 0
			if float(def.curious) > 0 and ds < (16 if id != "star_manta" or not sub_lit() else 45) and threat < .5 and rng.randf() < dt * (.1 if id != "star_manta" else .6): _enter("follow")
		"follow":
			_steer(eco.sub.planar() + Vector2(-6.5 * eco.sub.face_dir, 2.5 + sin(eco.time * .4) * 2), sp * 1.3, dt, .9)
			if t > 20 or threat > .8: _enter("roam"); _pick_goal()
		"feed":
			_steer(goal, sp * .6, dt)
			if t > 9: _enter("bury"); _seat()
		"flee":
			camo = move_toward(camo, 0, dt * 3); _flee_from(eco.sub.planar() - Vector2(0, 3), sp * 2.0, dt); if t > 3: _enter("roam"); home = plan(); _pick_goal()

func _jelly(dt: float, ds: float) -> void:
	var beat := pow(maxf(0, sin(eco.time * float(def.beat) * 1.0 + _phase * TAU)), 2.0)
	var push := Vector2((goal.x - pos.x) * .02, clampf(home.y - pos.y, -2, 2) * .25 + beat * .5 - .22)
	vel = vel.lerp(push + eco.current_at(plan()) * .8 + eco.avoid(plan(), 1.6), dt * 1.2)
	if ds < 3.2: vel += (plan() - eco.sub.planar()).normalized() * dt * (1.5 + eco.sub.velocity().length())
	effort = 1.0; if t > 30: t = 0; _pick_goal()

func _shark(dt: float, ds: float, threat: float) -> void:
	var sp := float(def.speed); var sub := eco.sub
	match state:
		"roam":
			_steer(goal, sp * .75, dt, .9)
			if plan().distance_to(goal) < 3 or t > 15: _pick_goal(); t = 0
			if threat > .62 and ds < 38: _enter("look")
			elif (ds > 11 or threat < .3) and rng.randf() < dt * .06: _seek_prey()
		"look":     # drawn by thrashing motors: circles, bumps once, loses interest
			var a := eco.time * .5; _steer(sub.planar() + Vector2(cos(a) * 9, sin(a) * 3.5), sp * 1.35, dt, 1.4)
			if t > 16 or (t > 6 and threat < .3): _enter("roam"); _pick_goal()
		"hunt": _hunt(dt, 2.5)

## Curious, fast and easily bored: circles a quiet hull, loops, surfaces for air.
func _sealion(dt: float, ds: float, threat: float) -> void:
	_breath -= dt; var sp := float(def.speed); var sub := eco.sub
	match state:
		"roam":
			_steer(goal, sp * .7, dt, 1.3)
			if plan().distance_to(goal) < 2 or t > 9: _pick_goal(); t = 0
			if _breath < 0: _enter("breathe"); goal = Vector2(pos.x + dir * 6, -1.2)
			elif ds < 20 and threat < .5: _enter("play")
		"play":
			var a := eco.time * 1.25 + _phase * TAU; var c := sub.planar() + sub.velocity() * .8
			_steer(c + Vector2(cos(a) * (6.0 + 2.0 * sin(a * .37)), sin(a) * 3.4 + sin(a * 2.3)), sp * 1.35, dt, 3.4); mesh.rotation.x = lerp_angle(mesh.rotation.x, sin(eco.time * .9 + _phase * 5) * 2.6, dt * 3)
			if _breath < 0: _enter("breathe"); goal = Vector2(pos.x + dir * 6, -1.2)
			elif threat > .85 or ds > 26: _enter("flee")
		"breathe":
			_steer(goal, sp, dt, 2.0)
			if pos.y > -2.2 or t > 9: _breath = rng.randf_range(22, 40); _enter("roam"); _pick_goal()
		"flee":
			_flee_from(sub.planar(), sp * 1.8, dt)
			if t > 2: _enter("roam"); _pick_goal()

var _lane := INF      # depth of this pass, drawn toward a quiet submarine
func _whale(dt: float) -> void:
	# a long migration arc: far silhouette, close pass behind the gameplay plane, away again
	var span := 95.0; var u := t / span; var sub: Submarine = eco.sub; var sp := sub.planar()
	if u > 1.0: _enter("pass"); t = -rng.randf_range(25, 50); dir = -dir; facing = dir; u = 0
	if t < 0: mesh.visible = false; _lane = home.y; return
	mesh.visible = true
	if _lane == INF: _lane = home.y
	var guest := absf(sp.x - home.x) < 75.0 and sp.y < -42.0
	if guest: _lane = move_toward(_lane, clampf(sp.y + (3.0 if sub.noise < .55 else 15.0), float(def.y[0]), float(def.y[1])), dt * 1.5)
	var x := home.x + dir * lerpf(-120, 120, u); var mid := sp.x if guest else home.x
	var near := exp(-pow((x - mid) / 34.0, 2.0)) * (1.0 if sub.noise < .8 or not guest else .6)
	var y := _lane + sin(u * PI * 2.0) * 3.0
	var z := lerpf(pos.z, lerpf(float(def.z[0]), float(def.z[1]), near), clampf(dt * .8, 0, 1)) if t > .5 else float(def.z[0])
	vel = Vector2((x - pos.x) / maxf(dt, .001), (y - pos.y) / maxf(dt, .001)).limit_length(4) if t > .1 else Vector2(dir, 0)
	pos = Vector3(x, y, z); effort = .8
	mat.set_shader_parameter("hide", lerpf(.86, .34, near))

# ------------------------------------------------------------ in a fight (play/trench.gd)
var tr: Trench
func challenge(t_: Trench) -> void: tr = t_
func recall() -> void: tr = null
func soft() -> float: return 1.0
func body_at(_p: Vector2, _r: float) -> String: return ""          # "body" can be hurt, anything else turns blows aside
func wound(_d: float) -> void: pass
func strike(d: float, _at: Vector2, _heavy: bool) -> float: wound(d); return d * soft()
func dodged() -> void: pass                                       # the boat slipped a blow
func hooks() -> Array: return []                                  # what the winch can take hold of: {at, kind}
func hooked(_kind: String) -> Dictionary: return {}               # the boat has come up the line: struck, or the next hold
func signs(_h: Hud, _s: Callable, _m: float) -> void: pass
func _stage(_st: int) -> void: pass
