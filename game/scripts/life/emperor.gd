class_name Emperor
extends Creature
## The Emperor of Midnight Canyon. One animal, one temper. Ten limbs are simulated as curves every tick and swept by
## the creature shader; whatever a limb does to the submarine is decided by where that curve really is.
## Plan: lair -> stalk -> reveal -> inspect -> (display -> lair) or (defend -> grip? -> flee -> lair)

const N := 24
const BULK := 1.3
const ARENA := Rect2(1476, -332, 80, 92)              # open canyon where it will come out to a visitor
const LAIR := Vector2(1557, -350)
const PATH := [Vector2(1492, -322), Vector2(1488, -352), Vector2(1514, -357), LAIR]
const LABEL := {"lair": "resting", "stalk": "stalking", "reveal": "stalking", "inspect": "investigating", "display": "displaying", "defend": "defending territory", "grip": "defending territory", "flee": "fleeing"}
const TELL := {"strike": 1.35, "sweep": 1.0, "jet": .9}

var ang := PI                 # where the arms point
var roll := PI                # 0 when facing right, PI when facing left, so the back stays up
var side := 1.0               # which side of the submarine it keeps to
var temper := 0.0             # 0 curious .. 1 has had enough
var trust := 0.0
var flush := 0.0
var shine := 0.0
var veil := 1.0               # 1 lost in the dark
var arms: Array = []          # {P, L, base, fan, curl, ph, z, mat, mesh, tent}
var act := ""                 # current attack
var act_t := 0.0
var hit := false
var locked := Vector2.ZERO
var blows := 0
var struggle := 0.0
var held := Vector2.ZERO
var ink_at := Vector2.INF
var murk := 0.0
var cool := 0.0
var _way := 0
var _beat := 0.0
var _was_lit := true
var _eyes: Array = []
var _fill: OmniLight3D
var _drop := 0

func setup(e: Ecosystem, sid: String, at: Vector2, sd: int) -> void:
	eco = e; id = sid; def = Data.species[sid]; home = at; rng.seed = sd; size_k = 1.0; variant = 0
	pos = Vector3(LAIR.x, LAIR.y, -5.5); state = "lair"; cool = 0.0
	var s: Node3D = (load("res://models/emperor.glb") as PackedScene).instantiate(); var got := {}
	for c in s.find_children("*", "MeshInstance3D", true, false): got[String(c.name)] = c.mesh
	s.free()
	mat = Submarine.rig_mat({"rig": 8, "body": 26.0, "grain": .34}); mesh = _part(got.Body, mat, self)
	for z in [1.0, -1.0]:
		var ball := Node3D.new(); ball.position = Vector3(.05, .18, 1.52 * z); ball.rotation.y = 0.0 if z > 0 else PI; add_child(ball)
		_part(got.Eye, Submarine.rig_mat({"glow": .8}), ball); var pu := _part(got.Pupil, Submarine.rig_mat({"glow": .9}), ball); _eyes.append(pu)
	_fill = OmniLight3D.new(); _fill.light_color = Color("ffc4b0"); _fill.omni_range = 30; _fill.light_energy = 0.0; _fill.omni_attenuation = .8; add_child(_fill); _fill.position = Vector3(3, 6, 12)
	var am := WorldStream.glb_mesh("res://models/emperor_arm.glb"); var tm := WorldStream.glb_mesh("res://models/emperor_tentacle.glb")
	# base = angle round the crown; fan = heading in the picture plane; z = the depth it settles at
	for q in [[1.45, .74, 1.0, -7.0], [.75, .46, -1.0, -3.0], [.15, .22, 1.0, -.6], [-.55, -.18, -1.0, .2], [-1.2, -.52, 1.0, -1.6], [-1.75, -.80, -1.0, -6.0], [2.4, .40, -1.0, -11.0], [-2.5, -.36, 1.0, -10.0], [.5, .06, 1.0, -2.0], [-.9, -.30, -1.0, -3.4]]:
		var tent := arms.size() > 7; var m := Submarine.rig_mat({"rig": 9, "body": 34.0 if tent else 24.0, "grain": .30, "flip": 1.0})
		var mi := _part(tm if tent else am, m, self); mi.top_level = true; mi.global_transform = Transform3D.IDENTITY
		var P := PackedVector3Array(); P.resize(N); P.fill(pos)
		arms.append({"P": P, "L": 30.0 if tent else rng.randf_range(21.0, 25.0), "len": 1.0, "base": q[0], "fan": q[1], "curl": q[2], "ph": rng.randf() * 6.28, "z": q[3], "mat": m, "mesh": mi, "tent": tent})
	_pose_all(1.0, true); _show()

