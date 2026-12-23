class_name Trench
extends Node3D
## The trench dive: a run of one-screen rooms (the painted places, shuffled), a fight in each, a choice after each, the great sawfish at the end.
## Everything on the dive belongs to the dive: Game.p is a copy while it lasts and only the pay comes home.
##
## Three things break a machine: arc bolts (steady), the dash (through it), and the harpoon, which turns one machine into a weapon against the rest.
## Sonar stuns what is close and sends shots back.

const ROOMS := {"kelp": [Vector2(645, -16.4), "The Kelp Cathedral"], "trees": [Vector2(806, -25.9), "The Coral Trees"], "cavern": [Vector2(715, -59), "Echo Caverns"], "liner": [Vector2(625, -149.2), "The Andromeda, saloon"], "boiler": [Vector2(672, -157.5), "The Andromeda, boiler room"], "hold": [Vector2(718, -158.2), "The Andromeda, engine hold"], "orchard": [Vector2(1338, -480.5), "The Glass Orchard"]}
const YARD := Vector2(503, -88)
const BOSSES := {"The sawfish": "The Breakers' Shelf", "The sleeping city": "The Drowned Quarter"}          # the last two doors, and where each leads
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
var boss: Creature
var foe_ := "The sawfish"      # which of the two is at the bottom this time
var zone: Quarter              # streets to find a way through first
var roaming := false
var zoom := 22.0
var want_c := Vector2.ZERO     # where the fight is moving to
var want_h := Vector2.ZERO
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
## Open water around p; shut gates, walls and arms count as rock.
func clear(p: Vector2) -> float: var c: float = main.stream.clearance(p); return minf(c, zone.clear_of(p)) if zone else c
func march(from: Vector2, dir: Vector2, max_d: float) -> float:
	var d := 0.0
	while d < max_d:
		var c := clear(from + dir * d); if c < 0.0: return d
		d += maxf(c * .8, .4)
	return max_d
func live() -> bool: return state == "fight" or state == "roam"
func in_swat(f: Foe, p: Vector2) -> bool: var q := p - f.at; return q.length() < 8.6 and q.normalized().dot(f.look) > .35 and state in ["fight", "roam"]
func slam() -> float: return 13.0 * (1.5 if has("heavy") else 1.0)
func cut() -> float: return 5.0 * (2.0 if has("ramrod") else 1.0)
func bolt() -> float: return 1.0 * (1.5 if has("hot") else 1.0)
func say(p: Vector2, t: String) -> void: main.hud.pop(p + Vector2(0, 1.8), t)

# ------------------------------------------------------------ the dive
func start(exploring_ := false, by_sea := false, launch := true) -> void:
	if on: return
	exploring = exploring_; banked = 0; winch = true
	_was = Game.p; Game.p = _was.duplicate(true); Game.trial = true; if launch: Game.p.sub = "minnow"
	ink = false; saw = _was.flags.get("saw_beat", false); far = _was.flags.get("squid_beat", false); Game.p.upgrades = []; Game.p.perks = {}; Game.p.hold = []; Game.p.picks = 0
	on = true; get_tree().paused = false; main.calls.clear(); main.story.quiet(); main.screens.close(); gifts.clear(); pay = 0; broken = 0; secs = 0; result = {}; room = -1; foe_ = "The sawfish"; route = ROOMS.keys(); route.shuffle(); route = route.slice(0, COUNT - 1); prize = "any"
	if not by_sea or launch: main._place_sub(main.sub.planar())
	main.sub.docked = false; main.sub.control = true; main.playing = true; tune(); fade = 1.0; prog = {"taught": _was.get("quarter", {}).get("taught", false)}; if not exploring: _arrive()

## Straight to the end of a dive, with a few gifts in hand: for dev mode and the tests.
func jump(to: String, n := 4) -> void:
	start(); var l: Array = GIFTS.keys(); l.shuffle(); gifts = l.slice(0, n); tune(); room = COUNT - 2; prize = to; _arrive()

## The Drowned Quarter on its own, as far as it has been opened. What is found there stays found.
var exploring := false
var wild := false                # a fight out in the open sea, where the animal lives
var far := false                 # the Emperor's gift: a longer line
var saw := false                 # the Breaker's gift: the dash cuts
var _cut: Array = []             # what this dash has been through
var prog := {}
var banked := 0
func explore() -> void:
	if on: return
	start(true); room = COUNT - 1; foe_ = "The sleeping city"; prog = Quarter.fresh(); prog.merge(_was.get("quarter", {}).duplicate(true), true); gifts = prog.gifts.duplicate(); tune(); _clear(); boss = null; _enter_city()
func explore_from_title() -> void:
	if Game.has_save(): Game.load_save()
	main.begin(); explore()
## Written down at once, with whatever has been earned.
func keep() -> void:
	if not exploring or zone == null: return
	prog.seen = zone.seen_text(); _was.quarter = prog.duplicate(true); _was.money += pay; banked += pay; pay = 0; var now: Dictionary = Game.p; Game.p = _was; Game.trial = false; Game.save(); Game.p = now; Game.trial = true
## Hull gone: back to the last lantern, with everything found so far.
func _back() -> void:
	prog.falls = int(prog.falls) + 1; keep(); Engine.time_scale = 1.0; _clear(); if boss: boss.recall()
	boss = null; zone.rest_(); main.sub.hull = 100.0; main.sub.stagger = 0.0; main.sub._dash_v = Vector2.ZERO; fade = 1.0; _enter_city()
func key(k: String) -> String: return {"primary": "A", "secondary": "X", "boost": "RT", "sonar": "Y", "map": "Back"}[k] if Settings.using_pad else Settings.key_name(k)

func from_title() -> void:
	if Game.has_save(): Game.load_save()
	main.begin(); start()

func tune() -> void:
	var d: Dictionary = main.sub.def; d.max_depth = 99999.0; d.heat = true; d.o2_use = 0.0; d.thrust = float(Data.subs.minnow.thrust) * 1.5; d.turn = float(Data.subs.minnow.turn) * 1.7; d.battery = 100.0; d.dash = 4 if has("cell") else 3; d.dash_rate = 1.15 if has("cell") else .8; d.tough = (.75 if has("plate") else 1.0) * pow(.94, (prog.get("seams", []) as Array).size()); d.crisp = true

func sink(then: Callable) -> void: state = "sink"; clock = 0; _then = then; main.sub.safe = 9.0; _line_off(); Sfx.play("jet", .7, .6)
func _arrive() -> void:
	room += 1; _clear(); var last := room == COUNT - 1; roaming = false; if last and BOSSES.has(prize): foe_ = prize
	if last and foe_ == "The sleeping city": _enter_city(); return
	centre = YARD if last else ROOMS[route[room]][0]; half = Vector2(27, 14.5) if last else Vector2(18.4, 9.8)
	want_c = centre; want_h = half; zoom = 31.0 if last else 22.0; _land(_free(centre + Vector2(-half.x + 4.0, 0), 1.8), centre); main.hud.announce(BOSSES[foe_] if last else ROOMS[route[room]][1])
	state = "land"; clock = 0
	if last:
		for a in main.eco.active: if a is Breaker: boss = a
		if boss: boss.challenge(self)
	else: waves = WAVES[room].duplicate(true); waves.shuffle(); waves = waves.slice(0, 2 if room < 2 else 3)
