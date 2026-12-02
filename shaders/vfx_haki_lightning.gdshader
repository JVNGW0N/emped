shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Razor-Sharp Conqueror's Haki & High-Voltage Electric Arc Shader
// Supports procedural jagged double-fork bolts + CC0 forked lightning sprite mode (tex_only).
uniform vec4 core_color : source_color = vec4(0.02, 0.0, 0.03, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.20, 0.32, 1.0);
uniform float rim_intensity : hint_range(1.0, 8.0) = 2.05;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed : hint_range(0.0, 100.0) = 1.0;
uniform float crackle_fps : hint_range(8.0, 40.0) = 24.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float tex_only : hint_range(0.0, 1.0) = 0.0;
uniform float tex_rotate_90 : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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

void fragment() {
	float step_t = floor(TIME * crackle_fps) + seed;
	float u = UV.x;
	float env = clamp(sin(u * 3.14159265), 0.0, 1.0);
	float safe_ri = clamp(rim_intensity, 1.0, 2.35);
	vec3 blazing_rim = max(rim_color.rgb * safe_ri, vec3(0.0));

	if (tex_only > 0.5 && use_vfx_tex > 0.5) {
		vec2 tuv = tex_rotate_90 > 0.5 ? vec2(UV.y, UV.x) : UV;
		// Subtle 24fps electric jitter flip
		if (mod(step_t, 2.0) > 0.5) {
			tuv.y = 1.0 - tuv.y;
		}
		float ca = texture(vfx_tex, vec2(0.01, 0.01)).a;
		vec4 ts = texture(vfx_tex, clamp(tuv, vec2(0.0), vec2(1.0)));
		float raw_a = (ca < 0.15) ? ts.a : dot(ts.rgb, vec3(0.32, 0.54, 0.14));
		float tip_fade = pow(clamp(sin(UV.x * 3.14159265), 0.0, 1.0), 0.35);
		float outer_m = smoothstep(0.05, 0.42, raw_a * 1.25) * mix(1.0, tip_fade, 0.45);
		float core_m = smoothstep(0.54, 0.84, raw_a * 1.20);
		float break_noise = vnoise(vec2(UV.x * 12.0 + seed * 1.7, step_t * 0.4));
		float break_mask = 1.0 - smoothstep(0.45, 1.0, progress * 1.15 - break_noise * 0.42);
		vec3 col = mix(blazing_rim, core_color.rgb, core_m);
		ALBEDO = col;
		ALPHA = clamp(outer_m * break_mask * (1.0 - smoothstep(0.78, 1.0, progress)), 0.0, 0.94);
	} else {
		float ph1 = hash21(vec2(step_t, 1.37)) * 7.0;
		float ph2 = hash21(vec2(step_t, 5.91)) * 13.0;
		float tri1 = (abs(fract(u * 6.0 + ph1) - 0.5) * 2.0 - 0.5);
		float tri2 = (abs(fract(u * 14.0 + ph2) - 0.5) * 2.0 - 0.5);
		float center_y = 0.5 + (tri1 * 0.36 + tri2 * 0.18) * env;
		float fork_y = 0.5 + (tri1 * 0.18 - tri2 * 0.42) * smoothstep(0.15, 0.85, u) * env;

		float dist_main = abs(UV.y - center_y) * 2.0;
		float dist_fork = abs(UV.y - fork_y) * 2.0;

		float tip_taper = pow(env, 0.68);
		float pulse_w = 0.76 + 0.34 * vnoise(vec2(u * 16.0, step_t * 0.59));
		float shrink = 1.0 - smoothstep(0.35, 1.0, progress) * 0.82;

		float outer_w = 0.42 * tip_taper * pulse_w * shrink;
		float core_w = outer_w * 0.44;
		float fork_w = outer_w * 0.46;

		float outer_main = 1.0 - smoothstep(outer_w - 0.035, outer_w + 0.02, dist_main);
		float core_main = 1.0 - smoothstep(core_w - 0.025, core_w + 0.015, dist_main);
		float fork_seg = smoothstep(0.28, 0.62, vnoise(vec2(u * 9.0, step_t * 1.41)));
		float outer_fork = (1.0 - smoothstep(fork_w - 0.025, fork_w + 0.018, dist_fork)) * fork_seg;

		float outer_mask = clamp(max(outer_main, outer_fork * 0.85), 0.0, 1.0);
		float core_mask = clamp(max(core_main, outer_fork * 0.35), 0.0, 1.0);

		if (use_vfx_tex > 0.5) {
			vec2 bolt_uv = vec2(u, mix(0.22, 0.78, UV.y));
			float ca_b = texture(vfx_tex, vec2(0.01, 0.01)).a;
			vec4 ts = texture(vfx_tex, clamp(bolt_uv, vec2(0.0), vec2(1.0)));
			float tex_a = (ca_b < 0.15) ? ts.a : ts.r;
			outer_mask = clamp(mix(outer_mask, max(outer_mask, tex_a * tip_taper * 1.15), 0.52), 0.0, 1.0);
		}

		float break_noise = vnoise(vec2(u * 14.0 + seed * 1.7, 2.5));
		float break_mask = 1.0 - smoothstep(0.50, 1.0, progress * 1.18 - break_noise * 0.48);

		float inner_glint = smoothstep(core_w * 0.85, core_w * 1.25, dist_main) * (1.0 - smoothstep(core_w * 1.25, outer_w * 0.82, dist_main));
		vec3 col = mix(blazing_rim, mix(rim_color.rgb, vec3(1.0, 0.96, 0.98), 0.55) * (safe_ri * 1.08), inner_glint * 0.42);
		col = mix(col, core_color.rgb, core_mask);

		float alpha = clamp(outer_mask * break_mask * (1.0 - smoothstep(0.84, 1.0, progress)), 0.0, 1.0);
		ALBEDO = col;
		ALPHA = alpha;
	}
}
