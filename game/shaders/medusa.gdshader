shader_type spatial;
// The lantern jelly: living glass. Premultiplied, so tissue can both glow and veil what lies behind it.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
uniform int kind = 0;            // 0 bell 1 core and veins 2 frilled arm 3 stinging thread
uniform float beat = 0.0;        // bell phase, 0..1 squeezed
uniform float glow = 1.0;
uniform float charge = 0.0;      // threads: 0 resting 1 live
uniform vec2 drag = vec2(0.0);   // how far hanging parts trail
uniform float veil = 0.0;
uniform float seed = 0.0;
varying vec3 wp; varying vec3 wn; varying vec2 uv; varying float ds; varying float rnd; varying vec3 lp;
void vertex() {
	uv = UV; vec3 v = VERTEX, n = NORMAL; lp = v; float t = g_time; rnd = seed;
	if (kind == 0) { float k = smoothstep(.15, 1.0, uv.y); v.xz *= 1.0 - .15 * beat * k; v.y -= beat * 1.4 * k * k; v.y += sin(uv.x * 25.13 + t * .8) * .30 * k * k + sin(uv.x * 62.8 - t * 1.1) * .16 * smoothstep(.8, 1.0, uv.y); }
	else if (kind == 2) { float w = uv.y; v.x += sin(t * .55 - w * 4.6 + seed) * 1.7 * w + sin(t * .9 - w * 9.0 + seed * 2.0) * .5 * w; v.z += cos(t * .5 - w * 5.0 + seed) * .9 * w; v.xy += drag * w * w * 1.6; v.x += sin(t * 1.6 + w * 60.0) * .10 * abs(uv.x - .5); }
	vec4 q = MODEL_MATRIX * vec4(v, 1.0);
	if (kind == 3) {         // unit ribbon; INSTANCE_CUSTOM: root x, z, length, random
		float w = uv.y; rnd = INSTANCE_CUSTOM.w; vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float len = INSTANCE_CUSTOM.z; float a = rnd * 43.0;
		vec3 p = root; p.y -= w * len; float slack = w * (1.0 - .35 * w);
		p.x += sin(t * .42 - w * 3.1 + a) * 1.5 * slack + sin(t * .8 - w * 8.0 + a * 1.7) * .34 * slack + drag.x * w * 2.6; p.z += cos(t * .4 + a - w * 3.0) * .8 * slack;
		float wide = g_size / 360.0 * mix(1.7, 1.2, w) * (1.0 + 4.0 * smoothstep(.985, 1.0, w)); q = vec4(p, 1.0); q.x += (uv.x - .5) * wide; q.y += (uv.x - .5) * wide * .25;
	}
	wp = q.xyz; wn = safe_n(mat3(MODEL_MATRIX) * n); vec3 k3 = world_warp(wp); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(k3, 1.0);
}
void fragment() {
	vec3 n = safe_n(wn); float edge = 1.0 - abs(n.z); vec3 c = vec3(0.0); float a = 0.0; float t = g_time;
	const vec3 VIO = vec3(.36, .22, .78), LIL = vec3(.72, .50, 1.0), AMB = vec3(1.0, .62, .26), PINK = vec3(1.0, .30, .72), CYA = vec3(.10, .72, 1.0);
	if (kind == 0) {
		vec2 g = floor(uv * vec2(1100.0, 150.0)); float ang = uv.x * 192.0, rib = smoothstep(.36, .5, abs(fract(ang * .5) - .5)); float fine = smoothstep(.40, .5, abs(fract(ang * 1.5 + sin(uv.y * 14.0) * .15) - .5));
		float lob = abs(sin(uv.x * 50.265)); float body = .26 + .34 * pow(edge, 1.6) + .16 * rib + .05 * fine * uv.y; body *= .55 + .75 * smoothstep(.0, .7, uv.y);
		c = mix(VIO * .55, LIL, clamp(edge * .7 + rib * .25, 0.0, 1.0)) * body;
		float band = exp(-pow((uv.y - .64 - .06 * sin(uv.x * 31.4)) / .10, 2.0)), cl = noise2(vec2(uv.x * 46.0, uv.y * 9.0) + 3.0); float sp = step(.80 - .30 * smoothstep(.4, .75, cl) * band, hash21(g)) * band;      // the lantern band
		c += AMB * (sp * (1.1 + .9 * sin(t * 1.7 + hash21(g + 5.0) * 40.0)) * smoothstep(.34, .62, cl) * 1.5 + band * smoothstep(.55, .9, cl) * .34) * glow;
		float rim = smoothstep(.955, .985, uv.y); c += mix(PINK, AMB, .55 + .45 * sin(uv.x * 300.0)) * rim * (.55 + .5 * step(.55, hash21(g + 9.0))) * glow; c += LIL * step(.988, hash21(g + 2.0)) * .5 * (1.0 - band);
		a = .22 + .40 * body + .3 * rim;
	} else if (kind == 1) {
		if (uv.x < .5) { float r = length(lp.xy - vec2(0.0, -1.2)) / 2.6, z = clamp(n.z, 0.0, 1.0); float pet = .6 + .4 * sin(atan(lp.y + 1.8, lp.x) * 11.0 + noise2(lp.xy * 1.5) * 3.0); c = mix(vec3(.75, .10, .85), vec3(1.0, .62, .95), pow(z, 2.0)) * (.30 + .85 * pow(z, 3.0) * pet) * glow; a = .35 * z; }
		else { float k = uv.y; float run = .55 + .45 * sin(k * 16.0 - t * 2.6 + lp.x); c = mix(vec3(1.0, .55, .75), vec3(1.0, .40, .16), k) * mix(.85, .32, k) * (.6 + .6 * run) * glow; a = .5 * (1.0 - k); }
	} else if (kind == 2) {
		float u = abs(uv.x - .5) * 2.0, w = uv.y; vec2 g = floor(vec2(lp.x * 9.0, lp.y * 9.0)); float str = .5 + .5 * sin(uv.x * 40.0 + sin(w * 30.0) * 1.2), fold = pow(edge, 1.3);
		vec3 base = mix(vec3(.66, .10, .72), mix(VIO, LIL, .35), smoothstep(.0, .32, w)); c = base * (.20 + .55 * fold + .16 * str) * mix(1.25, .75, w);
		c += LIL * smoothstep(.86, .97, u) * .85 + PINK * exp(-u * u * 40.0) * .35 * (1.0 - w); c += mix(AMB, LIL, .4) * step(.975, hash21(g + seed)) * .8 * (.5 + .5 * sin(t * 2.0 + hash21(g) * 30.0));
		c += vec3(1.0, .25, .75) * exp(-w * 9.0) * .8 * glow; a = (.34 + .30 * fold) * (1.0 - .45 * w); c *= 1.0 - .25 * w;
	} else {
		float w = uv.y, run = fract(w * 5.0 - t * (.10 + .5 * charge) + rnd * 7.0), bead = smoothstep(.06, .0, abs(run - .5)) , dash = .75 + .25 * step(.35, fract(w * 70.0 + rnd * 9.0));
		c = CYA * (.20 + .34 * dash) * (.55 + .9 * charge) + vec3(.45, .95, 1.0) * bead * (.8 + 1.6 * charge) + vec3(.35, .9, 1.0) * smoothstep(.975, 1.0, w) * 1.6; c *= .55 + .45 * smoothstep(.0, .1, w); c *= mix(.55, 1.15, step(.4, rnd)); a = .25 * charge;
	}
	float fg = fog_amount(wp.z) * .55, keep = (1.0 - fg) * (1.0 - veil); ALBEDO = to_lin(c) * 1.9 * keep; ALPHA = clamp(a, 0.0, .9) * keep;
	OUT_PREMUL
}
