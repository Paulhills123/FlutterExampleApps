// The inside of buildings. COLOR.a tells the surface: 0 plain, 1 floor tiles, 2 painted wall, 3 wood, 4 lamp, 5 plain (never takes the instance's colour), 6 ceiling or concrete, 7 books and goods, 8 screen, 9 metal
shader_type spatial;
render_mode ambient_light_disabled;
#include "light.gdshaderinc"
global uniform vec3 sky_low;
uniform sampler2DArray close : filter_linear_mipmap, repeat_enable;
uniform float sunny = 1.; // 0 when shadows are off: then the sun would shine through the roof
uniform float lamps_on = 0.;
varying flat float kind;
varying vec3 tone;
varying vec3 own;
varying vec3 wp;
varying vec3 nw;
void vertex() {
	float a = COLOR.a * 255.; kind = floor(a / 20.); tone = lin(COLOR.rgb); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; own = VERTEX; nw = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
void fragment() {
	vec3 c = tone, e = vec3(0.); float shade = 1., rough = .75; vec2 q = abs(nw.y) > .7 ? wp.xz : vec2(wp.x + wp.z, wp.y); float n = texture(close, vec3(q * .23, 3.)).g * 2.;
	if (kind == 1.) { vec2 t = wp.xz * 2., f = abs(fract(t) - .5); float line = smoothstep(.485, .497, max(f.x, f.y)); c *= mix(.9 + .16 * rnd(floor(t)), .55, line) * mix(1., n, .3); rough = mix(.28, .8, line); }
	else if (kind == 2.) { float low = 1. - smoothstep(1.19, 1.2, UV.y); c = mix(c, vec3(.05, .16, .12), low * .86) * mix(1., n, .25); c *= mix(1., .4, smoothstep(.11, .1, UV.y)); rough = mix(.85, .4, low); shade = mix(.55, 1., smoothstep(0., .7, UV.y)) * mix(.72, 1., smoothstep(3.2, 2.5, UV.y)); }
	else if (kind == 3.) { float g = texture(close, vec3(vec2(own.x + own.z * .3, own.y * 2. + own.z) * vec2(.4, 2.6), 3.)).g * 2.; c = c * mix(.72, 1.12, g * .5); rough = .42; }
	else if (kind == 6.) c *= mix(1., n, .3);
	else if (kind == 7.) { vec2 b = vec2(own.z * 26., floor(own.y * 2.13)); float r = rnd(floor(b) + floor(wp.xz)); c = mix(vec3(.45, .06, .05), vec3(.05, .13, .34), step(.3, r)); c = mix(c, vec3(.55, .42, .12), step(.55, r)); c = mix(c, vec3(.06, .28, .13), step(.72, r)); c = mix(c, vec3(.75, .72, .62), step(.86, r)); c *= .5 + .6 * smoothstep(.5, .35, abs(fract(b.x) - .5)); }
	else if (kind == 8.) { e = mix(vec3(.05, .16, .4), vec3(.5, .62, .8), step(.5, fract(own.y * 13.)) * step(abs(own.z), .18)); c = vec3(.02); rough = .15; }
	else if (kind == 9.) rough = .35;
	else rough = .6;
	// daylight comes through the windows and bounces; tubes give a cool white light from above when it is dark outside
	float up = nw.y * .5 + .5; vec3 sky = mix(amb_down, amb_up, .6) * (1. - night); float face = .86 + .14 * abs(nw.x * .8 + nw.z * .6); shade *= face; vec3 light = sky * mix(.8, .72, up) * vec3(1.06, 1., .92) + vec3(.86, .93, 1.) * lamps_on * mix(.3, .62, up) + vec3(.05);
	if (kind == 4.) e = c * mix(.5, 3.2, lamps_on);
	ALBEDO = scr(c); ROUGHNESS = rough; SPECULAR = .4; EMISSION = scr(c * light * shade + e);
}
void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0., 1.) * ATTENUATION * sunny; DIFFUSE_LIGHT += l * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.), mix(120., 8., ROUGHNESS)) * l * LIGHT_COLOR * (1. - ROUGHNESS) * .5;
}
