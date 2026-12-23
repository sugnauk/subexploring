class_name RuinOctopus
extends Giant
## The Sleeping City. Until its eye opens it is a hill with buildings on it.
## Three ships once anchored in it, and the anchors are still there. Drawing them hurts, so each one drawn starts a
## harder bout; after the third it owes you. Calm visitors are shown an anchor at once, loud ones have to earn the opening.
## asleep -> awake -> (showing | raging) -> spent -> ... three anchors ... -> offering -> settling -> asleep

## Body, arms and set are cut from the painting itself (art/paint/octopus.py) and stand where the painter put them:
## px() turns a painting pixel at a depth into the world point that lands on it when the camera stands at CENTRE.
const PX := 41.8
const CENTRE := Vector2(1050, -122)
const HEAD := Vector3(1056.6, -121.64, -9.0)
const EYE := Vector2(1054.2, -121.4)
const ARMS := ["lift", "sweep", "coil", "far_a", "far_b", "far_c"]
const GRIP := 19                       # the knot of the lifted arm that holds the carved arch
const HOLD := Vector2(2.9, 2.5)        # from the middle of the arch to that knot
const BED := -132.6
const BARBS := [[1, 14], [0, 14], [2, 11]]               # which arm, how far along
const BOUT := [["lash"], ["slam", "lash"], ["stones", "slam", "lash"]]
const TELL := {"lash": 1.5, "slam": 1.7, "stones": 1.6}
const SPAN := {"lash": 3.3, "slam": 3.8, "stones": 5.2}
const REACH := 3.6
var wake := 0.0               # 0 hill .. 1 animal
var open := 0.0
var drawn := 0                # anchors out
var act := ""
var bout: Array = []
var rounds := 0
var pull := 0.0
var struck := false
var locked := Vector2.ZERO
var rest: Array = []          # painted control points of each arm
var painted: Array = []
var ring: MeshInstance3D
var barbs: Array = []         # {m, off, v}
var stones: Array = []        # {m, p, v, w, st: 0 gone 1 resting 2 falling 3 held 4 thrown}
var _calm := 0.0
var set_ := {}                 # the pieces of the painting that only stand there
var _hum := 0.0
var _wince := 0.0
var _gaze := Vector2.ZERO
var _pupil := 1.0

func model() -> String: return "octo_parts"
func names() -> Dictionary: return {"asleep": "resting", "stirring": "stirring", "awake": "investigating", "showing": "investigating", "raging": "defending territory", "spent": "resting", "offering": "offering", "settling": "resting"}
func radius() -> float: return 11.0 if state == "asleep" else 6.0
static func px(x: float, y: float, z: float) -> Vector3:
	var s := 45.0 / (45.0 - signf(z) * maxf(absf(z) - 2.5, 0.0)); var sh := 1.5 * (1.0 - exp(z * .16)) if z < 0 else -z * .24; return Vector3(CENTRE.x + (x - 836.0) / PX / s, CENTRE.y + (-(y - 470.5) / PX - sh) / s, z)
