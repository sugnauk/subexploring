class_name Calls
extends Node3D
## Live events: something is always about to happen nearby. One call at a time, chosen for the water you are in.
## Kinds: drop (catch it before it sinks), poachers (free the animal), run (gates against the clock), hunt (sonar, warmer and colder), photo (an animal wanted now).

const NAMES := {"drop": "Supply drop", "poachers": "Harrow drones", "run": "Buoy run", "hunt": "Buried strongbox", "photo": "Picture wanted"}
const REACH := 24.0
var main: Node
var on := {}                    # the live call: {kind, at, t, ...}
var wait := 4.0
var last := ""
var drones: Array[Drone] = []
var shots: Array = []           # {at, vel, foe, t, node}
var _gun := 0.0
var heat_t := 0.0               # how long a rich boat has been left alone
var _nodes: Array[Node3D] = []
var _t := 0.0

func clear() -> void:
	for n in _nodes: if is_instance_valid(n): n.queue_free()
	for d in drones: if is_instance_valid(d) and not d.gone: d.queue_free()
	for s in shots: s.node.queue_free()
	_nodes.clear(); drones.clear(); shots.clear(); on = {}

func reward() -> int: return int((90.0 + Data.depth_of(on.at.y) * 1.1) * (1.0 + .12 * Game.p.rank))
func hostile(p: Vector2, r := 34.0) -> bool: return drones.any(func(d): return not d.gone and d.at.distance_to(p) < r)

func _model(n: String, at: Vector2, mat := "kit", par := {}) -> Node3D:
	var m: Node3D = (load("res://models/%s.glb" % n) as PackedScene).instantiate(); add_child(m); _nodes.append(m); m.position = Vector3(at.x, at.y, 0)
	for q in m.find_children("*", "MeshInstance3D", true, false): q.material_override = WorldStream._mat(mat, par); q.extra_cull_margin = 10
	return m

# ------------------------------------------------------------ starting
## Open water between a and b metres away that the boat can sail to at its rated depth. Prefers the way it is heading.
func spot(a: float, b: float, room := 2.0) -> Vector2:
	var s: Submarine = main.sub; var pos := s.planar(); var fw := signf(s.velocity().x) if absf(s.velocity().x) > 2 else float(s.face_dir)
	for i in 60:
		var ang := randf_range(-.8, .8) + (0.0 if (fw > 0) == (i % 4 != 0) else PI); var p := pos + Vector2.from_angle(ang) * randf_range(a, b)
		if p.y > -5 or p.x < 48 or p.x > 1580 or main.stream.clearance(p) < room or Data.depth_of(p.y) > s.def.max_depth * .95: continue
		var way: PackedVector2Array = main.nav.route(pos, p)
		if way.size() > 3 and way[-1].distance_to(p) < 3.0 and way.size() * Nav.STEP < b * 1.7: return p
	return Vector2.INF

func start(kind: String) -> bool:
	clear(); var ok: bool = call("_start_" + kind); if not ok: clear(); wait = 4.0; return false
	on.kind = kind; last = kind; Sfx.play("ping", .5, 1.6); Game.toast.emit({"drop": "Supply drop! Catch the crate before it lands", "poachers": "Distress call: Harrow drones have netted a turtle", "run": "Buoy run laid out. The first ring starts the clock", "hunt": "Strongbox buried near here. Ping to find it", "photo": "The papers want a picture, right now"}[kind], "warn" if kind == "poachers" else "good"); return true

func _start_drop() -> bool:
	var p := spot(34, 70, 2.6); if p == Vector2.INF: return false
	var low: float = main.stream.march(p, Vector2(0, -1), 60.0); var up: float = main.stream.march(p, Vector2(0, 1), minf(22.0, -p.y - 1.0))
	if low + up < 14: return false
	var top := p + Vector2(0, up - 2.0); var way: float = main.sub.planar().distance_to(p); on = {"at": top, "floor": p.y - low + 1.2, "v": clampf((low + up) / (way / 6.0 + 12.0), .25, 1.3), "t": 0.0, "node": _model("play_drop", top)}; return true

func _start_poachers() -> bool:
	var p := spot(30, 60, 2.8); if p == Vector2.INF: return false
	on = {"at": p, "t": 0.0, "node": _model("play_net", p), "hold": 0.0}; on.beast = _model("turtle", p, "creature", {"rig": 2, "beat": 2.6, "amp": .1, "body": 1.6}); on.beast.scale = Vector3.ONE * .9
	var n := clampi(2 + int(Game.p.rank) / 2, 2, 6)
	for i in n: _drone(p + Vector2.from_angle(TAU * i / n) * 2.2, p, i > 0 and i % 3 == 2)
	return true

