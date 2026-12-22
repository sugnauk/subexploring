class_name Trench
extends Node3D
## The trench dive: a run of one-screen rooms (the painted places, shuffled), a fight in each, a choice after each, the great sawfish at the end.
## Everything on the dive belongs to the dive: Game.p is a copy while it lasts and only the pay comes home.
##
## Three things break a machine: arc bolts (steady), the dash (through it), and the harpoon, which turns one machine into a weapon against the rest.
## Sonar stuns what is close and sends shots back.

const ROOMS := {"kelp": [Vector2(645, -16.4), "The Kelp Cathedral"], "trees": [Vector2(806, -25.9), "The Coral Trees"], "cavern": [Vector2(715, -59), "Echo Caverns"], "liner": [Vector2(625, -149.2), "The Andromeda, saloon"], "boiler": [Vector2(672, -157.5), "The Andromeda, boiler room"], "hold": [Vector2(718, -158.2), "The Andromeda, engine hold"], "orchard": [Vector2(1338, -480.5), "The Glass Orchard"]}
const YARD := Vector2(503, -88)
const COUNT := 5                                   # rooms, the last of them the boss
const GIFTS := {
	"wake": ["Dash", "Boiling Wake", "Your dash leaves a scalding trail that hurts machines"],
	"ramrod": ["Dash", "Iron Nose", "Dashing through a machine hurts it twice as much"],
	"cell": ["Dash", "Fourth Cell", "One more dash, and they come back faster"],
	"slip": ["Dash", "Cold Blood", "Slip a shot with a dash and the next five bolts hit three times as hard"],
	"heavy": ["Harpoon", "Heavy Hand", "Thrown machines hit half as hard again"],
	"bomb": ["Harpoon", "Short Fuse", "Whatever you throw explodes where it lands"],
	"reel": ["Harpoon", "Long Line", "The harpoon reaches further and flies faster"],
	"leech": ["Harpoon", "Scavenger", "Breaking a machine by throwing repairs 4 hull"],
	"clap": ["Sonar", "Thunderclap", "The pulse hurts whatever it stuns"],
	"mirror": ["Sonar", "Bright Mirror", "Returned shots split in three"],
	"quick": ["Sonar", "Quick Ear", "Sonar is ready again in half the time"],
	"twin": ["Arc", "Twin Arc", "Two bolts instead of one"],
	"chain": ["Arc", "Chain Arc", "Bolts jump to a second machine"],
	"hot": ["Arc", "Hot Arc", "Bolts hit half as hard again"],
	"plate": ["Hull", "Double Plate", "Every blow costs a quarter less hull"]}
const DOORS := {"Dash": Style.CYAN, "Harpoon": Style.AMBER, "Sonar": Style.TEAL, "Arc": Color("7db8ff"), "Repairs": Color("ff8f6a"), "Treasure": Color("ffd76a")}
const WAVES := [
	[["collector", "collector"], ["ram", "collector"]],
	[["ram", "ram", "collector"], ["layer", "collector", "collector"]],
	[["bulwark", "collector", "collector"], ["layer", "ram", "ram"], ["bulwark", "ram"]],
	[["bulwark", "layer", "collector"], ["ram", "ram", "ram", "collector"], ["bulwark", "bulwark", "collector"]]]

var main: Node
var on := false
var room := 0
var route: Array = []
var centre := Vector2.ZERO
var half := Vector2(18.4, 9.8)
var foes: Array[Foe] = []
var shots: Array = []
var gifts: Array = []
var boss: Breaker
var state := ""                # sink, fight, prize, doors, won
var clock := 0.0
var waves: Array = []
var coming: Array = []         # [kind, at, seconds]
var doors: Array = []          # [at, reward, node]
var prize := ""                # what this room gives
var offer: Array = []
var line := {}                 # the harpoon: {at, vel, foe, back, t}
var pay := 0
var broken := 0
var secs := 0.0
var result := {}
var fade := 0.0
var _was: Dictionary
var _gun := 0.0
var _sharp := 0
var _wakes: Array = []
var _said: Array = []
var _then := Callable()

