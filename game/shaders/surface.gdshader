shader_type spatial;
render_mode world_vertex_coords, cull_disabled, unshaded, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp; varying vec2 sp;
void vertex() {
	VERTEX.y += (sin(VERTEX.x * .5 + g_time * .9) + sin(VERTEX.x * .23 + VERTEX.z * .3 - g_time * .7)) * .12;
	wp = VERTEX; vec3 q = world_warp(VERTEX); sp = q.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0);
}
void fragment() {
	// underside of the waves: ribbons of refracted sky over teal, compressed towards the horizon
	vec2 p = wp.xz * vec2(.32, .17); float t = g_time * .35;
	vec2 wrp = vec2(noise2(p + t), noise2(p * 1.3 - t * .8)) * 1.6;
	float a = noise2(p * 1.4 + wrp + vec2(t, 0)), b = noise2(p * 3.1 - wrp + vec2(0, t * 1.4));
	float rib = 1.0 - abs(a * .62 + b * .38 - .5) * 2.0;
	float glint = smoothstep(.90, .97, rib) * smoothstep(.35, .7, noise2(wp.xz * .06 + vec2(t * .3, 3.0)));
	vec3 deep = to_lin(vec3(.02,.50,.58)), mid = to_lin(vec3(.10,.76,.78)), hi = to_lin(vec3(.62,.97,.88)), wh = to_lin(vec3(1.,1.,.92));
	float k = floor((rib * .75 + a * .35) * 7.0) / 7.0;
	vec3 c = mix(deep, mid, smoothstep(.45, .85, k)); c = mix(c, hi, smoothstep(.86, 1.0, k) * .8); c = mix(c, wh * 1.5, glint);
	float fg = 1.0 - exp(-max(-wp.z - 6.0, 0.0) * g_env.w * .75);
	ALBEDO = mix(c * g_env.x, water_at(sp) * 1.05, clamp(fg, 0.0, 1.0));
	OUT_FLAT
}
