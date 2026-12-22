shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
uniform int kind = 0; // 0 bubble 1 soft puff 2 mote
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float dim = mix(.4, 1.0, g_env.x);
	if (kind == 0) {
		float ring = smoothstep(1.0, .92, r) * smoothstep(.52, .8, r), gl = step(length(p - vec2(-.32, -.34)), .26);
		ALBEDO = mix(vec3(.18, .72, .85), vec3(.92, 1.0, 1.0), clamp(ring * .8 + gl, 0.0, 1.0)) * dim; ALPHA = clamp(ring * .85 + gl + .10 * step(r, .95), 0.0, 1.0) * COLOR.a;
	} else if (kind == 1) { float n = noise2(p * 2.4 + COLOR.r * 40.0); ALBEDO = mix(vec3(.62,.58,.40), g_water_mid.rgb, .35) * mix(.25, 1.0, g_env.x); ALPHA = floor(smoothstep(1.0, .1, r + n * .5) * COLOR.a * 6.0) / 6.0 * .6; }
	else { ALBEDO = COLOR.rgb * mix(.5, 1.0, g_env.x); ALPHA = step(r, .8) * COLOR.a; }
	OUT_FLAT
}
