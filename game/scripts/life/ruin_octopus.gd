class_name RuinOctopus
extends Giant
## The Sleeping City. Until its eye opens it is a hill with buildings on it.
## Three ships once anchored in it, and the anchors are still there. Drawing them hurts, so each one drawn starts a
## harder bout; after the third it owes you. Calm visitors are shown an anchor at once, loud ones have to earn the opening.
## asleep -> awake -> (showing | raging) -> spent -> ... three anchors ... -> offering -> settling -> asleep

const K := .8
const HEAD := Vector3(1056.6, -121.64, -9.0)
const EYE := Vector2(1054.2, -121.4)
const BED := -132.6
const PILLAR := Vector2(1066.8, -133.4)
const BARBS := [[1, 13], [0, 9], [5, 11]]                # which arm, how far along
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
var lid_mats: Array = []
var pupil: MeshInstance3D
var ball: MeshInstance3D
var ring: MeshInstance3D
var barbs: Array = []         # {m, off, v}
var stones: Array = []        # {m, p, v, w, st: 0 gone 1 resting 2 falling 3 held 4 thrown}
var _calm := 0.0
var _hum := 0.0
var _lamps: Array = []
var _wince := 0.0
var _gaze := Vector2.ZERO

func model() -> String: return "titan_head"
func names() -> Dictionary: return {"asleep": "resting", "stirring": "stirring", "awake": "investigating", "showing": "investigating", "raging": "defending territory", "spent": "resting", "offering": "offering", "settling": "resting"}
func radius() -> float: return 11.0 if state == "asleep" else 6.0
func build() -> void:
	state = "asleep"; pos = HEAD; stage = Rect2(1014, -133, 84, 34); frame = Vector2(-7, .5); view_size = 25.0; camo = .8; drawn = int(Game.p.flags.get("anchors", 0)); var R := PackedVector4Array()
	for q in [[6.9, 3.4, 1.5], [3.6, 1.0, .85], [4.4, 4.7, .62], [2.2, 4.2, .5], [.6, 3.3, .72], [9.3, 5.6, .8], [-1.6, 3.9, .42], [10.6, 2.6, .95], [2.0, -1.6, .55], [-.6, -3.3, .48], [-3.4, -4.2, .4], [-6.4, -4.6, .34], [13.4, 4.8, .7], [-9.4, -2.6, .3], [15.0, 1.6, 1.1], [1.7, -.2, .34]]: R.append(Vector4(q[0], q[1], q[2], 1))
	mat.set_shader_parameter("skin", 1); mat.set_shader_parameter("rings", R); var body := Node3D.new(); body.scale = Vector3.ONE * K; add_child(body); mesh = part(parts.Head, mat, body); part(parts.Town, WorldStream._mat("kit", {"key": .55}), body)
	ball = part(parts.Eye, skin({"glow": 1.1, "key": .5}), body); pupil = part(parts.Pupil, skin({"glow": 1.0}), body)
	for q in ["LidA", "LidB"]: var lm := skin({"skin": 1, "rig": 10, "key": .4}); lid_mats.append(lm); part(parts[q], lm, body)
	var am := WorldStream.glb_mesh("res://models/titan_arm.glb")
	for i in 8: limb(am, skin({"rig": 9, "body": 42.0, "thick": [.80, .94, .72, .74, .62, .66, .74, .56][i], "skin": 1, "flip": [-1.0, 1.0, 1.0, -1.0, -1.0, -1.0, -1.0, -1.0][i]}))
	var kit := WorldStream._mat("kit", {"key": .5}); ring = part(WorldStream.glb_mesh("res://models/ruin_ring.glb"), kit, self); ring.top_level = true
	var col := part(WorldStream.glb_mesh("res://models/ruin_pillar.glb"), kit, self); col.top_level = true; col.global_transform = Transform3D(Basis(Vector3.BACK, -.17).scaled(Vector3.ONE * .92), Vector3(PILLAR.x - 1.0, PILLAR.y - .5, -1.6))
	for i in 3: var m := part(WorldStream.glb_mesh("res://models/ruin_anchor.glb"), WorldStream._mat("kit", {"key": .5}), self); m.top_level = true; m.scale = Vector3.ONE * .85; barbs.append({"m": m, "off": Transform3D.IDENTITY, "v": Vector3.ZERO, "out": i < drawn}); m.visible = i >= drawn
	for i in 42:
		var b := part(WorldStream.glb_mesh("res://models/ruin_block.glb", ["A", "B", "C"][i % 3]), kit, self); b.top_level = true; b.scale = Vector3.ONE * (rng.randf_range(.5, 1.0) if i % 4 else 1.35); stones.append({"m": b, "p": Vector3.ZERO, "v": Vector3.ZERO, "w": Vector3.ZERO, "a": rng.randf_range(-.5, .5), "st": 0, "i": i})
	_bury()
	for q in [[Vector3(-13, 13, 9), "ffe2a8", 26.0, 3.2], [Vector3(6, 13, 7), "d8ffd0", 24.0, 2.6], [Vector3(-2, .5, 7), "ff9a2a", 9.0, 1.0]]: var l := OmniLight3D.new(); l.position = q[0]; l.light_color = Color(q[1]); l.omni_range = q[2]; l.light_energy = q[3]; l.omni_attenuation = .8; add_child(l); _lamps.append([l, q[3]])

