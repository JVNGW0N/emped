shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Stylized Anime Sky Cloud-Sea Shader (Skypiea / Dragon Ball / Naruto Storm vibe)
// Layered scrolling fluffy cumulus billows with sunlit golden crests, azure undersides,
// and seamless radial horizon fade. 100% WebGL2 (gl_compatibility) safe.

uniform vec4 cloud_sun_top : source_color = vec4(1.0, 0.96, 0.86, 1.0);
uniform vec4 cloud_mid : source_color = vec4(0.84, 0.92, 1.0, 1.0);
uniform vec4 cloud_shadow : source_color = vec4(0.42, 0.65, 0.90, 1.0);
uniform vec4 horizon_tint : source_color = vec4(0.56, 0.78, 0.96, 1.0);

uniform float scroll_speed : hint_range(-1.5, 1.5) = 0.045;
uniform float cloud_scale : hint_range(0.5, 16.0) = 4.2;
uniform float coverage : hint_range(0.1, 0.95) = 0.56;
uniform float opacity : hint_range(0.05, 1.0) = 0.86;
uniform float fade_radius : hint_range(30.0, 260.0) = 135.0;
uniform vec2 drift_dir = vec2(1.0, 0.35);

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
	float n = vnoise(p) * 0.54;
	n += vnoise(p * 2.08 + vec2(3.7, -2.4)) * 0.30;
	n += vnoise(p * 4.25 + vec2(-5.1, 4.3)) * 0.16;
	return n;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 flow = normalize(drift_dir + vec2(0.0001)) * TIME * scroll_speed;
	vec2 uv_a = UV * cloud_scale + flow;
	vec2 uv_b = UV * (cloud_scale * 1.65) - flow * 0.62 + vec2(7.3, -4.1);

	// Domain warp for fluffy rounded anime cumulus billows
	float warp_x = vnoise(uv_a * 0.85 + vec2(1.2, 4.6)) - 0.5;
	float warp_y = vnoise(uv_a * 0.85 + vec2(-3.8, 2.1)) - 0.5;
	vec2 warped_a = uv_a + vec2(warp_x, warp_y) * 0.58;

	float puff_a = fbm_cloud(warped_a);
	float puff_b = fbm_cloud(uv_b);
	float density = puff_a * 0.68 + puff_b * 0.32;

	// Directional faux-sun slope across cloud billow (sun from upper-right-front)
	float puff_lit = fbm_cloud(warped_a + vec2(-0.18, -0.14));
	float sun_slope = clamp((density - puff_lit) * 2.8 + 0.52, 0.0, 1.0);

	// Stylized anime cel-stepped cloud bands (azure underside -> mid cumulus -> golden sunlit crest)
	float threshold = 1.0 - coverage;
	float shape = smoothstep(threshold - 0.12, threshold + 0.24, density);
	float mid_band = smoothstep(0.28, 0.56, shape * 0.72 + sun_slope * 0.35);
	float top_band = smoothstep(0.64, 0.86, shape * 0.62 + sun_slope * 0.48);

	vec3 col = mix(cloud_shadow.rgb, cloud_mid.rgb, mid_band);
	col = mix(col, cloud_sun_top.rgb, top_band);

	// Seamless radial horizon fade so plane boundaries dissolve smoothly into sky mist
	float dist = length(v_world_pos.xz);
	float edge_fade = 1.0 - smoothstep(fade_radius * 0.48, fade_radius, dist);
	float horizon_blend = smoothstep(fade_radius * 0.35, fade_radius * 0.92, dist);
	col = mix(col, horizon_tint.rgb, horizon_blend * 0.65);

	ALBEDO = col;
	ALPHA = clamp(shape * opacity * edge_fade, 0.0, 0.96);
}
