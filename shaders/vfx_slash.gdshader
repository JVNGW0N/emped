shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;

// Sumi-e Painterly Brush Slash & Live 3D Blade Ribbon Shader
// Features: ink brush erosion, crisp non-blinding hot core, attribute midtone, razor ink edge, and dry-brush split tail.
uniform vec4 core_color : source_color = vec4(0.96, 0.94, 0.88, 1.0);
uniform vec4 edge_color : source_color = vec4(0.32, 0.72, 0.88, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.88, 0.48, 0.20, 1.0);
uniform vec4 ink_color : source_color = vec4(0.06, 0.04, 0.08, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.5, 4.0) = 1.18;
uniform float scroll_speed : hint_range(0.0, 16.0) = 6.5;
uniform float trail_mode : hint_range(0.0, 1.0) = 0.0;
uniform float use_secondary : hint_range(0.0, 1.0) = 0.0;
uniform float pattern_mode : hint_range(0.0, 5.0) = 0.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_enable;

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

void fragment() {
	vec2 uv = UV;

	// Pattern-specific UV distortion & texture modulation (0=classic, 1=flame, 2=lightning_haki, 3=wind, 4=ice_prism, 5=shadow_cyber)
	float flow = uv.x * 4.2 - TIME * scroll_speed * 0.35;
	float b1 = vnoise(vec2(flow, uv.y * 22.0));
	float b2 = vnoise(vec2(uv.x * 8.5 - TIME * scroll_speed * 0.65, uv.y * 54.0 + 4.7));
	float brush = b1 * 0.60 + b2 * 0.40;
	float u_y = uv.y;
	float pat_accent = 0.0;
	float dark_vein = 0.0;

	if (pattern_mode > 0.5 && pattern_mode < 1.5) {
		// 1: FLAME tongues licking outward + swirling ember flecks
		float tongue = sin(uv.x * 26.0 - TIME * 12.0 + b1 * 5.0) * 0.085 * (1.0 - uv.y * 0.35);
		u_y = clamp(uv.y + tongue, 0.0, 1.0);
		float ember = smoothstep(0.70, 0.88, vnoise(vec2(uv.x * 22.0 - TIME * 8.0, uv.y * 14.0)));
		pat_accent = clamp((1.0 - smoothstep(0.28, 0.84, uv.y)) * 0.72 + ember * 0.75, 0.0, 1.0);
	} else if (pattern_mode >= 1.5 && pattern_mode < 2.5) {
		// 2: LIGHTNING / HAKI razor crackle zigzags + dark ink veins
		float zig = abs(fract(uv.x * 10.0 + b2 * 0.72) - 0.5) * 2.0;
		float crack = 1.0 - smoothstep(0.04, 0.18, abs(uv.y - (0.36 + zig * 0.48)));
		pat_accent = crack * 1.1;
		dark_vein = smoothstep(0.58, 0.80, vnoise(vec2(uv.x * 16.0 - TIME * 10.0, uv.y * 10.0))) * 0.78;
	} else if (pattern_mode >= 2.5 && pattern_mode < 3.5) {
		// 3: WIND BLADE razor supersonic air-shear ribbons
		float s_rib = sin(uv.y * 40.0 + uv.x * 9.0 - TIME * 15.0) * 0.5 + 0.5;
		brush = mix(brush, smoothstep(0.25, 0.85, s_rib), 0.58);
		pat_accent = smoothstep(0.60, 0.88, s_rib) * (1.0 - uv.y * 0.25);
	} else if (pattern_mode >= 3.5 && pattern_mode < 4.5) {
		// 4: ICE PRISM jagged crystalline fracture facets
		float fac = abs(fract(uv.x * 12.0 - uv.y * 3.0) - 0.5) * 2.0;
		float fac_b = abs(fract(uv.x * 7.0 + uv.y * 4.0) - 0.5) * 2.0;
		float cryst = smoothstep(0.58, 0.90, max(fac, fac_b));
		pat_accent = cryst;
		brush = mix(brush, cryst, 0.52);
	} else if (pattern_mode >= 4.5) {
		// 5: SHADOW CYBER stepped digital chevron + obsidian shadow core
		float step_x = floor(uv.x * 18.0) / 18.0;
		float chevr = abs(fract(step_x * 6.0 + uv.y * 2.4) - 0.5) * 2.0;
		pat_accent = smoothstep(0.64, 0.88, chevr);
		dark_vein = smoothstep(0.16, 0.56, 1.0 - uv.y) * 0.82;
	}

	if (use_vfx_tex > 0.5) {
		vec2 tex_uv = vec2(mix(abs(uv.x - 0.5) * 1.85, (1.0 - uv.x) * 0.92, trail_mode), mix(0.84, 0.16, u_y));
		vec4 tex_s = texture(vfx_tex, clamp(tex_uv, vec2(0.0), vec2(1.0)));
		brush = mix(brush, tex_s.a, mix(0.60, 0.28, trail_mode));
	}

	// Longitudinal mask: symmetric horns in arc mode (0), razor leading edge + tapered tail in live ribbon mode (1)
	float arc_u = pow(clamp(sin(uv.x * 3.14159265), 0.0, 1.0), 0.65);
	float live_u = pow(clamp(uv.x, 0.0, 1.0), 0.68) * smoothstep(1.0, 0.96, uv.x * 0.999);
	float u_mask = mix(arc_u, live_u, trail_mode);

	// Tail brush split (crisp dry-brush cel breakup toward trailing tail — zero blurry haze)
	float tail_frac = mix(clamp(1.0 - sin(uv.x * 3.14159265), 0.0, 1.0), clamp(1.0 - uv.x, 0.0, 1.0), trail_mode);
	float erode_lvl = tail_frac * mix(0.74, 0.42, trail_mode) + progress * 0.88;
	float bristle_cut = smoothstep(erode_lvl - 0.06, erode_lvl + 0.06, brush + 0.30 * (1.0 - tail_frac));

	// Cross-blade profile (UV.y = 0 inner wake -> UV.y = 1 outer razor cutting edge)
	float outer_clip = 1.0 - smoothstep(0.955, 0.992, u_y + (brush - 0.5) * 0.03);
	float inner_cut = 0.08 + tail_frac * 0.24;
	float inner_fade = smoothstep(inner_cut - 0.03, inner_cut + 0.08, u_y + (b1 - 0.5) * 0.09);
	float blade_shape = outer_clip * inner_fade * u_mask;

	// Anime 3-tone cel banding: deep ink outline -> vivid 2-tone cel body -> sharp bright cutting edge
	float band_t = u_y + (brush - 0.5) * 0.14 + pat_accent * 0.24;
	float cel_mid = smoothstep(0.38, 0.46, band_t);
	float core_band = smoothstep(0.68, 0.76, band_t) * (1.0 - smoothstep(0.87, 0.91, u_y));
	float outer_ink = smoothstep(0.86, 0.91, u_y) * outer_clip;
	float inner_ink = smoothstep(inner_cut - 0.02, inner_cut + 0.04, u_y + (b1 - 0.5) * 0.09)
		* (1.0 - smoothstep(inner_cut + 0.06, inner_cut + 0.13, u_y + (b1 - 0.5) * 0.09)) * 0.72 * u_mask;
	float ink_mask = clamp(max(outer_ink * 0.95, max(inner_ink, dark_vein * 0.82)), 0.0, 1.0);

	float safe_i = clamp(intensity, 0.5, 1.18);
	vec3 sec_rgb = mix(edge_color.rgb * 0.62, secondary_color.rgb, use_secondary);
	vec3 cel_body = mix(sec_rgb, edge_color.rgb * safe_i, cel_mid);
	vec3 hot_core = mix(edge_color.rgb, core_color.rgb, mix(0.76, 0.62, use_secondary)) * (safe_i * 1.04);
	vec3 col = mix(cel_body, hot_core, clamp(max(core_band, pat_accent * 0.52) * (1.0 - tail_frac * 0.30), 0.0, 1.0));
	col = mix(col, ink_color.rgb, ink_mask * 0.94);

	float life_fade = 1.0 - smoothstep(0.45, 1.0, progress);
	float alpha_raw = blade_shape * bristle_cut * life_fade;
	ALBEDO = col;
	ALPHA = clamp(smoothstep(0.14, 0.32, alpha_raw) * 0.94 * life_fade, 0.0, 0.95);
}
