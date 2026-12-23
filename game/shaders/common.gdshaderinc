// Shared by every world material.
// g_env: x sunlight 0..1, y caustics 0..1, z ambient 0..1, w fog density per metre
global uniform vec3 g_cam;
global uniform float g_size;
global uniform float g_time;
global uniform vec4 g_water_top : source_color;
global uniform vec4 g_water_mid : source_color;
global uniform vec4 g_water_low : source_color;
global uniform vec4 g_shade : source_color;
global uniform vec4 g_env;
global uniform vec4 g_sonar; // xy origin, z radius, w strength
global uniform vec4 g_wash; // where the water behind the boat still moves, and which way: springs back past rest
global uniform vec4 g_sub; // xy position, z speed: vegetation bends away

const float PLAY_HALF = 2.5; // |z| below this is truly orthographic
const float FOCAL = 45.0;

// Depth-scaled orthographic projection. The gameplay plane is exactly orthographic (pixel-stable,
// 1:1 with physics); layers behind shrink towards the camera axis so parallax is continuous, and a
// gentle oblique shear exposes the tops of ledges, plates and the sea floor.
vec3 world_warp(vec3 w) {
	float d = sign(w.z) * max(abs(w.z) - PLAY_HALF, 0.0);
	float s = FOCAL / (FOCAL - d);
	vec2 q = (w.xy - g_cam.xy) * s;
	q.y += w.z < 0.0 ? 1.5 * (1.0 - exp(w.z * 0.16)) : -w.z * 0.24;
	return vec3(g_cam.xy + q, w.z);
}

vec3 to_lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// one invalid pixel blooms into a white ball, so no zero-length normal may survive
vec3 safe_n(vec3 v) { float l = dot(v, v); return l > 1e-12 ? v * inversesqrt(l) : vec3(0.0, 1.0, 0.0); }
float hash31(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float hash21(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1,0,0)), f.x), mix(hash31(i + vec3(0,1,0)), hash31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0,0,1)), hash31(i + vec3(1,0,1)), f.x), mix(hash31(i + vec3(0,1,1)), hash31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1,0)), f.x), mix(hash21(i + vec2(0,1)), hash21(i + vec2(1,1)), f.x), f.y);
}
// distance to the nearest animated cell border: the light net on the sea floor
float cell_net(vec2 p, float t) {
	vec2 n = floor(p), f = fract(p); vec2 mr = vec2(0.0); float md = 8.0; vec2 mg = vec2(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)); vec2 c = n + g;
		vec2 o = .5 + .38 * sin(t + 6.2831 * vec2(hash21(c), hash21(c + 17.3)));
		vec2 r = g + o - f; float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = g; }
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 g = mg + vec2(float(i), float(j)); vec2 c = n + g;
		vec2 o = .5 + .38 * sin(t + 6.2831 * vec2(hash21(c), hash21(c + 17.3)));
		vec2 r = g + o - f;
		if (dot(mr - r, mr - r) > .00001) md = min(md, dot(.5 * (mr + r), normalize(r - mr)));
	}
	return md;
}
float caustic(vec3 w) {
	if (g_env.y < .01 || w.y < -62.0) return 0.0;
	vec2 p = w.xz * vec2(.42, .5) + vec2(noise2(w.xz * .35 + g_time * .12), noise2(w.zx * .35 - g_time * .1)) * .9;
	float d = cell_net(p, g_time * .55);
	float fade = clamp(1.0 + (w.y + 6.0) / 60.0, 0.0, 1.0);
	return (smoothstep(.085, .02, d) + .28 * smoothstep(.24, .05, d)) * fade;
}
// colour of open water seen along the view ray, by height on screen
vec3 water_at(vec2 warped) {
	float v = (warped.y - g_cam.y) / g_size; // -.5 .. .5
	vec3 c = mix(g_water_low.rgb, g_water_mid.rgb, smoothstep(-.32, .02, v));
	return mix(c, g_water_top.rgb, smoothstep(.12, .52, v));
}
float fog_amount(float z) { return max(1.0 - exp(-max(-z - 3.0, 0.0) * g_env.w), .40 * smoothstep(-3.2, -6.0, z)); } // a clear step back just behind the water you sail in
float sun_at(float y) { return g_env.x * exp(min(y, 0.0) * .018); }
// near silhouettes framing the shot
float front_dark(float z) { return smoothstep(6.2, 8.5, z); }

vec3 ambient_light(vec3 n) {
	float up = n.y * .5 + .5;
	return mix(g_shade.rgb * 1.0, g_water_top.rgb * .9 + .12, up * up) * g_env.z;
}
// sunlight dies away behind the gameplay plane so mid layers read as blue silhouettes
float depth_sun(float z) { return mix(1.0, .42, smoothstep(-4.0, -13.0, z)); }
// Rock and life answer the sonar wavefront with a teal contour that lingers briefly behind it
vec3 sonar_echo(vec3 w, vec3 n) {
	if (g_sonar.w < .01) return vec3(0.0);
	float d = g_sonar.z - length(w.xy - g_sonar.xy);
	float band = smoothstep(.0, .6, d) * smoothstep(9.0, 0.0, d);
	float line = .25 + .75 * step(.5, fract((w.x + w.y) * .5 + w.z * .25)) * smoothstep(9.0, 1.0, d);
	return vec3(.05, .95, .78) * band * line * g_sonar.w * (.25 + .75 * smoothstep(-12.0, 0.0, w.z));
}
