class_name Breaker
extends PaintedGiant
## The sawfish of the breakers' yard, cut from its painting (art/paint/sawfish.py). It charges at noise and cannot stop,
## so a pilot who stands in front of a wreck and moves in time gets the wreck opened. The last blow wedges the saw: work it loose and it is a friend.
## cruising -> warning -> charging (three runs) -> cruising | caught -> calm

const HOME := Vector2(1240, 320)             # its middle, as painted
const TIP := Vector2(83, 572)
const JAW := Vector2(866, 400)
const MARKS := {"mast": Vector2(188, 545), "anchor": Vector2(655, 775), "lid": Vector2(1372, 590)}
const HAUL := {"mast": ["copper_coil", "ship_bell", "sextant"], "anchor": ["ring_bolt", "diving_helmet", "ore"], "lid": ["crate_porcelain", "gold_bars", "safe"]}
const TELL := 1.7
const DASH := .42
const SPAN := 4.0
const NEAR := 125.0                          # painting pixels between saw and wreck that count as a blow
var at := HOME
var tip := 0.0                               # body angle
var saw := 0.0
var face := 1.0                              # 1 as painted, -1 the other way
var turn := 1.0
var from := HOME
var dest := HOME
var dest_tip := 0.0
var locked := Vector2.ZERO
var runs := 0
var broken := 0
var freed := false
var struck := false
var pull := 0.0
var wedge := ""
var bite := .085                             # how far along the saw the wreck has hold of it
var _behind := 0.0
var _wreck := {}                             # name -> {v, w, p, a}
var _spark := 0.0
var _buzz := 0.0

func names() -> Dictionary: return {"cruising": "roaming", "warning": "displaying", "charging": "defending territory", "caught": "resting", "calm": "investigating"}
func radius() -> float: return 11.0
func build() -> void:
	centre = Vector2(503, -88); state = "cruising"; stage = Rect2(464, -104, 92, 34); view_size = 31.0; pin = .82; load_rig("sawfish", {"fish": [44, 14], "fin_far": [12, 8]}); mesh = bits.fish.n; mat = bits.fish.m; broken = int(Game.p.flags.get("yard", 0)); freed = Game.p.flags.get("saw_freed", false); bits.burst.n.visible = false; _show(); if freed: state = "calm"
func _show() -> void: for i in 3: bits[_piece(MARKS.keys()[i])].n.visible = not broken & (1 << i)
func _piece(m: String) -> String: return "mast_top" if m == "mast" else m
## Dev mode: the yard is whole again and the saw has never been stuck.
func soil() -> void: broken = 0; freed = false; Game.p.flags["yard"] = 0; Game.p.flags["saw_freed"] = false; _wreck.clear(); _show(); for m in MARKS: place(_piece(m), bits[_piece(m)].pv); state = "cruising"; t = 0

func tip_at() -> Vector2: return on("fish", TIP)
func _reach(a: float, f: float) -> Vector2: var v := TIP - HOME; v.x *= f; return v.rotated(a)

