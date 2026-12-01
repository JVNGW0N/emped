shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(0.2, 0.45, 0.96, 1.0);
uniform vec4 rim_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.8;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.42;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_val : hint_range(0.0, 1.0) = 1.0;

// Procedural multi-region anime clothing tinting for segmented base_fighter.glb (enabled only when use_region_palette > 0.5)
uniform float use_region_palette : hint_range(0.0, 1.0) = 0.0;
uniform float forearm_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float shade_mult : hint_range(0.5, 1.5) = 1.0;
uniform vec4 region_skin_color : source_color = vec4(0.93, 0.72, 0.57, 1.0);
uniform vec4 region_pants_color : source_color = vec4(0.14, 0.17, 0.27, 1.0);
uniform vec4 region_glove_color : source_color = vec4(0.22, 0.22, 0.28, 1.0);
uniform vec4 region_boot_color : source_color = vec4(0.14, 0.13, 0.18, 1.0);
uniform vec4 region_trim_color : source_color = vec4(0.16, 0.16, 0.22, 1.0);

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
		raw_col = (
			albedo_color.rgb * w_jacket +
			region_skin_color.rgb * w_skin +
			region_pants_color.rgb * w_pants +
			region_glove_color.rgb * w_glove +
			fore_col * w_fore +
			region_trim_color.rgb * shade_mult * w_trim +
			region_boot_color.rgb * w_boot
		) * inv_tot;
		skin_mask = clamp((w_skin + w_fore * forearm_skin_mix) * inv_tot, 0.0, 1.0);
	}

	vec3 base = mix(raw_col, vec3(0.45, 0.90, 1.0), freeze_amount * 0.72);
	ALBEDO = mix(base, vec3(1.0, 0.98, 0.92), flash_amount);
	ROUGHNESS = mix(0.62, 0.76, skin_mask);
	METALLIC = mix(0.08, 0.01, skin_mask);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float effective_rim = rim_strength * mix(0.55, 0.16, skin_mask);
	vec3 freeze_glow = vec3(0.35, 0.85, 0.98) * (fres * 1.45 + 0.22) * freeze_amount;
	EMISSION = rim_color.rgb * fres * effective_rim + vec3(1.35, 1.30, 1.15) * flash_amount + freeze_glow;
	// Invincibility blink handled via visual_root.visible toggle to keep Early-Z intact (alpha_val uniform retained)
	EMISSION += vec3(0.0) * alpha_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Crisp 3-band anime cel shading (Godot multiplies DIFFUSE_LIGHT by ALBEDO automatically, normalize by PI)
	float band = smoothstep(-0.08, 0.04, ndl) * 0.62 + smoothstep(0.45, 0.56, ndl) * 0.38;
	band = mix(0.42, 0.98, band);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * ATTENUATION * band;
}
