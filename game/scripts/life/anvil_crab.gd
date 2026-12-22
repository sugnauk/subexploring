class_name AnvilCrab
extends Giant
## The Anvil, cut from its painting (art/paint/crab.py) and jointed where the painter drew the joints. It works in painting pixels.
## It quarries basalt and does not like an audience, but three crusts of barnacles trouble it more than you do.
## digging -> showing (for a quiet visitor) | warning -> raging -> spent (for a loud one); a crust can be scraped off in showing and spent

const PX := 30.0
const CENTRE := Vector2(1140, -370.2)
const B := Vector2(1060, 300)                # the body turns about this
const SHOULDER := Vector2(800, 325)
const ELBOW := Vector2(706, 246)
const WRIST := Vector2(598, 192)
const BITE := Vector2(224, 300)              # between the two fingertips
const HINGE := Vector2(540, 185)
const E2 := Vector2(1245, 388)
const W2 := Vector2(1290, 462)
const PICK := Vector2(1150, 594)
const DIG := Vector2(1062, 768)
const LEGS := [["leg_l", 4, Vector2(527, 602)], ["leg_r", 4, Vector2(1546, 612)], ["far_l", 4, Vector2(490, 582)], ["far_m", 2, Vector2(687, 602)], ["far_r", 4, Vector2(1775, 553)], ["far_n", 2, Vector2(1529, 556)]]
const CONES := [Vector2(590, 590), Vector2(1426, 592)]
const SAFE := Rect2(690, 440, 320, 330)      # under the belly
const SPAN := {"snap": 3.3, "slam": 4.2, "ash": 5.2}
const TELL := {"snap": 1.45, "slam": 1.5, "ash": 1.7}
const BOUTS := [["snap", "slam"], ["snap", "ash", "slam"], ["ash", "snap", "slam", "snap"], ["snap"]]
const REACH := 3.4
var rig: Dictionary
var bits := {}               # name -> {n, z, pv}
var legs: Array = []         # {names, rest, len, foot, from, to, k, home}
var stones: Array = []
var crust: Array = []        # {name, off, v, host}
var cleaned := 0             # bit mask of the crusts that are gone
var off := Vector2.ZERO
var tilt := 0.0
var lean := 0.0
var aim := BITE
var gape := 0.0              # 0 as painted, 1 shut, below 0 wider
var e_ang := 0.0
var s_ang := 0.0
var p_ang := 0.0
var bout: Array = []
var act := ""
var struck := false
var locked := Vector2.ZERO
var pull := 0.0
var rounds := 0
var bite := Vector2.ZERO     # where the claws are now, in painting pixels
var spade_tip := DIG
var _wince := 0.0
var _under := 0.0
var _dug := 0
var _strokes := 0
var _glow := 0.0
var _burn := 0.0
var _jet := 0.0
var _vents: Array = []
var _lamps: Array = []

func model() -> String: return ""
func names() -> Dictionary: return {"digging": "feeding", "shifting": "roaming", "warning": "displaying", "showing": "displaying", "raging": "defending territory", "spent": "resting"}
func radius() -> float: return 9.5
static func px(p: Vector2, z: float) -> Vector3:
	var s := deep(z); var sh := 1.5 * (1.0 - exp(z * .16)) if z < 0 else -z * .24; return Vector3(CENTRE.x + (p.x - 836.0) / PX / s, CENTRE.y + (-(p.y - 470.5) / PX - sh) / s, z)
static func deep(z: float) -> float: return 45.0 / (45.0 - signf(z) * maxf(absf(z) - 2.5, 0.0))
static func world(p: Vector2) -> Vector2: return Vector2(CENTRE.x + (p.x - 836.0) / PX, CENTRE.y - (p.y - 470.5) / PX)
static func paint_px(p: Vector2) -> Vector2: return Vector2(836.0 + (p.x - CENTRE.x) * PX, 470.5 - (p.y - CENTRE.y) * PX)

