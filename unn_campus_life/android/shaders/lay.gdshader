// Roads, paths, courts and painted lines, laid a few centimetres above the ground.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
global uniform vec3 wet;
global uniform float clock;
global uniform vec3 sky_low;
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
	vec3 e = vec3(0.);
	if (wet.x > .01) { // wet roads go dark and mirror the sky, most where water stands, with rings while it rains
		float pool = smoothstep(.98, 1.16, broad + d.g * .12) * wet.x * (l == 2. ? 0. : 1.), look = 1. - clamp(dot(normalize(VIEW), NORMAL * sign(dot(NORMAL, VIEW))), 0., 1.), ring = 0.;
		if (wet.y > .01 && l != 2. && -VERTEX.z < 14.) { vec2 q = wp.xz * 3.2, i = floor(q); vec2 h = fract(sin(vec2(dot(i, vec2(12.99, 78.23)), dot(i, vec2(39.35, 11.13)))) * 43758.5); float t = fract(clock * 1.7 + h.x * 7.), r = length(fract(q) - .3 - h * .4); ring = smoothstep(.05, .0, abs(r - t * .28)) * (1. - t) * wet.y * smoothstep(14., 7., -VERTEX.z); }
		c *= mix(1., mix(.62, .42, pool), wet.x); vec3 s = lin(sky_low); e = s * (wet.x * .08 + pool * .42) * (.05 + look * look * look * look) + s * ring * .3;
	}
	ALBEDO = scr(c); EMISSION = scr(c * (around(1.) + LAMP * lit * (1. + wet.x)) + e);
}