func _land(p: Vector2, look: Vector2) -> void:
	var s: Submarine = main.sub; s.position = Vector3(p.x, p.y, 0); s.linear_velocity = Vector3(9, 0, 0); s.rotation = Vector3.ZERO; s.face_dir = 1; s.facing = 1; s.reset_physics_interpolation(); s.dashes = s.def.dash; s.safe = 1.6; main._last = p
	main._cam = look; main._size = cam_size(); main._look = Vector2.ZERO; main.eco.update_sites(look); main.stream.update_view(look, main.view.half(), true); main.hud.toasts.clear()

# ------------------------------------------------------------ the Drowned Quarter, and the city at the end of it
func _whole() -> void: want_c = Quarter.BOUNDS.get_center(); want_h = Quarter.BOUNDS.size * .5; centre = want_c; half = want_h
func _enter_city() -> void:
	roaming = true; _whole(); zoom = 23.0; if not exploring: var known_: bool = taught(); prog = Quarter.fresh(); prog.taught = known_; prog.winch = true; prog.gifts = gifts.duplicate()
	var at: Vector2 = Quarter.LAMPS[prog.lamp]; _land(_free(at, 1.6), at); zone = main.eco.quarter; zone.begin(self, prog); main.hud.announce(BOSSES[foe_]); state = "land"; clock = 0; _clear_gone()
func _clear_gone() -> void: waves.clear(); coming.clear()
## A room closes round the boat until the machines in it are broken.
func lock(r: Rect2, w: Array) -> void: want_c = r.get_center(); want_h = r.size * .5 + Vector2(.6, .6); centre = want_c; half = want_h; waves = w; state = "fight"; clock = 0; Sfx.play("creak", .6, .8); summon(waves.pop_front())
func found() -> void: _offer("any")
## Through the gate: the same water, and the hill opens its eye.
func meet() -> void:
	roaming = false; _clear_gone(); _line_off(); for i in zone.arms.size(): zone.arms[i].foe = null; zone.bar("arm%d" % i, false)
	for f in foes: if not f.gone: f.gone = true; f.queue_free()
	for a in main.eco.active: if a is RuinOctopus: boss = a
	centre = Vector2(1030, -114); half = Vector2(22, 18); state = "wake"; clock = 0; if boss: boss.challenge(self)
## The fight goes somewhere else, and takes the boat along.
func travel(c: Vector2, h: Vector2, size: float) -> void:
	if exploring and boss is RuinOctopus: prog.stage = maxi(int(prog.stage), (boss as RuinOctopus).part_)
	want_c = c; want_h = h; zoom = size

func cam_size() -> float: return zoom
func cam(p: Vector2) -> Vector2:
	if roaming:
		if state == "fight": return centre + (p - centre) * Vector2(.45, .45)
		return p + Vector2(main.sub.velocity().x * .35, main.sub.velocity().y * .2).limit_length(5.0)
	return centre + (p - centre) * (Vector2(.22, .12) if room == COUNT - 1 else Vector2(.05, .03))

func _clear() -> void:
	for f in foes: if is_instance_valid(f): f.queue_free()
	for b in shots: b.node.queue_free()
	for d in doors: d[2].queue_free()
	foes.clear(); shots.clear(); doors.clear(); coming.clear(); _wakes.clear(); _said.clear(); line = {}

func _free(p: Vector2, room_: float) -> Vector2:
	for i in 80: var q := p + Vector2.from_angle(i * 2.4) * sqrt(float(i)) * .8; if inside(q, 1.5) and clear(q) > room_: return q
	return centre
func _anywhere(far: float) -> Vector2:
	var sp: Vector2 = main.sub.planar()
	for i in 60: var q := centre + Vector2(randf_range(-1, 1) * (half.x - 2.5), randf_range(-1, 1) * (half.y - 2.5)); if clear(q) > 1.9 and q.distance_to(sp) > far * (1.0 - i / 90.0): return q
	return _free(centre, 1.6)

func rng_x() -> float: return randf_range(-1, 1) * (half.x - 3.0)
func spawn(k: String, p: Vector2) -> Foe: var f := Foe.new(); add_child(f); f.setup(self, k, p); foes.append(f); return f
func summon(list: Array) -> void: for k in list: coming.append([k, _anywhere(11.0), 1.0 + randf() * .5])

## Never more than two at once: the rest circle and wait their turn.
func may_strike(_f: Foe) -> bool: return live() and foes.filter(func(o): return o.counts() and o.busy()).size() < (1 if room == 0 or boss else 2)

# ------------------------------------------------------------ each moment
func step(dt: float) -> void:
	if not on: return
	clock += dt; var s: Submarine = main.sub; s.battery = s.def.battery; s.oxygen = 100.0; _gun -= dt; var pos := s.planar(); var go := 1.0 - exp(-dt * 1.7); centre = centre.lerp(want_c, go); half = half.lerp(want_h, go); if not roaming or state == "fight": _curtain(s)
	main.mood.murk = 0.0; main.mood.pitch = smoothstep(0.0, .6, (boss as Emperor).murk) if boss is Emperor else 0.0
	match state:
		"sink":
			fade = minf(clock / .45, 1.0); s.linear_velocity = s.linear_velocity.lerp(Vector3(6, -3, 0), dt * 4.0)
			if clock > .5: _then.call()
			return
		"land":
			fade = 1.0 if clock < .25 else maxf(1.0 - (clock - .25) / .6, 0)
			if clock > 1.0: state = "roam" if roaming else "fight"; clock = 0; fade = 0; if boss == null and not roaming: summon(waves.pop_front())
		"roam":
			secs += dt; zone.run(dt, pos); send_home()
			if not on or state != "roam": return
			if outside(pos): leave(); return
		"wake":
			if clock > (1.7 if wild else 3.4):
				state = "fight"; clock = 0; if wild and int(_was.flags.get(wild_ + "_stage", 0)) > 0: boss._stage(int(_was.flags[wild_ + "_stage"]))
				if wild: return
				if exploring and boss is RuinOctopus and int(prog.stage) > 0: (boss as RuinOctopus)._stage(int(prog.stage))          # it remembers how far you had come
		"fight":
			secs += dt
			if boss == null and coming.is_empty() and not foes.any(func(f): return f.counts()):
				if waves.size(): summon(waves.pop_front())
				elif roaming: _won_street()
				else: _won_room()
		"prize": if clock > .8: _give()
		"doors":
			for d in doors: if pos.distance_to(d[0]) < 2.6: prize = d[1]; Sfx.play("discover", .6, 1.3); sink(_arrive); return
		"won":
			if wild and clock > 2.6: _reward(); return
			elif exploring and clock > 2.6: _gift()
			elif clock > 4.5: finish(true); return
	for c in coming: c[2] -= dt; if fmod(c[2], .12) < dt: Fx.keep._burst(c[1], 3, .8, Color(1, .6, .4, .8), Vector2(.2, .5), 2.5, 0)
	for c in coming.filter(func(q): return q[2] <= 0): spawn(c[0], c[1]); Sfx.play("creak", .4, 1.6); Game.puff.emit(c[1], .6)
	coming = coming.filter(func(q): return q[2] > 0)
	for f in foes.duplicate(): if is_instance_valid(f): f.step(dt)
	_double(dt); _saw(s); _sweep(); _harpoon(dt, pos); _shots(dt, pos); _trail(dt, s); _sweep()
	if s.control and main.screens.current == "":
		if Input.is_action_pressed("primary") and _gun <= 0 and line.get("foe") == null: shoot()
		if Input.is_action_just_pressed("secondary"): hook()

