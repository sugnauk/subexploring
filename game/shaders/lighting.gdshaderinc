// Stepped, painterly light response. LIGHT_K = per-pixel sunlight gain (caustics * depth), set in fragment().
varying float v_sun;
void light() {
	float n = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float k = clamp(n * .62 + .38, 0.0, 1.0) * mix(.18, 1.0, ATTENUATION);
		k = mix(k, floor(k * 5.0 + .5) / 5.0, .75);
		DIFFUSE_LIGHT += k * v_sun * LIGHT_COLOR / PI;
	} else {
		float k = clamp(n * .45 + .55, 0.0, 1.0) * ATTENUATION;
		k = mix(k, floor(k * 7.0 + .5) / 7.0, .6);
		DIFFUSE_LIGHT += k * LIGHT_COLOR / PI;
	}
}
