shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 one; varying float pole; varying float r;
void vertex() {
	one = INSTANCE_CUSTOM.rgb; pole = UV2.y; r = INSTANCE_CUSTOM.w; float w = UV2.x; float t = TIME * 5.5 + r * 30.0;
	float gust = 0.6 + 0.4 * sin(TIME * 0.7 + r * 12.0); float a = sin(t - w * 9.0 + UV.y * 3.0) * 0.16 * gust + sin(t * 1.9 - w * 17.0 - UV.y * 5.0) * 0.05;
	VERTEX.z += a * w * 1.6; VERTEX.x -= w * w * 0.10 * gust; NORMAL = normalize(vec3(-cos(t - w * 9.0 + UV.y * 3.0) * 0.9 * gust * smoothstep(0.0, 0.3, w) * (1.0 - pole), 0.0, 1.0) * (1.0 - pole) + NORMAL * pole);
}
void fragment() {
	vec3 light_c = dot(one, vec3(0.33)) < 0.06 ? vec3(0.75, 0.52, 0.03) : vec3(0.70); float s = UV.y * 6.0 + UV.x * 1.1; float band = smoothstep(0.02, 0.0, abs(fract(s * 0.5) - 0.5) - 0.06) + step(UV.y, 0.10) + step(0.93, UV.y);
	ALBEDO = mix(mix(one, light_c, clamp(band, 0.0, 1.0)), vec3(0.30), pole); ROUGHNESS = mix(0.75, 0.4, pole); METALLIC = 0.0; BACKLIGHT = ALBEDO * 0.55 * (1.0 - pole); if (!FRONT_FACING) NORMAL = -NORMAL;
}
