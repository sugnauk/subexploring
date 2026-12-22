shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
uniform vec4 tint : source_color = vec4(1., .8, .45, 1.);
uniform float power = 1.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float k = pow(max(1.0 - r, 0.0), 2.2) + smoothstep(.30, .16, r) * .8;
	ALBEDO = tint.rgb * floor(k * 10.0 + .5) / 10.0 * power;
	OUT_ADD
}
