class_name MagmaChamber
extends PaintedScene
## The room under Mount Cinder. Its lake swells and sinks like a tide: work low while it rests, climb when it hums.
## Three plugged vents hold the pressure in. Each one opened makes the next tide lower; with all three open it sleeps, and the heart can be lifted out.

const LOW := 800.0                       # where the melt stands at rest, in painting pixels
const RISE := 270.0                      # how far a tide climbs with every vent plugged
const REST := 15.0
const TELL := 4.0
const SWELL := 11.0
const PLUGS := ["plug_a", "plug_b", "plug_c"]
const HOT := 70.0                        # how far above the melt an unshielded hull still suffers
var level := LOW
var jets := [400.0, 1200.0]
var up := 0.0                            # how high the fire stands, 0..1
var hits := 0
var burnt := false
var _cd := 0.0

func build() -> void:
	super(); stage = Rect2(1347, -404, 74, 45); view_size = 37.0; pin = .55; param(["near", "mid", "pillar", "horn", "heart", "plug_a", "plug_b", "plug_c"], "crisp", .2); param(["jet_a", "jet_b"], "crisp", .3)
	if open_() == 3: enter("asleep"); level = LOW + 12.0
	else: enter("resting")
func radius() -> float: return 9.0
func names() -> Dictionary: return {"resting": "resting", "rumbling": "about to rise", "rising": "rising", "asleep": "asleep"}
func label() -> String: return names().get(state, "resting")
func open_() -> int: return PLUGS.filter(func(k): return work[k] >= 1.0).size()
func high() -> float: return RISE * (1.0 - .24 * open_())
func seam(sp: Vector2) -> String:
	var k := super(sp); return "" if k == "heart" and state != "asleep" else k
func loosened(k: String) -> void:
	if k == "heart": Game.toast.emit("The mountain lets go of it", "good"); flush = 0.0; return
	Game.puff.emit(world(book.seams[k].at), 1.6); Sfx.play("rumble", .7, 1.6)
	if open_() < 3: Game.toast.emit("Vent open. The next tide will be lower. %d of 3" % open_(), "good"); return
	enter("asleep"); tale("asleep"); Game.toast.emit("The melt sinks. The mountain is breathing easily", "good")
func enter(s: String) -> void:
	state = s; act_t = 0.0
	match s:
		"rumbling":
			Sfx.play("rumble", .8, 1.1); var x := clampf(paint_px(eco.sub.planar()).x, 260, 1410); jets = [x, clampf(x + (520.0 if x < 836 else -520.0) + rng.randf_range(-90, 90), 220, 1450)]
		"rising": hits = 0; burnt = false; Game.thump.emit(.4); Sfx.play("rumble", 1.0, .8)
func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var inside := here(sp); var me := paint_px(sp); _pull -= dt; _cd -= dt; flush = move_toward(flush, 0, dt * .4); var want := LOW; var fire := 0.0
	if not inside and state in ["rumbling", "rising"]: enter("resting")
	if inside and ping: tale("answer"); flush = 1.0; Sfx.play("whale", .4, .7)
	match state:
		"resting":
			if inside and act_t > REST: enter("rumbling")
			elif inside and near_heart(me): hint = "Too hot to touch. Open the three vents first"
		"rumbling":
			want = LOW - 14.0 + sin(act_t * 9.0) * 6.0; fire = .16; hint = "The melt is about to rise. Climb, and keep clear of the flames"
			if int(act_t * 5) != int((act_t - dt) * 5): Game.thump.emit(.05 + act_t * .03)
			if act_t > TELL: enter("rising")
		"rising":
			var u := clampf(act_t / SWELL, 0, 1); want = LOW - high() * pow(sin(u * PI), .7); fire = smoothstep(.02, .10, u) * (1.0 - smoothstep(.62, .78, u)); hint = "Stay high until it sinks" if u < .8 else ""
			if act_t > SWELL: tale("tide" if not burnt and hits == 0 else "scorched"); enter("resting")
		"asleep": want = LOW + 12.0
	level = want if state == "rising" else move_toward(level, want, dt * 40.0); up = move_toward(up, fire, dt * 1.6)
	if inside and state != "asleep": _scald(dt, me)
	elif inside and me.y > level + 6: shove(Vector2(0, 22))
func near_heart(p: Vector2) -> bool: return p.distance_to(book.seams.heart.at) < 110
func _scald(dt: float, me: Vector2) -> void:
	var sub := eco.sub; var k := .45 if sub.def.heat else 1.0
	if me.y > level - 16: sub.hurt(dt * 15.0 * k, "heat", true); shove(Vector2(0, 34)); burnt = true; hint = "In the melt. Get up"
	elif me.y > level - HOT and not sub.def.heat: sub.hurt(dt * 3.0, "heat", true); hint = "Too close to the melt. The hull is taking it"
	if up < .6 or _cd > 0: return
	for x: float in jets:
		if absf(me.x - x) < 82 and me.y > level - 300 * up: _cd = .9; hits += 1; sub.hurt(9.0 * k, "heat"); shove(Vector2(signf(me.x - x + .01) * 60.0, 26)); Game.thump.emit(.35); Sfx.play("thud", .7); return

func step_body(_dt: float) -> void:
	var g := eco.time; var calm := 1.0 if state == "asleep" else 0.0; var lift := Vector2(0, level - LOW); var beat := pow(maxf(sin(g * TAU / 11.0 * 3.0), 0.0), 6.0)
	place("lake", (bits.lake.pv as Vector2) + lift + Vector2(sin(g * .13) * 30.0, sin(g * .7) * 3.0)); place("shore", (bits.shore.pv as Vector2) + lift * 1.06 + Vector2(sin(g * .11 + 1.0) * -36.0, sin(g * .6 + 1.0) * 4.0))
	for i in 2:
		var k: String = ["jet_a", "jet_b"][i]; var m: ShaderMaterial = bits[k].m; place(k, Vector2(jets[i], level + 14), 0.0, 1.0, maxf(.25 + up * 1.25 + sin(g * 7.0 + i) * .03, .1)); bits[k].n.visible = up > .02; m.set_shader_parameter("gone", clampf(1.0 - up * 6.0, 0, .98))
	place("sparks", (bits.sparks.pv as Vector2) + Vector2(sin(g * .3) * 40.0, 235.0 - fposmod(g * (34.0 + 90.0 * up), 470.0))); bits.sparks.n.visible = calm < 1.0
	for k in ["far", "mid", "pillar", "horn"]: bits[k].m.set_shader_parameter("ember", lerpf(.12 + up * .7 + (LOW - level) / RISE * .4, .0, calm))
	for k in work: bits[k].m.set_shader_parameter("gone", work[k] * .98); bits[k].n.visible = work[k] < 1.0; bits[k].m.set_shader_parameter("shine", 1.0 if _pull > 0 and seam(eco.sub.planar()) == k else 0.0)
	bits.heart.m.set_shader_parameter("glow", .1 + beat * .45 + flush * .6)
	for k in PLUGS:                      # an open vent breathes out
		if work[k] >= 1.0 and rng.randf() < .03 and here(eco.sub.planar()): Game.puff.emit(world(book.seams[k].at + Vector2(0, 30)), .35)
	var w := world(Vector2(836, 700)); pos = Vector3(w.x, w.y, -4.0); position = pos; frame = centre - w
