shader_type spatial;
render_mode cull_front, unshaded;

// Anime Color-Linked Ink Outline v3:
// - Warm color-linked deep ink (sepia brown on skin, deep indigo on cool/light cloth, deep burgundy on reds)
// - Region-aware per-vertex ink tint on segmented base_fighter.glb when use_region_palette > 0.5
// - Camera-distance & object-scale adaptive outline width so closeups stay razor-sharp

uniform vec4 outline_color : source_color = vec4(0.10, 0.11, 0.22, 1.0);
uniform vec4 skin_outline_color : source_color = vec4(0.24, 0.12, 0.10, 1.0);
uniform vec4 surface_albedo_hint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float albedo_blend : hint_range(0.0, 0.65) = 0.0;
uniform float outline_width : hint_range(0.0, 0.06) = 0.020;
uniform float distance_scale_strength : hint_range(0.0, 1.0) = 1.0;

uniform float use_region_palette : hint_range(0.0, 1.0) = 0.0;
uniform float forearm_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float collar_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float bare_chest_skin : hint_range(0.0, 1.0) = 0.0;

varying float v_skin_line_w;

void vertex() {
	float skin_w = 0.0;
	if (use_region_palette > 0.5) {
		float w_jacket = clamp(COLOR.r, 0.0, 1.0);
		float w_skin = clamp(COLOR.g, 0.0, 1.0);
		float w_fore = clamp(UV2.x, 0.0, 1.0);
		float w_trim = clamp(UV2.y, 0.0, 1.0);
		float local_y = clamp(VERTEX.y / 1.68, 0.0, 1.0);
		float is_upper_collar = step(0.76, local_y);
		skin_w = clamp(w_skin + w_fore * forearm_skin_mix + w_trim * collar_skin_mix * is_upper_collar + bare_chest_skin * w_jacket, 0.0, 1.0);
	}
	v_skin_line_w = skin_w;

	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	float cam_dist = length(cam_pos - world_pos);
	// Mid-range combat reference ~14m; closeups (2-5m) tighten cleanly to ~0.24-0.42x
	float raw_scale = clamp(pow(cam_dist / 14.0, 0.72), 0.24, 1.32);
	float dist_scale = mix(1.0, raw_scale, distance_scale_strength);
	// Normalize against object scale so colossal awakenings do not inflate outlines in local space
	float obj_scale = clamp((length(MODEL_MATRIX[0].xyz) + length(MODEL_MATRIX[1].xyz) + length(MODEL_MATRIX[2].xyz)) * 0.333333, 0.35, 4.0);
	float skin_thin = mix(1.0, 0.78, skin_w);
	float adapted_width = (outline_width * 0.76 * dist_scale * skin_thin) / obj_scale;
	VERTEX += normalize(NORMAL) * adapted_width;
}

void fragment() {
	// Lift near-black legacy caller colors into warm deep ink instead of harsh pitch-black #000000
	vec3 warm_ink = vec3(0.012, 0.010, 0.020);
	float near_black = 1.0 - smoothstep(0.002, 0.014, dot(outline_color.rgb, vec3(0.333333)));
	vec3 base_ink = mix(outline_color.rgb, max(outline_color.rgb, warm_ink), near_black);
	vec3 harmonized = mix(base_ink, max(surface_albedo_hint.rgb * 0.20, warm_ink * 0.7), albedo_blend);
	ALBEDO = mix(harmonized, skin_outline_color.rgb, v_skin_line_w);
}
