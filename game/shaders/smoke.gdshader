shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
uniform float steam = 0.0;        // 0 black smoker .. 1 pale vapour
varying float life; varying vec3 wp; varying float sd;
void vertex() { life = INSTANCE_CUSTOM.y; sd = INSTANCE_CUSTOM.x; float s = length(MODEL_MATRIX[0].xyz); wp = MODEL_MATRIX[3].xyz + vec3(VERTEX.xy * s, 0.0); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_warp(wp), 1.0); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float r = length(q); float n = noise2(floor(UV * 14.0) / 14.0 * 4.0 + sd * 30.0 + g_time * .2);
	float k = smoothstep(1.0, .35, r + (n - .5) * .7) * (1.0 - life) * smoothstep(0.0, .08, life); vec3 hot = vec3(1.0, .34, .06) * pow(1.0 - life, mix(5.0, 16.0, steam)) * mix(1.3, .45, steam);
	ALBEDO = to_lin(mix(mix(vec3(.10,.10,.15), vec3(.24,.32,.40), steam), mix(vec3(.30,.26,.30), vec3(.56,.60,.68), steam), n * smoothstep(.4, -.8, q.y))) + hot * (.35 + .65 * n); ALPHA = floor(clamp(k * .6, 0.0, 1.0) * 8.0 + .5) / 8.0;
	OUT_FLAT
}
