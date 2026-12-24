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
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; tone = lin(COLOR.rgb);
	if (fade > 0.) { vec3 o = MODEL_MATRIX[3].xyz; VERTEX *= 1. - smoothstep(fade * .7, fade, distance(o.xz, walker.xz));
		vec2 e = w.xz - walker.xz; float l = length(e); if (l < .9) VERTEX.xz += e / max(l, .05) * (.9 - l) * max(0., VERTEX.y) * .9; } // grass bends away from feet
	if (sway > 0.) { float s = sin(TIME * 1.7 + w.x * .35 + w.z * .27) + .5 * sin(TIME * 3.9 + w.z * .9); VERTEX.xz += s * sway * wet.z * max(0., VERTEX.y) * .5; }
	lit = lamps(w); up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	cut = mix(.45, .2, clamp(distance(w, CAMERA_POSITION_WORLD) / 90., 0., 1.));
}
void fragment() {
	vec4 t = texture(leaves, UV); if (t.a < cut) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL; // both sides of a leaf card take the light of the whole crown
	vec3 c = lin(t.rgb) * tone; c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .74) * .92; ALBEDO = scr(c); EMISSION = scr(c * (around(up) * (.85 + .25 * up) + LAMP * lit)); BACKLIGHT = c * vec3(.28, .3, .12);
}
