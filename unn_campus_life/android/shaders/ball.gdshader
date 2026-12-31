shader_type spatial;
render_mode cull_back;
varying vec3 n;
void vertex() { n = NORMAL; }
void fragment() { // white with twelve dark patches
	vec3 a = abs(normalize(n)); const float p = .8506508, q = .5257311;
	float d = max(max(a.x * p + a.y * q, a.y * p + a.z * q), a.z * p + a.x * q);
	ALBEDO = mix(vec3(.92), vec3(.04), smoothstep(.925, .94, d)); ROUGHNESS = .6; SPECULAR = .3;
}
