shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
#include "lighting.gdshaderinc"
uniform float seabed = 0.0; // 1 on the distant sea floor sheet
varying vec3 wp; varying vec3 wn; varying vec2 sp;
void vertex() {
	wp = VERTEX; wn = NORMAL;
	if (!IN_SHADOW_PASS) { vec3 q = world_warp(VERTEX); sp = q.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0); }
}
uniform sampler2D cutaway : filter_linear, repeat_disable;
uniform vec4 world_rect = vec4(0.0, -144.0, 448.0, 152.0);
// Rock between the camera and an enclosed passage falls into shade, so the way through stays readable
float cut_shade(vec3 w) {
	vec2 q = textureLod(cutaway, vec2((w.x - world_rect.x) / world_rect.z, 1.0 - (w.y - world_rect.y) / world_rect.w), 0.0).rg;
	return 1.0 - .78 * smoothstep(.1, 1.3, q.r * 5.1) * smoothstep(.80, .42, q.g) * smoothstep(.6, 2.2, w.z);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 p = (floor(wp * 14.0) + .5) / 14.0;            // texture lives on a world-space pixel grid
	float ao = COLOR.r, rk = smoothstep(.35, .6, COLOR.g);
	// --- stone: jointed blocks, each with its own tone, chiselled patches and lit chips
	vec3 q = p + vec3(noise3(p * .22), noise3(p * .22 + 9.0), noise3(p * .22 + 19.0)) * 1.4;
	vec3 sz = vec3(1.05, 2.1, 1.2); float row = floor(q.y / sz.y);
	vec3 bq = vec3(q.x / sz.x + hash21(vec2(row, 3.0)) * .9, q.y / sz.y, q.z / sz.z + hash21(vec2(row, 8.0)));
	vec3 bi = floor(bq), bf = fract(bq); float bt = hash31(bi);
	vec3 an = abs(n); // only joints crossing this face
	float jx = min(bf.x, 1.0 - bf.x) * sz.x + step(.75, an.x) * 9.0, jy = min(bf.y, 1.0 - bf.y) * sz.y + step(.75, an.y) * 9.0, jz = min(bf.z, 1.0 - bf.z) * sz.z + step(.6, an.z) * 9.0;
	float joint = min(jx, min(jy, jz));
	float fine = noise3(p * vec3(2.4, 1.7, 2.4) + bt * 40.0), fleck = hash31(floor(p * 4.7));
	vec3 st = mix(vec3(.30,.34,.40), vec3(.58,.58,.57), bt * .65 + .35 * smoothstep(.3, .7, fine));
	st = mix(st, vec3(.72, .69, .62), smoothstep(.62, .66, fine) * .7);
	st = mix(st, vec3(.42, .36, .31), step(.80, hash31(bi + 5.0)) * .55);
	st *= .94 + .12 * fleck;
	st *= 1.0 - .30 * smoothstep(.12, .02, joint) * step(.45, hash31(floor(p * .9) + 3.0) * .5 + bt * .6);
	float chip = smoothstep(.13, .16, min(jx, jy)) * smoothstep(.27, .2, (1.0 - bf.y) * sz.y); st *= 1.0 + .28 * chip * step(an.y, .75);
	vec3 bn = (vec3(hash31(bi + 1.0), hash31(bi + 2.0), hash31(bi + 3.0)) - .5) * .55;  // each block faces its own way
	n = normalize(mix(n, normalize(floor(n * 2.2 + .5) + n * .35), .55 * rk) + bn * rk);
	// --- moss settles on top and creeps over the lip
	float moss = smoothstep(.45, .8, n.y + (noise3(p * 1.3 + 50.0) - .5) * 1.3) * smoothstep(-95.0, -40.0, wp.y);
	vec3 mc = mix(vec3(.27,.33,.09), vec3(.60,.61,.17), smoothstep(.35, .7, fine)); moss *= smoothstep(.35, .6, noise3(p * .5 + 70.0)); st = mix(st, mc, moss * .75);
	// --- sand with ripples and pebbles
	vec3 sd = mix(vec3(.58,.60,.50), vec3(.78,.76,.60), noise2(p.xz * .7) * .7 + fine * .3);
	sd *= 1.0 - .07 * smoothstep(.3, .9, sin(p.x * 1.1 + noise2(p.xz * .5) * 5.0 + p.z * 3.6)) - .16 * step(.93, hash21(floor(p.xz * 3.0)));
	vec3 alb = to_lin(mix(sd, st, rk));
	float net = smoothstep(.1, .7, n.y) * g_env.y; if (net > .01) net *= caustic(wp);
	float sun = sun_at(wp.y);
	v_sun = sun * (.80 + net * mix(1.7, .9, rk)) * depth_sun(wp.z);
	vec3 amb = ambient_light(n) * ao * ao;
	float fg = fog_amount(wp.z), dk = front_dark(wp.z);
	vec3 water = water_at(sp);
	// close-behind rock sinks into blue shade before it reaches open-water colour
	vec3 fogc = mix(g_shade.rgb * .62, water, max(smoothstep(.45, 1.0, fg), (1.0 - rk) * .9));
	fogc += water * fg * .5 * net * step(.5, seabed);
	float keep = (1.0 - fg) * (1.0 - dk) * cut_shade(wp);
	ALBEDO = alb * keep * mix(.35, 1.0, ao);
	EMISSION = (alb * amb + vec3(1., .72, .28) * net * net * sun * .30 * (1.0 - rk * .7)) * keep + fogc * fg * (1.0 - dk) + g_shade.rgb * .05 * dk;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION += sonar_echo(wp, n) * (1.0 - dk);
	ROUGHNESS = 1.0;
}
