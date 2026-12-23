class_name PixelView
extends CanvasLayer
## Renders the 3D world at low internal resolution, snaps the camera to texels, scrolls the remainder.

const M := 2
var vp: SubViewport
var cam: Camera3D
var rect: ColorRect
var size := 22.5              # metres visible vertically
var pos := Vector2.ZERO       # unsnapped camera centre
var internal_h := 540.0         # texels down the screen, set so each is a whole number of screen pixels
var want_h := 540
var _mat: ShaderMaterial

func _init() -> void:
	layer = 0
	vp = SubViewport.new(); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.positional_shadow_atlas_size = 1024; vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = 1.0; cam.far = 260.0; cam.position.z = 60
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(cam)
	_post = finish(cam, 1.0)
	rect = ColorRect.new(); rect.set_anchors_preset(Control.PRESET_FULL_RECT); rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/upscale.gdshader"); rect.material = _mat; add_child(rect)

## The full-screen pass every underwater camera carries.
static func finish(c: Camera3D, contour := 0.0) -> ShaderMaterial:
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); q.mesh = qm; q.extra_cull_margin = 16384
	var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/post3d.gdshader"); pm.render_priority = -100; pm.set_shader_parameter("contour", contour)
	if contour > 0.0: var i := Image.new(); i.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/solid.png")); pm.set_shader_parameter("rock", ImageTexture.create_from_image(i))
	q.material_override = pm
	q.position.z = -30; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.add_child(q); return pm

## How strongly the sailing plane is picked out; painted set pieces keep their own light.
var _post: ShaderMaterial
var contour := 1.0
func pick_out(k: float) -> void: contour = k; _post.set_shader_parameter("contour", k)

func _ready() -> void:
	_mat.set_shader_parameter("world", vp.get_texture())
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	var q := fit(get_tree().root.size, want_h); internal_h = q.rows; vp.size = q.size; q.apply.call(_mat)

## Buffer size and scale for a picture about `rows` texels high on a screen of this many real pixels.
static func fit(win: Vector2i, rows: int) -> Dictionary:
	var w := Vector2(maxi(win.x, 64), maxi(win.y, 64)); var k := maxf(roundf(w.y / rows), 1.0)
	return {"rows": w.y / k, "size": Vector2i(int(ceil(w.x / k / 2.0)) * 2 + M * 2, int(ceil(w.y / k / 2.0)) * 2 + M * 2), "apply": func(m: ShaderMaterial): m.set_shader_parameter("screen", w); m.set_shader_parameter("zoom", k)}

func set_internal_height(h: int) -> void:
	want_h = h; if is_inside_tree(): _resize()

func aspect() -> float: return float(maxi(get_tree().root.size.x, 1)) / maxi(get_tree().root.size.y, 1)
func half() -> Vector2: return Vector2(size * aspect(), size) * .5

## At speed the picture moves in whole texels, the boat and the camera together, so nothing on the hull shimmers. Standing still it scrolls smoothly.
var _lock := 0.0
var _apart := Vector2.ZERO
var drawn := Vector2.ZERO           # where the boat is shown
func place(center: Vector2, view_size: float, sub: Submarine = null, boat := Vector2.ZERO, dt := 0.0) -> void:
	size = view_size; pos = center
	var texel := size / internal_h
	var s := (center / texel).floor() * texel; var keep := 1.0
	if sub:
		_lock = move_toward(_lock, 1.0 if sub.velocity().length() > 1.6 and not sub.docked else 0.0, dt * 5.0); var b := (boat / texel).round(); var o := (center - boat) / texel
		if absf(o.x - _apart.x) > .8: _apart.x = roundf(o.x)
		if absf(o.y - _apart.y) > .8: _apart.y = roundf(o.y)
		sub.nudge((b * texel - boat) * _lock); drawn = boat + (b * texel - boat) * _lock; if _lock > .5: s = (b + _apart) * texel; keep = 1.0 - smoothstep(.5, 1.0, _lock)
	cam.position = Vector3(s.x, s.y, 60)
	cam.size = texel * vp.size.y
	var rem := (center - s) / texel * keep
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

## Crop of the rendered world under a gameplay-plane rectangle, developed at the given exposure.
func grab_rect(r: Rect2, ev := 0.0) -> Image:
	if DisplayServer.get_name() == "headless": return Image.create(90, 60, false, Image.FORMAT_RGB8)    # logic tests have no framebuffer
	var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8)
	var k := internal_h / size; var c := Vector2(img.get_size()) * .5
	var p := Vector2i(c + Vector2(r.position.x - pos.x, -(r.end.y - pos.y)) * k); var q := Rect2i(p, Vector2i(r.size * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if q.size.x < 8 or q.size.y < 8: return img
	img = img.get_region(q); if absf(ev) > .05: _expose(img, exp2_(ev))
	return img

static func exp2_(x: float) -> float: return pow(2.0, x)
static func _expose(img: Image, k: float) -> void:
	var d := img.get_data()
	for i in d.size(): d[i] = mini(int(d[i] * k), 255)
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8, d)

func grade(flash: float, ev: float) -> void:
	_mat.set_shader_parameter("flash", flash); _mat.set_shader_parameter("exposure", ev)
