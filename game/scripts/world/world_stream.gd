class_name WorldStream
extends Node3D
## Streams baked terrain chunks, collision, dressing and parallax layers around the submarine.

const MARGIN := 34.0          # metres loaded beyond the view
const KEEP := 60.0
const SWAY := {"kelp": 1.15, "tree": .35, "orb_": .30, "lume": .4, "weed": .55, "grass": .28, "fan_": .22, "moss": .10}
const FAR_Z := -150.0

static var _shared := {}
var tank := false             # no foreground dressing behind glass
var index: Dictionary
var pack: PackedByteArray
var solid: Image
var bounds: Rect2
var mats := {}
var prop_meshes := {}
var chunks := {}              # Vector2i -> Node3D | null while building
var backdrop_meshes := {}
var layer_nodes: Array = []   # [node, x, halfwidth]
var _pending := {}
var _h := 0.5

func _ready() -> void:
	if _shared.is_empty():        # aquarium tanks open further views of the same sea
		var im := Image.new(); im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/solid.png"))
		_shared = {"index": JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")), "pack": FileAccess.get_file_as_bytes("res://world/world.pack"), "solid": im}
	index = _shared.index; pack = _shared.pack; solid = _shared.solid
	var b: Array = index.bounds
	bounds = Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1])
	_h = index.h
	mats.terrain = _mat("terrain")
	mats.seabed = _mat("terrain", {"seabed": 1.0})
	_build_far_floor()
	_build_apron()
	_build_surface()
	for l in index.layers: _add_layer(l)
	_add_props(index.hero, self, Transform3D.IDENTITY, 0.0)
	if not tank: _build_foreground()

static var _cut_tex: Texture2D
static func _cut() -> Texture2D:
	if _cut_tex == null: var i := Image.new(); i.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/cutaway.png")); _cut_tex = ImageTexture.create_from_image(i)
	return _cut_tex

static func _mat(shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in params: m.set_shader_parameter(k, params[k])
	if shader in ["terrain", "prop", "kit"]: m.set_shader_parameter("cutaway", _cut())
	return m

# ---------------------------------------------------------------- queries
## Approximate metres of open water around p (negative inside rock). Cheap: reads the baked raster.
func clearance(p: Vector2) -> float:
	var x := clampi(int((p.x - bounds.position.x) / _h), 0, solid.get_width() - 1)
	var y := clampi(int((bounds.end.y - p.y) / _h), 0, solid.get_height() - 1)
	return (solid.get_pixel(x, y).r8 - 128.0) / 40.0

func floor_y(x: float) -> float:
	var f: Array = index.floor; var i := clampf((x - bounds.position.x) / float(index.floor_step), 0, f.size() - 1.01)
	return lerpf(f[int(i)], f[int(i) + 1], i - int(i))

## Sea bed seen behind the action: on the Banks that is the plateau, not the floor far beneath it.
func bed_y(x: float) -> float:
	var f: Array = index.bed; var i := clampf((x - bounds.position.x) / float(index.floor_step), 0, f.size() - 1.01)
	return lerpf(f[int(i)], f[int(i) + 1], i - int(i))

## First solid point along a ray in the gameplay plane; returns travelled distance or max_d.
func march(from: Vector2, dir: Vector2, max_d: float) -> float:
	var d := 0.0
	while d < max_d:
		var c := clearance(from + dir * d)
		if c < 0.0: return d
		d += maxf(c * .8, .4)
	return max_d

# ---------------------------------------------------------------- streaming
func update_view(center: Vector2, half: Vector2, blocking := false) -> void:
	var cs := float(index.chunk); var o := bounds.position
	var r := Rect2(center - half, half * 2).grow(MARGIN)
	for cx in range(int(floor((r.position.x - o.x) / cs)), int(floor((r.end.x - o.x) / cs)) + 1):
		for cy in range(int(floor((r.position.y - o.y) / cs)), int(floor((r.end.y - o.y) / cs)) + 1):
			var k := Vector2i(cx, cy)
			if chunks.has(k) or _pending.has(k): continue
			var e = index.chunks.get("%d,%d" % [cx, cy])
			if e == null: chunks[k] = null; continue
			var job := {"data": null}; _pending[k] = {"job": job, "task": WorkerThreadPool.add_task(_decode.bind(job, e))}          # once started, the job is the worker's alone: writing to it from here crashed about one run in twelve
	for k in _pending.keys():
		var t: Dictionary = _pending[k]
		if blocking or WorkerThreadPool.is_task_completed(t.task):
			WorkerThreadPool.wait_for_task_completion(t.task)
			_finish(k, t.job.data); _pending.erase(k)
			if not blocking: break    # at most one upload per frame
	for k in chunks.keys():
		var c := o + (Vector2(k) + Vector2(.5, .5)) * cs
		var d := (c - center).abs() - half - Vector2(cs, cs) * .5
		if maxf(d.x, d.y) > KEEP:
			if chunks[k]: chunks[k].queue_free()
			chunks.erase(k)
	for l in layer_nodes:
		l[0].visible = absf(l[1] - center.x) < half.x * 2.6 + l[2]

## Workers read this node's tables: let them finish before it goes.
func _exit_tree() -> void:
	for t in _pending.values(): WorkerThreadPool.wait_for_task_completion(t.task)
	_pending.clear()

func _blob(a: Array) -> PackedByteArray:
	return pack.slice(a[0], a[0] + a[1]).decompress(a[2], FileAccess.COMPRESSION_ZSTD)

func _mesh_arrays(e: Dictionary) -> Array:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _blob(e.v).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _blob(e.n).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = _blob(e.c).to_color_array()
	a[Mesh.ARRAY_INDEX] = _blob(e.i).to_int32_array()
	return a

## Runs on a worker: touches only its own job, never the shared tables.
func _decode(job: Dictionary, e: Dictionary) -> void:
	var seg := _blob(e.seg).to_float32_array() if int(e.seg[2]) > 0 else PackedFloat32Array()
	var faces := PackedVector3Array()
	for i in range(0, seg.size(), 4):
		var a := Vector3(seg[i], seg[i + 1], -3); var b := Vector3(seg[i + 2], seg[i + 3], -3); var z := Vector3(0, 0, 6)
		faces.append_array([a, b, b + z, a, b + z, a + z])
	job.data = {"mesh": _mesh_arrays(e), "faces": faces, "props": e.props}

func _finish(k: Vector2i, d) -> void:
	var n := Node3D.new(); add_child(n); chunks[k] = n
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d.mesh)
	var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mats.terrain; mi.extra_cull_margin = 12; n.add_child(mi)
	if d.faces.size() > 0:
		var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0
		var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true
		sh.set_faces(d.faces); cs.shape = sh; body.add_child(cs); n.add_child(body)
	_add_props(d.props, n, Transform3D.IDENTITY, 0.0)

