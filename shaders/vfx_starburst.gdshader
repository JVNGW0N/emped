shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// GetAmped Billboard 8-Point Crisp Polar Starburst Hit Flare
// Blazing white core + vivid primary_color spikes + crisp black ink outer edge!
uniform vec4 primary_color : source_color = vec4(1.0, 0.78, 0.16, 1.0);
uniform vec4 ink_color : source_color = vec4(0.02, 0.02, 0.04, 1.0);
uniform float intensity : hint_range(1.0, 6.0) = 1.85;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin_angle : hint_range(-6.283185, 6.283185) = 0.0;

void vertex() {
	// Camera-facing billboard preserving object scale + Z-axis spin (WebGL2 gl_compatibility safe)
	float c = cos(spin_angle);
	float s = sin(spin_angle);
	vec3 v = VERTEX;
	VERTEX = vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);

	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float sz = length(MODEL_MATRIX[2].xyz);
	mat4 bb = mat4(
		INV_VIEW_MATRIX[0] * sx,
		INV_VIEW_MATRIX[1] * sy,
		INV_VIEW_MATRIX[2] * sz,
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	// 8 sharp spikes: 4 long primary spikes + 4 snappy secondary diagonal spikes
	float spikes8 = pow(abs(cos(ang * 4.0)), 2.4);
	float long_alt = 0.68 + 0.32 * pow(abs(cos(ang * 2.0)), 1.6);

	// Snappy GetAmped anime impact curve: pops out wide, spikes sharpen as progress -> 1
	float pop = mix(0.88, 1.0, smoothstep(0.0, 0.22, progress)) * (1.0 - smoothstep(0.55, 1.0, progress) * 0.45);
	float inner_pinch = mix(0.26, 0.09, progress);
	float star_r = mix(inner_pinch, 0.90 * long_alt, spikes8) * pop;

	// Crisp 3-layer comic/arcade cutout:
	// 1) Crisp black ink outer border
	float ink_r = star_r + 0.075 * pop;
	float ink_mask = 1.0 - smoothstep(ink_r - 0.022, ink_r + 0.015, r);

	// 2) Vivid primary_color spikes
	float color_mask = 1.0 - smoothstep(star_r - 0.022, star_r + 0.015, r);

	// 3) Vivid tinted core (keeps color identity instead of washing out)
	float core_r = star_r * 0.40;
	float core_mask = 1.0 - smoothstep(core_r - 0.022, core_r + 0.015, r);

	// Hollow-out punch near final frame for snappy GetAmped vanish
	float hole_r = smoothstep(0.42, 1.0, progress) * 0.52;
	float hole_mask = smoothstep(hole_r - 0.02, hole_r + 0.02, r);

	float safe_i = clamp(intensity, 0.8, 2.2);
	vec3 hot_white = mix(primary_color.rgb, vec3(1.0, 0.99, 0.95), 0.68) * (safe_i * 1.08);
	vec3 vivid_spike = primary_color.rgb * safe_i;

	vec3 col = mix(ink_color.rgb, vivid_spike, color_mask);
	col = mix(col, hot_white, core_mask);

	float alpha = clamp(ink_mask * hole_mask * (1.0 - smoothstep(0.82, 1.0, progress)), 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
