shader_type canvas_item;
render_mode blend_mix, unshaded;

// One Piece Wano / Jujutsu Kaisen Style 1-2 Frame High-Contrast B&W Impact Frame + Radial Speedlines
// 100% WebGL2 gl_compatibility safe.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float flash_alpha : hint_range(0.0, 1.0) = 0.0;
uniform int impact_mode : hint_range(0, 2) = 0;
uniform float speedline_alpha : hint_range(0.0, 1.0) = 0.0;
uniform vec4 accent_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 focus_uv = vec2(0.5, 0.5);
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_disable;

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
		vec2 p = (UV - focus_uv) * 2.0;
		vec2 p_rad = vec2(p.x * 1.22, p.y);
		float r = length(p_rad);
		float ang = atan(p_rad.y, p_rad.x);
		float norm_a = (ang + 3.14159265) * 0.15915494;
		float step_t = floor(TIME * 24.0);

		// Tapered Wano-style radial ink spikes converging toward impact focus
		float sec_i = floor(norm_a * 56.0);
		float frac_i = abs(fract(norm_a * 56.0) - 0.5) * 2.0;
		float ink_reach = mix(0.32, 0.92, hash11(sec_i * 7.1 + step_t * 13.7));
		float ink_w = mix(0.06, 0.52, smoothstep(ink_reach, 1.25, r));
		float radial_ink_spike = (1.0 - smoothstep(ink_w * 0.65, ink_w + 0.08, frac_i)) * smoothstep(ink_reach, ink_reach + 0.10, r);

		// 1) Impact Frame (0 = stark Wano B&W ink + edge glint, 1 = inverted Black-Flash negative, 2 = accent flash)
		vec3 impact_col = vec3(1.0);
		if (flash_alpha > 0.001) {
			vec3 scr = texture(screen_tex, SCREEN_UV).rgb;
			// Crisp 4-tap contrast edge detector so fighter silhouettes snap to razor ink lines!
			vec2 px = SCREEN_PIXEL_SIZE * 2.0;
			float l_c = dot(scr, vec3(0.299, 0.587, 0.114));
			float l_r = dot(texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb, vec3(0.299, 0.587, 0.114));
			float l_u = dot(texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb, vec3(0.299, 0.587, 0.114));
			float edge = smoothstep(0.06, 0.22, abs(l_c - l_r) + abs(l_c - l_u));

			float burst_noise = hash11(floor(norm_a * 72.0) + step_t * 17.0);
			float radial_push = smoothstep(0.28, 1.05, r) * (burst_noise * 0.36);

			vec3 ink_black = vec3(0.015, 0.012, 0.028);
			vec3 paper_white = vec3(0.99, 0.985, 0.96);

			if (impact_mode == 1) {
				// Inverted high-contrast negative frame (Jujutsu Kaisen Black Flash / One Piece Haoshoku)
				float inv_l = 1.0 - l_c;
				float bw = smoothstep(0.42, 0.50, inv_l + radial_push * 0.35 - radial_ink_spike * 0.45);
				vec3 hot_accent = mix(paper_white, accent_color.rgb * 1.25, 0.42);
				impact_col = mix(ink_black, hot_accent, bw);
				impact_col = mix(impact_col, mix(paper_white, accent_color.rgb, 0.72), edge * 0.65);
			} else if (impact_mode == 2) {
				float edge_dark = smoothstep(0.55, 1.15, r + radial_ink_spike * 0.45);
				impact_col = mix(mix(paper_white, accent_color.rgb, 0.48), ink_black, edge_dark * 0.75);
				impact_col = mix(impact_col, paper_white, edge * 0.55);
			} else {
				// Mode 0: Stark monochrome manga ink frame + crisp accent silhouette rim
				float thresh = 0.46 - radial_push * 0.25 + radial_ink_spike * 0.38;
				float bw = smoothstep(thresh - 0.04, thresh + 0.04, l_c);
				impact_col = mix(ink_black, paper_white, bw);
				impact_col = mix(impact_col, mix(ink_black, accent_color.rgb, 0.85), edge * 0.52);
			}
		}

		// 2) Radial Manga Speedlines (sharp perimeter concentration streaks at 24fps cadence)
		float line_a = 0.0;
		vec3 line_col = vec3(1.0);
		if (speedline_alpha > 0.001 && r > 0.46) {
			float seg1 = floor(norm_a * 52.0);
			float frac1 = abs(fract(norm_a * 52.0) - 0.5) * 2.0;
			float reach1 = mix(0.52, 0.98, hash11(seg1 + step_t * 13.7));
			float width1 = mix(0.04, 0.32, smoothstep(reach1, 1.25, r)) * mix(0.55, 1.15, hash11(seg1 * 3.1 + step_t * 7.3));
			float spike1 = smoothstep(reach1, reach1 + 0.12, r) * (1.0 - smoothstep(width1 * 0.6, width1 + 0.08, frac1));

			float seg2 = floor(norm_a * 104.0);
			float frac2 = abs(fract(norm_a * 104.0) - 0.5) * 2.0;
			float reach2 = mix(0.60, 1.06, hash11(seg2 * 2.3 + step_t * 29.1));
			float spike2 = smoothstep(reach2, reach2 + 0.10, r) * (1.0 - smoothstep(0.08, 0.22, frac2));

			float center_clear = smoothstep(0.46, 0.86, r);
			float bright_mask = clamp((spike1 * 0.92 + spike2 * 0.72) * center_clear, 0.0, 1.0);
			float ink_mask = clamp(radial_ink_spike * center_clear * 0.92, 0.0, 1.0);

			if (use_vfx_tex > 0.5) {
				float tex_sl = texture(vfx_tex, UV).a;
				ink_mask = clamp(max(ink_mask, tex_sl * center_clear * 0.88), 0.0, 1.0);
			}

			float combined = clamp(max(bright_mask, ink_mask), 0.0, 1.0);
			vec3 streak_tint = mix(vec3(1.0, 0.99, 0.96), accent_color.rgb, 0.42);
			line_col = mix(vec3(0.02, 0.015, 0.04), streak_tint, smoothstep(0.22, 0.52, bright_mask));
			line_a = combined * speedline_alpha;
		}

		float out_a = line_a + flash_alpha * (1.0 - line_a);
		vec3 out_rgb = vec3(0.0);
		if (out_a > 0.0001) {
			out_rgb = (line_col * line_a + impact_col * flash_alpha * (1.0 - line_a)) / out_a;
		}
		COLOR = vec4(out_rgb, clamp(out_a, 0.0, 1.0));
	}
}
