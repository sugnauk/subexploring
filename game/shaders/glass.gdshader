shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
uniform vec4 dome = vec4(.27, -.42, 2., 1.24); // x0, sill y, x1, radius
uniform float smoked = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 q = (lp.xy - vec2(dome.x, dome.y)) / vec2(dome.z - dome.x, dome.w - dome.y); // 0..1 across the canopy
	float r = length((q - vec2(.0, .0)) * vec2(1.0, 1.0));
	float rim = smoothstep(.84, .99, r);
	float arc = smoothstep(.055, .03, abs(r - .80)) * step(.35, q.y) * step(.42, q.x);
	float spot = step(length((q - vec2(.40, .74)) * vec2(1.0, 1.9)), .15) + step(length((q - vec2(.74, .42)) * vec2(2.0, 1.0)), .10);
	vec3 c = mix(to_lin(vec3(.10, .74, .82)), to_lin(vec3(.62, .98, 1.0)), rim);
	c = mix(c, to_lin(vec3(.05, .08, .16)), smoked * (1.0 - rim * .6));
	float hi = clamp(arc * .6 + spot, 0.0, 1.0); c = mix(c, vec3(1.0), hi * mix(1.0, .5, smoked));
	ALBEDO = c * mix(.45, 1.0, g_env.x);
	ALPHA = clamp(.13 + smoked * .35 + .7 * rim + hi * .85, 0.0, .95);
	OUT_FLAT
}