func _bit(k: String) -> MeshInstance3D:
	var q: Dictionary = rig[k]; var at: Array = q.at; var pv := Vector2(q.pivot[0], q.pivot[1]); var z: float = q.z; var u := 1.0 / PX / deep(z); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 24 if k == "body" else 1; var ny := 16 if k == "body" else 1
	for i in nx:
		for j in ny:
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var t2 := Vector2((i + c.x) / nx, (j + c.y) / ny); var p := Vector2(at[0] + at[2] * t2.x, at[1] + at[3] * t2.y) - pv; st.set_uv(t2); st.set_normal(Vector3.BACK); st.add_vertex(Vector3(p.x * u, -p.y * u, 0))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/painted.gdshader"); m.set_shader_parameter("art", load("res://art/crab/%s.png" % k)); m.set_shader_parameter("day", 0.0); m.set_shader_parameter("ember", 1.0); m.set_shader_parameter("hide_tint", .16); m.set_shader_parameter("page", Vector2(at[2], at[3]))
	if k == "body": m.set_shader_parameter("rig", 2)
	var n := part(st.commit(), m, self); n.top_level = true; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bits[k] = {"n": n, "z": z, "pv": pv, "m": m, "x": Transform2D(0, pv)}; _place(k, pv, 0.0); return n
## Puts a piece's pivot at a painting pixel, turned (clockwise, as pixels go).
func _place(k: String, at: Vector2, ang: float) -> void:
	var b: Dictionary = bits[k]; b.x = Transform2D(ang, at); (b.n as Node3D).transform = Transform3D(Basis(Vector3.BACK, -ang), px(at, b.z))
## Where a painted point of a piece is now.
func on(k: String, p: Vector2) -> Vector2: var b: Dictionary = bits[k]; return (b.x as Transform2D) * (p - (b.pv as Vector2))

func build() -> void:
	state = "digging"; pos = Vector3(world(B).x, world(B).y, -5.0); stage = Rect2(1110, -387, 62, 36); frame = CENTRE - world(B); view_size = 31.0; pin = .9; cleaned = int(Game.p.flags.get("crust", 0)); rig = JSON.parse_string(FileAccess.get_file_as_string("res://art/crab/rig.json"))
	for k in rig:
		if String(k).begins_with("stone"): continue
		var n := _bit(k); if k == "body": mesh = n; mat = bits.body.m
	for i in 3: var k := "crust%d" % i; crust.append({"name": k, "host": rig[k].host, "v": Vector3.ZERO, "falling": false}); bits[k].n.visible = not cleaned & (1 << i)
	for i in 15: var k := "stone%d" % (i % 5); var n := _bit(k); n.visible = false; n.scale = Vector3.ONE * rng.randf_range(.8, 1.5); stones.append({"n": n, "p": Vector3.ZERO, "v": Vector3.ZERO, "a": 0.0, "w": 0.0, "live": false, "hot": false})
	for q in LEGS:
		var J := PackedVector2Array(); var ks: Array = []
		for i in int(q[1]): ks.append("%s%d" % [q[0], i]); J.append(bits[ks[i]].pv)
		J.append(q[2]); var L := PackedFloat32Array()
		for i in ks.size(): L.append(J[i].distance_to(J[i + 1]))
		legs.append({"names": ks, "rest": J, "len": L, "home": q[2], "foot": q[2], "from": q[2], "to": q[2], "k": 1.0})
	for c in CONES:
		var w := px(c, -8.6); var a := Scenery._plume(2.4, 44); var pale: ShaderMaterial = (a.material_override as ShaderMaterial).duplicate(); pale.set_shader_parameter("steam", 1.0); a.material_override = pale; a.position = w - position; a.top_level = true; add_child(a); a.global_position = w
		var jm := ShaderMaterial.new(); jm.shader = load("res://shaders/jet.gdshader"); jm.set_shader_parameter("seed", c.x); var jq := QuadMesh.new(); jq.size = Vector2(7.0, 24.0); var j := part(jq, jm, self); j.top_level = true; j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; j.position = px(c, -1.4) + Vector3(0, 11.6, 0); j.visible = false; _vents.append(j)
		var l := OmniLight3D.new(); l.light_color = Color("ff7a2a"); l.omni_range = 7; l.top_level = true; add_child(l); l.global_position = w + Vector3(0, .2, 4.0); _lamps.append(l)

