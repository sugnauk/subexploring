class_name WaterMood
extends Node3D
## Drives palette, sunlight, fog and glow from depth and time of day. Colours sampled from the reference art.

# world y -> palette [y, top, mid, low, shade, sun, caustic, ambient, fog]
const KEYS := [
	[0.0,    "12a6b0", "067a9e", "0aa2c4", "0a4c7c", 1.0, 1.0, .62, .078],
	[-26.0,  "0c94ac", "056c98", "088cb2", "0a4678", .95, 1.0, .60, .078],
	[-52.0,  "125d8e", "064072", "073c6d", "092a52", .45, .25, .50, .070],
	[-85.0,  "063157", "052447", "052140", "05172e", .22, .04, .42, .066],
	[-125.0, "041d41", "031530", "031a39", "041025", .07, .0,  .32, .062],
]
# painted places keep their own water: x0, y0, x1, y1, feather, [top, mid, low, shade, sun, caustic, ambient, fog], how far the water colours deepen towards true (linear) value
const REGIONS := [
	[470, -104, 536, -72, 14, ["3a8a4c", "15503f", "2a7a55", "14493e", .16, .3, .60, .020], 0.85],
	[1004, -146, 1100, -92, 22, ["0c6a70", "032c4a", "06425c", "0a2a3c", .05, .0, .46, .022], 0.8],
	[640, -300, 1016, -226, 20, ["08427e", "041e4a", "0a3a78", "12305e", .03, .0, .70, .019], 0.95],
	[1036, -396, 1236, -322, 18, ["053e56", "043044", "0a4660", "08283a", .03, .0, .66, .019], 0.8],
	[1240, -476, 1432, -398, 16, ["083468", "031d44", "07396e", "142f6c", .02, .0, .66, .017], 0.9],
	[1290, -396, 1333, -372, 10, ["0a2a30", "0a2226", "0e4a4c", "0a2024", .02, .0, .60, .016], 0.9],
	[1070, -474, 1190, -424, 16, ["0b4a90", "022a5c", "0a4488", "162c6c", .02, .0, .66, .017], 0.9],
	[612, -34, 744, 8, 16, ["38b070", "0d7a4e", "094e38", "0a3a2c", .92, .75, .50, .066], 0.45],
	[762, -36, 1000, 8, 16, ["1cbcd2", "1186aa", "1684a6", "20406e", 1.0, 1.1, .64, .060], 0.3],
	[606, -100, 1000, -44, 8, ["2a9c94", "0c6a6c", "084644", "0a3c42", .10, .0, .56, .050], 0.35],
	[474, -186, 588, -136, 14, ["0a74c0", "07508e", "052e58", "0c2644", .10, .0, .48, .040], 0.35],
	[1070, -262, 1236, -186, 18, ["12807c", "08555a", "0c3a40", "10333a", .05, .0, .52, .046], 0.45],
	[1240, -362, 1436, -216, 18, ["1c3f7c", "0b2a5c", "123464", "1c2850", .04, .0, .62, .018], 0.7],
	[1256, -364, 1400, -336, 5, ["10203e", "0a1830", "2a1a26", "101a2c", .03, .0, .50, .044], 0.9],          # the tubes beneath it
	[1346, -406, 1422, -360, 5, ["4a2018", "2a100e", "30140e", "4a1c10", .02, .0, .40, .012], 1.0],          # and the chamber under those
	[1436, -346, 1600, -236, 20, ["0b458c", "062450", "0b4686", "14407e", .03, .0, .66, .040], 1.0],
	[1498, -376, 1590, -334, 8, ["0a2c5c", "0a1e48", "10164a", "141c4c", .02, .0, .44, .040], 0.8],
	[1436, -504, 1600, -400, 22, ["4b52a4", "1a4c98", "123878", "14245c", .02, .0, .66, .040], 0.4],
	[1316, -493, 1360, -469, 10, ["10307c", "0c2a64", "1450a0", "101c50", .02, .0, .66, .014], 0.8],
	[603, -161, 646, -137, 6, ["1c68b4", "0a4c92", "0c5aa0", "26304e", .10, .0, .74, .014], 0.5],
	[651, -169, 693, -146, 5, ["1c6890", "0a3c5a", "0c4c6c", "2a2c40", .05, .0, .72, .014], 0.6],
	[697, -170, 740, -146, 5, ["1c5888", "0a2c4c", "0c4468", "2a2a3a", .05, .0, .72, .014], 0.6],
	[1121, -245, 1160, -222, 6, ["2c7078", "0a4a50", "106068", "26343c", .06, .0, .74, .014], 0.5],
	[694, -72, 736, -47, 8, ["3c566e", "0a3648", "0c5862", "2c3048", .06, .0, .74, .014], 0.4],
]
var sun: DirectionalLight3D
var env: Environment
var hour := 10.0             # 0..24
var night := 0.0

