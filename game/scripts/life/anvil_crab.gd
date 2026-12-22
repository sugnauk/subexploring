class_name AnvilCrab
extends Giant
## The Anvil. It quarries basalt for whatever lives in the cracks, and what it breaks out is yours if you are polite.
## digging <-> walking, warning -> striking -> yielding

const K := .78
const GROUND := -381.2
const BONES := [5.6, 4.4, 6.0]               # femur, shin, foot in metres
const BIG := 1.22
const SMALL := .86
var body: Node3D
var eyes: Array = []
var feet: Array = []          # {hip, off, at, from, to, k, F, S, T}
var arms: Array = []          # {U, P, T, s, k, tip, gape}
var goal_x := 0.0
var strokes := 0
var blows := 0
var struck := false
var locked := Vector2.ZERO
var _hold := 0.0
var _under := 0.0
var _smoke := 0.0
var _dug := 0
var _lamp: OmniLight3D

func names() -> Dictionary: return {"digging": "feeding", "walking": "roaming", "warning": "displaying", "striking": "defending territory", "yielding": "resting"}
func radius() -> float: return 8.5
func build() -> void:
	state = "digging"; pos = Vector3(home.x, -369.6, -5.0); goal_x = home.x; stage = Rect2(1062, -385, 150, 44); frame = Vector2(-2, -1); view_size = 29.0
	mat.set_shader_parameter("skin", 2); mat.set_shader_parameter("key", .34); body = Node3D.new(); add_child(body); mesh = part(parts.Body, mat, body)
	for x in [-3.1, .3]: var e := part(parts.Eye, skin({"key": .5, "glow": 1.0}), body); e.position = Vector3(x, .5, 5.2); eyes.append(e)
	for s in [-1.0, 1.0]:
		for i in 3:
			var a := {"hip": Vector3(s * [4.6, 6.2, 7.2][i], -1.7 + .25 * i, [3.6, 1.4, -1.6][i]) * K, "off": Vector3(s * [7.0, 11.0, 14.2][i] + .4 * s * (i % 2), 0, [3.2, -4.4, -9.0][i]), "k": 1.0, "s": s}; var p: Vector3 = pos + a.off; p.y = GROUND; a.at = p; a.from = p; a.to = p; a.F = _bone("Femur"); a.S = _bone("Shin"); a.T = _bone("Foot"); feet.append(a)
	for s in [-1.0, 1.0]:
		var a := {"s": s, "k": BIG if s < 0 else SMALL, "U": _bone("Upper"), "P": _bone("Palm"), "gape": .3, "tip": pos + Vector3(s * 14, 2, 3), "ang": 0.0}; a.T = part(parts.Thumb, mat, a.P); (a.T as Node3D).position = Vector3(4.6, 1.5, 0); arms.append(a)
	var plume := Scenery._plume(.9, 26); plume.position = Vector3(3.4, 7.3, 0); body.add_child(plume)
	_lamp = OmniLight3D.new(); _lamp.light_color = Color("ff8a3a"); _lamp.omni_range = 13; _lamp.light_energy = 2.4; body.add_child(_lamp); _lamp.position = Vector3(3.4, 8.6, 3.0) * K
func _bone(n: String) -> MeshInstance3D: var m := part(parts[n], mat, self); m.top_level = true; return m

