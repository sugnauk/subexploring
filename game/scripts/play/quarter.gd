class_name Quarter
extends PaintedPlace
## The Drowned Quarter: streets of the Sleeping City, west of the animal it grew on (art/paint/quarter.py, tools/worldgen/layout.py).
## Any other day it is open and quiet. Explored (Trench.explore) it is a place to learn: two bells lift the gate, and only one can be reached at first.
## Arms that will not let go, currents too strong to swim and slabs too heavy to push all wait for the winch, which lies at the far end of the crypts.
## What has been opened, found and seen stays so: `prog` is saved with the company. Resting at a lantern mends the hull and lets machines drift back into the streets.
## It is part of the sea: down the chute from the canyon, out by the gate, and west through the old drain once iron bars mean nothing (the Ink, from the animal at the end).

const MIDDLE := Vector2(971, -116)
const BOUNDS := Rect2(918, -171, 101, 90)
const HALL := {"upper": Rect2(932, -104, 44, 14), "lower": Rect2(930, -132, 38, 17), "cistern": Rect2(974, -133, 37, 16), "court": Rect2(980, -113, 32, 20), "crypt": Rect2(966, -165, 40, 15), "vat": Rect2(931, -167, 26, 17)}
const PACKS := {"upper": [["collector", "ram", "collector"]], "lower": [["layer", "ram"], ["ram", "collector", "collector"]], "cistern": [["ram", "ram", "collector"]], "court": [["bulwark", "ram", "collector", "collector"], ["layer", "ram", "ram"]], "crypt": [["collector", "collector", "ram"], ["layer", "ram", "collector"]], "vat": [["bulwark"], ["bulwark", "collector"]]}
const BELLS := {"lower": Vector2(949, -124.9), "loft": Vector2(1007.2, -87.6)}
const WINCH := Vector2(936.5, -158.0)
const FINDS := {"cellar": [Vector2(963.5, -137.6), "plate", "Double Plate", "Every blow costs a quarter less hull"], "vault": [Vector2(1012.4, -159.0), "cell", "Fourth Cell", "One more dash, and they come back faster"]}
const LAMPS := {"street": Vector2(935.5, -97), "vat": Vector2(947.5, -158.5), "court": Vector2(1003.0, -104.5)}
## Iron bars: only a boat made of ink gets through. [bottom, top]
const BARS := {"drain": [Vector2(927.5, -128.6), Vector2(927.5, -118.6)], "cell": [Vector2(994.6, -145.4), Vector2(994.6, -136.8)], "loft": [Vector2(999.6, -83.4), Vector2(1010.6, -83.4)]}
## Plates of the old hulls, one behind each kind of thing learnt here: every one takes a little off each blow.
const SEAMS := {"loft": Vector2(1007.6, -95.4), "cell": Vector2(976.5, -141.6), "riser": Vector2(950.6, -153.6), "drain": Vector2(921.5, -123.6)}
const PATROL := {"upper": ["ram", "collector"], "lower": ["collector", "ram"], "cistern": ["ram", "ram"], "court": ["collector", "layer"], "crypt": ["collector", "ram"], "vat": ["bulwark"]}
const RINGS := [Vector2(952.7, -148.5), Vector2(953.2, -139.2), Vector2(1003.0, -88.4), Vector2(1001.0, -139.0), Vector2(990.0, -96.8), Vector2(991.0, -120.5)]
## Falling water: the boat's motors cannot climb it, the winch can. [where, speed]
const FALLS := [[Rect2(948.6, -154.5, 8.2, 13.5), Vector2(0, -34)], [Rect2(1000.0, -98.2, 10.4, 7.6), Vector2(0, -34)]]
const START := Vector2(935.5, -97)
const GATE := Vector2(1012.3, -110.4)
const CELL := 2.0
## where each arm lies across the street: from its root to its tip
const ARMS := [[Vector2(977.4, -93.6), Vector2(978.6, -105.4)], [Vector2(998.0, -114.2), Vector2(984.0, -115.2)]]

