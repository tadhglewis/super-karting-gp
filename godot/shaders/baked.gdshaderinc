// Light that is worked out beforehand (tools/marks.py): how much sun and sky reach the land, trees and walls counted in.
uniform sampler2D baked : filter_linear_mipmap, repeat_disable;
vec2 baked_at(vec3 w) { vec2 u = vec2((w.x + 215.0) / 290.0, (80.0 - w.z) / 285.0); vec2 e = smoothstep(vec2(0.0), vec2(0.01), u) * smoothstep(vec2(1.0), vec2(0.99), u); return mix(vec2(1.0), texture(baked, u).rg, e.x * e.y); }
