// Light that is worked out beforehand (tools/marks.py): how much sun and sky reach the land, trees and walls counted in.
uniform vec4 window = vec4(-215.0, -80.0, 290.0, 285.0);     // The part of the land these pictures show: west, south, width, height
uniform vec3 bounce = vec3(0.0);     // Light that walls in the sun throw into a shaded street
uniform sampler2D baked : filter_linear_mipmap, repeat_disable;
vec2 baked_at(vec3 w) { vec2 u = vec2(w.x - window.x, -w.z - window.y) / window.zw; vec2 e = smoothstep(vec2(0.0), vec2(0.01), u) * smoothstep(vec2(1.0), vec2(0.99), u); return mix(vec2(1.0), texture(baked, u).rg, e.x * e.y); }