## While it sleeps, rubble has gathered along the brow and over the eye.
func _bury() -> void:
	for s in stones:
		var u: float = float(s.i) / (stones.size() - 1); var x := lerpf(-9.6, 3.6, u); var crown := [-1.6, .2, 2.6, 4.0, 5.0, 5.6, 6.3][mini(int(u * 6.99), 6)] as float; var y: float = crown - [0.0, 1.5, 3.1][s.i % 3] - rng.randf() * .5
		var t2 := clampf((y + 2.0) / (crown + 2.0), 0, .97); var dep := (minf(8.0, 1.6 + (x + 19) * .55) + .3) * pow(maxf(0, 1 - t2 * t2), .55); s.p = HEAD + Vector3(x, y, dep + .5) * K; s.st = 1; s.m.visible = true

func mind(dt: float, sp: Vector2, ping: bool) -> void:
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
			if t > 4.0 and t - dt <= 4.0: var p: Vector3 = limbs[5].P[N - 4]; gift("tablet", Vector2(p.x, p.y + 1.6)); tale("gift"); Game.puff.emit(Vector2(p.x, p.y), .5); Sfx.play("whale", .5, .6)
			if t > 26.0 or not here and t > 6.0: _enter("settling")
		"settling":
			wake = move_toward(wake, 0, dt / 9.0); open = move_toward(open, 0, dt * .16); temper = 0
			if wake <= 0: _enter("asleep"); cool = 45.0
	if state not in ["showing", "spent"]: pull = 0
	camo = .8 * (1.0 - smoothstep(0, .4, wake)); flush = move_toward(flush, {"raging": .75, "spent": .25}.get(state, 0.0), dt)
	for i in [0, 1, 2, 5]:
		if act != "" and i in [0, 1]: continue
		var q := nearest(limbs[i], sp, 1.7); if q[1] > 1: var c: Vector3 = limbs[i].P[q[1]]; solid(Vector2(c.x, c.y), 1.0, 6.0)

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
			if act_t > tell and act_t < tell + .75 and not struck and nearest(limbs[1], sp)[0] < float(sub.rig.radius) + .9: _hit(9.0, Vector2(-9.0, signf(sp.y - locked.y + .01) * 3.0))
		"slam":
			var tip: Vector3 = limbs[0].P[N - 5]
			if act_t > tell and not struck and Vector2(tip.x, tip.y).distance_to(sp) < float(sub.rig.radius) + 2.4: _hit(12.0, Vector2(signf(sp.x - tip.x + .01) * 7.0, -6.0))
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
func w(x: float, y: float, z: float) -> Vector3: return Vector3(x, lerpf(BED + (y + 122.0) * .10 + .5, y, smoothstep(0, 1, wake)), z)
func step_body(dt: float) -> void:
	var g := eco.time; position = HEAD + Vector3(sin(g * 41.0) * .05 * _wince, sin(g * .62) * .10 - _wince * .25, 0); pos = position; scale = Vector3(1.0, 1.0 + sin(g * .62) * .006, 1.0)
	for s in stones:
		if s.st == 0: continue
		if s.st == 2 or s.st == 4: s.v.y -= (2.6 if s.st == 2 else 2.2) * dt; s.v *= 1.0 - (.5 if s.st == 2 else 0.0) * dt; s.p += s.v * dt; s.a += s.w.z * dt + (dt * 2.0 if s.st == 4 else 0.0)
		elif s.st == 3: s.p.y = move_toward(s.p.y, -116.5 + sin(g * 2.0 + s.n) * .4 + (s.n % 3) * 1.3, dt * 13.0); s.a += dt
		if s.p.y < BED - .4 and s.st != 3: s.st = 0; s.p.y = BED - .4; Game.puff.emit(Vector2(s.p.x, BED), .7); Sfx.play("thud", .22, rng.randf_range(.7, 1.0))
		s.m.transform = Transform3D(Basis(Vector3.BACK, s.a).rotated(Vector3.RIGHT, s.a * .7 if s.st != 1 else .15).scaled(s.m.scale), s.p)
	var blink := smoothstep(.12, 0, absf(fmod(g, 6.7) - .15)) if state != "asleep" else 0.0
	for m in lid_mats: m.set_shader_parameter("custom", Vector4(open * (1.0 - blink) * (1.0 - .5 * _wince), 1, 0, 0)); m.set_shader_parameter("flush", flush * .5)
	var sunk := 1.5 * (1.0 - smoothstep(0, .4, open)); var to := (eco.sub.planar() - EYE).limit_length(14.0) / 14.0 if eco.sub else Vector2.LEFT; _gaze = _gaze.lerp(Vector2(to.x * .30, to.y * .34), minf(dt * 2.0, 1)); pupil.position = Vector3(_gaze.x, .3 * (1.0 - pupil.scale.y) + _gaze.y, .16 - sunk); ball.position.z = -sunk; ball.visible = open > .02; pupil.visible = ball.visible; var wide := 1.25 if state == "raging" else .82 if eco.sub and eco.sub.lights else 1.05; pupil.scale.y = lerpf(pupil.scale.y, wide, minf(dt * 1.5, 1))
	var glow := lerpf(.04, 1.0, wake) * (1.0 + flush * .6); mat.set_shader_parameter("key", .26 + .16 * wake); mat.set_shader_parameter("shine", glow); mat.set_shader_parameter("flush", flush * .4)
	for i in 3: (_lamps[i][0] as OmniLight3D).light_energy = float(_lamps[i][1]) * (lerpf(.55, 1.0, wake) if i < 2 else open)
	_arms(dt, g)
	for a in limbs: a.mat.set_shader_parameter("key", .24 + .14 * wake); a.mat.set_shader_parameter("flush", flush * .4); a.mat.set_shader_parameter("glow", lerpf(.10, 1.0, wake) * (1.0 + flush * .5))
	var h: Vector3 = limbs[0].P[N - 5]; var n: Vector3 = limbs[0].P[N - 3]; ring.transform = Transform3D(Basis(Vector3.BACK, clampf(atan2(h.y - n.y, h.x - n.x) * .5, -.5, .6)).scaled(Vector3.ONE * .86), h + Vector3(.5, -.5, -.9))
	for i in 3:
		var b: Dictionary = barbs[i]
		if b.out:
			if not b.m.visible: continue
			b.v.y -= 3.0 * dt; b.m.position += b.v * dt; b.m.rotation.z += dt * .9
			if b.m.position.y < BED - 2.5: b.m.visible = false; Sfx.play("thud", .7, .6); Game.puff.emit(Vector2(b.m.position.x, BED), 1.2)
			continue
		var L: Dictionary = limbs[BARBS[i][0]]; var j: int = BARBS[i][1]; var d: Vector3 = (L.P[j + 1] - L.P[j - 1]).normalized(); var up := Vector3(-d.y, d.x, 0).normalized(); if up.y < 0: up = -up
		b.m.transform = Transform3D(Basis(Vector3.BACK, up.angle_to(Vector3.UP) * signf(-up.x + .001) - .22 + sin(g * 23.0) * .05 * float(pull > 0 and i == drawn)).scaled(Vector3.ONE * .85), L.P[j] + up * (.75 + pull * 1.1 * float(i == drawn)) + Vector3(0, 0, .5))