# ---------------------------------------------------------------- the mind
func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var here := stage.has_point(sp) and not sub.docked; var q := paint_px(sp); var under := here and SAFE.has_point(q); _wince = move_toward(_wince, 0, dt * .8)
	_under = _under + dt if under else 0.0; if _under > 4.0: tale("belly")
	var clean := cleaned == 7
	if state in ["digging", "shifting", "showing"] and not clean:
		var close := here and not under and q.distance_to(B) < 32.0 * PX
		temper = maxf(temper + (dt * maxf(sub.noise - .46, 0) * .55 if close else 0.0) + (.35 if ping and here else 0.0) - dt * .04, 0)
		if temper > .8 and cool <= 0: _enter("warning"); Sfx.play("claw", 1.0, .35); Game.thump.emit(.3)
	match state:
		"digging":
			var beat := fmod(t, 3.0)
			if beat >= 2.45 and beat - dt < 2.45: _blow(here, sp)
			if calm_near(sp, 32.0) and temper < .5 and not clean: trust += dt
			if trust > 9.0: trust = 0; _enter("showing"); Sfx.play("creak", .8, .6)
			elif _strokes >= 6: _strokes = 0; lean = rng.randf_range(-60, 60); _enter("shifting")
		"shifting":
			if t > 4.0: _enter("digging")
		"showing":
			hint = "It is holding still for you. The pale crusts on its armour are what bothers it"
			if t > 50.0 or not here and t > 8.0: _enter("digging")
		"warning":
			hint = "It is warning you. Back away, go quiet, or slip beneath it"
			if under or not here or q.distance_to(B) > 36.0 * PX: temper = .2; _enter("digging")
			elif t > 3.4: _rage()
		"raging": _bout(dt, sp, q, here, under)
		"spent":
			hint = "It is winded. Scrape a crust off while the claws are down"
			if t > 10.0:
				rounds += 1
				if rounds >= 3 or not here: rounds = 0; temper = 0; cool = 25; _enter("digging"); Game.toast.emit("It goes back to work", "info")
				else: _rage()
	if state not in ["showing", "spent"]: pull = 0
	flush = move_toward(flush, {"raging": .9, "warning": .5, "spent": .2}.get(state, clampf(temper * .4, 0, .3)), dt)
	for c in [Vector2(930, 330), Vector2(1080, 320), Vector2(1220, 330)]: solid(world(off + c), 3.5, 10.0)

func _blow(here: bool, sp: Vector2) -> void:
	_strokes += 1; var w := world(DIG); for i in 3: Game.puff.emit(w + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(0, .8)), 1.0)
	for i in 3: _fling(px(DIG, -1.6), Vector3(rng.randf_range(-3.4, 3.4), rng.randf_range(3.0, 6.0), rng.randf_range(0, .8)), false)
	if not here: return
	var d := sp.distance_to(w); Sfx.play("thud", clampf(1.1 - d / 60.0, 0, 1), .55); Game.thump.emit(clampf(.5 - d / 70.0, 0, .4))
	if _strokes % 3 == 2 and _dug < 4: _dug += 1; gift("obsidian" if _dug % 2 else "sulphur", w + Vector2(-2.6 + _dug, 1.2), 4); tale("quarry")
func _fling(from: Vector3, v: Vector3, hot: bool) -> void:
	for s in stones: if not s.live: s.live = true; s.hot = hot; s.p = from; s.v = v; s.w = rng.randf_range(-4, 4); s.n.visible = true; return

