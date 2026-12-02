shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Anime Cel Shading v2 (Guilty Gear Strive / Granblue Fantasy Versus style)
// 100% backward-compatible with all legacy uniforms + optional albedo/normal texture support.

uniform vec4 albedo_color : source_color = vec4(0.2, 0.45, 0.96, 1.0);
uniform vec4 rim_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.8;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.24;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_val : hint_range(0.0, 1.0) = 1.0;

// Procedural multi-region anime clothing tinting for segmented base_fighter.glb (enabled only when use_region_palette > 0.5)
uniform float use_region_palette : hint_range(0.0, 1.0) = 0.0;
uniform float forearm_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float collar_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float shade_mult : hint_range(0.5, 1.5) = 1.0;
uniform vec4 region_skin_color : source_color = vec4(0.93, 0.72, 0.57, 1.0);
uniform vec4 region_pants_color : source_color = vec4(0.14, 0.17, 0.27, 1.0);
uniform vec4 region_glove_color : source_color = vec4(0.22, 0.22, 0.28, 1.0);
uniform vec4 region_boot_color : source_color = vec4(0.14, 0.13, 0.18, 1.0);
uniform vec4 region_trim_color : source_color = vec4(0.16, 0.16, 0.22, 1.0);

// Cel Shading v2 uniforms (WebGL2 safe defaults)
uniform vec4 shadow_tint : source_color = vec4(0.56, 0.54, 0.78, 1.0);
uniform vec4 key_warm_tint : source_color = vec4(0.94, 0.91, 0.86, 1.0);
uniform float specular_strength : hint_range(0.0, 2.0) = 0.12;
uniform float specular_size : hint_range(0.5, 0.99) = 0.94;
uniform float gradient_strength : hint_range(0.0, 0.5) = 0.14;

// Optional texture hooks (default disabled = 0.0)
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float use_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D detail_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_detail_normal : hint_range(0.0, 1.0) = 0.0;
uniform float detail_normal_scale : hint_range(0.0, 2.0) = 0.65;
uniform float detail_normal_uv_scale : hint_range(1.0, 24.0) = 8.0;

varying float v_world_up;
varying float v_local_y;

void vertex() {
	vec3 wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_world_up = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	v_local_y = clamp(VERTEX.y / 1.68, 0.0, 1.0);
}

