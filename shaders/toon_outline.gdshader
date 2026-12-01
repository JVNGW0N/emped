shader_type spatial;
render_mode cull_front, unshaded;

// Refined Anime Ink Outline v2:
// - Warm dark ink charcoal instead of muddy pure black
// - Camera-distance & object-scale adaptive outline width so closeups stay razor-sharp
//   (no thick black blobs on fingers/eyes) while combat zoom preserves crisp silhouette

uniform vec4 outline_color : source_color = vec4(0.06, 0.045, 0.085, 1.0);
uniform float outline_width : hint_range(0.0, 0.06) = 0.024;
uniform float distance_scale_strength : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	float cam_dist = length(cam_pos - world_pos);
	// Mid-range combat reference ~14m; closeups (2-5m) tighten cleanly to ~0.22-0.42x
	float raw_scale = clamp(pow(cam_dist / 14.0, 0.72), 0.22, 1.32);
	float dist_scale = mix(1.0, raw_scale, distance_scale_strength);
	// Normalize against object scale so colossal awakenings do not inflate outlines in local space
	float obj_scale = clamp((length(MODEL_MATRIX[0].xyz) + length(MODEL_MATRIX[1].xyz) + length(MODEL_MATRIX[2].xyz)) * 0.333333, 0.35, 4.0);
	float adapted_width = (outline_width * 0.78 * dist_scale) / obj_scale;
	VERTEX += normalize(NORMAL) * adapted_width;
}

void fragment() {
	// Gently lift near-black legacy caller colors into warm dark ink charcoal (#0F0B16 linear)
	vec3 warm_charcoal = vec3(0.0049, 0.0035, 0.0080);
	float near_black = 1.0 - smoothstep(0.003, 0.020, dot(outline_color.rgb, vec3(0.333333)));
	ALBEDO = mix(outline_color.rgb, max(outline_color.rgb, warm_charcoal), near_black);
}