# ---------------------------------------------------------------- dressing
static func glb_mesh(path: String, node := "") -> Mesh:
	var s: Node = (load(path) as PackedScene).instantiate()
	var found: Mesh = null
	for c in s.find_children("*", "MeshInstance3D", true, false):
		if node == "" or c.name == node: found = c.mesh; break
	s.free()
	return found

const KIT := ["wrec", "grav", "loot", "plan", "ruin", "cave", "crys", "lava", "gian"]
func prop_material(kind: String) -> ShaderMaterial:
	if kind.left(4) in KIT:
		if not mats.has("kit"): mats.kit = _mat("kit")
		return mats.kit
	var key := kind.left(4)
	if not mats.has(key):
		mats[key] = _mat("prop", {"sway": SWAY.get(key, .0), "stone": 1.0 if key == "boul" else 0.0})
	return mats[key]

func _add_props(groups: Dictionary, parent: Node3D, _xf: Transform3D, cull: float) -> void:
	for kind in groups:
		if not prop_meshes.has(kind): prop_meshes[kind] = glb_mesh("res://models/%s.glb" % kind, "Tree" if kind.begins_with("orb_tree") else "")
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = prop_meshes[kind]
		var list: Array = groups[kind]; mm.instance_count = list.size()
		for i in list.size():
			var r: Array = list[i]   # x y z scale yaw tilt rnd
			var b := Basis(Vector3.BACK, -r[5]) * Basis(Vector3.UP, r[4])
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * float(r[3])), Vector3(r[0], r[1], r[2])))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = prop_material(kind)
		mi.extra_cull_margin = maxf(12, cull); parent.add_child(mi)
		if kind.begins_with("orb_tree"):
			if not mats.has("orb"): mats.orb = _mat("orb"); prop_meshes.orbs = {}
			if not prop_meshes.orbs.has(kind): prop_meshes.orbs[kind] = glb_mesh("res://models/%s.glb" % kind, "Glass")
			var g := MultiMesh.new(); g.transform_format = MultiMesh.TRANSFORM_3D; g.mesh = prop_meshes.orbs[kind]; g.instance_count = list.size()
			for i in list.size(): g.set_instance_transform(i, mm.get_instance_transform(i))
			var gi := MultiMeshInstance3D.new(); gi.multimesh = g; gi.material_override = mats.orb; gi.extra_cull_margin = 12; gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(gi)
		if kind.begins_with("moss") or kind.begins_with("grass"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add_layer(l: Array) -> void:
	var e: Dictionary = index.backdrops[l[0]]
	if not backdrop_meshes.has(l[0]):
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _mesh_arrays(e)); backdrop_meshes[l[0]] = am
	var n := Node3D.new(); add_child(n)
	var s := float(l[4])
	n.position = Vector3(l[1], bed_y(l[1]) + float(l[2]), l[3])
	n.scale = Vector3(-s if int(l[5]) else s, s, s)
	var mi := MeshInstance3D.new(); mi.mesh = backdrop_meshes[l[0]]; mi.material_override = mats.terrain
	mi.extra_cull_margin = 200; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
	if l.size() < 7 or int(l[6]) == 0: _add_props(e.props, n, Transform3D.IDENTITY, 200)
	for c in n.get_children(): c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer_nodes.append([n, float(l[1]), 24.0 * s])

