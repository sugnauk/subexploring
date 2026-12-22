class_name LanternJelly
extends PaintedGiant
## The Cathedral, cut from its painting (art/paint/lantern_jelly.py). Mindless, enormous and lit from within.
## Its threads fire in a wave that crosses the curtain from one side to the other. Between waves they are only light, and under the lantern they never reach.

const MID := Vector2(1130, 150)
const REST := 6.5
const WARN := 1.6
const LIVE := 3.2
const CURTAIN := Rect2(385, 300, 1030, 600)
const POCKET := Rect2(1105, 300, 200, 330)
const EDGE := 105.0                          # half the width of the live front
const ARMS := {"arm_a": [Vector2(690, 340), Vector2(560, 440), Vector2(440, 540)], "arm_b": [Vector2(720, 370), Vector2(630, 470), Vector2(520, 570)], "arm_c": [Vector2(980, 350), Vector2(870, 440), Vector2(810, 560)], "arm_d": [Vector2(1110, 400), Vector2(950, 520), Vector2(820, 670)], "arm_e": [Vector2(1080, 560), Vector2(1020, 660), Vector2(950, 740)], "arm_f": [Vector2(1320, 400), Vector2(1250, 540), Vector2(1170, 650)], "arm_g": [Vector2(1340, 290), Vector2(1370, 310), Vector2(1400, 330)]}
const COLUMN := [445.0, 670.0, 870.0, 1050.0, 1235.0, 1410.0, 1575.0]
var off := Vector2.ZERO
var beat := 0.0
var bloom := 0.0
var _in := false
var _clean := true
var _side := 0.0
var _sting := 0.0
var _under := 0.0
var _lamp: OmniLight3D

func names() -> Dictionary: return {"drifting": "drifting", "flaring": "defending territory"}
func radius() -> float: return 12.0
func build() -> void:
	centre = Vector2(1338, -442.2); state = "drifting"; stage = Rect2(1296, -460, 84, 40); view_size = 31.4; pin = .85
	var g := {"bell": [40, 14], "under": [30, 10], "core": [10, 6]}; for k in ARMS: g[k] = [18, 18]
	for i in 7: g["threads%d" % i] = [6, 22]
	load_rig("jelly", g); mesh = bits.bell.n; mat = bits.bell.m
	_lamp = OmniLight3D.new(); _lamp.light_color = Color("ff70d0"); _lamp.omni_range = 16; _lamp.top_level = true; add_child(_lamp)

func phase() -> float: return fmod(eco.time, REST + WARN + LIVE)
func live() -> bool: return phase() > REST + WARN
func front() -> float: return lerpf(CURTAIN.end.x + 200.0, CURTAIN.position.x - 200.0, (phase() - REST - WARN) / LIVE) if live() else INF

func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var q := paint_px(sp); state = "flaring" if live() else "drifting"; var pocket := POCKET.has_point(q) and not sub.docked; var inside := CURTAIN.has_point(q) and not sub.docked; _sting -= dt
	if inside:
		if not _in: _clean = true; _side = signf(q.x - CURTAIN.get_center().x)
		if live() and not pocket and absf(q.x - front()) < EDGE + 20.0:
			if sub.safe > 0: tale("wave")
			elif _sting <= 0: _sting = 1.4; _clean = false; sub.hurt(8.0, "shock"); sub.battery = maxf(sub.battery - 10.0, 0); Sfx.play("deny", .8, 1.7); Game.thump.emit(.5); sub.apply_central_impulse(Vector3(-4.0, 1.0, 0) * sub.mass)
		if live(): hint = "The wave is crossing. Dash through it, or shelter under the lantern" if not pocket else "It passes over you here"
		elif phase() > REST: hint = "The threads are brightening. A wave is coming from the right"
		else: hint = "Between waves they are only light"
	elif _in:
		if _clean and signf(q.x - CURTAIN.get_center().x) != _side: tale("curtain")
	if pocket:
		_under += dt; if hint == "" or not live(): hint = "Charging from the lantern"
		sub.battery = minf(sub.battery + dt * 7.0, float(sub.def.battery)); if _under > 3.0: tale("lantern")
	else: _under = 0
	_in = inside
	if ping and stage.has_point(sp): flush = 1.0
	flush = move_toward(flush, 0, dt * .4); bloom = move_toward(bloom, 0, dt * .25)
	if _given == 0 and ["lantern", "curtain", "wave"].all(func(k): return k in Game.findings(id)) and not Game.p.flags.get("cathedral", false): Game.p.flags["cathedral"] = true; bloom = 1.0; Sfx.play("whale", 1.0, 1.5); Game.toast.emit("The whole bell lights for you", "good"); for i in 3: gift(["lumen", "golden_pearl", "lumen"][i], sp + Vector2(-2.0 + i * 2.0, 2.0), 9)
	for c in [Vector2(700, 150), Vector2(900, 100), Vector2(1130, 60), Vector2(1360, 100), Vector2(1540, 200)]: solid(world(c + off), 3.0, 4.0)