func has(k: String) -> bool: return k in gifts
func inside(p: Vector2, r: float) -> bool: return absf(p.x - centre.x) < half.x - r and absf(p.y - centre.y) < half.y - r
func slam() -> float: return 13.0 * (1.5 if has("heavy") else 1.0)
func cut() -> float: return 5.0 * (2.0 if has("ramrod") else 1.0)
func bolt() -> float: return 1.0 * (1.5 if has("hot") else 1.0)
func say(p: Vector2, t: String) -> void: main.hud.pop(p + Vector2(0, 1.8), t)

# ------------------------------------------------------------ the dive
func start() -> void:
	if on: return
	_was = Game.p; Game.p = _was.duplicate(true); Game.trial = true; Game.p.sub = "minnow"; Game.p.upgrades = []; Game.p.perks = {}; Game.p.hold = []; Game.p.picks = 0
	on = true; get_tree().paused = false; main.calls.clear(); main.story.quiet(); main.screens.close(); gifts.clear(); pay = 0; broken = 0; secs = 0; result = {}; room = -1; route = ROOMS.keys(); route.shuffle(); route = route.slice(0, COUNT - 1); prize = "any"
	main._place_sub(main.sub.planar()); main.sub.docked = false; main.sub.control = true; main.playing = true; tune(); fade = 1.0; _arrive()

func from_title() -> void:
	if Game.has_save(): Game.load_save()
	main.begin(); start()

func tune() -> void:
	var d: Dictionary = main.sub.def; d.max_depth = 99999.0; d.heat = true; d.o2_use = 0.0; d.thrust = float(Data.subs.minnow.thrust) * 1.5; d.turn = float(Data.subs.minnow.turn) * 1.7; d.dash = 4 if has("cell") else 3; d.dash_rate = 1.15 if has("cell") else .8; d.tough = .75 if has("plate") else 1.0

func sink(then: Callable) -> void: state = "sink"; clock = 0; _then = then; main.sub.safe = 9.0; _line_off(); Sfx.play("jet", .7, .6)
func _arrive() -> void:
	room += 1; _clear(); var last := room == COUNT - 1; centre = YARD if last else ROOMS[route[room]][0]; half = Vector2(27, 14.5) if last else Vector2(18.4, 9.8)
	var s: Submarine = main.sub; var p := _free(centre + Vector2(-half.x + 4.0, 0), 1.8); s.position = Vector3(p.x, p.y, 0); s.linear_velocity = Vector3(9, 0, 0); s.rotation = Vector3.ZERO; s.face_dir = 1; s.facing = 1; s.reset_physics_interpolation(); s.dashes = s.def.dash; s.safe = 1.6; main._last = p
	main._cam = centre; main._size = cam_size(); main._look = Vector2.ZERO; main.eco.update_sites(centre); main.stream.update_view(centre, main.view.half(), true); main.hud.toasts.clear(); main.hud.announce("The Breakers' Shelf" if last else ROOMS[route[room]][1])
	state = "land"; clock = 0
	if last:
		for a in main.eco.active: if a is Breaker: boss = a
		if boss: boss.challenge(self)
	else: waves = WAVES[room].duplicate(true); waves.shuffle(); waves = waves.slice(0, 2 if room < 2 else 3)

func cam_size() -> float: return 31.0 if room == COUNT - 1 else 22.0
func cam(p: Vector2) -> Vector2: return centre + (p - centre) * (Vector2(.22, .12) if room == COUNT - 1 else Vector2(.05, .03))

func _clear() -> void:
	for f in foes: if is_instance_valid(f): f.queue_free()
	for b in shots: b.node.queue_free()
	for d in doors: d[2].queue_free()
	foes.clear(); shots.clear(); doors.clear(); coming.clear(); _wakes.clear(); _said.clear(); line = {}

func _free(p: Vector2, room_: float) -> Vector2:
	for i in 80: var q := p + Vector2.from_angle(i * 2.4) * sqrt(float(i)) * .8; if inside(q, 1.5) and main.stream.clearance(q) > room_: return q
	return centre