static func fresh() -> Dictionary: return {"winch": false, "bells": [], "done": [], "broke": [], "finds": [], "gifts": [], "seen": "", "lamp": "street", "won": false, "falls": 0, "stage": 0, "ink": false, "taught": false, "back": [], "seams": []}
var prog := fresh()
var stops := {}                              # name -> {a, b, r, on, body}
var bells := {}                              # name -> {node, halo, swing}
var things := {}                             # what can be found: name -> node
var lamps := {}
var rings: Array = []
var falls: Array = []
var done: Array = []                         # rooms cleared
var here_ := ""                              # the room being fought over
var arms: Array = []                         # {limb, foe, gone, bulge, side}
var lift := 1.0                              # the gate: 0 shut .. 1 up
var opened := true
var fell := {}                               # broken walls: seconds since
var new_ := 0.0                              # seconds left to read about what was just found
var note := ["", ""]
var _t := 0.0
var _rest := 0.0
var _img: Image
var _tex: ImageTexture
var _wet := PackedByteArray()
var _seen := PackedByteArray()

func raise(e: Ecosystem) -> void:
	eco = e; id = "quarter"; room = Vector2(52, 46); open_at(MIDDLE, "quarter"); param(["wall"], "front", 3.4); param(["wall"], "crisp", .46); param(["trim"], "crisp", .3); param(["trim"], "front", 3.6); param(["gate", "breach", "trap", "cover"], "front", 1.2); param(["mid", "far"], "day", .02); param(["trim"], "stir", 13.0); param(["mid"], "crisp", .3)
	_stop("gate", Vector2(1012.3, -117), Vector2(1012.3, -104), 1.5); _stop("breach", Vector2(971.1, -129), Vector2(971.1, -119), 1.3); _stop("trap", Vector2(958, -133.3), Vector2(964, -133.3), 1.0); _stop("cover", Vector2(1006.8, -163.2), Vector2(1006.8, -154), 1.1)
	var strips := {}; var am: Node3D = (load("res://models/octo_arms.glb") as PackedScene).instantiate()
	for c in am.find_children("*", "MeshInstance3D", true, false): strips[String(c.name)] = c.mesh
	am.free()
	for i in ARMS.size():
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/painted.gdshader"); m.set_shader_parameter("art", load("res://art/octopus/arm_%s.png" % ["lift", "sweep"][i])); m.set_shader_parameter("rig", 9); m.set_shader_parameter("wide", [1.0, .92][i]); m.set_shader_parameter("day", 0.0)
		var l := limb(strips[["lift", "sweep"][i]], m); l.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; arms.append({"limb": l, "foe": null, "gone": 1.0, "bulge": 0.0, "side": 1.0}); _stop("arm%d" % i, ARMS[i][0], ARMS[i][1], 1.25)
	for k in BELLS: var n := _thing("loot_ship_bell", BELLS[k], 2.6, Style.AMBER, 7.0); bells[k] = {"node": n[0], "halo": n[1], "swing": 0.0}
	things.winch = _thing("wreck_winch", WINCH + Vector2(0, -1.4), .55, Style.CYAN, 8.0)
	for k in FINDS: things[k] = _thing("loot_safe" if k == "cellar" else "loot_lumen", FINDS[k][0], .85 if k == "cellar" else 1.5, Style.TEAL, 6.0)
	for k in LAMPS: var at: Vector2 = LAMPS[k]; at.y -= e.stream.march(at, Vector2.DOWN * -1.0 if false else Vector2(0, -1), 12.0); lamps[k] = _thing("wreck_lantern", at + Vector2(0, .7), 1.5, Color(1, .74, .36), 9.0)
	for k in SEAMS: seams[k] = _thing("loot_ore", SEAMS[k], 1.1, Color(.72, .86, 1.0), 4.4)
	for k in BARS: _grille(k)
	for q: Vector2 in RINGS: rings.append(_thing("loot_ring_bolt", q, 1.7, Style.CYAN, 3.4)); _chain(q)
	for f: Array in FALLS: falls.append(_fall(f[0]))
	rest_()

func _thing(model_: String, at: Vector2, size: float, c: Color, glow: float) -> Array:
	var n: Node3D = (load("res://models/%s.glb" % model_) as PackedScene).instantiate(); add_child(n); n.top_level = true; n.scale = Vector3.ONE * size; n.position = Vector3(at.x, at.y, -.6)
	for q in n.find_children("*", "MeshInstance3D", true, false): q.material_override = WorldStream._mat("kit", {"key": 1.7})
	var h := Submarine.halo(c, glow); h.top_level = true; add_child(h); h.position = Vector3(at.x, at.y + (.6 if model_ == "wreck_lantern" else 0.0), -.9); return [n, h]
