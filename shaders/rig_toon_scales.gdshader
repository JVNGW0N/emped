shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Overlapping Curved Dragon/Reptile Scales Shader (WebGL2-safe, zero texture needed)
uniform vec4 albedo_color : source_color = vec4(0.118, 0.435, 0.851, 1.0);
uniform vec4 scale_dark_color : source_color = vec4(0.047, 0.180, 0.420, 1.0);
uniform vec4 rim_color : source_color = vec4(0.369, 0.847, 1.000, 1.0);
uniform float scale_density : hint_range(2.0, 28.0) = 14.0;
uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 1.8) = 0.62;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.25;
uniform float jade_sheen : hint_range(0.0, 1.5) = 0.55;
uniform sampler2D noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_noise_tex : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_val : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// Staggered curved Eastern dragon scale rows
	vec2 uv_s = UV * vec2(scale_density, scale_density * 1.40);
	float row = floor(uv_s.y);
	uv_s.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(uv_s) - vec2(0.5);

	// 3D scale relief: dark overlap pocket + raised dorsal keel ridge + curved outer lip highlight
	float arch = abs(f.x) * 0.92 + max(0.0, f.y + 0.18) * 0.86;
	float scale_groove = smoothstep(0.41, 0.54, arch);
	float scale_keel = smoothstep(0.20, 0.02, abs(f.x)) * smoothstep(0.42, -0.10, f.y);
	float scale_lip = smoothstep(0.31, 0.40, arch) * (1.0 - smoothstep(0.41, 0.51, arch));
	float scale_hi = clamp(scale_keel * 0.78 + scale_lip * 0.55, 0.0, 1.0);

	float mottle = 1.0;
	float shimmer = 1.0;
	if (use_noise_tex > 0.5) {
		vec3 wn = texture(noise_tex, UV * 1.45 + vec2(0.0, -TIME * 0.16)).rgb;
		mottle = mix(0.86, 1.16, wn.r);
		shimmer = mix(0.68, 1.24, wn.g);
	}

	vec3 jade_hi = mix(rim_color.rgb, vec3(0.28, 0.96, 0.84), 0.38);
	vec3 col = mix(albedo_color.rgb * mottle, scale_dark_color.rgb, scale_groove * 0.78);
	col = mix(col, jade_hi, scale_hi * 0.34 * jade_sheen);
	col = mix(col, vec3(0.45, 0.90, 1.0), freeze_amount * 0.72);
	ALBEDO = mix(col, vec3(1.0, 0.98, 0.92), flash_amount);
	ROUGHNESS = mix(0.44, 0.18, scale_hi);
	METALLIC = clamp(metallic_val + scale_lip * 0.16 * jade_sheen, 0.0, 0.85);

	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 freeze_glow = vec3(0.35, 0.88, 1.0) * (fres * 2.2 + 0.35) * freeze_amount;
	vec3 scale_emit = jade_hi * (scale_lip * 0.24 + scale_keel * 0.12) * rim_strength * jade_sheen * shimmer;
	EMISSION = rim_color.rgb * fres * rim_strength + scale_emit + vec3(2.2, 2.1, 1.8) * flash_amount + freeze_glow;
	EMISSION += vec3(0.0) * alpha_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.08, 0.04, ndl) * 0.62 + smoothstep(0.46, 0.58, ndl) * 0.38;
	band = mix(0.34, 1.15, band);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * band * ATTENUATION;
	// Sharp specular scale glint on sunlit curves
	vec3 h = normalize(LIGHT + VIEW);
	float spec = smoothstep(0.82, 0.90, dot(NORMAL, h));
	SPECULAR_LIGHT += rim_color.rgb * spec * 0.45 * ATTENUATION;
}
