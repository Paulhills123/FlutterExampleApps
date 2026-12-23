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
float one_lamp(vec3 p, vec3 l) { vec2 q = p.xz - l.xz; return exp(-dot(q, q) * .012) * step(p.y - l.y, 1.); }
// worked out at the corners of shapes, not at every dot, to stay cheap
float lamps(vec3 p) { return night < .1 ? 0. : min(1.4, one_lamp(p, lamp0) + one_lamp(p, lamp1) + one_lamp(p, lamp2) + one_lamp(p, lamp3) + one_lamp(p, lamp4) + one_lamp(p, lamp5)) * night * 1.1; }
vec3 around(float up) { return mix(amb_down, amb_up, up * .5 + .5); }
// This renderer takes ordinary screen colours and turns them into light itself, and gives pictures as screen colours too.
// So: lin() on everything that comes in, scr() on ALBEDO and EMISSION as they go out.
vec3 lin(vec3 c) { return c * (c * (c * .305306011 + .682171111) + .012522878); }
vec3 scr(vec3 c) { return max(1.055 * pow(max(c, vec3(0.)), vec3(.416666667)) - .055, vec3(0.)); }
const vec3 LAMP = vec3(1., .72, .38);