## Every ring hangs from the rock above it.
var seams := {}
var chains: Array = []                       # {node, top, long}
func _chain(q: Vector2) -> void:
	var up := eco.stream.march(q + Vector2(0, 1), Vector2(0, 1), 26.0) + 1.6; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var link := TorusMesh.new(); link.inner_radius = .085; link.outer_radius = .20; link.rings = 10; link.ring_segments = 6; mm.mesh = link; var n := int(up / .46); mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, 1.7, 1.0)) * Basis(Vector3.RIGHT, PI * .5) * Basis(Vector3.BACK, PI * .42 * (i % 2)), Vector3(0, -.23 - i * .46, 0)))
	var node := Node3D.new(); add_child(node); node.top_level = true; node.position = Vector3(q.x, q.y + up, -.62); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _iron(); mi.extra_cull_margin = 30; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(mi); chains.append({"node": node, "top": Vector2(q.x, q.y + up), "long": up})
static var _iron_: ShaderMaterial
func _iron() -> ShaderMaterial:
	if _iron_ == null: _iron_ = ShaderMaterial.new(); _iron_.shader = load("res://shaders/iron.gdshader")
	return _iron_
func _grille(k: String) -> void:
	var a: Vector2 = BARS[k][0]; var b: Vector2 = BARS[k][1]; _stop("bar_" + k, a, b, .55); var way := (b - a).normalized(); var n := Node3D.new(); add_child(n); n.top_level = true; n.position = Vector3((a.x + b.x) * .5, (a.y + b.y) * .5, .4); n.rotation.z = way.angle() - PI * .5
	var long := a.distance_to(b)
	for i in 3: _rod(n, Vector3((i - 1) * .72, 0, sin(i * 2.0) * .1), Vector3(.24, long, .24))
	for i in int(long / 1.5): _rod(n, Vector3(0, -long * .5 + .8 + i * 1.5, .12), Vector3(1.9, .17, .17))
	gates[k] = {"node": n, "hum": 0.0}
var gates := {}
func _rod(n: Node3D, at: Vector3, size: Vector3) -> void: var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = size; m.mesh = x; m.position = at; m.material_override = _iron(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m)
func _fall(r: Rect2) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = 70; p.lifetime = r.size.y / 20.0; p.preprocess = 1.0; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(r.size.x * .5 - 1.2, .8, .6); m.direction = Vector3(0, -1, 0); m.spread = 1.5; m.initial_velocity_min = 17; m.initial_velocity_max = 24; m.gravity = Vector3.ZERO; m.scale_min = .6; m.scale_max = 1.5; m.color = Color(.62, .92, 1.0, .55); p.process_material = m
	Fx._draw(p, 2); (p.draw_pass_1 as QuadMesh).size = Vector2(.13, 2.4); p.top_level = true; add_child(p); p.position = Vector3(r.get_center().x, r.end.y, .5); p.visibility_aabb = AABB(Vector3(-10, -20, -3), Vector3(20, 24, 6)); return p

func _stop(k: String, a: Vector2, b: Vector2, r: float) -> void:
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(a.distance_to(b) + r * 1.4, r * 2.0, 6); cs.shape = sh; body.add_child(cs); add_child(body)
	body.top_level = true; body.position = Vector3((a.x + b.x) * .5, (a.y + b.y) * .5, 0); body.rotation.z = (b - a).angle(); stops[k] = {"a": a, "b": b, "r": r, "on": true, "body": body, "cs": cs}
func bar(k: String, on: bool) -> void: stops[k].on = on; stops[k].cs.set_deferred("disabled", not on)
## Open water around p, as far as what can move is concerned.
func clear_of(p: Vector2) -> float:
	var d := 99.0
	for k in stops: var s: Dictionary = stops[k]; if s.on: d = minf(d, Geometry2D.get_closest_point_to_segment(p, s.a, s.b).distance_to(p) - float(s.r))
	return d

