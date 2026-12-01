shader_type canvas_item;
render_mode blend_mix, unshaded;

// Naruto Storm 2-frame impact flash + radial manga speedlines (100% WebGL2 gl_compatibility safe)
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float flash_alpha : hint_range(0.0, 1.0) = 0.0;
uniform int impact_mode : hint_range(0, 2) = 0;
uniform float speedline_alpha : hint_range(0.0, 1.0) = 0.0;
uniform vec4 accent_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	if (flash_alpha <= 0.001 && speedline_alpha <= 0.001) {
		COLOR = vec4(0.0);
	} else {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	// Normalize roughly for 16:9 widescreen radial symmetry
	vec2 p_rad = vec2(p.x * 1.15, p.y);
	float r = length(p_rad);
	float ang = atan(p_rad.y, p_rad.x);

	// 1) Impact Frame (0 = monochrome manga ink, 1 = inverted negative, 2 = blazing accent flash)
	vec3 impact_col = vec3(1.0);
	if (flash_alpha > 0.001) {
		vec3 scr = texture(screen_tex, SCREEN_UV).rgb;
		float luma = dot(scr, vec3(0.299, 0.587, 0.114));
		float burst_noise = hash11(floor((ang + 3.14159265) * 28.0) + floor(TIME * 30.0) * 17.0);
		float radial_boost = smoothstep(0.45, 1.15, r) * (burst_noise * 0.32);

		if (impact_mode == 1) {
			// Inverted high-contrast negative frame (classic Storm / One Piece heavy impact!)
			vec3 inv = vec3(1.0) - scr;
			float inv_luma = dot(inv, vec3(0.299, 0.587, 0.114));
			float crisp = smoothstep(0.28, 0.62, inv_luma + radial_boost * 0.45);
			vec3 dark_ink = vec3(0.02, 0.01, 0.04);
			vec3 hot_tint = mix(vec3(1.0, 0.99, 0.96), accent_color.rgb * 1.35, 0.42);
			impact_col = mix(dark_ink, hot_tint, crisp);
			// Blend a sliver of inverted chromatic silhouette so character pose stays razor-readable
			impact_col = mix(impact_col, inv * 1.25, 0.25);
		} else if (impact_mode == 2) {
			// Blazing accent flash with dark manga vignette spikes
			float edge_ink = smoothstep(0.72, 1.18, r + burst_noise * 0.28);
			impact_col = mix(mix(vec3(1.0), accent_color.rgb, 0.55), vec3(0.03, 0.02, 0.05), edge_ink * 0.65);
		} else {
			// Mode 0: Stark monochrome B&W + accent anime impact silhouette
			float thresh = 0.40 - radial_boost * 0.35;
			float bw = smoothstep(thresh - 0.05, thresh + 0.05, luma);
			vec3 ink_dark = vec3(0.02, 0.02, 0.04);
			vec3 ink_lit = mix(vec3(1.0, 0.99, 0.97), accent_color.rgb, 0.32);
			impact_col = mix(ink_dark, ink_lit, bw);
		}
	}

	// 2) Radial Manga Speedlines around screen edges (snapped to 24fps anime cadence)
	float line_a = 0.0;
	vec3 line_col = vec3(1.0);
	if (speedline_alpha > 0.001 && r > 0.52) {
		float step_t = floor(TIME * 24.0);
		float norm_a = (ang + 3.14159265) * 0.15915494;

		// Primary bold spikes (48 sectors)
		float seg1 = floor(norm_a * 48.0);
		float frac1 = fract(norm_a * 48.0);
		float h1 = hash11(seg1 + step_t * 13.7);
		float reach1 = mix(0.58, 1.04, h1);
		float width1 = mix(0.10, 0.38, hash11(seg1 * 3.1 + step_t * 7.3));
		float spike1 = smoothstep(reach1, reach1 + 0.16, r) * (1.0 - smoothstep(width1 * 0.5, width1 * 0.5 + 0.12, abs(frac1 - 0.5)));

		// Secondary razor needle streaks (96 sectors)
		float seg2 = floor(norm_a * 96.0);
		float frac2 = fract(norm_a * 96.0);
		float h2 = hash11(seg2 * 2.3 + step_t * 29.1);
		float reach2 = mix(0.64, 1.12, h2);
		float spike2 = smoothstep(reach2, reach2 + 0.12, r) * (1.0 - smoothstep(0.14, 0.24, abs(frac2 - 0.5)));

		// Keep center action clear, intensify along frame perimeter
		float center_clear = smoothstep(0.52, 0.88, r);
		float bright_mask = clamp((spike1 * 0.92 + spike2 * 0.72) * center_clear, 0.0, 1.0);

		// Alternating dark ink speedlines right beside bright streaks for manga pop
		float ink_seg = floor(norm_a * 64.0);
		float ink_frac = fract(norm_a * 64.0);
		float ink_h = hash11(ink_seg * 5.7 + step_t * 19.3);
		float ink_reach = mix(0.72, 1.15, ink_h);
		float ink_mask = smoothstep(ink_reach, ink_reach + 0.12, r) * (1.0 - smoothstep(0.08, 0.16, abs(ink_frac - 0.5))) * center_clear;

		float combined = clamp(max(bright_mask, ink_mask * 0.85), 0.0, 1.0);
		vec3 streak_tint = mix(vec3(1.0, 0.99, 0.95), accent_color.rgb, 0.45);
		line_col = mix(vec3(0.03, 0.02, 0.05), streak_tint, smoothstep(0.25, 0.55, bright_mask));
		line_a = combined * speedline_alpha;
	}

	// Exact Porter-Duff "over" compositing: speedlines over impact flash over framebuffer
	float out_a = line_a + flash_alpha * (1.0 - line_a);
	vec3 out_rgb = vec3(0.0);
	if (out_a > 0.0001) {
		out_rgb = (line_col * line_a + impact_col * flash_alpha * (1.0 - line_a)) / out_a;
	}
	COLOR = vec4(out_rgb, clamp(out_a, 0.0, 1.0));
	}
}