func paint(pic: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/painted.gdshader"); m.set_shader_parameter("art", load("res://art/octopus/%s.png" % pic)); for k in p: m.set_shader_parameter(k, p[k])
	painted.append(m); return m
func still(m: Mesh, mt: Material) -> MeshInstance3D: var i := part(m, mt, self); i.top_level = true; i.global_transform = Transform3D.IDENTITY; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return i
static func sheet(f: String) -> Variant: return JSON.parse_string(FileAccess.get_file_as_string("res://art/octopus/%s.json" % f))

func build() -> void:
	state = "asleep"; pos = HEAD; stage = Rect2(1014, -133, 84, 34); frame = CENTRE - Vector2(HEAD.x, HEAD.y); view_size = 22.5; pin = .92; camo = .8; drawn = int(Game.p.flags.get("anchors", 0))
	var lids: Dictionary = sheet("eye"); mat = paint("body", {"rig": 1, "page": Vector2(1416, 1031), "lid_up": PackedFloat32Array(lids.up), "lid_dn": PackedFloat32Array(lids.dn)}); mesh = still(parts.Body, mat)
	for k in ["column", "stub_a", "stub_b", "rubble_a", "rubble_b", "pier", "aqueduct_l", "aqueduct_c", "front_l", "front_r"]: set_[k] = still(parts[k], paint(k))
	ring = still(parts.ring, paint("ring")); var strips := {}; var pts: Dictionary = sheet("arms"); var am: Node3D = (load("res://models/octo_arms.glb") as PackedScene).instantiate()
	for c in am.find_children("*", "MeshInstance3D", true, false): strips[String(c.name)] = c.mesh
	am.free()
	for i in ARMS.size():
		var P := PackedVector3Array(); var n: int = pts[ARMS[i]].size(); var z := -3.0
		for j in n:
			var q: Array = pts[ARMS[i]][j]; var u := float(j) / (n - 1)
			match i:
				0: z = lerpf(-12.0, -3.2, smoothstep(0, 5.0, j))
				1: z = lerpf(-5.5, -1.7, smoothstep(0, 5.5, j))
				2: z = -3.4 + 2.6 * smoothstep(0, .22, u) * smoothstep(1.0, .80, u)
				_: z = [-13.0, -14.0, -15.0][i - 3]
			P.append(px(q[0], q[1], z))
		rest.append(P); limb(strips[ARMS[i]], paint("arm_" + ARMS[i], {"rig": 9, "wide": (45.0 + maxf(-z - 2.5, 0)) / 45.0})); limbs[i].mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3: var m := part(WorldStream.glb_mesh("res://models/ruin_anchor.glb"), WorldStream._mat("kit", {"key": .5}), self); m.top_level = true; m.scale = Vector3.ONE * .85; barbs.append({"m": m, "off": Transform3D.IDENTITY, "v": Vector3.ZERO, "out": i < drawn}); m.visible = false
	var sm := paint("stones"); var kinds: int = (sheet("stones") as Array).size()
	for i in 3: var l := limb(strips.lift, paint("arm_lift", {"rig": 9, "wide": 1.05})); l.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.mesh.visible = false
	for i in 40: var b := still(parts["Stone%d" % (i % kinds)], sm); b.scale = Vector3.ONE * (1.0 if i < kinds else rng.randf_range(.5, .9)); stones.append({"m": b, "p": Vector3.ZERO, "v": Vector3.ZERO, "w": Vector3.ZERO, "a": 0.0, "st": 0, "i": i})
	_bury()

## While it sleeps, rubble has gathered along the brow and over the eye.
const BROW := [[690, 524], [760, 508], [830, 492], [890, 448], [930, 392], [975, 362], [1030, 344], [1085, 338], [1140, 300], [1205, 250], [1290, 196]]
func _bury() -> void:
	for s in stones: var u: float = float(s.i * 7 % stones.size()) / stones.size() * 9.999; var a: Array = BROW[int(u)]; var b: Array = BROW[int(u) + 1]; var f := u - int(u); s.p = px(lerpf(a[0], b[0], f), lerpf(a[1], b[1], f) + 6 + rng.randf() * [26, 60][s.i % 2], -3.9 + .02 * s.i); s.st = 1; s.a = rng.randf_range(-.2, .2); s.m.visible = true

func mind(dt: float, sp: Vector2, ping: bool) -> void:
	if tr: _duel(dt, sp); return
	var sub := eco.sub; var here := stage.has_point(sp) and not sub.docked; var glare := lit(EYE); var dist := sp.distance_to(EYE); _wince = move_toward(_wince, 0, dt * .7)
	if state in ["awake", "showing"]:
		temper = maxf(temper + dt * (maxf(sub.noise - .46, 0) * .6 + (.05 if glare and dist < 11.0 else 0.0) - .03) + (.3 if ping else 0.0), 0)
		if temper >= 1.0: _rage()
	match state:
		"asleep":
			wake = move_toward(wake, 0, dt * .2); open = move_toward(open, 0, dt * .4); trust = 0; rounds = 0; _calm = _calm + dt if here and dist < 25.0 else 0.0
			if not here and dist > 45.0 and stones[0].st != 1: _bury()
			_hum -= dt; if _hum <= 0 and here: _hum = 5.5; Sfx.play("heart", .5, .55)                     # a hill with a pulse
			if here and cool <= 0 and (ping or glare and dist < 18.0 or _calm > 14.0): _enter("stirring"); Sfx.play("rumble", .9, .8); Game.thump.emit(.6)
		"stirring":
			wake = move_toward(wake, 1, dt / 6.0); open = move_toward(open, .10 if t < 2.4 else .58, dt * .30); temper = 0.0
			var n := int(t * 7.0); if n != int((t - dt) * 7.0) and n < stones.size(): _loosen(stones[n]); if n % 5 == 0: Game.thump.emit(.18)
			if t > 6.5: _enter("awake"); tale("wake"); Sfx.play("squid", .8, .5)
		"awake":
			open = move_toward(open, .85 if temper > .5 else .58, dt * .5)
			if calm_near(sp, 29.0) and temper < .5: trust += dt
			if trust > 6.0: trust = 0; _enter("showing" if drawn < 3 else "offering")
			elif not here and t > 6.0: _enter("settling")
		"showing":
			open = move_toward(open, .5, dt * .4); hint = "It is holding out an arm. Something is stuck in it"
			if t > 45.0 or not here and t > 8.0: _enter("settling")
		"raging":
			open = move_toward(open, 1.0, dt * 2); _bout(dt, sp, here)
		"spent":
			open = move_toward(open, .34, dt * .5); hint = "It is catching its breath. The anchor is within reach"
			if t > 9.0:
				rounds += 1
				if rounds >= 3 or not here: _enter("settling"); Game.toast.emit("It loses interest in you", "info")
				else: _rage()
		"offering":
			open = move_toward(open, .5, dt)
			if t > 4.0 and t - dt <= 4.0: var p: Vector3 = limbs[1].P[N - 6]; gift("tablet", Vector2(p.x, p.y + 1.6)); tale("gift"); Game.puff.emit(Vector2(p.x, p.y), .5); Sfx.play("whale", .5, .6)
			if t > 26.0 or not here and t > 6.0: _enter("settling")
		"settling":
			wake = move_toward(wake, 0, dt / 9.0); open = move_toward(open, 0, dt * .16); temper = 0
			if wake <= 0: _enter("asleep"); cool = 45.0
	if state not in ["showing", "spent"]: pull = 0
	camo = .8 * (1.0 - smoothstep(0, .4, wake)); flush = move_toward(flush, {"raging": .75, "spent": .25}.get(state, 0.0), dt)
	for i in [0, 1, 2]:
		if act != "" and i in [0, 1]: continue
		var q := nearest(limbs[i], sp, 1.9); if q[1] > 1: var c: Vector3 = limbs[i].P[q[1]]; solid(Vector2(c.x, c.y), 1.1, 6.0)

# ---------------------------------------------------------------- the bout
func _rage() -> void: bout = BOUT[mini(drawn, 2)].duplicate(); act = ""; act_t = 0; temper = 0; _enter("raging"); Sfx.play("squid", 1.0, .55); Game.thump.emit(.5)
func _bout(dt: float, sp: Vector2, here: bool) -> void:
	var sub := eco.sub
	if act == "":
		if not here: _enter("settling"); return
		if act_t < 1.1: return
		if bout.is_empty(): _enter("spent"); Sfx.play("whale", .6, .5); return
		act = bout.pop_front(); act_t = 0; struck = false; locked = sp; Sfx.play("squid", .7, {"lash": .8, "slam": .6, "stones": 1.0}[act])
		if act == "stones": _gather()
		return
	var tell: float = TELL[act]; hint = {"lash": "It has fixed your depth: climb or dive", "slam": "Out from under it", "stones": "It is throwing the city at you: keep moving"}[act]
	if act_t < tell - .5: locked = locked.lerp(sp, minf(dt * 9.0, 1))
	var now := act_t >= tell and act_t - dt < tell
	match act:
		"lash":
			if now: Sfx.play("jet", 1.0, .7)
			if act_t > tell and act_t < tell + .75 and not struck and nearest(limbs[1], sp)[0] < float(sub.rig.radius) + 1.3: _hit(9.0, Vector2(-9.0, signf(sp.y - locked.y + .01) * 3.0))
		"slam":
			var tip: Vector3 = limbs[0].P[GRIP] - Vector3(HOLD.x, HOLD.y, 0)
			if act_t > tell and not struck and Vector2(tip.x, tip.y).distance_to(sp) < float(sub.rig.radius) + 2.6: _hit(12.0, Vector2(signf(sp.x - tip.x + .01) * 7.0, -6.0))
			if act_t > tell + .42 and act_t - dt <= tell + .42:
				Sfx.play("thud", 1.0, .5); Game.thump.emit(1.0); for k in 7: Game.puff.emit(Vector2(locked.x + (k - 3) * 1.5, BED), 1.3)
				if absf(sp.x - locked.x) < 9.0 and sp.y < BED + 7.0: sub.apply_central_impulse(Vector3(signf(sp.x - locked.x + .01) * 5.0, 3.0, 0) * sub.mass)
		"stones":
			for s in stones:
				if s.st == 3 and act_t > tell + float(s.n) * .38: s.st = 4; var to := locked if s.n % 2 else sp + sub.velocity() * .8; var T := .95; s.v = Vector3((to.x - s.p.x) / T, (to.y - s.p.y) / T + 2.2 * T * .5, -s.p.z / T); Sfx.play("jet", .5, 1.4)
				if s.st == 4 and Vector2(s.p.x, s.p.y).distance_to(sp) < float(sub.rig.radius) + .7: s.st = 2; s.v *= -.2; sub.hurt(4.0, "collision"); sub.apply_central_impulse(Vector3(-3.0, 0, 0) * sub.mass); Sfx.play("thud", .8); Game.thump.emit(.5)
	if act_t > float(SPAN[act]): act = ""; act_t = 0
func _hit(a: float, v: Vector2) -> void: struck = true; eco.sub.hurt(a, "collision"); eco.sub.apply_central_impulse(Vector3(v.x, v.y, 0) * eco.sub.mass); Sfx.play("slap", 1.0, .7); Game.thump.emit(.8)
func _gather() -> void:
	var n := 0
	for s in stones: if s.st != 1 and n < 7: s.st = 3; s.n = n; s.p = Vector3(1046 + n * 2.1, BED - .5, -2.5 - n % 2); s.m.visible = true; Game.puff.emit(Vector2(s.p.x, BED), .8); n += 1

# ---------------------------------------------------------------- the anchors
func barb_at() -> Vector2:
	if drawn >= 3: return Vector2.INF
	var p: Vector3 = (barbs[drawn].m as Node3D).global_transform * Vector3(0, 2.4, 0); return Vector2(p.x, p.y)
func can_tug(sp: Vector2) -> bool: return state in ["showing", "spent"] and drawn < 3 and sp.distance_to(barb_at()) < REACH + float(eco.sub.rig.radius)
func tug_text() -> String: return "Draw the anchor out  %d%%" % int(pull * 100)
func tug(dt: float) -> void:
	if int(pull * 6) != int((pull + dt / 2.2) * 6): Sfx.play("creak", .6, .8 + pull * .5); Game.thump.emit(.12)
	pull += dt / 2.2; _wince = 1.0
	if pull < 1.0: return
	pull = 0; var b: Dictionary = barbs[drawn]; b.out = true; b.v = Vector3(-2.0, 3.4, .6); drawn += 1; Game.p.flags["anchors"] = drawn; rounds = 0; Sfx.play("claw", 1.0, .5); Sfx.play("squid", 1.0, .7); Game.thump.emit(.8); var p := b.m.position as Vector3; for i in 5: Game.ink.emit(Vector2(p.x, p.y) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)))
	if drawn < 3: Game.toast.emit("%d of 3 anchors drawn" % drawn, "good"); _rage(); act_t = -1.2
	else: tale("anchors"); _enter("offering")

