shader_type spatial;
render_mode cull_back;
// Entity skin: baked albedo/normal/ORM plus a cold fresnel rim so the silhouette survives a dark room.
// ORM blue is a self-glow mask (entity materials are never metal).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_tex : filter_linear_mipmap;
uniform vec3 rim_color : source_color = vec3(0.28, 0.34, 0.42);
uniform float rim_strength = 0.35;
uniform float glow = 0.16;

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	ALBEDO = a;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = orm.g;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = a * orm.b * glow + rim_color * rim * rim_strength;
}
