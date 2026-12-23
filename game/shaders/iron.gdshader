shader_type spatial;
render_mode world_vertex_coords, cull_back, specular_disabled, ambient_light_disabled, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
#include "lighting.gdshaderinc"
// Old iron under water: chains and bars. Rust in patches, weed on what faces up, a lit left edge as in the paintings.
varying vec3 wp; varying vec3 wn; varying vec2 sp;
void vertex() { wp = VERTEX; wn = NORMAL; if (!IN_SHADOW_PASS) { vec3 q = world_warp(VERTEX); sp = q.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0); } }
void fragment() {
	vec3 n = safe_n(wn); vec2 p = (floor(wp.xy * 18.0) + .5) / 18.0; float a = noise2(p * 1.7), b = noise2(p * 5.0 + 3.0);
	vec3 c = mix(vec3(.16, .22, .28), vec3(.44, .27, .17), smoothstep(.42, .62, a * .6 + b * .4)); c = mix(c, vec3(.28, .40, .20), smoothstep(.35, .8, n.y) * step(.45, b));
	c *= .62 + .5 * clamp(-n.x * .6 + n.y * .5 + .35, 0.0, 1.0) + .25 * step(.72, b);
	vec3 alb = to_lin(c); ALBEDO = alb * .7; EMISSION = alb * .85 + sonar_echo(wp, n) * .6; NORMAL = safe_n(mat3(VIEW_MATRIX) * n); ROUGHNESS = 1.0;
	OUT_LIT
}
