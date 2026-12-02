shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;

// Anime Wind-Fluttering Temple Banner & Cyberpunk Holo Street-Banner Shader
// Pins top crossbar (UV.y = 0.0) and waves smoothly toward the hem (UV.y = 1.0).
// Supports royal crimson-gold colosseum banners (holo_mode = 0.0) and
// Tokyo cyberpunk neon vinyl/holo banners (holo_mode = 1.0).
// 100% WebGL2 (gl_compatibility) + Forward+ compatible (no ALPHA writes, Early-Z safe).

uniform vec4 banner_color : source_color = vec4(0.64, 0.10, 0.14, 1.0);
uniform vec4 banner_shadow : source_color = vec4(0.30, 0.04, 0.09, 1.0);
uniform vec4 emblem_color : source_color = vec4(0.92, 0.72, 0.24, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.88, 0.62, 1.0);

uniform float wind_strength : hint_range(0.0, 0.35) = 0.075;
uniform float wind_speed : hint_range(0.0, 8.0) = 2.6;
uniform float wave_freq : hint_range(1.0, 12.0) = 5.4;
uniform float rim_strength : hint_range(0.0, 1.2) = 0.34;
uniform float holo_mode : hint_range(0.0, 1.0) = 0.0;
uniform float emblem_strength : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying float v_wave;

void vertex() {
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float pin = pow(clamp(UV.y, 0.0, 1.0), 1.45);
	float phase = world_p.x * 0.82 + world_p.z * 0.68 + UV.x * 2.2;
	float w1 = sin(TIME * wind_speed + phase - UV.y * wave_freq);
	float w2 = sin(TIME * (wind_speed * 1.67) + phase * 1.35 - UV.y * (wave_freq * 1.85)) * 0.40;
	float gust = 0.76 + 0.24 * sin(TIME * 0.85 + world_p.x * 0.28 - world_p.z * 0.22);
	float wave = (w1 + w2) * gust;

	// Consistent multi-axis wind direction keeps double-sided cape shells synchronized even when merged
	vec3 wind_dir = (holo_mode > 0.5) ? vec3(0.45, 0.05, 0.88) : vec3(0.68, 0.14, 0.72);
	VERTEX += wind_dir * (wave * wind_strength * pin);

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wave = wave * pin;
}