func mind(dt: float, sp: Vector2, ping: bool) -> void:
	if tr: _bout(dt, sp); return
	var sub := eco.sub; var here := stage.has_point(sp) and not sub.docked; var q := paint_px(sp); _buzz = 0.0; _spark = move_toward(_spark, 0, dt * 1.5)
	match state:
		"cruising":
			dest = HOME + Vector2(sin(eco.time * .11) * 90, sin(eco.time * .17) * 26); dest_tip = sin(eco.time * .13) * .03; _ease(dt, .8)
			_behind = _behind + dt if here and (q.x - at.x) * -turn < -160 else 0.0
			if _behind > 5.0: turn = -turn; _behind = -3.0
			temper = maxf(temper + (dt * maxf(sub.noise - .46, 0) * .7 if here else 0.0) + (.5 if ping and here else 0.0) - dt * .05, 0)
			if here and sub.noise < .36: trust += dt; if trust > 12.0: tale("watch")
			if here and t > 6.0: hint = "It charges at noise, and it cannot stop. Pick a wreck to stand in front of" if broken != 7 else "It still charges at noise"
			if here and eco.trench.may_duel(): hint = "It has the measure of you now. Make a noise, and it will fight"
			if temper > .8 and cool <= 0 and eco.trench.may_duel(): eco.trench.duel(self); return
			if temper > .8 and cool <= 0: _enter("warning"); Sfx.play("creak", 1.0, .5); Game.thump.emit(.3)
		"warning":
			hint = "It has heard you. Go silent, or get in front of something worth breaking"; _buzz = 1.0; dest = at.lerp(HOME, .02); _ease(dt, 1.0); if (q.x - at.x) * -turn < -60: turn = -turn
			if not here or t > 1.6 and sub.noise < .2: temper = 0; _enter("cruising")
			elif t > 2.6: runs = 0; _start(q); _enter("charging")
		"charging": _run(dt, sp, q, here)
		"caught":
			hint = "Its saw is wedged fast. Take hold of the tip and work it loose"; _buzz = .5 + .5 * sin(t * 5.0); dest_tip = tip
			if t > 90.0: _enter("cruising"); cool = 20; temper = 0; Sfx.play("creak", .8, .8)
		"calm":
			var f := 1.0 if q.x < at.x else -1.0; if absf(q.x - at.x) > 200 and f != turn: turn = f
			dest = Vector2(clampf(q.x + 760.0 * turn, 200, 1900), clampf(q.y - 60, 150, 560)) if here else HOME + Vector2(sin(eco.time * .11) * 90, sin(eco.time * .17) * 26); dest_tip = clampf((q.y - at.y - 100) * -.0004 * turn, -.12, .12); _ease(dt, .45); temper = 0
	if state != "caught": pull = 0
	flush = move_toward(flush, {"warning": .4, "charging": .8}.get(state, 0.0), dt)

func _ease(dt: float, k: float) -> void: var u := 1.0 - exp(-dt * k); at = at.lerp(dest, u); tip = lerpf(tip, dest_tip, u)
func _start(q: Vector2) -> void: act_t = 0; struck = false; locked = q; from = at; turn = 1.0 if q.x < at.x - 40 * turn else -1.0; Sfx.play("whale", .6, 1.5)
func _run(dt: float, sp: Vector2, q: Vector2, here: bool) -> void:
	hint = "Here it comes. Move once it has committed"
	if act_t < TELL - .30: locked = locked.lerp(q, minf(dt * 9.0, 1))
	var a := clampf(-asin(clampf((locked.y - 320.0 - 252.0) / 1184.0, -.9, .9)) * turn, -.30, .30); var way := _reach(a, turn).normalized(); var home := locked - _reach(a, turn)
	if act_t < TELL:
		var k := 1.0 - exp(-dt * 3.6); at = at.lerp(home - way * 330.0, k); tip = lerpf(tip, a, k); _buzz = act_t / TELL; from = at
	else:
		var k := smoothstep(0, 1, (act_t - TELL) / DASH); var was := at; at = from.lerp(home + way * 190.0, k); tip = lerpf(tip, a, k)
		if act_t - dt < TELL: Sfx.play("jet", 1.0, .7); Game.thump.emit(.5)
		if act_t < TELL + DASH + .1:
			var s := eco.sub; var r := float(s.rig.radius) * ppm; var e := on("fish", TIP); var j := on("fish", JAW); var near_ := Geometry2D.get_closest_point_to_segment(q, e, j)
			if not struck and near_.distance_to(q) < r + 34.0 and at.distance_to(was) > 2.0: struck = true; s.hurt(13.0, "collision"); s.apply_central_impulse(Vector3(way.x * 8.0, (1.0 if q.y < near_.y else -1.0) * 7.0, 0) * s.mass); Sfx.play("slap", 1.0, .5); Game.thump.emit(.9)
			for i in 3: if not broken & (1 << i) or (broken == 7 and not freed): var m: Vector2 = MARKS.values()[i]; if Geometry2D.get_closest_point_to_segment(m, e, e.lerp(j, .55)).distance_to(m) < NEAR: _smash(i, way); break
	if act_t > SPAN and state == "charging":
		runs += 1; if runs >= 3 or not here: temper = 0; cool = 9.0; _enter("cruising")
		else: _start(q)