func _at(p: Vector2) -> Vector2: return MID + off + (p - MID) * Vector2(1.0 - .035 * beat, 1.0 + .03 * beat)
func step_body(_dt: float) -> void:
	var g := eco.time; var c := fmod(g / 5.2, 1.0); beat = pow(sin(clampf(c / .42, 0, 1) * PI), 1.4); off = Vector2(sin(g * .043) * 60.0, sin(g * .071) * 14.0 - beat * 12.0)
	var S := Transform2D(Vector2(1.0 - .035 * beat, 0), Vector2(0, 1.0 + .03 * beat), Vector2.ZERO)
	for k in ["bell", "under"]: _shape(k, S)
	var rim := sin(g * .9) * .03; bends("bell", [[Vector2(640, 190), Vector2(-1, .5), 150.0, .10 * beat + rim], [Vector2(1540, 200), Vector2(1, .6), 140.0, -.10 * beat - rim], [Vector2(860, 110), Vector2(-1, .3), 260.0, .04 * beat], [Vector2(1420, 110), Vector2(1, .4), 240.0, -.04 * beat]])
	bends("under", [[Vector2(640, 250), Vector2(-1, .5), 150.0, .08 * beat + rim], [Vector2(1540, 300), Vector2(1, .6), 140.0, -.08 * beat - rim]])
	place("core", _at(bits.core.pv), sin(g * .31) * .02, 1, 1.0 + .03 * beat); bends("core", [])
	var j := 0
	for k in ARMS:
		var J: Array = ARMS[k]; var a: Vector2 = bits[k].pv; var L: Array = []; j += 1
		for i in range(2, -1, -1): var from: Vector2 = J[i - 1] if i > 0 else a; var to: Vector2 = J[i]; L.append([from, to - from, from.distance_to(to) * 1.2, sin(g * .55 - i * 1.15 + j * .9) * (.05 + .035 * i) - beat * .03 * (i + 1) * (-1.0 if k in ["arm_f", "arm_g"] else 1.0)])
		place(k, _at(a), 0.0); bends(k, L)
	var fr := front(); var warn := smoothstep(REST, REST + WARN, phase()) * (1.0 if not live() else 0.0)
	for i in 7:
		var k := "threads%d" % i; var p0: Vector2 = bits[k].pv; place(k, _at(p0)); var s := sin(g * .42 + i * .8) * .035 - off.x * .0004; bends(k, [[p0 + Vector2(0, 330), Vector2(0, 1), 300.0, s * -1.7], [p0, Vector2(0, 1), 260.0, s]])
		var lit_ := exp(-pow((COLUMN[i] - fr) / 150.0, 2.0)) if fr != INF else 0.0; bits[k].m.set_shader_parameter("charge", lit_ * 2.6 + warn * .5 * (.6 + .4 * sin(g * 16.0 + i))); bits[k].m.set_shader_parameter("glow", .12 + .10 * sin(g * 1.7 + i * 1.3) + beat * .15 + bloom * .8)
	bits.core.m.set_shader_parameter("glow", .10 + beat * .35 + flush * .8 + bloom); param(["bell", "under"], "glow", beat * .12 + flush * .3 + bloom * .7); param(ARMS.keys(), "glow", beat * .08 + flush * .2 + bloom * .5)
	_lamp.global_position = px(_at(Vector2(1190, 260)), 3.0); _lamp.light_energy = 1.0 + beat * .8 + flush + bloom * 2.0; pos = Vector3(world(MID + off).x, world(MID + off).y, -4.6); position = pos; frame = centre - Vector2(pos.x, pos.y)
func _shape(k: String, S: Transform2D) -> void:
	var b: Dictionary = bits[k]; var x := S; x.origin = _at(b.pv); b.x = x; (b.n as Node3D).transform = Transform3D(Basis.from_scale(Vector3(S.x.x, S.y.y, 1)), px(x.origin, b.z))
