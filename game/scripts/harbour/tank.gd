class_name Tank
extends Node
## One aquarium tank: a separate little sea in its own viewport, built from the same rock, coral, water and animals as the
## open one. Palette globals are shared by every viewport, so the hall draws one tank per frame, setting them first.

var id: String
var def: Dictionary
var vp: SubViewport
var cam: Camera3D
var world: Node3D
var stream: WorldStream
var mood: WaterMood
var eco: Ecosystem
var at: Vector2
var size := 21.6
var px := Vector2i(562, 298)
var piece: Node3D
var ghost: MeshInstance3D
var _ghost_mat: ShaderMaterial
var _t := 0.0
var _ready_frames := 0

func setup(tid: String, pixels: Vector2i) -> void:
	id = tid; def = Data.aquarium[id]; at = Vector2(def.at[0], def.at[1]); size = def.size; px = pixels; name = "Tank_" + id
	vp = SubViewport.new(); vp.own_world_3d = true; vp.size = px; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.positional_shadow_atlas_size = 512; add_child(vp)
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = 1.0; cam.far = 260.0; vp.add_child(cam); cam.position = Vector3(at.x, at.y, 60); cam.size = size; PixelView.finish(cam)
	world = Node3D.new(); world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; vp.add_child(world)
	stream = WorldStream.new(); stream.tank = true; world.add_child(stream); mood = WaterMood.new(); mood.hour = 11.0; world.add_child(mood)
	eco = Ecosystem.new(); eco.stream = stream; eco.sub = Submarine.new(); eco.sub.position = Vector3(-9999, 0, 0); eco.sub.lights = false; world.add_child(eco)
	var h := half(); eco.pen = Rect2(at - h, h * 2.0).grow(-.5)
	var snow := Fx.flakes(); snow.position = Vector3(at.x, at.y, 0); world.add_child(snow)
	if id == "reef": eco.reef = HomeReef.new(); eco.add_child(eco.reef); eco.reef.raise(eco)          # the first tank is the painting too
	stream.update_view(at, h, true)
	if id == "midnight": _backdrop()

## The midnight tank's cliffs as painted (art/paint/midnight.py). The real rock stays, unseen, so that the animals still know where they can go.
func _backdrop() -> void:
	stream.visible = false; var h := half(); var m := MeshInstance3D.new(); var q := QuadMesh.new(); var tex: Texture2D = load("res://art/animals/midnight_tank.png"); var k := maxf(h.x * 2.0 / tex.get_width(), h.y * 2.0 / tex.get_height()) * 1.01; var z := -11.0; var s := 45.0 / (45.0 - z - 2.5)          # undoes the way the sea draws distant things smaller and higher (world_warp)
	q.size = Vector2(tex.get_width(), tex.get_height()) * k / s; m.mesh = q; m.position = Vector3(at.x, at.y - 1.5 * (1.0 - exp(z * .16)) / s, z); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/painted.gdshader"); mt.set_shader_parameter("art", tex); mt.set_shader_parameter("page", Vector2(tex.get_width(), tex.get_height())); mt.set_shader_parameter("day", 0.0); mt.set_shader_parameter("near", 1.0); m.material_override = mt; world.add_child(m)

func half() -> Vector2: return Vector2(size * px.x / px.y, size) * .5
func _exit_tree() -> void: if is_instance_valid(eco) and is_instance_valid(eco.sub): eco.sub.free()

