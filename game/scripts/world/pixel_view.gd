class_name PixelView
extends CanvasLayer
## Renders the 3D world at low internal resolution, snaps the camera to texels, scrolls the remainder.

const M := 2
var vp: SubViewport
var cam: Camera3D
var rect: ColorRect
var size := 22.5              # metres visible vertically
var pos := Vector2.ZERO       # unsnapped camera centre
var internal_h := 360
var _mat: ShaderMaterial

func _init() -> void:
	layer = 0
	vp = SubViewport.new(); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.positional_shadow_atlas_size = 1024; vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = 1.0; cam.far = 260.0; cam.position.z = 60
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(cam)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); q.mesh = qm; q.extra_cull_margin = 16384
	var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/post3d.gdshader"); pm.render_priority = -100; q.material_override = pm
	q.position.z = -30; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cam.add_child(q)
	rect = ColorRect.new(); rect.set_anchors_preset(Control.PRESET_FULL_RECT); rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/upscale.gdshader"); rect.material = _mat; add_child(rect)

func _ready() -> void:
	_mat.set_shader_parameter("world", vp.get_texture())
	_mat.set_shader_parameter("margin", Vector2(M, M))
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	var w := get_viewport().get_visible_rect().size
	vp.size = Vector2i(int(ceil(internal_h * w.x / w.y / 2.0)) * 2 + M * 2, internal_h + M * 2)

func set_internal_height(h: int) -> void:
	internal_h = h; if is_inside_tree(): _resize()

func aspect() -> float: return float(vp.size.x - M * 2) / float(vp.size.y - M * 2)
func half() -> Vector2: return Vector2(size * aspect(), size) * .5

func place(center: Vector2, view_size: float) -> void:
	size = view_size; pos = center
	var texel := size / internal_h
	var s := (center / texel).floor() * texel
	cam.position = Vector3(s.x, s.y, 60)
	cam.size = size + texel * M * 2
	var rem := (center - s) / texel
	_mat.set_shader_parameter("scroll", Vector2(rem.x, -rem.y))
	RenderingServer.global_shader_parameter_set("g_cam", cam.position)
	RenderingServer.global_shader_parameter_set("g_size", size)

func screen_to_world(p: Vector2) -> Vector2:
	var w := get_viewport().get_visible_rect().size
	var u := p / w - Vector2(.5, .5)
	return pos + Vector2(u.x * size * aspect(), -u.y * size)

func world_to_screen(p: Vector2) -> Vector2:
	var w := get_viewport().get_visible_rect().size
	var u := (p - pos) / Vector2(size * aspect(), -size)
	return (u + Vector2(.5, .5)) * w

## Mirrors world_warp() in common.gdshaderinc: where a 3D point appears in the gameplay plane.
func warp(p: Vector3) -> Vector2:
	var d := signf(p.z) * maxf(absf(p.z) - 2.5, 0.0)
	var q := (Vector2(p.x, p.y) - pos) * (45.0 / (45.0 - d))
	q.y += 1.5 * (1.0 - exp(p.z * .16)) if p.z < 0.0 else -p.z * .24
	return pos + q

func warp_scale(z: float) -> float:
	var d := signf(z) * maxf(absf(z) - 2.5, 0.0)
	return 45.0 / (45.0 - d)

func grab() -> Image:
	return vp.get_texture().get_image()
