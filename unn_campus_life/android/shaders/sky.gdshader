shader_type sky;
// These come from weather.gd as shared values, because changing an ordinary one makes the slow mirror picture draw again. "again" is changed on purpose for that.
global uniform vec3 sky_high;
global uniform vec3 sky_low;
global uniform vec3 sky_glow;
global uniform vec3 sky_sun; // or the moon
global uniform vec3 sky_earth;
global uniform vec3 sky_mix; // stars, cloud cover, lightning
uniform float again = 0.;
global uniform float clock; // clouds drift slowly. Mirrors keep the first picture, so this costs nothing extra.
uniform sampler2D clouds : filter_linear, repeat_enable;
void sky() {
	vec3 high = sky_high, low = sky_low, glow = sky_glow, sun = sky_sun, earth = sky_earth; float stars = sky_mix.x, cover = sky_mix.y;
	vec3 d = EYEDIR; float y = clamp(d.y, 0., 1.);
	vec3 c = mix(low, high, pow(y, .55)); float m = max(dot(d, sun), 0.);
	vec2 k = textureLod(clouds, vec2(atan(d.z, d.x) / TAU + (AT_CUBEMAP_PASS ? 0. : clock * .00035), 1. - asin(y) / (PI * .5)), 0.).rg;
	if (stars > 0.) { vec3 g = floor(d * 420.); float h = fract(sin(dot(g, vec3(12.99, 78.23, 37.7))) * 43758.5); c += step(.9988, h) * smoothstep(.05, .3, y) * .7; }
	vec3 bright = mix(low, vec3(1.), .6 * (1. - stars)) * mix(.72, 1.12, k.g);
	float full = smoothstep(.45, 1., cover); bright = mix(bright, low * mix(.62, 1.08, k.g), full);
	float thick = clamp(k.r * mix(.25, 1.2, smoothstep(0., .5, cover)) + full, 0., 1.); c = mix(c, bright, thick * .92);
	if (stars > .3) { // the moon: a pale disc with dark seas, a wide shine round it, and light on the edges of the clouds
		vec3 side = normalize(cross(sun, vec3(0., 1., .01))), high2 = cross(side, sun); vec2 f = vec2(dot(d, side), dot(d, high2)) / .034; float l = length(f), disc = smoothstep(1., .93, l) * step(0., dot(d, sun)); float seas = textureLod(clouds, f * .11 + .37, 0.).g;
		c = mix(c, vec3(.98, .96, .86) * mix(.62, 1.08, smoothstep(.25, .75, seas)) * (1. - .25 * l * l), disc * (1. - thick * .85) * smoothstep(.0, .06, sun.y)); c += glow * (pow(m, 260.) * 1.1 * (1. - disc) + pow(m, 24.) * .5) + glow * thick * (1. - full) * pow(m, 7.) * 1.5;
	}
	else c += glow * (pow(m, 900.) * 5. * (1. - thick) + pow(m, 14.) * .26);
	if (d.y < 0.) c = mix(low, earth, smoothstep(0., .12, -d.y));
	c += vec3(.5, .56, .75) * sky_mix.z * .45 * (.4 + k.g) + again * 0.;
	COLOR = c;
}
