shader_type sky;
uniform vec3 high : source_color;
uniform vec3 low : source_color;
uniform vec3 glow : source_color;
uniform vec3 sun = vec3(0., 1., 0.);
uniform vec3 earth : source_color;
uniform float stars = 0.;
global uniform float clock; // clouds drift slowly. Mirrors keep the first picture, so this costs nothing extra.
uniform sampler2D clouds : filter_linear, repeat_enable;
void sky() {
	vec3 d = EYEDIR; float y = clamp(d.y, 0., 1.);
	vec3 c = mix(low, high, pow(y, .55)); float m = max(dot(d, sun), 0.);
	vec2 k = textureLod(clouds, vec2(atan(d.z, d.x) / TAU + (AT_CUBEMAP_PASS ? 0. : clock * .00035), 1. - asin(y) / (PI * .5)), 0.).rg;
	if (stars > 0.) { vec3 g = floor(d * 420.); float h = fract(sin(dot(g, vec3(12.99, 78.23, 37.7))) * 43758.5); c += step(.9988, h) * smoothstep(.05, .3, y) * .7; }
	vec3 bright = mix(low, vec3(1.), .6 * (1. - stars)) * mix(.72, 1.12, k.g);
	c = mix(c, bright, k.r * .88);
	c += glow * (pow(m, 900.) * 5. * (1. - k.r) + pow(m, 14.) * .26);
	if (d.y < 0.) c = mix(low, earth, smoothstep(0., .12, -d.y));
	COLOR = c;
}
