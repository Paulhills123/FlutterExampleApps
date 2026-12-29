// The ground: the satellite picture gives the colour, close-up earth and grass pictures give the detail.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
global uniform vec3 wet;
uniform sampler2D photo : source_color, filter_linear_mipmap;
uniform sampler2DArray close : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying float lit;
varying float up;
void vertex() { wp = VERTEX; lit = lamps(wp); up = NORMAL.y; }
void fragment() {
	vec3 c = texture(photo, UV).rgb; float green = smoothstep(-.05, .12, (c.g - c.r * .72) / (c.g + .02) - .08);
	vec3 a = texture(close, vec3(wp.xz * .23, 1.)).rgb, b = texture(close, vec3(wp.xz * .31, 2.)).rgb; float broad = texture(close, vec3(wp.zx * .021, 1.)).g * 2.;
	float w = clamp(green + (a.g - .5) * 1.6, 0., 1.);
	c = lin(c); c = mix(c, c * vec3(.88, 1.02, .82), w * .8) * mix(vec3(1.), mix(a, b, w) * 2., 1. - .8 * smoothstep(12., 70., length(VERTEX))) * mix(1., broad, .55);
	c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .84); c = mix(c, c * vec3(.78, .98, .66), w * .7);
	c *= 1. - .36 * wet.x;
	ALBEDO = scr(c); EMISSION = scr(c * (around(up) + LAMP * lit + WHITE_LAMP * beams(wp) * 1.3));
}