func _anywhere(far: float) -> Vector2:
	var sp: Vector2 = main.sub.planar()
	for i in 60: var q := centre + Vector2(randf_range(-1, 1) * (half.x - 2.5), randf_range(-1, 1) * (half.y - 2.5)); if main.stream.clearance(q) > 1.9 and q.distance_to(sp) > far * (1.0 - i / 90.0): return q
	return _free(centre, 1.6)

func rng_x() -> float: return randf_range(-1, 1) * (half.x - 3.0)
func spawn(k: String, p: Vector2) -> Foe: var f := Foe.new(); add_child(f); f.setup(self, k, p); foes.append(f); return f
func summon(list: Array) -> void: for k in list: coming.append([k, _anywhere(11.0), 1.0 + randf() * .5])

## Never more than two at once: the rest circle and wait their turn.
func may_strike(_f: Foe) -> bool: return state == "fight" and foes.filter(func(o): return o.alive() and o.busy()).size() < (1 if room == 0 or boss else 2)

# ------------------------------------------------------------ each moment
func step(dt: float) -> void:
	if not on: return
	clock += dt; var s: Submarine = main.sub; s.battery = s.def.battery; s.oxygen = 100.0; _gun -= dt; var pos := s.planar(); _curtain(s)
	match state:
		"sink":
			fade = minf(clock / .45, 1.0); s.linear_velocity = s.linear_velocity.lerp(Vector3(6, -3, 0), dt * 4.0)
			if clock > .5: _then.call()
			return
		"land":
			fade = 1.0 if clock < .25 else maxf(1.0 - (clock - .25) / .6, 0)
			if clock > 1.0: state = "fight"; clock = 0; fade = 0; if boss == null: summon(waves.pop_front())
		"fight":
			secs += dt
			if boss == null and coming.is_empty() and not foes.any(func(f): return f.alive()):
				if waves.size(): summon(waves.pop_front())
				else: _won_room()
		"prize": if clock > .8: _give()
		"doors":
			for d in doors: if pos.distance_to(d[0]) < 2.6: prize = d[1]; Sfx.play("discover", .6, 1.3); sink(_arrive); return
		"won": if clock > 4.5: finish(true); return
	for c in coming: c[2] -= dt; if fmod(c[2], .12) < dt: Fx.keep._burst(c[1], 3, .8, Color(1, .6, .4, .8), Vector2(.2, .5), 2.5, 0)
	for c in coming.filter(func(q): return q[2] <= 0): spawn(c[0], c[1]); Sfx.play("creak", .4, 1.6); Game.puff.emit(c[1], .6)
	coming = coming.filter(func(q): return q[2] > 0)
	for f in foes.duplicate(): if is_instance_valid(f): f.step(dt)
	_sweep(); _harpoon(dt, pos); _shots(dt, pos); _trail(dt, s); _sweep()
	if s.control and main.screens.current == "":
		if Input.is_action_pressed("primary") and _gun <= 0 and line.get("foe") == null: shoot()
		if Input.is_action_just_pressed("secondary"): hook()

func _sweep() -> void:
	foes.assign(foes.filter(func(f): return is_instance_valid(f) and not f.gone))
	var c = line.get("foe"); if line.has("foe") and typeof(c) == TYPE_OBJECT and (not is_instance_valid(c) or c.gone): line = {}          # whatever was on the line is no more

## The room ends in a wall of rising current.
func _curtain(s: Submarine) -> void:
	var d := s.planar() - centre; var o := Vector2(maxf(absf(d.x) - half.x + 1.4, 0) * -signf(d.x), maxf(absf(d.y) - half.y + 1.0, 0) * -signf(d.y)); if o != Vector2.ZERO: s.linear_velocity += Vector3(o.x, o.y, 0) * .9; s.linear_velocity *= .96

func _won_room() -> void:
	state = "prize"; clock = 0; for f in foes: if f.kind == "mine": f.gone = true; f.queue_free()
	for b in shots: b.t = 9.0
	pay += 120 + room * 60; Sfx.play("rare", .8); Game.thump.emit(.2)
