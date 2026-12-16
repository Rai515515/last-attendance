shader_type spatial;
// Dead, wet, blotched skin over the model's own texture.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.7);
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float grey = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(vec3(grey), c, 0.22) * tint * 1.05;                   // desaturated: bruised, not painted
	float big = noise(UV * 13.0) * 0.65 + noise(UV * 41.0) * 0.35;
	float rot = smoothstep(0.50, 0.70, big);
	c = mix(c, vec3(0.035, 0.03, 0.028), rot * 0.7);               // dark grime
	float vein = 1.0 - smoothstep(0.0, 0.03, abs(noise(UV * 27.0 + 5.0) - 0.5));
	c = mix(c, vec3(0.05, 0.04, 0.06), vein * 0.5);
	// wet stains: long dark streaks that run down the body, no flat red
	float run = noise(UV * vec2(31.0, 4.0) + 11.0) * 0.6 + noise(UV * vec2(9.0, 2.0) + 3.0) * 0.4;
	float wet = smoothstep(0.55, 0.78, run);
	c = mix(c, c * vec3(0.34, 0.28, 0.27), wet * 0.8);
	float old_blood = smoothstep(0.78, 0.9, noise(UV * vec2(17.0, 6.0) + 29.0));
	c = mix(c, vec3(0.07, 0.03, 0.025), old_blood * 0.7);           // dried, almost black
	ALBEDO = c;
	ROUGHNESS = 0.92;                                                // no shine
	SPECULAR = 0.08;
	RIM = 0.35;                                                      // a thin edge of light when backlit: the silhouette reads in a doorway
	RIM_TINT = 0.4;
}
