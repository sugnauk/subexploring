shader_type spatial;
// The aquarium hall: dry land, lit only by strip lamps and by the tanks themselves. Straight-on view; depth shears down the frame.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "screen.gdshaderinc"
uniform int kind = 0;               // 0 built 1 floor 2 glass 3 person 4 silhouette 5 lamp cone 6 console icon
uniform vec4 lamps[12];             // x, y, strength, -
uniform vec4 rects[4];              // tank openings: x0, x1, y0, y1
uniform vec4 tints[4];              // average colour of each tank, w brightness
uniform sampler2D tank0 : filter_nearest, source_color; uniform sampler2D tank1 : filter_nearest, source_color; uniform sampler2D tank2 : filter_nearest, source_color; uniform sampler2D tank3 : filter_nearest, source_color;
uniform int which = 0;
uniform float dry = 0.0;            // an unbuilt tank
uniform float stride = 0.0; uniform float gait = 0.0; uniform float point = 0.0; uniform float t = 0.0;
varying vec3 wp; varying vec3 wn; varying vec3 lp;
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	vec3 v = VERTEX; lp = v;
	if (kind == 3) {
		int l = int(UV.x + .5); float w = UV.y;
		if (l > 0) {
			float s = (l == 1 || l == 4) ? 1.0 : -1.0, hinge = l < 3 ? .84 : 1.33; float a = sin(stride) * s * (l < 3 ? .55 : .42) * gait;
			if (l == 3) a = mix(a, 1.65, point);
			hinge *= t; float dy = v.y - hinge, dx = v.x; float k = smoothstep(0.0, .25, w);
			vec2 r = vec2(cos(a) * dx - sin(a) * dy, sin(a) * dx + cos(a) * dy); v.xy = mix(v.xy, vec2(0.0, hinge) + r, k);
			if (l < 3) { float knee = max(0.0, cos(stride) * s) * gait * smoothstep(.4, 1.0, w); v.x -= knee * .16; v.y += knee * .10; }
		}
		v.y += abs(sin(stride)) * .035 * gait;
	}
	vec4 q = MODEL_MATRIX * vec4(v, 1.0); wp = q.xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	q.y -= max(q.z, 0.0) * .36; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * q;
}
vec3 pane_raw(int i, vec2 uv) { return i == 0 ? texture(tank0, uv).rgb : (i == 1 ? texture(tank1, uv).rgb : (i == 2 ? texture(tank2, uv).rgb : texture(tank3, uv).rgb)); }
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 pane(int i, vec2 uv) { return pow(pane_raw(i, uv), vec3(2.2)); }   // tanks arrive as screen values here
#else
vec3 pane(int i, vec2 uv) { return pane_raw(i, uv); }
#endif
float rr(vec2 p, vec2 h, float r) { vec2 d = abs(p) - h + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
vec3 lit(vec3 p, vec3 n, float seam) {      // light arriving at a point
	vec3 c = vec3(.44, .58, .80) * (.40 + .16 * n.y);
	for (int i = 0; i < 12; i++) { vec2 d = p.xy - lamps[i].xy; if (lamps[i].z <= 0.0) continue; float down = max(-d.y, 0.0), cone = exp(-pow(d.x / (1.1 + down * .55), 2.0)); c += vec3(.35, .95, 1.0) * lamps[i].z * cone * exp(-down * .42) * step(d.y, .25) * 1.5 * (.6 + .4 * max(n.y, n.z)); }
	for (int i = 0; i < 4; i++) {           // tanks spill onto what stands before them
		float x = max(max(rects[i].x - p.x, p.x - rects[i].y), 0.0), y = max(max(rects[i].z - p.y, p.y - rects[i].w), 0.0); float w = tints[i].w * exp(-(x * x + y * y) * .35);
		c += tints[i].rgb * w * mix(1.0, .5 + .9 * max(max(n.x, -n.x) * .8, n.y), seam) * 1.05;
	}
	return c;
}
void fragment() {
	vec3 n = FRONT_FACING ? wn : -wn; vec3 o = vec3(0.0); vec2 g = floor(wp.xy * 14.0);
	if (kind == 1) {
		float z = wp.z; vec2 p = vec2(wp.x, z); vec2 pg = floor(p * vec2(14.0, 9.0)) / vec2(14.0, 9.0);
		vec2 tile = vec2(4.6, 2.9); vec2 f = abs(fract(p / tile) - .5) * tile; float gap = min(tile.x * .5 - f.x, tile.y * .5 - f.y);
		float th = h21(floor(p / tile) + 3.0); float sheen = .62 + .38 * n2(pg * vec2(.8, 2.6)) ;
		o = lin(vec3(.085, .20, .36) * (.86 + .22 * th) * (1.0 - .035 * z)) * (1.0 + .5 * n2(pg * vec2(1.6, .7)));
		float wob = (n2(vec2(pg.x * .9, pg.y * 7.0)) - .5) * .9 + (h21(floor(p * vec2(3.0, 7.0))) - .5) * .5;
		for (int i = 0; i < 4; i++) {        // polished stone mirrors the glass above it
			vec2 u = vec2((wp.x + wob * .6 - rects[i].x) / (rects[i].y - rects[i].x), 0.0); if (tints[i].w <= 0.0 || u.x < 0.0 || u.x > 1.0) continue;
			vec3 a = vec3(0.0); for (int k = 0; k < 7; k++) { float hh = (z * 1.05 + wob * 1.4 + float(k) * .55) / (rects[i].w - rects[i].z); a += pane(i, vec2(u.x + float(k - 3) * .006, 1.0 - clamp(hh, .01, .99))); }
			o += a / 7.0 * sheen * (.95 + .5 * smoothstep(.55, .8, n2(vec2(pg.x * 1.4, pg.y * 3.4)))) * exp(-z * .17) * smoothstep(0.0, .03, u.x) * smoothstep(1.0, .97, u.x);
		}
		for (int i = 0; i < 12; i++) if (lamps[i].z > 0.0) o += vec3(.10, .55, .62) * exp(-pow((wp.x + wob * .5 - lamps[i].x) / .8, 2.0)) * smoothstep(.45, .8, n2(vec2(pg.x * 2.0, pg.y * 5.0))) * .55 * lamps[i].z;
		o *= 1.0 - .24 * step(gap, .04); o += vec3(.05, .10, .15) * step(gap, .09) * step(.04, gap) * .22;
		o *= mix(1.0, .45, smoothstep(4.0, 11.0, z));
	} else if (kind == 2) {
		vec4 r = rects[which]; vec2 uv = vec2((wp.x - r.x) / (r.y - r.x), (wp.y - r.z) / (r.w - r.z)); vec2 c = wp.xy - vec2(r.x + r.y, r.z + r.w) * .5; float d = rr(c, vec2(r.y - r.x, r.w - r.z) * .5, .62);
		if (d > 0.0) discard;
		if (dry > .5) { float s = step(.5, fract((wp.x + wp.y) * .22)); o = lin(vec3(.028, .085, .15) * (.9 + .2 * uv.y)) * (1.0 + .10 * s); o += lin(vec3(.05, .16, .24)) * step(abs(fract(wp.x * .32) - .5), .012); }
		else { o = pane(which, vec2(uv.x, 1.0 - uv.y)); }
		o += vec3(.25, .75, .85) * (smoothstep(-.10, -.02, d) * .55 + smoothstep(-.32, -.05, d) * .07);
		float gl = smoothstep(.02, .0, abs(fract((c.x + c.y * .55) * .055 + .28) - .5) - .035); o += vec3(.5, .8, .9) * gl * .018;
	} else if (kind == 4) { o = lin(mix(vec3(.004, .018, .045), COLOR.rgb * vec3(.50, .16, .55), smoothstep(.55, 1.0, lp.y) * dry)); }
	else if (kind == 5) discard;
	else if (kind == 6) { o = vec3(.16, .95, .92) * (.55 + .75 * dot(COLOR.rgb, vec3(.4, .4, .2))); }
	else {
		vec3 a = COLOR.rgb; if (kind == 0) { a *= .90 + .16 * n2(g * .16) + .07 * h21(g); a *= 1.0 - .10 * step(.93, h21(vec2(floor(wp.x * 3.0), floor(wp.y * .8)))) ; }
		float em = 1.0 - COLOR.a; vec3 L = lit(wp, n, kind == 3 ? 1.0 : 0.0); if (kind == 3) { L = floor(L * 6.0 + .5) / 6.0 * .85 + L * .15; L += vec3(.36, .33, .30); }
		o = lin(a) * mix(L, vec3(1.0), 0.0) * (kind == 3 ? 1.0 : 1.7) + lin(a) * em * 2.6;
	}
	ALBEDO = o;
	OUT_FLAT
}
