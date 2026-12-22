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
	if not freed: wedge = m; from = at; _enter("caught"); Game.toast.emit("Its saw is stuck fast", "info")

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
	if not loose: var slip := MARKS[wedge] as Vector2 - on("fish", Vector2(150, 560)); at += slip * minf(dt * 6.0, 1.0)
	bends("fish", [[Vector2(1600, 200), Vector2(1, -.1), 90.0, sway * .10], [Vector2(1450, 235), Vector2(1, -.1), 240.0, sin(g * 1.3 * swim - .8) * .055], [Vector2(1400, 370), Vector2(1, .55), 260.0, sin(g * .9) * .07 - .02, 260.0], [Vector2(860, 395), Vector2(-1, .2), 120.0, saw + wob, 300.0]])
	bends("fin_far", [[Vector2(980, 250), Vector2(-1, -.45), 240.0, sin(g * .9 + .5) * .08]])
	pos = Vector3(world(at).x, world(at).y, -3.2); position = pos; frame = centre + Vector2((at.x - HOME.x) / ppm * .25, 0) - world(at)
	bits.burst.n.visible = _spark > .02; if _spark > .02: var sk := minf(_spark, 1.0); place("burst", bits.burst.x.origin, 0, 1, 1.0 + (1.0 - sk) * 1.3); bits.burst.m.set_shader_parameter("gone", 1.0 - sk)
	for m in _wreck:
		var b: Dictionary = _wreck[m]; var k := _piece(m); if not bits[k].n.visible: continue
		b.v.y += 150.0 * dt; b.v *= 1.0 - dt * .7; b.p += b.v * dt; b.a += b.w * dt; place(k, b.p, b.a); if b.p.y > 1250: bits[k].n.visible = false
	param(["fish", "fin_far"], "flush", flush)

# ------------------------------------------------------------ the end of a trench dive: three stages, and it is worn down, never killed
const FULL := 165.0
var tr: Trench
var hp := FULL
var part_ := 0                               # stage: 0, 1, 2
var move := "rest"
var mt := 0.0
var _left := 0                               # charges still to come in this rush
var _last := ""
var _arc := 0.0                              # sweep: where the saw starts, as an angle
var _gap := 1.0

func challenge(t_: Trench) -> void:
	tr = t_; if tr == null: return
	broken = 0; freed = false; _wreck.clear(); _show(); for m in MARKS: place(_piece(m), bits[_piece(m)].pv)
	hp = FULL; part_ = 0; at = HOME; tip = 0.0; turn = 1.0; state = "cruising"; _go_to("rest"); _gap = 1.6; temper = 0; trust = 0
## Back to what the company remembers.
func recall() -> void:
	tr = null; broken = int(Game.p.flags.get("yard", 0)); freed = Game.p.flags.get("saw_freed", false); _wreck.clear(); _show(); for m in MARKS: place(_piece(m), bits[_piece(m)].pv); state = "calm" if freed else "cruising"; at = HOME; t = 0
func soft() -> float: return 2.0 if move == "stuck" else .6
func wound(d: float) -> void:
	if move == "beaten" or move == "roar": return
	hp -= d * soft(); flush = 1.0; Sfx.play("claw", .3, .8); var st := 0 if hp > FULL * .66 else (1 if hp > FULL * .33 else 2)
	if hp <= 0: hp = 0; _go_to("beaten"); state = "calm"; tr.state = "won"; tr.clock = 0; Sfx.play("whale", 1.0, .8); Game.thump.emit(.8); tr.main.hud.announce("It lets you pass"); for f in tr.foes: f.gone = true; f.queue_free()
	elif st > part_: part_ = st; state = "cruising"; _go_to("roar"); Sfx.play("whale", 1.0, 1.4); Game.thump.emit(1.0); tr.main.sub.hull = minf(tr.main.sub.hull + 18.0, 100.0); tr.say(tr.main.sub.planar(), "Hull +18"); tr.summon(["ram"] if st == 1 else ["collector", "ram"])
func _go_to(m: String) -> void: move = m; mt = 0.0; struck = false
## "body" can be hurt, "saw" turns everything aside.
func body_at(p: Vector2, r: float) -> String:
	var q := paint_px(p); var k := r * ppm; var a := on("fish", JAW); var b := on("fish", Vector2(1480, 330))
	if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < 95.0 + k: return "body"
	return "saw" if Geometry2D.get_closest_point_to_segment(q, a, tip_at()).distance_to(q) < 26.0 + k else ""