## Any other day.
func rest_() -> void:
	tr = null; prog = fresh(); prog.merge(Game.p.get("quarter", {}).duplicate(true), true); done = prog.done; here_ = ""; fell = {}
	for k in ["breach", "trap", "cover", "arm0", "arm1"]: var shut: bool = not k in prog.broke; bar(k, shut); if not shut: fell[k] = 99.0
	for k in BARS: bar("bar_" + k, true)
	opened = prog.won; lift = 1.0 if opened else 0.0; bar("gate", not opened); for i in arms.size(): arms[i].foe = null; arms[i].gone = float("arm%d" % i in prog.broke)
	_pose(0.0)
## Someone has come to look for the way through.
func begin(t_: Trench, prog_: Dictionary) -> void:
	tr = t_; prog = prog_; done = prog.done; here_ = ""; fell = {}; _rest = 0.0; new_ = 0.0; if prog.won: prog.ink = true
	tr.winch = prog.winch; tr.ink = prog.ink; for k in BARS: bar("bar_" + k, true)
	opened = prog.won or prog.bells.size() >= BELLS.size(); lift = 1.0 if opened else 0.0; bar("gate", not opened)
	for k in ["breach", "trap", "cover", "arm0", "arm1"]: var shut: bool = not k in prog.broke; bar(k, shut); if not shut: fell[k] = 99.0
	for i in arms.size():
		arms[i].foe = null; arms[i].gone = 1.0; if "arm%d" % i in prog.broke: continue
		var f := tr.spawn("arm", (ARMS[i][0] + ARMS[i][1]) * .5); f.seg = ARMS[i]; f.look = (ARMS[i][1] - ARMS[i][0]).orthogonal().normalized(); arms[i].foe = f; arms[i].gone = 0.0; arms[i].bulge = 0.0
	if not "breach" in prog.broke: var f := tr.spawn("wall", (stops.breach.a + stops.breach.b) * .5); f.seg = [stops.breach.a, stops.breach.b]; f.tag = "breach"
	_survey(); _pose(0.0)

func _gone(k: String) -> void: bar(k, false); prog.broke.append(k); tr.keep()
func lost(f: Foe) -> void:
	if f.kind == "wall": _down(f.tag, f.seg[0], f.seg[1]); return
	for i in arms.size(): if arms[i].foe == f: arms[i].foe = null; _gone("arm%d" % i); Sfx.play("squid", 1.0, .6); Sfx.play("whale", .6, .5); Game.thump.emit(.7); tr.say(f.at, "It lets go"); for j in 4: Game.puff.emit(f.seg[0].lerp(f.seg[1], j / 3.0), 1.4)
func _down(k: String, a: Vector2, b: Vector2) -> void:
	fell[k] = 0.0; _gone(k); Sfx.play("thud", 1.0, .5); Sfx.play("creak", 1.0, .6); Game.thump.emit(.8); for i in 6: Game.puff.emit(a.lerp(b, i / 5.0), 1.2)
	Fx.keep._burst((a + b) * .5, 40, 1.1, Color(.62, .70, .60), Vector2(.25, .9), 7.0, 0); tr.say((a + b) * .5, "The way is open")

# ------------------------------------------------------------ what the winch can hold
func hooks() -> Array:
	var l: Array = []; for q: Vector2 in RINGS: l.append({"at": q, "kind": "ring"})
	for k in ["trap", "cover"]: if stops[k].on: l.append({"at": (stops[k].a + stops[k].b) * .5, "kind": "slab", "of": k})
	return l
func heave(k: String) -> void: if stops[k].on: _down(k, stops[k].a, stops[k].b)
func flow_at(p: Vector2) -> Vector2:
	for f: Array in FALLS: if (f[0] as Rect2).has_point(p): return f[1]
	return Vector2.ZERO