func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var here := stage.has_point(sp) and not sub.docked; var d := sp - plan(); var under := here and absf(d.x) < 6.0 and d.y < -3.0
	_smoke -= dt; if _smoke <= 0: _smoke = .9; Game.puff.emit(plan() + Vector2(3.4, 8.2) * K, .35)
	if state in ["digging", "walking"]:
		var close := here and not under and d.length() < 17.0
		temper = maxf(temper + (dt * (maxf(sub.noise - .42, 0) * .7 + (.10 if d.length() < 11.5 else 0.0)) if close else 0.0) + (.35 if ping and here else 0.0) - dt * .05, 0)
		if temper > .8: _enter("warning"); Sfx.play("claw", 1.0, .35); Game.thump.emit(.3)
	_under = _under + dt if under and state != "striking" else 0.0
	if _under > 4.0: tale("belly")
	match state:
		"digging":
			var beat := fmod(t, 2.6)
			if beat < dt and t > 1.0:
				strokes += 1; var p: Vector3 = arms[1].tip; for i in 3: Game.puff.emit(Vector2(p.x + rng.randf_range(-1.6, 1.6), GROUND + .8 + i * .5), 1.1)
				if here: Sfx.play("thud", clampf(1.1 - d.length() / 60.0, 0, 1), .55); Game.thump.emit(clampf(.5 - d.length() / 70.0, 0, .4))
				if strokes % 4 == 0 and here and _dug < 4: _dug += 1; gift("obsidian" if _dug % 2 else "sulphur", Vector2(p.x + 1.8, GROUND + 2.2), 4); tale("quarry")
			if strokes >= 7: strokes = 0; goal_x = home.x + rng.randf_range(-13, 13); _enter("walking")
		"walking":
			pos.x = move_toward(pos.x, goal_x, dt * 1.5)
			if absf(pos.x - goal_x) < .1: _enter("digging")
		"warning":
			hint = "It is warning you. Back away, or slip beneath it"; flush = move_toward(flush, .5, dt)
			if under or d.length() > 20.0: temper = .2; _enter("digging")
			elif t > 3.4: _enter("striking"); blows = 0; act_t = 0; struck = false; Sfx.play("rumble", .8, 1.3)
		"striking":
			flush = move_toward(flush, 1.0, dt * 2); hint = "The claw commits before it lands: move once it draws back"
			if act_t < 1.0: locked = sp
			if act_t > 1.45 and act_t - dt <= 1.45: Sfx.play("jet", .8, 1.2)
			if act_t > 1.45 and act_t < 2.0 and not struck:
				var p: Vector3 = arms[0].tip
				if Vector2(p.x, p.y).distance_to(sp) < float(sub.rig.radius) + 2.0: struck = true; sub.hurt(12.0, "collision"); var away := d.normalized(); sub.apply_central_impulse(Vector3(away.x * 10.0, away.y * 5.0 + 2.0, 0) * sub.mass); Sfx.play("slap", 1.0, .6); Game.thump.emit(.9)
			if act_t > 3.3:
				act_t = 0; blows += 1; struck = false
				if blows >= 4: tale("bout"); _enter("yielding")
				elif under or d.length() > 27.0 or not here: temper = .1; _enter("digging")
		"yielding":
			flush = move_toward(flush, 0, dt * .4); temper = 0
			if t > 12.0: cool = 30; _enter("digging")
	if state in ["digging", "walking"]: flush = move_toward(flush, clampf(temper * .5, 0, .4), dt)
	for c in [Vector2(-5, .6), Vector2(0, 1.2), Vector2(5, 1.0)]: solid(plan() + c * K, 3.9 * K, 11.0)

