// People of the campus. Hundreds share one shape: the turns of every bone, for every movement, are a picture that this shader reads.
// Per person: INSTANCE_CUSTOM = first pose row, second pose row, how much of the second, brightness. COLOR = shirt.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
uniform sampler2D pic : source_color, filter_linear_mipmap;
uniform sampler2D turns : filter_nearest, repeat_disable;
uniform bool fine = true; // false: far away, whole poses only
varying flat vec3 shirt;
varying flat float bright;
varying flat float bag; // 1: this part is the school bag
varying float lit;
varying float up;
varying vec3 wp;
vec4 row(int b, int k, float r) {
	int i = int(r); vec4 a = texelFetch(turns, ivec2(b * 3 + k, i), 0);
	return fine ? mix(a, texelFetch(turns, ivec2(b * 3 + k, i + 1), 0), fract(r)) : a;
}
vec4 pose(int b, int k, vec4 c) { vec4 a = row(b, k, c.x); return fine && c.z > .004 ? mix(a, row(b, k, c.y), c.z) : a; }
void vertex() {
	int two = int(UV2.x + .5), b0 = two % 32, b1 = two / 32; vec4 c = INSTANCE_CUSTOM; if (!fine && c.z > .5) c.x = c.y;
	vec4 x = pose(b0, 0, c), y = pose(b0, 1, c), z = pose(b0, 2, c);
	if (UV2.y < .98) { x = mix(pose(b1, 0, c), x, UV2.y); y = mix(pose(b1, 1, c), y, UV2.y); z = mix(pose(b1, 2, c), z, UV2.y); }
	vec4 v = vec4(VERTEX, 1.), n = vec4(NORMAL, 0.); VERTEX = vec3(dot(x, v), dot(y, v), dot(z, v)); NORMAL = normalize(vec3(dot(x, n), dot(y, n), dot(z, n)));
	bag = step(2., UV.x); if (bag > .5 && COLOR.a < .5) VERTEX = vec3(0.); // without a bag
	shirt = lin(COLOR.rgb); bright = c.w; up = normalize(mat3(MODEL_MATRIX) * NORMAL).y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; lit = lamps(wp);
}
void fragment() {
	vec4 t = texture(pic, UV); if (bag < .5 && t.a < .24) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = lin(t.rgb) * mix(vec3(bright), shirt, smoothstep(.6, .9, t.a));
	if (bag > .5) { float k = fract(dot(shirt, vec3(37., 91., 53.))); c = k < .35 ? vec3(.02, .022, .03) : k < .6 ? vec3(.02, .05, .16) : k < .8 ? vec3(.17, .025, .03) : vec3(.05, .09, .06); vec2 q = UV - 3.; c *= .8 + .5 * smoothstep(.02, .0, abs(fract(q.y * 2.) - .5) - .02); }
	ALBEDO = scr(c); EMISSION = scr(c * (around(up) * 1.25 + LAMP * lit + WHITE_LAMP * beams(wp)));
}