## Iron, and a boat that is ink for as long as its dash lasts: in between, it is carried on through.
func _bars(p: Vector2, s: Submarine) -> void:
	for k in BARS:
		var q: Dictionary = stops["bar_" + k]; var c := Geometry2D.get_closest_point_to_segment(p, q.a, q.b); var d := c.distance_to(p); var g: Dictionary = gates[k]; g.hum = maxf(g.hum - .02, 0.0)
		if q.on and prog.ink and s.dash_t > 0 and s._dash_v != Vector2.ZERO and d < 7.5 and (d < 3.4 or s._dash_v.normalized().dot((c - p).normalized()) > .5): bar("bar_" + k, false); g.through = s._dash_v.normalized(); g.hum = 1.0; Sfx.play("squid", .6, 1.5); Fx.keep._burst(p, 24, .7, Color(.10, .05, .22, .9), Vector2(.3, .9), 5.0, 0)
		elif not q.on and s.dash_t <= 0:
			var n := (q.b - q.a as Vector2).normalized().orthogonal(); var side := (p - c).dot(n)
			if d < 3.4: s.linear_velocity = Vector3(g.through.x, g.through.y, 0) * 17.0; s.stagger = .05; g.hum = 1.0
			elif absf(side) > 2.6 or d > 3.4: bar("bar_" + k, true)

## Between fights: which room is this, and what is there to do in it?
func run(dt: float, p: Vector2) -> void:
	_see(p); new_ -= dt; _rest -= dt; var s: Submarine = tr.main.sub
	_bars(p, s); _patrol(p); if flow_at(p) != Vector2.ZERO and not tr.line.has("to"): s.dash_t = -1.0; s._dash_v = Vector2.ZERO
	for k in HALL:
		if k in done or not (HALL[k] as Rect2).grow(-3.0).has_point(p) or k == "vat" and not prog.winch: continue
		here_ = k; tr.send_home(true); tr.lock(HALL[k], PACKS[k].duplicate(true)); return
	for k in bells: if not k in prog.bells and p.distance_to(BELLS[k]) < 3.4: _ring(k)
	if not prog.winch and p.distance_to(WINCH) < 3.2: prog.winch = true; tr.winch = true; _found("The Winch", "%s: hook a ring, a slab, bare rock or anything heavier than you, and the line takes you there" % tr.key("secondary")); tr.keep()
	for k in FINDS:
		if k in prog.finds or p.distance_to(FINDS[k][0]) > 2.8: continue
		prog.finds.append(k); if not FINDS[k][1] in tr.gifts: tr.gifts.append(FINDS[k][1])
		prog.gifts = tr.gifts.duplicate(); tr.tune(); s.hull = 100.0; tr.pay += 300; _found(FINDS[k][2], FINDS[k][3]); tr.keep()
	for k in SEAMS:
		if k in prog.seams or p.distance_to(SEAMS[k]) > 2.6: continue
		prog.seams.append(k); tr.tune(); tr.pay += 150; _found("Hull Plate  %d of %d" % [prog.seams.size(), SEAMS.size()], "Riveted on: every blow costs 6% less"); tr.keep()
	for k in LAMPS:
		if p.distance_to(LAMPS[k]) > 4.0 or _rest > 0: continue
		_rest = 6.0; if prog.lamp == k and s.hull > 99.0: continue
		s.hull = 100.0; prog.lamp = k; prog.back = done.filter(func(r): return not (HALL[r] as Rect2).grow(2.0).has_point(LAMPS[k])); tr.keep(); tr.say(LAMPS[k], "Rested"); Sfx.play("discover", .5, .8); Game.puff.emit(LAMPS[k], .4)
	if not prog.won and opened and lift > .5 and p.x > 1017.5: bar("gate", true); opened = false; Sfx.play("creak", 1.0, .5); Sfx.play("thud", 1.0, .5); Game.thump.emit(.6); tr.meet()
## Machines that came back while you slept: a few to a room, no walls round you, and they drop what they were carrying.
func _patrol(p: Vector2) -> void:
	for k in prog.back:
		if not (HALL[k] as Rect2).grow(3.0).has_point(p): continue
		prog.back.erase(k); var l: Array = PATROL[k]; for kind in l: var f := tr.spawn(kind, tr.somewhere(HALL[k], 9.0)); f.home = HALL[k]; f.tag = k; Game.puff.emit(f.at, .7)
		return
