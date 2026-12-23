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
const LABEL := {"lair": "resting", "stalk": "stalking", "reveal": "stalking", "inspect": "investigating", "display": "displaying", "defend": "defending territory", "grip": "defending territory", "flee": "fleeing", "duel": "defending territory"}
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
var _fill: OmniLight3D
var _drop := 0

func setup(e: Ecosystem, sid: String, at: Vector2, sd: int) -> void:
	eco = e; id = sid; def = Data.species[sid]; home = at; rng.seed = sd; size_k = 1.0; variant = 0
	pos = Vector3(LAIR.x, LAIR.y, -5.5); state = "lair"; cool = 0.0
	skin = JSON.parse_string(FileAccess.get_file_as_string("res://art/squid/squid.json"))
	mat = _paint("body"); mesh = _part(_sheet("body", 0.0), mat, self); mat.set_shader_parameter("rig", 3); mat.set_shader_parameter("mpp", 1.0 / PPM / BULK)
	var pm := _paint("pupil"); pupil = _part(_sheet("pupil", 0.0), pm, self)
	_fill = OmniLight3D.new(); _fill.light_color = Color("ffc4b0"); _fill.omni_range = 30; _fill.light_energy = 0.0; _fill.omni_attenuation = .8; add_child(_fill); _fill.position = Vector3(3, 6, 12)
	# base = angle round the crown; fan = heading in the picture plane; z = the depth it settles at
	for q in [[1.45, .50, 1.0, -7.0], [.75, .32, -1.0, -3.0], [.15, .16, 1.0, -.6], [-.55, -.13, -1.0, .2], [-1.2, -.36, 1.0, -1.6], [-1.75, -.54, -1.0, -6.0], [2.4, .28, -1.0, -11.0], [-2.5, -.25, 1.0, -10.0], [.5, .06, 1.0, -2.0], [-.9, -.30, -1.0, -3.4]]:
		var tent := arms.size() > 7; var k: String = "arm_" + BRUSH[arms.size()]; var m := _paint(k); m.set_shader_parameter("rig", 9)
		var mi := _part(_ribbon(k, FLIP[arms.size()]), m, self); mi.top_level = true; mi.global_transform = Transform3D.IDENTITY
		var P := PackedVector3Array(); P.resize(N); P.fill(pos)
		arms.append({"P": P, "L": 30.0 if tent else rng.randf_range(21.0, 25.0), "len": 1.0, "base": q[0], "fan": q[1], "curl": q[2], "ph": rng.randf() * 6.28, "z": q[3], "mat": m, "mesh": mi, "tent": tent})
	_pose_all(1.0, true); _show()

func _part(m: Mesh, mt: ShaderMaterial, to: Node3D) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; i.custom_aabb = AABB(Vector3(-4000, -4000, -200), Vector3(8000, 8000, 400)); to.add_child(i); return i