void fragment() {
	vec3 raw_col = albedo_color.rgb;
	float skin_mask = 0.0;
	if (use_region_palette > 0.5) {
		float w_jacket = clamp(COLOR.r, 0.0, 1.0);
		float w_skin = clamp(COLOR.g, 0.0, 1.0);
		float w_pants = clamp(COLOR.b, 0.0, 1.0);
		float w_glove = clamp(COLOR.a, 0.0, 1.0);
		float w_fore = clamp(UV2.x, 0.0, 1.0);
		float w_trim = clamp(UV2.y, 0.0, 1.0);
		float sum_w = w_jacket + w_skin + w_pants + w_glove + w_fore + w_trim;
		float w_boot = clamp(1.0 - sum_w, 0.0, 1.0);
		float inv_tot = 1.0 / max(sum_w + w_boot, 0.0001);

		vec3 fore_col = mix(albedo_color.rgb * shade_mult, region_skin_color.rgb, forearm_skin_mix);
		float is_upper_collar = step(0.76, v_local_y);
		vec3 trim_col_eff = mix(region_trim_color.rgb * shade_mult, region_skin_color.rgb, collar_skin_mix * is_upper_collar);
		raw_col = (
			albedo_color.rgb * w_jacket +
			region_skin_color.rgb * w_skin +
			region_pants_color.rgb * w_pants +
			region_glove_color.rgb * w_glove +
			fore_col * w_fore +
			trim_col_eff * w_trim +
			region_boot_color.rgb * w_boot
		) * inv_tot;
		skin_mask = clamp((w_skin + w_fore * forearm_skin_mix + w_trim * collar_skin_mix * is_upper_collar) * inv_tot, 0.0, 1.0);
		// Also catch bare-torso skin regions (e.g. Ace / Lee Sin chests) in linear color space
		float raw_skin = smoothstep(0.14, 0.28, raw_col.r - raw_col.g)
			* smoothstep(0.05, 0.14, raw_col.g - raw_col.b)
			* smoothstep(0.32, 0.58, raw_col.r)
			* smoothstep(0.08, 0.16, raw_col.b);
		skin_mask = clamp(max(skin_mask, raw_skin), 0.0, 1.0);
	} else {
		float peach_skin = smoothstep(0.12, 0.26, raw_col.r - raw_col.g)
			* smoothstep(0.04, 0.14, raw_col.g - raw_col.b)
			* smoothstep(0.30, 0.56, raw_col.r);
		skin_mask = peach_skin * (1.0 - step(0.24, rim_strength));
	}

	if (use_albedo_tex > 0.5) {
		raw_col *= texture(albedo_tex, UV).rgb;
	}
	if (use_detail_normal > 0.5 && skin_mask < 0.85) {
		NORMAL_MAP = texture(detail_normal_tex, UV * detail_normal_uv_scale).rgb;
		NORMAL_MAP_DEPTH = detail_normal_scale * (1.0 - skin_mask);
	} else {
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		NORMAL_MAP_DEPTH = 0.0;
	}

	// Subtle 3D value gradient (lower limbs grounded, chest/shoulders crisp; gently reduced on skin)
	float body_grad = (use_region_palette > 0.5) ? mix(v_world_up, v_local_y, 0.65) : v_world_up;
	float grad_mod = mix(1.0 - gradient_strength * 0.55, 1.0 + gradient_strength * 0.38, body_grad);
	raw_col *= mix(grad_mod, 1.0, skin_mask * 0.55);

	vec3 base = mix(raw_col, vec3(0.48, 0.82, 0.94), freeze_amount * 0.68);
	ALBEDO = mix(base, vec3(1.0, 0.98, 0.92), flash_amount);
	// Encode skin_mask smoothly in ROUGHNESS so light() suppresses skin specular & shifts shadow warmth
	ROUGHNESS = mix(0.58, 0.82, skin_mask);
	METALLIC = mix(0.06, 0.0, skin_mask);

	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 freeze_glow = vec3(0.32, 0.72, 0.88) * (fres * 0.85 + 0.14) * freeze_amount;
	// Rim light is computed directionally in light() so shadow/front zones never look plastic!
	EMISSION = vec3(1.15, 1.10, 0.98) * flash_amount + freeze_glow;
	// Invincibility blink handled via visual_root.visible toggle to keep Early-Z intact (alpha_val uniform retained)
	EMISSION += vec3(0.0) * alpha_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.18, 0.52, ATTENUATION);
	float band_lit = smoothstep(-0.06, 0.04, ndl) * shadow_cut;
	float band_key = smoothstep(0.36, 0.48, ndl) * shadow_cut;
	float is_skin = smoothstep(0.64, 0.78, ROUGHNESS);

	// 3-tier Guilty Gear / Granblue hue-shifted cel lighting:
	// Cool saturated indigo-plum shadows on clothing/armor; warm coral-rose shadows on skin
	vec3 skin_shadow = vec3(0.46, 0.27, 0.30);
	vec3 effective_shadow = mix(shadow_tint.rgb, skin_shadow, is_skin);
	vec3 mid_tint = mix(vec3(0.86, 0.85, 0.89), vec3(0.80, 0.76, 0.73), is_skin);
	vec3 key_tint = mix(key_warm_tint.rgb, vec3(0.87, 0.82, 0.77), is_skin);

	vec3 cel_col = mix(effective_shadow, mid_tint, band_lit);
	cel_col = mix(cel_col, key_tint, band_key);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * cel_col;

	// Subtle chromatic shadow bounce so deep reds/darks still pick up rich indigo/plum depth in shadow
	vec3 bounce_tint = mix(vec3(0.022, 0.018, 0.048), vec3(0.024, 0.010, 0.014), is_skin);
	SPECULAR_LIGHT += (LIGHT_COLOR / PI) * (1.0 - band_lit) * bounce_tint;

	// Crisp anime specular band on hair, armor, and cloth folds (softly suppressed on skin)
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec_band = smoothstep(specular_size - 0.03, specular_size + 0.012, ndh);
	float spec_core = smoothstep(specular_size + 0.045, specular_size + 0.072, ndh);
	float spec_mask = (spec_band * 0.56 + spec_core * 0.40) * band_lit * shadow_cut;
	float skin_spec_gate = mix(1.0, 0.04, is_skin);
	vec3 spec_col = mix(vec3(0.92, 0.94, 0.98), ALBEDO * 0.42 + vec3(0.56), 0.34);
	SPECULAR_LIGHT += spec_col * (LIGHT_COLOR / PI) * spec_mask * specular_strength * skin_spec_gate;

	// Directional light-aligned back-rim kick (elevates silhouette cleanly without plastic glow)
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float rim_step = smoothstep(0.40, 0.60, fres);
	float dir_gate = smoothstep(-0.22, 0.28, ndl) * shadow_cut;
	float rim_skin_gate = mix(0.60, 0.10, is_skin);
	SPECULAR_LIGHT += rim_color.rgb * (LIGHT_COLOR / PI) * rim_step * dir_gate * rim_strength * rim_skin_gate;
}
