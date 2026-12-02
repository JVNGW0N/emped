shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// Translucent Spiritual Chakra Outer Shell Shader (Susanoo Body, Armor, Tengu Mask & Wings)
// Designed so interior glowing ribcage, spine, core aura & Itachi silhouette visibly shine
// through translucent spiritual armor (alpha 0.38..0.68). 100% WebGL2 gl_compatibility safe.

uniform vec4 core_color : source_color = vec4(0.58, 0.12, 0.03, 0.38);
uniform vec4 mid_color : source_color = vec4(0.94, 0.34, 0.07, 0.52);
uniform vec4 rim_color : source_color = vec4(1.00, 0.80, 0.30, 0.68);
uniform float rim_power : hint_range(1.0, 6.0) = 2.2;
uniform float emission_boost : hint_range(0.5, 4.0) = 1.58;
uniform vec2 scroll_speed = vec2(0.05, -0.75);
uniform float smoke_strength : hint_range(0.0, 1.0) = 0.36;
uniform float plate_bands : hint_range(0.0, 16.0) = 0.0;
uniform float armor_mix : hint_range(0.0, 1.0) = 0.55;
uniform float wave_amp : hint_range(0.0, 0.15) = 0.0;
uniform float wave_speed : hint_range(0.0, 16.0) = 6.5;
uniform sampler2D noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_noise_tex : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_normal;
varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	if (wave_amp > 0.001) {
		float tip = pow(clamp(UV.y, 0.0, 1.0), 1.3);
		VERTEX.x += sin(TIME * wave_speed + UV.y * 5.2 + VERTEX.z * 3.0) * wave_amp * tip;
		VERTEX.z += cos(TIME * wave_speed * 0.85 + UV.y * 4.4) * wave_amp * 0.65 * tip;
	}
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
}

void fragment() {
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float edge_razor = pow(1.0 - ndotv, rim_power * 2.15 + 0.85);

	// Upward wispy chakra flames so armor & wings read ethereal with crisp energy edge
	vec2 flow_uv = vec2(UV.x * 2.1 + v_local_pos.x * 0.85, UV.y * 1.9 + v_local_pos.y * 0.68);
	float flame_mask;
	float wisp_streak;
	if (use_noise_tex > 0.5) {
		vec3 wn1 = texture(noise_tex, flow_uv * 0.82 + TIME * scroll_speed * 0.42).rgb;
		vec3 wn2 = texture(noise_tex, flow_uv * 1.72 + TIME * scroll_speed * 0.78 + vec2(wn1.b * 0.16, wn1.g * 0.12)).rgb;
		flame_mask = mix(wn1.r, wn2.g, 0.46);
		wisp_streak = smoothstep(0.46, 0.90, wn2.g * 0.64 + wn1.b * 0.36);
	} else {
		float n1 = vnoise(flow_uv * 2.4 + TIME * scroll_speed);
		float n2 = vnoise(flow_uv * 5.0 + TIME * scroll_speed * 1.65 + vec2(3.7, 1.9));
		flame_mask = mix(n1, n2, 0.42);
		wisp_streak = smoothstep(0.54, 0.92, flame_mask);
	}

	const vec3 sun_dir = vec3(0.43888, 0.79974, 0.40962);
	float cel_lit = smoothstep(-0.20, 0.35, dot(v_world_normal, sun_dir));

	// Crisp Yoroi horizontal lamellar lines & highlight ridges
	float band_crevice = 0.0;
	float band_hi = 0.0;
	if (plate_bands > 0.5) {
		float bv = fract(UV.y * plate_bands);
		band_crevice = clamp((1.0 - smoothstep(0.0, 0.13, bv)) + smoothstep(0.90, 1.0, bv), 0.0, 1.0);
		band_hi = smoothstep(0.15, 0.24, bv) * (1.0 - smoothstep(0.24, 0.42, bv));
	}

	float core_to_mid = clamp(
		fresnel * 1.18 + flame_mask * 0.34 + wisp_streak * 0.14 + armor_mix * (0.36 + cel_lit * 0.32)
		- (1.0 - fresnel) * smoke_strength * (0.52 + (1.0 - flame_mask) * 0.48),
		0.0,
		1.0
	);

	float boost = clamp(emission_boost, 0.6, 1.95);
	vec3 col = mix(core_color.rgb, mid_color.rgb * boost * 0.86, smoothstep(0.08, 0.62, core_to_mid));
	col = mix(col, mix(mid_color.rgb, rim_color.rgb, 0.52) * boost, band_hi * 0.64);
	col = mix(col, rim_color.rgb * (boost * 0.92), wisp_streak * (0.18 + fresnel * 0.38));
	col = mix(col, core_color.rgb * 0.58, band_crevice * 0.80);

	float rim_hot = smoothstep(0.44, 0.92, fresnel + flame_mask * 0.11 + band_hi * 0.08 + edge_razor * 0.25);
	col = mix(col, rim_color.rgb * (boost * (1.0 + edge_razor * 0.22)), rim_hot);

	col = mix(col, vec3(0.45, 0.88, 1.0) * 1.12, freeze_amount * 0.65);
	col = mix(col, vec3(1.35, 1.30, 1.15), flash_amount);

	// Preserve clean translucent spirit range (~0.36 center up to ~0.68 edges/rims)
	float base_a = mix(core_color.a, mid_color.a, armor_mix);
	float alpha = mix(base_a, rim_color.a, clamp(fresnel * 0.82 + edge_razor * 0.20 + band_hi * 0.22 + band_crevice * 0.28 + wisp_streak * 0.10, 0.0, 1.0));
	alpha *= (0.86 + 0.14 * flame_mask);
	alpha = clamp(alpha, 0.36, 0.68);

	ALBEDO = col;
	ALPHA = alpha;
}
