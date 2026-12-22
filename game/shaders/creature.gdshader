shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled, ambient_light_disabled;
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
uniform float flip = 1.0;        // which side of the limb carries suckers
uniform float flush = 0.0;       // anger, as colour
uniform float shine = 0.0;       // light organs
uniform float ghost = 0.0;       // a projection: light in the shape of an animal
uniform float variant = 0.0;     // 1 albino 2 golden 3 melanistic; schools encode it as INSTANCE_CUSTOM.z = 1 + variant
varying vec3 wp; varying vec3 wn; varying vec2 sp; varying vec3 lp; varying vec4 cu;
vec3 rotx(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
void vertex() {
	cu = mix(custom, INSTANCE_CUSTOM, use_instance); lp = VERTEX;
	vec3 v = VERTEX, n = NORMAL; float t = g_time * beat * (.5 + .5 * cu.y) + cu.x * 6.283, w = UV.y;
	if (rig == 1) {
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
		q = vec4(ctr + N * VERTEX.y + B * VERTEX.z, 1.0); wp = q.xyz; wn = safe_n(T * n.x + N * n.y + B * n.z);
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
	vec3 c = COLOR.rgb;
	float vr = max(variant, cu.z >= 1.5 ? floor(cu.z + .01) - 1.0 : 0.0), lum = dot(c, vec3(.3, .55, .15));
	c *= 1.0 + (fract(cu.z) - .5) * .16;
	if (vr > 2.5) c = mix(c, vec3(.07, .08, .11), .82);
	else if (vr > 1.5) c = mix(vec3(.75, .42, .06), vec3(1., .86, .32), lum * 1.3);
	else if (vr > .5) c = mix(vec3(.62, .56, .60), vec3(.93, .88, .84), lum * 1.1);
	c *= 1.0 + grain * (noise3(floor(lp * 16.0) / 16.0 * 3.4) - .5);
	c = mix(c, camo.rgb * (.55 + .8 * noise3(floor(lp * 12.0) / 12.0 * 4.0)), cu.w);
	float organ = 0.0;
	if (rig >= 8) {     // skin that changes its mind: mottling, flushing, light organs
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
	EMISSION += (mix(vec3(.25, .55, 1.0), vec3(.85, .35, 1.0), hash31(floor(lp * 6.5) + 4.0)) * organ * .95 + alb * flush * .22) * (1.0 - dk);
	EMISSION += alb * key * (.45 + .55 * smoothstep(-.6, .9, n.y + n.z * .5)) * keep;
	if (ghost > .5) { float ln = .62 + .38 * step(.4, fract(wp.y * 3.2 - g_time * .6)); ALBEDO = vec3(0.0); EMISSION = vec3(.10, .62, .78) * (.18 + .9 * lum + .7 * pow(1.0 - abs(n.z), 2.0)) * ln * (.88 + .12 * sin(g_time * 9.0)) + water * .55; }
	EMISSION += sonar_echo(wp, n) * (1.0 - dk);
	ROUGHNESS = 1.0;
}