func _smash(i: int, way: Vector2) -> void:
	if state != "charging": return
	var m: String = MARKS.keys()[i]; var w := world(MARKS[m]); _spark = 1.0; place("burst", MARKS[m]); Sfx.play("thud", 1.0, .5); Sfx.play("creak", 1.0, .7); Game.thump.emit(1.0); for k in 6: Game.puff.emit(w + Vector2(rng.randf_range(-2, 2), rng.randf_range(-1.5, 1.5)), 1.0)
	if not broken & (1 << i):
		broken |= 1 << i; Game.p.flags["yard"] = broken; _wreck[m] = {"v": way * 260.0 + Vector2(0, -160), "w": rng.randf_range(.5, .9) * (1.0 if way.x > 0 else -1.0), "p": bits[_piece(m)].pv, "a": 0.0}; tale("smash"); _given = 0; for k in 3: gift(HAUL[m][k], w + Vector2(-2.2 + k * 2.2, 1.0), 9)
		Game.toast.emit(["The mast is down", "The anchor is loose", "The hatch is open"][i], "good")
		if broken != 7: return
		tale("yard")
	if not freed: wedge = m; bite = .085; from = at; _enter("caught"); Game.toast.emit("Its saw is stuck fast", "info")

func can_tug(sp: Vector2) -> bool: return state == "caught" and sp.distance_to(world(tip_at())) < 4.2 + float(eco.sub.rig.radius)
func tug_text() -> String: return "Work the saw loose  %d%%" % int(pull * 100)
func tug(dt: float) -> void:
	if int(pull * 8) != int((pull + dt / 4.0) * 8): Sfx.play("creak", .7, .8 + pull * .5); Game.thump.emit(.15); Game.puff.emit(world(tip_at()), .4)
	pull += dt / 4.0; if pull < 1.0: return
	pull = 0; freed = true; Game.p.flags["saw_freed"] = true; tale("freed"); _spark = .6; place("burst", tip_at()); _enter("calm"); Game.toast.emit("It is free, and it knows who did it", "good"); Sfx.play("whale", .9, .8)

func step_body(dt: float) -> void:
	var g := eco.time; var loose := state != "caught"; face = move_toward(face, turn, dt * (1.5 if state != "charging" else 3.2)) if dt > 0 else turn; var f := signf(face + .0001) * maxf(absf(sin(face * PI * .5)), .12)
	var swim := 1.0 if state != "charging" else 2.2; var sway := sin(g * 1.3 * swim); var strain := sin(g * 9.0) * _buzz
	saw = lerpf(saw, {"charging": 0.0, "warning": -.10}.get(state, sin(g * .6) * .03), minf(dt * 4.0, 1)); var wob := strain * (.016 if loose else .035); var ang := tip + (0.0 if loose else strain * .012)
	place("fish", at, ang, f); place("fin_far", at + (bits.fin_far.pv - HOME) * Vector2(f, 1) * 1.0, ang, f)
	if not loose: var slip := MARKS[wedge] as Vector2 - on("fish", TIP.lerp(JAW, bite)); at += slip * minf(dt * 6.0, 1.0)
	bends("fish", [[Vector2(1600, 200), Vector2(1, -.1), 90.0, sway * .10], [Vector2(1450, 235), Vector2(1, -.1), 240.0, sin(g * 1.3 * swim - .8) * .055], [Vector2(1400, 370), Vector2(1, .55), 260.0, sin(g * .9) * .07 - .02, 260.0], [Vector2(860, 395), Vector2(-1, .2), 120.0, saw + wob, 300.0]])
	bends("fin_far", [[Vector2(980, 250), Vector2(-1, -.45), 240.0, sin(g * .9 + .5) * .08]])
	pos = Vector3(world(at).x, world(at).y, -3.2); position = pos; frame = centre + Vector2((at.x - HOME.x) / ppm * .25, 0) - world(at)
	bits.burst.n.visible = _spark > .02; if _spark > .02: var sk := minf(_spark, 1.0); place("burst", bits.burst.x.origin, 0, 1, 1.0 + (1.0 - sk) * 1.3); bits.burst.m.set_shader_parameter("gone", 1.0 - sk)
	for m in _wreck:
		var b: Dictionary = _wreck[m]; var k := _piece(m); if not bits[k].n.visible: continue
		b.v.y += 150.0 * dt; b.v *= 1.0 - dt * .7; b.p += b.v * dt; b.a += b.w * dt; place(k, b.p, b.a); if b.p.y > 1250: bits[k].n.visible = false
	param(["fish", "fin_far"], "flush", flush)

