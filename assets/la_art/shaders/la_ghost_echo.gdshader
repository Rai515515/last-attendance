// The Last Attendance — ghost echo material (works in GL Compatibility). CC0.
// Use on la_char_echo_male / la_char_echo_female: MeshInstance3D > Surface Material Override.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.55, 0.75, 1.0, 1.0);   // per-echo tint (Arjun, Priya, Karthik, Kavin)
uniform float strength = 0.55;
uniform float rim_power = 2.2;
uniform float flicker_speed = 7.0;
uniform float scan_density = 140.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float t = floor(TIME * flicker_speed);
	float flick = 0.75 + 0.25 * hash(t) + (hash(t + 3.0) > 0.93 ? -0.6 : 0.0);
	float scan = 0.85 + 0.15 * sin(SCREEN_UV.y * scan_density + TIME * 3.0);
	ALBEDO = tint.rgb * (lum * 0.6 + rim * 1.4) * strength * flick * scan;
}
