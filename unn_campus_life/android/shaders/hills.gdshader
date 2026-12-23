shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
void fragment() { ALBEDO = mix(low, high, UV.x); }
