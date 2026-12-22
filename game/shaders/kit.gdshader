shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled, ambient_light_disabled;
#include "screen.gdshaderinc"
// Built and mineral things. UV.x surface: 0 plain 1 rusted steel 2 timber 3 brass 4 cut stone 5 painted alloy 6 crystal
#include "common.gdshaderinc"
#include "lighting.gdshaderinc"
uniform float glow = 1.0;
uniform float key = 0.0;         // hero light for set pieces
uniform float pick = 0.0;        // 1 while a tool can take it
uniform sampler2D cutaway : filter_linear, repeat_disable;
varying vec3 wp; varying vec3 wn; varying vec2 sp; varying vec3 lp; varying vec3 ln; varying flat float mid;
void vertex() {
	lp = VERTEX * length(MODEL_MATRIX[1].xyz); ln = NORMAL; mid = UV.x; vec4 q = MODEL_MATRIX * vec4(VERTEX, 1.0); wp = q.xyz; wn = safe_n(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX = (VIEW_MATRIX * q).xyz; NORMAL = safe_n(mat3(VIEW_MATRIX) * wn);
	if (!IN_SHADOW_PASS) { vec3 k = world_warp(wp); sp = k.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(k, 1.0); }
}
void fragment() {
	vec3 n = safe_n(FRONT_FACING ? wn : -wn); vec3 p = (floor(lp * 28.0) + .5) / 28.0; vec3 c = COLOR.rgb; float em = 1.0 - COLOR.a, up = n.y, spec = 0.0;
	float a = noise3(p * 1.5), b = noise3(p * 4.6 + 11.0), h = hash31(floor(p * 7.0));
	int m = int(mid + .5);
	if (m == 1) {
		float r = smoothstep(.46, .64, a * .62 + b * .38 + .07 * (h - .5)); vec3 rust = mix(vec3(.36,.15,.10), vec3(.80,.40,.17), smoothstep(.35, .8, b + .25 * h));
		c = mix(c * (.72 + .5 * a), rust * (.55 + .7 * dot(c, vec3(.5))), r); c *= .86 + .22 * h; c = mix(c, vec3(.55,.62,.74), smoothstep(.72, .8, b) * .16);
	} else if (m == 2) { float g = noise3(p * vec3(1.2, 9.0, 9.0) + 3.0); c *= .74 + .42 * g + .10 * h; c = mix(c, vec3(.30,.36,.18), smoothstep(.62, .75, a) * smoothstep(.2, .9, up) * .7); }
	else if (m == 3) { c *= .70 + .55 * a; c = mix(c, vec3(.20,.46,.42), smoothstep(.60, .74, b * .6 + a * .4) * .55); spec = 1.0; }
	else if (m == 4) { c *= .74 + .34 * a + .16 * h; c = mix(c, vec3(.42,.47,.16), smoothstep(.45, .85, up + (a - .5) * .9) * .45 * smoothstep(-262.0, -240.0, wp.y)); c *= mix(vec3(1.0), vec3(.62,.62,.72), smoothstep(-262.0, -275.0, wp.y)); }
	else if (m == 5) { c *= .86 + .18 * a + .06 * h; float seam = min(abs(fract(p.x * .72) - .5), abs(fract(p.y * .9 + .2) - .5)); c *= 1.0 - .34 * step(seam, .035); c = mix(c, vec3(.60,.30,.16), smoothstep(.66, .78, b * .5 + a * .5) * .8); c = mix(c, vec3(.33,.42,.15), smoothstep(.6, 1.0, up) * smoothstep(.42, .62, a) * .75); }
	else if (m == 6) { float f = pow(clamp(dot(n, normalize(vec3(-.4, .75, .55))), 0.0, 1.0), 3.0); c = c * (.62 + .5 * floor(f * 4.0 + .5) / 4.0) + vec3(.35) * step(.88, f); em = max(em, .10); }
	vec3 alb = to_lin(c); if (spec > .0) { float s = pow(clamp(dot(n, normalize(vec3(-.35, .7, .62))), 0.0, 1.0), 9.0); alb += to_lin(vec3(1., .82, .42)) * step(.35, s) * .28; }
	float net = smoothstep(.1, .8, n.y) * g_env.y; if (net > .01) net *= caustic(wp);
	v_sun = sun_at(wp.y) * (1.0 + net * .9) * depth_sun(wp.z);
	float fg = fog_amount(wp.z), dk = front_dark(wp.z); vec3 fogc = mix(g_shade.rgb * .62, water_at(sp), smoothstep(.45, 1.0, fg)); float keep = (1.0 - fg) * (1.0 - dk);
	ALBEDO = alb * keep; EMISSION = alb * (ambient_light(n) + em * 3.2 * glow) * keep + fogc * fg * (1.0 - dk);
	if (key > .0) { float k = clamp(dot(n, normalize(vec3(-.45, .72, .52))), 0.0, 1.0); EMISSION += alb * key * (vec3(1.15, 1.02, .76) * k * k * 2.2 + vec3(.06, .14, .18)) * keep; }
	EMISSION += vec3(1., .82, .4) * pick * (.10 + .10 * sin(g_time * 5.0)) * step(.6, fract((wp.x + wp.y) * 1.2 - g_time * .8));
	NORMAL = safe_n(mat3(VIEW_MATRIX) * n); EMISSION += sonar_echo(wp, n) * (1.0 - dk); ROUGHNESS = 1.0;
	OUT_LIT
}
