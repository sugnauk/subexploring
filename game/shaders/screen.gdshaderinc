// The browser renderer (Compatibility) adds light and stores pixels as screen values, 8 bits deep. There, shaders hand over
// screen values themselves, as the last line of fragment(). On desktop these lines are empty.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 to_screen(vec3 c) { return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); }
#define OUT_LIT { vec3 e_ = to_screen(EMISSION); ALBEDO = max(to_screen(EMISSION + ALBEDO) - e_, vec3(0.0)); EMISSION = e_; }
#define OUT_FLAT ALBEDO = to_screen(ALBEDO);
#define OUT_ADD ALBEDO = to_screen(ALBEDO + .05) - to_screen(vec3(.05));
#define OUT_PREMUL ALBEDO = to_screen(ALBEDO / max(ALPHA, .02)) * ALPHA;
#else
#define OUT_LIT
#define OUT_FLAT
#define OUT_ADD
#define OUT_PREMUL
#endif