func _give() -> void:
	var s: Submarine = main.sub
	match prize:
		"Repairs": s.hull = minf(s.hull + 40.0, 100.0); say(s.planar(), "Hull +40"); _open_doors(); return
		"Treasure": pay += 500; say(s.planar(), "+500 cr"); Sfx.play("coin"); _open_doors(); return
	var all: Array = GIFTS.keys().filter(func(k): return not has(k)); all.shuffle(); var mine_: Array = all.filter(func(k): return GIFTS[k][0] == prize); offer = mine_.slice(0, 2)
	for k in all: if offer.size() < 3 and not k in offer: offer.append(k)
	state = "choose"; main.pause_with("boon")
func take(k: String) -> void:
	gifts.append(k); tune(); main.sub.dashes = main.sub.def.dash; if k == "plate": main.sub.hull = minf(main.sub.hull + 20, 100)
	Sfx.play("discover", .8); main.resume(); _open_doors()
func _open_doors() -> void:
	state = "doors"; clock = 0; if room == COUNT - 2: _door(centre + Vector2(half.x - 4.0, 0), "The sawfish"); return
	var l: Array = DOORS.keys(); l.shuffle(); if main.sub.hull < 55 and not "Repairs" in l.slice(0, 2): l.push_front("Repairs")
	for i in 2: _door(centre + Vector2(half.x - 4.0, 4.6 - i * 9.2), l[i])
func _door(p: Vector2, what: String) -> void:
	var at := _free(p, 1.8); var n: Node3D = (load("res://models/play_gate.glb") as PackedScene).instantiate(); add_child(n); n.position = Vector3(at.x, at.y, 0); n.rotation.y = .7; n.scale = Vector3.ONE * .85
	for q in n.find_children("*", "MeshInstance3D", true, false): q.material_override = WorldStream._mat("kit", {"glow": 1.4} if q.name == "Lamps" else {}); q.extra_cull_margin = 10
	doors.append([at, what, n]); Game.puff.emit(at, .8)

func killed(f: Foe) -> void:
	broken += 1; pay += 15; if f.thrown > 0 or f.held: if has("leech"): main.sub.hull = minf(main.sub.hull + 4, 100); say(main.sub.planar(), "+4 hull")
	if line.get("foe") == f: line = {}
	main.sub.dashes = minf(main.sub.dashes + .5, main.sub.def.dash)

## What hurts the boat: a breath of safety follows, so nothing hits twice.
func hurt(a: float, push: Vector2) -> void:
	var s: Submarine = main.sub; if s.safe > 0 or state != "fight": return
	s.hurt(a, "collision"); s.safe = .7; s.linear_velocity += Vector3(push.x, push.y, 0); Game.thump.emit(.6); main.freeze(80); Sfx.play("slap", .8, .7)

func fall() -> void: finish(false)
func finish(won: bool) -> void:
	if not on: return
	if won: pay += 3000
	result = {"won": won, "room": room + 1, "broken": broken, "gifts": gifts.duplicate(), "pay": pay, "secs": int(secs)}; on = false; state = ""; fade = 0; _clear(); boss = null
	Game.p = _was; Game.trial = false
	for a in main.eco.active: if a is Breaker: a.recall()
	Game.p.money += pay; var t: Dictionary = Game.p.trench; t.dives = int(t.dives) + 1; t.wins = int(t.wins) + int(won); t.best = maxi(int(t.best), room + 1); main.calls.wait = 6.0; Engine.time_scale = 1.0
	main._place_sub(main.HARBOUR); main._cam = main.HARBOUR; main.dock(true); main.screens.open("trench"); Sfx.play("rare" if won else "creak", .8)

# ------------------------------------------------------------ bolts, shots, blasts
func shoot() -> void:
	var s: Submarine = main.sub; _gun = .18; var from := s.nose(); var d: Vector2 = (main.aim - s.planar()).normalized(); var best := .20
	for q in foes: var e: Vector2 = q.at + q.vel * (q.at.distance_to(from) / 38.0) - from; if q.alive() and absf(d.angle_to(e)) < best and e.length() < 26: best = absf(d.angle_to(e)); d = e.normalized()
	if signf(d.x) != s.face_dir and absf(d.x) > .3 and absf(s.throttle.x) < .2: s.face_dir = int(signf(d.x))
	from = s.planar() + d * 1.9; var k := bolt(); if _sharp > 0: _sharp -= 1; k *= 3.0
	for o: float in ([-.35, .35] if has("twin") else [0.0]): fire(from + d.orthogonal() * o, d * 38.0, false, k)
	Sfx.play("squid", .13, 2.6)