func _bout(dt: float, sp: Vector2) -> void:
	mt += dt; var q := paint_px(sp); _buzz = 0.0; _spark = move_toward(_spark, 0, dt * 1.5); flush = move_toward(flush, .15 + part_ * .3, dt * 3.0); hint = ""
	if tr.state != "fight" and move != "beaten": dest = HOME; dest_tip = 0; _ease(dt, 1.0); mt = 0; return
	match move:
		"rest":
			if (q.x - at.x) * -turn < -60: turn = -turn
			dest = Vector2(clampf(q.x + 620.0 * turn, 330, 1500), clampf(q.y - 120, 150, 620)); dest_tip = sin(eco.time * .7) * .05; _ease(dt, 1.1)
			if mt > _gap: _choose(q)
		"roar": _buzz = 1.0; dest = HOME; dest_tip = sin(mt * 9.0) * .07; _ease(dt, 2.5); if mt > 1.8: _go_to("rest"); _gap = .8
		"charge": _rush(dt, sp, q)
		"sweep":
			var tell: float = [1.0, .85, .7][part_]; var to: Vector2 = locked
			if mt < tell: _buzz = mt / tell; dest = to - _reach(-_arc * .2, turn) * .62; dest_tip = _arc; _ease(dt, 5.0)
			else:
				tip = lerpf(_arc, -_arc, smoothstep(0, 1, (mt - tell) / .30)); if mt - dt < tell: Sfx.play("jet", .9, .9)
				if mt < tell + .32: _slash(sp, q, 18.0, Vector2(0, 9.0 * signf(_arc) * -turn))
				if mt > tell + .75: _end_move()
		"scrap":
			_buzz = 1.0; dest = HOME + Vector2(sin(mt * 22.0) * 26, -60); dest_tip = sin(mt * 15.0) * .10; _ease(dt, 7.0); Game.thump.emit(.12)
			if mt - dt <= .5 and mt > .5:
				for i in 5 + part_ * 2: var x := sp.x if i == 0 else tr.centre.x + tr.rng_x(); var f := tr.spawn("scrap", Vector2(x, tr.centre.y + tr.half.y - .5)); f.fall = .9 + i * .16
			if mt > 1.5: _end_move()
		"stuck":
			state = "caught"; _buzz = .5 + .5 * sin(mt * 5.0); dest_tip = tip
			if mt > 4.4: state = "cruising"; Sfx.play("creak", .9, .8); Game.thump.emit(.5); _spark = .6; place("burst", tip_at()); _go_to("rest"); _gap = .7
		"beaten": dest = HOME; dest_tip = 0; _ease(dt, .8); state = "calm"
func _end_move() -> void: state = "cruising"; _go_to("rest"); _gap = [1.3, 1.0, .75][part_]
func _choose(q: Vector2) -> void:
	var l: Array = ["charge", "charge", "sweep"] if part_ == 0 else ["charge", "charge", "sweep", "scrap"]; l = l.filter(func(k): return k != _last or k == "charge"); var k: String = l[rng.randi() % l.size()]; if broken == 7 and _last != "scrap" and tr.foes.filter(func(f): return f.kind == "scrap").is_empty(): k = "scrap"
	_last = k; _go_to(k); locked = q
	if k == "charge": _left = 1 + part_; _aim_rush(q)
	if k == "sweep": _arc = .42 * (1.0 if q.y < at.y + 250 else -1.0) * turn
func _aim_rush(q: Vector2) -> void: mt = 0; struck = false; locked = q; from = at; turn = 1.0 if q.x < at.x - 40 * turn else -1.0; state = "charging"; Sfx.play("whale", .5, 1.6)
func tell_() -> float: return [1.25, 1.05, .85][part_]

