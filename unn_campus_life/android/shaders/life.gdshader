// Small moving things: birds (kind 0), drifting leaves (1), puffs of dust (2), flags (3), butterflies (4). Each moves by itself, so the phone's processor does nothing.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled, shadows_disabled;
#include "light.gdshaderinc"
global uniform vec3 walker;
global uniform float clock;
uniform int kind = 0;
varying vec3 tone;
varying float see;
varying float up;
void vertex() {
	vec4 q = INSTANCE_CUSTOM; tone = COLOR.rgb; see = 1.;
	if (kind == 0) { // flies in a wide circle: q = size of the circle, height, start, speed
		float a = q.z + TIME * q.w / q.x, beat = q.y > 34. ? sin(TIME * .7 + q.z) * .12 + .1 : sin(TIME * (7.2 + q.z * .8) / max(.3, length(MODEL_MATRIX[0].xyz)) + q.z * 9.) * (.25 + .6 * step(.0, sin(TIME * .8 + q.z * 3.)));
		vec3 c = vec3(cos(a) * q.x, q.y + sin(a * 3. + q.z) * 3., sin(a) * q.x * .7), d = normalize(vec3(-sin(a) * q.x, cos(a * 3. + q.z) * 9., cos(a) * q.x * .7) * sign(q.w)), s = normalize(cross(vec3(0., 1., 0.), d)), u = cross(d, s);
		vec3 v = VERTEX * length(MODEL_MATRIX[0].xyz); float w = abs(v.x); v.y += w * beat + w * w * -beat * .5; v.x *= 1. - abs(beat) * .25; VERTEX = MODEL_MATRIX[3].xyz + c + s * v.x + u * v.y + d * v.z; NORMAL = u;
	} else if (kind == 1) { // leaves and grass bits in a box that travels with the player
		vec3 p = q.xyz * vec3(36., 9., 36.); p += vec3(TIME * .8 + sin(TIME * .9 + q.x * 40.), -TIME * (.45 + q.w * .4), TIME * .35 + cos(TIME * .7 + q.z * 40.)); vec3 o = walker + vec3(0., 4.2, 0.); p = mod(p - o + vec3(18., 4.5, 18.), vec3(36., 9., 36.)) - vec3(18., 4.5, 18.);
		float a = TIME * (1.5 + q.w * 2.) + q.x * 20.; vec3 v = vec3(VERTEX.x * cos(a) , VERTEX.x * sin(a) * .8, VERTEX.z); v = vec3(v.x * cos(q.z * 6.) - v.z * sin(q.z * 6.), v.y, v.x * sin(q.z * 6.) + v.z * cos(q.z * 6.));
		VERTEX = o + p + v * smoothstep(18., 13., max(abs(p.x), abs(p.z))) * smoothstep(1.5, 3.5, distance(o + p, CAMERA_POSITION_WORLD)); NORMAL = vec3(0., 1., 0.);
	} else if (kind == 4) { // butterflies: a box that travels with the player, wings beat about the body
		vec3 p = q.xyz * vec3(26., 1., 26.) + vec3(sin(TIME * .5 + q.w * 30.) * 2.5 + sin(TIME * 1.7 + q.x * 9.) * .6, 0., cos(TIME * .43 + q.x * 30.) * 2.5); vec3 o = walker; p.xz = mod(p.xz - o.xz + 13., vec2(26.)) - 13.;
		p.y = .35 + q.y * 1.1 + sin(TIME * 2.3 + q.z * 20.) * .22 + sin(TIME * 5.1 + q.x * 20.) * .08; float a = TIME * .5 + q.w * 30. + sin(TIME * 1.3 + q.z * 9.), b = sin(TIME * (13. + q.w * 5.) + q.x * 50.) * 1.05 + .3; vec3 v = vec3(VERTEX.x * cos(b), abs(VERTEX.x) * sin(b), VERTEX.z) * .72;
		VERTEX = o + p + vec3(v.x * cos(a) - v.z * sin(a), v.y, v.x * sin(a) + v.z * cos(a)) * smoothstep(13., 10., length(p.xz)); NORMAL = vec3(0., 1., 0.);
	} else if (kind == 2) { // q = time it began, size, how long, strength
		float f = clamp((clock - q.x) / q.z, 0., 1.); see = q.w * (1. - f) * smoothstep(0., .12, f); if (f >= 1.) see = 0.; float r = q.y * (.35 + f);
		vec3 m = MODEL_MATRIX[3].xyz + vec3(.4 * f, .3 + f * .7, .2 * f), x = INV_VIEW_MATRIX[0].xyz, y = INV_VIEW_MATRIX[1].xyz; VERTEX = m + (x * VERTEX.x + y * VERTEX.z) * r * step(.001, see); NORMAL = vec3(0., 1., 0.);
	} else { float w = UV.x; VERTEX.z += sin(TIME * 5. - w * 7. + VERTEX.y) * .22 * w; VERTEX.y -= w * w * .25 + sin(TIME * 2.) * .05 * w; NORMAL = normalize(vec3(cos(TIME * 5. - w * 7.) * .5 * w, .1, 1.)); }
	up = NORMAL.y; if (kind == 0 || kind == 1 || kind == 4) { MODELVIEW_MATRIX = VIEW_MATRIX; }
	if (kind == 2) { MODELVIEW_MATRIX = VIEW_MATRIX; }
}
void fragment() {
	vec3 c = lin(tone); if (!FRONT_FACING) NORMAL = -NORMAL;
	if (kind == 1 && length(UV - .5) > .5) discard;
	ALBEDO = scr(c); EMISSION = scr(c * around(up));
}
