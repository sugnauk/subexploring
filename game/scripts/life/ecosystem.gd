class_name Ecosystem
extends Node3D
## Places populations deterministically from the world seed, simulates those near the player,
## and answers questions other systems ask about living things.

const SIM_RANGE := 58.0
const VARIANT := ["", "Albino", "Golden", "Melanistic"]
const RARITY := {"common": 1.0, "uncommon": 1.7, "rare": 3.0, "epic": 5.5, "legendary": 10.0}

var stream: WorldStream
var trench: Trench
var sub: Submarine
var time := 0.0
var hour := 10.0
var night := 0.0
var sites: Array = []          # {id, at, seed, node}
var active: Array = []
signal shed(item: String, uid: String, at: Vector2)
signal charted(at: Vector2, r: float)
var pen := Rect2()            # set in an aquarium: nobody leaves
func within(p: Vector2, m: float) -> Vector2: return Vector2(clampf(p.x, pen.position.x + m, pen.end.x - m), clampf(p.y, pen.position.y + m * .6, pen.end.y - m * .8))
var pinged := false            # active sonar this tick
var torch := false
func giant_near(p: Vector2, r := 60.0) -> Giant:
	for a in active: if a is Giant and (a.stage as Rect2).grow(10).has_point(p) and a.plan().distance_to(p) < r: return a
	return null
func emperor() -> Emperor:
	for a in active: if a is Emperor: return a
	return null
var quarter: Quarter          # streets of the Sleeping City (play/quarter.gd): scenery, until a dive comes through
var reef: HomeReef              # the painted water at the Overlook: scenery, not a record
var _meshes := {}
var _mats := {}

static func roll_variant(r: RandomNumberGenerator, k := 1.0) -> int:
	var x := r.randf()
	return 1 if x < .012 * k else (2 if x < .017 * k else (3 if x < .030 * k else 0))

func populate(world_seed: int) -> void:
	var r := RandomNumberGenerator.new()
	for id in Data.species:
		var d: Dictionary = Data.species[id]; r.seed = hash(id) ^ world_seed; var placed: Array[Vector2] = []
		if id == "octopus": placed.append(PaintedScene.DEN)         # the den in the reference composition
		if id == "angelfish": placed.append(Vector2(106.0, -13.6))
		if id == "turtle": placed.append(Vector2(110.5, -10.8))
		if id == "sperm_whale": placed.append(Vector2(392, -66))
		if d.has("home"): placed.append(Vector2(d.home[0], d.home[1]))
		var tries := 0; var xr: Array = d.get("x", [42, 434])
		while placed.size() < int(d.sites) and tries < 900:
			tries += 1
			var p := Vector2(r.randf_range(xr[0], xr[1]), r.randf_range(d.y[0], d.y[1])); var c := stream.clearance(p)
			var need := 1.2 + float(d.scale) * float(d.body) * .4
			if c < need or (d.has("cave") and c > 3.05): continue
			if d.kind in ["school", "turtle", "shark"] and c < 2.4: continue
			if placed.any(func(q: Vector2) -> bool: return q.distance_to(p) < 17.0): continue
			placed.append(p)
		for z in d.get("zones", []):          # the same animals, living further out
			var n := 0; tries = 0
			while n < int(z[4]) and tries < 400:
				tries += 1; var p := Vector2(r.randf_range(z[0], z[1]), r.randf_range(z[2], z[3]))
				if stream.clearance(p) < maxf(1.2 + float(d.scale) * float(d.body) * .4, 2.0 if d.kind == "school" else 0.0): continue
				placed.append(p); n += 1
		if d.kind != "giant": placed = placed.filter(func(q: Vector2) -> bool: return not PaintedScene.owns(q) or PaintedScene.cast(id, q))          # nothing swims across a painting but what was painted there
		for i in placed.size(): sites.append({"id": id, "at": placed[i], "seed": hash([id, i, world_seed]), "node": null})

func mesh_of(id: String) -> Mesh:
	if not _meshes.has(id): _meshes[id] = WorldStream.glb_mesh("res://models/%s.glb" % id)
	return _meshes[id]

func school_material(id: String) -> ShaderMaterial:
	if not _mats.has(id) and PaintedSkin.has(id): _mats[id] = PaintedSkin.paint(id); _mats[id].set_shader_parameter("school", 1.0)
	if not _mats.has(id): _mats[id] = Submarine.rig_mat({"rig": 1, "use_instance": 1.0, "beat": 9.0, "amp": .17})
	return _mats[id]

func is_awake(d: Dictionary) -> bool:
	return pen.has_area() or d.active == "any" or (d.active == "night") == (night > .5)

