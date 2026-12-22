class_name Loot
extends RigidBody3D
## Something worth bringing home. Rests where it was left until a tool frees it, then obeys the water.

var uid: String
var item: String
var def: Dictionary
var cut := 0.0                # seconds of torch work left before it comes loose
var held := false
var bagged := false
var clam: Dictionary = {}     # living clam guarding it, if any
var mesh: Node3D
var mat: ShaderMaterial
var r := .5
var _rise := 0.0

func setup(id: String, it: String, at: Vector2, sits := true, z := 0.0) -> void:
	uid = id; item = it; def = Data.items[it]; cut = 2.2 if def.has("cut") else 0.0
	mesh = (load("res://models/loot_%s.glb" % it) as PackedScene).instantiate(); add_child(mesh); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/kit.gdshader")
	var box := AABB(); var first := true
	for c in mesh.find_children("*", "MeshInstance3D", true, false):
		c.material_override = mat; c.extra_cull_margin = 6; box = c.get_aabb() if first else box.merge(c.get_aabb()); first = false
	r = maxf(box.size.x, box.size.y) * .5; mesh.position.z = z
	var stands: bool = box.position.y > -.1      # crystals are modelled from the base up
	position = Vector3(at.x, at.y + (0.0 if not sits or stands else -box.position.y), 0)
	mass = maxf(float(def.mass), .3); gravity_scale = 0; linear_damp = 1.1; angular_damp = 2.5; axis_lock_linear_z = true; axis_lock_angular_x = true; axis_lock_angular_y = true
	collision_layer = 8 if def.heavy else 0; collision_mask = 1 | 8; freeze = true; freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(box.size.x * .82, box.size.y * .82, 2.4); cs.shape = sh; cs.position = Vector3(0, box.get_center().y, 0); add_child(cs)

func plan() -> Vector2: return Vector2(position.x, position.y)
func centre() -> Vector2: return plan() + Vector2(0, r * .5 if mesh.get_child_count() and cut >= 0 and def.has("cut") else 0.0)
func reachable() -> bool: return cut <= 0 and not bagged and (clam.is_empty() or float(clam.open) > .55)

func free_it() -> void:
	freeze = false; sleeping = false; clam = {}

func _physics_process(dt: float) -> void:
	if freeze: return
	if bagged:
		_rise = minf(_rise + dt * 2.2, 5.0); linear_velocity = Vector3(sin(position.y * .3) * .4, _rise, 0); collision_mask = 0
		return
	apply_central_force(Vector3(0, -mass * 2.6, 0))          # weight minus the water it displaces

func float_away() -> void:
	bagged = true; held = false; collision_layer = 0
	var b: Node3D = (load("res://models/lift_bag.glb") as PackedScene).instantiate(); b.position = Vector3(0, r + 1.0, mesh.position.z); b.scale = Vector3.ONE * (1.0 + mass * .03); add_child(b)
	for c in b.find_children("*", "MeshInstance3D", true, false): c.material_override = mat