## The animal is its painting (art/paint/squid.py): a body, a pupil that follows you, and arms swept along the simulated curves.
const PPM := 28.0
const PAINTED_AT := PI + .28          # where the painted arms point
const BRUSH := ["b", "a", "c", "d", "d", "b", "a", "b", "t", "t"]
const FLIP := [1.0, 1.0, 1.0, 1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0]
var skin: Dictionary
var pupil: MeshInstance3D
func _paint(k: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/painted.gdshader"); m.set_shader_parameter("art", load("res://art/squid/%s.png" % k)); m.set_shader_parameter("day", 0.0); m.set_shader_parameter("hide_tint", .5); m.set_shader_parameter("wake", 1.0); m.set_shader_parameter("crisp", .2)
	if skin[k].has("size"): m.set_shader_parameter("page", Vector2(skin[k].size[0], skin[k].size[1]))
	return m
## A cut-out turned so that its arms point along +X and its back is down, as the body frame has it when it faces left.
func _sheet(k: String, z: float) -> Mesh:
	var q: Dictionary = skin[k]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 28 if k == "body" else 1; var ny := 12 if k == "body" else 1
	for i in nx: for j in ny:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var uv := Vector2((i + c.x) / nx, (j + c.y) / ny); var w := Vector2(uv.x * q.size[0] - q.pivot[0], q.pivot[1] - uv.y * q.size[1]) / PPM / BULK; var l := w.rotated(-PAINTED_AT) if k == "body" else w.rotated(-PAINTED_AT)
			st.set_uv(uv); st.set_normal(Vector3.BACK); st.add_vertex(Vector3(l.x, -l.y, z))
	return st.commit()
func _ribbon(k: String, turned: float) -> Mesh:
	var q: Dictionary = skin[k]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var wide: Array = q.wide; var n := 110; var rows := 6
	for i in n: for j in rows:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var u := (i + c.x) / n; var v := (j + c.y) / rows; var f := u * (wide.size() - 1); var g := mini(int(f), wide.size() - 2); var w: float = lerpf(wide[g], wide[g + 1], f - g) / PPM; var y := 1.0 - v * 2.0
			st.set_uv(Vector2(u, v)); st.set_normal(Vector3.BACK); st.add_vertex(Vector3(u, y * w * turned, .5 * w * sqrt(maxf(1.0 - y * y, 0.0))))
	return st.commit()
func radius() -> float: return 3.4
func label() -> String: return LABEL[state]
func near() -> bool: return veil < .75
func away() -> float: return side
func _axis() -> Vector2: return Vector2.from_angle(ang)

# ---------------------------------------------------------------- mind
func step(dt: float) -> void:
	t += dt; cool -= dt; var sub := eco.sub; var sp := sub.planar(); var inside := ARENA.has_point(sp) and not sub.docked
	murk = move_toward(murk, 0.0, dt / 15.0); _heart(dt, sp)
	if tr: _was_lit = sub.lights; _bout(dt, sp, eco.pinged); _pose_all(dt); _show(); return
	var lit := sub.lights and sub.battery > 0; var flash := lit and not _was_lit; _was_lit = lit
	var ping: bool = eco.pinged
	var quiet := sub.noise < .34
	if state in ["reveal", "inspect", "display"]:
		var d := plan() - sp; var glare := lit and d.x * sub.face_dir > 0 and d.length() < 20.0 and absf(d.y) < 2.0 + absf(d.x) * .34
		temper += dt * (maxf(sub.noise - .42, 0.0) * .42 + (.045 if glare else 0.0) - (.05 if quiet and not lit else .012)) + (.34 if ping else 0.0)
		temper = 0.0 if Game.p.flags.get("squid_beat", false) else maxf(temper, 0.0)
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

func _rouse() -> void:
	if eco.trench and eco.trench.may_duel("squid"): eco.trench.duel(self); return
	_enter("defend"); blows = 0; act = ""; act_t = 1.0; temper = 1.0; Sfx.play("squid", 1.0, .8); Game.thump.emit(.4)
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
		var quick := 9.0 if tr and _reaching(i) else 3.4 if act != "" and _loose() and i in [2, 3, 8, 9] else (1.8 if state in ["grip", "flee"] else 1.0)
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
	if tr:
		var o9 := _fight_pose(a, i, root, f)
		if o9.size(): return o9
		if move == "daze": fan *= 1.25; curl *= .35; wave = 1.3
		if move == "lunge" and mt > warn() or move == "drag" and not i in [2, 3, 8, 9]: fan *= .18; curl *= .12; wave = .25
		if nick[i] > 0: length = .5; curl *= 1.8
		elif move == "strike" and i < 8 or move == "sweep" and i != 2 and i != 3: fan = fan * 1.9 + .25 * signf(fan); length = .62; z = minf(z, -3.0)          # out of the way of the ones that matter
	var goal := Vector2.INF; var wrap := false
	if i in [2, 3] and state in ["inspect", "display"] and temper < .7: goal = sp + Vector2(side * (1.6 if i == 2 else .4), (2.1 if i == 2 else -2.3) + sin(g * 1.3) * .5); warm = clampf(trust / 9.0 + (1.0 if state == "display" else 0.0), 0, 1)
	if (state == "grip" or tr and move == "drag") and i in [2, 3, 8, 9]: goal = sp + Vector2(side * (i % 4 - 1.2) * .7, 0); wrap = true; warm = 1.0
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

## A sheet is never shown edge on: it turns over quickly past the thin part.
func _basis() -> Basis: var c := cos(roll); return Basis(Vector3.BACK, ang) * Basis(Vector3.RIGHT, acos(clampf(signf(c + .0001) * maxf(absf(c), .30), -1, 1)))

## Painting pixels from the eye -> the body sheet's own frame, in pixels, as the shader bends it (y down).
func _local(p: Vector2) -> Vector2: var l := Vector2(p.x, -p.y).rotated(-PAINTED_AT); return l
func _show() -> void:
	transform = Transform3D(_basis().scaled(Vector3.ONE * BULK), pos); var vis := veil < .985; mesh.visible = vis; effort = .5 + vel.length() * .1
	_fill.light_energy = (1.0 - veil) * (3.4 + flush * 1.2 + shine * 1.0); var c4 := Vector4(0, effort, .5, 0)
	var look := (eco.sub.planar() - plan()).normalized() if eco.sub else Vector2.LEFT; var lk := (_basis().inverse() * Vector3(look.x, look.y, 0)); pupil.visible = vis
	pupil.position = pupil.position.lerp(Vector3(lk.x * .13, lk.y * .11, .06 * signf(cos(roll))), .06); pupil.scale = pupil.scale.lerp(Vector3.ONE * (.82 if eco.sub != null and eco.sub.lights else 1.12), .03)
	mat.set_shader_parameter("custom", c4); mat.set_shader_parameter("flush", flush)
	for m in [mat, pupil.material_override]: m.set_shader_parameter("lost", veil * .94 if veil > .02 else 0.0); m.set_shader_parameter("glow", .10 + shine * .35)
	var A := PackedVector4Array(); var B := PackedVector4Array(); A.resize(8); B.resize(8);
	for i in 3:          # the mantle ripples from the collar to the tip of the fins
		var at := Vector2(170 + i * 280, -50 - i * 80); var l := _local(at); var d := (_local(at + Vector2(100, -29)) - l).normalized(); A[i] = Vector4(l.x, l.y, d.x, d.y); B[i] = Vector4(260.0, sin(t * (1.5 + effort) - i * 1.1) * (.035 + .02 * i) * (1.0 + minf(vel.length() * .12, 1.0)), 1e5, 0)
	Soft.put(mat, "bend_a", A); Soft.put(mat, "bend_b", B); mat.set_shader_parameter("bend_n", 3)
	for a in arms:
		var sp4 := PackedVector4Array(); sp4.resize(N)
		for j in N: sp4[j] = Vector4(a.P[j].x, a.P[j].y, a.P[j].z, 0)
		Soft.put(a.mat, "spine", sp4); a.mat.set_shader_parameter("lost", clampf(veil * .94 + clampf((-a.z - 5.0) * .07, 0, .5), 0, 1)); a.mat.set_shader_parameter("flush", flush); a.mat.set_shader_parameter("glow", shine * .35); a.mesh.visible = vis

# ------------------------------------------------------------ the fight (play/trench.gd): three stages, and it is driven off, never killed
## Bolts sink into it and do little. What it cannot bear is to be cut: an arm that is stretched out can be gone through with the Saw.
## It reaches for what it sees, so a double left behind keeps its arms stretched tight. Cut, it hangs limp, and the winch takes the boat to its eye.
## In the dark it comes out of nowhere, and a sonar pulse finds it first.
const FULL := 330.0
const PLACE := [[Vector2(1514, -286), Vector2(32, 19), 38.0], [Vector2(1514, -286), Vector2(32, 19), 38.0], [Vector2(1543, -352), Vector2(28, 9.5), 30.0]]
const DOWN := [Vector2(1492, -316), Vector2(1493.5, -333), Vector2(1493, -350), Vector2(1512, -354.5), Vector2(1532, -352)]          # through the slot, into the court
const STRINGS := [[["strike"], ["sweep", "strike"], ["spread", "strike"]], [["ink", "lunge", "strike"], ["sweep", "spread"], ["lunge", "strike"], ["strike", "strike"]], [["lunge", "sweep", "strike"], ["spread", "strike", "strike"], ["ink", "lunge", "lunge", "strike"], ["sweep", "sweep", "strike"]]]
const WARN := {"strike": [1.05, .90, .78], "sweep": [1.0, .86, .74], "spread": [1.0, .90, .80], "lunge": [1.2, 1.05, .95]}
const NEED := [1, 2, 2]                      # cuts and slips before it hangs limp; an arm held tight by a double is enough on its own
const LANES := [0, 1, 4, 5, 8, 9]            # the arms it spreads
const GIRTH := 4.6                           # half the height of its body going by
var hp := FULL
var part_ := 0                               # stage: 0, 1, 2
var move := "rest"
var mt := 0.0
var plan_: Array = []
var cuts := 0
var blows_ := 0
var held_ := false                           # the double has its arms stretched tight
var deep := false                            # the way in was a double: it hurts more
var nick: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var learned := {}                            # what the company has already seen work
var _first := false
var _last := -1
var _gap := 1.0
var _struck := false
var _counted := false
var _volley := 0
var _aim := 0.0                              # spread: the heading of the middle
var _way_ := 0

func challenge(t_: Trench) -> void:
	tr = t_; state = "duel"; act = ""; hp = FULL; part_ = 0; plan_.clear(); cuts = 0; blows_ = 0; held_ = false; temper = 0; trust = 0; shine = 0; murk = 0; _go_to("rest"); _gap = .9; nick.fill(0.0)
	if veil > .5: var sp := eco.sub.planar(); side = 1.0 if sp.x < tr.centre.x else -1.0; pos = Vector3(tr.centre.x + side * tr.half.x * .7, tr.centre.y + 3.0, -5.5); ang = PI if side > 0 else 0.0; roll = ang; _pose_all(1.0, true)
func recall() -> void: tr = null; _leave(); cool = 40.0; veil = maxf(veil, .3)
func soft() -> float: return 1.0 if move == "daze" else .15
func strike(d: float, _at: Vector2, heavy: bool) -> float:
	if move in ["roar", "drag", "beaten"]: return 0.0
	var a := d * (1.0 if heavy else soft()); flush = 1.0; _lose(a); return a
func wound(d: float) -> void: if not move in ["roar", "drag", "beaten"]: _lose(d)
func _lose(d: float) -> void:
	hp -= d; var st := 0 if hp > FULL * .66 else (1 if hp > FULL * .33 else 2)
	if st > part_ or hp <= 0 and part_ < 2: _stage(part_ + 1)          # no blow is hard enough to skip a stage
	elif hp <= 0: hp = 0; plan_.clear(); murk = 0; _go_to("beaten"); tr.state = "won"; tr.clock = 0; Sfx.play("squid", 1.0, .6); Game.thump.emit(.8); tr.main.hud.announce("The Emperor gives way")
func _stage(st: int) -> void:
	part_ = st; hp = FULL * [1.0, .66, .33][st]; plan_.clear(); cuts = 0; held_ = false; tr.reached(st); tr._unhook(); Sfx.play("squid", 1.0, .55); Sfx.play("rumble", 1.0, .8); Game.thump.emit(1.0); var s: Submarine = tr.main.sub; s.hull = minf(s.hull + 35.0, 100.0); s.safe = 2.6; tr.say(s.planar(), "Hull +35")
	if st == 2: murk = 0; _way_ = 0; _go_to("drag"); tr.main.hud.announce("It takes you down")
	else: _go_to("roar"); _cloud(); tr.main.hud.announce("It puts out the light")
func _go_to(m: String) -> void: move = m; mt = 0.0; _struck = false; _counted = false; _volley = 0; held_ = false
func warn() -> float: return float(WARN[move][part_]) + (.2 if _first else 0.0)          # the first of a string gives a little more
## "body" can be hurt.
func body_at(p: Vector2, r: float) -> String:
	if veil > .6: return ""
	var b := plan() - _axis() * 17.0; return "body" if Geometry2D.get_closest_point_to_segment(p, plan() + _axis() * 1.5, b).distance_to(p) < 3.0 + r else ""

# ---- the ways in
func _reaching(i: int) -> bool: return move == "strike" and i > 7 and mt > warn() or move == "sweep" and i in [2, 3] or move == "spread" and i in LANES or move == "drag" and i in [2, 3, 8, 9]
## The arms that are out and stretched just now: what can hurt, and what can be cut.
func out() -> Array:
	var k := mt - warn() if WARN.has(move) else -1.0; if k < 0: return []
	match move:
		"strike": return [8, 9] if k < .28 + hold() else []
		"sweep": return [2, 3] if k < .5 else []
		"spread": return LANES.filter(func(i): return LANES.find(i) < 6 - _volley) if fmod(k, BEAT) < .42 and k < BEAT * 2 else []
	return []
const BEAT := .95
func hold() -> float: return 1.9 if held_ else (.3 if _struck else .85)
func gap_to(i: int, p: Vector2) -> float:
	var P: PackedVector3Array = arms[i].P; var g := 1e9
	for j in range(4, N): if absf(P[j].z) < 4.0: g = minf(g, Geometry2D.get_closest_point_to_segment(p, Vector2(P[j - 1].x, P[j - 1].y), Vector2(P[j].x, P[j].y)).distance_to(p) - .55 * (1.0 - float(j) / N))
	return g
func _arms_out(sp: Vector2) -> void:
	var s := eco.sub; var hr: float = s.rig.radius; var k := mt - warn()
	for i in out():
		var g := gap_to(i, sp) - hr
		if s.dash_t > 0 and tr.saw and not _counted and g < 1.1: _cut_(i, sp); return
		if not _struck and g < .25 and (move != "strike" or k < .3 and not held_) and (move != "spread" or fmod(k, BEAT) < .22): _struck = true; tr.hurt({"strike": 20.0, "sweep": 16.0, "spread": 14.0}[move], Vector2(-side * 9.0, 3.0)); return
		if not _struck and g < 4.5 and fmod(k, BEAT) < .3 and not held_ and s.dash_t > -.12 and s.safe > 0: _struck = true; tr.slipped(); return          # out of its way by a hair counts
func _cut_(i: int, at: Vector2) -> void:
	_counted = true; _struck = true; nick[i] = 1.6; cuts += 1; learned["cut"] = true; flush = 1.0; _lose(12.0); if move in ["roar", "drag", "beaten"]: return
	tr.say(at, "Cut!"); tr.main.freeze(120, .08); Game.thump.emit(.6); Sfx.play("claw", 1.0, .7); Sfx.play("squid", .8, 1.5); Fx.keep._burst(at, 26, .7, Color(1, .45, .62, .95), Vector2(.12, .5), 11.0, 2); eco.sub.dashes = minf(eco.sub.dashes + 1.0, eco.sub.def.dash)
	deep = held_; if held_ or cuts >= NEED[part_]: _limp()
func dodged() -> void:
	if _counted or not WARN.has(move): return
	_counted = true; cuts += 1; if cuts >= NEED[part_] and move == "lunge": deep = false; _over = true
var _over := false
func _limp() -> void:
	plan_.clear(); cuts = 0; _over = false; tr._undouble(); for i in nick.size(): nick[i] = maxf(nick[i], 1.0)
	_go_to("daze"); veil = minf(veil, .2); Sfx.play("squid", .9, .7); Sfx.play("creak", .6, 1.4); tr.say(plan(), "It hangs limp!")
func hooks() -> Array: return [{"at": plan(), "kind": "eye"}] if move == "daze" else []
func hooked(_kind: String) -> Dictionary:
	var d := 44.0 if deep else 30.0; var w := plan(); learned["eye"] = true; tr.crash(w); tr.say(w, "%d" % int(d)); tr.main.freeze(150, .05); Game.thump.emit(1.0); Sfx.play("squid", 1.0, 1.25); Fx.keep._burst(w, 34, .8, Color(1, .5, .7, .95), Vector2(.15, .55), 14.0, 2); Fx.keep._burst(w, 22, 1.1, Color(.7, .95, 1, .9), Vector2(.3, .8), 9.0, 0)
	deep = false; if move == "daze": _go_to("rest"); _gap = 1.0
	_lose(d); return {}

# ---- its mind
func _cloud() -> void:
	murk = 1.0; ink_at = tr.centre; Sfx.play("jet", 1.0, .8); for i in 7: Game.ink.emit(plan() + _axis() * 6.0 + Vector2(rng.randf_range(-9, 9), rng.randf_range(-6, 6)))
func _drift(want: Vector2, dt: float, speed: float, k := 1.6) -> void:
	var h := tr.half; want.x = clampf(want.x, tr.centre.x - h.x + 3.0, tr.centre.x + h.x + 2.0); want.y = clampf(want.y, tr.centre.y - h.y + 4.0, tr.centre.y + h.y - 3.0)
	vel = vel.lerp(((want - plan()) * 1.6).limit_length(speed), clampf(dt * k * 2.0, 0, 1)); pos.x += vel.x * dt; pos.y += vel.y * dt; pos.z = lerpf(pos.z, -5.5, dt * 2.0); _face(dt)
func _face(dt: float, k := 3.0) -> void: var tilt := .22 + sin(eco.time * .4) * .05; _turn((PI + tilt) if side > 0 else -tilt, dt, k)
func _bout(dt: float, sp: Vector2, ping: bool) -> void:
	mt += dt; state = "duel"; for i in nick.size(): nick[i] = maxf(nick[i] - dt, 0.0)
	flush = move_toward(flush, .2 + part_ * .25, dt * 2.0); var q := tr.prey(sp)
	if tr.state != "fight" and not move in ["beaten", "drag"]: veil = move_toward(veil, 0.0, dt); _drift(tr.centre + Vector2(side * tr.half.x * .6, 2), dt, 8.0); mt = 0; return
	if ping and murk > 0: murk = minf(murk, .25)
	if move != "lunge": veil = move_toward(veil, 0.0, dt * 2.2)
	match move:
		"rest":
			if absf(clampf(sp.x + side * 21.0, tr.centre.x - tr.half.x + 3.0, tr.centre.x + tr.half.x + 2.0) - sp.x) < 13.0: side = -side          # it stays on its own side of you while there is room
			_drift(sp + Vector2(side * 21.0, 3.0), dt, 17.0); if mt > _gap and absf(plan().x - sp.x) > 9.0 or mt > _gap + 1.2: _choose()
		"roar": _drift(tr.centre + Vector2(side * 18.0, 4), dt, 12.0); Game.thump.emit(.08); if mt > 1.8: _go_to("rest"); _gap = .3
		"strike":
			if mt < warn() - .26: locked = locked.lerp(q, minf(dt * 11.0, 1.0))
			_drift(plan() + vel * .2, dt, 3.0); if mt >= warn() and mt - dt < warn(): held_ = tr.double.size() > 0 and tr.double.at.distance_to(locked) < 4.5; Sfx.play("jet", .8, 1.5); if held_: tr.double.t = 0.0; tr.say(tr.double.at, "It has your double")
			if held_ and tr.double.size(): tr.double.t = minf(tr.double.t, .7)
			_arms_out(sp); if move == "strike" and mt > warn() + .28 + hold() + .25: _ended()
		"sweep":
			_drift(sp + Vector2(side * 17.0, 1.5) if mt < warn() - .3 else plan(), dt, 9.0); if mt >= warn() and mt - dt < warn(): Sfx.play("jet", .8, 1.0)
			_arms_out(sp); if move == "sweep" and mt > warn() + .8: _ended()
		"spread":
			_drift(plan(), dt, 2.0); var k := mt - warn(); if k < -.3: _aim = (q - mouth()).angle()
			if k >= 0 and k - dt < 0: Sfx.play("jet", .7, 1.3)
			if k >= BEAT and _volley == 0: _volley = 1; _struck = false; Sfx.play("jet", .7, 1.4)
			_arms_out(sp); if move == "spread" and k > BEAT * 2.0: _ended()
		"ink":
			_drift(plan() + Vector2(side * 4.0, 0), dt, 6.0); if mt - dt <= .35 and mt > .35: _cloud()
			if mt > .8: _ended()
		"lunge": _lunge(dt, sp, q, ping)
		"daze":
			_drift(plan() + Vector2(0, -.6), dt, 1.5); if mt > [3.0, 2.7, 2.4][part_] and not tr.line.has("to"): _go_to("rest"); _gap = .5
		"drag": _drag(dt)
		"beaten": _drift(LAIR, dt, 5.0); shine = move_toward(shine, 1.0, dt * .5)
func _choose() -> void:
	var l: Array = STRINGS[part_]; var n := rng.randi() % l.size(); if n == _last: n = (n + 1) % l.size()
	_last = n; plan_ = l[n].duplicate(); _first = true; _next()
func _next() -> void:
	if plan_.is_empty(): _go_to("rest"); _gap = [1.0, .75, .55][part_]; return
	_go_to(plan_.pop_front()); blows_ += 1; locked = tr.prey(eco.sub.planar()); if move != "ink": Sfx.play("squid", .6, {"strike": 1.15, "sweep": .9, "spread": 1.0, "lunge": .7}[move])
func _ended() -> void:
	_first = false; if _over: _limp()
	else: _next()

## Out of the dark, all of it, from one side to the other.
func lane() -> float: return clampf(locked.y, tr.centre.y - tr.half.y + 4.0, tr.centre.y + tr.half.y - 4.0)
func _lunge(dt: float, sp: Vector2, q: Vector2, ping: bool) -> void:
	var tell := warn(); var x0 := tr.centre.x + side * (tr.half.x + 13.0)
	if mt < tell:
		if ping: learned["ping"] = true; deep = true; pos = Vector3(tr.centre.x + side * tr.half.x * .72, lane(), -5.5); veil = .1; tr.say(plan(), "Found it!"); _limp(); return
		if mt < tell - .32: locked = locked.lerp(q, minf(dt * 8.0, 1.0))
		if mt < .4: veil = move_toward(veil, 1.0, dt * 3.4); pos.x += side * 16.0 * dt; return
		veil = move_toward(1.0, .55, maxf(mt - tell + .35, 0.0)); vel = Vector2.ZERO; pos = Vector3(x0, lane(), -4.0); ang = 0.0 if side > 0 else PI; roll = PI - ang; if mt - dt < .4: _pose_all(1.0, true)
		return
	var u := (mt - tell) / .85; if mt - dt < tell: Sfx.play("jet", 1.0, .6); Game.thump.emit(.6)
	veil = move_toward(veil, 0.0, dt * 6.0); var was := pos.x; pos.x = lerpf(x0, tr.centre.x - side * (tr.half.x + 13.0), clampf(u, 0, 1)); pos.y = lane(); vel = Vector2((pos.x - was) / dt, 0).limit_length(20.0)
	var front := pos.x - side * 15.0; if not _struck and absf(sp.y - pos.y) < GIRTH and (sp.x - front) * side > -1.0 and (sp.x - front) * side < 19.0: _struck = true; tr.hurt(24.0, Vector2(-side * 12.0, 8.0 * signf(sp.y - pos.y + .01)))
	elif not _struck and absf(sp.y - pos.y) < GIRTH + 5.0 and absf(sp.x - pos.x) < 14.0 and eco.sub.dash_t > -.2 and eco.sub.safe > 0: _struck = true; tr.slipped()
	if randf() < .7: Fx.keep._burst(Vector2(front, pos.y + rng.randf_range(-3, 3)), 2, .7, Color(.7, .9, 1, .7), Vector2(.2, .7), 3.0, 0)
	if u >= 1.0:
		side = -side; pos = Vector3(tr.centre.x + side * (tr.half.x + 1.0), lane(), -5.5); ang = PI if side > 0 else 0.0; roll = ang; veil = .7; vel = Vector2.ZERO; _pose_all(1.0, true); _ended()

## Four arms round the hull, and down through the slot to where it lives.
func _drag(dt: float) -> void:
	var s: Submarine = tr.main.sub; var p := s.planar(); veil = 0.0; s.safe = 1.2; s.stagger = .2; s.boosting = false
	var to: Vector2 = DOWN[_way_]; var v := (to - p); if v.length() < 3.0: _way_ += 1
	if mt > 7.0 and _way_ < DOWN.size(): _way_ = DOWN.size(); p = DOWN[-1]; s.position = Vector3(p.x, p.y, 0); s.reset_physics_interpolation()          # never left hanging on a corner
	if _way_ >= DOWN.size():
		tr.travel(PLACE[2][0], PLACE[2][1], PLACE[2][2]); s.linear_velocity *= .3; side = 1.0; s.safe = 1.6; s.dashes = s.def.dash; _go_to("rest"); _gap = 1.2; tr.main.hud.announce("The Emperor's Court"); return
	tr.centre = p; tr.want_c = p; tr.half = Vector2(60, 60); tr.want_h = tr.half; tr.zoom = 30.0
	var go := v.normalized() * minf(6.0 + mt * 16.0, 24.0); s.linear_velocity = s.linear_velocity.lerp(Vector3(go.x, go.y, 0), minf(dt * 6.0, 1.0))
	var a := p; var left := 15.0
	for i in range(_way_, DOWN.size()):          # it goes ahead, along the same way
		var e: Vector2 = DOWN[i] - a; if e.length() >= left or i == DOWN.size() - 1: a += e.normalized() * minf(left, e.length() + 12.0); break
		left -= e.length(); a = DOWN[i]
	var was := plan(); var at_ := was.lerp(a, minf(dt * 3.5, 1.0)); pos = Vector3(at_.x, at_.y, -5.5); vel = (at_ - was) / dt; side = 1.0 if at_.x > p.x else -1.0; _turn((p - at_).angle(), dt, 5.0)
	if fmod(mt, .3) < dt: Game.puff.emit(p, .7); Game.thump.emit(.15)

## Where the arms go in the fight. Empty: as they please.
func _fight_pose(a: Dictionary, i: int, root: Vector3, _f: float) -> PackedVector3Array:
	var r := Vector2(root.x, root.y); if not WARN.has(move): return PackedVector3Array()
	var k := mt - warn()
	match move:
		"strike":
			if i < 8 or nick[i] > 0: return PackedVector3Array()
			if k < 0: return _lance(a, root, r + (locked - r).normalized() * lerpf(7.0, 2.5, smoothstep(-.5, 0, k)))
			var o := Vector2(0, .8 if i == 8 else -.8); var ln := locked + o - r; var full := ln.normalized() * minf(ln.length() + (0.6 if held_ else 3.5), 40.0); var over := .28 + hold(); return _lance(a, root, r + full * smoothstep(0, .16, k) * (1.0 - smoothstep(over, over + .25, k)))
		"spread":
			var n := LANES.find(i); if n < 0 or nick[i] > 0: return PackedVector3Array()
			var c := fmod(maxf(k, 0.0), BEAT) if k >= 0 else -1.0; var h := lane_of(n); var far := 5.0 if c < 0 else lerpf(5.0, 34.0, smoothstep(0, .16, c) * (1.0 - smoothstep(.42, .66, c))); if n >= 6 - _volley: far = 4.0
			var P := _lance(a, root, mouth() + Vector2.from_angle(h) * far)          # they leave from one place, so the gaps between are where the warning says
			if c >= 0: for j in range(1, N): var u := float(j) / (N - 1); var q := r.lerp(mouth() + Vector2.from_angle(h) * far * u, smoothstep(0, .22, u)); P[j].x = q.x; P[j].y = q.y
			return P
		"sweep":
			if not i in [2, 3] or nick[i] > 0: return PackedVector3Array()
			var th := sweep_at(k) + (.10 if i == 2 else -.10); return _lance(a, root, r + Vector2.from_angle(th) * (24.0 if k > -.35 else lerpf(12.0, 24.0, smoothstep(-.8, -.35, k))), .12 * (1.0 if side > 0 else -1.0) * clampf(k * 6.0, 0, 1))
	return PackedVector3Array()
func mouth() -> Vector2: return plan() + _axis() * 2.0
func sweep_at(k: float) -> float: var mid := PI if side > 0 else 0.0; return mid + (-side) * lerpf(1.05, -1.05, smoothstep(0, .42, k))
func lane_of(n: int) -> float: return _aim + (n - (2.5 if _volley == 0 else 2.0)) * .30          # first a gap where you are, then an arm
## A stretched arm: straight, or bent a little, from the crown to a point in the plane of play.
func _lance(a: Dictionary, root: Vector3, to: Vector2, bow := 0.0) -> PackedVector3Array:
	var P := PackedVector3Array(); P.resize(N); var r := Vector2(root.x, root.y); var e := to - r; a.len = maxf(e.length(), 2.0) / float(a.L)
	for j in N: var s := float(j) / (N - 1); var q := r + e * s + e.orthogonal() * sin(s * PI) * bow; P[j] = Vector3(q.x, q.y, lerpf(root.z, 0.0, minf(s * 1.8, 1.0)))
	return P

## Its warnings, drawn where they will fall.
func signs(h: Hud, S: Callable, m: float) -> void:
	var o := mouth(); var band := func(a: Vector2, b: Vector2, w: float, c: Color) -> void:
		var n := (b - a).normalized().orthogonal() * w; h.draw_colored_polygon(PackedVector2Array([S.call(a + n), S.call(b + n), S.call(b - n), S.call(a - n)]), Color(c, .20)); h.draw_line(S.call(a + n), S.call(b + n), c, 3); h.draw_line(S.call(a - n), S.call(b - n), c, 3)
	if WARN.has(move):
		var k := mt - warn(); var c := Color(1, .85, .5, .8) if k > -.28 else Color(Style.RED, .55)
		if move == "strike" and k < 0: band.call(o, locked + (locked - o).normalized() * 3.5, 1.9, c)
		if move == "sweep" and k < 0:
			var pts := PackedVector2Array([S.call(o)]); for i in 13: pts.append(S.call(o + Vector2.from_angle(sweep_at(.42 * i / 12.0)) * 24.0))
			h.draw_colored_polygon(pts, Color(1, .4, .25, .14 + .1 * mt)); h.draw_polyline(pts.slice(1), Color(Style.RED, .9), 4)
		if move == "spread" and (k < 0 or _volley == 0 and k > .5 or _volley == 1 and k < BEAT + .05):
			var v := _volley; if k > .5: _volley = 1
			for n in 6 - _volley: band.call(o, o + Vector2.from_angle(lane_of(n)) * 34.0, .8, c)
			_volley = v
		if move == "lunge" and k < 0 and mt > .3:
			var y := lane(); band.call(Vector2(tr.centre.x + side * (tr.half.x + 6), y), Vector2(tr.centre.x - side * (tr.half.x + 6), y), GIRTH, c); var e: Vector2 = S.call(Vector2(tr.centre.x + side * (tr.half.x - 3.0), y)); h.draw_circle(e, (.35 + .12 * sin(mt * 20.0)) * m, Color(1, .82, .5, .95)); h.draw_arc(e, 1.0 * m, 0, TAU, 28, Color(1, .82, .5, .6), 3)
		if move == "strike" and k > .16 and not out().is_empty() and not _counted:          # stretched tight: this is what the Saw is for
			var c2 := Color(Style.CYAN, .55 + .3 * sin(mt * 16.0)); var P: PackedVector3Array = arms[8].P; var Q: PackedVector3Array = arms[9].P; for j in range(9, N - 3, 2): h.draw_line(S.call((Vector2(P[j].x, P[j].y) + Vector2(Q[j].x, Q[j].y)) * .5), S.call((Vector2(P[j + 1].x, P[j + 1].y) + Vector2(Q[j + 1].x, Q[j + 1].y)) * .5), c2, 6)
	var tip := ""
	if move == "strike" and not learned.has("cut"): tip = "Dash through its arms while they are stretched"
	if move == "lunge" and mt < warn() and not learned.has("ping"): tip = "%s   Sonar finds it in the dark" % tr.key("sonar")
	if move == "daze" and not learned.has("eye"): tip = "%s   Winch to its eye" % tr.key("secondary")
	if tip != "": var w := h.width(tip, 33); h.plate(Rect2((h.size.x - w) * .5 - 24, h.size.y - 110, w + 48, 62), Color(.03, .10, .22, .92), Style.AMBER); h.txt(Vector2((h.size.x - w) * .5, h.size.y - 67), tip, 33, Style.AMBER)
	Giant.plate(h, "The Emperor", "hangs limp" if move == "daze" else ("held by your double" if held_ else ""), hp / FULL, move == "daze" or held_)