# ---------------------------------------------------------------- body
func _loosen(s: Dictionary) -> void:
	if s.st != 1: return
	s.st = 2; s.v = Vector3(rng.randf_range(-2.4, -.3), rng.randf_range(-.2, 1.4), .7); s.w = Vector3(rng.randf(), rng.randf(), rng.randf_range(-1, 1)) * 1.6; if s.i % 6 == 0: Game.puff.emit(Vector2(s.p.x - 1.0, s.p.y + 1.0), .2)
func step_body(dt: float) -> void:
	var g := eco.time; position = HEAD; pos = position; mesh.position = Vector3(sin(g * 41.0) * .06 * _wince, -_wince * .22, 0)
	for s in stones:
		if s.st == 0: continue
		if s.st == 2 or s.st == 4: s.v.y -= (2.6 if s.st == 2 else 2.2) * dt; s.v *= 1.0 - (.5 if s.st == 2 else 0.0) * dt; s.p += s.v * dt; s.a += s.w.z * dt + (dt * 2.0 if s.st == 4 else 0.0)
		elif s.st == 3: s.p.y = move_toward(s.p.y, -116.5 + sin(g * 2.0 + s.n) * .4 + (s.n % 3) * 1.3, dt * 13.0); s.a += dt
		if s.p.y < BED - .4 and s.st != 3: s.st = 0; s.p.y = BED - .4; Game.puff.emit(Vector2(s.p.x, BED), .3); Sfx.play("thud", .22, rng.randf_range(.7, 1.0))
		s.m.transform = Transform3D(Basis(Vector3.BACK, s.a).scaled(Vector3.ONE * s.m.scale.x), s.p)
	var blink := smoothstep(.12, 0, absf(fmod(g, 6.7) - .15)) if state != "asleep" else 0.0
	var to := (eco.sub.planar() - EYE).limit_length(14.0) / 14.0 if eco.sub else Vector2(-.9, 0); _gaze = _gaze.lerp(Vector2(to.x + .9, -to.y) * Vector2(17, 9), minf(dt * 2.0, 1)); _pupil = lerpf(_pupil, 1.5 if state == "raging" else 1.0 if eco.sub and eco.sub.lights else 1.25, minf(dt * 1.5, 1))
	mat.set_shader_parameter("open", clampf(open / .58, 0, 1.14) * (1.0 - blink) * (1.0 - .5 * _wince)); mat.set_shader_parameter("gaze", _gaze); mat.set_shader_parameter("pupil", _pupil)
	mat.set_shader_parameter("wake", wake); mat.set_shader_parameter("flush", flush)
	_arms(dt, g); _towers(dt, g)
	for i in 6: limbs[i].mat.set_shader_parameter("wake", wake); limbs[i].mat.set_shader_parameter("flush", flush if i < 3 else 0.0)
	var A: PackedVector3Array = limbs[0].P; var d0 := _grip_rest[1] as Vector2; var d1 := Vector2(A[GRIP + 2].x - A[GRIP - 2].x, A[GRIP + 2].y - A[GRIP - 2].y); var o0 := _grip_rest[0] as Vector3
	ring.transform = Transform3D(Basis.IDENTITY, A[GRIP]) * Transform3D(Basis(Vector3.BACK, clampf(d0.angle_to(d1), -.5, .5)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -o0)
	for i in 3:
		var b: Dictionary = barbs[i]
		if b.out:
			if not b.m.visible: continue
			b.v.y -= 3.0 * dt; b.m.position += b.v * dt; b.m.rotation.z += dt * .9
			if b.m.position.y < BED - 2.5: b.m.visible = false; Sfx.play("thud", .7, .6); Game.puff.emit(Vector2(b.m.position.x, BED), 1.2)
			continue
		var L: Dictionary = limbs[BARBS[i][0]]; var j: int = BARBS[i][1]; var d: Vector3 = (L.P[j + 1] - L.P[j - 1]).normalized(); var up := Vector3(-d.y, d.x, 0).normalized(); if up.y < 0: up = -up
		var out: float = _give if state in ["showing", "spent"] and i == drawn else 0.0; b.m.visible = out > .05
		b.m.transform = Transform3D(Basis(Vector3.BACK, up.angle_to(Vector3.UP) * signf(-up.x + .001) - .22 + sin(g * 23.0) * .05 * float(pull > 0 and i == drawn)).scaled(Vector3.ONE * maxf(.85 * out, .01)), L.P[j] + up * (lerpf(-.6, .85, out) + pull * 1.1 * float(i == drawn)) + Vector3(0, 0, .1))

## At rest every arm lies on the painting's own curve; sleep lays them down, attacks bend them out of it.
var _give := 0.0
var _grip_rest: Array = [Vector3.ZERO, Vector2.LEFT]
func _arms(dt: float, g: float) -> void:
	_give = smoothstep(0, 1, t / 3.0) if state in ["showing", "spent", "offering"] else 0.0; var up := smoothstep(0, 1, wake)
	if limbs[0].new:
		lay(limbs[0], rest[0], 0); var A: PackedVector3Array = limbs[0].P; _grip_rest = [A[GRIP], Vector2(A[GRIP + 2].x - A[GRIP - 2].x, A[GRIP + 2].y - A[GRIP - 2].y)]; limbs[0].new = true
	for i in 6:
		var P := (rest[i] as PackedVector3Array).duplicate(); var n := P.size(); var quick := 1.0; var showing := _give if state != "offering" and drawn < 3 and BARBS[drawn][0] == i else 0.0
		for j in n:
			var u := float(j) / (n - 1); var q := P[j]; var free := smoothstep(.05, .5, u) * (1.0 if i != 2 else .25); q += Vector3(sin(g * .43 + i * 1.7 - u * 3.0) * .22, sin(g * .55 + i * 2.1 - u * 4.0) * .34, 0) * free
			match i:
				0: q.y = lerpf(minf(q.y, BED + 3.4 + (q.y + 122.0) * .10), q.y, up); q += Vector3(-1.5, -5.0, 1.6) * showing * smoothstep(.25, .7, u)
				1: q.y = lerpf(minf(q.y, BED + .9 + (q.y + 128.0) * .06), q.y, up); q += Vector3(0, 1.6, .5) * showing * exp(-pow((u - .60) * 5.0, 2.0)); q += Vector3(1.0, 5.4, .8) * (_give if state == "offering" else 0.0) * smoothstep(.55, .85, u)
				2: q += Vector3(0, .7, .3) * showing
				_: q.y -= (1.0 - up) * 11.0
			P[j] = q
		if i == 0 and act == "slam":
			var lift := smoothstep(0, 1.0, act_t); var fall := smoothstep(float(TELL.slam), float(TELL.slam) + .4, act_t) * (1.0 - smoothstep(float(TELL.slam) + 1.1, float(SPAN.slam), act_t)); quick = 2.4 if act_t < TELL.slam else 9.0 if act_t < TELL.slam + 1.1 else 1.4
			var tip := Vector3(locked.x + HOLD.x, lerpf(maxf(locked.y + 10.0, -114.0), ground + 1.4 + HOLD.y, fall), -.5)
			var c1 := P[3] + Vector3(-1.0, 6.0, 1.0); var c2 := Vector3(tip.x - .5, maxf(P[3].y, tip.y + 5.0) + 6.5, -1.0)
			for j in range(3, n): var u := minf((j - 3) / 7.7, 1.0); var way := P[3].bezier_interpolate(c1, c2, tip, u) + Vector3(-.75, -.25, 0) * maxf(j - 10.7, 0); P[j] = P[j].lerp(way, (lift if act_t < TELL.slam + 1.1 else fall) * minf((j - 2) / 2.0, 1.0))
		if i == 1 and act == "lash":
			var tl: float = TELL.lash; var out := smoothstep(tl, tl + .28, act_t) * (1.0 - smoothstep(tl + 1.0, tl + 1.8, act_t)); var y := locked.y; quick = 2.6 if act_t < tl else 14.0 if act_t < tl + 1.0 else 2.0; var gather := smoothstep(0, .8, act_t) * (1.0 - smoothstep(tl + 1.0, tl + 1.8, act_t))
			for j in range(9, n): var u := (j - 9.0) / (n - 10.0); var coil := Vector3(lerpf(1052.8, 1045.0, u) + sin(u * 6.6) * 2.7 * minf(u * 3.0, 1), lerpf(-130.8, y, minf(u * 1.7, 1)) + (1.0 - cos(u * 6.6)) * 1.5, -1.6); var reach := Vector3(lerpf(1052.8, minf(locked.x - 7.0, 1038.0), u), lerpf(-130.8, y, smoothstep(0, .46, u)), lerpf(-1.7, 0, minf(u * 2.0, 1))); P[j] = P[j].lerp(coil.lerp(reach, out), gather)
		lay(limbs[i], P, dt, quick)

# ------------------------------------------------------------ the end of a trench dive
## Its lids turn everything aside. Its arms do not: hurt them enough and the eye flies open, and that is the time to hit it.
## Three stages and three places: the square in front of it, the roofs above it, and the square again with everything at once.
const FULL := 300.0
const GUARD := 34.0
const RATE := [1.0, 1.25, 1.45]                          # how fast it works, stage by stage
const PLACE := [[Vector2(1037, -120), Vector2(20.5, 12.6), 27.0], [Vector2(1058, -103.5), Vector2(22.0, 11.5), 27.0], [Vector2(1038.5, -118.5), Vector2(22.0, 14.0), 30.0]]
const RISE := 1.15                                       # an arm out of the ground: how long it warns, and how long it stays
const STAY := 1.7
var hp := FULL
var part_ := 0
var guard := GUARD
var move := "rest"
var mt := 0.0
var ground := BED
var cols: Array = [0.0, 0.0, 0.0]
var up_ := [0.0, 0.0, 0.0]                               # how far each tower stands
var _gap := 1.0
var _last := ""
var _held: Array = []
var _chain := ""

func challenge(t_: Trench) -> void:
	tr = t_; _held = barbs.map(func(b): return b.out)
	for b in barbs: b.out = true; b.m.visible = false
	hp = FULL; part_ = 0; guard = GUARD; ground = BED; state = "raging"; wake = 0.0; open = 0.0; flush = 0.0; _chain = ""; _bury(); _go_to("wake")
	for k in ["front_l", "front_r"]: set_[k].visible = false
	Sfx.play("rumble", 1.0, .7); tr.travel(PLACE[0][0], PLACE[0][1], PLACE[0][2])
func recall() -> void:
	tr = null
	for i in 3: barbs[i].out = _held[i] if i < _held.size() else i < drawn; limbs[6 + i].mesh.visible = false
	state = "asleep"; act = ""; wake = 0.0; open = 0.0; flush = 0.0; cool = 20.0; up_ = [0.0, 0.0, 0.0]; _bury()
	for k in ["front_l", "front_r"]: set_[k].visible = true
func a_stone() -> Node3D:
	var n := Node3D.new(); var src: MeshInstance3D = stones[rng.randi() % 6].m; var m := MeshInstance3D.new(); m.mesh = src.mesh; m.material_override = src.material_override; var box := src.mesh.get_aabb(); m.scale = Vector3.ONE * (2.4 / maxf(box.size.x, .4)); m.position = -box.get_center() * m.scale.x; m.extra_cull_margin = 6; n.add_child(m); return n
func soft() -> float: return 2.0 if move == "daze" else (.7 if open > .40 else 0.0)
func _go_to(m: String) -> void: move = m; mt = 0.0; struck = false; act = ""; act_t = 0.0

## The arm nearest to p, among those in the plane of play.
func _arm_gap(p: Vector2) -> float:
	var best := 1e9
	for i in [0, 1, 6, 7, 8]:
		if i > 5 and up_[i - 6] < .3: continue
		best = minf(best, nearest(limbs[i], p, 3.4)[0])
	return best
func body_at(p: Vector2, r: float) -> String:
	if p.distance_to(EYE) < 1.9 + r: return "body" if soft() > 0 else "lid"
	return "body" if move != "wake" and _arm_gap(p) < 1.0 + r else ""
func strike(d: float, at: Vector2, heavy: bool) -> float:
	if move in ["wake", "roar", "beaten"]: return 0.0
	if at.distance_to(EYE) < 4.2:
		var k := soft()
		if k == 0.0 and heavy: _daze(); k = 1.0            # a stone in the face opens any eye
		_wince = 1.0; _lose(d * k); return d * k
	var a: float = d * (.9 if part_ == 1 else .35); guard -= d; flush = 1.0; Sfx.play("slap", .25, 1.4)
	if guard <= 0 and move != "daze": a += 9.0; _daze()
	_lose(a); return a
func _daze() -> void:
	guard = GUARD + 6.0 * part_
	for f in tr.foes: if f.kind == "stone" and not f.gone and not f.held and f.thrown <= 0: f._die()
	Sfx.play("squid", 1.0, .5); Sfx.play("whale", .7, .6); Game.thump.emit(.9); tr.main.freeze(110); _chain = ""; _go_to("daze"); tr.say(EYE + Vector2(0, 2) if part_ != 1 else tr.centre, "The eye is open! Hit it" if part_ != 1 else "It reels")
func _lose(d: float) -> void:
	hp -= d; var st := 0 if hp > FULL * .66 else (1 if hp > FULL * .33 else 2)
	if st > part_ or hp <= 0 and part_ < 2: _stage(part_ + 1)          # no blow is hard enough to skip a stage
	elif hp <= 0: _yield()
func _wipe() -> void:
	for f in tr.foes: if not f.gone: f.gone = true; f.queue_free()
func _yield() -> void: hp = 0; _go_to("beaten"); state = "offering"; t = 9.0; tr.state = "won"; tr.clock = 0; Sfx.play("whale", 1.0, .6); Game.thump.emit(.8); tr.main.hud.announce("It lets you pass"); _wipe()
func _stage(st: int) -> void:
	part_ = st; hp = FULL * [1.0, .66, .33][st]; _chain = ""; _go_to("roar"); guard = GUARD + 6.0 * st; ground = BED if st == 2 else -114.5; Sfx.play("squid", 1.0, .5); Sfx.play("rumble", 1.0, .8); Game.thump.emit(1.0); var s: Submarine = tr.main.sub; s.hull = minf(s.hull + 18.0, 100.0); s.safe = 3.0; tr.say(s.planar(), "Hull +18"); _wipe()
	tr.travel(PLACE[st][0], PLACE[st][1], PLACE[st][2]); tr.main.hud.announce("It throws you over the roofs" if st == 1 else "It pulls you back down")
	for q in stones: _loosen(q)

func _duel(dt: float, sp: Vector2) -> void:
	mt += dt; act_t += dt * (RATE[part_] - 1.0); hint = ""; camo = 0.0; flush = move_toward(flush, .15 + part_ * .28, dt * 2.0); wake = move_toward(wake, 1.0, dt / 2.2); _wince = move_toward(_wince, 0, dt * 2.0)
	var want: float = {"wake": .5 if mt > 1.2 else 0.0, "daze": .66, "roar": .62, "beaten": .30}.get(move, .5 if move in ["lash", "slam", "stones"] else .13); open = move_toward(open, want, dt * (3.0 if move == "daze" else 1.1))
	if move == "wake":
		var n := int(mt * 13.0)
		if n != int((mt - dt) * 13.0) and n < stones.size():
			_loosen(stones[n])
			if n % 5 == 0: Game.thump.emit(.2)
		if mt - dt < 1.2 and mt >= 1.2: Sfx.play("squid", 1.0, .5); tr.main.hud.announce("The Sleeping City wakes")
	if tr.state != "fight":
		if move != "beaten" and move != "wake": mt = 0.0; act = ""
		return
	match move:
		"wake": _go_to("rest"); _gap = .6; tr.say(tr.centre, "Break its arms")
		"rest": if mt > _gap: _choose(sp)
		"roar":
			var s: Submarine = tr.main.sub; var way := tr.want_c + Vector2(-6, 0) - sp
			if way.length() > 5.0: s.linear_velocity = s.linear_velocity.lerp(Vector3(way.x, way.y, 0).limit_length(16.0), minf(dt * 4.0, 1))
			if mt > 2.1:
				_go_to("rest"); _gap = .5
				if part_ == 1: tr.summon(["collector", "ram"])          # what lives on the roofs
		"lash", "slam": _swing(dt, sp)
		"rise": _rise(dt, sp)
		"stones": if mt > 4.2: _end_move()
		"daze": if mt > 3.8: _go_to("rest"); _gap = .7; Sfx.play("squid", .7, .8)
func _end_move() -> void:
	if _chain != "": var k := _chain; _chain = ""; _begin_move(k, eco.sub.planar()); return
	_go_to("rest"); _gap = [.65, .45, .3][part_]
func _choose(sp: Vector2) -> void:
	var l: Array = [["lash", "slam", "slam"], ["rise", "rise", "stones", "slam"], ["lash", "slam", "stones", "rise"]][part_]; l = l.filter(func(k): return k != _last or part_ == 1 and k == "rise")
	if sp.x > 1046.0 and part_ != 1: l = l.filter(func(k): return k != "lash")          # that arm cannot reach behind itself
	if l.is_empty(): l = ["slam"]
	_begin_move(l[rng.randi() % l.size()], sp)
	if part_ == 2 and move in ["lash", "slam"] and rng.randf() < .7 or part_ == 1 and rng.randf() < .35: _chain = "rise"
func _begin_move(k: String, sp: Vector2) -> void:
	_last = k; _go_to(k); locked = sp; Sfx.play("squid", .7, {"lash": .8, "slam": .6, "stones": 1.0, "rise": .7}[k])
	match k:
		"lash", "slam": act = k
		"rise": var side := 1.0 if rng.randf() < .5 else -1.0; cols = [sp.x, sp.x + 7.5 * side, sp.x - 7.5 * side if part_ > 0 else 0.0]
		"stones": for i in 3 + part_: var slot := i - 1.0 - part_ * .5; var f := tr.spawn("stone", Vector2(tr.centre.x + slot * 5.2, ground + 1.0)); f.tag = "%.1f" % slot; f.cool = 1.5 + i * .45; Game.puff.emit(f.at, .9)

func _swing(dt: float, sp: Vector2) -> void:
	var tell: float = TELL[act]; var by: float = dt * RATE[part_]; var now := act_t >= tell and act_t - by < tell; var r := float(eco.sub.rig.radius)
	if act_t < tell - .45: locked = locked.lerp(sp, minf(dt * 9.0, 1))
	if act == "lash":
		if now: Sfx.play("jet", 1.0, .7); Game.thump.emit(.4)
		if act_t > tell and act_t < tell + .6 and not struck and nearest(limbs[1], sp)[0] < r + 1.2: struck = true; tr.hurt(18.0, Vector2(-9.0, signf(sp.y - locked.y + .01) * 5.0))
	else:
		var tip: Vector3 = limbs[0].P[GRIP] - Vector3(HOLD.x, HOLD.y, 0)
		if act_t > tell and act_t < tell + .8 and not struck and Vector2(tip.x, tip.y).distance_to(sp) < r + 2.4: struck = true; tr.hurt(22.0, Vector2(signf(sp.x - tip.x + .01) * 9.0, -6.0))
		if act_t > tell + .42 and act_t - by <= tell + .42:
			Sfx.play("thud", 1.0, .5); Game.thump.emit(1.0)
			for k in 7: Game.puff.emit(Vector2(locked.x + (k - 3) * 1.5, ground), 1.3)
	if act_t > float(SPAN[act]) - .5: _end_move()
func _tell() -> float: return RISE / RATE[part_]
func _rise(dt: float, sp: Vector2) -> void:
	var tell := _tell()
	if mt < tell and int(mt * 9.0) != int((mt - dt) * 9.0):
		Game.thump.emit(.06)
		for x: float in cols: if x != 0.0: Game.puff.emit(Vector2(x + rng.randf_range(-1, 1), ground + .4), .4)
	if mt >= tell and mt - dt < tell: Sfx.play("jet", 1.0, .6); Sfx.play("thud", .8, .6); Game.thump.emit(.7)
	if mt > tell and mt < tell + .5 and not struck:
		for i in 3: if cols[i] != 0.0 and absf(sp.x - cols[i]) < float(eco.sub.rig.radius) + 1.1 and sp.y < ground + _height() * up_[i] + 1.0: struck = true; tr.hurt(18.0, Vector2(signf(sp.x - cols[i] + .01) * 9.0, 8.0)); break
	if mt > tell + STAY: _end_move()
func _height() -> float: return tr.half.y * 2.0 - 2.5 if tr else 20.0
func _towers(dt: float, g: float) -> void:
	for i in 3:
		var l: Dictionary = limbs[6 + i]; var out: bool = tr != null and move == "rise" and cols[i] != 0.0 and mt > _tell() and mt < _tell() + STAY - .25; up_[i] = move_toward(up_[i], 1.0 if out else 0.0, dt * (5.5 if out else 1.6)); l.mesh.visible = up_[i] > .02
		if not l.mesh.visible: l.new = true; continue
		var K := PackedVector3Array(); var tall: float = (_height() + 5.0) * up_[i]
		for j in 9: var u := j / 8.0; K.append(Vector3(cols[i] + sin(u * 4.0 + g * 3.0 + i * 2.0) * lerpf(.2, 1.5, u), ground - 5.0 + tall * u, lerpf(-11.0 if part_ == 1 else -1.0, -.3, smoothstep(.0, .34, u))))
		lay(l, K, dt, 14.0)

## Its warnings, drawn where they will fall.
func _band(h: Hud, S: Callable, a: Vector2, b: Vector2, ready_: bool) -> void:
	var c := Color(1, .85, .5, .85) if ready_ else Color(Style.RED, .55); var p: Vector2 = S.call(Vector2(a.x, b.y)); var q: Vector2 = S.call(Vector2(b.x, a.y)); h.draw_rect(Rect2(p, q - p), Color(c, .20)); h.draw_rect(Rect2(p, q - p), c, false, 3)
func signs(h: Hud, S: Callable, m: float) -> void:
	if move == "lash" and act_t < TELL.lash: _band(h, S, Vector2(tr.centre.x - tr.half.x, locked.y - 1.7), Vector2(1050, locked.y + 1.7), act_t > TELL.lash - .45)
	if move == "slam" and act_t < TELL.slam + .2: _band(h, S, Vector2(locked.x - 3.2, ground), Vector2(locked.x + 3.2, tr.centre.y + tr.half.y), act_t > TELL.slam - .45)
	if move == "rise" and mt < _tell():
		for x: float in cols: if x != 0.0: _band(h, S, Vector2(x - 1.7, ground), Vector2(x + 1.7, ground + _height()), mt > _tell() - .4)
	if move == "daze" and part_ != 1: h.draw_arc(S.call(EYE), (3.6 + sin(mt * 9.0) * .4) * m, 0, TAU, 40, Style.AMBER, 5)
	if move == "wake": return
	Giant.plate(h, "The Sleeping City", "" if move != "daze" else "its eye is open" if part_ != 1 else "reeling", hp / FULL, move == "daze")
	var x := (h.size.x - 720.0) * .5 + 20; h.draw_rect(Rect2(x, 78, 680, 5), Color(.03, .12, .20)); h.draw_rect(Rect2(x, 78, 680 * clampf(guard / (GUARD + 6.0 * part_), 0, 1), 5), Style.CYAN)