# ------------------------------------------------------------ the fight (play/trench.gd): three stages, and it is worn down, never killed
## It cannot be shot down: bolts skid off it. It has to be made to miss. It goes for what it sees, so a double left in front of a wreck gets the wreck;
## the saw sticks, the winch takes hold of it and the boat goes up the saw into its head. A late dash through its blows makes it overrun, which is a smaller chance at the same.
## No wreck holds it twice running, so the fight has to keep moving through the yard.
const FULL := 330.0
const HEAD := Vector2(960, 350)
const GRIP := Vector2(330, 535)              # where the line takes hold of the saw
const STRINGS := [[["charge"], ["sweep", "charge"], ["charge", "sweep"]], [["charge", "charge"], ["rake", "charge"], ["sweep", "charge"], ["scrap", "charge"]], [["charge", "charge", "charge"], ["sweep", "sweep", "charge"], ["rake", "charge", "charge"], ["scrap", "charge", "charge"]]]
const SLIPS := [1, 2, 2]                     # dashes through its blows before it overruns
const RAKE := 34.0                           # metres a second along the ground
const PILE := 13.0                           # how high the ground is thrown up behind the saw
var hp := FULL
var part_ := 0                               # stage: 0, 1, 2
var move := "rest"
var mt := 0.0
var plan_: Array = []
var dodges := 0
var blows := 0
var snag := -1                               # the wreck that held it last
var climb := false                           # the boat is on its way up the saw
var _over_ := false
var _first := false
var _last := -1
var _arc := 0.0                              # sweep: where the saw starts, as an angle
var _gap := 1.0
var _hit := false

func challenge(t_: Trench) -> void:
	tr = t_; if tr == null: return
	broken = 0; freed = false; _wreck.clear(); _show(); for m in MARKS: place(_piece(m), bits[_piece(m)].pv)
	hp = FULL; part_ = 0; snag = -1; climb = false; plan_.clear(); dodges = 0; blows = 0; state = "cruising"; _go_to("rest"); _gap = .9; temper = 0; trust = 0
	if not tr.wild: at = HOME; tip = 0.0; turn = 1.0
## Back to what the company remembers.
func recall() -> void:
	tr = null; broken = int(Game.p.flags.get("yard", 0)); freed = Game.p.flags.get("saw_freed", false); _wreck.clear(); _show(); for m in MARKS: place(_piece(m), bits[_piece(m)].pv); state = "calm" if freed else "cruising"; at = HOME; t = 0; temper = 0; cool = 25.0
func soft() -> float: return {"stuck": 1.0, "reel": .8}.get(move, .15)
func strike(d: float, _at: Vector2, heavy: bool) -> float:
	if move in ["roar", "beaten"]: return 0.0
	var a := d * (1.0 if heavy else soft()); flush = 1.0; Sfx.play("claw", .3, .8); _lose(a)
	if heavy and not move in ["stuck", "reel", "roar", "beaten"]: _reel()
	return a
