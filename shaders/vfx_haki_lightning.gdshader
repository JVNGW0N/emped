shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// One Piece Conqueror's Haki Ink Lightning: pure solid black core + blazing neon crimson/magenta rim!
uniform vec4 core_color : source_color = vec4(0.02, 0.0, 0.03, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.20, 0.32, 1.0);
uniform float rim_intensity : hint_range(1.0, 8.0) = 4.2;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed : hint_range(0.0, 100.0) = 1.0;
uniform float crackle_fps : hint_range(8.0, 40.0) = 22.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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

void fragment() {
	// UV.x runs along the bolt [0..1], UV.y runs across ribbon width [0..1]
	float step_t = floor(TIME * crackle_fps) + seed;
	float u = UV.x;

	// Jagged anime lightning centerline offset + thickness modulation
	float zig1 = (vnoise(vec2(u * 10.0, step_t * 0.73)) - 0.5) * 0.34;
	float zig2 = (vnoise(vec2(u * 26.0, step_t * 1.91)) - 0.5) * 0.16;
	float center_y = 0.5 + (zig1 + zig2) * sin(u * 3.14159265);

	// Distance from jagged bolt centerline (0 at center, 1 at ribbon edge)
	float dist = abs(UV.y - center_y) * 2.0;

	// Sharp needle-tapered ends with thick aggressive midsection
	float tip_taper = pow(clamp(sin(u * 3.14159265), 0.0, 1.0), 0.42);
	float pulse_w = 0.82 + 0.26 * vnoise(vec2(u * 14.0, step_t * 0.51));
	float shrink = 1.0 - smoothstep(0.45, 1.0, progress) * 0.85;

	float outer_w = 0.88 * tip_taper * pulse_w * shrink;
	float core_w = 0.52 * tip_taper * pulse_w * shrink;

	// Crisp hard ink edges (zero mushy blur!)
	float outer_mask = 1.0 - smoothstep(outer_w - 0.04, outer_w + 0.02, dist);
	float core_mask = 1.0 - smoothstep(core_w - 0.035, core_w + 0.02, dist);

	// Snap-break fragmentation along length near end of lifetime
	float break_noise = vnoise(vec2(u * 12.0 + seed * 1.7, 2.5));
	float break_mask = 1.0 - smoothstep(0.55, 1.0, progress * 1.15 - break_noise * 0.45);

	// Pure solid black ink core + blazing HDR crimson/magenta rim (~vec3(4.2, 0.12, 0.35))
	vec3 blazing_rim = max(rim_color.rgb * rim_intensity, vec3(0.0));
	// Keep explicit magenta-crimson kick on default red-crimson tint
	vec3 col = mix(blazing_rim, core_color.rgb, core_mask);

	float alpha = clamp(outer_mask * break_mask * (1.0 - smoothstep(0.86, 1.0, progress)), 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