func _found(a: String, b: String) -> void: note = [a, b]; new_ = 6.0; Sfx.play("rare", 1.0); Sfx.play("discover", .8, .7); Game.thump.emit(.3); tr.main.freeze(260, .2)
func cleared() -> void: done.append(here_); here_ = ""; tr.keep()
func _ring(k: String) -> void:
	prog.bells.append(k); bells[k].swing = 1.0; Sfx.play("rare", 1.0, .5); Sfx.play("discover", .8, .6); Game.thump.emit(.4); Game.puff.emit(BELLS[k], 1.0); tr.keep()
	if prog.bells.size() < bells.size(): tr.say(BELLS[k], "One bell more"); return
	opened = true; bar("gate", false); tr.say(BELLS[k], "The gate is open"); tr.main.hud.announce("The city stirs"); Sfx.play("rumble", 1.0, .7); Game.thump.emit(.9)
## Where to go next: for the test pilot, never told to the player.
func next_stop(_p: Vector2) -> Vector2:
	if opened: return GATE + Vector2(7, 0)
	if not "lower" in prog.bells: return BELLS.lower
	if not prog.winch: return WINCH
	return BELLS.loft

func stir(dt: float) -> void:
	for a in arms: if typeof(a.foe) == TYPE_OBJECT and not is_instance_valid(a.foe): a.foe = null
	_t += dt; for k in fell: fell[k] += dt
	lift = move_toward(lift, 1.0 if opened else 0.0, dt * (.55 if opened else 2.4)); if opened and lift > 0 and lift < 1 and tr: Game.thump.emit(.05)
	for a in arms: a.gone = move_toward(a.gone, 0.0 if a.foe else 1.0, dt / 1.5)
	_pose(dt)
func _pose(dt: float) -> void:
	place("gate", (bits.gate.pv as Vector2) + Vector2(sin(_t * 60.0) * 1.5 * float(lift > 0 and lift < 1), -lift * 15.5 * ppm)); bits.gate.n.visible = lift < .98
	for k in ["breach", "trap", "cover"]:
		var u: float = fell.get(k, 0.0); bits[k].n.visible = u < 1.0; place(k, (bits[k].pv as Vector2) + Vector2(0, u * u * 130.0), u * .25); bits[k].m.set_shader_parameter("gone", minf(u * 1.1, .98))
	for k in bells:
		var b: Dictionary = bells[k]; b.swing = move_toward(b.swing, 0, dt * .35); b.node.rotation.z = sin(_t * 9.0) * b.swing * .7 + _lean(BELLS[k]); b.node.position.y = BELLS[k].y + sin(_t * 1.3) * .08; b.node.visible = tr != null; b.halo.visible = tr != null; b.halo.material_override.set_shader_parameter("power", (.95 if k in prog.bells else .28 + .22 * sin(_t * 3.0)) + b.swing)
	for k in things:
		var on_: bool = tr != null and not (prog.winch if k == "winch" else k in prog.finds); var q: Array = things[k]; q[0].visible = on_; q[1].visible = on_; if on_: q[1].material_override.set_shader_parameter("power", .6 + .25 * sin(_t * 2.6)); if k != "winch": q[0].rotation.y = _t * .8
	for k in lamps: var q: Array = lamps[k]; q[0].visible = tr != null; q[1].visible = tr != null; q[1].material_override.set_shader_parameter("power", (.95 if prog.lamp == k else .4) + .06 * sin(_t * 7.0))
	for k in seams: var q: Array = seams[k]; var on_: bool = not k in prog.seams; q[0].visible = on_; q[1].visible = on_; q[0].rotation.y = _t * .7; q[1].material_override.set_shader_parameter("power", .4 + .2 * sin(_t * 2.2))
	for i in rings.size():
		var q: Array = rings[i]; var c: Dictionary = chains[i]; q[1].visible = prog.winch; var held: bool = tr != null and tr.line.get("hang", false) and tr.line.to.at.distance_to(RINGS[i]) < .5
		c.v = float(c.get("v", 0.0)) + ((_lean(RINGS[i]) * 5.0 if not held else 0.0) - float(c.get("a", 0.0)) * 14.0 - float(c.get("v", 0.0)) * 1.1) * dt; c.a = clampf(float(c.get("a", 0.0)) + c.v * dt, -.6, .6); var an: float = c.a + sin(_t * 1.1 + i) * .025
		c.node.rotation.z = an; var e: Vector2 = c.top + Vector2(sin(an), -cos(an)) * float(c.long); q[0].position = Vector3(e.x, e.y, -.6); q[0].rotation.z = an; q[1].position = Vector3(e.x, e.y, -.9); q[1].material_override.set_shader_parameter("power", .5 + .2 * sin(_t * 3.0 + i))
	for q in falls: q.visible = tr != null; q.emitting = tr != null
	for i in arms.size():
		var a: Dictionary = arms[i]; var l: Dictionary = a.limb; l.mesh.visible = a.gone < .99; if a.gone >= .99: l.new = true; continue
		var A: Vector2 = ARMS[i][0]; var B: Vector2 = ARMS[i][1]; var way := (B - A).normalized(); var n := way.orthogonal(); var f: Foe = a.foe; var out := 0.0; var quiver := 0.0
		if f: a.side = signf(f.look.dot(n) + .001); out = 1.0 if f.lunge > 0 or f.caught > 0 else (-.22 * f.wind / Foe.TELL.arm if f.wind >= 0 else 0.0); quiver = 1.0 if f.caught > 0 else .25 if f.wind >= 0 else 0.0; l.mat.set_shader_parameter("flush", clampf(f.ache + (f.wind if f.wind > 0 else 0.0), 0, 1)); l.mat.set_shader_parameter("glow", .25 + .25 * sin(_t * 4.0) + f.ache * .6)
		a.bulge = lerpf(a.bulge, out, 1.0 - exp(-dt * (16.0 if out > .5 else 5.0))); var K := PackedVector3Array(); var back: float = smoothstep(0, 1, a.gone) * 17.0
		for j in 9:
			var u := j / 8.0; var q := A.lerp(B, u * 2.0 - .5) - way * back + n * (sin(u * 8.0 + _t * .9 + i) * .55 * (1.0 + quiver) + sin(_t * 40.0) * quiver * .3); q += n * a.side * a.bulge * 6.5 * sin(clampf(u * 2.0 - .5, 0, 1) * PI)
			K.append(Vector3(q.x, q.y, lerpf(-2.6, -2.2, sin(u * PI))))
		lay(l, K, dt, 9.0)

