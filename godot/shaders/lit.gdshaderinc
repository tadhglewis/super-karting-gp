// Sunlight with the shadows of tools/marks.py on top of the live ones. Needs a varying float sun.
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0); vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0.0, 1.0); float nv = clamp(dot(NORMAL, VIEW), 0.05, 1.0); float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS; float a2 = a * a; float q = nh * nh * (a2 - 1.0) + 1.0; float D = a2 / (PI * q * q); float k = a * 0.5; float G = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k)); float F = 0.04 + max(0.96 - ROUGHNESS, 0.0) * pow(1.0 - lh, 5.0);
	vec3 l = LIGHT_COLOR * ATTENUATION * sun * nl; DIFFUSE_LIGHT += l / PI; SPECULAR_LIGHT += l * D * G * F * SPECULAR_AMOUNT;
}