func fire(at: Vector2, v: Vector2, foe: bool, dmg: float) -> void:
	var big := not foe and dmg > 2.0; var h := Submarine.halo(Color(1, .30, .16) if foe else (Color(1, .85, .4) if big else Color(.35, .95, 1.0)), 1.9 if foe or big else 1.3); h.scale = Vector3(1.0 if foe else 1.9, 1.0 if foe else .5, 1); h.rotation.z = v.angle(); h.position = Vector3(at.x, at.y, .8); add_child(h); shots.append({"at": at, "vel": v, "foe": foe, "dmg": dmg, "t": 0.0, "node": h, "slip": false}); if foe: Sfx.play("squid", .3, 1.7)
func _shots(dt: float, pos: Vector2) -> void:
	var s: Submarine = main.sub
	for b in shots.duplicate():
		if b.t > 3.0: continue
		b.t += dt; b.at += b.vel * dt; b.node.position = Vector3(b.at.x, b.at.y, .8)
		if main.stream.clearance(b.at) < 0 or not inside(b.at, -.5): b.t = 9.0; Game.puff.emit(b.at, .2); continue
		if b.foe:
			var h = line.get("foe"); if is_instance_valid(h) and not h.gone and h.held and h.at.distance_to(b.at) < h.radius() + .3: b.t = 9.0; h.hit(3.0); Sfx.play("claw", .5); continue         # a shield, of a kind
			var q: Vector2 = (b.at - pos).rotated(-s.rotation.z); if absf(q.x) > s.rig.length * .5 or absf(q.y) > s.rig.radius: continue
			if s.dash_t > -.2:
				if not b.slip: b.slip = true; s.dashes = minf(s.dashes + .5, s.def.dash); say(pos, "Slipped"); Sfx.play("coin", .4, 1.8); if has("slip"): _sharp = 5
			elif s.safe <= 0: b.t = 9.0; hurt(b.dmg, b.vel * .25)
			continue
		if boss: var w := boss.body_at(b.at, .3); if w != "": b.t = 9.0; if w == "body": strike_boss(b.dmg, b.at, false)
		if b.t > 3.0: continue
		for f in foes:
			if f.gone or f.kind == "scrap" or f.held or f.at.distance_to(b.at) > f.radius() + .3: continue
			b.t = 9.0; if f.blocks(b.vel.normalized()): Sfx.play("claw", .3, 2.2); Fx.keep._burst(b.at, 4, .3, Color(1, .9, .6), Vector2(.12, .25), 5.0, 0); break
			f.hit(b.dmg, b.vel * .05)
			if has("chain") and not b.get("jump", false):
				for o in foes: if o != f and o.alive() and o.at.distance_to(f.at) < 9.0: fire(f.at + (o.at - f.at).normalized() * (f.radius() + .6), (o.at - f.at).normalized() * 38.0, false, b.dmg * .6); shots[-1].jump = true; break
			break
		if b.t > .85: b.t = 9.0
	for b in shots: if b.t > 3.0: b.node.queue_free()
	shots = shots.filter(func(b): return b.t <= 3.0)

func blast(at: Vector2, r: float, dmg: float, mine_: float) -> void:
	Fx.keep._burst(at, 40, .9, Color(1, .75, .4, .95), Vector2(.4, 1.5), 9.0, 0); Game.puff.emit(at, 1.8); Game.thump.emit(.7); Sfx.play("thud", 1.0, .5); Sfx.play("rumble", .5, 1.6)
	for f in foes.duplicate(): if not f.gone and f.at.distance_to(at) < r: f.open = 2.0; f.shock(1.0); f.hit(dmg, (f.at - at).normalized() * 9.0)
	if boss and boss.body_at(at, r * .6) == "body": strike_boss(dmg, at, true)
	var p: Vector2 = main.sub.planar(); if mine_ > 0 and p.distance_to(at) < r: hurt(mine_, (p - at).normalized() * 12.0)
