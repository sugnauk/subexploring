shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled, ambient_light_disabled;
#include "screen.gdshaderinc"
// Parts cut from a painting (art/paint): the brushwork brings its own light, so it is shown as painted. The boat's lamps add to it.
// Alpha: below .5 is not there; from .5 to 1 the paint comes out of the water's own colour.
#include "common.gdshaderinc"
uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform int rig = 0;              // 0 rigid 1 the hill, breathing, with the eye 9 a limb along a spine
uniform vec4 spine[24];
uniform float wide = 1.0;
uniform float wake = 1.0;         // light organs: 0 out .. 1 as painted
uniform float flush = 0.0;
uniform float open = 1.0;         // 1 is the painted opening
uniform vec2 gaze = vec2(0.0);    // painting pixels
uniform float pupil = 1.0;
uniform float lid_up[17]; uniform float lid_dn[17];
uniform vec2 page = vec2(1.0);    // picture size in painting pixels
uniform float day = .05;          // sunlight in this water by day; 0 where the sun never comes
uniform float ember = 0.0;        // how hard the painted lava glows
uniform float shine = 0.0;        // asks to be touched
uniform float hide_tint = .30;
uniform vec4 rest[35]; uniform vec4 cur[35];      // rig 4, a strip along a line: x, y, heading as painted; x, y, heading, mirror now
uniform float charge = 0.0;       // electric
uniform float glow = 0.0; uniform vec3 beat = vec3(0.0);            // base, swing, rate
uniform vec4 flow = vec4(0.0); uniform vec2 origin = vec2(0.0);      // what stirs in the water: painting pixels, grain, speed, held at (1 foot, 2 top, 5 smoke rising from its foot)
uniform vec3 run = vec3(0.0);     // a light running along the piece: where, how wide, how bright
uniform float crisp = 0.0;        // for a piece laid over its own paint: no veiled rim
uniform vec4 custom = vec4(0.0);  // w: how far it has taken the rock's colour
uniform float variant = 0.0;      // 1 albino 2 golden 3 melanistic
uniform float school = 0.0;       // one of many: a MultiMesh of painted fish
uniform float stir = 0.0;         // plants: painting pixels they lean in the wash of the boat
uniform float near = 0.0;         // 1: right in front of you, so the water does not veil it
uniform float front = 0.0;        // drawn this many metres nearer than it stands: masonry over the rock it covers
uniform float lost = 0.0;         // 1: only water left
uniform float gone = 0.0;         // eaten away from its faintest paint
uniform float mpp = .033;         // rig 3: metres per painting pixel, and the handles it bends about
uniform int bend_n = 0; uniform vec4 bend_a[8]; uniform vec4 bend_b[8];
varying vec4 cu; varying vec3 wp; varying vec3 wn; varying vec2 sp; varying float v_sunk;
void vertex() {
	vec3 v = VERTEX, n = NORMAL; vec4 q; cu = mix(custom, INSTANCE_CUSTOM, school);
	if (school > .5) v.z += sin(g_time * 9.0 * (.5 + .5 * cu.y) + cu.x * 40.0 + v.x * 3.0) * .16 * smoothstep(.2, -.6, v.x);
	if (rig == 9) {
		float s = clamp(VERTEX.x, 0.0, 1.0) * 23.0; int i = int(min(floor(s), 22.0)); float f = s - float(i);
		vec3 b = spine[i].xyz, c = spine[i + 1].xyz, a = i > 0 ? spine[i - 1].xyz : b * 2.0 - c, d = i < 22 ? spine[i + 2].xyz : c * 2.0 - b;
		vec3 m0 = (c - a) * .5, m1 = (d - b) * .5; float f2 = f * f, f3 = f2 * f;
		vec3 ctr = b * (2.0 * f3 - 3.0 * f2 + 1.0) + m0 * (f3 - 2.0 * f2 + f) + c * (3.0 * f2 - 2.0 * f3) + m1 * (f3 - f2);
		vec3 T = b * (6.0 * f2 - 6.0 * f) + m0 * (3.0 * f2 - 4.0 * f + 1.0) + c * (6.0 * f - 6.0 * f2) + m1 * (3.0 * f2 - 2.0 * f); T.z = 0.0; T = safe_n(T);
		vec3 N = vec3(-T.y, T.x, 0.0); q = vec4(ctr + (N * VERTEX.y + vec3(0.0, 0.0, VERTEX.z)) * wide, 1.0); wn = safe_n(N * n.y + vec3(0.0, 0.0, abs(n.z) + .2));
	} else {
		if (rig == 4) {
			vec2 o = vec2(v.x, -v.y) / mpp; int i = int(clamp(floor(v.z), 0.0, 33.0)); float f = clamp(v.z - float(i), 0.0, 1.0); vec2 sum = vec2(0.0);
			for (int k = 0; k < 2; k++) { vec4 r = rest[i + k], c = cur[i + k]; vec2 d = o - r.xy; float cr = cos(r.z), sr = sin(r.z); d = vec2(d.x * cr + d.y * sr, (d.y * cr - d.x * sr) * c.w); float cc = cos(c.z), sc = sin(c.z); sum += (c.xy + vec2(d.x * cc - d.y * sc, d.x * sc + d.y * cc)) * (k == 0 ? 1.0 - f : f); }
			v = vec3(sum.x * mpp, -sum.y * mpp, -v.z * .012);
		}
		if (rig == 3) {
			vec2 o = vec2(v.x, -v.y) / mpp, p = o;
			for (int i = 0; i < bend_n; i++) { vec4 a = bend_a[i], b = bend_b[i]; vec2 d = o - a.xy; float s = smoothstep(0.0, b.x, dot(d, a.zw)) * (1.0 - smoothstep(b.z * .7, b.z, abs(d.x * a.w - d.y * a.z))) * b.y; vec2 e = p - a.xy; p = a.xy + vec2(e.x * cos(s) - e.y * sin(s), e.x * sin(s) + e.y * cos(s)); }
			v.xy = vec2(p.x, -p.y) * mpp;
		}
		q = MODEL_MATRIX * vec4(v, 1.0); wn = safe_n(mat3(MODEL_MATRIX) * n);
		if (rig == 1) { float k = smoothstep(-131.0, -119.0, q.y); q.y += sin(g_time * .62 + q.x * .05) * .11 * k; q.x += sin(g_time * .62 + 1.2) * .05 * k; }
		if (rig == 2) { vec2 p = UV * page + vec2(776.0, 116.0); float side = (p.x - 978.0) / 100.0; q.x += sin(g_time * 1.9 + sign(side) * .8 + p.y * .03) * .16 * smoothstep(345.0, 440.0, p.y) * smoothstep(1.35, .95, abs(side)) * smoothstep(.2, .5, abs(side)); }      // the mouth is never still
	}
	wp = q.xyz; VERTEX = (VIEW_MATRIX * q).xyz; NORMAL = safe_n(mat3(VIEW_MATRIX) * wn);
	if (!IN_SHADOW_PASS) { vec3 k = world_warp(wp); sp = k.xy; k.z += front; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(k, 1.0); }
}
float at(float a[17], float u) { float s = clamp(u, 0.0, 1.0) * 16.0; int i = int(min(floor(s), 15.0)); return mix(a[i], a[i + 1], s - float(i)); }
const float E0 = 944.0, E1 = 1090.0, BX = 556.0;
void fragment() {
	vec2 uv = UV; float eye = 0.0, crease = 0.0;
	if (rig == 1) {     // the lids are the painted hide itself, drawn down over the painted eye
		vec2 p = vec2(uv.x * page.x + BX, uv.y * page.y); float u = (p.x - E0) / (E1 - E0);
		if (u > 0.0 && u < 1.0 && p.y > 330.0 && p.y < 500.0) {
			float a = at(lid_up, u), b = at(lid_dn, u), c = mix(b - 1.0, a, open), hood = a - 3.0;
			if (p.y > hood && p.y <= c) { float t = c - p.y; crease = (smoothstep(5.0, 0.0, t) * .7 + smoothstep(9.0, 0.0, p.y - hood) * .75) * smoothstep(1.0, .7, open) + .12; t = mod(t, 72.0); p.y = a - 4.0 - (t < 36.0 ? t : 72.0 - t); }
			else if (p.y > c && p.y < b) {
				vec2 q = p; if (open > 1.0) q.y = b - (b - p.y) * (b - a) / max(b - c, 1.0);
				float in_y = clamp((q.y - a) / max(b - a, 1.0), 0.0, 1.0); float w = smoothstep(0.0, .28, u) * smoothstep(1.0, .74, u) * smoothstep(0.0, .30, in_y) * smoothstep(1.0, .70, in_y);
				vec2 d = q - gaze * w - vec2(1013.0, 445.0); vec2 ax = normalize(vec2(1.0, -.306)), ay = vec2(-ax.y, ax.x); float across = dot(d, ay); float body = exp(-pow(across / 26.0, 2.0)) * w; across *= mix(1.0, 1.0 / pupil, body);
				p = vec2(1013.0, 445.0) + ax * dot(d, ax) + ay * across; p.y = clamp(p.y, a + 1.0, b - 1.0); eye = 1.0; crease = smoothstep(7.0, 0.0, UV.y * page.y - c) * .55 * step(open, .97);
			}
			uv = vec2((p.x - BX) / page.x, p.y / page.y);
		}
	}
	if (rig == 1 && UV.x > .84) { vec2 b = floor(UV * page / 7.0); if (fract(sin(dot(b, vec2(12.99, 78.23))) * 43758.5) * .55 + noise2(b * .21) * .55 < smoothstep(.84, .995, UV.x) * 1.12) discard; }          // the hill crumbles away where the painting ends
	if (flow.x > 0.0) {
		vec2 p = (origin + uv * page) * flow.y; float hold = flow.w == 1.0 || flow.w == 5.0 ? smoothstep(1.0, .35, uv.y) : flow.w == 2.0 ? smoothstep(0.0, .7, uv.y) : 1.0; float tm = g_time * flow.z;
		if (flow.w == 5.0) { p.y += tm * 1.4; hold = smoothstep(1.0, .6, uv.y); } else p += vec2(tm * .9, tm * .25);
		uv += (vec2(noise2(p), noise2(p + 17.3)) - .5) * 2.0 * flow.x * hold / page;
	}
	if (stir > 0.0) { vec2 d = wp.xy - g_wash.xy; vec2 push = g_wash.zw * exp(-dot(d, d) / 14.0); uv -= vec2(push.x, -push.y * .5) * (stir + stir * .5 * sin(wp.x * 5.0 + wp.y * 3.0)) / page; uv.x += sin(g_time * 1.1 + wp.x * .7 + wp.y * .5) * stir * .05 / page.x; }
	vec4 t = textureGrad(art, uv, dFdx(UV) * .7, dFdy(UV) * .7); if (t.a < .5 + max(gone * .5, crisp) || (gone > 0.0 && dot(t.rgb, vec3(.34)) < gone * .75)) discard;
	vec3 c = t.rgb; c *= 1.0 - crease * .7;
	float odd = floor((school > .5 ? max(cu.z - 1.0, 0.0) : variant) + .5), lm = dot(c, vec3(.33)); if (school > .5 && cu.z < 1.5) odd = 0.0;
	if (odd > 2.5) c = c * .30 + vec3(.03, .03, .06); else if (odd > 1.5) c = vec3(1.0, .74, .22) * (.35 + lm); else if (odd > .5) c = mix(c, vec3(1.0, .95, .92) * (.55 + .6 * lm), .8);
	c = mix(c, vec3(.36, .35, .31) * (.45 + 1.1 * lm), school > .5 ? 0.0 : cu.w * .8);
	float organ = smoothstep(.16, .36, c.b - c.r) * smoothstep(.50, .74, c.b) * (1.0 - eye);
	c = mix(c, vec3(.30, .30, .22) * (.5 + .7 * c.g), organ * (1.0 - wake)); 
	c = mix(c, vec3(.70, .26, .14) * (.25 + dot(c, vec3(.45))), flush * hide_tint * (1.0 - eye) * (1.0 - organ));
	float pulse = organ * wake * (.10 + .10 * sin(g_time * 1.4 - wp.x * .4) + flush * .7) + eye * flush * .25;
	pulse += smoothstep(.55, .85, c.r) * smoothstep(.28, .42, c.r - c.b) * smoothstep(.24, .36, c.g) * ember * (.75 + .25 * sin(g_time * 2.1 + wp.x * .6 + wp.y * .9)) + shine * (.18 + .16 * sin(g_time * 4.0));
	pulse += beat.x + beat.y * sin(g_time * beat.z + wp.x * .5) + run.z * exp(-(UV.x * page.x - run.x) * (UV.x * page.x - run.x) / max(run.y * run.y, 1.0));
	pulse += glow + charge * .6 * (.2 + .8 * step(.55, noise2(wp.xy * 1.3 + g_time * 9.0)) * smoothstep(.12, .5, c.b)); c = mix(c, vec3(.62, .92, 1.0) * (.35 + dot(c, vec3(.4))), clamp(charge * .35, 0.0, .6));
	float hour = day > 0.0 ? mix(.55, 1.0, clamp(g_env.x / max(day, .001), 0.0, 1.0)) : 1.0; vec3 lin = to_lin(c);
	float veil = clamp((t.a - .5) * 2.0, 0.0, 1.0); veil = mix(veil, 0.0, clamp((g_env.w - (day > .5 ? .075 : .03)) * 3.0, 0.0, .5) * (1.0 - near));
	veil *= 1.0 - lost;
	ALBEDO = lin * .35 * veil; EMISSION = mix(water_at(sp), lin * (hour + pulse * 1.6), veil) + sonar_echo(wp, wn) * .6;
	NORMAL = safe_n(mat3(VIEW_MATRIX) * wn); ROUGHNESS = 1.0;
	OUT_LIT
}
void light() {
	if (!LIGHT_IS_DIRECTIONAL) { float k = clamp(dot(NORMAL, LIGHT) * .4 + .6, 0.0, 1.0) * ATTENUATION; DIFFUSE_LIGHT += floor(k * 7.0 + .5) / 7.0 * LIGHT_COLOR / PI; }
}