func _part(m: Mesh, mt: ShaderMaterial, to: Node3D) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; i.custom_aabb = AABB(Vector3(-4000, -4000, -200), Vector3(8000, 8000, 400)); to.add_child(i); return i

func radius() -> float: return 3.4
func label() -> String: return LABEL[state]
func near() -> bool: return veil < .75
func away() -> float: return side
func _axis() -> Vector2: return Vector2.from_angle(ang)

# ---------------------------------------------------------------- mind
func step(dt: float) -> void:
	t += dt; cool -= dt; var sub := eco.sub; var sp := sub.planar(); var inside := ARENA.has_point(sp) and not sub.docked
	murk = move_toward(murk, 0.0, dt / 15.0); _heart(dt, sp)
	var lit := sub.lights and sub.battery > 0; var flash := lit and not _was_lit; _was_lit = lit
	var ping: bool = eco.pinged; eco.pinged = false
	var quiet := sub.noise < .34
	if state in ["reveal", "inspect", "display"]:
		var d := plan() - sp; var glare := lit and d.x * sub.face_dir > 0 and d.length() < 20.0 and absf(d.y) < 2.0 + absf(d.x) * .34
		temper += dt * (maxf(sub.noise - .42, 0.0) * .42 + (.045 if glare else 0.0) - (.05 if quiet and not lit else .012)) + (.34 if ping else 0.0)
		temper = maxf(temper, 0.0)
	match state:
		"lair": _lair(dt, sp, inside)
		"stalk":
			_hover(sp + Vector2(side * lerpf(50, 33, clampf(t / 9.0, 0, 1)), 4.0), dt, 9.0); veil = lerpf(veil, .82, dt); pos.z = lerpf(pos.z, -16.0, dt * .6)
			if not inside: _leave()
			elif t > 9.0: _enter("reveal"); Sfx.play("squid", .9)
		"reveal":
			_hover(sp + Vector2(side * 23.0, 2.6), dt, 4.2); veil = move_toward(veil, 0.0, dt / 5.0); pos.z = lerpf(pos.z, -5.5, dt * .7)
			if t > 6.0: _enter("inspect"); Game.p.emperor.met = int(Game.p.emperor.met) + 1
		"inspect":
			trust += dt * (1.0 if temper < .5 else -.5) * (1.5 if quiet and not lit else .6)
			_hover(sp + Vector2(side * lerpf(23.0, 17.5, clampf(trust / 26.0, 0, 1)), 2.2 + sin(t * .3)), dt, 3.0)
			if temper > 1.0: _rouse()
			elif trust > 26.0: _enter("display"); Sfx.play("squid", .7, 1.35)
			elif not inside and sp.distance_to(plan()) > 46.0: _leave()
		"display":
			_hover(sp + Vector2(side * 16.0, 1.8 + sin(t * .4) * .8), dt, 2.4); shine = move_toward(shine, 1.0, dt * .5)
			if temper > 1.0: _rouse()
			elif t > 20.0: _leave()
		"defend": _defend(dt, sp)
		"grip": _grip(dt, sub, flash, ping)
		"flee": _flee(dt)
	if state != "display": shine = move_toward(shine, .22 if state == "lair" else 0.0, dt * .5)
	flush = move_toward(flush, {"defend": .55, "grip": .8, "flee": .35}.get(state, clampf(temper - .3, 0, .5)) + (.45 if act != "" and not _loose() else 0.0), dt * 2.2)
	_pose_all(dt); _touch(dt, sub); _show()

func _rouse() -> void: _enter("defend"); blows = 0; act = ""; act_t = 1.0; temper = 1.0; Sfx.play("squid", 1.0, .8); Game.thump.emit(.4)
func _leave() -> void: _enter("flee"); _way = 0; act = ""; temper = 0.0; trust = 0.0