func crash(at: Vector2) -> void: Game.thump.emit(.6); main.freeze(70); Sfx.play("thud", 1.0, .7); Sfx.play("claw", .8, .8); Fx.keep._burst(at, 18, .6, Color(1, .92, .7), Vector2(.2, .5), 9.0, 0); if has("bomb"): blast(at, 4.0, 8.0, 0.0)
func strike_boss(d: float, at: Vector2, heavy: bool) -> void: if state == "fight": boss.wound(d); if heavy: say(at, "%d" % int(d * boss.soft()))

func pinged(at: Vector2) -> void:
	_sweep()
	if has("quick"): main.sonar.cool = 1.3
	for f in foes: if f.alive() and f.at.distance_to(at) < 10.0: f.shock(1.1); f.open = 1.4; f.vel += (f.at - at).normalized() * 9.0; if has("clap"): f.hit(6.0)
	var n := 0
	for b in shots.duplicate():
		if not b.foe or b.at.distance_to(at) > 9.0: continue
		var to := Vector2.INF; for f in foes: if f.alive() and (to == Vector2.INF or f.at.distance_to(b.at) < to.distance_to(b.at)): to = f.at
		var v: Vector2 = (to - b.at).normalized() * 32.0 if to != Vector2.INF else -b.vel * 1.8
		for k: float in ([-.25, 0.0, .25] if has("mirror") else [0.0]): fire(b.at, v.rotated(k), false, 8.0)
		b.t = 9.0; n += 1
	if n: say(at, "Returned"); Sfx.play("rare", .5, 1.6); main.freeze(60)

func _trail(dt: float, s: Submarine) -> void:
	if not has("wake"): return
	if s.dash_t > 0 and (_wakes.is_empty() or _wakes[-1][0].distance_to(s.planar()) > 1.2): _wakes.append([s.planar(), 1.6])
	for w in _wakes:
		w[1] -= dt; if randf() < dt * 14.0: Fx.keep._burst(w[0], 2, .5, Color(1, .8, .5, .8), Vector2(.3, .7), 1.5, 0)
		for f in foes: if f.alive() and f._cut <= 0 and f.at.distance_to(w[0]) < f.radius() + .8: f._cut = .4; f.hit(3.0)
	_wakes = _wakes.filter(func(w): return w[1] > 0)

# ------------------------------------------------------------ the harpoon: once to catch, again to throw
func hook() -> void:
	_sweep()
	if line.get("foe") != null: throw(); return
	if not line.is_empty(): return
	var p: Vector2 = main.sub.planar(); var d: Vector2 = (main.aim - p).normalized(); var best := .24
	for f in foes: var e := f.at - p; if not f.gone and f.fall < 0 and e.length() < 20 and absf(d.angle_to(e)) < best: best = absf(d.angle_to(e)); d = e.normalized()
	line = {"at": p + d * 1.5, "vel": d * (85.0 if has("reel") else 62.0), "foe": null, "back": false, "t": 0.0, "from": p}; Sfx.play("claw", .6, 1.3); Sfx.play("squid", .3, 1.2)
func throw() -> void:
	var f = line.foe; line = {}; if not is_instance_valid(f) or f.gone: return
	var from: Vector2 = f.at; var d: Vector2 = (main.aim - from).normalized(); var best := .30; var to := d
	for o in foes: var e: Vector2 = o.at + o.vel * .2 - from; if o != f and o.alive() and e.length() < 24 and absf(d.angle_to(e)) < best: best = absf(d.angle_to(e)); to = e.normalized()
	f.fling(to * 36.0); main.sub.linear_velocity -= Vector3(to.x, to.y, 0) * 3.0; Sfx.play("boost", .6, 1.5); Game.thump.emit(.25)
func _line_off() -> void:
	var f = line.get("foe"); if f and is_instance_valid(f): f.held = false
	line = {}
