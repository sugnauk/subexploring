shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled, ambient_light_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
#include "lighting.gdshaderinc"
uniform float sway = 0.0;
uniform float stone = 0.0;
varying vec3 wp; varying vec3 wn; varying vec2 sp; varying float tone;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; tone = hash31(floor(o * 3.0));
	float w = UV.y * UV.y, ph = UV.x + o.x * .35 + o.z * .2;
	vec3 sw = vec3(sin(g_time * 1.1 + ph + VERTEX.y * .45) * .55 + sin(g_time * .43 + ph * .5) * .45, 0.0, cos(g_time * .8 + ph) * .25);
	VERTEX += sw * w * sway;
	vec2 away = VERTEX.xy - g_sub.xy; float d = length(away);  // wash from the submarine
	VERTEX.x += sign(away.x) * w * min(sway * 2.0, 1.0) * smoothstep(5.0, 1.0, d) * clamp(g_sub.z * .12, 0.0, .9) * smoothstep(5.0, 1.0, abs(VERTEX.z));
	vec2 far_ = VERTEX.xy - g_wash.xy; VERTEX.xy += g_wash.zw * vec2(1.0, .35) * w * min(sway * 2.0, 1.0) * exp(-dot(far_, far_) / 16.0) * smoothstep(5.0, 1.0, abs(VERTEX.z));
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
	vec3 n = safe_n(FRONT_FACING ? wn : -wn);
	vec3 p = (floor(wp * 28.0) + .5) / 28.0;
	vec3 c = COLOR.rgb;
	float fine = noise3(p * 3.0 + 7.0);
	if (stone > .5) {
		c *= mix(vec3(.66,.70,.78), vec3(1.05,1.03,.97), smoothstep(.25, .75, fine)) * (.92 + .14 * hash31(floor(p * 4.0)));
		float m = smoothstep(.55, .85, n.y + (noise3(p * 1.4 + 50.0) - .5) * 1.1);
		c = mix(c, mix(vec3(.38,.40,.12), vec3(.68,.66,.2), fine), m * .55);
	} else c *= .88 + .2 * fine;
	c *= .9 + .2 * tone;
	vec3 alb = to_lin(c);
	float net = smoothstep(.1, .8, n.y) * g_env.y; if (net > .01) net *= caustic(wp);
	v_sun = sun_at(wp.y) * (1.02 + net * .9) * depth_sun(wp.z);
	float fg = fog_amount(wp.z), dk = front_dark(wp.z);
	vec3 fogc = mix(g_shade.rgb * .62, water_at(sp), smoothstep(.45, 1.0, fg));
	float keep = (1.0 - fg) * (1.0 - dk) * cut_shade(wp);
	float em = 1.0 - COLOR.a;
	ALBEDO = alb * keep;
	EMISSION = alb * (ambient_light(n) + em * 3.0) * keep + fogc * fg * (1.0 - dk) + g_shade.rgb * .04 * dk;
	NORMAL = safe_n((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION += sonar_echo(wp, n) * (1.0 - dk);
	ROUGHNESS = 1.0;
	OUT_LIT
}
