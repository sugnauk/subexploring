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
	env.glow_enabled = true; env.glow_intensity = .55; env.glow_bloom = .04; env.glow_hdr_threshold = 1.05; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7: env.set("glow_levels/%d" % (i + 1), [.6, .8, .5, .2, 0, 0, 0][i])
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

func apply(y: float, _dt := 0.0) -> void:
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
	RenderingServer.global_shader_parameter_set("g_water_top", c[0])
	RenderingServer.global_shader_parameter_set("g_water_mid", c[1])
	RenderingServer.global_shader_parameter_set("g_water_low", c[2])
	RenderingServer.global_shader_parameter_set("g_shade", c[3])
	RenderingServer.global_shader_parameter_set("g_env", Vector4(f.call(5) * day, f.call(6) * day, f.call(7) * lerpf(1.0, .55, night), f.call(8)))
	env.background_color = c[1]

## 0..1 natural light at a depth, as the photo meter sees it.
func brightness(y: float) -> float:
	var i := 0
	while i < KEYS.size() - 2 and y < KEYS[i + 1][0]: i += 1
	return lerpf(KEYS[i][5], KEYS[i + 1][5], clampf(inverse_lerp(KEYS[i][0], KEYS[i + 1][0], y), 0, 1)) * lerpf(1.0, .12, night)