func current_at(p: Vector2) -> Vector2:
	# tidal set along the reef, quickening through the arch and over the lip of the Drop
	var k := .30 + 1.7 * exp(-pow((p.x - 158) / 11.0, 2) - pow((p.y + 18) / 7.0, 2)) + 1.3 * exp(-pow((p.x - 318) / 16.0, 2) - pow((p.y + 26) / 9.0, 2))
	return Vector2(sin(time * .035) * k, cos(time * .05 + p.x * .05) * .10) + (quarter.flow_at(p) if quarter and quarter.tr else Vector2.ZERO)

## Push away from rock, from the baked distance raster.
func avoid(p: Vector2, r: float) -> Vector2:
	var c := stream.clearance(p)
	var top := maxf(0, p.y + 1.6) * -1.0
	if c > r: return Vector2(0, top)
	var e := 1.0
	var g := Vector2(stream.clearance(p + Vector2(e, 0)) - stream.clearance(p - Vector2(e, 0)), stream.clearance(p + Vector2(0, e)) - stream.clearance(p - Vector2(0, e)))
	return (g.normalized() if g.length() > .001 else Vector2.UP * -1) * clampf((r - c) / r, 0, 1.5) + Vector2(0, top)

func nearest_school(p: Vector2, r: float) -> School:
	var best: School = null
	for a in active:
		if a is School and a.center.distance_to(p) < r: best = a; r = a.center.distance_to(p)
	return best

func update_sites(at: Vector2) -> void:
	var by: bool = not pen.has_area() and at.distance_to(PaintedScene.REEF) < SIM_RANGE + (14.0 if reef else 0.0)
	var close: bool = not pen.has_area() and Quarter.BOUNDS.grow(34.0 if quarter == null else 60.0).has_point(at)
	if close and quarter == null: quarter = Quarter.new(); add_child(quarter); quarter.raise(self)
	elif quarter and not close and quarter.tr == null: quarter.queue_free(); quarter = null
	if by and reef == null: reef = HomeReef.new(); add_child(reef); reef.raise(self)
	elif reef and not by and not pen.has_area(): reef.queue_free(); reef = null
	for s in sites:
		var whale: bool = Data.species[s.id].kind in ["whale", "emperor", "giant"]; var near: bool = s.at.distance_to(at) < (150.0 if whale else SIM_RANGE)
		if int(s.get("gone", 0)) > Game.p.days: continue
		if near and s.node == null:
			var nd: Node3D = School.new() if Data.species[s.id].kind == "school" else _new_animal(s.id)
			add_child(nd); nd.setup(self, s.id, s.at, s.seed); s.node = nd; active.append(nd)
		elif s.node and s.at.distance_to(at) > (170.0 if whale else SIM_RANGE + 14) and _pos(s.node).distance_to(at) > SIM_RANGE:
			active.erase(s.node); s.node.queue_free(); s.node = null

func _new_animal(id: String) -> Creature:
	match id:
		"giant_squid": return Emperor.new()
		"ruin_octopus": return RuinOctopus.new()
		"anvil_crab": return AnvilCrab.new()
		"oarfish": return RibbonFish.new()
		"lantern_string": return LanternVents.new()
		"stoker": return BoilerRoom.new()
		"purser": return EngineHold.new()
		"ghost_ray", "cave_shoal", "deck_mackerel", "garden_ray", "kelp_dancer": return PaintedScene.new()
		"young_cone": return YoungVolcano.new()
		"magma_heart": return MagmaChamber.new()
		"doorkeeper": return TideDoor.new()
		"breaker": return Breaker.new()
		"old_whale": return OldWhale.new()
		"lantern_jelly": return LanternJelly.new()
	return Creature.new()

static func _pos(n: Node3D) -> Vector2: return n.center if n is School else n.plan()

func step(dt: float) -> void:
	time += dt
	for a in active: a.step(dt)
	if reef: reef.stir(dt)
	if quarter: quarter.stir(dt)
	pinged = false

## Everything photographable or audible right now.
func subjects() -> Array:
	var out := []
	for a in active:
		var d: Dictionary = a.def
		if a is School:
			for i in a.n: out.append({"id": a.id, "at": a.P[i], "r": a.radius() * a.sz[i], "state": a.state, "variant": a.variant if i == a.variant_of else 0, "size": a.size_k * a.sz[i], "speed": a.V[i].length(), "camo": 0.0, "ref": a})
		elif a.mesh.visible:
			out.append({"id": a.id, "at": a.pos, "r": a.radius(), "state": a.label(), "variant": a.variant, "size": a.size_k, "speed": a.vel.length(), "camo": a.camo, "ref": a})
	return out
