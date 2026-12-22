class_name PaintedSkin
extends RefCounted
## Everyday animals worn as they were painted (art/paint/reef.py): one cut-out per species, swimming by bending where the painter drew the joints.

const PPM := 43.0
static var _info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/animals/animals.json"))
static var _quads := {}

static func has(id: String) -> bool: return _info.has(id)
static func size(id: String) -> Vector2: var s: Array = _info[id].size; return Vector2(s[0], s[1]) / PPM
static func quad(id: String) -> Mesh:
	if _quads.has(id): return _quads[id]
	var q: Dictionary = _info[id]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 24; var ny := 12
	for i in nx: for j in ny:
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var t := Vector2((i + c.x) / nx, (j + c.y) / ny); st.set_uv(t); st.set_normal(Vector3.BACK); st.add_vertex(Vector3((t.x * q.size[0] - q.pivot[0]) / PPM, (q.pivot[1] - t.y * q.size[1]) / PPM, 0))
	_quads[id] = st.commit(); return _quads[id]
static func paint(id: String) -> ShaderMaterial:
	var q: Dictionary = _info[id]; var m := ShaderMaterial.new(); m.shader = load("res://shaders/painted.gdshader"); m.set_shader_parameter("art", load("res://art/animals/%s.png" % id)); m.set_shader_parameter("page", Vector2(q.size[0], q.size[1])); m.set_shader_parameter("hide_tint", 0.0); m.set_shader_parameter("crisp", .3); m.set_shader_parameter("day", .8); return m
static func dress(mesh: MeshInstance3D, id: String, k: float) -> ShaderMaterial:
	var m := paint(id); mesh.mesh = quad(id); mesh.scale = Vector3.ONE * k; m.set_shader_parameter("rig", 3); m.set_shader_parameter("mpp", 1.0 / PPM); stir(m, id, 0.0, 0.0); return m
static func stir(m: ShaderMaterial, id: String, time: float, effort: float) -> void:
	var q: Dictionary = _info[id]; var A := PackedVector4Array(); var B := PackedVector4Array(); A.resize(8); B.resize(8); var i := 0
	for b in q.bends:
		var w := Vector2(b[2], b[3]).normalized(); A[i] = Vector4(b[0] - q.pivot[0], b[1] - q.pivot[1], w.x, w.y); B[i] = Vector4(b[4], sin(time * float(b[6]) * 2.0 - float(b[7])) * float(b[5]) * (.45 + .55 * minf(effort, 1.6)), b[8], 0); i += 1
	m.set_shader_parameter("bend_a", A); m.set_shader_parameter("bend_b", B); m.set_shader_parameter("bend_n", i)