func _arms(dt: float, g: float) -> void:
	var s1 := sin(g * .5) * .5; var s2 := sin(g * .37 + 2.0) * .6; var give := smoothstep(0, 1, t / 3.0) if state in ["showing", "spent", "offering"] else 0.0; var sh := func(i: int) -> float: return give if state != "offering" and drawn < 3 and BARBS[drawn][0] == i else 0.0
	# 0: over the brow, up, and round the stone it carries
	var P: PackedVector3Array; var quick := 1.0; var o: float = sh.call(0)
	if act == "slam":
		var up := smoothstep(0, 1.0, act_t); var dn := smoothstep(float(TELL.slam), float(TELL.slam) + .4, act_t); var x := lerpf(1040.0, locked.x, up); var y := lerpf(lerpf(-112.0, maxf(locked.y + 13.0, -114.0), up), BED + 1.6, dn); quick = 2.4 if dn == 0 else 9.0
		P = PackedVector3Array([Vector3(1057, -118, -10), Vector3(1052.6, -116.4, -7), Vector3(lerpf(1052.6, x, .30), lerpf(-115, y, .30) + 3.0, -5), Vector3(lerpf(1052.6, x, .62), lerpf(-115, y, .62) + 4.0, -3), Vector3(x + 1.6, y + 2.6, -1.2), Vector3(x, y, -.6), Vector3(x - 1.8, y - 1.0, -.6)])
	else: P = PackedVector3Array([w(1059, -118.4, -11), w(1054.6, -117.4, -8), w(1050.4, -118.0, -5.4), w(1047.4, -117.0 - o * 5.0, -4.2 + o * 2.4), w(1046.0 - o * 2.0, -114.4 + s1 * .4 - o * 11.0, -3.8 + o * 2.6), w(1043.8 - o * 2.6, -112.8 + s1 * .6 - o * 14.0, -3.6 + o * 2.4), w(1041.0 - o * 3.2, -113.2 + s1 * .6 - o * 15.0, -3.2 + o * 2), w(1039.4 - o * 4.0, -115.0 + s1 * .6 - o * 14.6, -2.6 + o)])
	lay(limbs[0], P, dt, quick)
	# 1: the long one across the floor
	quick = 1.0; o = sh.call(1)
	if act == "lash":
		var tl: float = TELL.lash; var out := smoothstep(tl, tl + .28, act_t) * (1.0 - smoothstep(tl + 1.0, tl + 1.8, act_t)); var y := locked.y; quick = 2.6 if out == 0 else 14.0
		P = PackedVector3Array([Vector3(1062, -125, -8), Vector3(1058.6, -127.6, -3.4)])
		for j in range(1, 8): var u := j / 7.0; var coil := Vector3(1055.4 + sin(u * 6.0) * 2.6 * (1.0 - u * .4), lerpf(-127.0, y, minf(u * 1.8, 1)) + cos(u * 6.0) * 2.2 * (1.0 - u * .4), -1.6); var reach := Vector3(lerpf(1057.0, minf(locked.x - 6.0, 1040.0), u), lerpf(-127.0, y, smoothstep(0, .5, u)), lerpf(-2.6, 0, minf(u * 2.0, 1))); P.append(coil.lerp(reach, out))
	else: P = PackedVector3Array([w(1070, -127.5, -7), w(1064, -128.6, -2.0), w(1057.6, -130.6, .4), w(1051.4, -130.9 + o, 1.6 - o), w(1045.6, -129.2 + o * .6, 2.2 - o * 1.6), w(1040.0, -126.6 + s2 * .3 - o * .6, 2.2 - o * 1.6), w(1034.6, -125.4 + s2 * .5 - o * 2.0, 2.0 - o), w(1030.0, -126.6 + s2 * .5 - o, 1.6), w(1027.4, -129.2 + s2 * .3, 1.4)])
	lay(limbs[1], P, dt, quick)
	# 2: holding on to the last standing column
	P = PackedVector3Array([w(1074, -122.5, -8), w(1071.6, -123.4, -4)])
	for j in 8: var th := .3 + j * 1.02; P.append(Vector3(PILLAR.x + .4 + cos(th) * 2.5, lerpf(BED + .8, -124.8 - j * .42, wake), -1.6 + sin(th) * 2.4))
	P.append(w(1063.4, -129.4, .4)); lay(limbs[2], P, dt)
	lay(limbs[3], [w(1064, -119, -13), w(1057.6, -113.0, -15), w(1051, -112.4 + s2 * .5, -16), w(1046.4, -115.4 + s2 * .5, -16), w(1045.4, -120.6, -15), w(1048, -124.6, -14), w(1052, -126, -13)], dt)
	lay(limbs[4], [w(1052, -126, -12), w(1045, -121.6, -14), w(1038.6, -117.6 + s1, -15), w(1032.0, -118.6 + s1, -15), w(1027.8, -123.4, -14), w(1025.4, -128.6, -13), w(1027, -130.4, -13)], dt)
	o = give if state == "offering" else 0.0; var e: float = sh.call(5)
	lay(limbs[5], [w(1056, -128, -6), w(1050, -130.6, -4), w(1044.4, -131.2 + e * 2.0, -4 + e * 2.4), w(1039.8, lerpf(-130.4, -127.0, maxf(o, e)), -3.4 + e * 2.4), w(1036.2, lerpf(-128.0, -124.2, o) + s1 * .3 - e, lerpf(-4.0, -1.2, maxf(o, e))), w(1035.4, lerpf(-125.4, -121.8, o) + s1 * .4 - e * 2.0, lerpf(-4.4, -.5, maxf(o, e))), w(1037.4, lerpf(-124.6, -121.6, o) + s1 * .4 - e * 2.0, lerpf(-4.4, -.5, maxf(o, e)))], dt)
	lay(limbs[6], [w(1070, -126, -6), w(1076, -130.6, -4), w(1083, -131.6, -3), w(1090, -129 + s2 * .5, -4), w(1094, -124.6 + s2, -5), w(1092.4, -121.4 + s2, -5), w(1090, -122.6 + s2, -5)], dt)
	lay(limbs[7], [w(1076, -120, -13), w(1082, -122, -13), w(1090, -119 + s1, -14), w(1097, -114 + s1, -15), w(1103, -115, -15), w(1105, -119, -15)], dt)
