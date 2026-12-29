shader_type spatial;
#include "res://shaders/town.gdshaderinc"
void fragment() { ALBEDO = vec3(0.75, 0.70, 0.58); ROUGHNESS = 0.25; EMISSION = vec3(1.0, 0.66, 0.30) * (0.55 + 3.6 * night); }
