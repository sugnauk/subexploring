shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled, ambient_light_disabled;
#include "screen.gdshaderinc"
// The Marigold. mode 0 torn front faces, 1 hanging plates, 2 far hull wall, 3 extruded edges and decks
#include "common.gdshaderinc"
#include "lighting.gdshaderinc"
uniform int mode = 0;
uniform sampler2D wreck : filter_linear, repeat_disable;   // R structure, G plates, B back wall: (v - 128) / 32 metres
uniform vec4 rect;                                         // x0, y0, x1, y1
varying vec3 wp; varying vec3 wn; varying vec2 sp;
void vertex() {
	vec4 q = MODEL_MATRIX * vec4(VERTEX, 1.0); wp = q.xyz; wn = safe_n(mat3(MODEL_MATRIX) * NORMAL); VERTEX = (VIEW_MATRIX * q).xyz; NORMAL = wn;
	if (!IN_SHADOW_PASS) { vec3 k = world_warp(wp); sp = k.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(k, 1.0); }
}
vec3 plating(vec2 p, float seedv, out float bump) {     // panels, straps, rivets and rust blooms
	vec2 g = vec2(3.1, 2.3); vec2 q = p / g; q.x += floor(q.y) * .37; vec2 f = fract(q), id = floor(q); float h = hash21(id + seedv);
	float a = noise2(p * 1.1 + seedv), b = noise2(p * 3.7 + 9.0), s = noise2(vec2(p.x * 3.2, p.y * .32) + 4.0), px = hash21(floor(p * 9.0));
	vec3 c = mix(vec3(.225,.215,.315), vec3(.40,.385,.47), h * .55 + a * .45);
	float r = smoothstep(.47, .66, a * .45 + s * .35 + b * .22 + (px - .5) * .08); c = mix(c, mix(vec3(.38,.16,.11), vec3(.74,.36,.17), smoothstep(.3, .8, b + (px - .5) * .4)), r);
	vec2 e = min(f, 1.0 - f) * g; float seam = min(e.x, e.y); bump = smoothstep(.0, .06, seam); c *= mix(.42, 1.0, bump); c *= 1.0 + .35 * smoothstep(.16, .1, seam) * bump;
	vec2 rv = vec2(e.x < e.y ? e.x - .24 : mod(p.x, .42) - .21, e.x < e.y ? mod(p.y, .42) - .21 : e.y - .24); float rd = length(rv); c = mix(c, c * 1.75 + .06, smoothstep(.10, .07, rd)); c *= 1.0 - .4 * smoothstep(.17, .1, length(rv + vec2(-.03, .05))) * step(.1, rd);
	return c * (.9 + .16 * px);
}
void fragment() {
	vec2 uvw = (wp.xy - rect.xy) / (rect.zw - rect.xy); uvw.y = 1.0 - uvw.y; vec3 t = (texture(wreck, uvw).rgb * 255.0 - 128.0) / 32.0; vec2 p = (floor(wp.xy * 14.0) + .5) / 14.0;
	float side = smoothstep(524.0, 530.0, wp.x), bump = 1.0;    // 0 boiler room, 1 cargo hold
	vec3 c, em = vec3(0.0), n = safe_n(wn); float dim = 1.0;
	if (mode < 2) {
		float d = -(mode == 0 ? t.r : t.g); if (d < 0.0) discard; n = vec3(0., 0., 1.);
		c = plating(p, mode == 0 ? 3.0 : 7.0, bump); float px = hash21(floor(p * 9.0));
		float hot = smoothstep(.95, .1, d + (noise2(p * 2.4) - .5) * .9); c = mix(c, mix(vec3(.62,.27,.13), vec3(.92,.50,.22), px), hot * .82);
		// what the lamps do not reach goes to ink, as in the paintings
		dim = mode == 0 ? mix(smoothstep(3.0, .35, d), .52 + .48 * smoothstep(3.6, .3, d), side) : .92; c *= mix(.10, 1.0, dim);
		vec2 e = vec2(.09, 0.0) / (rect.zw - rect.xy).xy; float gy = (mode == 0 ? texture(wreck, uvw - vec2(0.0, .10 / (rect.w - rect.y))).r - texture(wreck, uvw + vec2(0.0, .10 / (rect.w - rect.y))).r : texture(wreck, uvw - vec2(0.0, .10 / (rect.w - rect.y))).g - texture(wreck, uvw + vec2(0.0, .10 / (rect.w - rect.y))).g);
		float rim = step(d, .085); vec3 rc = mix(vec3(.17,.84,.89), mix(vec3(.95,.52,.24), vec3(.36,.58,.86), step(0.0, gy)), side); if (mode == 1) rc = mix(vec3(1., .60,.28), vec3(.25,.80,.88), step(0.0, gy) * (1.0 - side)); em += to_lin(rc) * rim * mix(.95, .42, side); c = mix(c, rc, rim * .7);
	} else if (mode == 2) {
		if (t.b > 0.0) discard; n = vec3(0., 0., 1.); float d = -t.b; vec3 q = plating(p, 21.0, bump); float v = noise2(p * .16);
		vec3 deep = mix(mix(vec3(.02,.24,.34), vec3(.03,.34,.47), v), mix(vec3(.03,.13,.21), vec3(.05,.17,.26), v), side); c = deep * (.62 + .9 * dot(q, vec3(.45)));
		float fr = abs(fract(p.x / 4.4) - .5) * 4.4, fh = abs(fract((p.y + p.x * .02) / 5.2) - .5) * 5.2; float bar = max(step(fr, .24), step(fh, .16)); c = mix(c, deep * 1.55, bar * .8); c *= 1.0 - .45 * step(.24, fr) * step(fr, .36); c = mix(c, vec3(.44,.24,.17), step(.62, noise2(p * .9 + 3.0)) * bar * .5 * side);
		em += to_lin(c) * mix(.95, .62, side); em += to_lin(mix(vec3(.17,.84,.89), vec3(.12,.50,.80), side)) * step(d, .11) * .6; n = vec3(0., 0., 1.);
	} else {
		if (t.r > .6 && t.g > .6) discard; vec2 q = abs(n.y) > .5 ? vec2(p.x, wp.z) : vec2(wp.z, p.y); q = (floor(q * 14.0) + .5) / 14.0; c = plating(q, 5.0, bump); float px = hash21(floor(q * 9.0));
		if (n.y > .4) { c = mix(c, mix(vec3(.50,.36,.26), vec3(.74,.52,.33), px * .6 + .4 * noise2(q * 2.0)), .62); c *= 1.0 - .35 * step(fract(q.y * .8), .09); } else if (n.y < -.4) c *= .42;
		c *= mix(1.0, .5, smoothstep(-1.0, -9.0, wp.z)); em += to_lin(mix(vec3(.17,.84,.89), vec3(.80,.44,.24), side)) * smoothstep(.72, .95, wp.z) * step(.4, n.y) * .3;
	}
	vec3 alb = to_lin(c); v_sun = sun_at(wp.y) * 1.2; float fg = mode == 2 ? .10 : fog_amount(wp.z) * .6; vec3 water = water_at(sp);
	ALBEDO = alb * (1.0 - fg); EMISSION = alb * ambient_light(n) * (mode == 2 ? .25 : 1.0) * (1.0 - fg) + g_shade.rgb * fg * .5 + em; NORMAL = safe_n(mat3(VIEW_MATRIX) * n); EMISSION += sonar_echo(wp, n); ROUGHNESS = 1.0;
	OUT_LIT
}
