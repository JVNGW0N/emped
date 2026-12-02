shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, unshaded;

// Sculpted Anime Spiritual Chakra Armor Shader (Perfect Susanoo Kabuto, O-Yoroi, Sode, Greaves)
// Uses depth_draw_always with high-clarity semi-solid chakra density (alpha 0.84..0.96)
// so layered samurai plates read cleanly in 3D without muddy X-ray overlap,
// while leaving chest window & wings ethereal. 100% WebGL2 gl_compatibility safe.

uniform vec4 core_color : source_color = vec4(0.24, 0.04, 0.02, 0.86);
uniform vec4 mid_color : source_color = vec4(0.86, 0.25, 0.05, 0.90);
uniform vec4 lit_color : source_color = vec4(1.00, 0.50, 0.12, 0.94);
uniform vec4 rim_color : source_color = vec4(1.00, 0.84, 0.36, 0.98);
uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float emission_boost : hint_range(0.5, 3.0) = 1.38;
uniform vec2 scroll_speed = vec2(0.03, -0.55);
uniform float chakra_vein_strength : hint_range(0.0, 1.0) = 0.28;
uniform float plate_bands : hint_range(0.0, 16.0) = 0.0;
uniform float armor_opacity : hint_range(0.5, 1.0) = 0.90;
uniform sampler2D noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_noise_tex : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_normal;
varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 45.32);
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

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 n_view = normalize(NORMAL);
	vec3 v_dir = normalize(VIEW);
	float ndotv = clamp(dot(n_view, v_dir), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float rim_edge = pow(1.0 - ndotv, rim_power * 1.9 + 0.8);

	// Subtle upward living chakra shimmer inside condensed armor plates
	vec2 flow_uv = vec2(v_local_pos.x * 1.35 + UV.x * 1.15, v_local_pos.y * 1.45 + UV.y * 1.25);
	float chakra_flow;
	float wisp_hi;
	if (use_noise_tex > 0.5) {
		vec3 wn1 = texture(noise_tex, flow_uv * 0.65 + TIME * scroll_speed * 0.35).rgb;
		vec3 wn2 = texture(noise_tex, flow_uv * 1.35 + TIME * scroll_speed * 0.68 + vec2(wn1.b * 0.14, wn1.g * 0.10)).rgb;
		chakra_flow = mix(wn1.r, wn2.g, 0.45);
		wisp_hi = smoothstep(0.56, 0.92, wn2.g * 0.6 + wn1.r * 0.4);
	} else {
		float n1 = vnoise(flow_uv * 2.1 + TIME * scroll_speed);
		float n2 = vnoise(flow_uv * 4.2 + TIME * scroll_speed * 1.45 + vec2(2.9, 1.7));
		chakra_flow = mix(n1, n2, 0.42);
		wisp_hi = smoothstep(0.60, 0.92, chakra_flow);
	}

	// Crisp 3-band anime cel shading (deep crimson shadow -> vermilion mid -> fiery amber highlight)
	const vec3 sun_dir = vec3(0.44376, 0.78891, 0.42399);
	float ndotl = dot(normalize(v_world_normal), sun_dir);
	float cel_mid = smoothstep(-0.24, 0.08, ndotl);
	float cel_lit = smoothstep(0.28, 0.54, ndotl);

	vec3 base_col = mix(core_color.rgb, mid_color.rgb, cel_mid);
	base_col = mix(base_col, lit_color.rgb, cel_lit * 0.78);

	// Subtle samurai lamellar plate grooves (dark crimson lacquer seam + subtle bevel gleam)
	if (plate_bands > 0.5) {
		float bv = fract(UV.y * plate_bands);
		float groove = clamp((1.0 - smoothstep(0.0, 0.11, bv)) + smoothstep(0.91, 1.0, bv), 0.0, 1.0);
		float bevel = smoothstep(0.12, 0.22, bv) * (1.0 - smoothstep(0.22, 0.36, bv));
		base_col = mix(base_col, core_color.rgb * 0.62, groove * 0.78);
		base_col = mix(base_col, lit_color.rgb * 1.08, bevel * 0.28);
	}

	// Subtle flowing chakra energy currents + crisp incandescent rim light
	float boost = clamp(emission_boost, 0.6, 1.85);
	base_col += lit_color.rgb * (wisp_hi * chakra_vein_strength * 0.35);
	vec3 final_col = mix(base_col * (0.94 + 0.12 * chakra_flow), rim_color.rgb * boost, clamp(fresnel * 0.76 + rim_edge * 0.45, 0.0, 1.0));

	// Freeze & Hit-flash integration
	final_col = mix(final_col, vec3(0.45, 0.88, 1.0) * 1.12, freeze_amount * 0.65);
	final_col = mix(final_col, vec3(1.35, 1.30, 1.15), flash_amount);

	float alpha = clamp(mix(armor_opacity * 0.90, 0.98, fresnel * 0.65 + rim_edge * 0.35), 0.74, 0.98);
	ALBEDO = final_col;
	ALPHA = alpha;
}
