// Trees and grass. sway moves them in the wind. fade shrinks grass away before its edge shows.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
global uniform vec3 walker;
global uniform vec3 wet;
uniform sampler2D leaves : source_color, filter_linear_mipmap;
uniform float sway = 0.;
uniform float fade = 0.;
varying vec3 tone;
varying float lit;
varying float up;
varying float cut;
varying vec3 wp;
global uniform vec4 inner_at;
global uniform vec4 inner_box;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; tone = lin(COLOR.rgb);
	if (fade > 0.) { vec3 o = MODEL_MATRIX[3].xyz; VERTEX *= 1. - smoothstep(fade * .7, fade, distance(o.xz, walker.xz));
		vec2 e = w.xz - walker.xz; float l = length(e); if (l < .9) VERTEX.xz += e / max(l, .05) * (.9 - l) * max(0., VERTEX.y) * .9; } // grass bends away from feet
	if (sway > 0.) { // gusts cross the campus: the whole tree leans, the branches follow, and every bunch of leaves trembles by itself
		vec3 o = MODEL_MATRIX[3].xyz; float gust = .45 + .55 * sin(TIME * .55 - o.x * .03 - o.z * .021) * sin(TIME * .23 + o.x * .011), f = sway * wet.z * max(0., VERTEX.y);
		VERTEX.xz += (sin(TIME * 1.3 + o.x * .35 + o.z * .27) + gust * 1.6) * f * vec2(.42, .24) + .5 * sin(TIME * 2.9 + w.zx * .9) * f;
		if (UV.x < .84 || UV.y < .76) VERTEX += sin(TIME * vec3(6.1, 7.3, 5.2) + (NORMAL.zxy + NORMAL) * 21. + UV.yxy * 2.) * (.35 + gust) * .28 * sway * wet.z; }
	lit = lamps(w); wp = w; up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	cut = mix(.45, .2, clamp(distance(w, CAMERA_POSITION_WORLD) / 90., 0., 1.));
}
void fragment() {
	if (inner_box.y > inner_box.x) { vec2 q = wp.xz - inner_at.xy, e = vec2(dot(q, inner_at.zw), dot(q, vec2(-inner_at.w, inner_at.z))); if (e.x > inner_box.x && e.x < inner_box.y && e.y > inner_box.z && e.y < inner_box.w) discard; } // no branches in the rooms one is in
	vec4 t = texture(leaves, UV); if (t.a < cut) discard;
	if (UV.y < .5) { vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); if (abs(dot(n, VIEW)) < .2) discard; } // a leaf card seen from its edge would be a hard line
	if (!FRONT_FACING) NORMAL = -NORMAL; // both sides of a leaf card take the light of the whole crown
	vec3 c = lin(t.rgb) * tone; c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .8) * vec3(.9, .94, .86); ALBEDO = scr(c); EMISSION = scr(c * (around(up) * (.85 + .25 * up) + LAMP * lit + WHITE_LAMP * beams(wp))); BACKLIGHT = UV.x > .84 && UV.y > .76 ? vec3(0.) : c * vec3(.62, .72, .2); // sun shining through the leaves
}