func wound(d: float) -> void: if not move in ["roar", "beaten"]: _lose(d)
func _lose(d: float) -> void:
	hp -= d; var st := 0 if hp > FULL * .66 else (1 if hp > FULL * .33 else 2)
	if st > part_ or hp <= 0 and part_ < 2: _stage(part_ + 1)          # no blow is hard enough to skip a stage
	elif hp <= 0: hp = 0; plan_.clear(); _go_to("beaten"); state = "calm"; tr.state = "won"; tr.clock = 0; Sfx.play("whale", 1.0, .8); Game.thump.emit(.8); tr.main.hud.announce("It lets you pass"); for f in tr.foes: f.gone = true; f.queue_free()
func _stage(st: int) -> void:
	part_ = st; hp = FULL * [1.0, .66, .33][st]; plan_.clear(); dodges = 0; climb = false; state = "cruising"; _go_to("roar"); tr.reached(st); Sfx.play("whale", 1.0, 1.4); Game.thump.emit(1.0); tr._unhook(); var s: Submarine = tr.main.sub; s.hull = minf(s.hull + 35.0, 100.0); s.safe = 2.4; tr.say(s.planar(), "Hull +35")
	tr.main.hud.announce("It tears up the yard" if st == 1 else "It has stopped waiting for you")
func _go_to(m: String) -> void: move = m; mt = 0.0; struck = false; _hit = false; _over_ = false
## "body" can be hurt, "saw" turns everything aside.
func body_at(p: Vector2, r: float) -> String:
	var q := paint_px(p); var k := r * ppm; var a := on("fish", JAW); var b := on("fish", Vector2(1480, 330))
	if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < 95.0 + k: return "body"
	return "saw" if Geometry2D.get_closest_point_to_segment(q, a, tip_at()).distance_to(q) < 26.0 + k else ""

# ---- the ways in
func dodged() -> void:
	if not move in ["charge", "sweep", "rake"]: return
	dodges += 1; flush = 1.0; if dodges >= SLIPS[part_]: _over_ = true
func _reel() -> void: state = "cruising"; plan_.clear(); dodges = 0; _go_to("reel"); Sfx.play("whale", .8, 1.1); Sfx.play("creak", .7, 1.3); Game.thump.emit(.6); tr.say(world(on("fish", HEAD)), "It overran!")
func hooks() -> Array:
	if move == "reel" or move == "stuck" and climb: return [{"at": world(on("fish", HEAD)), "kind": "eye"}]
	return [{"at": world(on("fish", GRIP)), "kind": "knot"}] if move == "stuck" else []
func hooked(kind: String) -> Dictionary:
	if kind == "knot": climb = true; flush = 1.0; tr.crash(eco.sub.planar()); return hooks()[0]
	var d := 44.0 if climb else 28.0; var w := world(on("fish", HEAD)); climb = false; state = "cruising"; tr.crash(w); tr.say(w, "%d" % int(d)); tr.main.freeze(150, .05); Game.thump.emit(1.0); Sfx.play("whale", 1.0, 1.3); Fx.keep._burst(w, 34, .8, Color(1, .78, .36, .95), Vector2(.15, .55), 14.0, 2); Fx.keep._burst(w, 22, 1.1, Color(.7, .95, 1, .9), Vector2(.3, .8), 9.0, 0)
	_spark = .6; place("burst", tip_at()); _go_to("rest"); _gap = 1.0; _lose(d); return {}