func step_body(dt: float) -> void:
	var g := eco.time; var sp := eco.sub.planar() if eco.sub else plan(); var low := 1.7 if state == "yielding" else 0.0; var drop := 0.0
	for f in feet:           # step when a foot falls behind; never two neighbours at once
		var want := pos + Vector3(f.off.x, 0, f.off.z); want.y = GROUND
		if f.k >= 1.0 and absf(want.x - f.at.x) > 1.7 and feet.filter(func(o): return o.k < 1.0).size() < 2: f.k = 0.0; f.from = f.at; f.to = want + Vector3(signf(want.x - f.at.x) * 1.1, 0, 0)
		if f.k < 1.0:
			f.k = minf(f.k + dt * 1.5, 1.0); f.at = f.from.lerp(f.to, smoothstep(0, 1, f.k)) + Vector3(0, sin(f.k * PI) * 1.9, 0); drop += sin(f.k * PI) * .16
			if f.k >= 1.0: Game.puff.emit(Vector2(f.at.x, GROUND + .4), .6); if absf(sp.x - f.at.x) < 34: Sfx.play("thud", .22, .7)
	pos.y = lerpf(pos.y, -369.6 + sin(g * .8) * .12 - low - drop, minf(dt * 3.0, 1)); position = pos; body.transform = Transform3D(Basis.from_euler(Vector3(.10, 0, sin(g * .55) * .014 + (.05 if state in ["warning", "striking"] else 0.0))).scaled(Vector3.ONE * K), Vector3.ZERO)
	for f in feet:
		var hip: Vector3 = pos + f.hip; var ankle: Vector3 = f.at + Vector3(-f.s * 1.0, 4.7, 0); var k := knee(hip, ankle, BONES[0], BONES[1], Vector3(f.s * .35, 1, .12)); bone(f.F, hip, k, 7.2, K); bone(f.S, k, ankle, 5.6, K); bone(f.T, ankle, f.at, 6.6, K, f.s)
	for i in 2:
		var a: Dictionary = arms[i]; var s: float = a.s; var sh := pos + Vector3(s * 5.4, .1, 4.4) * K; var tip: Vector3; var gape := .42; var fast := 1.8
		if i == 0:
			tip = pos + Vector3(-9.6, 4.6 + sin(g * .6) * .5, 6.6); gape = .50 + sin(g * .9) * .07
			if state == "warning": tip += Vector3(1.0, 3.4, 0); gape = .74 + sin(g * 9.0) * .05
			elif state == "yielding": tip = pos + Vector3(-11.0, -6.6, 5.0); gape = .06
			elif state == "striking":
				if act_t < 1.45: tip = pos + Vector3(-6.0, 6.0, 5.0); gape = .8; fast = 3.0
				elif act_t < 2.3: tip = Vector3(locked.x, locked.y, .6); var r := tip - sh; tip = sh + r.limit_length(17.5); gape = .8 if act_t < 1.62 else .02; fast = 15.0
		else:
			var b := fmod(t, 2.6) / 2.6 if state == "digging" else .5; var up := smoothstep(.1, .72, b) * (1.0 - smoothstep(.86, 1.0, b)); tip = pos + Vector3(11.6, lerpf(-9.8, -3.8, up), 4.6); gape = .1 + .45 * up; fast = 2.6 if up < .9 and b < .8 else 9.0
			if state in ["warning", "striking"]: tip = pos + Vector3(11.8, .6, 5.6); gape = .6
			elif state != "digging": tip = pos + Vector3(11.0, -4.8 + sin(g) * .4, 5.0)
		a.tip = (a.tip as Vector3).lerp(tip, 1.0 - exp(-dt * fast)) if dt > 0 else tip; a.gape = lerpf(a.gape, gape, 1.0 - exp(-dt * fast * 1.6)); var pl: float = 9.2 * a.k; var reach: float = (a.tip - sh).length(); var ul := 4.6
		var el := knee(sh, a.tip, ul, pl, Vector3(s * .5, -1.0 if i == 0 else 1.0, .2)); if reach > ul + pl: el = sh + (a.tip - sh).normalized() * (reach - pl)
		bone(a.U, sh, el, 5.6, K * (1.15 if i == 0 else 1.0)); var dirv: Vector3 = (a.tip - el).normalized(); bone(a.P, el, el + dirv * a.k, 1.0, a.k); (a.T as Node3D).rotation.z = a.gape
	for i in 2: var e: Node3D = eyes[i]; var q := (sp - plan()).limit_length(12.0) / 12.0; e.rotation = e.rotation.lerp(Vector3(q.y * .15, 0, -q.x * .42 + sin(g * .7 + i) * .05), minf(dt * 2, 1))
	mat.set_shader_parameter("flush", flush); _lamp.light_energy = 2.2 + flush * 2.5 + sin(g * 3.1) * .3
