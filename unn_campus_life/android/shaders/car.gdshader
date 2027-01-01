// Vehicle paint under a clear coat: the colour picture plus the paint colour where the second picture is red. green = roughness, blue = metal.
// The coat mirrors the sky, a dark line of trees and the earth, and the sun as a sharp spark. Crashes push the shape in at up to four places.
shader_type spatial;
render_mode cull_disabled;
#include "light.gdshaderinc"
global uniform vec3 wet;
global uniform vec3 sky_high;
global uniform vec3 sky_low;
global uniform vec3 sky_glow;
global uniform vec3 sky_sun;
uniform sampler2D look : source_color, filter_linear_mipmap;
uniform sampler2D kind : filter_linear_mipmap;
uniform vec3 paint : source_color = vec3(1.);
uniform float headlights = 0.;
uniform float braking = 0.;
uniform float hazard = 0.;
uniform vec4 dent0 = vec4(0.); // place, and depth in w
uniform vec4 dent1 = vec4(0.);
uniform vec4 dent2 = vec4(0.);
uniform vec4 dent3 = vec4(0.);
varying float lit;
varying float hurt;
varying vec3 at;
varying vec3 wp;
vec4 dent(vec3 v, vec4 d) { // the shift, and how badly it is hurt
	if (d.w <= 0.) return vec4(0.);
	float r = length((v - d.xyz) * vec3(1., .75, 1.)), k = smoothstep(.95, 0., r); if (k <= 0.) return vec4(0.);
	vec3 in_ = -normalize(vec3(d.x, d.y - .55, d.z)), w = sin(v.zxy * 17. + v.yzx * 11.);
	return vec4(in_ * k * d.w + w * k * d.w * .16, k * d.w * 3.);
}
void vertex() {
	at = VERTEX; vec3 v = VERTEX; vec4 m = dent(v, dent0) + dent(v, dent1) + dent(v, dent2) + dent(v, dent3); VERTEX += m.xyz; hurt = m.w;
	if (hurt > .02) NORMAL = normalize(NORMAL + sin(v.yzx * 15. + v.zxy * 9.) * min(.5, hurt * .4));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; lit = lamps(wp);
}
void fragment() {
	vec3 k = texture(kind, UV).rgb, own = texture(look, UV).rgb, v = (INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz, n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
	bool back = !FRONT_FACING; if (back) { n = -n; k = vec3(0., .9, 0.); own = vec3(.13); } // the lining inside
	float nv = clamp(dot(n, v), 0., 1.); vec3 c = lin(own) + lin(paint) * k.r * mix(.72, 1.12, nv); // the colour deepens towards the edges
	float bare = 0.; if (hurt > .12) { bare = step(.62, fract(sin(dot(floor(at.xyz * vec3(26., 60., 26.)), vec3(12.99, 78.23, 37.7))) * 43758.5) * .5 + min(.6, hurt * .5)) * k.r; c = mix(c * mix(1., .6, min(1., hurt)), vec3(.2, .19, .18), bare); }
	if (dent0.w > .12 && k.r < .1 && k.g < .2 && dot(c, vec3(1.)) < .25) { // cracked glass: lines running out from the blow, and rings between them
		vec3 q = at - dent0.xyz; float a = atan(q.y, q.x + q.z), r = length(q), w = fwidth(a * 2.4) + .03; float l = smoothstep(w, 0., abs(fract(a * 2.4 + sin(r * 9.) * .16) - .5)) + smoothstep(.09, 0., abs(fract(r * 4.5 + sin(a * 7.) * .16) - .5)) * .7; c = mix(c, vec3(.5, .55, .56), min(1., l) * smoothstep(2.2, .6, r)); }
	float coat = max(k.r, step(k.g, .2)) * (1. - k.b * .5) * (1. - bare); vec3 r = reflect(-v, n);
	float line = .1 + .05 * sin(atan(r.z, r.x) * 9.) + .03 * sin(atan(r.z, r.x) * 23.); vec3 low = lin(sky_low), up = lin(sky_high), s = mix(low, up, pow(clamp(r.y, 0., 1.), .6));
	s = mix(low * vec3(.2, .24, .13), s, smoothstep(line - .03, line + .05, r.y)); s = mix(low * vec3(.3, .22, .16), s, smoothstep(-.12, .02, r.y));
	float f = .05 + .95 * pow(1. - nv, 5.); vec3 e = s * f * coat * (rich > .5 ? .95 : .7) + sky_glow * pow(max(dot(r, sky_sun), 0.), 900.) * 5. * coat + LAMP * lit * coat * smoothstep(.2, .95, r.y) * .35;
	float lamp = step(k.g, .2) * step(k.b, .3) * step(.05, c.r) * (1. - step(.1, k.r)), red = step(c.g * 2.5, c.r), ok = 1. - step(.5, hurt);
	e += c * lamp * ok * (mix(headlights * 9., headlights * 2.2 + braking * 7., red)) + vec3(1., .42, .03) * lamp * hazard * 3.;
	ALBEDO = scr(c); ROUGHNESS = mix(max(k.g, .06), .7, bare); METALLIC = k.b; SPECULAR = .5; if (wet.x > .3) ROUGHNESS *= .7;
	EMISSION = scr(c * (LAMP * lit * .8 + WHITE_LAMP * beams(wp) * (1. - step(.01, headlights) * .0)) + e);
}