# ---- its mind
func _bout(dt: float, sp: Vector2) -> void:
	mt += dt; var q := paint_px(tr.prey(sp)); _buzz = 0.0; _spark = move_toward(_spark, 0, dt * 1.5); flush = move_toward(flush, .15 + part_ * .3, dt * 3.0); hint = ""
	if tr.state != "fight" and move != "beaten": dest = HOME; dest_tip = 0; _ease(dt, 1.0); mt = 0; return
	match move:
		"rest":
			if (q.x - at.x) * -turn < -60: turn = -turn
			dest = Vector2(clampf(q.x + 620.0 * turn, 330, 1500), clampf(q.y - 120, 150, 620)); dest_tip = sin(eco.time * .7) * .05; _ease(dt, 1.6)
			if mt > _gap: _choose()
		"roar": _buzz = 1.0; dest = HOME; dest_tip = sin(mt * 9.0) * .07; _ease(dt, 2.5); if mt > 1.7: _go_to("rest"); _gap = .3
		"charge": _rush(dt, sp, q)
		"sweep":
			var tell := warn(); if mt < tell - .28: locked = locked.lerp(q, minf(dt * 5.0, 1))
			if mt < tell: _buzz = mt / tell; dest = locked - _reach(-_arc * .2, turn) * .62; dest_tip = _arc; _ease(dt, 6.0)
			else:
				tip = lerpf(_arc, -_arc, smoothstep(0, 1, (mt - tell) / .28)); if mt - dt < tell: Sfx.play("jet", .9, .9)
				if mt < tell + .30: _slash(sp, 18.0, Vector2(0, 9.0 * signf(_arc) * -turn))
				if mt > tell + .55: _done()
		"rake": _rake(dt, sp)
		"scrap":
			_buzz = 1.0; dest = HOME + Vector2(sin(mt * 22.0) * 26, -60); dest_tip = sin(mt * 15.0) * .10; _ease(dt, 7.0); Game.thump.emit(.12)
			if mt - dt <= .4 and mt > .4:
				for i in 5 + part_ * 2: var x := sp.x if i == 0 else tr.centre.x + tr.rng_x(); var f := tr.spawn("scrap", Vector2(x, tr.centre.y + tr.half.y - .5)); f.fall = .8 + i * .13
			if mt > 1.2: _done()
		"stuck":
			state = "caught"; _buzz = .5 + .5 * sin(mt * 5.0); dest_tip = tip
			if mt > [4.2, 3.6, 3.0][part_] and not climb: state = "cruising"; Sfx.play("creak", .9, .8); Game.thump.emit(.5); _spark = .6; place("burst", tip_at()); _go_to("rest"); _gap = .5
			if climb and tr.line.is_empty(): climb = false          # it let go half way
		"reel": _buzz = .4; dest = Vector2(clampf(at.x, 420, 1420), clampf(at.y, 200, 520)); dest_tip = sin(mt * 6.0) * .16; _ease(dt, 2.2); if mt > 2.1: _go_to("rest"); _gap = .4
		"beaten": dest = HOME; dest_tip = 0; _ease(dt, .8); state = "calm"
func warn() -> float: return float({"charge": [1.0, .84, .70], "sweep": [.90, .76, .64], "rake": [1.0, .95, .82]}[move][part_]) + (.2 if _first else 0.0)          # the first of a string gives a little more
func tell_() -> float: return warn()
func _choose() -> void:
	var l: Array = STRINGS[part_]; var n := rng.randi() % l.size(); if n == _last: n = (n + 1) % l.size()
	_last = n; plan_ = l[n].duplicate(); dodges = 0; _first = true; _next()
func _next() -> void:
	if plan_.is_empty(): state = "cruising"; _go_to("rest"); _gap = [1.0, .8, .6][part_]; return
	var q := paint_px(tr.prey(eco.sub.planar())); _go_to(plan_.pop_front()); blows += 1; locked = q
	if move == "charge": _aim_rush(q)
	if move == "sweep": turn = 1.0 if q.x < at.x - 40 * turn else -1.0; _arc = .42 * (1.0 if q.y < at.y + 250 else -1.0) * turn
	if move == "rake": turn = 1.0 if sp_side() > 0 else -1.0; Sfx.play("creak", 1.0, .6)
