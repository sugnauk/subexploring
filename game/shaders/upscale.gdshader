shader_type canvas_item;
// Pixel world -> screen: sub-texel scroll, painterly grade and gentle ordered-dither quantisation.
uniform sampler2D world : filter_nearest;
uniform vec2 margin;      // border texels rendered beyond the frame
uniform vec2 scroll;      // sub-texel camera remainder, in texels
uniform float levels = 30.0;
uniform float vignette = .22;
uniform float flash = 0.0;
uniform float exposure = 0.0;
const int B[16] = int[16](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5);
void fragment() {
	vec2 sz = vec2(textureSize(world, 0));
	vec2 t = margin + UV * (sz - margin * 2.0) + scroll;
	// nearest with a one-screen-pixel soft edge: no shimmer at non-integer scales
	vec2 w = fwidth(t); vec2 f = fract(t); vec2 base = floor(t);
	vec2 k = clamp((f - (1.0 - w)) / w, 0.0, 1.0);
	vec3 a = texelFetch(world, ivec2(base), 0).rgb, b = texelFetch(world, ivec2(base) + ivec2(1,0), 0).rgb;
	vec3 c = texelFetch(world, ivec2(base) + ivec2(0,1), 0).rgb, d = texelFetch(world, ivec2(base) + ivec2(1,1), 0).rgb;
	vec3 o = mix(mix(a, b, k.x), mix(c, d, k.x), k.y);
	o *= exp2(exposure);
	float l = dot(o, vec3(.3, .59, .11));
	o = mix(vec3(l), o, 1.10);
	ivec2 bp = ivec2(base) & ivec2(3);
	float dth = (float(B[bp.y * 4 + bp.x]) + .5) / 16.0 - .5;
	o = floor(o * levels + .5 + dth * .55) / levels;
	vec2 e = UV - .5; o *= 1.0 - vignette * smoothstep(.25, .85, dot(e, e) * 2.0);
	COLOR = vec4(mix(o, vec3(1.0), flash), 1.0);
}