func _sweep() -> void:
	foes.assign(foes.filter(func(f): return is_instance_valid(f) and not f.gone))
	var c = line.get("foe"); if line.has("foe") and typeof(c) == TYPE_OBJECT and (not is_instance_valid(c) or c.gone): line = {}          # whatever was on the line is no more

## The room ends in a wall of rising current.
func _curtain(s: Submarine) -> void:
	var d := s.planar() - centre; var o := Vector2(maxf(absf(d.x) - half.x + 1.4, 0) * -signf(d.x), maxf(absf(d.y) - half.y + 1.0, 0) * -signf(d.y)).limit_length(1.8); if o != Vector2.ZERO: s.linear_velocity += Vector3(o.x, o.y, 0) * .9; s.linear_velocity *= .96

func _won_street() -> void:
	zone.cleared(); _whole(); state = "roam"; clock = 0; main.sub.hull = minf(main.sub.hull + 10.0, 100.0); pay += 200; Sfx.play("rare", .7); say(main.sub.planar(), "Hull +10"); for f in foes: if f.kind == "mine" and not f.gone: f.gone = true; f.queue_free()
	for b in shots: b.t = 9.0
func _won_room() -> void:
	state = "prize"; clock = 0; for f in foes: if f.kind == "mine": f.gone = true; f.queue_free()
	for b in shots: b.t = 9.0
	pay += 120 + room * 60; Sfx.play("rare", .8); Game.thump.emit(.2)
func _give() -> void:
	var s: Submarine = main.sub
	match prize:
		"Repairs": s.hull = minf(s.hull + 40.0, 100.0); say(s.planar(), "Hull +40"); _open_doors(); return
		"Treasure": pay += 500; say(s.planar(), "+500 cr"); Sfx.play("coin"); _open_doors(); return
	_offer(prize)
func _offer(of: String) -> void:
	var all: Array = GIFTS.keys().filter(func(k): return not has(k)); all.shuffle(); var mine_: Array = all.filter(func(k): return GIFTS[k][0] == of); offer = mine_.slice(0, 2)
	for k in all: if offer.size() < 3 and not k in offer: offer.append(k)
	state = "choose"; main.pause_with("boon")
func take(k: String) -> void:
	gifts.append(k); tune(); main.sub.dashes = main.sub.def.dash; if k == "plate": main.sub.hull = minf(main.sub.hull + 20, 100)
	Sfx.play("discover", .8); main.resume()
	if roaming: state = "roam"; clock = 0
	else: _open_doors()
func _open_doors() -> void:
	state = "doors"; clock = 0; if room == COUNT - 2: for i in 2: _door(centre + Vector2(half.x - 4.0, 4.6 - i * 9.2), BOSSES.keys()[i])
	if room == COUNT - 2: return
	var l: Array = DOORS.keys(); l.shuffle(); if main.sub.hull < 55 and not "Repairs" in l.slice(0, 2): l.push_front("Repairs")
	for i in 2: _door(centre + Vector2(half.x - 4.0, 4.6 - i * 9.2), l[i])
func _door(p: Vector2, what: String) -> void:
	var at := _free(p, 1.8); var n: Node3D = (load("res://models/play_gate.glb") as PackedScene).instantiate(); add_child(n); n.position = Vector3(at.x, at.y, 0); n.rotation.y = .7; n.scale = Vector3.ONE * .85
	for q in n.find_children("*", "MeshInstance3D", true, false): q.material_override = WorldStream._mat("kit", {"glow": 1.4} if q.name == "Lamps" else {}); q.extra_cull_margin = 10
	doors.append([at, what, n]); Game.puff.emit(at, .8)

func killed(f: Foe) -> void:
	if f.kind in ["wall", "stone"]: return
	broken += 1; pay += 15; if f.home.has_area(): main.sub.hull = minf(main.sub.hull + 4.0, 100.0); say(f.at, "+4 hull")
	if f.thrown > 0 or f.held: if has("leech"): main.sub.hull = minf(main.sub.hull + 4, 100); say(main.sub.planar(), "+4 hull")
	if line.get("foe") == f: line = {}
	main.sub.dashes = minf(main.sub.dashes + .5, main.sub.def.dash)

## What hurts the boat: a breath of safety follows, so nothing hits twice.
func hurt(a: float, push: Vector2) -> void:
	var s: Submarine = main.sub; if not live(): return
	if s.safe > 0:
		if s.dash_t > -.22 and s.dash_t < .19: slipped()
		return
	s.hurt(a, "collision"); s.safe = .7; s.stagger = .22; s._dash_v = Vector2.ZERO; s.squash(-1.0); _unhook(); s.linear_velocity += Vector3(push.x, push.y, 0); Game.thump.emit(.6); main.freeze(80); Sfx.play("slap", .8, .7)

func fall() -> void:
	if wild and on: _spat()
	elif exploring and on: _back()
	else: finish(false)
