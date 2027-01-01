// The soft dark patch under furniture: it is what makes a table stand on the floor instead of floating
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
varying vec2 at;
void vertex() { at = VERTEX.xz; }
void fragment() { vec2 d = abs(at); ALBEDO = vec3(0.); ALPHA = .5 * (1. - smoothstep(.35, 1., d.x)) * (1. - smoothstep(.35, 1., d.y)); }
