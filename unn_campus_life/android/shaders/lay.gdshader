// Roads, paths, courts and painted lines, laid a few centimetres above the ground.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
uniform sampler2DArray close : filter_linear_mipmap, repeat_enable;
varying flat float kind;
varying vec3 tone;
varying vec3 wp;
varying float lit;
void vertex() {
	kind = floor(COLOR.a * 255. + .5); tone = lin(COLOR.rgb); wp = VERTEX; lit = lamps(wp);
	// drawn very slightly nearer than it is, so it never flickers against the ground
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.); v.xyz *= 1. - .0012 - kind * .0002; POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float l = kind < 1.5 ? 0. : kind < 2.5 ? 1. : kind < 3.5 ? 2. : 3.;
	vec3 d = texture(close, vec3(wp.xz * (kind < 1.5 ? .42 : .24), l)).rgb * 2.; float broad = texture(close, vec3(wp.zx * .037, 1.)).g * 2.;
	vec3 c = tone * d * mix(1., broad, kind > 4.5 ? .25 : .6);
	if (kind > 4.5 && kind < 5.5) c = tone * mix(1., broad * d.g, .45);
	if (l == 1.) c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .8);
	if (l == 2.) c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .62) * vec3(.72, .68, .72);
	ALBEDO = scr(c); EMISSION = scr(c * (around(1.) + LAMP * lit));
}