# ---------------------------------------------------------------- the bout
func scraped() -> int: return (cleaned & 1) + (cleaned >> 1 & 1) + (cleaned >> 2 & 1)
func _rage() -> void: bout = BOUTS[mini(scraped(), 3)].duplicate(); act = ""; act_t = 0; temper = 0; _enter("raging"); Sfx.play("rumble", .9, 1.2); Game.thump.emit(.5)
func _bout(dt: float, sp: Vector2, q: Vector2, here: bool, under: bool) -> void:
	var sub := eco.sub
	if act == "":
		if not here: temper = 0; _enter("digging"); return
		if act_t < .9: return
		if bout.is_empty() or _under > 3.0: tale("bout"); _enter("spent"); Sfx.play("whale", .5, .7); return
		act = bout.pop_front(); if act == "snap" and (q.x > 720 or under): act = "slam"
		act_t = 0; struck = false; locked = q; Sfx.play("claw", .8, {"snap": .7, "slam": .5, "ash": .35}[act]); return
	var tell: float = TELL[act]; var now := act_t >= tell and act_t - dt < tell; hint = {"snap": "The claw commits to where you were: move as it lunges", "slam": "It is going to throw the sea floor at you. Keep moving", "ash": "The cones are about to blow. Get out from above them"}[act]
	if act_t < tell - .35: locked = locked.lerp(q, minf(dt * 9.0, 1))
	var r := float(sub.rig.radius)
	match act:
		"snap":
			if now: Sfx.play("jet", .9, 1.1)
			if act_t > tell + .08 and act_t < tell + .75 and not struck and minf(world(bite).distance_to(sp), world(on("palm", Vector2(330, 235))).distance_to(sp)) < r + 1.8: var d := (sp - world(on("palm", WRIST))).normalized(); _hit(12.0, Vector2(d.x * 9.0, d.y * 4.0 - 1.0))
			if act_t > tell + .30 and act_t - dt <= tell + .30: Sfx.play("claw", 1.0, .6); Game.thump.emit(.5); Game.puff.emit(world(bite), .5)
		"slam":
			if act_t > tell and act_t < tell + .3 and not struck and world(spade_tip).distance_to(sp) < r + 2.6: _hit(12.0, Vector2(signf(q.x - spade_tip.x + .01) * 8.0, 2.0))
			if act_t > tell + .28 and act_t - dt <= tell + .28:
				Sfx.play("thud", 1.0, .45); Game.thump.emit(1.0); for i in 7: Game.puff.emit(world(DIG) + Vector2((i - 3) * 1.6, rng.randf() * .8), 1.3)
				for i in 9:
					var from := px(DIG + Vector2(rng.randf_range(-40, 40), -10), -1.0); var T := 1.0 + i * .13; var to := sp + sub.velocity() * (.7 * (i % 3) / 2.0) + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-1.4, 1.4)); if under: to = world(DIG) + Vector2(rng.randf_range(4, 16), rng.randf_range(6, 14))
					_fling(from, Vector3((to.x - from.x) / T, (to.y - from.y) / T + 3.4 * T * .5, 1.0 / T), true)
		"ash":
			_burn = maxf(_burn - dt, 0); var on_now := act_t > tell and act_t < tell + 2.2
			if now: Sfx.play("rumble", 1.0, .7); Game.thump.emit(.8)
			if on_now and not under:
				for c in CONES: if absf(q.x - c.x) < 78 + (c.y - q.y) * .08 and q.y < c.y + 10:
					sub.apply_central_force(Vector3(signf(q.x - c.x + .1) * 3.0, 6.0, 0) * sub.mass); if _burn <= 0: _burn = .55; sub.hurt(5.0, "heat"); Sfx.play("thud", .5, 1.4)
	if act_t > float(SPAN[act]): act = ""; act_t = 0
func _hit(a: float, v: Vector2) -> void: struck = true; eco.sub.hurt(a, "collision"); eco.sub.apply_central_impulse(Vector3(v.x, v.y, 0) * eco.sub.mass); Sfx.play("slap", 1.0, .6); Game.thump.emit(.8)

# ---------------------------------------------------------------- the crusts
func crust_at(i: int) -> Vector2: var c: Dictionary = crust[i]; return world(on(c.host, bits[c.name].pv))
func _nearest(sp: Vector2) -> int:
	var best := -1; var bd := REACH + float(eco.sub.rig.radius)
	for i in 3: if not cleaned & (1 << i): var d := sp.distance_to(crust_at(i)); if d < bd: bd = d; best = i
	return best
