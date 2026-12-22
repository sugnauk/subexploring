shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled, ambient_light_disabled;
#include "screen.gdshaderinc"
// Rigged-by-shader actors. INSTANCE_CUSTOM: x phase, y effort (tail-beat energy), z tint, w alarm/camouflage
#include "common.gdshaderinc"
#include "lighting.gdshaderinc"
uniform int rig = 0;             // 0 rigid 1 fish 2 turtle 3 jelly 4 whale 5 ray 6 crab 7 octopus
uniform float beat = 6.0;
uniform float amp = .16;
uniform float body = 1.0;        // body length in model units
uniform vec4 custom = vec4(0., 1., 0., 0.); // used when not instanced
uniform float use_instance = 0.0;
uniform float grain = 0.0;
uniform vec4 camo : source_color = vec4(.5, .5, .48, 1.);
uniform float hide = 0.0;        // background giants fade into silhouette
uniform float glow = 1.0;
uniform float key = 0.0;         // hero light: keeps the hull its own colour where the sea has none
uniform vec4 spine[24];         // rig 9: a limb's centreline in world space, simulated by Emperor
uniform float thick = 1.0;       // rig 9: girth
uniform float flip = 1.0;        // which side of the limb carries suckers
uniform float flush = 0.0;       // anger, as colour
uniform float shine = 0.0;       // light organs
uniform int skin = 0;            // 0 as rigged 1 ruin octopus 2 anvil crab 3 old whale
uniform vec4 rings[16];          // skins 1 and 3: x, y, radius, on
uniform float ghost = 0.0;       // a projection: light in the shape of an animal
uniform float variant = 0.0;     // 1 albino 2 golden 3 melanistic; schools encode it as INSTANCE_CUSTOM.z = 1 + variant
varying vec3 wp; varying vec3 wn; varying vec2 sp; varying vec3 lp; varying vec4 cu;
vec3 rotx(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
// x distance to the pebble's middle, y direction to it, z its number
vec3 pebbles(vec2 p) {
	vec2 i = floor(p), f = p - i; float best = 9.0, id = 0.0; vec2 bd = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 q = o + .18 + .64 * vec2(hash21(i + o), hash21(i + o + 41.0)) - f; float d = dot(q, q); if (d < best) { best = d; bd = q; id = hash21(i + o + 17.0); } }
	return vec3(sqrt(best), atan(-bd.y, -bd.x), id);
}
vec2 peb_dir(vec3 p) { return vec2(cos(p.y), sin(p.y)); }
void vertex() {
	cu = mix(custom, INSTANCE_CUSTOM, use_instance); lp = VERTEX;
	vec3 v = VERTEX, n = NORMAL; float t = g_time * beat * (.5 + .5 * cu.y) + cu.x * 6.283, w = UV.y;
	if (rig == 10) { v.y += UV.y * 4.0 * custom.x; } // eyelids: how far each row travels is modelled in
	else if (rig == 1) {
		float k = v.x / body, bend = sin(t + k * 4.2) * amp * body * (w * w * (.35 + .65 * cu.y) + .05);
		v.z += bend; v.x += abs(bend) * .45 * w; v.y += UV.x * sin(t * .7 + v.x * 5.0) * .03 * body;
		n.x += cos(t + k * 4.2) * w * .8;
	} else if (rig == 2) {
		if (UV.x > .5) {
			float front = step(UV.x, 2.5), a = sin(t + (UV.x > 2.5 ? 1.6 : 0.0) - w * .9) * (front > .5 ? .75 : .35) * w;
			float side = sign(v.z + .0001); vec3 pv = vec3(0.0, -.12, side * .45);
			v = rotx(v - pv, a * side * -1.0) + pv; v.x -= abs(a) * .22 * w; n = rotx(n, a * side * -1.0);
		}
		v.y += sin(t - 1.0) * .04;
	} else if (rig == 3) {
		float pl = sin(t), cl = pow(.5 + .5 * pl, 2.0);
		if (UV.x < .5) { v.xz *= 1.0 - .24 * cl * w; v.y += .10 * cl * (1.0 - w); }
		else { v.x += sin(g_time * 1.6 + v.y * 2.6 + UV.x * 5.0) * .16 * w; v.z += cos(g_time * 1.3 + v.y * 2.2 + UV.x * 7.0) * .1 * w; v.y *= 1.0 + .16 * cl; }
	} else if (rig == 4) {
		float k = v.x / body, b = sin(t + k * 2.6); v.y += b * amp * body * w * w; v.y += UV.x * sin(t * .5 + 1.0) * .05 * body * w;
	} else if (rig == 5) {
		float b = sin(t + v.x * 1.1 / body * 3.0 - w * 1.4); v.y += b * amp * body * w * w; n.x += b * .3 * w;
	} else if (rig == 6) {
		if (UV.x > .01) { v.y += max(0.0, sin(t + UV.x * 6.283)) * .09 * w * cu.y; v.x += cos(t + UV.x * 6.283) * .09 * w * cu.y; }
	} else if (rig == 7) {
		float a = g_time * .9 + UV.x * 6.283; float flow = cu.y;
		v.y += sin(a + w * 4.0) * .10 * w; v.x += cos(a * .8 + w * 3.4) * .10 * w;
		v = mix(v, vec3(-.55 - w * 1.5, .15 + (v.y - .1) * .28 + sin(a * 3. + w * 5.) * .06 * w, v.z * .5), flow * smoothstep(.02, .4, w));
		if (UV.x < .001) v.y += sin(g_time * 1.3) * .015 * v.y;
	}
	vec4 q;
	if (rig == 9) {
		float s = clamp(VERTEX.x / body, 0.0, 1.0) * 23.0; int i = int(min(floor(s), 22.0)); float f = s - float(i);
		vec3 b = spine[i].xyz, c = spine[i + 1].xyz, a = i > 0 ? spine[i - 1].xyz : b * 2.0 - c, d = i < 22 ? spine[i + 2].xyz : c * 2.0 - b;
		vec3 m0 = (c - a) * .5, m1 = (d - b) * .5; float f2 = f * f, f3 = f2 * f;
		vec3 ctr = b * (2.0 * f3 - 3.0 * f2 + 1.0) + m0 * (f3 - 2.0 * f2 + f) + c * (3.0 * f2 - 2.0 * f3) + m1 * (f3 - f2);
		vec3 T = safe_n(b * (6.0 * f2 - 6.0 * f) + m0 * (3.0 * f2 - 4.0 * f + 1.0) + c * (6.0 * f - 6.0 * f2) + m1 * (3.0 * f2 - 2.0 * f));
		vec3 B = safe_n(vec3(0.0, 0.0, 1.0) - T * T.z * .98), N = cross(B, T) * flip;
		q = vec4(ctr + (N * VERTEX.y + B * VERTEX.z) * thick, 1.0); wp = q.xyz; wn = safe_n(T * n.x + N * n.y + B * n.z);
	} else {
		if (rig == 8) {
			float br = sin(g_time * 1.25) * .035 * w * step(UV.x, .5); v.yz *= 1.0 + br;
			if (UV.x > .5) { float fw = sin(g_time * 2.3 * (.6 + cu.y) + v.x * .55); v.z += fw * 1.3 * w; v.y *= 1.0 + .05 * fw * w; n.x += cos(g_time * 2.3 + v.x * .55) * .6 * w; }
		}
		q = MODEL_MATRIX * vec4(v, 1.0); wp = q.xyz; wn = safe_n(mat3(MODEL_MATRIX) * n);
	}
	VERTEX = (VIEW_MATRIX * q).xyz; NORMAL = safe_n(mat3(VIEW_MATRIX) * wn);
	if (!IN_SHADOW_PASS) { vec3 k = world_warp(wp); sp = k.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(k, 1.0); }
}
void fragment() {
	vec3 n = safe_n(FRONT_FACING || rig == 9 ? wn : -wn);
	if (skin == 2) n = safe_n(vec3(wn.xy, abs(wn.z) + .12)); // mirrored limbs: the lens only ever sees the near side
	vec3 c = COLOR.rgb; vec3 lit = vec3(0.0);
	float vr = max(variant, cu.z >= 1.5 ? floor(cu.z + .01) - 1.0 : 0.0), lum = dot(c, vec3(.3, .55, .15));
	c *= 1.0 + (fract(cu.z) - .5) * .16;
	if (vr > 2.5) c = mix(c, vec3(.07, .08, .11), .82);
	else if (vr > 1.5) c = mix(vec3(.75, .42, .06), vec3(1., .86, .32), lum * 1.3);
	else if (vr > .5) c = mix(vec3(.62, .56, .60), vec3(.93, .88, .84), lum * 1.1);
	c *= 1.0 + grain * (noise3(floor(lp * 16.0) / 16.0 * 3.4) - .5);
	c = mix(c, camo.rgb * (.55 + .8 * noise3(floor(lp * 12.0) / 12.0 * 4.0)), cu.w);
	float organ = 0.0; float hero = 0.0;
	if (skin == 1 && rig == 10) {   // eyelids: bare wrinkled skin
		vec3 g = floor(lp * 12.0) / 12.0; float e = noise3(g * vec3(1.6, 5.0, 1.6)), f = noise3(g * 3.6 + 5.0); c *= .80 + .40 * e; c = mix(c, vec3(.80, .52, .26), smoothstep(.60, .78, f) * .45); c = mix(c, vec3(.44, .58, .28), smoothstep(.58, .76, noise3(g * 1.3 + 9.0)) * smoothstep(.0, .7, n.y) * .5); hero = 1.0;
	} else if (skin == 1) {        // living rock: pebbled hide, each pebble lit on its own, colour laid down in broad zones
		vec2 h2 = rig == 9 ? vec2(lp.x, atan(lp.y, lp.z) * 1.5) : lp.xy; vec2 g = floor(h2 * 12.0) / 12.0; float zone = noise3(vec3(g * .55, 3.0)), fine = noise3(vec3(g * 2.6, 8.0));
		vec3 pb = pebbles(g * mix(1.5, 2.3, step(.5, noise3(vec3(floor(g * .5), 1.0))))); vec3 pc = pebbles(g * 4.4 + 7.0); float dome = 1.0 - smoothstep(.10, .62, pb.x);
		float big = noise3(vec3(g * .24, 40.0)); vec3 warm = mix(vec3(.62, .36, .20), vec3(.82, .58, .28), clamp(fract(pb.z * 7.0) * .55 + big * .5, 0.0, 1.0)), moss = mix(vec3(.17, .33, .25), vec3(.42, .56, .27), clamp(fract(pb.z * 5.0) * .5 + big * .6, 0.0, 1.0));
		c = mix(c, moss, .62 * smoothstep(.34, .60, zone + n.y * .25) * (.55 + .45 * step(.25, pb.z))); c = mix(c, warm, .66 * smoothstep(.56, .68, noise3(vec3(g * .33, 20.0)) + .12 * fine) * (.5 + .5 * step(.35, pb.z))); c = mix(c, vec3(.40, .22, .38), .4 * step(.93, pb.z));
		c *= .70 + .32 * dome + .12 * (1.0 - smoothstep(.1, .6, pc.x)); n = safe_n(n + vec3(peb_dir(pb) * .30 * smoothstep(.12, .6, pb.x), 0.0));
		for (int i = 0; i < 16; i++) { if (rings[i].w < .5) continue; vec2 d = lp.xy - rings[i].xy; float r = length(d * vec2(1.0, 1.12)) / rings[i].z, an = atan(d.y, d.x) + rings[i].x; if (r > 1.75) continue;
			float wob = .06 * sin(an * 5.0) + .10 * (fine - .5); vec3 pad = mix(vec3(.84, .55, .22), vec3(.62, .34, .14), step(.55, fract(pb.z * 3.0))) * (.62 + .5 * dome); c = mix(c, pad, smoothstep(1.7, 1.25, r + wob)); c = mix(c, vec3(.13, .07, .12), smoothstep(.40, .28, r + wob));
			float b = smoothstep(.60, .68, r + wob * .5) * smoothstep(1.06, .98, r + wob * .5) * step(.09, abs(fract(an * 1.7507) - .5) * 1.2); float pulse = .72 + .28 * sin(g_time * 1.4 - rings[i].x * .5); c = mix(c, mix(vec3(.24, .22, .34), vec3(.46, .36, 1.0), clamp(shine, 0.0, 1.0)), b); lit += mix(vec3(.16, .08, .95), vec3(.42, .36, 1.0), smoothstep(.12, .0, abs(r - .82))) * b * shine * pulse * 1.15; }
		c = mix(c, vec3(.86, .30, .22) * (.4 + dot(c, vec3(.4))), flush * .5); hero = 1.0;
	} else if (skin == 2) { // basalt over embers
		vec3 g = floor(lp * 11.0) / 11.0; float e = noise3(g * 5.0), h = hash31(floor(lp * 6.0)); c *= .70 + .55 * e + .10 * h; float dark = smoothstep(.36, .20, max(c.r, max(c.g, c.b)));
		float cr = smoothstep(.05, .0, abs(noise3(g * .62 + 30.0) + (noise3(g * 2.4 + 11.0) - .5) * .30 - .5)) * smoothstep(.34, .55, noise3(g * .30 + 4.0)); c = mix(c, vec3(.08, .05, .06), cr); lit += mix(vec3(1.0, .20, .02), vec3(1.0, .60, .14), cr) * cr * dark * (.55 + 1.2 * flush + .3 * sin(g_time * .9 + lp.x));
	} else if (skin == 3) { // eighty years of skin
		vec3 g = floor(lp * 11.0) / 11.0; float a = noise3(g * vec3(1.1, 3.4, 1.4)), b = noise3(g * 5.5 + 9.0); c = mix(c, vec3(dot(c, vec3(.33))) * vec3(.92, 1.0, 1.10), .30); c *= .62 + .44 * a + .34 * b; c = mix(c, vec3(.62, .60, .60), smoothstep(.70, .82, noise3(g * 1.7 + 3.0)) * smoothstep(.45, .7, b) * .55); float line = smoothstep(.035, .0, abs(noise3(g * vec3(.55, 2.1, .6) + 21.0) - .5)); c = mix(c, c * .55, line * .65);
		for (int i = 0; i < 16; i++) { if (rings[i].w < .05) continue; vec2 d = lp.xy - rings[i].xy; if (rings[i].w > .5) { float r = length(d) / rings[i].z; float tooth = .5 + .5 * sin(atan(d.y, d.x) * 18.0); float o = smoothstep(.22, .10, abs(r - 1.0)) * (.65 + .35 * tooth); c = mix(c, vec3(.66, .74, .84), o * .60); c *= 1.0 - .25 * step(r, .85); }
			else { vec2 q = vec2(cos(rings[i].w * 12.0) * d.x + sin(rings[i].w * 12.0) * d.y, -sin(rings[i].w * 12.0) * d.x + cos(rings[i].w * 12.0) * d.y); float o = smoothstep(.10, .03, abs(q.y + sin(q.x * 1.7) * .10)) * step(abs(q.x), rings[i].z); c = mix(c, vec3(.62, .70, .80), o * .5); } }
	}
	if (rig >= 8 && skin == 0) {     // skin that changes its mind: mottling, flushing, light organs
		vec3 g = floor(lp * 9.0) / 9.0; float big = noise3(g * vec3(.7, 1.1, 1.1)), sm = noise3(g * 3.1 + 7.0), dt = hash31(floor(lp * 7.0));
		c *= mix(.62, 1.22, smoothstep(.3, .7, big)); c = mix(c, vec3(.94, .74, .62), step(.935, dt) * .85); c = mix(c, c * vec3(.55, .4, .7), smoothstep(.62, .75, sm) * .6);
		c = mix(c, vec3(.92, .22, .16) * (.55 + .7 * lum), flush * .55);
		float cell = hash31(floor(lp * 6.5)); organ = step(.93, cell) * pow(.5 + .5 * sin(g_time * 2.6 - lp.x * .55 + cell * 9.0), 4.0) * shine;
	}
	vec3 alb = to_lin(c) * .82; float em = 1.0 - COLOR.a;
	float net = smoothstep(.2, .9, n.y) * g_env.y; if (net > .01) net *= caustic(wp);
	v_sun = sun_at(wp.y) * (1.0 + net * .7) * depth_sun(wp.z);
	float fg = max(fog_amount(wp.z), hide), dk = front_dark(wp.z);
	vec3 water = water_at(sp);
	vec3 fogc = mix(g_shade.rgb * .62, water, smoothstep(.45, 1.0, fg));
	fogc = mix(fogc, water * .55 + water * .5 * smoothstep(.0, 1.0, n.y) * (.6 + .5 * noise3(lp * 3.0)), step(.01, hide));
	float keep = (1.0 - fg) * (1.0 - dk);
	ALBEDO = alb * keep;
	EMISSION = alb * (ambient_light(n) * 1.15 + em * 3.2 * glow) * keep + fogc * fg;
	NORMAL = safe_n(mat3(VIEW_MATRIX) * n);
	EMISSION += (mix(vec3(.25, .55, 1.0), vec3(.85, .35, 1.0), hash31(floor(lp * 6.5) + 4.0)) * organ * .95 + alb * flush * .22 * step(float(skin), 1.5)) * (1.0 - dk);
	EMISSION += to_lin(lit) * keep * 1.6;
	if (hero > .5) { float k = clamp(dot(n, normalize(vec3(-.45, .72, .52))), 0.0, 1.0), rim = pow(clamp(1.0 - abs(wn.z), 0.0, 1.0), 2.0) * smoothstep(-.1, .7, n.y); EMISSION += alb * key * (vec3(1.15, 1.02, .74) * k * k * k * 3.6 + vec3(.05, .13, .20) + vec3(.30, .85, .62) * rim * 1.4) * keep; }
	else EMISSION += alb * key * (.45 + .55 * smoothstep(-.6, .9, n.y + n.z * .5)) * keep;
	if (ghost > .5) { float ln = .62 + .38 * step(.4, fract(wp.y * 3.2 - g_time * .6)); ALBEDO = vec3(0.0); EMISSION = vec3(.10, .62, .78) * (.18 + .9 * lum + .7 * pow(1.0 - abs(n.z), 2.0)) * ln * (.88 + .12 * sin(g_time * 9.0)) + water * .55; }
	EMISSION += sonar_echo(wp, n) * (1.0 - dk);
	ROUGHNESS = 1.0;
	OUT_LIT
}
