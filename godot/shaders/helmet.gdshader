shader_type spatial;
// COLOR.r: 0 painted shell, 0.33 visor, 0.66 rubber, 1 bright plastic
uniform sampler2D paint : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 one : source_color = vec3(0.80, 0.05, 0.03);
uniform vec3 two : source_color = vec3(0.92, 0.92, 0.90);
uniform vec3 tint : source_color = vec3(1.0, 0.55, 0.12);   // Of the mirror on the visor
uniform int design = 0;
uniform vec4 metal : source_color = vec4(0.0);      // A helmet you win: its colour, and how much of the paint it covers
varying flat int kind;
void vertex() { kind = int(COLOR.r * 3.0 + 0.5); }
void fragment() {
	vec3 n = texture(noise, UV * vec2(5.0, 3.0)).rgb;
	if (kind == 0) {
		vec3 p = texture(paint, vec2(UV.x, (clamp(UV.y, 0.004, 0.996) + float(design)) * 0.25)).rgb; float ink = clamp(1.0 - p.r - p.g, 0.0, 1.0) * p.b * p.b;
		ALBEDO = ((one * p.r + two * p.g) * 0.78 + vec3(ink * 0.76)) * 0.78; ROUGHNESS = 0.13 + 0.10 * n.g; SPECULAR = 0.6;
		float bare = metal.a * clamp(p.r + p.g * 0.35, 0.0, 1.0); vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		// Polished metal shows the world: dark ground, a line of trees, bright sky
		float sky = smoothstep(-0.06, 0.02, r.y - 0.10 - 0.05 * sin(r.x * 9.0) * sin(r.z * 7.0)); float ground = smoothstep(0.02, -0.55, r.y); vec3 seen = metal.rgb * mix(0.07 + 0.30 * ground, 0.55 + 0.45 * smoothstep(0.0, 0.8, r.y), sky);
		ALBEDO = mix(ALBEDO, seen, bare); METALLIC = bare * 0.85; ROUGHNESS = mix(ROUGHNESS, 0.10 + 0.08 * n.g, bare);
	} else if (kind == 1) {
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); float strip = smoothstep(0.715, 0.720, UV.y);
		ALBEDO = mix(mix(tint * 0.75, vec3(0.85), f * 0.6), vec3(0.01), strip); METALLIC = 1.0 - strip; ROUGHNESS = mix(0.05 + 0.10 * smoothstep(0.55, 0.9, n.r), 0.35, strip); SPECULAR = 0.8;
	} else if (kind == 2) { ALBEDO = vec3(0.018); ROUGHNESS = 0.62; SPECULAR = 0.4; }
	else { ALBEDO = vec3(0.70, 0.72, 0.02); ROUGHNESS = 0.4; }
}