## The chart draws itself: only water that has been seen is on it.
func _survey() -> void:
	var w := int(BOUNDS.size.x / CELL); var h := int(BOUNDS.size.y / CELL); _img = Image.create(w, h, false, Image.FORMAT_RGBA8); _wet.resize(w * h); _seen.resize(w * h); _seen.fill(0); var old: String = prog.seen
	for i in w * h: _wet[i] = int(eco.stream.clearance(_cell(i)) > .3); if i < old.length() and old[i] == "1": _seen[i] = 1; _img.set_pixel(i % w, i / w, _shade(i))
	_tex = ImageTexture.create_from_image(_img); _see(eco.sub.planar())
func _cell(i: int) -> Vector2: var w := int(BOUNDS.size.x / CELL); return Vector2(BOUNDS.position.x + (i % w + .5) * CELL, BOUNDS.end.y - (i / w + .5) * CELL)
func _shade(i: int) -> Color: return Color(.24, .66, .80, .95) if _wet[i] else Color(.05, .13, .22, .9)
## How far something hanging at p leans in the boat's wash.
func _lean(p: Vector2) -> float: return clampf(eco.sub.wash_at(p).x * .5, -.7, .7) if eco.sub else 0.0
var _last_cell := -1
func _see(p: Vector2) -> void:
	var w := int(BOUNDS.size.x / CELL); var h := int(BOUNDS.size.y / CELL); var cx := int((p.x - BOUNDS.position.x) / CELL); var cy := int((BOUNDS.end.y - p.y) / CELL); if _img == null or cx + cy * w == _last_cell: return
	_last_cell = cx + cy * w; var fresh_ := false
	for y in range(maxi(cy - 6, 0), mini(cy + 7, h)):
		for x in range(maxi(cx - 7, 0), mini(cx + 8, w)):
			var i := x + y * w; if _seen[i]: continue
			var e := _cell(i) - p; if tr and tr.march(p, e.normalized(), e.length()) < e.length() - 2.5: continue
			_seen[i] = 1; fresh_ = true; _img.set_pixel(x, y, _shade(i))
	if fresh_: _tex.update(_img)
