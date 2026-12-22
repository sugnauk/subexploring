shader_type canvas_item;
// Pixel world -> screen: every texel lands on a whole number of screen pixels, hard-edged and drawn from stepped tones.
uniform sampler2D world : filter_nearest;
uniform vec2 screen = vec2(1600.0, 900.0);   // real screen pixels
uniform float zoom = 2.0;                    // screen pixels per texel, always whole
uniform vec2 scroll;                         // sub-texel camera remainder, in texels
uniform float levels = 20.0;
uniform float crisp = .55;
uniform float vignette = .20;
uniform float flash = 0.0;
uniform float exposure = 0.0;
const int B[16] = int[16](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5);
void fragment() {
	vec2 half_ = floor(vec2(textureSize(world, 0)) * .5);
	vec2 px = floor(UV * screen) - floor(screen * .5) + floor(scroll * zoom + .5);
	ivec2 t = ivec2(half_ + floor((px + .25) / zoom));
	vec3 o = texelFetch(world, t, 0).rgb;
	// lift each texel away from its neighbours: clusters read as brush marks, not as a soft gradient
	vec3 nb = (texelFetch(world, t + ivec2(1,0), 0).rgb + texelFetch(world, t - ivec2(1,0), 0).rgb + texelFetch(world, t + ivec2(0,1), 0).rgb + texelFetch(world, t - ivec2(0,1), 0).rgb) * .25;
	o = clamp(o + clamp((o - nb) * crisp, -.10, .10), 0.0, 1.0) * exp2(exposure);
	float l = dot(o, vec3(.3, .59, .11));
	o = mix(vec3(l), o, 1.14);
	// steps of brightness that keep the hue; dither only right at a step, so flats stay flat
	float m = max(max(o.r, o.g), max(o.b, .001)); ivec2 bp = t & ivec2(3);
	float dth = (float(B[bp.y * 4 + bp.x]) + .5) / 16.0 - .5;
	o *= floor(m * levels + .5 + dth * .30) / (m * levels);
	vec2 e = UV - .5; o *= 1.0 - vignette * smoothstep(.25, .85, dot(e, e) * 2.0);
	COLOR = vec4(mix(o, vec3(1.0), flash), 1.0);
}
