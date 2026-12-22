class_name TideDoor
extends PaintedScene
## The great door of 860 m (art/paint/vault.py). Three lamps answer sonar, one ping each; then the lever moves: the weight goes up, the wheel turns, the iris draws back into its ring.

const LAMPS := [Vector2(1365, 90), Vector2(1210, 430), Vector2(1548, 430)]
const LEVER := Vector2(740, 520)
var lit_ := [0.0, 0.0, 0.0]
var on_ := [false, false, false]
var pulled := 0.0
var k_ := 0.0

func opened() -> bool: return Game.p.flags.get("vault", false)
func build() -> void:
	super(); if opened(): on_ = [true, true, true]; lit_ = [1.0, 1.0, 1.0]; pulled = 1.0; k_ = 1.0
func ready_() -> bool: return not on_.has(false) and not opened()
func can_tug(sp: Vector2) -> bool: return ready_() and world(LEVER).distance_to(sp) < 4.6
func tug_text() -> String: return "Throw the lever  %d%%" % int(pulled * 100)
func tug(dt: float) -> void:
	if not can_tug(eco.sub.planar()): return
	var was := pulled; pulled = minf(pulled + dt / 2.2, 1.0); _pull = .2; if int(was * 5) != int(pulled * 5): Sfx.play("creak", .5, .9)
	if pulled >= 1.0:
		Game.p.flags["vault"] = true; Sfx.play("rumble", .9); Game.thump.emit(.6); Game.toast.emit("Something very large is moving", "warn"); tale("door"); for i in 2: gift("gold_bars", world(Vector2(1330 + i * 70, 440)), 2)
func extra(dt: float, sp: Vector2, ping: bool, inside: bool) -> void:
	if opened(): k_ = minf(k_ + dt / 5.0, 1.0)
	if inside and ping and not opened():
		var best := -1; var far_ := 9.5
		for i in 3: var d := world(LAMPS[i]).distance_to(sp); if not on_[i] and d < far_: far_ = d; best = i
		if best >= 0: on_[best] = true; Sfx.play("discover", .7, .7 + .12 * on_.count(true)); Game.toast.emit("The door answers", "good")
	for i in 3: lit_[i] = move_toward(lit_[i], 1.0 if on_[i] else 0.0, dt * 1.6)
	if inside and not opened() and sp.x > centre.x - 6.0:
		if ready_(): hint = "The lamps are lit. Throw the lever" if not can_tug(sp) else ""
		else: hint = "The door listens. Sound your sonar close to each lamp. %d of 3" % on_.count(true)
func step_body(dt: float) -> void:
	super(dt); var k := smoothstep(0.0, 1.0, k_); var turn := k * TAU * .62
	for i in 3: bits["lamp%d" % i].n.visible = lit_[i] > .02; bits["lamp%d" % i].m.set_shader_parameter("gone", (1.0 - lit_[i]) * .9)
	place("lever", bits.lever.pv, -1.25 * smoothstep(0.0, 1.0, pulled)); bits.lever.m.set_shader_parameter("shine", 1.0 if ready_() else 0.0)
	place("gear", bits.gear.pv, turn); place("weight", (bits.weight.pv as Vector2) + Vector2(sin(eco.time * .7) * 1.5, -k * 150.0), sin(eco.time * .7) * .008)
	for i in 6: var w: Array = rig["blade%d" % i].way; place("blade%d" % i, (bits["blade%d" % i].pv as Vector2) + Vector2(w[0], w[1]) * k * 196.0, -k * .42)
	bits.within.n.visible = k_ > .01
