// Shared by every campus surface: soft sky light from above, warm light bounced off the red earth from below, street lamps at night.
global uniform float night;
global uniform vec3 amb_up;
global uniform vec3 amb_down;
global uniform vec3 lamp0;
global uniform vec3 lamp1;
global uniform vec3 lamp2;
global uniform vec3 lamp3;
global uniform vec3 lamp4;
global uniform vec3 lamp5;
global uniform vec4 beam; // the headlights of the vehicle you drive: place, and strength in w
global uniform vec3 beam_to;
global uniform float rich; // 1 on phones that can carry finer surfaces
float one_lamp(vec3 p, vec3 l) { vec2 q = p.xz - l.xz; return exp(-dot(q, q) * .0095) * step(p.y - l.y, 1.); }
// worked out at the corners of shapes, not at every dot, to stay cheap
float lamps(vec3 p) { return night < .1 ? 0. : min(1.4, one_lamp(p, lamp0) + one_lamp(p, lamp1) + one_lamp(p, lamp2) + one_lamp(p, lamp3) + one_lamp(p, lamp4) + one_lamp(p, lamp5)) * night * 1.7; }
// two overlapping cones of light on whatever stands in front, worked out at every dot
float beams(vec3 p) {
	if (beam.w < .01) return 0.;
	vec3 q = p - beam.xyz; float a = dot(q, beam_to); if (a < .3 || a > 60.) return 0.;
	float r = length(q - beam_to * a) / (.5 + a * .3); return beam.w * smoothstep(1.15, .1, r) * exp(-a * .05) * smoothstep(.3, 2.5, a);
}
vec3 around(float up) { return mix(amb_down, amb_up, up * .5 + .5); }
// This renderer takes ordinary screen colours and turns them into light itself, and gives pictures as screen colours too.
// So: lin() on everything that comes in, scr() on ALBEDO and EMISSION as they go out.
vec3 lin(vec3 c) { return c * (c * (c * .305306011 + .682171111) + .012522878); }
vec3 scr(vec3 c) { return max(1.055 * pow(max(c, vec3(0.)), vec3(.416666667)) - .055, vec3(0.)); }
const vec3 LAMP = vec3(1., .68, .32);
const vec3 WHITE_LAMP = vec3(1., .93, .78);
