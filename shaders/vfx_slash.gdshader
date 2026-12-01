shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;

// Sumi-e Painterly Brush Slash & Live 3D Blade Ribbon Shader
// Features: ink brush erosion, crisp non-blinding hot core, attribute midtone, razor ink edge, and dry-brush split tail.
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.92, 1.0);
uniform vec4 edge_color : source_color = vec4(0.25, 0.85, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.06, 0.04, 0.08, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.5, 4.0) = 1.62;
uniform float scroll_speed : hint_range(0.0, 16.0) = 6.5;
uniform float trail_mode : hint_range(0.0, 1.0) = 0.0;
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

	// Anisotropic sumi-e brush bristle streaks running along UV.x
	float flow = uv.x * 4.2 - TIME * scroll_speed * 0.35;
	float b1 = vnoise(vec2(flow, uv.y * 22.0));
	float b2 = vnoise(vec2(uv.x * 8.5 - TIME * scroll_speed * 0.65, uv.y * 54.0 + 4.7));
	float brush = b1 * 0.60 + b2 * 0.40;

	if (use_vfx_tex > 0.5) {
		vec2 tex_uv = vec2(mix(abs(uv.x - 0.5) * 1.85, (1.0 - uv.x) * 0.92, trail_mode), mix(0.84, 0.16, uv.y));
		vec4 tex_s = texture(vfx_tex, clamp(tex_uv, vec2(0.0), vec2(1.0)));
		brush = mix(brush, tex_s.a, mix(0.60, 0.28, trail_mode));
	}

	// Longitudinal mask: symmetric horns in arc mode (0), razor leading edge + tapered tail in live ribbon mode (1)
	float arc_u = pow(clamp(sin(uv.x * 3.14159265), 0.0, 1.0), 0.65);
	float live_u = pow(clamp(uv.x, 0.0, 1.0), 0.68) * smoothstep(1.0, 0.96, uv.x * 0.999);
	float u_mask = mix(arc_u, live_u, trail_mode);

	// Tail brush split (dry-brush bristle breakup toward trailing tail without slicing ribbon into stripes)
	float tail_frac = mix(clamp(1.0 - sin(uv.x * 3.14159265), 0.0, 1.0), clamp(1.0 - uv.x, 0.0, 1.0), trail_mode);
	float erode_lvl = tail_frac * mix(0.76, 0.44, trail_mode) + progress * 0.85;
	float bristle_cut = smoothstep(erode_lvl - 0.18, erode_lvl + 0.18, brush + 0.28 * (1.0 - tail_frac));

	// Cross-blade profile (UV.y = 0 inner wake -> UV.y = 1 outer razor cutting edge)
	float outer_clip = 1.0 - smoothstep(0.92, 0.99, uv.y + (brush - 0.5) * 0.04);
	float inner_fade = smoothstep(0.04 + tail_frac * 0.22, 0.44 + tail_frac * 0.16, uv.y + (b1 - 0.5) * 0.12);
	float blade_shape = outer_clip * inner_fade * u_mask;

	// Crisp white core just inside outer cutting edge + vivid attribute midtone + thin sumi-e ink outline
	float core_band = smoothstep(0.58, 0.82, uv.y + (brush - 0.5) * 0.10) * (1.0 - smoothstep(0.90, 0.96, uv.y));
	float outer_ink = smoothstep(0.90, 0.96, uv.y) * outer_clip * 0.78;
	float inner_ink = smoothstep(0.06, 0.14, uv.y) * (1.0 - smoothstep(0.16, 0.26, uv.y)) * 0.22 * u_mask;
	float ink_mask = clamp(max(outer_ink, inner_ink), 0.0, 1.0);

	float safe_i = clamp(intensity, 0.5, 1.88);
	vec3 mid_col = mix(edge_color.rgb * 0.86, edge_color.rgb * safe_i, smoothstep(0.22, 0.78, uv.y + brush * 0.22));
	vec3 hot_core = mix(edge_color.rgb, core_color.rgb, 0.76) * (safe_i * 1.12);
	vec3 col = mix(mid_col, hot_core, clamp(core_band * (1.0 - tail_frac * 0.38), 0.0, 1.0));
	col = mix(col, ink_color.rgb, ink_mask * 0.88);

	float life_fade = 1.0 - smoothstep(0.32, 1.0, progress);
	ALBEDO = col;
	ALPHA = clamp(blade_shape * bristle_cut * life_fade * 1.28, 0.0, 0.92);
}
