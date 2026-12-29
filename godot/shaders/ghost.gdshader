shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_back;
// The kart of a lap from before: cold light that is strongest where the shape turns away from you. A first pass writes only its depth, so nothing inside it shows through.
uniform vec3 tint : source_color = vec3(0.35, 0.78, 1.0);
uniform float show = 1.0;
varying float high;
void vertex() { high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	float line = 0.5 + 0.5 * sin(high * 90.0 - TIME * 5.0);
	float light = 0.35 + 0.65 * clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = tint * (0.32 * light + 1.15 * edge) + vec3(0.25) * edge; ALPHA = show * clamp(0.30 + 0.62 * edge + 0.05 * line, 0.0, 0.95);
}