## Dev mode: the barnacles are back.
func soil() -> void:
	cleaned = 0; Game.p.flags["crust"] = 0
	for c in crust: c.falling = false; bits[c.name].n.visible = true
func can_tug(sp: Vector2) -> bool: return state in ["showing", "spent"] and _nearest(sp) >= 0
func tug_text() -> String: return "Scrape the crust off  %d%%" % int(pull * 100)
func tug(dt: float) -> void:
	var i := _nearest(eco.sub.planar()); if i < 0: return
	if int(pull * 7) != int((pull + dt / 2.2) * 7): Sfx.play("creak", .6, 1.0 + pull * .5); Game.thump.emit(.1); Game.puff.emit(crust_at(i), .3)
	pull += dt / 2.2; _wince = maxf(_wince, .35)
	if pull < 1.0: return
	pull = 0; rounds = 0; cleaned |= 1 << i; Game.p.flags["crust"] = cleaned; var c: Dictionary = crust[i]; c.falling = true; c.v = Vector3(rng.randf_range(-1.5, 1.5), 2.6, 1.2); _wince = 1.0; Sfx.play("claw", 1.0, .8); Game.thump.emit(.6); for j in 4: Game.puff.emit(crust_at(i) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), .5)
	if cleaned != 7:
		Game.toast.emit("%d of 3 crusts scraped off" % scraped(), "good")
		if state == "spent": _rage()
	else:
		tale("crust"); temper = 0; trust = 0; _enter("digging"); Game.toast.emit("It lets you stay", "good"); Sfx.play("whale", .7, .5); _given = 0; for k in 3: gift(["obsidian", "sulphur", "obsidian"][k], world(DIG) + Vector2(-5.0 + k * 2.0, 1.4), 9)

# ---------------------------------------------------------------- the body
func _reach(J: PackedVector2Array, L: PackedFloat32Array, a: Vector2, b: Vector2) -> PackedVector2Array:      # FABRIK from the painted pose, so nothing ever folds the wrong way
	var P := J.duplicate(); var n := P.size() - 1; var d := a - J[0]; for i in P.size(): P[i] += d * (1.0 - float(i) / n)
	for it in 6:
		P[n] = b
		for i in range(n - 1, -1, -1): P[i] = P[i + 1] + (P[i] - P[i + 1]).normalized() * L[i]
		P[0] = a
		for i in n: P[i + 1] = P[i] + (P[i + 1] - P[i]).normalized() * L[i]
	return P