func finish(won: bool) -> void:
	if not on: return
	if won: pay += 500 if exploring and prog.won else 3000
	if won and exploring: prog.won = true; prog.lamp = "court"
	if exploring: keep()
	result = {"won": won, "room": room + 1, "broken": broken, "gifts": gifts.duplicate(), "pay": pay + banked, "explore": exploring, "prog": prog, "secs": int(secs), "foe": foe_}; _over()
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
		if clear(b.at) < 0 or not inside(b.at, -.5): b.t = 9.0; Game.puff.emit(b.at, .2); continue
		if b.foe:
			var h = line.get("foe"); if is_instance_valid(h) and not h.gone and h.held and h.at.distance_to(b.at) < h.radius() + .3: b.t = 9.0; h.hit(3.0); Sfx.play("claw", .5); continue         # a shield, of a kind
			var q: Vector2 = (b.at - pos).rotated(-s.rotation.z); if absf(q.x) > s.rig.length * .5 or absf(q.y) > s.rig.radius: continue
			if s.dash_t > -.2:
				if not b.slip: b.slip = true; s.dashes = minf(s.dashes + .5, s.def.dash); say(pos, "Slipped"); Sfx.play("coin", .4, 1.8); if has("slip"): _sharp = 5
			elif s.safe <= 0: b.t = 9.0; hurt(b.dmg, b.vel * .25)
			continue
		if boss: var w: String = boss.body_at(b.at, .3); if w != "": b.t = 9.0; if w == "body": strike_boss(b.dmg, b.at, false)
		if b.t > 3.0: continue
		for f in foes:
			if f.gone or f.kind == "scrap" or f.held or f.gap(b.at) > .3: continue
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
	for f in foes.duplicate(): if not f.gone and f.gap(at) < r - f.radius(): f.open = 2.0; f.shock(1.0); f.hit(dmg, (f.at - at).normalized() * 9.0)
	if boss and boss.body_at(at, r * .6) == "body": strike_boss(dmg, at, true)
	var p: Vector2 = main.sub.planar(); if mine_ > 0 and p.distance_to(at) < r: hurt(mine_, (p - at).normalized() * 12.0)
func crash(at: Vector2) -> void: Game.thump.emit(.6); main.freeze(70); Sfx.play("thud", 1.0, .7); Sfx.play("claw", .8, .8); Fx.keep._burst(at, 18, .6, Color(1, .92, .7), Vector2(.2, .5), 9.0, 0); if has("bomb"): blast(at, 4.0, 8.0, 0.0)
func strike_boss(d: float, at: Vector2, heavy: bool) -> void:
	if state != "fight": return
	var n := boss.strike(d, at, heavy); if heavy and n > 0: say(at, "%d" % int(n))

func pinged(at: Vector2) -> void:
	_sweep()
	if has("quick"): main.sonar.cool = 1.3
	for f in foes.duplicate(): if (f.alive() or f.kind == "stone") and not f.gone and f.gap(at) < 9.0: f.shock(1.1); f.open = 1.4; f.vel += (f.at - at).normalized() * 9.0; if has("clap"): f.hit(6.0)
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

## A blow that met a boat already dashing: the moment stretches, the dash comes back and the next bolts bite.
var _slip := 0.0
func slipped() -> void:
	if _slip > 0: return
	_slip = .7; var s: Submarine = main.sub; s.dashes = minf(s.dashes + 1.0, s.def.dash); _sharp = 5; say(s.planar(), "Slipped"); Sfx.play("coin", .5, 1.7); main.freeze(190, .28); if boss: boss.dodged(); learnt()

# ------------------------------------------------------------ the winch: the line takes hold of something heavier than the boat, so the boat goes
const REACH := 18.0
func reach() -> float: return 32.0 if far else REACH
var _hauls := 0                # after a few the key is no longer written beside every hold
func exploring_knows() -> bool: return _hauls > 5
var winch := true
# ---- the Ink: for the length of a dash the boat is not quite there. Iron lets it by, and what was hunting it goes for what it leaves behind.
var ink := false
var double := {}               # {at, t, node}
func prey(p: Vector2) -> Vector2: return double.at if double.size() else p
func dashed(_d: Vector2) -> void:
	main._still = 0; if not ink or double.size() or not (on or main.playing): return
	var s: Submarine = main.sub; var n: Node3D = s.skin.duplicate(); add_child(n); n.position = s.position; n.rotation = s.rotation; n.scale = s.skin.scale
	for q in n.find_children("*", "MeshInstance3D", true, false): if q.material_override and q.material_override.get_shader() == s.skin.get_child(0).material_override.get_shader(): q.material_override = q.material_override.duplicate(); q.material_override.set_shader_parameter("variant", 3.0)
	double = {"at": s.planar(), "t": 0.0, "node": n}; Fx.keep._burst(s.planar(), 26, 1.0, Color(.07, .04, .18, .9), Vector2(.4, 1.3), 3.0, 0)
func _double(dt: float) -> void:
	if double.is_empty(): return
	double.t += dt; var k := clampf(double.t / 1.7, 0, 1); double.node.position.x += sin(double.t * 7.0) * .004
	for q in double.node.find_children("*", "MeshInstance3D", true, false): if q.material_override is ShaderMaterial: q.material_override.set_shader_parameter("gone", smoothstep(.45, 1.0, k) * .95)
	if randf() < dt * 16.0: Fx.keep._burst(double.at + Vector2(randf_range(-1.6, 1.6), randf_range(-.7, .7)), 1, .9, Color(.08, .04, .20, .8), Vector2(.3, .9), 1.0, 0)
	if k >= 1.0: _undouble()
func _undouble() -> void: if double.size(): double.node.queue_free(); double = {}
# ---- learning to slip a blow: the first time, the moment waits for you
var lesson := 0
func taught() -> bool: return prog.get("taught", false)
func teach() -> void: if not taught() and winch and main.sub.dashes >= 1.0: lesson = Time.get_ticks_msec() + 1700; main.freeze(1700, .1); Sfx.play("ui", .8, 1.4)
func learnt() -> void: lesson = 0; if not taught(): prog.taught = true; keep()
# ---- machines that keep to a room
func somewhere(r: Rect2, far: float) -> Vector2:
	var sp: Vector2 = main.sub.planar()
	for i in 60: var q := r.position + Vector2(randf_range(.08, .92) * r.size.x, randf_range(.08, .92) * r.size.y); if clear(q) > 1.7 and q.distance_to(sp) > far * (1.0 - i / 80.0): return q
	return r.get_center()
## Left behind, or shut out of a fight, they wait in their room again.
func send_home(all := false) -> void:
	for f in foes: if f.home.has_area() and not f.gone and not f.held and (all or f.at.distance_to(main.sub.planar()) > 46.0): f.gone = true; f.queue_free(); if not f.tag in prog.back: prog.back.append(f.tag)

# ---- in and out by sea
const WAY_IN := Vector2(938, -86)
func sea(dt: float) -> void:
	var s: Submarine = main.sub; var p := s.planar(); _slip -= dt; _double(dt); var q: Quarter = main.eco.quarter; ink = Game.p.get("quarter", {}).get("ink", false); winch = Game.p.get("quarter", {}).get("winch", false); far = Game.p.flags.get("squid_beat", false)
	if q and q.tr == null and not s.docked and not main.cam_tool.on and Quarter.BOUNDS.grow(-1.5).has_point(p) and not main.quiet and clear_sea(p): enter(); return
	if line.has("to"):
		if main.salvage.towing: line = {}; return
		_haul(dt, p)
	elif winch and Input.is_action_just_pressed("secondary") and not main.salvage.towing and main.screens.current == "" and not main.cam_tool.on: _rock_line(p)
	if winch and line.has("to") and Input.is_action_just_pressed("secondary") and line.t > .1: _unhook()
