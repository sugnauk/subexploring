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
	vec4 q = MODEL_MATRIX * vec4(v, 1.0); wp = q.xyz; wn = normalize(mat3(MODEL_MATRIX) * n);
	VERTEX = (VIEW_MATRIX * q).xyz; NORMAL = normalize(mat3(VIEW_MATRIX) * wn);
	if (!IN_SHADOW_PASS) { vec3 k = world_warp(wp); sp = k.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(k, 1.0); }
}
void fragment() {
	vec3 n = normalize(FRONT_FACING ? wn : -wn);
	vec3 c = COLOR.rgb;
	float vr = max(variant, cu.z >= 1.5 ? floor(cu.z + .01) - 1.0 : 0.0), lum = dot(c, vec3(.3, .55, .15));
	c *= 1.0 + (fract(cu.z) - .5) * .16;
	if (vr > 2.5) c = mix(c, vec3(.07, .08, .11), .82);
	else if (vr > 1.5) c = mix(vec3(.75, .42, .06), vec3(1., .86, .32), lum * 1.3);
	else if (vr > .5) c = mix(vec3(.62, .56, .60), vec3(.93, .88, .84), lum * 1.1);
	c *= 1.0 + grain * (noise3(floor(lp * 16.0) / 16.0 * 3.4) - .5);
	c = mix(c, camo.rgb * (.55 + .8 * noise3(floor(lp * 12.0) / 12.0 * 4.0)), cu.w);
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
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	EMISSION += sonar_echo(wp, n) * (1.0 - dk);
	ROUGHNESS = 1.0;
}
