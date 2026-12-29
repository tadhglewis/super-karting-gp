// Light that is worked out beforehand (tools/marks.py): how much sun and sky reach the land, trees and walls counted in.
#include "res://shaders/day.gdshaderinc"
uniform vec4 window = vec4(-215.0, -80.0, 290.0, 285.0);     // The part of the land these pictures show: west, south, width, height
uniform vec3 bounce = vec3(0.0);     // Light that walls in the sun throw into a shaded street
uniform sampler2D baked : filter_linear_mipmap, repeat_disable;
vec2 baked_at(vec3 w) {
	vec2 u = vec2(w.x - window.x, -w.z - window.y) / window.zw; vec2 e = smoothstep(vec2(0.0), vec2(0.01), u) * smoothstep(vec2(1.0), vec2(0.99), u); vec2 b = mix(vec2(1.0), texture(baked, u).rg, e.x * e.y);
	if (sky_day.x < 0.999) b.r = mix(smoothstep(0.12, 0.70, b.g) * lamps_at(w), b.r, sky_day.x);      // The sun stands elsewhere: under the trees it is dark, and the live shadows do the rest
	return b; }
