// Building shell (walls, floors, ceilings, doors): photo texture projected in world space (no UV work needed),
// optional Indian-college wall paint split (oil-paint green below the dado line, cream above), lit by baked
// light stored in the vertex colours. g_light_level (global) dims everything for flickers / blackouts.
//
// R2 art pass: normal + roughness maps (same ambientCG packs) give the flat shell real surface relief and
// a soft key-light sheen. The shading is still driven by the baked vertex light, so the phone budget and the
// 6-dynamic-light rule are unchanged.
//
// R6 production pass: three-scale albedo (macro colour drift + meso texture + micro grain), vertical grime,
// damp rising from the floor, paint chips exposing the substrate, wall panel seams, terrazzo joint grid with
// per-tile drift, ceiling stains and missing tiles, and a wet mask that darkens floors and adds a
// view-dependent sky sheen. Still unshaded and still one draw call per shell mesh.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform bool has_normal = false;
uniform bool has_rough = false;
uniform float normal_strength = 0.55;
uniform float relief = 0.32;                // how strongly the key light shapes the surface
uniform float specular = 0.10;              // wet-floor / steel sheen (0 = matte)
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.5;               // texture repeats per metre
uniform bool wall_split = false;
uniform vec4 lower_tint : source_color = vec4(0.5, 0.72, 0.56, 1.0);
uniform vec4 upper_tint : source_color = vec4(0.95, 0.91, 0.78, 1.0);
uniform float dado_height = 1.2;
uniform float contrast = 1.0;               // < 1 flattens a busy texture (terrazzo chips)
uniform float dirt = 0.0;                   // 0..1: darker, dirtier (old landings, 1990s floor)
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);

// production detail controls
uniform float detail = 1.0;                 // master strength of the multi-scale surface pass
uniform float grime = 0.55;                 // vertical dirt / hand grime / floor damp strength
uniform float seams = 0.0;                  // wall panel joint strength (institutional painted panels)
uniform float chips = 0.35;                 // paint chips revealing substrate
uniform float floor_joints = 0.0;           // terrazzo/concrete joint grid strength
uniform float wet = 0.0;                    // wet floor / exterior: puddles and sky sheen
uniform float ceiling_detail = 0.0;         // stains / missing tiles on downward faces
uniform bool trim_marks = false;            // this mesh carries architectural trim tagged in UV2.x

global uniform float g_light_level;      // main lights (baked into the red channel)
global uniform float g_light_g;          // light layer 1 (green channel): e.g. the one lamp above a door
global uniform float g_light_b;          // light layer 2 (blue channel): e.g. a zone that dies, a torch
global uniform vec4 g_lamp_tint;         // colour of the tube lights
global uniform vec4 g_ambient;

varying vec3 wpos;
varying vec3 wnorm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v / 0.9375;
}

