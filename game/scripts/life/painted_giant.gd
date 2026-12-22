class_name PaintedGiant
extends Giant
## An animal cut from its painting (art/paint) and jointed where the painter drew the joints. Subclasses work in painting pixels.
## At rest every piece lies exactly where it was painted; pieces turn on their pivots and bend about handles.

const HALF := Vector2(836.0, 470.5)
var ppm := 30.0
var centre := Vector2.ZERO
var rig: Dictionary
var bits := {}               # name -> {n, z, pv, m, x, bends}

func model() -> String: return ""
static func deep(z: float) -> float: return 45.0 / (45.0 - signf(z) * maxf(absf(z) - 2.5, 0.0))
func px(p: Vector2, z: float) -> Vector3:
	var s := deep(z); var sh := 1.5 * (1.0 - exp(z * .16)) if z < 0 else -z * .24; return Vector3(centre.x + (p.x - HALF.x) / ppm / s, centre.y + (-(p.y - HALF.y) / ppm - sh) / s, z)
func world(p: Vector2) -> Vector2: return Vector2(centre.x + (p.x - HALF.x) / ppm, centre.y - (p.y - HALF.y) / ppm)
func paint_px(p: Vector2) -> Vector2: return Vector2(HALF.x + (p.x - centre.x) * ppm, HALF.y - (p.y - centre.y) * ppm)

## grids: name -> [columns, rows], for pieces that bend
func load_rig(folder: String, grids := {}) -> void:
	rig = JSON.parse_string(FileAccess.get_file_as_string("res://art/%s/rig.json" % folder)); ppm = rig._.ppm; rig.erase("_")
	for k in rig: _bit(folder, k, grids.get(k, [1, 1]))
func _bit(folder: String, k: String, grid: Array) -> void:
	var q: Dictionary = rig[k]; var at: Array = q.at; var pv := Vector2(q.pivot[0], q.pivot[1]); var u := 1.0 / ppm / deep(q.z); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx: int = grid[0]; var ny: int = grid[1]
	for i in nx:
		for j in ny:
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var t2 := Vector2((i + c.x) / nx, (j + c.y) / ny); var p := Vector2(at[0] + at[2] * t2.x, at[1] + at[3] * t2.y) - pv; st.set_uv(t2); st.set_normal(Vector3.BACK); st.add_vertex(Vector3(p.x * u, -p.y * u, 0))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/painted.gdshader"); m.set_shader_parameter("art", load("res://art/%s/%s.png" % [folder, k])); m.set_shader_parameter("day", 0.0); m.set_shader_parameter("hide_tint", .0); m.set_shader_parameter("page", Vector2(at[2], at[3]))
	if nx > 1: m.set_shader_parameter("rig", 3); m.set_shader_parameter("mpp", u)
	var n := part(st.commit(), m, self); n.top_level = true; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bits[k] = {"n": n, "z": float(q.z), "pv": pv, "m": m, "x": Transform2D(0, pv), "bends": []}; place(k, pv)

## Puts a piece's pivot at a painting pixel, turned (clockwise, as pixels go). flip -1 shows its other side.
func place(k: String, at: Vector2, ang := 0.0, flip := 1.0, size := 1.0) -> void:
	var b: Dictionary = bits[k]; var x := Transform2D(ang, at); x.x *= flip * size; x.y *= size; b.x = x; (b.n as Node3D).transform = Transform3D(Basis(Vector3.BACK, -ang) * Basis.from_scale(Vector3(flip * size, size, 1)), px(at, b.z))
## Handles, outermost first: each turns everything beyond `pivot` in direction `way` by `ang`, coming on over `run` pixels, within `side` pixels of that line.
func bends(k: String, list: Array) -> void:
	var b: Dictionary = bits[k]; var A := PackedVector4Array(); var B := PackedVector4Array(); A.resize(8); B.resize(8); b.bends = list; var pv: Vector2 = b.pv
	for i in list.size(): var q: Array = list[i]; var w: Vector2 = (q[1] as Vector2).normalized(); A[i] = Vector4(q[0].x - pv.x, q[0].y - pv.y, w.x, w.y); B[i] = Vector4(q[2], q[3], q[4] if q.size() > 4 else 1e5, 0)
	b.m.set_shader_parameter("bend_a", A); b.m.set_shader_parameter("bend_b", B); b.m.set_shader_parameter("bend_n", list.size())
## Where a painted point of a piece is now.
func on(k: String, p: Vector2) -> Vector2:
	var b: Dictionary = bits[k]; var o := p
	for q in b.bends:
		var w: Vector2 = (q[1] as Vector2).normalized(); var d := o - (q[0] as Vector2); var s: float = smoothstep(0, q[2], d.dot(w)); if q.size() > 4: s *= smoothstep(q[4], q[4] * .7, absf(d.cross(w)))
		p = q[0] + (p - (q[0] as Vector2)).rotated(q[3] * s)
	return (b.x as Transform2D) * (p - (b.pv as Vector2))
func param(names_: Array, k: String, v: Variant) -> void: for n in names_: bits[n].m.set_shader_parameter(k, v)