static func _turn(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float: return (b - a).angle_to(d - c)
func _bod(p: Vector2) -> Vector2: return B + off + (p - B).rotated(tilt)

func step_body(dt: float) -> void:
	var g := eco.time; var q := paint_px(eco.sub.planar()) if eco.sub else BITE; var u := 1.0 - exp(-dt * 1.6) if dt > 0 else 1.0; var show := state == "showing"; var angry := state in ["warning", "raging"]
	# where the parts want to be
	var want := Vector2(lean, sin(g * .7) * 5.0); var want_tilt := sin(g * .5) * .008; var goal := BITE + Vector2(sin(g * .41) * 14.0, sin(g * .57) * 16.0); var gp := .10 + sin(g * .8) * .10; var fast := 2.0; var ea := 0.0; var sa := 0.0; var pa := 0.0; var dfast := 3.0
	match state:
		"digging":
			var b := fmod(t, 3.0); var up := smoothstep(.2, 2.0, b) * (1.0 - smoothstep(2.3, 2.45, b)); ea = -.16 * up; sa = .30 * up; pa = .22 * up; dfast = 3.0 if b < 2.2 else 22.0; want.y += -5.0 * up + 8.0 * smoothstep(2.4, 2.5, b) * (1.0 - smoothstep(2.5, 2.9, b))
		"showing": goal = BITE + Vector2(20, 96); gp = .55; want += Vector2(-26, 16); want_tilt -= .03; ea = -.10; sa = .10
		"warning": goal = BITE + Vector2(60, -70) + Vector2(sin(g * 7.0) * 7.0, 0); gp = -.12 + absf(sin(g * 5.0)) * .5; fast = 5.0; want.y -= 16; want_tilt += .035; ea = -.3; sa = .35; pa = .2
		"spent": goal = BITE + Vector2(66, 210 + sin(g * 1.8) * 8.0); gp = .75; want.y += 34 + sin(g * 2.0) * 7.0; want_tilt -= .025; pa = .1
		"raging":
			goal = BITE + Vector2(50, -40) + Vector2(sin(g * 5.0) * 6.0, sin(g * 3.1) * 12.0); gp = -.05; fast = 4.0; want.y -= 12; ea = -.2; sa = .2
			match act:
				"snap":
					var tl: float = TELL.snap
					if act_t < tl: goal = Vector2(400, 120).lerp(Vector2(430, clampf(locked.y, 60, 420)), .5); gp = -.25; fast = 4.5; want.x += 34 * smoothstep(0, 1, act_t)
					elif act_t < tl + 1.1: goal = _bod(SHOULDER) + (Vector2(minf(locked.x, 620), clampf(locked.y, -80, 770)) - _bod(SHOULDER)).limit_length(612); gp = -.25 if act_t < tl + .22 else 1.0; fast = 17.0; want.x -= 46
				"slam":
					var tl: float = TELL.slam
					if act_t < tl: var k := smoothstep(0, tl - .2, act_t); ea = lerpf(0, -1.05, k); sa = lerpf(0, -1.15, k); pa = .45 * k; dfast = 6.0; want.y -= 14 * k; want_tilt -= .03 * k
					else: ea = 0; sa = 0; dfast = 16.0; want.y += 26 * (1.0 - smoothstep(tl + .3, tl + 1.2, act_t))
				"ash": var k := smoothstep(0, 1.3, act_t) * (1.0 - smoothstep(3.9, 4.6, act_t)); want.y += 24 * k + sin(g * 30.0) * 2.5 * k; goal = BITE + Vector2(110, 40); gp = .4
	off = off.lerp(want, u if not (state == "raging" and act == "snap") else 1.0 - exp(-dt * 7.0)); tilt = lerpf(tilt, want_tilt, u); aim = aim.lerp(goal + off * .6, 1.0 - exp(-dt * fast) if dt > 0 else 1.0); gape = lerpf(gape, gp, 1.0 - exp(-dt * maxf(fast * 1.3, 3.0)))
	var v := 1.0 - exp(-dt * dfast); e_ang = lerpf(e_ang, ea, v); s_ang = lerpf(s_ang, sa, v); p_ang = lerpf(p_ang, pa, v); var jolt := Vector2(sin(g * 47.0), cos(g * 39.0)) * _wince * 4.0; var keep_off := off; off += jolt
	_place("body", _bod(B), tilt); pos = Vector3(world(B + off).x, world(B + off).y, -5.0); position = pos; frame = CENTRE - world(B + off)
	# the great claw
	var P := _reach(PackedVector2Array([SHOULDER, ELBOW, WRIST, BITE]), PackedFloat32Array([SHOULDER.distance_to(ELBOW), ELBOW.distance_to(WRIST), WRIST.distance_to(BITE)]), _bod(SHOULDER), aim)
	_place("arm0", P[0], _turn(SHOULDER, ELBOW, P[0], P[1])); _place("arm1", P[1], _turn(ELBOW, WRIST, P[1], P[2])); var pr := _turn(WRIST, BITE, P[2], P[3]); _place("palm", P[2], pr); _place("gullet", P[2], pr); _place("jaw", on("palm", HINGE), pr + gape * .44); bite = (on("palm", Vector2(186, 262)) + on("jaw", Vector2(262, 336))) * .5
	# the one that digs
	_place("elbow", _bod(E2), tilt + e_ang); var w := on("elbow", W2); var sr := tilt + e_ang + s_ang; _place("spade", w, sr); _place("gullet2", w, sr); _place("pick", on("spade", PICK), sr + p_ang); spade_tip = on("spade", DIG + Vector2(40, 0))
	# legs: a foot that has fallen behind is lifted and put down again
	for l in legs:
		var home: Vector2 = l.home + Vector2(off.x * .7, 0)
		if l.k >= 1.0 and dt > 0 and absf(home.x - l.foot.x) > 26 and legs.filter(func(o): return o.k < 1.0).size() < 2: l.k = 0.0; l.from = l.foot; l.to = home
		if l.k < 1.0:
			l.k = minf(l.k + dt * 1.7, 1.0); l.foot = (l.from as Vector2).lerp(l.to, smoothstep(0, 1, l.k)) - Vector2(0, sin(l.k * PI) * 30.0)
			if l.k >= 1.0: Game.puff.emit(world(l.foot), .3); Sfx.play("thud", clampf(.3 - q.distance_to(l.foot) / 4000.0, 0, .3), .8)
		var J: PackedVector2Array = l.rest; var K := _reach(J, l.len, _bod(J[0]), l.foot)
		for i in l.names.size(): _place(l.names[i], K[i], _turn(J[i], J[i + 1], K[i], K[i + 1]))
	for k in ["eye_l", "eye_r"]: var p0: Vector2 = bits[k].pv; _place(k, _bod(p0), tilt + clampf((q.x - p0.x) / 900.0, -1, 1) * .30 + .12 + sin(g * 1.1 + p0.x) * .05 + sin(g * 31.0) * .12 * _wince)
	off = keep_off
	for i in 3:
		var c: Dictionary = crust[i]; var b: Dictionary = bits[c.name]
		if not cleaned & (1 << i): _place(c.name, on(c.host, b.pv), (bits[c.host].x as Transform2D).get_rotation()); b.m.set_shader_parameter("shine", 1.0 if state in ["showing", "spent"] else 0.0)
		elif c.falling: c.v.y -= 4.0 * dt; b.n.position += c.v * dt; b.n.rotation.z += dt * 2.0; if b.n.position.y < world(DIG).y - 1.5: c.falling = false; b.n.visible = false; Sfx.play("thud", .5, .9); Game.puff.emit(Vector2(b.n.position.x, b.n.position.y), .7)
	for s in stones:
		if not s.live: continue
		s.v.y -= 3.4 * dt; s.p += s.v * dt; s.a += s.w * dt; (s.n as Node3D).transform = Transform3D(Basis(Vector3.BACK, s.a).scaled(Vector3.ONE * (s.n as Node3D).scale.x), s.p)
		if s.hot and eco.sub and Vector2(s.p.x, s.p.y).distance_to(eco.sub.planar()) < float(eco.sub.rig.radius) + .5: s.hot = false; s.v *= -.25; eco.sub.hurt(4.0, "collision"); eco.sub.apply_central_impulse(Vector3(signf(-s.v.x) * 2.0, 1.0, 0) * eco.sub.mass); Sfx.play("thud", .8); Game.thump.emit(.4)
		if s.p.y < world(DIG).y - 1.0 and s.v.y < 0: s.live = false; s.n.visible = false
	_glow = move_toward(_glow, 1.0 if act == "ash" and state == "raging" and act_t < 4.0 else 0.0, dt * 1.2)
	var push := 0.0; if state == "raging" and act == "ash": push = .10 + .08 * absf(sin(g * 9.0)) if act_t < TELL.ash else 1.0 if act_t < TELL.ash + 2.2 else 0.0
	_jet = move_toward(_jet, push, dt * (5.0 if push > _jet else 1.4))
	for x in _vents: x.visible = _jet > .02; x.material_override.set_shader_parameter("power", _jet)
	for k in bits: bits[k].m.set_shader_parameter("flush", flush if not k in ["bed", "rocks", "front_l", "front_r"] else 0.0)
	for k in ["bed", "rocks"]: bits[k].m.set_shader_parameter("ember", 1.0 + _glow * 1.8)
	mat.set_shader_parameter("ember", .8 + flush * 1.6 + _glow)
	for i in _lamps.size(): _lamps[i].light_energy = 1.6 + _glow * 5.0 + sin(g * 3.1 + i * 2.0) * .25