func clear_sea(p: Vector2) -> bool: return main.stream.clearance(p) > .4 and (p.x < 990.0 or Game.p.get("quarter", {}).get("won", false))          # not from the wrong side of the gate
## Straight from the open sea into the streets, without so much as a blink. A boat too long for them is left at the door and the launch goes in.
func enter() -> void:
	var s: Submarine = main.sub; var v := s.linear_velocity; var p := s.planar(); var small: bool = float(s.rig.length) < 6.6 and float(s.rig.radius) < 1.6; if main.salvage.towing: main.salvage.drop()
	line = {}; start(true, true, not small); room = COUNT - 1; foe_ = "The sleeping city"; prog = Quarter.fresh(); prog.merge(_was.get("quarter", {}).duplicate(true), true); gifts = prog.gifts.duplicate(); boss = null; roaming = true; _whole(); zoom = 23.0; zone = main.eco.quarter; zone.begin(self, prog); tune(); _clear_gone()
	s = main.sub; s.position = Vector3(p.x, p.y, 0); s.linear_velocity = v; s.reset_physics_interpolation(); s.safe = 1.0; state = "roam"; clock = 0; fade = 0.0; main._last = p; main.hud.announce(BOSSES[foe_]); if not small: Game.toast.emit("Too narrow for this hull. The launch goes in alone", "info")
## And out again, the same way.
func leave() -> void:
	var s: Submarine = main.sub; var v := s.linear_velocity; var p := s.planar(); var h := s.hull; var f_ := s.face_dir; keep(); _over(); Game.p.trench.dives = int(Game.p.trench.dives)
	if Game.p.sub != s.id: main._place_sub(p); s = main.sub; s.face_dir = f_; s.facing = f_; s.linear_velocity = v; s.reset_physics_interpolation()
	else: s.def = Game.sub_def(); s.battery = s.def.battery; s.oxygen = 100.0
	s.hull = h; s.control = true; s.docked = false; main.playing = true; main._last = p; main.nav.plan(); main.calls.wait = 12.0
func _over() -> void:
	if zone and is_instance_valid(zone): for a in zone.arms: a.foe = null
	main.mood.pitch = 0.0; on = false; exploring = false; wild = false; state = ""; fade = 0; _clear(); _undouble(); lesson = 0; boss = null; Game.p = _was; Game.trial = false
	for a in main.eco.active: if a is Creature and a.tr: a.recall()
	if zone and is_instance_valid(zone): zone.rest_()
	zone = null; roaming = false; if main.dev.on: main.dev.safe = true
	Engine.time_scale = 1.0
func outside(p: Vector2) -> bool: return exploring and state == "roam" and not Quarter.BOUNDS.grow(1.5).has_point(p) and (not prog.won or zone.new_ <= 0)
# ---- fights in the open sea: no door, no menu. The animal turns on you where it lives, and the yard is shut until one of you has had enough
const WILD := {
	"saw": {"foe": "The sawfish", "place": "The Breakers' Shelf", "at": YARD, "half": Vector2(27, 14.5), "zoom": 31.0, "out": Vector2(544, -80), "push": Vector2(7, 2), "turns": "The Breaker turns on you", "spat": "It throws you out of the yard. It is as tired as you are"},
	"squid": {"foe": "The giant squid", "place": "Midnight Canyon", "at": Vector2(1514, -286), "half": Vector2(32, 19), "zoom": 38.0, "out": Vector2(1512, -244), "push": Vector2(0, 6), "turns": "The Emperor has had enough", "spat": "It throws you out of the canyon. It is as tired as you are"}}
var wild_ := "saw"
func may_duel(who := "saw") -> bool:
	var f: Dictionary = Game.p.flags; return not on and not Game.trial and Game.p.get("quarter", {}).get("ink", false) and not f.get(who + "_beat", false) and (who == "saw" or f.get("saw_beat", false)) and not main.sub.docked and not main.cam_tool.on
func duel(b: Creature) -> void:
	var s: Submarine = main.sub; var v := s.linear_velocity; var p := s.planar(); var small: bool = float(s.rig.length) < 6.6 and float(s.rig.radius) < 1.6; if main.salvage.towing: main.salvage.drop()
	wild_ = "squid" if b is Emperor else "saw"; var w: Dictionary = WILD[wild_]
	line = {}; start(true, true, not small); wild = true; room = COUNT - 1; foe_ = w.foe; prog = Quarter.fresh(); prog.merge(_was.get("quarter", {}).duplicate(true), true); gifts = prog.gifts.duplicate(); ink = prog.ink; winch = prog.winch; zone = null; roaming = false; tune(); _clear_gone()
	centre = w.at; half = w.half; want_c = centre; want_h = half; zoom = w.zoom; s = main.sub; p = Vector2(clampf(p.x, centre.x - half.x + 3, centre.x + half.x - 3), clampf(p.y, centre.y - half.y + 3, centre.y + half.y - 3)) if absf(p.x - centre.x) < half.x + 6.0 and absf(p.y - centre.y) < half.y + 4.0 else _free(centre + Vector2(signf(p.x - centre.x) * (half.x - 4.0), 0), 1.8)
	if clear(p) < 1.2: p = _free(p, 1.6)
	s.position = Vector3(p.x, p.y, 0); s.linear_velocity = v; s.reset_physics_interpolation(); s.safe = 2.0; state = "wake"; clock = 0; fade = 0.0; main._last = p; boss = b; b.challenge(self); main.hud.toasts.clear(); main.hud.announce(w.turns); Sfx.play("whale" if wild_ == "saw" else "squid", 1.0, .9); Game.thump.emit(.6); if not small: Game.toast.emit("Too heavy a boat for this. The launch goes in", "info")
func reached(st: int) -> void: if wild: _was.flags[wild_ + "_stage"] = st
## Beaten in the open sea: thrown out, and the fight will go on from the stage it had reached.
func _spat() -> void:
	var w: Dictionary = WILD[wild_]; Engine.time_scale = 1.0; leave(); var s: Submarine = main.sub; var p: Vector2 = w.out; s.position = Vector3(p.x, p.y, 0); s.linear_velocity = Vector3(w.push.x, w.push.y, 0); s.reset_physics_interpolation(); s.hull = 60.0; s.safe = 2.0; main._last = p; main._cam = p; Game.save(); Game.toast.emit(w.spat, "warn")
