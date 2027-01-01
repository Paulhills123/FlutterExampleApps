// Round map in the corner.
shader_type canvas_item;
uniform vec2 centre = vec2(.5);
uniform vec2 span = vec2(.1);
void fragment() {
	vec2 q = UV - .5; float r = length(q) * 2.; vec3 c = texture(TEXTURE, centre + q * span).rgb;
	c = mix(c, vec3(.984, .945, .855), smoothstep(.93, .945, r)); COLOR = vec4(c, 1. - smoothstep(.985, 1., r));
}
