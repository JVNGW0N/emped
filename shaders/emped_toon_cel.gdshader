shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Clean Hue-Shifted Anime Cel Shader v2 for Sculpted Awakening Bodies
// Explicitly interpolates between lit_color and shadow_color (e.g. #FAF9FF -> lavender #C6BFE6!)
// with 3-tier key warmth, crisp anime specular ribbon, and directional rim kick.

uniform vec4 lit_color : source_color = vec4(0.980, 0.976, 1.000, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.776, 0.749, 0.902, 1.0);
uniform vec4 rim_color : source_color = vec4(1.000, 1.000, 1.000, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 2.5) = 0.20;
uniform float min_emission : hint_range(0.0, 0.8) = 0.10;
uniform float spiral_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 spiral_color : source_color = vec4(0.545, 0.510, 0.722, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;

// Cel v2 specular & key warmth uniforms (safe WebGL2 defaults)
uniform float specular_strength : hint_range(0.0, 2.0) = 0.18;
uniform float specular_size : hint_range(0.5, 0.99) = 0.94;
uniform vec4 key_warm_tint : source_color = vec4(0.96, 0.93, 0.89, 1.0);

void fragment() {
	vec3 base = mix(lit_color.rgb, vec3(0.45, 0.90, 1.0), freeze_amount * 0.68);
	// Optional floating cloud spiral curl lines (for Gear 5 Hagoromo!)
	float spiral_mask = 0.0;
	if (spiral_strength > 0.01) {
		vec2 suv = vec2(UV.x * 10.0 - TIME * 0.18, UV.y * 3.0);
		vec2 cell = fract(suv) - vec2(0.5);
		float r = length(cell);
		float ang = atan(cell.y, cell.x);
		float sp = abs(sin(r * 16.0 - ang * 1.0));
		spiral_mask = smoothstep(0.82, 0.96, sp) * (1.0 - smoothstep(0.28, 0.48, r)) * spiral_strength;
		base = mix(base, spiral_color.rgb, spiral_mask);
	}

	ALBEDO = mix(base, vec3(1.0, 0.98, 0.92), flash_amount);
	ROUGHNESS = 0.62;
	METALLIC = 0.04;

	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 freeze_glow = vec3(0.35, 0.85, 0.98) * (fres * 1.45 + 0.22) * freeze_amount;
	// Subtle base self-lit glow preserves pure-white pearl look; directional rim moves to light()
	EMISSION = base * min_emission + vec3(1.35, 1.30, 1.15) * flash_amount + freeze_glow;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.18, 0.52, ATTENUATION);
	float band_lit = smoothstep(-0.02, 0.10, ndl) * shadow_cut;
	float band_key = smoothstep(0.42, 0.56, ndl) * shadow_cut;

	vec3 shadow_ratio = shadow_color.rgb / max(lit_color.rgb, vec3(0.02));
	vec3 cel_tint = mix(shadow_ratio * 0.95, vec3(0.86), band_lit);
	cel_tint = mix(cel_tint, key_warm_tint.rgb, band_key);
	// Note: Godot automatically multiplies DIFFUSE_LIGHT by ALBEDO after light()!
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * cel_tint;

	// Crisp anime specular band
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec_band = smoothstep(specular_size - 0.03, specular_size + 0.015, ndh);
	float spec_mask = spec_band * band_lit * shadow_cut;
	SPECULAR_LIGHT += rim_color.rgb * (LIGHT_COLOR / PI) * spec_mask * specular_strength;

	// Directional light-aligned rim kick
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float rim_step = smoothstep(0.42, 0.62, fres);
	float dir_gate = smoothstep(-0.20, 0.30, ndl) * shadow_cut;
	SPECULAR_LIGHT += rim_color.rgb * (LIGHT_COLOR / PI) * rim_step * dir_gate * rim_strength * 0.88;
}
