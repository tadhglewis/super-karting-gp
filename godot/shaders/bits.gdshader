shader_type spatial;
render_mode cull_disabled;
// Small things on the ground: leaves, paper, flowers. INSTANCE_CUSTOM.rgb: colour
varying flat vec3 own; varying float gone;
void vertex() { own = INSTANCE_CUSTOM.rgb; gone = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD); VERTEX *= smoothstep(48.0, 34.0, gone); }
void fragment() { ALBEDO = mix(COLOR.rgb, own, COLOR.a); ROUGHNESS = 0.85; SPECULAR = 0.25; if (!FRONT_FACING) NORMAL = -NORMAL; BACKLIGHT = own * 0.35; }