func _heart(dt: float, sp: Vector2) -> void:       # you feel it before you see it
	_beat -= dt; var d := sp.distance_to(plan())
	if _beat > 0 or state == "lair" and d > 30 or d > 75: return
	_beat = lerpf(2.6, 1.05, clampf(maxf(temper, .8 if state in ["defend", "grip"] else 0.0), 0, 1)); Sfx.play("heart", clampf(1.1 - d / 80.0, .1, .9))

func _hover(want: Vector2, dt: float, speed: float) -> void:
	want.x = clampf(want.x, 1484.0, 1548.0 if state != "stalk" else 1575.0); want.y = clampf(want.y, -314.0, -248.0)
	var v := (want - plan()) * .7; vel = vel.lerp(v.limit_length(speed), clampf(dt * 1.4, 0, 1)); pos.x += vel.x * dt; pos.y += vel.y * dt
	var tilt := .33 + sin(t * .23) * .05; _turn((PI + tilt) if side > 0 else -tilt, dt, 1.2)

func _turn(to: float, dt: float, k: float) -> void:
	ang = lerp_angle(ang, to, clampf(dt * k, 0, 1)); roll = lerpf(roll, PI if cos(ang) < 0 else 0.0, clampf(dt * 2.0, 0, 1))

func _lair(dt: float, sp: Vector2, inside: bool) -> void:
	pos = pos.lerp(Vector3(LAIR.x, LAIR.y + sin(t * .5) * .5, -5.5), clampf(dt, 0, 1)); vel = Vector2.ZERO; _turn(PI + .06, dt, 1.0); veil = move_toward(veil, .12, dt * .3); temper = move_toward(temper, 0, dt * .05)
	var d := sp.distance_to(plan()); var sub := eco.sub
	if d < 34.0 and sub.noise > .7:                # not here: a warning breath down the passage
		temper += dt * .4
		if temper > .9: temper = .2; Sfx.play("jet", .9, .8); sub.apply_central_impulse(Vector3(-9.0, .6, 0) * sub.mass); Game.thump.emit(.5)
	if inside and cool <= 0:
		side = 1.0 if sp.x < 1512.0 else -1.0; var s := Vector2(clampf(sp.x + side * 50.0, 1440, 1575), -270); pos = Vector3(s.x, s.y, -30); veil = 1.0; trust = 0; temper = 0
		ang = PI if side > 0 else 0.0; roll = PI if side > 0 else 0.0; _enter("stalk"); _pose_all(1.0, true)

# ---------------------------------------------------------------- defence
func _loose() -> bool: return act != "" and act_t > TELL[act]
func _defend(dt: float, sp: Vector2) -> void:
	var sub := eco.sub; _hover(sp + Vector2(side * 19.0, 3.2), dt, 3.4 if act == "" else 1.0); act_t += dt; temper = maxf(temper - dt * .02, 0)
	if sp.distance_to(plan()) > 52.0: _leave(); return                       # you are allowed to leave
	if act == "":
		if act_t < 1.5: return
		if blows >= 5 or blows >= 2 and temper < .3: _squirt(); return
		act = ["strike", "sweep", "jet"][rng.randi() % 3] if blows else "strike"; act_t = 0; hit = false; blows += 1; Sfx.play("squid", .7, 1.15 if act == "strike" else .9)
		return
	var tell: float = TELL[act]
	if act_t < tell - .55: locked = sp                                      # aims, then commits: moving once the arms draw back is a dodge
	elif act_t < tell: pass
	elif act == "strike":
		if act_t - dt < tell: Sfx.play("jet", .6, 1.5)
		if act_t > tell + .9: _done()
	elif act == "sweep":
		if act_t - dt < tell: Sfx.play("jet", .5, 1.0)
		if act_t > tell + 1.3: _done()
	elif act == "jet":
		if act_t - dt < tell: Sfx.play("jet", 1.0); Game.puff.emit(plan() + _axis() * 5, 1.4)
		if covered(sp): pass
		elif act_t < tell + 1.4: sub.apply_central_force(Vector3(-side * 15.0, sin(act_t * 5.0) * 3.0, 0) * sub.mass)
		if act_t > tell + 1.6: _done()

func _done() -> void: act = ""; act_t = 0.0; temper -= .12

## Rock between you and it stops an arm.
func covered(sp: Vector2) -> bool:
	var d := plan() + _axis() * 3.0 - sp; return eco.stream.march(sp, d.normalized(), d.length()) < d.length() - 1.5

