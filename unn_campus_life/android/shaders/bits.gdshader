// Pieces that fly after a crash: glass, sparks and paint. Each one follows its own throw by itself, so the phone's processor does nothing.
// INSTANCE_CUSTOM: time it began, throw x, y, z. COLOR.a: 1 = spark (glows, short), .5 = solid piece. Place of the ground = height of the instance.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform float clock;
global uniform vec3 amb_up;
varying vec3 tone;
void vertex() {
	vec4 q = INSTANCE_CUSTOM; float t = clock - q.x, spark = step(.8, COLOR.a), T = mix(7., .75, spark); vec3 o = MODEL_MATRIX[3].xyz, v = q.yzw;
	float up = .6, hit = (v.y + sqrt(v.y * v.y + 2. * 9.8 * up)) / 9.8, a = min(t, hit); vec3 p = o + vec3(v.x * a, up + v.y * a - 4.9 * a * a, v.z * a);
	if (t > hit) { float b = min(t - hit, .5); p.xz += v.xz * .3 * b * (1. - b); p.y = o.y + abs(sin(b * 6.28)) * .12 * (1. - b * 2.) + .02; }
	float s = t < 0. || t > T ? 0. : smoothstep(T, T * .7, t), r = min(t, hit + .3) * (4. + q.x * 0. + length(v)); 
	if (spark > .5) { vec3 dir = normalize(v - vec3(0., 9.8 * a, 0.)), side = normalize(cross(dir, CAMERA_POSITION_WORLD - p)); VERTEX = p + (dir * VERTEX.z * .16 + side * VERTEX.x * .012) * s; tone = COLOR.rgb * 4.; }
	else { vec3 w = VERTEX * .045 * (.5 + fract(v.x * 7.3)); w = vec3(w.x * cos(r) - w.z * sin(r) * .6, w.x * sin(r) * .8 + w.z * .2, w.z * cos(r) + w.x * .2); VERTEX = p + w * s; tone = COLOR.rgb * (amb_up + .25); }
	MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment() { ALBEDO = tone; }
