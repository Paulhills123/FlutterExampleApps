// The soft dark patch under cars and people, where the sky's light does not reach. COLOR.a = strength, INSTANCE_CUSTOM.x = 1 for a car
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying flat float box;
varying flat float k;
void vertex() { box = INSTANCE_CUSTOM.x; k = COLOR.a; vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.); k *= smoothstep(70., 45., -p.z); p.xyz *= 1. - .004; POSITION = PROJECTION_MATRIX * p; }
void fragment() { vec2 e = abs(UV * 2. - 1.); float a = box > .5 ? smoothstep(1., .62, e.x) * smoothstep(1., .5, e.y) : pow(max(0., 1. - length(e)), 1.3); ALBEDO = vec3(.012, .01, .014); ALPHA = a * k; }
