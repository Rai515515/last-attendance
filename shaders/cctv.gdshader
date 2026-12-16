// Projector / CCTV picture: grey, grainy, scanlines, slight roll. `feed` is a SubViewport texture.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D feed : source_color, filter_linear;

float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	uv.y = fract(uv.y + 0.02 * sin(TIME * 0.7));
	vec3 c = texture(feed, uv).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	g *= 0.85 + 0.15 * sin(UV.y * 420.0);
	g += (rnd(UV * 300.0 + TIME) - 0.5) * 0.12;
	ALBEDO = vec3(g * 0.9, g, g * 0.92) * 0.9;
}
