render_mode cull_disabled, ambient_light_disabled;
#include "light.gdshaderinc"
global uniform vec3 wet;
uniform sampler2DArray walls : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray close : filter_linear_mipmap, repeat_enable;
#ifdef OPEN
// the building one is in: its walls are left out, because rooms.gd draws them from the inside
uniform vec2 room_at;
uniform vec2 room_x;
uniform vec4 room;
uniform vec2 room_h;
#endif
varying flat float layer;
varying vec3 tone;
varying vec3 wp;
varying float lit;
// Windows cut into each wall picture: left, top, right, bottom as a share of one bay. The glass is drawn 16 cm inside the wall, so the edge of the wall shows as you walk past.
// Same numbers as WIN in tools/export_android.js. A second window sits "twin" further along.
varying flat vec4 hole;
varying flat float twin;
const float DEEP = .16;
void vertex() {
	layer = floor(COLOR.a * 255. + .5); tone = lin(COLOR.rgb); wp = VERTEX; lit = lamps(wp);
	int l = int(layer); twin = 0.; hole = vec4(0.);
	if (l == 1 || l == 2) hole = vec4(128., 146., 384., 358.) / 512.;
	else if (l == 3) hole = vec4(52., 150., 262., 320.) / 512.;
	else if (l == 4) { hole = vec4(60., 130., 222., 360.) / 512.; twin = 230. / 512.; }
	else if (l == 5) { hole = vec4(52., 110., 224., 368.) / 512.; twin = 236. / 512.; }
	else if (l == 8) hole = vec4(112., 132., 400., 320.) / 512.;
	else if (l == 9) { hole = vec4(60., 160., 222., 310.) / 512.; twin = 220. / 512.; }
	else if (l == 10) hole = vec4(56., 106., 456., 256.) / 512.;
	else if (l == 11) { hole = vec4(58., 92., 242., 328.) / 512.; twin = 216. / 512.; }
	else if (l == 12) hole = vec4(92., 92., 420., 342.) / 512.;
	else if (l == 16) hole = vec4(36., 110., 318., 316.) / 512.;
	else if (l == 20) { hole = vec4(40., 110., 230., 360.) / 512.; twin = 242. / 512.; }
	else if (l == 17) hole = vec4(70., 116., 442., 330.) / 512.;
	else if (l == 23) hole = vec4(128., 158., 390., 354.) / 512.;
	else if (l == 25) { hole = vec4(58., 114., 222., 308.) / 512.; twin = 232. / 512.; }
	else if (l == 26) hole = vec4(142., 126., 368., 312.) / 512.;
	else if (l == 28) hole = vec4(120., 92., 392., 328.) / 512.;
	else if (l == 27) hole = vec4(108., 124., 404., 308.) / 512.;
}
void fragment() {
#ifdef OPEN
	{ vec2 q = wp.xz - room_at.xy; vec2 e = vec2(dot(q, room_x), dot(q, vec2(-room_x.y, room_x.x))); if (e.x > room.x && e.x < room.y && e.y > room.z && e.y < room.w && wp.y > room_h.x && wp.y < room_h.y) discard; }
#endif
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz;
	vec2 uv = UV, gx = dFdx(UV), gy = dFdy(UV), f = fract(UV);
	float shade = 1.; bool edge = false;
	if (hole.z > 0. && abs(n.y) < .5) {
		vec4 w = hole; if (twin > 0. && f.x > w.z + .01) w.xz += twin;
		if (f.x > w.x && f.x < w.z && f.y > w.y && f.y < w.w) {
			vec2 s = DEEP / max(dot(v, n), .12) * vec2(-dot(v, vec3(n.z, 0., -n.x)) / 3.6, v.y / 3.3), p = f + s;
			if (p.x > w.x && p.x < w.z && p.y > w.y && p.y < w.w) { uv += s; shade = mix(.55, 1., smoothstep(0., .055, p.y - w.y)); }
			else { edge = true; shade = p.y <= w.y ? .42 : p.y >= w.w ? 1.02 : .7; }
		}
	}
	vec4 t = edge ? vec4(.9, .875, .82, 1.) : textureGrad(walls, vec3(uv, layer), gx, gy);
	vec2 q = abs(n.y) > .7 ? wp.xz : vec2(wp.x + wp.z, wp.y);
	float near_tone = texture(close, vec3(q * .19, 3.)).g * 2.;
	vec3 c = lin(t.rgb) * tone * mix(1., near_tone, .8) * shade;
	if (hole.z > 0. && !edge) {
		// rain marks down the plaster, and red dust thrown up on the lowest metre
		float run = texture(close, vec3(q * vec2(.21, .018), 3.)).g, low = UV.y > 1.15 ? 9. : (1.136 - UV.y) * 3.3;
		c *= mix(1., clamp(.45 + run * 1.1, .7, 1.1), .55);
		c = mix(c, c * vec3(1.02, .62, .42), (1. - smoothstep(.05, .5 + run * 1.3, low)) * .75);
	}
	ROUGHNESS = .82; SPECULAR = rich > .5 ? .3 : 0.;
	if (rich > .5 && -VERTEX.z < 28. && !edge) { // plaster is never quite flat
		float a = near_tone * .5, k = .5 + -VERTEX.z * .07; vec3 s = abs(n.y) > .7 ? vec3(1., 0., 0.) : normalize(vec3(n.z, 0., -n.x)), u = abs(n.y) > .7 ? vec3(0., 0., 1.) : vec3(0., 1., 0.); vec2 o = abs(n.y) > .7 ? vec2(1., 0.) : vec2(s.x + s.z, 0.);
		vec3 m = normalize(n * k + s * (a - texture(close, vec3((q + o * .06) * .19, 3.)).g) + u * (a - texture(close, vec3((q + vec2(0., .06)) * .19, 3.)).g)); NORMAL = normalize((VIEW_MATRIX * vec4(m, 0.)).xyz) ;
	}
	if (abs(layer - 13.) < .5) ROUGHNESS = .5;
	c *= 1. - wet.x * (n.y > .3 ? .32 : .1);
	float glass = clamp((1. - t.a) * 2.1, 0., 1.);
	vec3 e = c * (around(n.y) * (hole.z > 0. ? mix(.62, 1., smoothstep(-.1, 1.3, UV.y > 1.15 ? 9. : (1.136 - UV.y) * 3.3)) : 1.) + LAMP * lit + WHITE_LAMP * beams(wp));
	if (glass > .5) {
		// window glass mirrors the sky by day; some rooms have the light on at night
		float fr = 1. - abs(dot(n, v)); vec3 r = reflect(-v, n);
		e += (r.y > .02 ? amb_up : amb_down * .5) * (.1 + .75 * fr * fr * fr) * (1. - night);
		vec2 id = floor(UV) + floor(wp.xz * .05); float h = fract(sin(dot(id, vec2(12.99, 78.23))) * 43758.55), on = step(.5, h) * step(.35 + fract(h * 7.3) * .55, night);
		e += mix(vec3(1., .66, .28), vec3(.86, .93, 1.), step(.8, fract(h * 13.7))) * on * (.75 + c.g) * mix(.7, 1.25, 1. - fract(UV.y)); ROUGHNESS = .08; SPECULAR = .5;
	}
	if (abs(layer - 15.) < .5) e += vec3(1., .82, .55) * night * 4.;
	ALBEDO = scr(c); EMISSION = scr(e);
}