func _harpoon(dt: float, pos: Vector2) -> void:
	if line.is_empty(): return
	line.t += dt; var f = line.foe
	if f == null:
		var a: Vector2 = line.at; line.at += (line.vel * dt) if not line.back else (pos - a).normalized() * 70.0 * dt
		if line.back:
			if line.at.distance_to(pos) < 2.2: line = {}
		else:
			for o in foes:
				if o.gone or o.fall >= 0 or Geometry2D.get_closest_point_to_segment(o.at, a, line.at).distance_to(o.at) > o.radius() + .45: continue
				Sfx.play("claw", .9); main.freeze(40)
				if o.kind == "bulwark" and o.open <= 0: o.open = 3.2; o.shock(.9); o.vel += (pos - o.at).normalized() * 9.0; say(o.at, "Plate open"); line.back = true; return
				o.held = true; o.fuse = -1.0; o.shock(3.0); line.foe = o; line.t = 0.0; return
			if line.at.distance_to(line.from) > (21.0 if has("reel") else 15.0) or main.stream.clearance(line.at) < 0: line.back = true
		return
	if not is_instance_valid(f) or f.gone: line = {}; return
	line.at = f.at; var want: Vector2 = pos + (main.aim - pos).normalized() * 4.4; f.vel = ((want - f.at) * 9.0).limit_length(30.0); var nx: Vector2 = f.at + f.vel * dt; if main.stream.clearance(nx) > .3: f.at = nx
	f.stun = 1.0; if line.t > 3.0: throw()