## What a great animal gives for being met on its own ground.
func _reward() -> void:
	var who := wild_; var f: Dictionary = _was.flags; f[who + "_beat"] = true; f[who + "_stage"] = 0; if who == "saw": f["saw_freed"] = true; f["yard"] = 7
	_was.money += pay + 3000; pay = 0; _was.trench.wins = int(_was.trench.wins) + 1; leave(); main.sub.hull = 100.0; if who == "saw": Game.tale("breaker", "freed")
	else: Game.aim("defence")
	Game.save(); Sfx.play("rare", 1.0); main.hud.announce("The Saw" if who == "saw" else "The Long Arm")
	for l: String in (["Your dash cuts through machines, shields and all", "Hull rated to 2,200 m: Midnight Canyon is in reach"] if who == "saw" else ["Your winch reaches nearly twice as far and pulls faster", "Hull rated to 4,000 m: the Anvil Flats are in reach"]): Game.toast.emit(l, "good")
func _saw(s: Submarine) -> void:
	if not saw: return
	if s.dash_t <= 0: _cut.clear(); return
	for f in foes: if not f.gone and f.counts() and not f.kind in Foe.FIXED and not f in _cut and f.at.distance_to(s.planar()) < 3.0: _cut.append(f); f.ache = 1.0; f.open = maxf(f.open, 1.0); f.hit(6.0); Sfx.play("claw", .8, .7); Fx.keep._burst(f.at, 14, .5, Color(1, .8, .4, .95), Vector2(.1, .4), 10.0, 2)
## The Sleeping City gives something for being woken well.
func _gift() -> void:
	var g := boss; boss = null; if g: g.recall()
	line = {}; roaming = true; _whole(); zoom = 23.0; state = "roam"; clock = 0; if not prog.won: pay += 3000
	else: pay += 500
	prog.won = true; prog.stage = 0; prog.ink = true; ink = true; prog.lamp = "court"; zone.opened = true; zone.bar("gate", false); main.sub.hull = 100.0; keep(); zone._found("The Ink", "Your dash goes through iron bars and leaves a double for them to strike at. Hull rated to 450 m"); zone.new_ = 9.0
## Everything within reach that the line could hold: {at, kind, of}
func anchors() -> Array:
	if not winch: return []
	var l: Array = []; if zone: l.append_array(zone.hooks())
	for f in foes: if not f.gone and f.kind == "arm" or not f.gone and f.kind == "bulwark" and f.fall < 0: l.append({"at": Geometry2D.get_closest_point_to_segment(main.sub.planar(), f.seg[0], f.seg[1]) if f.seg.size() else f.at, "kind": "arm", "of": f})
	if boss and state == "fight": l.append_array(boss.hooks())
	return l
func best_anchor() -> Dictionary:
	var p: Vector2 = main.sub.planar(); var d: Vector2 = (main.aim - p).normalized(); var best := 1e9; var got := {}
	for a in anchors():
		var e: Vector2 = a.at - p; var turn := absf(d.angle_to(e)); if e.length() > (maxf(27.0, reach()) if a.kind in ["knot", "eye"] else reach()) or e.length() < 2.4 or turn > .62 or line.get("to", {}).get("at", Vector2.INF) == a.at: continue
		var k := turn * 14.0 + e.length() * .25; if k < best and (a.kind in ["knot", "eye", "arm"] or march(p, e.normalized(), e.length()) > e.length() - 2.6): best = k; got = a
	return got
func _haul(dt: float, pos: Vector2) -> void:
	var s: Submarine = main.sub; var a: Dictionary = line.to; line.t += dt
	if a.kind in ["knot", "eye"]:
		var now: Array = boss.hooks().filter(func(q): return q.kind == a.kind) if boss else []; if now.size(): a.at = now[0].at
		elif a.kind == "knot" and line.t > .1: _unhook(); return
	elif a.kind == "arm" and (not is_instance_valid(a.of) or a.of.gone): _unhook(); return
	if a.kind == "arm" and a.of.kind == "bulwark": a.at = a.of.at
	var e: Vector2 = a.at - pos; line.at = line.at.lerp(a.at, minf(1.0, dt * 26.0)) if line.t < .12 else a.at
	if line.t < .07: s.linear_velocity *= .8; return
	if a.kind == "slab":
		s.linear_velocity = Vector3(-e.x, -e.y, 0).normalized() * 3.0 * sin(line.t * 14.0); s.stagger = .1; if line.t > .55: zone.heave(a.of); _unhook()
		return
	if line.get("hang", false):
		if e.length() > 3.5: _unhook(); return
		s.linear_velocity = Vector3(e.x, e.y, 0) * 9.0; s.stagger = .1; if s.dash_t > 0 or s.safe > 0 and s.dash_t > -.05: _unhook()
		return
	line.pull = minf(float(line.get("pull", 10.0)) + dt * (260.0 if far else 170.0), 58.0 if far else 40.0); s.linear_velocity = Vector3(e.x, e.y, 0).normalized() * float(line.pull); s.stagger = .12; s.safe = maxf(s.safe, .12); if absf(e.x) > 1.0: s.face_dir = int(signf(e.x))
	if randf() < .6: Fx.keep._burst(pos - e.normalized() * 2.0, 2, .4, Color(.7, .95, 1, .7), Vector2(.15, .4), 1.5)
	var near: float = {"ring": 1.2, "arm": 3.6, "knot": 3.0, "eye": 3.4, "rock": 3.3}[a.kind]; if e.length() < near: _arrive_at(a, e.normalized()); return
	line.slow = float(line.get("slow", 0.0)) + dt if pos.distance_to(line.get("was", Vector2.INF)) < 7.0 * dt else 0.0; line.was = pos; if line.slow > .2 or line.t > 1.6: _unhook()
func _arrive_at(a: Dictionary, dir: Vector2) -> void:
	var s: Submarine = main.sub; s.squash(-.8)
	match a.kind:
		"ring": line.hang = true; s.linear_velocity *= .1; s.dashes = s.def.dash; Sfx.play("claw", .7, .9); Sfx.play("coin", .2, 1.2)
		"rock": _unhook(); s.linear_velocity *= .42; s.stagger = .06; Sfx.play("claw", .5, .8); Game.puff.emit(a.at, .5)          # nothing to hang from: it lets go with way on
		"arm" when a.of.kind == "arm" and a.of.caught <= 0: _unhook(); _bounce(dir, 12.0); a.of.ache = 1.0; say(a.at, "It shakes you off"); Sfx.play("slap", .8, 1.1)
		"arm" when a.of.kind == "arm": var f: Foe = a.of; _unhook(); _bounce(dir, 15.0); crash(a.at); f.hit(999.0)
		"arm": var f: Foe = a.of; _unhook(); _bounce(dir, 15.0); crash(a.at); f.ache = 1.0; f.open = 3.2; f.shock(1.0); f.hit(16.0); say(a.at, "16")
		_:
			var next := boss.hooked(a.kind); line = {}; if next.is_empty(): _bounce(dir, 19.0)
			else: line = {"at": a.at, "to": next, "t": .08, "foe": null, "pull": 30.0}