func _done() -> void:
	_first = false; if _over_: _reel()
	else: _next()
func sp_side() -> float: return eco.sub.planar().x - tr.centre.x
func _aim_rush(q: Vector2) -> void: mt = 0; struck = false; locked = q; from = at; turn = 1.0 if q.x < at.x - 40 * turn else -1.0; state = "charging"; Sfx.play("whale", .5, 1.6)

func _rush(dt: float, sp: Vector2, q: Vector2) -> void:
	var tell := warn(); if mt < tell - .30: locked = locked.lerp(q, minf(dt * 9.0, 1))
	var a := clampf(-asin(clampf((locked.y - 320.0 - 252.0) / 1184.0, -.9, .9)) * turn, -.30, .30); var way := _reach(a, turn).normalized(); var home_ := locked - _reach(a, turn)
	if mt < tell: var k := 1.0 - exp(-dt * 5.0); at = at.lerp(home_ - way * 330.0, k); tip = lerpf(tip, a, k); _buzz = mt / tell; from = at; return
	var k := smoothstep(0, 1, (mt - tell) / .34); var was := at; at = from.lerp(home_ + way * 190.0, k); tip = lerpf(tip, a, k); if mt - dt < tell: Sfx.play("jet", 1.0, .7); Game.thump.emit(.5)
	if mt < tell + .44:
		if at.distance_to(was) > 2.0: _slash(sp, 24.0, way * 9.0 * Vector2(1, -1))
		var e := on("fish", TIP); var j := on("fish", JAW)
		for i in 3: if i != snag: var m: Vector2 = MARKS.values()[i]; if Geometry2D.get_closest_point_to_segment(m, e, e.lerp(j, .24)).distance_to(m) < NEAR: _jam(i, way); return
	if mt > tell + .62: _done()
func _slash(sp: Vector2, d: float, push: Vector2) -> void:
	if struck: return
	var q := paint_px(sp); var gap := Geometry2D.get_closest_point_to_segment(q, tip_at(), on("fish", JAW)).distance_to(q) - float(eco.sub.rig.radius) * ppm - 30.0
	if gap < 0: struck = true; tr.hurt(d, push)
	elif gap < 190.0 and eco.sub.dash_t > -.12 and eco.sub.safe > 0: struck = true; tr.slipped()          # out of its way by a hair counts
## The saw goes along the ground from one side to the other and throws the yard up behind it. Over it, or through it.
func front() -> float: return tr.centre.x + turn * (tr.half.x + 4.0) - turn * RAKE * maxf(mt - warn(), 0.0)
func ground() -> float: return tr.centre.y - tr.half.y + 2.0
func _rake(dt: float, sp: Vector2) -> void:
	var tell := warn(); var a := -.20 * turn; var x := front(); var home_ := paint_px(Vector2(x, ground())) - _reach(a, turn); var k := 1.0 - exp(-dt * (6.0 if mt < tell else 22.0)); at = at.lerp(home_, k); tip = lerpf(tip, a, k); _buzz = 1.0; from = at
	if mt < tell: return
	if mt - dt < tell: Sfx.play("jet", 1.0, .5); Sfx.play("rumble", .8, 1.1)
	Game.thump.emit(.18); for i in 3: var u := randf(); var w := Vector2(x + turn * randf_range(0, 2.5), ground() + u * u * PILE); Fx.keep._burst(w, 4, .55, Color(.34, .27, .15, .85 - u * .4), Vector2(.35, 1.1), 7.0, 2); if i == 0: Fx.keep._burst(w, 3, .4, Color(1, .62, .22, .95), Vector2(.10, .26), 13.0, 2)
	if not _hit and absf(sp.x - x - turn * .8) < 2.0 and sp.y < ground() + PILE: _hit = true; tr.hurt(20.0, Vector2(-turn * 7.0, 9.0))
	if absf(x - tr.centre.x) > tr.half.x + 6.0: _done()