func _ready() -> void:
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-58, 28, 0); sun.light_color = Color("fff3d6")
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90; sun.shadow_bias = .06; sun.shadow_normal_bias = 1.2; sun.light_energy = 2.6
	add_child(sun)
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("0898b3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true; env.glow_intensity = .55; env.glow_bloom = .04; env.glow_hdr_threshold = 1.05 if RenderingServer.get_current_rendering_method() != "gl_compatibility" else .92; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7: env.set("glow_levels/%d" % (i + 1), [.6, .8, .5, .2, 0, 0, 0][i])
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

var pitch := 0.0              # no light at all but what the boat brings
var murk := 0.0               # ink in the water around the camera
func apply(at: Vector2) -> void:
	var y := at.y
	var i := 0
	while i < KEYS.size() - 2 and y < KEYS[i + 1][0]: i += 1
	var a: Array = KEYS[i]; var b: Array = KEYS[i + 1]
	var t := clampf(inverse_lerp(a[0], b[0], y), 0, 1)
	night = 1.0 - smoothstep(4.8, 7.2, hour) + smoothstep(17.8, 20.2, hour)
	var dusk := clampf(1.0 - absf(hour - 18.3) / 1.6, 0, 1) + clampf(1.0 - absf(hour - 6.0) / 1.4, 0, 1)
	var c := []
	for k in range(1, 5):
		var q := Color(a[k]).lerp(Color(b[k]), t)
		q = q.lerp(Color(q.r * 1.5 + .16, q.g * .72, q.b * .82), dusk * .45 * (1.0 - clampf(-y / 70.0, 0, 1)))
		c.append(q.lerp(Color(q.r * .10 + .012, q.g * .20 + .02, q.b * .34 + .06), night * .88))
	var f := func(k: int) -> float: return lerpf(a[k], b[k], t)
	var day := lerpf(1.0, .10, night)
	sun.light_color = Color("fff3d6").lerp(Color("ff9d5c"), dusk * .6).lerp(Color("8fb8ff"), night)
	var env4 := Vector4(f.call(5) * day, f.call(6) * day, f.call(7) * lerpf(1.0, .55, night), f.call(8))
	for r in REGIONS:
		var out := Vector2(maxf(maxf(r[0] - at.x, at.x - r[2]), 0), maxf(maxf(r[1] - at.y, at.y - r[3]), 0)).length(); var w := 1.0 - smoothstep(0, r[4], out)
		if w <= 0: continue
		var p: Array = r[5]; var dim: float = night * smoothstep(-60, -30, r[3])
		for k in 4:
			var q := Color(p[k]); if k < 3: q = q.lerp(q.srgb_to_linear(), r[6])
			c[k] = c[k].lerp(q.lerp(Color(q.r * .10 + .012, q.g * .20 + .02, q.b * .34 + .06), dim * .88), w)
		env4 = env4.lerp(Vector4(p[4] * day, p[5] * day, p[6] * lerpf(1.0, .55, dim), p[7]), w)
	if pitch > 0:
		for k in 4: c[k] = c[k].lerp(Color(.0006, .0008, .003), pitch * .94)
		env4 = Vector4(env4.x * (1.0 - pitch * .7), env4.y * (1.0 - pitch * .8), env4.z * (1.0 - pitch), env4.w)
	if murk > 0:
		for k in 4: c[k] = c[k].lerp(Color("04030d"), murk * .82)
		env4 = Vector4(env4.x, env4.y, env4.z * (1.0 - murk * .6), env4.w + murk * .12)
	RenderingServer.global_shader_parameter_set("g_water_top", c[0])
	RenderingServer.global_shader_parameter_set("g_water_mid", c[1])
	RenderingServer.global_shader_parameter_set("g_water_low", c[2])
	RenderingServer.global_shader_parameter_set("g_shade", c[3])
	RenderingServer.global_shader_parameter_set("g_env", env4)
	env.background_color = c[1]

## 0..1 natural light at a depth, as the photo meter sees it.
func brightness(y: float) -> float:
	var i := 0
	while i < KEYS.size() - 2 and y < KEYS[i + 1][0]: i += 1
	return lerpf(KEYS[i][5], KEYS[i + 1][5], clampf(inverse_lerp(KEYS[i][0], KEYS[i + 1][0], y), 0, 1)) * lerpf(1.0, .12, night)