func _bounce(dir: Vector2, k: float) -> void: var s: Submarine = main.sub; s.linear_velocity = Vector3(-dir.x * k, -dir.y * k * .6 + 3.0, 0); s.stagger = .28; s.safe = maxf(s.safe, .7); s.dashes = minf(s.dashes + 1.0, s.def.dash); Game.thump.emit(.7)
func _unhook() -> void: if line.has("to"): line = {}

# ------------------------------------------------------------ the harpoon: once to catch, again to throw
func hook() -> void:
	_sweep()
	if line.get("foe") != null: throw(); return
	var hung := line.has("to"); if not line.is_empty() and not hung: return
	var to := best_anchor()
	if hung and to.is_empty(): _unhook(); return
	if to.size():
		var gp: Vector2 = main.sub.planar(); var dg: Vector2 = (main.aim - gp).normalized(); var turn := absf(dg.angle_to(to.at - gp))
		if hung or not foes.any(func(f): return not f.gone and f.counts() and f.at.distance_to(gp) < 15.0 and absf(dg.angle_to(f.at - gp)) < minf(turn, .2)):
			line = {"at": gp, "to": to, "t": 0.0, "foe": null}; _hauls += 1; Sfx.play("claw", .8, 1.2); Sfx.play("jet", .5, 1.5); return
	var p: Vector2 = main.sub.planar(); if winch and not foes.any(func(f): return not f.gone and f.fall < 0 and not f.kind in Foe.FIXED and f.at.distance_to(p) < 20.0 and absf((main.aim - p).angle_to(f.at - p)) < .3) and _rock_line(p): return
	var d: Vector2 = (main.aim - p).normalized(); var best := .24
	for f in foes: var e := f.at - p; if not f.gone and f.fall < 0 and not f.kind in Foe.FIXED and e.length() < 20 and absf(d.angle_to(e)) < best: best = absf(d.angle_to(e)); d = e.normalized()
	line = {"at": p + d * 1.5, "vel": d * (85.0 if has("reel") else 62.0), "foe": null, "back": false, "t": 0.0, "from": p}; Sfx.play("claw", .6, 1.3); Sfx.play("squid", .3, 1.2)
## Bare rock holds too: the line goes out along the aim and takes the boat to whatever it meets.
func _rock_line(p: Vector2) -> bool:
	var d: Vector2 = (main.aim - p).normalized(); var gone := march(p, d, reach() + 3.0); if gone >= reach() + 2.9 or gone < 4.5: return false
	line = {"at": p, "to": {"at": p + d * gone, "kind": "rock"}, "t": 0.0, "foe": null}; Sfx.play("claw", .8, 1.2); Sfx.play("jet", .5, 1.5); return true
func throw() -> void:
	var f = line.foe; line = {}; if not is_instance_valid(f) or f.gone: return
	var from: Vector2 = f.at; var d: Vector2 = (main.aim - from).normalized(); var best := .30; var to := d
	for o in foes: var e: Vector2 = o.at + o.vel * .2 - from; if o != f and o.alive() and e.length() < 24 and absf(d.angle_to(e)) < best: best = absf(d.angle_to(e)); to = e.normalized()
	f.fling(to * 36.0); main.sub.linear_velocity -= Vector3(to.x, to.y, 0) * 3.0; Sfx.play("boost", .6, 1.5); Game.thump.emit(.25)
func _line_off() -> void:
	var f = line.get("foe"); if f and is_instance_valid(f): f.held = false
	line = {}
func _harpoon(dt: float, pos: Vector2) -> void:
	_slip -= dt
	if line.is_empty(): return
	if line.has("to"): _haul(dt, pos); return
	line.t += dt; var f = line.foe
	if f == null:
		var a: Vector2 = line.at; line.at += (line.vel * dt) if not line.back else (pos - a).normalized() * 70.0 * dt
		if line.back:
			if line.at.distance_to(pos) < 2.2: line = {}
		else:
			for o in foes:
				if o.gone or o.fall >= 0 or o.gap(Geometry2D.get_closest_point_to_segment(o.at, a, line.at) if o.seg.is_empty() else line.at) > .45: continue
				Sfx.play("claw", .9); main.freeze(40)
				if o.kind in Foe.FIXED: o.hit(6.0 if o.kind == "arm" else 0.0); line.back = true; return
				if o.kind == "bulwark" and o.open <= 0: o.open = 3.2; o.shock(.9); o.vel += (pos - o.at).normalized() * 9.0; say(o.at, "Plate open"); line.back = true; return
				o.held = true; o.fuse = -1.0; o.shock(3.0); line.foe = o; line.t = 0.0; return
			if line.at.distance_to(line.from) > (21.0 if has("reel") else 15.0) or clear(line.at) < 0: line.back = true
		return
	if not is_instance_valid(f) or f.gone: line = {}; return
	line.at = f.at; var want: Vector2 = pos + (main.aim - pos).normalized() * 4.4; f.vel = ((want - f.at) * 9.0).limit_length(30.0); var nx: Vector2 = f.at + f.vel * dt; if clear(nx) > .3: f.at = nx
	f.stun = 1.0; if line.t > 3.0: throw()

# ------------------------------------------------------------ what the instruments add
func draw_sea(h: Hud) -> void:
	if line.has("to"): var v: PixelView = main.view; var a := v.world_to_screen(main.sub.planar()); var b := v.world_to_screen(line.at); h.draw_line(a, b, Color(0, .05, .1, .8), 7); h.draw_line(a, b, Color("ffe2a8"), 3); h.draw_circle(b, 7, Color("ffe2a8"))
