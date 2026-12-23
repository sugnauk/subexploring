shader_type spatial;
// Full-screen pass over opaque geometry: silhouettes, rim light, sun shafts. Transparents draw after it.
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "screen.gdshaderinc"
#include "common.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform sampler2D dep : hint_depth_texture, filter_nearest;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
#define HAS_NORMALS
uniform sampler2D nrm : hint_normal_roughness_texture, filter_nearest;
#endif
uniform float cam_far = 260.0;
uniform float cam_near = 1.0;
uniform float shafts = 1.0;
uniform sampler2D rock : filter_linear, repeat_disable;   // open water around each point of the sailing plane
uniform vec4 world_rect = vec4(0.0, -504.0, 1600.0, 512.0);
uniform float contour = 0.0;
uniform vec4 shaft_color : source_color = vec4(.60, 1., .72, 1.);
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float wz(vec2 uv) { return g_cam.z - (cam_near + (1.0 - textureLod(dep, uv, 0.0).r) * (cam_far - cam_near)); } // world z
#ifdef HAS_NORMALS
vec3 nn(vec2 uv) { return safe_n(textureLod(nrm, uv, 0.0).xyz * 2.0 - 1.0); }
#endif
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE, uv = SCREEN_UV;
	vec3 c = textureLod(scr, uv, 0.0).rgb;
	if (!(dot(c, c) < 4000.0)) { c = textureLod(scr, uv - vec2(px.x * 2.0, 0), 0.0).rgb; if (!(dot(c, c) < 4000.0)) c = g_water_mid.rgb; } // an invalid pixel would bloom into a ball
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	c = to_lin(c);
#endif
	float z = wz(uv);
	if (z < -190.0) c = water_at(g_cam.xy + vec2((uv.x - .5) * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, .5 - uv.y) * g_size); // empty water shares the fog gradient
	float zu = wz(uv + vec2(0, -px.y)), zd = wz(uv + vec2(0, px.y)), zl = wz(uv - vec2(px.x, 0)), zr = wz(uv + vec2(px.x, 0));
	float nearfade = smoothstep(-13.0, -4.0, z) * (1.0 - front_dark(z));
	float edge = max(max(z - zd, z - zu), max(z - zl, z - zr));
	float top = z - zu;
	float ol = smoothstep(.5, 1.4, edge) * nearfade; if (contour > 0.0) ol *= mix(smoothstep(-2.6, -2.0, z), 1.0, min(contour, 1.0));      // beside a painted animal only the boat and what is near it are outlined
	if (contour > 0.0) { float per0 = 2.0 / abs(PROJECTION_MATRIX[1][1]) / VIEWPORT_SIZE.y; vec2 w0 = (g_cam.xy + (uv - .5) * vec2(1.0, -1.0) * VIEWPORT_SIZE * per0 - world_rect.xy) / world_rect.zw; ol *= mix(smoothstep(3.2, 2.5, z) * smoothstep(-2.4, -.7, (texture(rock, vec2(w0.x, 1.0 - w0.y)).r * 255.0 - 128.0) / 40.0), 1.0, min(contour, 1.0)); }          // and masonry in front draws no line where rock is lost in the dark behind it
#ifdef HAS_NORMALS
	vec3 n = nn(uv);
#else
	vec3 n = vec3(0.0, 1.0, 0.0); // the browser renderer keeps no normals: every top edge counts as lit, and creases are left out
#endif
	// crisp dark contour, but lit upper edges glow instead: the reference's hand-placed highlights
	float lit = step(.9, top) * step(.05, n.y) * g_env.x;
	c = mix(c, c * vec3(.42, .46, .56), ol * .72 * (1.0 - lit));
	c = mix(c, c * 1.35 + vec3(.05,.06,.045), ol * lit * .8);
	// interior creases
#ifdef HAS_NORMALS
	float cv = dot(n - nn(uv + vec2(px.x, 0)), vec3(1, 0, 0)) + dot(n - nn(uv + vec2(0, -px.y)), vec3(0, -1, 0));
	c *= 1.0 + clamp(cv, -1.0, 1.0) * -.10 * nearfade;
#endif
	// --- the wall you would touch: a drawn edge exactly where the rock is solid, lit where light falls on it
	if (contour > 0.0) {
		float per = 2.0 / abs(PROJECTION_MATRIX[1][1]) / VIEWPORT_SIZE.y; vec2 w = g_cam.xy + (uv - .5) * vec2(1.0, -1.0) * VIEWPORT_SIZE * per; vec2 ru = (w - world_rect.xy) / world_rect.zw; ru.y = 1.0 - ru.y; vec2 h = vec2(.5) / world_rect.zw;
		float cl = (texture(rock, ru).r * 255.0 - 128.0) / 40.0; vec2 g = vec2(texture(rock, ru + vec2(h.x, 0.0)).r - texture(rock, ru - vec2(h.x, 0.0)).r, texture(rock, ru - vec2(0.0, h.y)).r - texture(rock, ru + vec2(0.0, h.y)).r);
		if (w.y < -.3 && z > -9.0 && z < 6.2) {
			float edge_ = step(cl, 0.02) * step(-per * 2.0, cl); vec3 rim = mix(g_water_top.rgb * .55 + .03, vec3(1.0, .93, .70) * (.25 + .6 * g_env.x), step(.0, g.y));
			float deep = smoothstep(-.5, -3.0, cl) * contour, lu = dot(c, vec3(.3, .59, .11));
			c = mix(c, mix(vec3(lu), g_shade.rgb * (.25 + lu), .55), deep * .55) * (1.0 - .62 * deep);          // the heart of the rock falls into shade
			float back = smoothstep(.1, .5, cl) * smoothstep(-2.4, -4.0, z) * contour; c = mix(c, mix(g_water_mid.rgb, g_water_top.rgb, .35) * .8 + .01, back * .42); // the wall behind open water is seen through it
			c = mix(c, max(c * 1.3, rim), edge_ * .6 * contour);
		}
	}
	// --- sun shafts fan out from a point above the frame
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 q = vec2((uv.x - .72) * asp, uv.y + .75);
	float a = q.x / q.y, dr = g_cam.x * .012;
	float b1 = noise2(vec2(a * 15.0 + dr * 3.0, g_time * .10)), b2 = noise2(vec2(a * 37.0 + dr * 7.0, g_time * .17 + 9.0));
	float beam = smoothstep(.42, .95, b1 * .68 + b2 * .42);
	beam = floor(beam * 6.0 + .5 * hash21(floor(uv * VIEWPORT_SIZE))) / 6.0;
	float wy = g_cam.y + (.5 - uv.y) * g_size;
	float reach = exp(min(wy, 0.0) * .055) * smoothstep(1.02, .15, uv.y + abs(uv.x - .68) * .35);
	float dist = smoothstep(3.0, -30.0, z) * .85 + .15;
	c += shaft_color.rgb * beam * reach * dist * g_env.x * shafts * .34;
	ALBEDO = c;
	OUT_FLAT
}
