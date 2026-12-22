shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "screen.gdshaderinc"
// Light falling from a strip lamp through slightly damp air.
varying vec2 lp;
void vertex() { lp = VERTEX.xy; vec4 q = MODEL_MATRIX * vec4(VERTEX, 1.0); q.y -= q.z * .36; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * q; }
void fragment() { float d = -lp.y, w = .72 + d * .85, a = smoothstep(1.0, .25, abs(lp.x) / w) * exp(-d * .85) * smoothstep(0.0, .1, d); a = floor(a * 14.0 + .5) / 14.0; ALBEDO = vec3(.10, .62, .72) * a * .55;
	OUT_ADD
}
