shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
uniform float power = 1.0;
uniform float len = 11.0;
uniform float half_angle = .235;
varying vec2 lp; varying vec3 wp;
void vertex() { lp = VERTEX.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = lp.x, off = .22;
	float a = abs(lp.y) / ((d + off) * tan(half_angle) + .12);
	float core = smoothstep(1.0, .72, a) * (.72 + .28 * smoothstep(.9, .0, a));
	float fall = pow(clamp(1.0 - d / len, 0.0, 1.0), 2.7) * smoothstep(-.05, .1, d);
	float k = core * fall; k = floor(k * 26.0 + .25) / 26.0;
	vec2 c = floor(wp.xy * 8.0 + vec2(g_time * .5, sin(g_time * .3 + wp.x * .2) * .8)); float h = hash21(c);
	float mote = step(.984, h) * (.5 + .5 * sin(g_time * 2.0 + h * 900.0));
	float day = mix(1.35, 1.0, g_env.x);
	float m = mote * core * smoothstep(0.0, .25, fall);
	ALBEDO = mix(vec3(1., .74, .26), vec3(1., .92, .60), smoothstep(.1, .7, k)) + m * .5;
	ALPHA = clamp(k * .72 * day + m * .8, 0.0, 1.0) * power;
	OUT_FLAT
}
