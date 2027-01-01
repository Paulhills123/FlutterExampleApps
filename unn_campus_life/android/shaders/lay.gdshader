// Roads, paths, courts and painted lines, laid a few centimetres above the ground.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
#include "light.gdshaderinc"
global uniform vec3 wet;
global uniform float clock;
global uniform vec3 sky_low;
global uniform vec3 sky_high;
uniform sampler2DArray close : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror : filter_linear, repeat_disable; // the scene upside down, drawn small while the road is wet
uniform float mirrored = 0.;
varying flat float kind;
varying vec3 tone;
varying vec3 wp;
varying float lit;
void vertex() {
	kind = floor(COLOR.a * 255. + .5); tone = lin(COLOR.rgb); wp = VERTEX; lit = lamps(wp);
	// drawn very slightly nearer than it is, so it never flickers against the ground
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.); v.xyz *= 1. - .0012 - kind * .0002; POSITION = PROJECTION_MATRIX * v;
}
float grain(vec2 p, float l) { return texture(close, vec3(p, l)).g; }
void fragment() {
	float l = kind < 1.5 ? 0. : kind < 2.5 ? 1. : kind < 3.5 ? 2. : 3., far = -VERTEX.z; vec2 g = wp.xz * (kind < 1.5 ? .42 : .24);
	vec3 d = texture(close, vec3(g, l)).rgb * 2.; float broad = texture(close, vec3(wp.zx * .037, 1.)).g * 2.;
	vec3 c = tone * d * mix(1., broad, kind > 4.5 ? .25 : .6); float rough = kind < 1.5 ? .72 : kind > 3.5 && kind < 5.5 ? .66 : .95; vec3 n = vec3(0., 1., 0.);
	if (kind > 4.5 && kind < 5.5) c = tone * mix(1., broad * d.g, .45);
	if (l == 1.) c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .7);
	if (l == 2.) c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .85) * vec3(.78, .78, .72);
	if (rich > .5 && far < 32.) { // small stones and dents catch the sun
		float e = .012, h = d.g * .5; n = normalize(vec3((h - grain(g + vec2(e, 0.), l)), .55 + far * .05, (h - grain(g + vec2(0., e), l))));
	}
	if (kind < 1.5) { // tar: old patches, thin cracks, oil in the middle of a lane
		float w = texture(close, vec3(wp.xz * .011, 3.)).g; c *= mix(1., .78, smoothstep(.56, .575, w)); rough -= .1 * smoothstep(.56, .575, w);
		float k = abs(texture(close, vec3(wp.xz * .06, 1.)).g - .5) + abs(w - .47) * .5; if (far < 40.) c *= mix(.62, 1., smoothstep(.0, .012, k));
	}
	vec3 e = vec3(0.);
	if (wet.x > .01) { // wet roads go dark and mirror the sky, the cars and the lamps, most where water stands, with rings while it rains
		float hard = l == 2. ? 0. : l == 1. ? .35 : 1., pool = smoothstep(.93, 1.14, broad + d.g * .12) * wet.x * hard, look = 1. - clamp(dot(normalize(VIEW), NORMAL * sign(dot(NORMAL, VIEW))), 0., 1.), ring = 0.;
		if (wet.y > .01 && l != 2. && far < 14.) { vec2 q = wp.xz * 3.2, i = floor(q); vec2 h = fract(sin(vec2(dot(i, vec2(12.99, 78.23)), dot(i, vec2(39.35, 11.13)))) * 43758.5); float t = fract(clock * 1.7 + h.x * 7.), r = length(fract(q) - .3 - h * .4); ring = smoothstep(.05, .0, abs(r - t * .28)) * (1. - t) * wet.y * smoothstep(14., 7., far); }
		c *= mix(1., mix(.6, .38, pool), wet.x * (.4 + .6 * hard)); float f = look * look * look; f = (.04 + .96 * f * look) * (wet.x * .34 * hard + pool * .66);
		n = normalize(mix(n, vec3(0., 1., 0.), pool)); rough = mix(rough, mix(.34, .1, pool), wet.x * hard);
		vec3 s = mix(lin(sky_low), lin(sky_high), .35);
		if (mirrored > .5 && hard > .5) { vec2 u = vec2(SCREEN_UV.x, 1. - SCREEN_UV.y) + (d.rg - 1.) * mix(.035, .006, pool) + ring * .02; vec4 m = texture(mirror, u); s = mix(s, lin(m.rgb), m.a); f = min(1., f * 1.5 + .05 * pool); }
		e = s * f + s * ring * .3;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	ROUGHNESS = rough; SPECULAR = rich > .5 ? .45 : 0.; float b = beams(wp);
	ALBEDO = scr(c); EMISSION = scr(c * (around(1.) + LAMP * lit * (1. + wet.x) + WHITE_LAMP * b * 1.6) + e);
}