func _strike_hits(sub: Submarine) -> void:
	hit = true; var sp := sub.planar(); Sfx.play("slap", .9); Game.thump.emit(.6)
	if covered(sp): return
	if act == "strike" and blows >= 2 and (blows == 2 or rng.randf() < .5): _enter("grip"); act = ""; struggle = 0; held = sp; Game.aim("defence", true); return
	sub.hurt(7.0 if act == "strike" else 5.0, "collision"); sub.apply_central_impulse(Vector3(-side * 7.0, rng.randf_range(-3, 3), 0) * sub.mass)

func _grip(dt: float, sub: Submarine, flash: bool, ping: bool) -> void:
	_hover(held + Vector2(side * 15.0, 2.5), dt, 2.0); held += Vector2(side * .5, -1.1) * dt if eco.stream.clearance(held + Vector2(0, -3)) > 1.5 else Vector2.ZERO
	var d := held + Vector2(sin(t * 2.3) * .7, sin(t * 3.1) * .5) - sub.planar(); sub.apply_central_force(Vector3(d.x, d.y, 0).limit_length(5.0) * sub.mass * 26.0 - sub.linear_velocity * sub.mass * 5.0)
	if sub.hull > 22.0: sub.hurt(dt * 1.6, "collision", true)
	struggle += dt * (.62 if sub.boosting else 0.0) + (.5 if flash else 0.0) + (.5 if ping else 0.0) + dt * (.8 if eco.torch else 0.0) + dt * (.22 if sub.silent and not sub.lights else 0.0)
	struggle = maxf(struggle - dt * .04, 0)
	if struggle >= 1.0 or t > 16.0: release()

func release() -> void:
	if state != "grip": return
	eco.sub.apply_central_impulse(Vector3(-side * 5.0, 1.0, 0) * eco.sub.mass); _drop += 1; eco.shed.emit("sucker_ring", "emperor_ring_%d_%d" % [Game.p.days, _drop], eco.sub.planar() + Vector2(side * 2.5, -.5)); _squirt()

func _squirt() -> void:
	ink_at = plan() + _axis() * 7.0; murk = 1.0; Sfx.play("jet", 1.0, .8); Sfx.play("squid", .8, 1.3)
	for i in 9: Game.ink.emit(ink_at + Vector2(rng.randf_range(-9, 9), rng.randf_range(-5, 5)))
	_leave()

func _flee(dt: float) -> void:                     # mantle first, down through the slot to the court
	var g: Vector2 = PATH[_way]; var v: Vector2 = g - plan(); var pulse := .55 + .6 * pow(maxf(0, sin(t * 3.4)), 2.0)
	vel = vel.lerp(v.normalized() * (15.0 if t < 3.0 else 9.0) * pulse, clampf(dt * 2.4, 0, 1)); pos += Vector3(vel.x, vel.y, 0) * dt; pos.z = lerpf(pos.z, -7.0, dt * .5); veil = move_toward(veil, .25, dt * .2)
	if _way < PATH.size() - 1: _turn((-v).angle(), dt, 2.2)
	else: _turn(PI + .06, dt, 1.2)
	if v.length() < 4.0:
		_way += 1
		if _way >= PATH.size(): _enter("lair"); cool = 70.0

## Limbs in the plane of play are solid.
func _touch(dt: float, sub: Submarine) -> void:
	if sub.docked or state in ["flee"]: return
	var sp := sub.planar(); var hr: float = sub.rig.radius
	if act == "strike" and _loose() and not hit:
		for i in [8, 9]:
			var P: PackedVector3Array = arms[i].P
			for j in range(N / 2, N): if Vector2(P[j].x, P[j].y).distance_to(sp) < hr + .7: _strike_hits(sub); return
	for i in [2, 3]:
		var P: PackedVector3Array = arms[i].P
		for j in range(3, N):
			if absf(P[j].z) > 2.4: continue
			var d := sp - Vector2(P[j].x, P[j].y); var gap := d.length() - hr - .45 * (1.0 - float(j) / N)
			if gap > .6: continue
			if act == "sweep" and _loose() and not hit: _strike_hits(sub); return
			sub.apply_central_force(Vector3(d.x, d.y, 0).normalized() * sub.mass * 5.0 * clampf(.6 - gap, 0, 1.2)); break
	var h := sp - plan()
	if h.length() < 6.5: sub.apply_central_force(Vector3(h.x, h.y, 0).normalized() * sub.mass * 9.0 * (6.5 - h.length()) / 6.5); temper += dt * .08 if state == "inspect" else 0.0

