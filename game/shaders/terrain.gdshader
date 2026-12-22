shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled, ambient_light_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
#include "lighting.gdshaderinc"
uniform float seabed = 0.0; // 1 on the distant sea floor sheet
varying vec3 wp; varying vec3 wn; varying vec2 sp;
void vertex() {
	wp = VERTEX; wn = NORMAL;
	if (!IN_SHADOW_PASS) { vec3 q = world_warp(VERTEX); sp = q.xy; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0); }
}
uniform sampler2D cutaway : filter_linear, repeat_disable;
uniform vec4 world_rect = vec4(0.0, -504.0, 1600.0, 512.0);
// Rock between the camera and an enclosed passage falls into shade, so the way through stays readable
float cut_shade(vec3 w) {
	vec2 q = textureLod(cutaway, vec2((w.x - world_rect.x) / world_rect.z, 1.0 - (w.y - world_rect.y) / world_rect.w), 0.0).rg;
	return 1.0 - .78 * smoothstep(.1, 1.3, q.r * 5.1) * smoothstep(.80, .42, q.g) * smoothstep(.6, 2.2, w.z);
}
void fragment() {
	vec3 n = safe_n(wn);
	vec3 p = (floor(wp * 28.0) + .5) / 28.0;            // texture lives on a world-space pixel grid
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
	n = safe_n(mix(n, safe_n(floor(n * 2.2 + .5) + n * .35), .55 * rk) + bn * rk);
	// --- geology changes with the region
	float kv = smoothstep(1230.0, 1256.0, wp.x) * smoothstep(-252.0, -270.0, wp.y) * smoothstep(-400.0, -384.0, wp.y);
	float km = smoothstep(1424.0, 1434.0, wp.x) * smoothstep(-240.0, -256.0, wp.y) * smoothstep(-404.0, -386.0, wp.y); kv *= 1.0 - km;
	float fleet = smoothstep(596.0, 640.0, wp.x) * smoothstep(1064.0, 1040.0, wp.x) * smoothstep(-160.0, -190.0, wp.y) * smoothstep(-320.0, -306.0, wp.y), nave = smoothstep(1040.0, 1050.0, wp.x) * smoothstep(1434.0, 1426.0, wp.x) * smoothstep(-386.0, -400.0, wp.y), anvil = smoothstep(1000.0, 1024.0, wp.x) * smoothstep(1250.0, 1230.0, wp.x) * smoothstep(-300.0, -322.0, wp.y) * smoothstep(-412.0, -400.0, wp.y) * (1.0 - nave), city = smoothstep(996.0, 1004.0, wp.x) * smoothstep(1112.0, 1102.0, wp.x) * smoothstep(-90.0, -104.0, wp.y) * smoothstep(-154.0, -148.0, wp.y);
	fleet = max(fleet, smoothstep(1284.0, 1290.0, wp.x) * smoothstep(1340.0, 1334.0, wp.x) * smoothstep(-364.0, -370.0, wp.y) * smoothstep(-402.0, -398.0, wp.y));
	kv = max(kv * (1.0 - max(nave, fleet)), anvil); km = max(km, max(fleet, nave));
	float kl = smoothstep(-386.0, -404.0, wp.y), kr = smoothstep(1050.0, 1074.0, wp.x) * smoothstep(-184.0, -194.0, wp.y) * (1.0 - kv) * (1.0 - kl); kl *= (1.0 - nave) * (1.0 - anvil); kr = max(kr * (1.0 - fleet), city);
	float kc = smoothstep(600.0, 616.0, wp.x) * smoothstep(1006.0, 994.0, wp.x) * (1.0 - fleet), cave = kc * smoothstep(-34.0, -42.0, wp.y);
	float flowst = noise2(vec2(p.x * 1.6 + p.z * 1.3, p.y * .16)); vec3 glowc = vec3(0.0);
	st = mix(st, mix(vec3(.62,.58,.50), vec3(.90,.86,.74), bt * .5 + fine * .5), kc * (1.0 - cave) * .7);
	st = mix(st, mix(vec3(.30,.34,.32), vec3(.80,.76,.62), smoothstep(.2, .8, flowst)) * (.86 + .2 * fine), cave * .85);
	float kk = kc * (1.0 - cave) * smoothstep(752.0, 738.0, wp.x); st = mix(st, mix(vec3(.17,.25,.17), vec3(.40,.44,.26), bt * .5 + fine * .5), kk * .86);
	{   // dressed masonry
		vec2 mb = vec2(p.x + p.z * step(.6, an.x) + step(1.0, mod(p.y, 2.0)) * .9, p.y); vec2 mf = fract(mb / vec2(1.8, 1.0)); float mh = hash21(floor(mb / vec2(1.8, 1.0)) + 9.0);
		vec3 mr = mix(vec3(.30,.37,.34), vec3(.52,.55,.45), mh * .7 + fine * .3) * (1.0 - .5 * step(min(min(mf.x, 1.0 - mf.x) * 1.8, min(mf.y, 1.0 - mf.y)), .05)); mr *= 1.0 + .3 * smoothstep(.80, .9, mf.y) * step(an.y, .7); st = mix(st, mr, kr * .9);
	}
	st = mix(st, mix(vec3(.10,.11,.15), vec3(.27,.27,.34), bt * .6 + fine * .4), kv);
	float crack = smoothstep(.034, .0, abs(noise3(p * .55 + 30.0) + (noise3(p * 2.6 + 11.0) - .5) * .22 - .5) - .006) * smoothstep(.50, .72, noise3(p * .13 + 4.0)) * kv; glowc += mix(vec3(1.0, .16, .02), vec3(1.0, .62, .16), crack) * crack * (1.1 + .5 * sin(g_time * .7 + p.x * .3)) * smoothstep(-34.0, -14.0, wp.z);
	{ float col = floor(q.x / .85 + hash21(vec2(floor(q.z / 1.1), 4.0))), ct = hash21(vec2(col, floor(q.z / 1.1))); st = mix(st, mix(vec3(.13,.27,.42), vec3(.42,.68,.84), ct * .6 + fine * .4) * (.72 + .75 * smoothstep(.4, .9, n.y)) * mix(1.0, .62, max(fleet, nave)), km); }   // columnar blue basalt
	st = mix(st, mix(vec3(.10,.10,.22), vec3(.30,.26,.46), bt * .5 + fine * .5), kl);
	glowc += mix(vec3(.10,.55,1.0), vec3(.9,.35,1.0), step(.5, hash31(floor(p * 7.0) + 2.0))) * step(.991, hash31(floor(p * 7.0))) * kl * (.6 + .5 * sin(g_time * 1.3 + hash31(floor(p * 7.0) + 1.0) * 40.0));
	// --- moss settles on top and creeps over the lip
	float moss = smoothstep(.45, .8, n.y + (noise3(p * 1.3 + 50.0) - .5) * 1.3) * max(smoothstep(-95.0, -40.0, wp.y) * (1.0 - cave), kr);
	vec3 mc = mix(vec3(.27,.33,.09), vec3(.60,.61,.17), smoothstep(.35, .7, fine)); moss *= smoothstep(.35, .6, noise3(p * .5 + 70.0)); st = mix(st, mc, moss * .75);
	// --- sand with ripples and pebbles
	vec3 sd = mix(vec3(.58,.60,.50), vec3(.78,.76,.60), noise2(p.xz * .7) * .7 + fine * .3);
	sd *= 1.0 - .07 * smoothstep(.3, .9, sin(p.x * 1.1 + noise2(p.xz * .5) * 5.0 + p.z * 3.6)) - .16 * step(.93, hash21(floor(p.xz * 3.0)));
	sd = mix(sd, vec3(.16,.15,.18) * (.8 + .5 * fine), kv); sd = mix(sd, vec3(.20,.32,.44) * (.8 + .4 * fine), km); sd = mix(sd, vec3(.24,.24,.42) * (.8 + .4 * fine), kl); sd = mix(sd, vec3(.42,.46,.40) * (.8 + .4 * fine), kr);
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
	NORMAL = safe_n((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION += glowc * (1.0 - fg) * (1.0 - dk);
	EMISSION += sonar_echo(wp, n) * (1.0 - dk);
	ROUGHNESS = 1.0;
	OUT_LIT
}
