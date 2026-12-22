shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wn;
void vertex() { wn = safe_n(mat3(MODEL_MATRIX) * NORMAL); vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; w.x += sin(g_time * .6 + w.y) * .06; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_warp(w), 1.0); }
void fragment() { float f = 1.0 - abs(wn.z); float g = smoothstep(.55, .98, f) * .6 + .05; g += step(.965, dot(wn, normalize(vec3(-.5, .62, .6)))) * .9; g += step(.985, dot(wn, normalize(vec3(.55, -.5, .66)))) * .4; ALBEDO = mix(vec3(.25,.62,1.0), vec3(.85,.55,1.0), smoothstep(-.6, .8, wn.y)) * floor(g * 12.0 + .5) / 12.0;
	OUT_ADD
}