func _build_far_floor() -> void:
	_far_floor(bounds.position.x - 120, bounds.end.x + 120, INF)
	for d in index.get("deeps", []): _far_floor(d[0], d[1], d[2])
func _far_floor(x0: float, x1: float, level: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	var fn := FastNoiseLite.new(); fn.seed = 4; fn.frequency = .035
	var zs: Array[float] = []; var z := -12.0
	while z > FAR_Z: zs.append(z); z -= 2.0 + (-z - 12.0) * .05
	var nx := int((x1 - x0) / 3.0)
	for zz in zs:
		for i in nx + 1:
			var x := x0 + i * 3.0
			var amp := smoothstep(-12.0, -30.0, zz)
			st.set_color(Color(1, smoothstep(.15, .4, fn.get_noise_2d(x * 1.4, zz * 1.4 + 90)) * .9 * amp, 0, 1))
			st.add_vertex(Vector3(x, (bed_y(x) if level == INF else level) + .3 + fn.get_noise_2d(x, zz) * 5.0 * amp, zz))
	for j in zs.size() - 1:
		for i in nx:
			var a := j * (nx + 1) + i; var b := a + nx + 1
			for q in [a, b, a + 1, a + 1, b, b + 1]: st.add_index(q)
	st.generate_normals(true)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mats.seabed; mi.extra_cull_margin = 200
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

## Sand between the terrain's front edge and the lens.
func _build_apron() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(bounds.size.x / 2.0)
	for zz in [5.0, 8.0, 14.0, 14.2]:      # the last row is a skirt that hides the underside
		for i in n + 1:
			var x := bounds.position.x + i * 2.0
			st.set_color(Color(1, 0, 0, 1)); st.add_vertex(Vector3(x, floor_y(x) - zz * .16 - (0.0 if zz > 5.0 else .25) - (16.0 if zz > 14.1 else 0.0), zz))
	for j in 3:
		for i in n:
			var a := j * (n + 1) + i; var b := a + n + 1; var at := Vector2(bounds.position.x + i * 2.0, floor_y(bounds.position.x + i * 2.0))
			if [2.0, -4.0, -10.0, -17.0].any(func(d: float) -> bool: return PaintedScene.owns(at + Vector2(-3, d)) or PaintedScene.owns(at + Vector2(5, d))): continue          # a slope that runs through a painting stays out of it
			for q in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(q)
	st.generate_normals(true)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _mat("terrain"); mi.extra_cull_margin = 20
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _build_surface() -> void:
	var pm := PlaneMesh.new(); pm.size = Vector2(bounds.size.x + 400, 190); pm.subdivide_width = 300; pm.subdivide_depth = 20
	var mi := MeshInstance3D.new(); mi.mesh = pm; mi.position = Vector3(bounds.get_center().x, 0, -80); mi.material_override = _mat("surface")
	mi.extra_cull_margin = 200; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

## Extreme foreground: near-black coral and rock that frames the lower corners.
func _build_foreground() -> void:
	var g := {}; var rng := RandomNumberGenerator.new(); rng.seed = 12
	var add := func(kind: String, x: float, z: float, s: float, dy := 0.0) -> void:
		if PaintedScene.owns(Vector2(x, bed_y(x) + dy + 4.0)): return          # paintings bring their own
		if x > 1236.0 and x < 1436.0 and bed_y(x) + dy > -405.0: return          # the tubes and the shaft under Mount Cinder run through here
		if not g.has(kind): g[kind] = []
		g[kind].append([x, bed_y(x) + dy, z, s, rng.randf_range(-.6, .6), rng.randf_range(-.25, .25), 0.0])
	var clumps := [84.8, 113.6]
	var x := 48.0
	while x < 1580.0:
		if x < 76.0 or x > 124.0: clumps.append(x)
		x += rng.randf_range(24, 40)
	for q in [[1046.0, 0.0], [1098.0, 0.0], [868.0, -287.0], [911.0, -287.0], [838.0, -287.0], [944.0, -287.0], [1116.0, -382.0], [1164.0, -382.0], [1088.0, -382.0], [1312.0, -459.0], [1364.0, -459.0], [1288.0, -459.0]]:
		if q[1] == 0.0: clumps.append(q[0]); continue
		for i in 6: add.call("boulder_b", q[0] + rng.randf_range(-5, 5), 9.0, rng.randf_range(.6, 1.1), q[1] - bed_y(q[0]) + rng.randf_range(-.6, .5))
		for i in 2: add.call("tube_violet", q[0] + rng.randf_range(-4, 4), 7.2, rng.randf_range(.9, 1.4), q[1] - bed_y(q[0]) + .8)
	for c in clumps:
		for i in 5: add.call("boulder_b", c + rng.randf_range(-3.6, 3.6), 9.0, rng.randf_range(.5, .95), -.5)
		for i in 3: add.call(["stag_orange_a", "stag_purple_a", "stag_magenta_a"][i], c + rng.randf_range(-3.2, 3.2), 9.4, rng.randf_range(1.0, 1.5), .3)
	_add_props(g, self, Transform3D.IDENTITY, 60)
