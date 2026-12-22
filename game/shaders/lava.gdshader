shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 w = wp; w.y += sin(w.x * 1.3 + g_time) * .08 * step(.5, NORMAL.y); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_warp(w), 1.0); }
void fragment() {
	vec2 p = floor(vec2(wp.x, wp.y + wp.z) * 12.0) / 12.0; float a = noise2(p * .8 + vec2(g_time * .18, g_time * .05)), b = noise2(p * 2.6 - vec2(g_time * .3, 0.0)); float k = a * .65 + b * .35;
	vec3 c = mix(vec3(.10,.03,.04), vec3(.95,.18,.03), smoothstep(.34, .46, k)); c = mix(c, vec3(1.0,.72,.22), smoothstep(.52, .68, k)); ALBEDO = to_lin(c) * (1.2 + .9 * smoothstep(.5, .7, k));
	OUT_FLAT
}