// line mask: 1 in the middle of a joint, fading out over `w` metres either side.
float joint_line(float coord, float spacing, float w) {
	float t = abs(fract(coord / spacing + 0.5) - 0.5) * spacing;
	return 1.0 - smoothstep(0.0, w, t);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnorm);
	vec2 uv;
	vec3 tang;
	vec3 bit;
	if (an.y > 0.6) { uv = wpos.xz; tang = vec3(1.0, 0.0, 0.0); bit = vec3(0.0, 0.0, 1.0); }
	else if (an.x > an.z) { uv = wpos.zy; tang = vec3(0.0, 0.0, 1.0); bit = vec3(0.0, 1.0, 0.0); }
	else { uv = wpos.xy; tang = vec3(1.0, 0.0, 0.0); bit = vec3(0.0, 1.0, 0.0); }

	bool is_floor = an.y > 0.6 && wnorm.y > 0.6;
	bool is_ceiling = an.y > 0.6 && wnorm.y < -0.6;
	bool is_wall = an.y < 0.6;

	// --- three-scale albedo -------------------------------------------------
	// macro: a slow colour drift so large surfaces are not one flat colour
	vec3 macro = texture(albedo_tex, uv * uv_scale * 0.17 + vec2(0.31, 0.13)).rgb;
	vec3 c = texture(albedo_tex, uv * uv_scale).rgb;
	vec3 micro = texture(albedo_tex, uv * uv_scale * 3.7 + vec2(0.07, 0.41)).rgb;
	// Large surfaces (walls) must not read as camouflage: the macro sample is a very stretched
	// copy of the same texture, so its clouds become 2-4 m blobs. Keep it almost flat on walls
	// and let the micro grain + grime do the work there.
	float macro_amt = is_wall ? 0.035 : 0.16;
	c = mix(c, c * (0.965 + 0.07 * dot(macro, vec3(0.333))), macro_amt * detail);
	c = mix(c, c * (0.97 + 0.06 * dot(micro, vec3(0.333))), (is_wall ? 0.18 : 0.26) * detail);
	c = mix(vec3(0.62), c, contrast) * tint.rgb;

	// --- architectural trim carried by the wall mesh (no extra draw call) ---
	// UV2.x tag: 1 skirting, 2 dado, 3 cornice, 4 architrave.
	float trim_tag = trim_marks ? UV2.x : 0.0;
	bool is_trim = trim_tag > 0.5;
	if (is_trim) {
		vec3 trim_col;
		if (trim_tag < 1.5) {
			trim_col = vec3(0.070, 0.068, 0.060);
		} else if (trim_tag < 2.5) {
			trim_col = vec3(0.225, 0.335, 0.255);
		} else if (trim_tag < 3.5) {
			trim_col = vec3(0.840, 0.820, 0.745);
		} else {
			trim_col = vec3(0.350, 0.265, 0.185);
		}
		vec3 grain = texture(albedo_tex, uv * uv_scale * 2.1).rgb;
		c = mix(trim_col * (0.72 + 0.55 * dot(grain, vec3(0.333))), trim_col, 0.72);
	}

	// --- paint split, chipped ----------------------------------------------
	if (wall_split && is_wall && !is_trim) {
		float h = wpos.y;
		vec3 t = h < dado_height ? lower_tint.rgb : upper_tint.rgb;
		float dado_band = 1.0 - smoothstep(0.0, 0.018, abs(h - dado_height));
		t *= 1.0 - 0.55 * dado_band;
		// paint worn thin just above the dado (hands, trolleys)
		t *= mix(0.84, 1.0, smoothstep(dado_height, dado_height + 0.45, h));
		c *= t;
		if (chips > 0.0) {
			// small flakes near the dado and edges - not broad camouflage patches
			float chip = vnoise(vec2(wpos.x + wpos.z, wpos.y) * 27.0);
			chip = smoothstep(0.88 - 0.04 * chips, 0.95, chip);
			float low = 1.0 - smoothstep(0.85, 1.85, wpos.y);
			vec3 substrate = vec3(0.62, 0.58, 0.50);
			c = mix(c, substrate * (0.55 + 0.45 * micro.g), chip * low * 0.30 * chips);
		}
	}

	// --- grime: vertical streaking, floor damp, corner dirt ----------------
	if (grime > 0.0 && !is_ceiling) {
		float grime_mul = is_trim ? 0.45 : 1.0;
		float h = clamp(wpos.y, 0.0, 20.0);
		float along = wpos.x + wpos.z;
		// thin running-down streaks (high frequency across, low along the wall) - not clouds
		float streak = fbm(vec2(along * 11.0, h * 0.7));
		streak = smoothstep(0.55, 0.92, streak) * (1.0 - smoothstep(0.7, 2.5, h));
		// rising damp: a shallow band at the skirting, broken up along its length
		float damp = 1.0 - smoothstep(0.0, 0.40, h);
		damp *= 0.55 + 0.45 * fbm(vec2(along * 2.4, 1.7));
		float dirt_amt = (streak * 0.20 + damp * 0.34) * grime;
		if (is_floor) {
			// walked-in dirt concentrates in the middle of paths and at edges
			float wear = fbm(uv * 0.7 + 3.1);
			dirt_amt = (0.30 + 0.22 * wear) * dirt * 0.8 + grime * 0.10;
		}
		c *= mix(vec3(1.0), vec3(0.58, 0.55, 0.50), clamp(dirt_amt * grime_mul, 0.0, 0.55));
	}

	// --- wall panel seams ---------------------------------------------------
	if (is_wall && seams > 0.0 && !is_trim) {
		float hor = (an.x > an.z) ? wpos.z : wpos.x;
		float seam = joint_line(hor, 1.22, 0.006);
		c *= 1.0 - 0.20 * seam * seams;
	}

	// --- painted detail without extra geometry -----------------------------
	if (is_wall && !is_trim) {
		float h = wpos.y;
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.5, h));
	} else if (is_ceiling) {
		vec2 tile = fract(wpos.xz / 0.6);
		vec2 edge = min(tile, 1.0 - tile);
		float line = 1.0 - smoothstep(0.008, 0.03, min(edge.x, edge.y));
		c *= 1.0 - 0.30 * line;
		c *= mix(0.9, 1.0, smoothstep(0.0, 2.5, wpos.x + wpos.z));
		if (ceiling_detail > 0.0) {
			vec2 tid = floor(wpos.xz / 0.6);
			float hv = hash21(tid + 17.0);
			// a few stained tiles, and one or two missing (dark) tiles per room
			float stain = smoothstep(0.86, 1.0, fbm(wpos.xz * 1.3));
			c *= 1.0 - 0.14 * stain * ceiling_detail;
			if (hv > 0.995) {
				c *= 0.42;
				c += vec3(0.02, 0.025, 0.02);
			} else {
				c *= 0.95 + 0.10 * hash21(tid + 3.0);
			}
		}
	}

	// --- floor joints, wet sheen ------------------------------------------
	float wet_mask = 0.0;
	if (is_floor) {
		if (floor_joints > 0.0) {
			float jx = joint_line(wpos.x, 0.6, 0.008);
			float jz = joint_line(wpos.z, 0.6, 0.008);
			c *= 1.0 - 0.26 * max(jx, jz) * floor_joints;
			// per-tile tone drift breaks the perfect repetition of the terrazzo
			vec2 tid = floor(wpos.xz / 0.6);
			c *= 0.93 + 0.14 * hash21(tid + 5.0);
		}
		if (wet > 0.0) {
			float pn = fbm(wpos.xz * 0.55 + vec2(2.3, 7.1));
			wet_mask = smoothstep(0.52 - 0.16 * wet, 0.72, pn) * wet;
			c *= mix(1.0, 0.55, wet_mask);
			// thin film sheen over the whole wet surface, pooled stronger in puddles
			wet_mask = clamp(wet_mask + 0.18 * wet, 0.0, 1.0);
		}
	}

	// --- surface relief -----------------------------------------------------
	vec3 n = wnorm;
	if (has_normal) {
		vec3 nm = texture(normal_tex, uv * uv_scale).xyz * 2.0 - 1.0;
		n = normalize(wnorm + (tang * nm.x + bit * nm.y) * normal_strength);
	} else {
		float gx = sin(wpos.x * 9.0 + wpos.z * 4.0) * sin(wpos.y * 7.0);
		n = normalize(wnorm + vec3(gx, gx * 0.5, gx * 0.3) * 0.05);
	}

	vec3 light = (COLOR.r * g_light_level + COLOR.g * g_light_g + COLOR.b * g_light_b) * g_lamp_tint.rgb + g_ambient.rgb;

	// soft key direction (the tube lights hang overhead): shapes the relief without a real light
	vec3 key = normalize(vec3(0.18, 1.0, 0.22));
	float ndl = clamp(dot(n, key), 0.0, 1.0);
	float shape = mix(1.0, 0.55 + 0.8 * ndl, relief);

	// sheen: wet terrazzo, painted steel, varnished wood
	float rough = has_rough ? texture(rough_tex, uv * uv_scale).r : 0.85;
	rough = mix(rough, 0.08, wet_mask * 0.85);
	vec3 view = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 half_v = normalize(key + view);
	float spec = pow(clamp(dot(n, half_v), 0.0, 1.0), mix(48.0, 10.0, rough));
	float sheen = spec * (specular + wet_mask * 0.55) * (1.0 - rough) * (COLOR.r * g_light_level + COLOR.g * g_light_g + COLOR.b * g_light_b);

	// puddle reflection: a cold sky tint at grazing angles
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 sky = vec3(0.16, 0.21, 0.30) * (0.4 + 0.6 * g_light_level);
	vec3 refl = sky * wet_mask * fres * 0.9;

	ALBEDO = c * light * shape + sheen * g_lamp_tint.rgb + refl + emission.rgb;
}
