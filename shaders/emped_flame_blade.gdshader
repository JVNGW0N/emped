shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Flame Blade, Wing Feather Tip & Demon Mane Shader
// Supports both blazing chakra flame blades (Totsuka Sword, Susanoo Wings)
// and dark-smoke cursed flames (Nightbringer Yasuo sword trail & fiery mane).

uniform vec4 outer_color : source_color = vec4(0.910, 0.329, 0.071, 0.92);
uniform vec4 inner_color : source_color = vec4(1.000, 0.914, 0.600, 1.00);
uniform vec4 dark_smoke_color : source_color = vec4(0.078, 0.059, 0.071, 0.85);
uniform float emission_boost : hint_range(0.5, 5.0) = 1.68;
uniform float smoke_core_mix : hint_range(0.0, 1.0) = 0.0;
uniform float wave_amp : hint_range(0.0, 0.25) = 0.055;
uniform float wave_speed : hint_range(0.0, 16.0) = 8.5;
uniform vec2 scroll_speed = vec2(0.12, -1.65);
uniform float core_width : hint_range(0.05, 0.5) = 0.20;
uniform float edge_dissolve : hint_range(0.0, 1.0) = 0.35;
uniform float base_alpha : hint_range(0.1, 1.0) = 0.92;
uniform sampler2D noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_noise_tex : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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
	float tip_w = pow(clamp(UV.y, 0.0, 1.0), 1.25);
	float wag = sin(TIME * wave_speed + UV.y * 6.5 + UV.x * 3.0) * wave_amp * tip_w;
	VERTEX.x += wag;
	VERTEX.y += cos(TIME * (wave_speed * 0.82) + UV.y * 5.0) * wave_amp * 0.45 * tip_w;
}

void fragment() {
	vec2 uv1 = UV * vec2(2.6, 2.2) + TIME * scroll_speed;
	vec2 uv2 = UV * vec2(5.2, 4.4) + TIME * scroll_speed * 1.55 + vec2(2.3, 5.1);
	float n;
	if (use_noise_tex > 0.5) {
		vec3 fn1 = texture(noise_tex, UV * vec2(1.4, 1.2) + TIME * scroll_speed * 0.45).rgb;
		vec3 fn2 = texture(noise_tex, UV * vec2(2.8, 2.4) + TIME * scroll_speed * 0.8 + vec2(fn1.b * 0.16, 0.0)).rgb;
		n = mix(fn1.r, fn2.g, 0.45);
	} else {
		n = mix(vnoise(uv1), vnoise(uv2), 0.45);
	}

	float center_dist = abs(UV.x - 0.5) * 2.0; // 0 at spine, 1 at edge
	float one_m_nv = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = one_m_nv * one_m_nv;

	// Jagged fire silhouette cutout along edges & tip (sharp flame tongues!)
	float tongue = sin(UV.y * 22.0 + TIME * scroll_speed.y * 3.5) * 0.16;
	float tip_fade = 1.0 - smoothstep(0.68, 1.0, UV.y + (n - 0.5) * edge_dissolve * 0.55);
	float edge_cut = 1.0 - smoothstep(0.68 - edge_dissolve * 0.45, 0.96, center_dist + (0.5 - n) * 0.62 + tongue * (1.0 - UV.y * 0.3));

	float core_mask = 1.0 - smoothstep(core_width * 0.55, core_width * 1.45, center_dist + (n - 0.5) * 0.16);
	float flame_band = smoothstep(0.24, 0.78, n + (1.0 - center_dist) * 0.32);

	float boost = clamp(emission_boost, 0.5, 2.05);
	vec3 fire_col = mix(outer_color.rgb * 1.02, inner_color.rgb * boost, clamp(core_mask * 0.78 + fres * 0.22, 0.0, 1.0));
	// Dark demon-smoke inner body with fiery rim (for Nightbringer sword/mane when smoke_core_mix > 0)
	vec3 smoke_col = mix(dark_smoke_color.rgb, outer_color.rgb * boost * 0.92, smoothstep(0.32, 0.85, fres + n * 0.45 + core_mask * 0.35));
	vec3 col = mix(fire_col, smoke_col, smoke_core_mix);

	float alpha = clamp(edge_cut * tip_fade * base_alpha * (0.82 + 0.18 * flame_band), 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
