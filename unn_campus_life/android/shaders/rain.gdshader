// Rain: thin streaks in a box that travels with the camera. Each drop keeps its own place in the world, so running through it looks right.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never, fog_disabled;
global uniform vec3 eye;
global uniform vec3 wet; // how wet the ground is, how hard it rains, wind
global uniform vec3 amb_up;
varying float see;
void vertex() {
	vec4 q = INSTANCE_CUSTOM; vec3 size = vec3(22., 13., 22.); float fast = 8.5 + q.w * 2.5; vec3 fall = vec3((wet.z - 1.) * 1.6, -fast, (wet.z - 1.) * .7);
	vec3 p = q.xyz * size + fall * TIME, o = eye + vec3(0., 1., 0.); p = mod(p - o + size * .5, size) - size * .5;
	vec3 along = normalize(fall), to = normalize(p + o - eye), side = normalize(cross(along, to)); float far = length(p.xz);
	VERTEX = o + p + side * VERTEX.x * (.0045 + far * .0009) - along * VERTEX.y * (.32 + .3 * wet.y);
	see = smoothstep(.7, 2., far) * smoothstep(11., 8., far) * (.3 + .3 * wet.y); MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment() { ALBEDO = min(vec3(1.), amb_up * 1.5 + .06); ALPHA = see * (1. - abs(UV.x - .5) * 2.) * smoothstep(0., .25, UV.y) * smoothstep(1., .6, UV.y) * 1.6; }