## It has run into a wreck: that is what the wrecks are for.
func _jam(i: int, way: Vector2) -> void:
	var m: String = MARKS.keys()[i]; if not broken & (1 << i): _wreck[m] = {"v": way * 260.0 + Vector2(0, -160), "w": .7 * signf(way.x + .01), "p": bits[_piece(m)].pv, "a": 0.0}
	var e := on("fish", TIP); var j := on("fish", JAW); bite = clampf((Geometry2D.get_closest_point_to_segment(MARKS[m], e, j) - e).length() / maxf(e.distance_to(j), 1.0), .06, .55); broken |= 1 << i; snag = i; plan_.clear(); dodges = 0; climb = false; _spark = 1.0; place("burst", MARKS[m]); wedge = m; state = "caught"; _go_to("stuck")
	Sfx.play("thud", 1.0, .5); Sfx.play("creak", 1.0, .7); Game.thump.emit(1.0); tr.main.freeze(110); tr.say(world(MARKS[m]), "Stuck!"); for k in 6: Game.puff.emit(world(MARKS[m]) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-1.5, 1.5)), 1.0)

## Its warnings, drawn where they will fall.
func signs(h: Hud, S: Callable, m: float) -> void:
	if move == "charge" and mt < warn():
		var set_ := mt > warn() - .30; var c := Color(1, .85, .5, .8) if set_ else Color(Style.RED, .5); var a := clampf(-asin(clampf((locked.y - 572.0) / 1184.0, -.9, .9)) * turn, -.30, .30); var way := _reach(a, turn).normalized(); var n := way.orthogonal() * 52.0; var o := locked - way * 900.0; var e := locked + way * 330.0
		h.draw_colored_polygon(PackedVector2Array([S.call(world(o + n)), S.call(world(e + n)), S.call(world(e - n)), S.call(world(o - n))]), Color(c, .22)); h.draw_line(S.call(world(o + n)), S.call(world(e + n)), c, 3); h.draw_line(S.call(world(o - n)), S.call(world(e - n)), c, 3)
		for i in 3: if i != snag: var w: Vector2 = S.call(world(MARKS.values()[i])); for k in 4: h.draw_arc(w, 2.6 * m, k * PI * .5 + .35, k * PI * .5 + 1.2, 8, Color(Style.AMBER, .75), 4)          # what would hold it
	if move == "sweep" and mt < warn():
		var o: Vector2 = locked - _reach(-_arc * .2, turn) * .62; var c := S.call(world(o)) as Vector2; var pts := PackedVector2Array([c])
		for i in 11: pts.append(S.call(world(o + _reach(lerpf(_arc, -_arc, i / 10.0), turn))))
		h.draw_colored_polygon(pts, Color(1, .4, .25, .16 + .12 * mt)); h.draw_polyline(pts.slice(1), Color(Style.RED, .9), 4)
	if move == "rake" and mt < warn():
		var y0: float = ground(); var a: Vector2 = S.call(Vector2(tr.centre.x - tr.half.x, y0 + PILE)); var b: Vector2 = S.call(Vector2(tr.centre.x + tr.half.x, y0 - 2.0)); h.draw_rect(Rect2(a, b - a), Color(1, .4, .25, .10 + .10 * mt)); h.draw_line(a, Vector2(b.x, a.y), Color(Style.RED, .8), 3)
		for i in 5: var p: Vector2 = S.call(Vector2(tr.centre.x + turn * (tr.half.x - 4.0 - i * 4.0 - fmod(mt * 14.0, 4.0)), y0 + 3.0)); h.draw_line(p, p + Vector2(turn, -1) * 22, Color(Style.RED, .8), 5); h.draw_line(p, p + Vector2(turn, 1) * 22, Color(Style.RED, .8), 5)
	Giant.plate(h, "The Breaker", {"stuck": "stuck fast", "reel": "it overran"}.get(move, ""), hp / FULL, move in ["stuck", "reel"])