func _drone(p: Vector2, post: Vector2, ram: bool) -> Drone:
	var d := Drone.new(); add_child(d); d.setup(self, p, 3.0 + int(Game.p.rank) / 4, ram); d.post = post; drones.append(d); return d

func _start_run() -> bool:
	var a := spot(14, 26, 2.4); if a == Vector2.INF: return false
	var pts := PackedVector2Array()
	for i in 14:
		var b := spot(80, 130, 2.0); if b == Vector2.INF: return false
		pts = main.nav.route(a, b); if pts.size() < 40: continue
		if Array(pts).slice(0, 74).all(func(q): return main.stream.clearance(q) > 1.7): break
		pts.clear()
	if pts.size() < 40: return false
	var gates := []
	for i in range(0, mini(pts.size(), 74), 9):
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var g := _model("play_gate", pts[i]); g.scale = Vector3.ONE * .9; g.rotation = Vector3(0, .85, dir.angle()); gates.append({"at": pts[i], "dir": dir, "node": g})
	on = {"at": pts[0], "gates": gates, "i": 0, "t": 0.0, "left": gates.size() * 18.0 / 8.0 + 8.0, "go": false}; return true

func _start_hunt() -> bool:
	var p := spot(28, 46, 1.6); if p == Vector2.INF: return false
	p.y -= main.stream.march(p, Vector2(0, -1), 40.0) - .7
	if Data.depth_of(p.y) > main.sub.def.max_depth * .97: return false
	on = {"at": p, "t": 0.0, "pings": 0, "said": "", "seen": false}; return true

func _start_photo() -> bool:
	var pos: Vector2 = main.sub.planar(); var c: Array = main.eco.active.filter(func(a): return not a is Giant and not a is Emperor and Ecosystem._pos(a).distance_to(pos) < 60 and Data.species.has(a.id) and (a is School or a.mesh.visible))
	if c.is_empty(): return false
	var a = c[randi() % c.size()]; on = {"at": Ecosystem._pos(a), "beast": a, "species": a.id, "t": 0.0, "left": 75.0}; return true

func _pick() -> String:
	var w := {"drop": 3.0, "poachers": 3.0 if Game.p.tallies.get("drop", 0) > 0 else 1.0, "run": 2.0, "hunt": 2.0, "photo": 2.0}; w[last] = 0.0
	for c in Game.p.active: var g: Dictionary = Data.contracts[c].goal; if g.type == "tally" and w.has(g.kind) and g.kind != last and not Game.is_ready(c): w[g.kind] += 3.0
	if Game.p.tallies.is_empty(): return "drop"        # the first is the plainest
	var x: float = randf() * w.values().reduce(func(p, q): return p + q, 0.0)
	for k in w: x -= w[k]; if x <= 0: return k
	return "run"

# ------------------------------------------------------------ running
func win(say := "") -> void:
	var r := reward(); if on.kind == "run": r = int(r * (1.0 + clampf(on.left / 12.0, 0, 1)))
	Game.earn(r); Game.heat(.5); Game.gain(40); Game.tally(on.kind); Sfx.play("discover", .8); Sfx.play("coin", .6); main.hud.pop(on.at + Vector2(0, 2), "+%s" % Style.money(r)); Game.toast.emit("%s  +%s" % [say if say != "" else NAMES[on.kind] + " done", Style.money(r)], "good"); _end()
func lose(say: String) -> void: Game.toast.emit(say, "info"); Sfx.play("deny", .4); _end()
func _end() -> void:
	var keep: Array[Node3D] = []; keep.assign(_nodes); _nodes.clear(); on = {}; wait = randf_range(9, 18)
	for n in keep: if is_instance_valid(n): var t := n.create_tween(); t.tween_interval(1.2 if n.has_meta("free") else .15); t.tween_property(n, "scale", Vector3.ONE * .01, .5); t.tween_callback(n.queue_free)

func step(dt: float) -> void:
	_t += dt; _gun -= dt; var s: Submarine = main.sub; var pos := s.planar(); _shots(dt)
	for d in drones: if is_instance_valid(d): d.step(dt)
	drones = drones.filter(func(d): return is_instance_valid(d) and not d.gone)
	if hostile(pos) and not main.cam_tool.on and Input.is_action_pressed("primary") and _gun <= 0: shoot()
	_harrow(dt, pos)
	if on.is_empty():
		wait -= dt if drones.is_empty() else 0.0; if wait <= 0 and not main.salvage.towing and main.eco.giant_near(pos) == null and (main.eco.emperor() == null or main.eco.emperor().plan().distance_to(pos) > 90): start(_pick())
		return
	on.t += dt; if pos.distance_to(on.at) > 150.0: lose("%s left behind" % NAMES[on.kind]); return
	call("_step_" + on.kind, dt, pos)

