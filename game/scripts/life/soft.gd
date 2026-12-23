class_name Soft
## Bodies are worked out sixty times a second and shown as often as the screen likes. The engine eases whole nodes between two steps;
## this does the same for what lives in a shader: spines, bends, lids. Without it a limb stutters beside a smooth boat.

static var live := {}          # material -> {name: [before, now, step]}

static func put(m: ShaderMaterial, n: String, v: Variant) -> void:
	var k := Engine.get_physics_frames(); var d: Dictionary = live.get_or_add(m, {}); var e = d.get(n)
	if e == null or k - int(e[2]) > 2: d[n] = [v, v, k]; m.set_shader_parameter(n, v)
	elif k == int(e[2]): e[1] = v
	else: e[0] = e[1]; e[1] = v; e[2] = k

static func flush(f: float) -> void:
	var k := Engine.get_physics_frames(); var idle: Array = []
	for m: ShaderMaterial in live:
		var d: Dictionary = live[m]
		for n: String in d.keys():
			var e: Array = d[n]
			if k - int(e[2]) > 2: m.set_shader_parameter(n, e[1]); d.erase(n)
			elif e[1] is PackedVector4Array: m.set_shader_parameter(n, _mix(e[0], e[1], f))
			else: m.set_shader_parameter(n, lerp(e[0], e[1], f))
		if d.is_empty(): idle.append(m)
	for m in idle: live.erase(m)

static func _mix(a: PackedVector4Array, b: PackedVector4Array, f: float) -> PackedVector4Array:
	if a.size() != b.size(): return b
	var o := PackedVector4Array(); o.resize(b.size())
	for i in b.size(): o[i] = a[i].lerp(b[i], f) if absf(a[i].x - b[i].x) + absf(a[i].y - b[i].y) < 40.0 else b[i]
	return o

## Weight for anything that follows a goal: quick settles in about 1 / quick seconds, soft below 1 runs a little past it and comes back.
## Exact for any step, so it cannot blow up. Returns [place, speed].
static func spring(at: Vector3, v: Vector3, goal: Vector3, quick: float, soft: float, dt: float) -> Array:
	var c := coil(quick, soft, dt); var d := at - goal; return [goal + d * c.x + v * c.y, d * c.z + v * c.w]
static func coil(quick: float, soft: float, dt: float) -> Vector4:
	var w := quick / soft; var wd := w * sqrt(1.0 - soft * soft); var e := exp(-quick * dt); var s := sin(wd * dt) / wd; var c := cos(wd * dt)
	return Vector4(e * (c + quick * s), e * s, -e * w * w * s, e * (c - quick * s))
