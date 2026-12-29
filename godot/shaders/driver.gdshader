shader_type spatial;
render_mode diffuse_burley;
// Suit, gloves, collar and boots. driver_paint: red and green are the team colours, blue is grey ink. driver_relief: folds and seams (r, g), shade (b). COLOR.r: roughness, COLOR.g: how much weave.
uniform sampler2D paint : filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2D cloth : filter_linear_mipmap, repeat_enable;
uniform vec3 one : source_color = vec3(0.80, 0.05, 0.03);
uniform vec3 two : source_color = vec3(0.80, 0.80, 0.79);
uniform sampler2D word : filter_linear_mipmap_anisotropic, repeat_disable;     // The name on the back
varying vec2 mat; varying vec3 own; varying float rear;
uniform vec2 feet = vec2(0.0);      // how far each foot has turned about its heel, radians: brake, gas
void vertex() { mat = COLOR.rg; own = VERTEX; rear = NORMAL.z;
	float w = smoothstep(-0.02, 0.04, (VERTEX.y - 0.103) * 0.761 - (VERTEX.z + 0.480) * 0.654) * smoothstep(-0.38, -0.42, VERTEX.z) * smoothstep(0.42, 0.38, VERTEX.y);
	if (w > 0.0) { float a = (VERTEX.x < 0.0 ? feet.x : feet.y) * w; vec2 h = vec2(0.045, -0.555); vec2 d = VERTEX.yz - h; VERTEX.yz = h + vec2(d.x * cos(a) + d.y * sin(a), d.y * cos(a) - d.x * sin(a)); }
}
void fragment() {
	vec3 p = texture(paint, UV).rgb; vec3 r = texture(relief, UV).rgb; vec3 w = texture(cloth, UV * 46.0).rgb;
	float ink = clamp(1.0 - p.r - p.g, 0.0, 1.0) * p.b * p.b; vec3 c = (one * p.r + two * p.g) * 0.62 + vec3(0.70, 0.69, 0.67) * ink;
	c = max(c, vec3(0.012)) * mix(1.0, mix(0.74 + 0.5 * w.b, 0.99, smoothstep(0.0006, 0.002, length(fwidth(UV)))), mat.g);
	vec2 at = vec2(own.x / 0.252 + 0.5, 0.5 - (own.y - 0.585) / 0.0515);
	if (own.z > 0.25 && rear > 0.2) { vec2 q = abs(at - 0.5); float px = 1.5 * fwidth(at.y); float in_ = (1.0 - smoothstep(0.5 - px * 0.3, 0.5, q.x)) * (1.0 - smoothstep(0.5 - px, 0.5, q.y)); c = mix(c, mix(vec3(0.012), vec3(0.74), texture(word, at).r), in_); }
	float ao = r.b; ALBEDO = c * mix(0.6, 1.0, ao); AO = ao; AO_LIGHT_AFFECT = 0.25;
	vec2 n = (r.rg * 2.0 - 1.0) * 1.1 + (w.rg * 2.0 - 1.0) * 0.22 * mat.g; float far = smoothstep(0.0012, 0.006, length(fwidth(UV))); n *= 1.0 - 0.75 * far; NORMAL_MAP = vec3(n * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0;
	// Nomex is a little brighter where it turns away
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); ALBEDO += c * f * 0.5 * mat.g + vec3(0.015) * f * mat.g;
	ALBEDO *= 0.80 / (1.0 + 0.45 * max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b)));     // A white suit in low sun keeps its folds
	ROUGHNESS = mat.r; SPECULAR = mix(0.45, 0.22, mat.g);
}