# ------------------------------------------------------------ what the instruments add
func draw(h: Hud) -> void:
	_sweep()
	var v: PixelView = main.view; var s: Submarine = main.sub; var pos := s.planar(); var m := h.size.y / v.size; var S := func(p: Vector2) -> Vector2: return v.world_to_screen(p)
	for c in coming: h.draw_arc(S.call(c[1]), (1.2 + c[2] * 1.6) * m, 0, TAU, 28, Color(Style.RED, .8), 4)
	for f in foes:
		if f.gone or f.held: continue
		if f.wind >= 0:
			var k: float = f.wind / Foe.TELL[f.kind]; var set_ := k > .62; var c := Color(1, .85, .5, .85) if set_ else Color(Style.RED, .30 + .25 * k); var p: Vector2 = S.call(f.at)
			match f.kind:
				"ram": var n := f.look.orthogonal() * 1.2; var e := f.at + f.look * 17.0; h.draw_colored_polygon(PackedVector2Array([S.call(f.at + n), S.call(e + n), S.call(e - n), S.call(f.at - n)]), Color(c, c.a * .42)); h.draw_line(S.call(f.at + n), S.call(e + n), c, 3); h.draw_line(S.call(f.at - n), S.call(e - n), c, 3)
				"collector": for q: float in ([-.20, 0.0, .20] if room > 1 else [0.0]): h.draw_dashed_line(S.call(f.at + f.look * 1.6), S.call(f.at + f.look.rotated(q) * 17.0), c, 3, 14)
				"bulwark":
					var pts := PackedVector2Array([p]); for i in 9: pts.append(S.call(f.at + f.look.rotated(lerpf(-1.05, 1.05, i / 8.0)) * 6.0))
					h.draw_colored_polygon(pts, Color(c, c.a * .4))
		if f.fuse >= 0: h.draw_arc(S.call(f.at), 4.6 * m, 0, TAU, 40, Color(Style.AMBER, .9), 4); h.draw_circle(S.call(f.at), 4.6 * m, Color(1, .4, .2, .12))
		if f.kind == "scrap" and f.fall > -1.0: var x: float = f.at.x; h.draw_rect(Rect2(S.call(Vector2(x - 1.2, centre.y + half.y)), Vector2(2.4 * m, half.y * 2 * m)), Color(1, .4, .2, .16))
	if boss: boss.signs(h, S, m)
	if not line.is_empty(): var a: Vector2 = S.call(pos); var b: Vector2 = S.call(line.at); h.draw_line(a, b, Color(0, .05, .1, .8), 7); h.draw_line(a, b, Color("ffe2a8"), 3); if line.foe == null: h.draw_circle(b, 7, Color("ffe2a8"))
	if line.get("foe") != null: h.draw_dashed_line(S.call(line.at), S.call(line.at + (main.aim - line.at).normalized() * 9.0), Color(Style.AMBER, .8), 3, 12)
	for d in doors: var c: Color = DOORS.get(d[1], Style.RED); var p: Vector2 = S.call(d[0]); h.draw_arc(p, 3.0 * m + 6 * sin(clock * 4.0), 0, TAU, 40, c, 4); var w := h.width(d[1], 33); h.plate(Rect2(p + Vector2(-w * .5 - 16, 3.4 * m), Vector2(w + 32, 46)), Color(.03, .10, .22, .92), c); h.txt(p + Vector2(-w * .5, 3.4 * m + 34), d[1], 33, c)
	# the boat: hull, dashes, sonar, line
	var y := 24.0; h.plate(Rect2(28, y, 380, 116)); h.txt(Vector2(46, y + 34), "Hull", 22, Style.DIM); var k := s.hull / 100.0; h.draw_rect(Rect2(126, y + 16, 264, 22), Color(.03, .12, .20)); h.draw_rect(Rect2(126, y + 16, 264 * k, 22), Style.TEAL if k > .5 else (Style.AMBER if k > .25 else Style.RED)); for i in range(1, 10): h.draw_rect(Rect2(125 + i * 26.4, y + 16, 3, 22), Color(.03, .10, .22))
	h.txt(Vector2(46, y + 68), "Dash", 22, Style.DIM); for i in int(s.def.dash): var g := clampf(s.dashes - i, 0, 1); h.draw_rect(Rect2(126 + i * 66, y + 54, 58, 14), Color(.03, .12, .20)); h.draw_rect(Rect2(126 + i * 66, y + 54, 58 * g, 14), Style.CYAN if g >= 1 else Color(Style.CYAN, .4))
	h.txt(Vector2(46, y + 100), "Sonar", 22, Style.DIM); var sg := 1.0 - clampf(main.sonar.cool / 2.6, 0, 1); h.draw_rect(Rect2(126, y + 86, 264, 14), Color(.03, .12, .20)); h.draw_rect(Rect2(126, y + 86, 264 * sg, 14), Style.AMBER if sg >= 1 else Color(Style.AMBER, .4))
	for i in COUNT: var q := Vector2(h.size.x - 60 - (COUNT - 1 - i) * 44, 52); h.draw_circle(q, 15, Color(.03, .10, .22, .9)); h.draw_arc(q, 15, 0, TAU, 20, Style.RED if i == COUNT - 1 else Style.LINE, 3); if i <= room: h.draw_circle(q, 8, Style.CYAN if i < room else Style.AMBER)
	h.txt(Vector2(h.size.x - 260, 100), Style.money(pay), 22, Style.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, 236)
	for i in gifts.size(): h.txt(Vector2(h.size.x - 340, 134 + i * 26), GIFTS[gifts[i]][1], 22, DOORS.get(GIFTS[gifts[i]][0], Style.DIM), HORIZONTAL_ALIGNMENT_RIGHT, 316)
	if room == 0 and state in ["fight", "land"]:
		var pad: bool = Settings.using_pad; var tip := "Hold %s to shoot    %s harpoon, again to throw    %s dash through    %s sonar sends shots back" % (["A", "X", "RT", "Y"] if pad else [Settings.key_name("primary"), Settings.key_name("secondary"), Settings.key_name("boost"), Settings.key_name("sonar")]); var w := h.width(tip, 22); h.plate(Rect2((h.size.x - w) * .5 - 20, h.size.y - 74, w + 40, 44)); h.txt(Vector2((h.size.x - w) * .5, h.size.y - 45), tip, 22)
	if not Settings.using_pad: var a2: Vector2 = S.call(main.aim); h.draw_arc(a2, 14, 0, TAU, 24, Color(Style.TEXT, .9), 3); h.draw_circle(a2, 3, Style.AMBER)
func veil(h: Hud) -> void: if fade > 0: h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(.008, .035, .085, smoothstep(0, 1, fade)))
