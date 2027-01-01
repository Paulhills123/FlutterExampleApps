// Goats, hens, lizards and ground birds. Legs, head and wings move here, so the phone's processor only decides where each one goes.
// UV.x says which part a corner belongs to: 0 body, 1 and 2 legs, 3 head, 4 wing. UV.y is how high its joint is.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
varying vec3 tone;
varying float up;
varying float lit;
vec3 turn(vec3 v, float a, float h) { float c = cos(a), s = sin(a); v.y -= h; return vec3(v.x * c - v.y * s, v.x * s + v.y * c + h, v.z); }
void vertex() { // INSTANCE_CUSTOM: place in the step, how far the legs swing, head down, wings open
	vec4 q = INSTANCE_CUSTOM; float part = floor(UV.x + .5); tone = COLOR.rgb;
	if (part == 1.) VERTEX = turn(VERTEX, sin(q.x) * q.y, UV.y);
	else if (part == 2.) VERTEX = turn(VERTEX, -sin(q.x) * q.y, UV.y);
	else if (part == 3.) VERTEX = turn(VERTEX, -q.z + sin(q.x) * q.y * .12, UV.y);
	else if (part == 4.) { float w = VERTEX.z; VERTEX.z = w * mix(.12, 1., q.w); VERTEX.y += abs(w) * sin(TIME * 26. + q.x) * .9 * q.w; }
	VERTEX.y += abs(sin(q.x)) * q.y * .03;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y; lit = lamps((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz);
}
void fragment() { vec3 c = lin(tone); if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = scr(c); EMISSION = scr(c * (around(up) + LAMP * lit)); }