## Close enough to plant the tracking tag?
func in_reach(sp: Vector2) -> bool:
	if not state in ["inspect", "display", "lair", "grip"] or veil > .5: return false
	if sp.distance_to(plan()) < 9.0: return true
	for i in [2, 3]:
		for p in arms[i].P: if Vector2(p.x, p.y).distance_to(sp) < 3.4: return true
	return false

# ---------------------------------------------------------------- limbs
func _pose_all(dt: float, snap := false) -> void:
	var b := _basis(); var sub := eco.sub; var sp := sub.planar() if sub else plan()
	for i in arms.size():
		var a: Dictionary = arms[i]; var root: Vector3 = pos + b * Vector3(1.6, sin(a.base) * 1.0, cos(a.base) * 1.0) * BULK; var want := _pose(a, i, root, sp)
		var P: PackedVector3Array = a.P; var seg: float = a.L * a.len / (N - 1); P[0] = root
		var quick := 3.4 if act != "" and _loose() and i in [2, 3, 8, 9] else (1.8 if state in ["grip", "flee"] else 1.0)
		for j in range(1, N):
			var s := float(j) / (N - 1); var q := want[j] if snap else P[j].lerp(want[j], 1.0 - exp(-dt * lerpf(7.0, 2.0, s) * quick))
			var d := q - P[j - 1]; P[j] = P[j - 1] + (d.normalized() if d.length() > .001 else Vector3.RIGHT) * seg
		a.P = P