void fragment() {
	if (holo_mode < 0.5) {
		// === SKY COLOSSEUM: Royal Crimson Tournament Cloth + Golden Crest ===
		float weave = sin(UV.x * 110.0) * sin(UV.y * 160.0) * 0.025;
		float pleat = clamp(0.50 + v_wave * 0.42 + cos(UV.x * 18.85) * 0.12, 0.0, 1.0);
		float hem_fade = smoothstep(0.55, 1.0, UV.y);

		vec3 cloth_col = mix(banner_shadow.rgb, banner_color.rgb, pleat * 0.78 + 0.22);
		cloth_col = mix(cloth_col, banner_shadow.rgb * 0.86, hem_fade * 0.28);
		cloth_col += vec3(weave);

		// Ornate double gold border & lower chevron trim
		float x_edge = min(UV.x, 1.0 - UV.x);
		float outer_pipe = 1.0 - smoothstep(0.015, 0.032, x_edge);
		float inner_trim = 1.0 - smoothstep(0.010, 0.024, abs(x_edge - 0.078));
		float hem_chev = UV.y - abs(UV.x - 0.5) * 0.18;
		float hem_band = 1.0 - smoothstep(0.014, 0.032, abs(hem_chev - 0.84));
		float hem_sub = 1.0 - smoothstep(0.008, 0.020, abs(hem_chev - 0.78));

		// Royal diamond sunburst emblem centered on upper-mid banner
		vec2 p = vec2((UV.x - 0.5) * 0.82, (UV.y - 0.37) * 1.45);
		float d_diam = abs(p.x) + abs(p.y);
		float r_c = length(p);
		float diam_outer = 1.0 - smoothstep(0.014, 0.030, abs(d_diam - 0.195));
		float diam_inner = 1.0 - smoothstep(0.010, 0.022, abs(d_diam - 0.135));
		float sun_ring = 1.0 - smoothstep(0.010, 0.024, abs(r_c - 0.072));
		float sun_core = 1.0 - smoothstep(0.024, 0.042, r_c);
		float star_cross = (1.0 - smoothstep(0.010, 0.022, min(abs(p.x), abs(p.y)))) * (1.0 - smoothstep(0.145, 0.175, d_diam));
		float spine = (1.0 - smoothstep(0.008, 0.020, abs(UV.x - 0.5)))
			* smoothstep(0.10, 0.14, UV.y)
			* (1.0 - smoothstep(0.75, 0.79, UV.y))
			* smoothstep(0.175, 0.21, d_diam);

		float gold_mask = max(max(outer_pipe * 0.85, inner_trim), max(hem_band, hem_sub * 0.72));
		float crest_mask = max(max(diam_outer, diam_inner * 0.85), max(max(sun_ring, sun_core), max(star_cross, spine * 0.78)));
		gold_mask = clamp(max(gold_mask, crest_mask) * emblem_strength, 0.0, 1.0);

		vec3 gold_col = emblem_color.rgb * mix(0.88, 1.12, pleat);
		ALBEDO = mix(cloth_col, gold_col, gold_mask);
		ROUGHNESS = mix(0.78, 0.26, gold_mask);
		METALLIC = mix(0.04, 0.68, gold_mask);
		EMISSION = gold_col * gold_mask * 0.06;
	} else {
		// === ROOFTOP RING: Cyberpunk Neon Vinyl / Holo Street Banner ===
		float scan = 0.50 + 0.50 * sin(UV.y * 88.0 + TIME * 4.8);
		float grid_x = 1.0 - smoothstep(0.02, 0.05, abs(fract(UV.x * 6.0) - 0.5));
		float grid_y = 1.0 - smoothstep(0.02, 0.05, abs(fract(UV.y * 12.0) - 0.5));
		float tech_grid = clamp(max(grid_x, grid_y), 0.0, 1.0) * 0.18;

		float x_edge = min(UV.x, 1.0 - UV.x);
		float neon_rail = 1.0 - smoothstep(0.018, 0.046, abs(x_edge - 0.065));
		float top_bar = 1.0 - smoothstep(0.02, 0.045, abs(UV.y - 0.09));
		float bot_bar = 1.0 - smoothstep(0.02, 0.045, abs(UV.y - 0.89));

		// Stylized futuristic cyber-glyph bars along vertical center
		float in_center = smoothstep(0.24, 0.28, UV.x) * (1.0 - smoothstep(0.72, 0.76, UV.x));
		float in_body = smoothstep(0.18, 0.22, UV.y) * (1.0 - smoothstep(0.78, 0.82, UV.y));
		float glyph_row = step(0.42, fract(UV.y * 7.0));
		float glyph_seg = step(0.32, fract(UV.x * 4.0 + floor(UV.y * 7.0) * 0.37));
		float glyph_mask = in_center * in_body * glyph_row * glyph_seg * emblem_strength;

		// Scrolling holographic highlight sweep
		float sweep = smoothstep(0.0, 0.14, 0.14 - abs(fract(UV.y * 0.65 - TIME * 0.35) - 0.5));
		vec3 base_vinyl = mix(banner_shadow.rgb, vec3(0.055, 0.06, 0.12), 0.55) + banner_color.rgb * (tech_grid * 0.35 + sweep * 0.12);
		float neon_primary = clamp(max(neon_rail, max(top_bar, bot_bar)), 0.0, 1.0);
		vec3 emit_col = banner_color.rgb * neon_primary * (0.95 + 0.22 * scan)
			+ emblem_color.rgb * glyph_mask * (0.72 + 0.32 * scan)
			+ banner_color.rgb * tech_grid * 0.22;

		ALBEDO = mix(base_vinyl, emblem_color.rgb, glyph_mask * 0.75);
		ALBEDO = mix(ALBEDO, banner_color.rgb, neon_primary * 0.85);
		ROUGHNESS = mix(0.46, 0.16, max(neon_primary, glyph_mask));
		METALLIC = 0.28;
		EMISSION = emit_col;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.18, 0.52, ATTENUATION);
	float band_lit = smoothstep(-0.08, 0.06, ndl) * shadow_cut;
	float band_key = smoothstep(0.40, 0.55, ndl) * shadow_cut;

	vec3 cel_shadow = (holo_mode < 0.5) ? vec3(0.42, 0.36, 0.62) : vec3(0.36, 0.38, 0.72);
	vec3 cel_mid = vec3(0.84, 0.82, 0.88);
	vec3 cel_key = vec3(1.00, 0.95, 0.88);
	vec3 cel_tint = mix(cel_shadow, cel_mid, band_lit);
	cel_tint = mix(cel_tint, cel_key, band_key);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * cel_tint;

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float rim_step = smoothstep(0.40, 0.62, fres);
	float dir_gate = smoothstep(-0.20, 0.30, ndl) * shadow_cut;
	SPECULAR_LIGHT += rim_color.rgb * (LIGHT_COLOR / PI) * rim_step * dir_gate * rim_strength;

	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec_mask = smoothstep(0.84, 0.92, ndh) * band_lit * shadow_cut * smoothstep(0.30, 0.60, METALLIC);
	SPECULAR_LIGHT += emblem_color.rgb * (LIGHT_COLOR / PI) * spec_mask * 0.46;
}
