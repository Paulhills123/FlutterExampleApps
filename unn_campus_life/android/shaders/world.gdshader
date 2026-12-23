// Buildings, walls, kerbs and street furniture. All wall pictures sit in one stack, so a whole map square is one draw.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
uniform sampler2DArray walls : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray close : filter_linear_mipmap, repeat_enable;
varying flat float layer;
varying vec3 tone;
varying vec3 wp;
varying float lit;
void vertex() {
	layer = floor(COLOR.a * 255. + .5); tone = lin(COLOR.rgb); wp = VERTEX; lit = lamps(wp);
}
void fragment() {
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
	vec4 t = texture(walls, vec3(UV, layer));
	vec2 q = abs(n.y) > .7 ? wp.xz : vec2(wp.x + wp.z, wp.y);
	float near_tone = texture(close, vec3(q * .19, 3.)).g * 2.;
	vec3 c = lin(t.rgb) * tone * mix(1., near_tone, .8);
	float glass = clamp((1. - t.a) * 2.1, 0., 1.);
	vec3 e = c * (around(n.y) + LAMP * lit);
	if (glass > .5) {
		// window glass mirrors the sky by day; some rooms have the light on at night
		vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz; float f = 1. - abs(dot(n, v)); vec3 r = reflect(-v, n);
		e += (r.y > .02 ? amb_up : amb_down * .5) * (.1 + .75 * f * f * f) * (1. - night);
		vec2 id = floor(UV); float on = step(.58, fract(sin(dot(id, vec2(12.99, 78.23))) * 43758.55));
		e += vec3(1., .7, .33) * on * step(.9, night) * (.35 + c.g);
	}
	if (layer > 14.5) e += vec3(1., .82, .55) * night * 1.6;
	ALBEDO = scr(c); EMISSION = scr(e);
}
