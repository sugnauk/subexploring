shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
// A column of burning ash out of a cone, as wide as what it burns.
uniform float power = 0.0;        // 0 out .. .2 sputtering .. 1 full height
uniform float seed = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_warp(wp), 1.0); }
void fragment() {
	vec2 p = floor(vec2(UV.x * 84.0, (1.0 - UV.y) * 288.0)); float x = (p.x + .5) / 42.0 - 1.0, y = p.y / 288.0; p *= .42; float t = g_time * 2.6 + seed;
	float a = noise2(vec2(p.x * .16 + seed, p.y * .11 - t * 3.0)), b = noise2(vec2(p.x * .36, p.y * .24 - t * 5.2 + seed)), n = a * .65 + b * .35;
	float top = power * (.82 + .26 * noise2(vec2(p.x * .2, t * 1.3))); float body = smoothstep(1.0, .45, abs(x) / mix(.42, .92, sqrt(y)) + (n - .5) * 1.7) * smoothstep(top, top * .55, y);
	float k = floor(clamp(body * 1.5, 0.0, 1.0) * 5.0 + .5) / 5.0; float heat = clamp(1.25 - y / max(top, .01) * 1.5 + (n - .5) * 1.9 - abs(x) * .55, 0.0, 1.0); heat = floor(heat * 6.0) / 6.0;
	vec3 c = mix(vec3(.13, .10, .13), vec3(.62, .13, .04), smoothstep(.0, .45, heat)); c = mix(c, vec3(1.0, .50, .10), smoothstep(.4, .75, heat)); c = mix(c, vec3(1.0, .90, .55), smoothstep(.75, 1.0, heat));
	ALBEDO = to_lin(c) * (1.0 + heat * .8); ALPHA = k * .92; if (power < .02 || k < .05) discard;
	OUT_FLAT
}