func _pose(a: Dictionary, i: int, root: Vector3, sp: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array(); out.resize(N); out[0] = root; var f := -1.0 if cos(ang) < 0 else 1.0     # mirror so "up" fans up either way
	var g: float = t * .55 + a.ph; var fan: float = a.fan; var curl: float = a.curl * (10.5 + sin(g * .6) * 2.5); var wave := .85; var length := 1.0; var z: float = a.z; var warm := 0.0
	match state:
		"flee": fan *= .18; curl *= .12; wave = .25; z = pos.z + (a.z + 4.0) * .3
		"lair": curl *= 1.25; fan *= .75; length = .72
		"display": fan *= 1.18; curl *= .8; wave = .8
		"defend": fan *= 1.1; curl *= .7
	var goal := Vector2.INF; var wrap := false
	if i in [2, 3] and state in ["inspect", "display"] and temper < .7: goal = sp + Vector2(side * (1.6 if i == 2 else .4), (2.1 if i == 2 else -2.3) + sin(g * 1.3) * .5); warm = clampf(trust / 9.0 + (1.0 if state == "display" else 0.0), 0, 1)
	if state == "grip" and i in [2, 3, 8, 9]: goal = sp + Vector2(side * (i % 4 - 1.2) * .7, 0); wrap = true; warm = 1.0
	if act == "strike" and a.tent:
		if act_t < TELL.strike: length = lerpf(1.0, .30, smoothstep(0, .8, act_t)); curl *= 1.6
		else:
			var k := act_t - TELL.strike; var o := Vector2(0, .7 if i == 8 else -.7); var ln := (locked + o - Vector2(root.x, root.y)); var full := ln.normalized() * minf(ln.length() + 2.5, 34.0); var e := smoothstep(0, .24, k) * (1.0 - smoothstep(.45, .9, k))
			length = maxf(.12, full.length() * e / float(a.L)); a.len = length
			for j in range(1, N): var s := float(j) / (N - 1); out[j] = Vector3(root.x, root.y, lerpf(root.z, 0.0, minf(s * 1.5, 1))) + Vector3(full.x, full.y, 0) * e * s
			return out
	if act == "sweep" and i in [2, 3]:
		var k2 := clampf((act_t - TELL.sweep) / 1.0, 0, 1); var up := lerpf(0.0, 1.25, smoothstep(0, .9, act_t)); fan = (up - 2.2 * smoothstep(0, 1, k2)) * (1.0 if i == 2 else .86); curl = -3.0 * (1.0 - k2 * 2.0); wave = .1; z = 0.0
	a.len = lerpf(a.len, length, .08) if a.len > .2 else maxf(a.len, .2) + .02
	var seg: float = a.L * a.len / (N - 1); var th := ang + fan * f; var p := root
	for j in range(1, N):
		var s := float(j) / (N - 1); th += f * (curl * pow(s, 1.7) * .9 - a.fan * 1.0 * (1.0 - s) * .9 + sin(s * 5.2 - g * 1.7) * wave * 2.4) / (N - 1)
		p += Vector3(cos(th) * seg, sin(th) * seg, 0); p.z = lerpf(root.z, z, smoothstep(0.0, .55, s)) + sin(s * 4.0 + g) * .5; out[j] = p
	if goal.is_finite() and warm > 0:
		var r2 := Vector2(root.x, root.y); var c1 := r2 + Vector2.from_angle(ang + a.fan * f) * 7.0; var c2 := goal + (goal - sp).normalized() * 3.0 + Vector2(side * 4.0, 0); var run := 0.0; var prev := root; var n := 0; var turn := 0.0
		var span := r2.distance_to(goal) * 1.12; var L: float = a.L * a.len
		for j in range(1, N):
			var along := L * j / (N - 1); var q: Vector3
			if along < span:
				var u := along / span; var e2 := r2.bezier_interpolate(c1, c2, goal, u); q = Vector3(e2.x, e2.y, lerpf(root.z, .4 if not wrap else 1.4, smoothstep(.2, .95, u)))
			else:
				turn += L / (N - 1) / (1.7 if wrap else 1.25)
				if wrap: q = Vector3(goal.x - side * (turn * .32 - .6), goal.y + sin(turn * a.curl) * 1.75, cos(turn) * 1.75)      # round and round the hull
				else: var rr := 1.25 * maxf(.35, 1.0 - turn * .07); q = Vector3(goal.x - side * sin(turn) * rr, goal.y + (1.0 if i == 2 else -1.0) * (rr * (1.0 - cos(turn))), .4)
			out[j] = out[j].lerp(q, warm)
	return out

func _basis() -> Basis: return Basis(Vector3.BACK, ang) * Basis(Vector3.RIGHT, roll + .22 * signf(cos(roll) + .001))

func _show() -> void:
	transform = Transform3D(_basis().scaled(Vector3.ONE * BULK), pos); var vis := veil < .985; mesh.visible = vis; effort = .5 + vel.length() * .1
	_fill.light_energy = (1.0 - veil) * (3.4 + flush * 1.2 + shine * 1.0); var c4 := Vector4(0, effort, .5, 0)
	var look := (eco.sub.planar() - plan()).normalized() if eco.sub else Vector2.LEFT; var lk := (_basis().inverse() * Vector3(look.x, look.y, 0))
	for i in 2:
		var pu: MeshInstance3D = _eyes[i]; var sx := 1.0 if i == 0 else -1.0; pu.position = pu.position.lerp(Vector3(lk.x * sx * .24, lk.y * .22, 0), .06)
		var bright := eco.sub != null and eco.sub.lights; pu.scale = pu.scale.lerp(Vector3(.85, .85, 1.0) if bright else Vector3(1.45, 1.45, 1.02), .03); (pu.get_parent() as Node3D).visible = vis
		for k in pu.get_parent().get_children(): k.material_override.set_shader_parameter("hide", veil * .9 if veil > .02 else 0.0)
	var h := veil * .92 if veil > .02 else 0.0
	mat.set_shader_parameter("custom", c4); mat.set_shader_parameter("hide", h); mat.set_shader_parameter("flush", flush); mat.set_shader_parameter("key", .42 * (1.0 - veil)); mat.set_shader_parameter("shine", shine)
	for a in arms:
		var sp4 := PackedVector4Array(); sp4.resize(N)
		for j in N: sp4[j] = Vector4(a.P[j].x, a.P[j].y, a.P[j].z, 0)
		a.mat.set_shader_parameter("spine", sp4); a.mat.set_shader_parameter("hide", h * .9); a.mat.set_shader_parameter("flush", flush); a.mat.set_shader_parameter("key", (.42 if a.z > -5.0 else .12) * (1.0 - veil)); a.mat.set_shader_parameter("shine", shine); a.mat.set_shader_parameter("flip", 1.0 if a.curl > 0 else -1.0); a.mesh.visible = vis