## A fat haul gets noticed: from x2 on, Harrow sends collectors, more each time the multiplier climbs.
func _harrow(dt: float, pos: Vector2) -> void:
	if Game.p.mult < 2.0 or drones.size() or on.get("kind", "") in ["poachers", "run"] or main.eco.giant_near(pos) != null or pos.distance_to(main.HARBOUR) < 30: return
	heat_t += dt; if heat_t < 42.0 - Game.p.mult * 5.0: return
	heat_t = 0.0; var p := spot(32, 52, 1.6); if p == Vector2.INF: return
	for i in int(Game.p.mult) + 1: var d := _drone(p + Vector2.from_angle(i * 2.1) * 1.4, Vector2.INF, i % 3 == 2); d.chase = true
	Sfx.play("rumble", .5, 1.4); Game.toast.emit("Harrow wants your haul. Fight, or run for home", "warn")

func _step_drop(dt: float, pos: Vector2) -> void:
	on.at.y -= on.v * dt; on.node.position = Vector3(on.at.x + sin(_t * .9) * .5, on.at.y, 0); on.node.rotation.z = sin(_t * 1.1) * .10
	if pos.distance_to(on.at + Vector2(0, .6)) < main.sub.rig.length * .5 + 1.2: main.seeds.burst(on.at, 7); win("Crate caught")
	elif on.at.y < on.floor: Game.puff.emit(on.at, 1.4); main.seeds.burst(on.at, 3); lose("The crate broke on the sea bed")

