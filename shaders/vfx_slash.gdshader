shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.92, 1.0);
uniform vec4 edge_color : source_color = vec4(0.25, 0.85, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.5, 8.0) = 3.8;
uniform float scroll_speed : hint_range(0.0, 12.0) = 4.5;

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
	// Sharp leading slash blade + torn noisy trailing dissolution!
	vec2 uv = UV;
	float n1 = vnoise(vec2(uv.x * 9.0 - TIME * scroll_speed, uv.y * 4.5));
	float n2 = vnoise(vec2(uv.x * 18.0 - TIME * scroll_speed * 1.7, uv.y * 10.0));
	float n = n1 * 0.65 + n2 * 0.35;

	float width_mask = sin(uv.x * 3.14159265);
	float edge_sharp = smoothstep(0.0, 0.22, uv.y) * smoothstep(1.0, 0.18, uv.y);
	float slash_shape = width_mask * edge_sharp;

	// Dissolve along trail as progress goes 0 -> 1
	float dissolve = smoothstep(progress * 1.15 - 0.15, progress * 1.15 + 0.22, slash_shape + n * 0.45);
	float core_mask = smoothstep(0.42, 0.85, slash_shape + n * 0.18);

	vec3 col = mix(edge_color.rgb, core_color.rgb, core_mask) * intensity;
	ALBEDO = col;
	ALPHA = clamp(dissolve * (1.0 - progress * 0.85) * width_mask * 1.6, 0.0, 1.0);
}

