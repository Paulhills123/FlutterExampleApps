// Vehicle paint: colour picture plus paint colour where the second picture is red. green = roughness, blue = metal.
shader_type spatial;
#include "light.gdshaderinc"
uniform sampler2D look : source_color, filter_linear_mipmap;
uniform sampler2D kind : filter_linear_mipmap;
uniform vec3 paint : source_color = vec3(1.);
uniform float headlights = 0.;
varying float lit;
void vertex() { lit = lamps((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz); }
void fragment() {
	vec3 k = texture(kind, UV).rgb, c = lin(texture(look, UV).rgb) + lin(paint) * k.r;
	ALBEDO = scr(c); ROUGHNESS = max(k.g, .06); METALLIC = k.b; SPECULAR = .5;
	EMISSION = scr(c * LAMP * lit + c * step(k.g, .2) * step(k.b, .3) * step(.05, c.r) * (1. - step(.1, k.r)) * 2.5 * headlights);
}
