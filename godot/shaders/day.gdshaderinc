#ifndef DAY
#define DAY
// The weather and the hour, the same for everything (game/air.gd sets them).
global uniform vec4 sky_wet;        // Water on the racing line and beside it, 0 to 1, how hard it rains, and how damp everything else is
global uniform vec4 sky_day;        // 1 while the sun stands where the baked shadows have it; 1 at night; how much of the sky is cloud; spare
global uniform float rain_clock;  // Seconds of rain. It stands still when the race does
global uniform vec3 daylight;   // For what has no lighting of its own: how bright and which colour the light is, next to the afternoon
global uniform sampler2D flood : filter_linear, repeat_disable;     // At night: how much of the floodlights reaches the land
global uniform vec4 flood_box;  // West, south, width, height
float lamps_at(vec3 w) { return sky_day.y < 0.5 ? 1.0 : texture(flood, (vec2(w.x, -w.z) - flood_box.xy) / flood_box.zw).r; }
#endif
