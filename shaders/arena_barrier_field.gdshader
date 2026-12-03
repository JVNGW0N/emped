shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Translucent Martial Tournament Barrier Field Ribbon (CLOSED_ARENA South Boundary)
// Designed for 0% fighter/camera occlusion: crisp glowing anchor rail along the low stone curb,
// delicate traveling energy filament & whisper-thin diamond lattice fading cleanly to 0 at top.
// 100% WebGL2 (gl_compatibility) & Forward+ safe (zero screen/depth texture dependencies).

uniform vec4 barrier_color : source_color = vec4(0.28, 0.80, 0.96, 1.0);
uniform vec4 accent_color : source_color = vec4(0.94, 0.80, 0.44, 1.0);
uniform float band_height : hint_range(0.1, 2.0) = 0.60;
uniform float half_span : hint_range(4.0, 40.0) = 17.5;
uniform float base_alpha : hint_range(0.0, 0.35) = 0.095;
uniform float line_alpha : hint_range(0.0, 0.85) = 0.50;
uniform float pulse_speed : hint_range(0.2, 6.0) = 1.8;
uniform vec3 impact_world_pos = vec3(0.0, 0.5, 13.5);
uniform float impact_strength : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying float v_height_t;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_t = clamp((VERTEX.y / max(band_height, 0.01)) + 0.5, 0.0, 1.0);
}

void fragment() {
	float t = clamp(v_height_t, 0.0, 1.0);
	float wx = v_world_pos.x;

	// Feather-soft vertical envelope: grounded at bottom curb (t=0), completely dissolved at top (t=1)
	float top_fade = smoothstep(1.0, 0.84, t);
	float bot_weight = pow(1.0 - t, 1.35);

	// 1) Crisp golden-aqua base rail anchored along the top of the 0.30m stone curb
	float base_rail = (1.0 - smoothstep(0.0, 0.085, abs(t - 0.045)));
	float base_trim = (1.0 - smoothstep(0.0, 0.055, abs(t - 0.14))) * 0.55;

	// 2) Delicate undulating energy wave line sweeping gently across the south span
	float wave_center = 0.44 + 0.055 * sin(wx * 0.58 - TIME * pulse_speed) + 0.025 * cos(wx * 1.15 + TIME * (pulse_speed * 0.72));
	float wave_line = (1.0 - smoothstep(0.0, 0.058, abs(t - wave_center))) * 0.68;

	// 3) Subtle upper whisper rim line before full alpha fade-out
	float upper_rim = (1.0 - smoothstep(0.0, 0.045, abs(t - 0.84))) * 0.38;

	// 4) Whisper-thin diamond rune lattice concentrated near bottom half
	vec2 lattice_uv = vec2(wx * 1.35 - TIME * 0.12, t * 2.8);
	float d_a = abs(fract(lattice_uv.x + lattice_uv.y) - 0.5);
	float d_b = abs(fract(lattice_uv.x - lattice_uv.y) - 0.5);
	float diamond = max(
		1.0 - smoothstep(0.018, 0.062, d_a),
		1.0 - smoothstep(0.018, 0.062, d_b)
	);
	float scan_shimmer = 0.58 + 0.42 * sin(wx * 0.36 - TIME * (pulse_speed * 0.85));
	float lattice_mask = diamond * bot_weight * scan_shimmer * 0.28;

	// 5) Subtle brightness boost near SW/SE corner anchor pylons
	float corner_boost = smoothstep(half_span - 2.6, half_span, abs(wx));

	// 6) Optional wall-hit impact ripple pulse (idle = 0.0)
	float imp_dist = length(v_world_pos - impact_world_pos);
	float imp_ring = (1.0 - smoothstep(0.15, 0.75, abs(imp_dist - (1.0 - impact_strength) * 2.8))) * impact_strength;
	float imp_core = (1.0 - smoothstep(0.0, 1.8, imp_dist)) * impact_strength * 0.45;

	// Combine delicate tint & restrained alpha so fighters behind the boundary stay 100% readable
	float line_energy = clamp(base_rail + base_trim + wave_line + upper_rim + corner_boost * 0.32 * bot_weight, 0.0, 1.35);
	float gold_mix = clamp(base_rail * 0.52 + corner_boost * 0.35 + imp_ring * 0.45, 0.0, 0.82);
	vec3 col = mix(barrier_color.rgb, accent_color.rgb, gold_mix);
	col *= (0.95 + 0.28 * line_energy + imp_ring * 0.65);

	float alpha = (base_alpha * bot_weight + lattice_mask * 0.26 + line_energy * line_alpha) * top_fade;
	alpha += (imp_ring * 0.52 + imp_core * 0.28) * top_fade;
	alpha = clamp(alpha, 0.0, 0.56 + impact_strength * 0.24);

	ALBEDO = col;
	ALPHA = alpha;
}
