shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Light that hangs in the air round a lamp, or lies on the road under it. on: how strong; flat_: 1 when it lies on the road
uniform float on = 0.0; uniform float flat_ = 0.0; uniform vec3 tone = vec3(1.0, 0.10, 0.045);
void vertex() { if (flat_ < 0.5) { vec3 at = MODEL_MATRIX[3].xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) + normalize(CAMERA_POSITION_WORLD - at) * 0.12, 1.0); } }
void fragment() { float r = length(UV * 2.0 - 1.0); float a = flat_ > 0.5 ? pow(max(1.0 - r, 0.0), 1.6) * 0.16 : pow(max(1.0 - r, 0.0), 3.2) * 0.85; ALBEDO = tone * a * on; }
