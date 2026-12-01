shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 0.46, 0.10, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.90, 0.36, 1.0);
uniform float base_alpha : hint_range(0.05, 1.0) = 0.72;
uniform float rim_power : hint_range(0.5, 6.0) = 2.0;
uniform float pulse_speed : hint_range(0.0, 12.0) = 3.6;
uniform float scroll_speed : hint_range(-8.0, 8.0) = 1.8;
uniform float emission_boost : hint_range(0.5, 4.0) = 1.65;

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
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), rim_power);
	vec2 uv_flow = UV * vec2(4.0, 5.0) + vec2(0.0, -TIME * scroll_speed);
	float n = vnoise(uv_flow) * 0.65 + vnoise(uv_flow * 2.1 + vec2(3.1, -TIME * scroll_speed * 0.7)) * 0.35;
	float pulse = 0.90 + 0.10 * sin(TIME * pulse_speed + UV.y * 6.28);
	// Cel-stepped anime energy band that preserves rich color saturation under ACES tonemapping!
	float rim_band = smoothstep(0.42, 0.78, fres * 0.85 + n * 0.35);
	float flame_streak = smoothstep(0.35, 0.75, n);
	vec3 rich_core = core_color.rgb * mix(0.78, 1.12, flame_streak);
	vec3 edge_hi = mix(core_color.rgb, rim_color.rgb, 0.58) * (0.95 + clamp(emission_boost, 0.5, 2.6) * 0.18);
	ALBEDO = mix(rich_core, edge_hi, rim_band) * pulse;
	ALPHA = clamp(base_alpha * (0.58 + 0.42 * max(rim_band, flame_streak)), 0.0, 0.94);
}