func seen_text() -> String:
	var o := PackedStringArray(); for b in _seen: o.append("1" if b else "0")
	return "".join(o)
func known(p: Vector2) -> bool: var w := int(BOUNDS.size.x / CELL); var i := int((p.x - BOUNDS.position.x) / CELL) + int((BOUNDS.end.y - p.y) / CELL) * w; return i >= 0 and i < _seen.size() and _seen[i] == 1
func chart(h: Hud, at: Vector2, k: float) -> void:
	var o := at + Vector2(8, 8); h.plate(Rect2(at, BOUNDS.size * k + Vector2(16, 16)), Color(.02, .06, .13, .94)); h.draw_texture_rect(_tex, Rect2(o, BOUNDS.size * k), false); var S := func(p: Vector2) -> Vector2: return o + Vector2(p.x - BOUNDS.position.x, BOUNDS.end.y - p.y) * k
	var d := maxf(k * 1.5, 4.0)
	for n in stops:
		var s: Dictionary = stops[n]; if not s.on or not known((s.a + s.b) * .5): continue
		h.draw_line(S.call(s.a), S.call(s.b), Style.RED if n.begins_with("arm") else Color(.75, .55, 1.0) if n.begins_with("bar") else Style.AMBER if n != "gate" else Style.TEXT, d)
	for f: Array in FALLS: var c: Vector2 = (f[0] as Rect2).get_center(); if known(c): var q: Vector2 = S.call(c); h.draw_line(q - Vector2(0, d * 2), q + Vector2(0, d * 2), Style.TEXT, 2); h.draw_line(q + Vector2(-d, d), q + Vector2(0, d * 2), Style.TEXT, 2); h.draw_line(q + Vector2(d, d), q + Vector2(0, d * 2), Style.TEXT, 2)
	for n in LAMPS: if known(LAMPS[n]): h.draw_circle(S.call(LAMPS[n]), d, Color(1, .74, .36))
	for n in FINDS: if known(FINDS[n][0]) and not n in prog.finds: h.draw_circle(S.call(FINDS[n][0]), d, Style.TEAL)
	for n in SEAMS: if known(SEAMS[n]) and not n in prog.seams: h.draw_circle(S.call(SEAMS[n]), d * .7, Color(.72, .86, 1.0))
	for n in BELLS: if known(BELLS[n]): h.draw_circle(S.call(BELLS[n]), d, Style.AMBER if n in prog.bells else Color(.02, .05, .1)); h.draw_arc(S.call(BELLS[n]), d, 0, TAU, 16, Style.AMBER, 2)
	h.draw_circle(S.call(eco.sub.planar()), d + sin(_t * 5.0), Style.TEXT)
func advice(p: Vector2) -> String:
	if here_ != "": return ""
	if done.is_empty(): return "Hold %s to shoot    %s harpoon, again to throw    %s dash    %s sonar    %s map" % [tr.key("primary"), tr.key("secondary"), tr.key("boost"), tr.key("sonar"), tr.key("map")]
	for f in tr.foes:
		if f.gone or f.gap(p) > 9.0: continue
		if f.kind == "wall": return "Cracked. Bolts will not do it: dash at it"
		if f.kind == "arm": return "It holds on too hard for bolts" if not prog.winch else "It is stuck! Hook it with %s" % tr.key("secondary") if f.caught > 0 else "Let it swing at you, and dash through as it lands"
	for k in ["trap", "cover"]: if stops[k].on and p.distance_to((stops[k].a + stops[k].b) * .5) < 9.0: return "Hook the slab with %s and pull it down" % tr.key("secondary") if prog.winch else "Too heavy to push"
	for f: Array in FALLS: if (f[0] as Rect2).grow(5.0).has_point(p) and p.y < (f[0] as Rect2).end.y: return "%s: hook the rings, one after the other" % tr.key("secondary") if prog.winch else "Too strong to swim against"
	for k in BARS: if gates.has(k) and Geometry2D.get_closest_point_to_segment(p, BARS[k][0], BARS[k][1]).distance_to(p) < 8.0: return "Dash: ink goes through iron" if prog.ink else "Iron bars. Nothing solid gets through"
	return "The gate is open" if opened and not prog.won else ""