func _step_poachers(dt: float, pos: Vector2) -> void:
	on.node.rotation.z = sin(_t * 1.3) * .08; on.beast.rotation.z = sin(_t * 1.9) * .16; on.node.position.y = on.at.y + sin(_t) * .3; on.beast.position.y = on.node.position.y
	if drones.is_empty():
		on.free = true
		if pos.distance_to(on.at) < 5.0: on.hold += dt * 1.1; if fmod(_t, .4) < dt: Sfx.play("claw", .3, 1.6)
		if on.hold >= 1.0:
			var b: Node3D = on.beast; b.set_meta("free", true); _nodes.erase(b); Game.puff.emit(on.at, .8); main.seeds.burst(on.at, 6); var t := b.create_tween(); t.tween_property(b, "position", b.position + Vector3(16, 9, -9), 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_callback(b.queue_free); win("The turtle is free")

func _step_run(dt: float, pos: Vector2) -> void:
	if on.go: on.left -= dt; if on.left <= 0: lose("Out of time. The rings are being taken in"); return
	var g: Dictionary = on.gates[on.i]; on.at = g.at
	for i in on.gates.size(): var n: Node3D = on.gates[i].node; n.scale = Vector3.ONE * (.9 + (.06 * sin(_t * 6.0) if i == on.i else 0.0)); n.get_node("Lamps").material_override.set_shader_parameter("glow", 1.6 if i == on.i else (.05 if i < on.i else .35))
	if pos.distance_to(g.at) < 3.4:
		on.go = true; on.i += 1; Sfx.play("coin", .5, 1.0 + on.i * .08); main.sub.battery = minf(main.sub.battery + 2, main.sub.def.battery); main.hud.pop(g.at, "%d / %d" % [on.i, on.gates.size()]); var v: Vector2 = main.sub.velocity(); main.sub.linear_velocity += Vector3(v.x, v.y, 0).limit_length(5.0)
		if on.i >= on.gates.size(): win("Buoy run finished, %d s to spare" % int(on.left))

func _step_hunt(_dt: float, pos: Vector2) -> void:
	var d := pos.distance_to(on.at); var pinged: bool = main.sonar.pulse_r >= 0 and main.sonar.pulse_r < 2.0
	if pinged and on.said != str(main.sonar.pulse_at):
		on.said = str(main.sonar.pulse_at); on.pings += 1; var w := "Cold" if d > 34 else ("Cool" if d > 22 else ("Warm" if d > 12 else "Hot")); on.word = "%s  %s" % [w, "right" if absf(on.at.x - pos.x) > absf(on.at.y - pos.y) and on.at.x > pos.x else ("left" if absf(on.at.x - pos.x) > absf(on.at.y - pos.y) else ("below" if on.at.y < pos.y else "above"))]; main.hud.pop(pos + Vector2(0, 2.4), on.word); Sfx.play("echo", .7, 1.6 - d * .02)
		if d < 13 and not on.seen: on.seen = true; on.node = _model("loot_safe", on.at); Game.puff.emit(on.at, 1.0)
	if on.seen and d < 3.6: main.seeds.burst(on.at + Vector2(0, 1), 9); win("Strongbox opened")
	elif on.t > 150: lose("The trail has gone cold")

func _step_photo(dt: float, _pos: Vector2) -> void:
	on.left -= dt; if not is_instance_valid(on.beast): lose("It has gone"); return
	on.at = Ecosystem._pos(on.beast); if on.left <= 0: lose("The papers went to print without it")
func photographed(shot: Dictionary) -> void:
	if on.get("kind", "") == "photo" and shot.species == on.species and shot.score >= 25: win("Front page")

# ------------------------------------------------------------ arc bolts and darts
func shoot() -> void:
	var s: Submarine = main.sub; if s.battery < 2: Sfx.play("deny", .5); _gun = .5; return
	_gun = .24; s.battery -= .35; var from := s.nose(); var d: Vector2 = (main.aim - from).normalized(); var best := .30
	for q in drones: var e := q.at + q.vel * (q.at.distance_to(from) / 34.0) - from; if absf(d.angle_to(e)) < best and e.length() < 26: best = absf(d.angle_to(e)); d = e.normalized()      # a steady hand
	if signf(d.x) != s.face_dir and absf(d.x) > .3 and absf(s.throttle.x) < .2: s.face_dir = int(signf(d.x))
	if s.def.get("twin", false): for k in [-.35, .35]: fire(from + d.orthogonal() * k, d * 34.0 + s.velocity() * .5, false)
	else: fire(from, d * 34.0 + s.velocity() * .5, false)
	s.noise = minf(s.noise + .15, 1.3); Sfx.play("squid", .16, 2.6)

func fire(at: Vector2, vel: Vector2, foe: bool) -> void:
	var h := Submarine.halo(Color(1, .30, .16) if foe else Color(.35, .95, 1.0), 1.5 if foe else 1.2); h.scale = Vector3(1.0 if foe else 1.9, 1.0 if foe else .55, 1); h.rotation.z = vel.angle(); h.position = Vector3(at.x, at.y, .8); add_child(h); shots.append({"at": at, "vel": vel, "foe": foe, "t": 0.0, "node": h}); if foe: Sfx.play("squid", .3, 1.7)

func _shots(dt: float) -> void:
	var s: Submarine = main.sub; var pos := s.planar()
	for b in shots:
		b.t += dt; b.at += b.vel * dt; b.node.position = Vector3(b.at.x, b.at.y, .8)
		if main.stream.clearance(b.at) < 0: b.t = 9; Game.puff.emit(b.at, .25)
		elif b.foe:
			var q: Vector2 = (b.at - pos).rotated(-s.rotation.z); if absf(q.x) < s.rig.length * .5 and absf(q.y) < s.rig.radius: 
				b.t = 9
				if s.safe > 0: Game.heat(.05); main.hud.pop(pos + Vector2(0, 2), "Slipped it"); Sfx.play("coin", .4, 1.8)
				else: s.hurt(7.0, "collision"); s.battery = maxf(s.battery - 3, 0); Sfx.play("thud", .5, 1.5)
		else:
			for d in drones: if not d.gone and d.at.distance_to(b.at) < 1.35: b.t = 9; d.hit(1.0 + .5 * Game.perk("arc"), b.vel * .12); break
		if b.t > (2.4 if b.foe else 1.0): b.node.queue_free()
	shots = shots.filter(func(b): return b.t <= (2.4 if b.foe else 1.0))

func pinged(at: Vector2) -> void:
	for d in drones: if d.at.distance_to(at) < 17.0: d.shock(2.6 + .8 * Game.perk("echo")); d.hit(.5, (d.at - at).normalized() * 5.0)

func text() -> Array:
	if on.is_empty(): return []
	match on.kind:
		"drop": return ["Supply drop", "Catch it: %d m from the bottom" % int(maxf(on.at.y - on.floor, 0) * 2)]
		"poachers": return ["Harrow drones", "Hold %s to fire, %s stuns: %d left" % [Settings.key_name("primary") if not Settings.using_pad else "A", Settings.key_name("sonar") if not Settings.using_pad else "Y", drones.size()] if drones.size() else "Come close to cut the net"]
		"run": return ["Buoy run", "%d of %d rings   %.1f s" % [on.i, on.gates.size(), on.left] if on.go else "Sail through the first ring"]
		"hunt": return ["Buried strongbox", "It is right here" if on.seen else ("%s to ping" % (Settings.key_name("sonar") if not Settings.using_pad else "Y") if on.pings == 0 else "%s. Ping again" % on.word)]
		"photo": return ["Picture wanted", "%s   %d s" % [Data.species[on.species].name if Game.known(on.species) else "The animal in the ring", int(on.left)]]
	return []