## Matches the living tank to the book: one shoal or animal for each entry.
func restock() -> void:
	for a in eco.active: a.queue_free()
	eco.active.clear(); var stock: Dictionary = Aquarium.rec(id).get("stock", {}); var r := RandomNumberGenerator.new(); r.seed = hash(id)
	for sp in stock:
		var d: Dictionary = Data.species[sp]; var n := int(stock[sp].n)
		for k in (1 if d.kind == "school" else n):
			var spot := _spot(d, r); var a: Node3D
			if d.kind == "school": var s := School.new(); s.fixed_n = n; a = s
			else: a = Creature.new()
			eco.add_child(a); a.setup(eco, sp, spot, r.randi())
			if a is Creature: a.variant = 0; a.mat.set_shader_parameter("variant", 0.0)
			if k < stock[sp].variants.size():
				if a is School: a.variant = int(stock[sp].variants[0]); a.variant_of = 0
				else: a.variant = int(stock[sp].variants[k]); a.mat.set_shader_parameter("variant", float(a.variant))
			eco.active.append(a)
	_dress(); for i in 240: eco.step(1.0 / 30.0)

func _spot(d: Dictionary, r: RandomNumberGenerator) -> Vector2:
	if d.kind == "octopus" and id == "reef": return PaintedScene.DEN
	var h := half() * .74; var best := at; var bc := -9.0
	for i in 60:
		var p := at + Vector2(r.randf_range(-h.x, h.x), r.randf_range(-h.y, h.y * .8)); var c := stream.clearance(p) + r.randf() * 2.0
		if d.kind in ["crab", "octopus"]: c = (4.0 - absf(stream.clearance(p) - .6)) - (p.y - at.y) * .15
		if stream.clearance(p) > .4 and c > bc: bc = c; best = p
	return best

func _dress() -> void:
	if piece: piece.queue_free(); piece = null
	if ghost: ghost.queue_free(); ghost = null
	var r := Aquarium.rec(id); var it: String = r.get("piece", ""); var show: String = r.get("show", "")
	if it != "":
		piece = (load("res://models/loot_%s.glb" % it) as PackedScene).instantiate(); world.add_child(piece); var m := WorldStream._mat("kit"); var box := AABB()
		for c in piece.find_children("*", "MeshInstance3D", true, false): c.material_override = m; box = box.merge(c.get_aabb())
		var k := 2.3 / maxf(maxf(box.size.x, box.size.y), .3); piece.scale = Vector3.ONE * k; var p := at + Vector2(half().x * .12, 0)
		while stream.clearance(p) > .2 and p.y > at.y - half().y + 1.0: p.y -= .2
		piece.position = Vector3(p.x, p.y - box.position.y * k - .1, 1.2); piece.rotation = Vector3(0, -.4, .06)
	if show != "":
		ghost = MeshInstance3D.new(); ghost.mesh = eco.mesh_of(show if show != "ruin_octopus" else "titan_head"); var d: Dictionary = Data.species[show]; var ln: float = ghost.mesh.get_aabb().size.x
		ghost.scale = Vector3.ONE * (half().x * .85 / maxf(ln, .1)); _ghost_mat = Submarine.rig_mat({"rig": {"whale": 4, "emperor": 3}.get(d.kind, int(d.rig)), "body": ln, "beat": minf(float(d.get("beat", 2.0)), 3.0), "amp": .08, "ghost": 1.0}); ghost.material_override = _ghost_mat
		ghost.extra_cull_margin = 40; ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(ghost)

func step(dt: float) -> void:
	_t += dt; eco.step(dt)
	if ghost:
		var u := sin(_t * .09); ghost.position = Vector3(at.x + u * half().x * .55, at.y + 2.0 + sin(_t * .31) * 1.2, -7.0); ghost.rotation.y = lerp_angle(ghost.rotation.y, 0.0 if cos(_t * .09) > 0 else PI, minf(dt * .8, 1))

## Sets this tank's sea as the one being drawn, for this frame only.
func draw() -> void:
	RenderingServer.global_shader_parameter_set("g_cam", cam.position); RenderingServer.global_shader_parameter_set("g_size", size)
	RenderingServer.global_shader_parameter_set("g_sonar", Vector4.ZERO); RenderingServer.global_shader_parameter_set("g_sub", Vector4(-9999, 0, 0, 0))
	mood.apply(at); vp.render_target_update_mode = SubViewport.UPDATE_ONCE
