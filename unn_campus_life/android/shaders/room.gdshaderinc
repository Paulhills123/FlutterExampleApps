// The inside of buildings. COLOR.a tells the surface: 0 cloth, 1 floor (UV.x: which one), 2 painted wall, 3 wood, 4 lamp, 5 plain, 6 ceiling or concrete, 7 books and goods, 8 screen, 9 metal, 10 a picture (art/kit.png), 11 glass or water
// art/room.png: squares 0 plaster, 1 terrazzo, 2 concrete, 3 tiles, 4 light wood, 5 dark wood, 6 linen, 7 carpet; the next 8 are their bumps (red, green) and roughness (blue)
render_mode ambient_light_disabled;
#include "light.gdshaderinc"
global uniform vec3 sky_low;
uniform sampler2DArray surf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kit : source_color, filter_linear_mipmap;
uniform float sunny = 1.; // 0 when shadows are off: then the sun would shine through the roof
uniform float lamps_on = 0.;
uniform float fine = 1.; // 0 leaves the bumps out, for the lower picture levels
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
	vec3 c = tone, e = vec3(0.), N = normalize(nw); float shade = 1., rough = .6, layer = -1., bump = 1., gloss = 0.; vec2 at;
	bool level = abs(N.y) > .7; vec2 q = level ? wp.xz : vec2(abs(N.x) > .7 ? wp.z : wp.x, -wp.y);
	if (kind == 1.) { layer = floor(UV.x + .5); at = q * (layer == 3. ? .42 : layer == 4. ? .4 : .5); gloss = layer == 7. || layer == 2. ? .08 : layer == 3. ? .4 : .5; }
	else if (kind == 2.) { float low = 1. - smoothstep(1.19, 1.2, UV.y); layer = 0.; at = q * .5; c = mix(c, vec3(.05, .16, .12), low * .86); c *= mix(1., .4, smoothstep(.11, .1, UV.y)); gloss = low * .12; shade = mix(.55, 1., smoothstep(0., .7, UV.y)) * mix(.72, 1., smoothstep(3.2, 2.5, UV.y)); }
	else if (kind == 3.) { layer = c.r > .2 ? 4. : 5.; at = abs(own.y - .74) < .06 || level ? own.xz * vec2(.9, .9) : vec2(own.y, own.x + own.z) * .7; c = mix(vec3(dot(c, vec3(.4, .5, .1))), c, .72) * 1.1; gloss = .14; }
	else if (kind == 0.) { layer = 6.; at = (level ? own.xz : vec2(own.x + own.z, own.y)) * 1.7; }
	else if (kind == 6.) { layer = level && N.y < 0. ? 0. : 2.; at = q * .5; }
	else if (kind == 7.) { vec2 b = vec2(own.z * 26., floor(own.y * 2.13)); float r = rnd(floor(b) + floor(wp.xz)); c = mix(vec3(.45, .06, .05), vec3(.05, .13, .34), step(.3, r)); c = mix(c, vec3(.55, .42, .12), step(.55, r)); c = mix(c, vec3(.06, .28, .13), step(.72, r)); c = mix(c, vec3(.75, .72, .62), step(.86, r)); c *= .5 + .6 * smoothstep(.5, .35, abs(fract(b.x) - .5)); }
	else if (kind == 8.) { e = mix(vec3(.05, .16, .4), vec3(.5, .62, .8), step(.5, fract(own.y * 13.)) * step(abs(own.z), .18)); c = vec3(.02); rough = .15; }
	else if (kind == 9.) { rough = .32; gloss = .3; }
	else if (kind == 10.) { vec4 t = texture(kit, UV); c *= t.rgb;
#ifdef CUT
		ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = .4;
#endif
	}
	else if (kind == 11.) { rough = .06; gloss = .9; c *= .7; }
	if (layer >= 0.) {
		vec3 t = texture(surf, vec3(at, layer)).rgb * 2.; c *= layer == 0. ? mix(vec3(1.), t, .6) : t;
		if (fine > .5) { vec3 m = texture(surf, vec3(at, layer + 8.)).rgb; rough = m.b; vec2 d = (m.rg - .5) * 1.2 * bump; vec3 T = level ? vec3(1., 0., 0.) : abs(N.x) > .7 ? vec3(0., 0., 1.) : vec3(1., 0., 0.), B = level ? vec3(0., 0., 1.) : vec3(0., -1., 0.); N = normalize(N + T * d.x + B * d.y); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.)).xyz); gloss *= 1.3 - m.b; }
	}
	// daylight comes through the windows and bounces; tubes give a cool white light from above when it is dark outside
	float up = N.y * .5 + .5; vec3 sky = mix(amb_down, amb_up, .6) * (1. - night); float face = .86 + .14 * abs(N.x * .8 + N.z * .6); shade *= face; vec3 light = sky * mix(.8, .72, up) * vec3(1.06, 1., .92) + vec3(.86, .93, 1.) * lamps_on * mix(.3, .62, up) + vec3(.05);
	if (kind == 4.) e = c * mix(.5, 3.2, lamps_on);
	// what a polished surface mirrors: bright towards the ceiling and its tubes, stronger at a flat angle
	vec3 see = normalize(wp - CAMERA_POSITION_WORLD), back = reflect(see, N); float fres = .1 + .9 * pow(1. - clamp(-dot(see, N), 0., 1.), 4.); vec3 room = light * (.35 + .45 * smoothstep(-.2, .9, back.y)); vec2 tube = abs(fract((wp.xz + back.xz / max(back.y, .15) * 2.6) / vec2(3.6, 4.)) - .5); room += vec3(.9, .96, 1.) * step(.2, back.y) * smoothstep(.22, .1, tube.x) * smoothstep(.1, .02, tube.y) * mix(.35, 1.6, lamps_on);
	ALBEDO = scr(c); ROUGHNESS = rough; SPECULAR = .4; EMISSION = scr(mix(c * light * shade, room, gloss * fres) + e);
}
void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0., 1.) * ATTENUATION * sunny; DIFFUSE_LIGHT += l * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.), mix(120., 8., ROUGHNESS)) * l * LIGHT_COLOR * (1. - ROUGHNESS) * .5;
}