func draw(h: Hud) -> void:
	_sweep(); if lesson > Time.get_ticks_msec():
		var t9 := "%s   Dash now, straight through it" % key("boost"); var w9 := h.width(t9, 44); var y9 := h.size.y * .26; h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(.0, .03, .08, .28)); h.plate(Rect2((h.size.x - w9) * .5 - 34, y9, w9 + 68, 84), Color(.03, .10, .22, .95), Style.AMBER); h.txt(Vector2((h.size.x - w9) * .5, y9 + 57), t9, 44, Style.AMBER)
	var v: PixelView = main.view; var s: Submarine = main.sub; var pos := s.planar(); var m := h.size.y / v.size; var S := func(p: Vector2) -> Vector2: return v.world_to_screen(p)
	for c in coming: h.draw_arc(S.call(c[1]), (1.2 + c[2] * 1.6) * m, 0, TAU, 28, Color(Style.RED, .8), 4)
	for f in foes:
		if f.gone or f.held: continue
		if f.wind >= 0:
			var k: float = f.wind / Foe.TELL[f.kind]; var set_ := k > .62; var c := Color(1, .85, .5, .85) if set_ else Color(Style.RED, .30 + .25 * k); var p: Vector2 = S.call(f.at)
			match f.kind:
				"ram": var n := f.look.orthogonal() * 1.2; var e := f.at + f.look * 17.0; h.draw_colored_polygon(PackedVector2Array([S.call(f.at + n), S.call(e + n), S.call(e - n), S.call(f.at - n)]), Color(c, c.a * .42)); h.draw_line(S.call(f.at + n), S.call(e + n), c, 3); h.draw_line(S.call(f.at - n), S.call(e - n), c, 3)
				"collector": for q: float in ([-.20, 0.0, .20] if room > 1 else [0.0]): h.draw_dashed_line(S.call(f.at + f.look * 1.6), S.call(f.at + f.look.rotated(q) * 17.0), c, 3, 14)
				"arm":
					var pts := PackedVector2Array([p]); for i in 9: pts.append(S.call(f.at + f.look.rotated(lerpf(-1.2, 1.2, i / 8.0)) * 8.6))
					h.draw_colored_polygon(pts, Color(c, c.a * .34)); h.draw_polyline(pts.slice(1), c, 3)
				"bulwark":
					var pts := PackedVector2Array([p]); for i in 9: pts.append(S.call(f.at + f.look.rotated(lerpf(-1.05, 1.05, i / 8.0)) * 6.0))
					h.draw_colored_polygon(pts, Color(c, c.a * .4))
		if f.kind == "stone" and f.lunge <= 0 and f.thrown <= 0 and f.cool < .9: h.draw_dashed_line(S.call(f.at), S.call(f.at + f.look * 22.0), Color(1, .85, .5, .85) if f.cool < .3 else Color(Style.RED, .55), 3, 14)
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
	if not exploring: for i in COUNT: var q := Vector2(h.size.x - 60 - (COUNT - 1 - i) * 44, 52); h.draw_circle(q, 15, Color(.03, .10, .22, .9)); h.draw_arc(q, 15, 0, TAU, 20, Style.RED if i == COUNT - 1 else Style.LINE, 3); if i <= room: h.draw_circle(q, 8, Style.CYAN if i < room else Style.AMBER)
	h.txt(Vector2(h.size.x - 260, 100), Style.money(pay), 22, Style.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, 236)
	if zone and boss == null:
		var big: bool = Input.is_action_pressed("map") and Quarter.BOUNDS.size.y * 9.0 < h.size.y; var k2 := 9.0 if big else 2.4; var bs := Quarter.BOUNDS.size * k2 + Vector2(16, 16); zone.chart(h, (h.size - bs) * .5 if big else Vector2(h.size.x - bs.x - 24, 124), k2)
		if zone.new_ > 0:
			var a4 := smoothstep(0, .4, zone.new_) * smoothstep(6.0, 5.7, zone.new_); var w4 := maxf(h.width(zone.note[0], 44), h.width(zone.note[1], 22)) + 80; h.plate(Rect2((h.size.x - w4) * .5, h.size.y * .76, w4, 116), Color(.03, .10, .22, .94 * a4), Color(Style.CYAN, a4)); h.txt(Vector2(0, h.size.y * .76 + 52), zone.note[0], 44, Color(Style.AMBER, a4), HORIZONTAL_ALIGNMENT_CENTER, h.size.x); h.txt(Vector2(0, h.size.y * .76 + 92), zone.note[1], 22, Color(Style.TEXT, a4), HORIZONTAL_ALIGNMENT_CENTER, h.size.x)
	if state in ["roam", "fight"]:
		var to := best_anchor()
		if to.size(): var q: Vector2 = S.call(to.at); var r := (1.5 + .15 * sin(clock * 8.0)) * m; for i in 4: h.draw_arc(q, r, i * PI * .5 + .25 + clock, i * PI * .5 + 1.2 + clock, 10, Style.CYAN, 4)
		if to.size() and not exploring_knows(): var q: Vector2 = S.call(to.at); h.txt(q + Vector2(-60, -1.9 * m), key("secondary"), 22, Style.CYAN, HORIZONTAL_ALIGNMENT_CENTER, 120)
	if roaming and zone: var tip2 := zone.advice(pos); var w2 := h.width(tip2, 22); if tip2 != "" and state == "roam": h.plate(Rect2((h.size.x - w2) * .5 - 20, h.size.y - 74, w2 + 40, 44)); h.txt(Vector2((h.size.x - w2) * .5, h.size.y - 45), tip2, 22)
	for i in gifts.size(): h.txt(Vector2(h.size.x - 340, (134 if not roaming else 380) + i * 26), GIFTS[gifts[i]][1], 22, DOORS.get(GIFTS[gifts[i]][0], Style.DIM), HORIZONTAL_ALIGNMENT_RIGHT, 316)
	if room == 0 and state in ["fight", "land"]:
		var pad: bool = Settings.using_pad; var tip := "Hold %s to shoot    %s harpoon, again to throw    %s dash through    %s sonar sends shots back" % (["A", "X", "RT", "Y"] if pad else [Settings.key_name("primary"), Settings.key_name("secondary"), Settings.key_name("boost"), Settings.key_name("sonar")]); var w := h.width(tip, 22); h.plate(Rect2((h.size.x - w) * .5 - 20, h.size.y - 74, w + 40, 44)); h.txt(Vector2((h.size.x - w) * .5, h.size.y - 45), tip, 22)
	if not Settings.using_pad: var a2: Vector2 = S.call(main.aim); h.draw_arc(a2, 14, 0, TAU, 24, Color(Style.TEXT, .9), 3); h.draw_circle(a2, 3, Style.AMBER)
## Between rooms the boat goes down: the dark comes up from below, passes, and is gone overhead.
func veil(h: Hud) -> void:
	if fade <= 0: return
	var sinking := state == "sink"; var edge := h.size.y * .42; var H := h.size.y + edge * 2.0; var y0 := -edge if not sinking else lerpf(h.size.y + edge, -edge, smoothstep(0, 1, fade)); var y1 := h.size.y + edge if sinking else lerpf(-edge, h.size.y + edge, smoothstep(0, 1, fade)); var c := Color(.008, .035, .085)
	h.draw_rect(Rect2(0, y0, h.size.x, maxf(y1 - y0, 0)), c)
	for q: Array in [[y0 - edge, y0, 0.0, 1.0], [y1, y1 + edge, 1.0, 0.0]]: h.draw_polygon(PackedVector2Array([Vector2(0, q[0]), Vector2(h.size.x, q[0]), Vector2(h.size.x, q[1]), Vector2(0, q[1])]), PackedColorArray([Color(c, q[2]), Color(c, q[2]), Color(c, q[3]), Color(c, q[3])]))
	for i in 46: var u := fmod(i * .618, 1.0); var r := 3.0 + fmod(i * 7.3, 11.0); var y := fposmod(h.size.y * (1.2 - fmod(i * .377, 1.0)) - (clock + float(not sinking) * .6) * (900.0 + r * 60.0), H) - edge * .5; h.draw_arc(Vector2(u * h.size.x + sin(clock * 6.0 + i) * 12.0, y), r, 0, TAU, 12, Color(.55, .9, 1.0, .5 * smoothstep(0, .5, fade)), 2.5)
