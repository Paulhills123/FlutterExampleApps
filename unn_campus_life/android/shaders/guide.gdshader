// The way: arrows on the ground (kind 0) and a pillar of light over the goal (kind 1).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float kind = 0.;
uniform vec3 tint = vec3(1., .78, .27);
global uniform float clock;
varying float up;
void vertex() { up = VERTEX.y + .5; }
void fragment() {
	float a;
	if (kind < .5) { vec2 p = UV * 2. - 1.; float v = -p.y + .2 - abs(p.x) * .75; v = -v; a = smoothstep(-.6, -.5, v) * smoothstep(.45, .35, v) * smoothstep(1., .92, abs(p.x)) * COLOR.a; a *= .7 + .3 * sin(clock * 4. + COLOR.r * 40.); }
	else a = (1. - up) * (1. - up) * .85 * (.85 + .15 * sin(clock * 3.));
	ALBEDO = tint; ALPHA = a;
}
