shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
uniform vec4 tint : source_color = vec4(.6, 1., .9, 1.);
uniform float power = .3;
uniform float day = 0.0;       // 1: sunlight, fades with the hour
void vertex() { vec3 w = world_warp((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0); }
void fragment() {
	float x = UV.x * 2.0 - 1.0, k = smoothstep(1.0, .25, abs(x)) * pow(1.0 - UV.y, 1.3) * smoothstep(0.0, .04, UV.y);
	k *= .55 + .45 * noise2(vec2(UV.x * 9.0 + g_time * .10, 3.0)) + .25 * noise2(vec2(UV.x * 23.0 - g_time * .14, 8.0)); k = floor(k * 16.0 + .5) / 16.0;
	ALBEDO = tint.rgb * k * power * mix(1.0, clamp(g_env.x, 0.0, 1.0), day);
	OUT_ADD
}