func _rush(dt: float, sp: Vector2, q: Vector2) -> void:
	var tell := tell_(); if mt < tell - .32: locked = locked.lerp(q, minf(dt * 9.0, 1))
	var a := clampf(-asin(clampf((locked.y - 320.0 - 252.0) / 1184.0, -.9, .9)) * turn, -.30, .30); var way := _reach(a, turn).normalized(); var home_ := locked - _reach(a, turn)
	if mt < tell: var k := 1.0 - exp(-dt * 4.5); at = at.lerp(home_ - way * 330.0, k); tip = lerpf(tip, a, k); _buzz = mt / tell; from = at; return
	var k := smoothstep(0, 1, (mt - tell) / .38); var was := at; at = from.lerp(home_ + way * 190.0, k); tip = lerpf(tip, a, k); if mt - dt < tell: Sfx.play("jet", 1.0, .7); Game.thump.emit(.5)
	if mt < tell + .48:
		if at.distance_to(was) > 2.0: _slash(sp, q, 24.0, way * 9.0 * Vector2(1, -1))
		var e := on("fish", TIP); var j := on("fish", JAW)
		for i in 3: if not broken & (1 << i): var m: Vector2 = MARKS.values()[i]; if Geometry2D.get_closest_point_to_segment(m, e, e.lerp(j, .55)).distance_to(m) < NEAR: _jam(i, way); return
	if mt > tell + .9:
		_left -= 1
		if _left > 0: _aim_rush(q)
		else: _end_move()
func _slash(sp: Vector2, q: Vector2, d: float, push: Vector2) -> void:
	var near_ := Geometry2D.get_closest_point_to_segment(q, tip_at(), on("fish", JAW)); if not struck and near_.distance_to(q) < float(eco.sub.rig.radius) * ppm + 30.0: struck = true; tr.hurt(d, push)
## It has run into a wreck: that is what the wrecks are for.
func _jam(i: int, way: Vector2) -> void:
	var m: String = MARKS.keys()[i]; broken |= 1 << i; _wreck[m] = {"v": way * 260.0 + Vector2(0, -160), "w": .7 * signf(way.x + .01), "p": bits[_piece(m)].pv, "a": 0.0}; _spark = 1.0; place("burst", MARKS[m]); wedge = m; state = "caught"; _go_to("stuck")
	Sfx.play("thud", 1.0, .5); Sfx.play("creak", 1.0, .7); Game.thump.emit(1.0); tr.main.freeze(110); tr.say(world(MARKS[m]), "Stuck! Hit it now"); for k in 6: Game.puff.emit(world(MARKS[m]) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-1.5, 1.5)), 1.0)

## Its warnings, drawn where they will fall.
func signs(h: Hud, S: Callable, m: float) -> void:
	if move == "charge" and mt < tell_():
		var set_ := mt > tell_() - .32; var c := Color(1, .85, .5, .8) if set_ else Color(Style.RED, .5); var a := clampf(-asin(clampf((locked.y - 572.0) / 1184.0, -.9, .9)) * turn, -.30, .30); var way := _reach(a, turn).normalized(); var n := way.orthogonal() * 52.0; var o := locked - way * 900.0; var e := locked + way * 330.0
		h.draw_colored_polygon(PackedVector2Array([S.call(world(o + n)), S.call(world(e + n)), S.call(world(e - n)), S.call(world(o - n))]), Color(c, .22)); h.draw_line(S.call(world(o + n)), S.call(world(e + n)), c, 3); h.draw_line(S.call(world(o - n)), S.call(world(e - n)), c, 3)
	if move == "sweep" and mt < [1.0, .85, .7][part_]:
		var o: Vector2 = locked - _reach(-_arc * .2, turn) * .62; var c := S.call(world(o)) as Vector2; var pts := PackedVector2Array([c])
		for i in 11: pts.append(S.call(world(o + _reach(lerpf(_arc, -_arc, i / 10.0), turn))))
		h.draw_colored_polygon(pts, Color(1, .4, .25, .16 + .12 * mt)); h.draw_polyline(pts.slice(1), Color(Style.RED, .9), 4)
	var w := 720.0; var x := (h.size.x - w) * .5; h.plate(Rect2(x, 24, w, 62)); h.txt(Vector2(x + 20, 50), "The Breaker" + ("   stuck fast" if move == "stuck" else ""), 22, Style.AMBER if move == "stuck" else Style.TEXT); h.draw_rect(Rect2(x + 20, 60, w - 40, 14), Color(.03, .12, .20)); h.draw_rect(Rect2(x + 20, 60, (w - 40) * hp / FULL, 14), Style.AMBER if move == "stuck" else Style.RED)
	for i in [1, 2]: h.draw_rect(Rect2(x + 20 + (w - 40) * i / 3.0 - 2, 58, 4, 18), Color(.03, .10, .22))
