shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Stylized Anime Sky Cloud-Sea Shader v2 (Granblue Fantasy / Studio Ghibli Laputa feel)
// Multi-octave sculpted cumulus billows with sunlit silver-gold backlit crests,
// luminous azure-cobalt cloud bellies, and silky atmospheric horizon fade.

uniform vec4 cloud_sun_top : source_color = vec4(0.92, 0.89, 0.82, 1.0);
uniform vec4 cloud_mid : source_color = vec4(0.76, 0.84, 0.92, 1.0);
uniform vec4 cloud_shadow : source_color = vec4(0.44, 0.59, 0.78, 1.0);
uniform vec4 horizon_tint : source_color = vec4(0.62, 0.76, 0.88, 1.0);

uniform float scroll_speed : hint_range(-1.5, 1.5) = 0.045;
uniform float cloud_scale : hint_range(0.5, 16.0) = 4.2;
uniform float coverage : hint_range(0.1, 0.95) = 0.56;
uniform float opacity : hint_range(0.05, 1.0) = 0.84;
uniform float fade_radius : hint_range(30.0, 260.0) = 135.0;
uniform vec2 drift_dir = vec2(1.0, 0.35);
uniform float neon_underlight : hint_range(0.0, 1.0) = 0.0;
uniform vec4 underlight_color : source_color = vec4(0.32, 0.54, 0.68, 1.0);
uniform float low_quality : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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

float fbm_cloud(vec2 p) {
	float v = vnoise(p) * 0.58;
	v += vnoise(p * 2.12 + vec2(3.7, -2.4)) * 0.28;
	v += vnoise(p * 4.35 + vec2(-5.2, 1.9)) * 0.14;
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 flow = normalize(drift_dir + vec2(0.0001)) * TIME * scroll_speed;
	vec2 uv_a = UV * cloud_scale + flow;
	vec2 uv_b = UV * (cloud_scale * 1.75) - flow * 0.58 + vec2(7.3, -4.1);

	// Domain warp for billowy Ghibli cumulus silhouettes (single-octave fast path on WebGL2)
	vec2 warped_a = uv_a;
	float puff_a = 0.0;
	if (low_quality < 0.5) {
		float warp = vnoise(uv_a * 0.82 + vec2(1.2, 4.6)) - 0.5;
		warped_a = uv_a + vec2(warp, -warp * 0.85) * 0.62;
		puff_a = fbm_cloud(warped_a);
	} else {
		puff_a = vnoise(warped_a) * 0.64 + vnoise(warped_a * 2.12 + vec2(3.7, -2.4)) * 0.36;
	}
	float puff_b = vnoise(uv_b);
	float density = puff_a * 0.72 + puff_b * 0.28;

	// Directional faux-sun slope + silver-lining backlit rim along cloud ridges
	float puff_lit = vnoise(warped_a + vec2(-0.22, -0.16));
	float sun_slope = clamp((density - puff_lit) * 3.1 + 0.52, 0.0, 1.0);

	float threshold = 1.0 - coverage;
	float shape = smoothstep(threshold - 0.14, threshold + 0.22, density);
	float mid_band = smoothstep(0.24, 0.54, shape * 0.70 + sun_slope * 0.36);
	float top_band = smoothstep(0.60, 0.84, shape * 0.58 + sun_slope * 0.52);
	float crest_rim = smoothstep(0.78, 0.95, sun_slope) * smoothstep(0.20, 0.65, shape);

	vec3 col = mix(cloud_shadow.rgb, cloud_mid.rgb, mid_band);
	col = mix(col, cloud_sun_top.rgb, clamp(top_band + crest_rim * 0.32, 0.0, 1.0));
	if (neon_underlight > 0.01) {
		float belly = (1.0 - mid_band) * smoothstep(0.10, 0.55, shape);
		col = mix(col, underlight_color.rgb, belly * neon_underlight * 0.32);
	}

	// Atmospheric aerial perspective toward horizon
	float dist = length(v_world_pos.xz);
	float edge_fade = 1.0 - smoothstep(fade_radius * 0.46, fade_radius, dist);
	float horizon_blend = smoothstep(fade_radius * 0.30, fade_radius * 0.90, dist);
	col = mix(col, horizon_tint.rgb, horizon_blend * 0.72);

	ALBEDO = col;
	ALPHA = clamp(shape * opacity * edge_fade, 0.0, 0.96);
}
