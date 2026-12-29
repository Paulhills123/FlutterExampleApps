// Light you can see: halos round lamps, cones of light in rain and dust, pools of light on the ground. All of them are one draw.
// INSTANCE_CUSTOM: kind (0 halo, 1 cone under a lamp, 2 flat pool), size, strength, 1 = lights up with the night
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float night;
global uniform vec3 wet;
uniform float haze = 0.;
varying flat float kind;
varying vec3 tone;
void vertex() {
	vec4 q = INSTANCE_CUSTOM; kind = q.x; float far = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD), k = q.z * mix(1., smoothstep(.2, .9, night), q.w); vec3 o = MODEL_MATRIX[3].xyz, x = INV_VIEW_MATRIX[0].xyz, y = INV_VIEW_MATRIX[1].xyz;
	if (kind < .5) { float r = q.y * (1. + .6 * wet.y + haze) * (1. + far * .006); VERTEX = o + (x * VERTEX.x + y * VERTEX.z) * r + normalize(CAMERA_POSITION_WORLD - o) * .35; }
	else if (kind < 1.5) { vec3 s = normalize(cross(vec3(0., 1., 0.), CAMERA_POSITION_WORLD - o)); float d = VERTEX.z * .5 + .5; VERTEX = o + s * VERTEX.x * mix(q.y * .5, .12, d) - vec3(0., (1. - d) * (7.), 0.); k *= .05 + .5 * wet.y + .8 * haze; k *= smoothstep(2., 9., far); }
	else VERTEX = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	tone = COLOR.rgb * k * smoothstep(260., 150., far); if (k < .002) VERTEX = vec3(0., -9999., 0.);
	vec4 p = VIEW_MATRIX * vec4(VERTEX, 1.); if (kind > 1.5) p.xyz *= 1. - .006; POSITION = PROJECTION_MATRIX * p;
}
void fragment() {
	vec2 e = UV * 2. - 1.; float l = length(e), a;
	if (kind < .5) a = pow(max(0., 1. - l), 3.) * .8 + smoothstep(.16, .0, l) * 1.2;
	else if (kind < 1.5) a = pow(max(0., 1. - abs(e.x)), 1.6) * smoothstep(0., .3, UV.y) * mix(.25, 1., UV.y);
	else a = pow(max(0., 1. - l), 1.6);
	ALBEDO = tone * a; ALPHA = 1.;
}
