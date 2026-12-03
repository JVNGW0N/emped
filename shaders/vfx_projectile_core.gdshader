shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_mix;

// Multi-Mode Anime Combat Projectile VFX Shader (WebGL2 gl_compatibility & Forward+ dual-safe)
// Modes:
//   0 = Fire / Magma / Amaterasu Flame Shell & Plume
//   1 = Ice Crystal Facet & Frost Prism
//   2 = Swirling Chakra / Gravity / Light Singularity Shell
//   3 = Curved Crescent Slash Wave (sumi-e edge + dry-brush wake)
//   4 = Light Lance / Lightning / Supersonic Streak Ribbon
//   5 = Wind Cyclone / Tornado Funnel
//   6 = Rotating Cutout Sprite Card (CC0 & bespoke VFX textures)
//   7 = Sonic Shock Ring / Expanding Wave Crest

uniform vec4 core_color : source_color = vec4(0.98, 0.96, 0.88, 1.0);
uniform vec4 primary_color : source_color = vec4(0.95, 0.42, 0.14, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.32, 0.08, 0.06, 1.0);
uniform vec4 ink_color : source_color = vec4(0.05, 0.03, 0.07, 1.0);

uniform float mode : hint_range(0.0, 7.0) = 0.0;
uniform float intensity : hint_range(0.2, 3.0) = 1.24;
uniform float fresnel_power : hint_range(0.3, 6.0) = 2.0;
uniform float fresnel_strength : hint_range(0.0, 2.0) = 0.72;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.88;
uniform float scroll_speed : hint_range(-20.0, 20.0) = 4.2;
uniform vec2 scroll_dir = vec2(0.0, -1.0);
uniform vec2 uv_tile = vec2(1.0, 1.0);
uniform float spin_speed : hint_range(-30.0, 30.0) = 0.0;
uniform float wobble : hint_range(0.0, 0.25) = 0.0;
uniform float dark_core : hint_range(0.0, 1.0) = 0.0;
uniform float fade_ends : hint_range(0.0, 1.0) = 0.0;
uniform float life_fade : hint_range(0.0, 1.0) = 1.0;
uniform float billboard_mode : hint_range(0.0, 1.0) = 0.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform float tex_is_alpha : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_enable;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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

float sample_tex_val(vec2 uv_coord) {
	vec4 ts = texture(vfx_tex, uv_coord);
	float lum = dot(ts.rgb, vec3(0.32, 0.54, 0.14));
	return mix(lum, ts.a, tex_is_alpha);
}

void vertex() {
	if (wobble > 0.0001) {
		float t_w = TIME * max(abs(scroll_speed), 2.0);
		float wave = sin(VERTEX.z * 7.5 + t_w * 2.2) * cos(VERTEX.x * 7.0 - t_w * 1.6 + VERTEX.y * 5.0);
		VERTEX += NORMAL * (wave * wobble);
	}
	if (billboard_mode > 0.5) {
		float sx = length(MODEL_MATRIX[0].xyz);
		float sy = length(MODEL_MATRIX[1].xyz);
		float sz = length(MODEL_MATRIX[2].xyz);
		mat4 bb = mat4(
			INV_VIEW_MATRIX[0] * sx,
			INV_VIEW_MATRIX[1] * sy,
			INV_VIEW_MATRIX[2] * sz,
			MODEL_MATRIX[3]
		);
		MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	}
}

void fragment() {
	vec2 flow = scroll_dir * (TIME * scroll_speed * 0.32);
	vec2 tiled_uv = UV * uv_tile + flow;
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, fresnel_power);

	float n1 = vnoise(UV * vec2(4.2, 4.2) + flow * 1.4);
	float n2 = vnoise(UV * vec2(8.5, 8.5) + vec2(n1 * 0.65, -TIME * abs(scroll_speed) * 0.28));
	float proc_n = n1 * 0.58 + n2 * 0.42;

	vec3 col = primary_color.rgb;
	float alpha_mask = 1.0;
	float safe_i = clamp(intensity, 0.25, 1.22);
	float cel_ink_rim = smoothstep(0.68, 0.82, 1.0 - ndotv);

	if (mode < 0.5) {
		// 0: Fire / Magma / Amaterasu Flame Shell & Plume (crisp cel step + ink contour)
		float flame_val = proc_n;
		if (use_vfx_tex > 0.5) {
			vec4 ts = texture(vfx_tex, tiled_uv);
			float tex_m = mix(ts.r * 0.55 + ts.g * 0.30 + ts.b * 0.15, ts.a, tex_is_alpha);
			flame_val = mix(flame_val, tex_m, 0.68);
		}
		float tongue = smoothstep(0.36, 0.48, flame_val + fres * 0.24);
		if (dark_core > 0.5) {
			float void_in = smoothstep(0.24, 0.52, ndotv) * (1.0 - fres * 0.65);
			float fire_rim = smoothstep(0.38, 0.62, fres * 1.15 + (1.0 - tongue) * 0.22 + (1.0 - void_in) * 0.35);
			col = mix(ink_color.rgb, mix(secondary_color.rgb, primary_color.rgb * safe_i, tongue), fire_rim);
			alpha_mask = clamp(max(void_in * 0.96, fire_rim), 0.0, 1.0);
		} else {
			float core_band = smoothstep(0.68, 0.78, flame_val + ndotv * 0.18);
			col = mix(secondary_color.rgb, primary_color.rgb * safe_i, tongue);
			col = mix(col, core_color.rgb * safe_i, core_band * 0.80);
			col = mix(col, ink_color.rgb, cel_ink_rim * 0.78);
			alpha_mask = smoothstep(0.24, 0.40, flame_val + 0.30 + fres * 0.18);
		}
	} else if (mode >= 0.5 && mode < 1.5) {
		// 1: Ice Crystal Facet & Frost Prism (crisp cel step + dark ink edge)
		float fac = proc_n;
		if (use_vfx_tex > 0.5) {
			float tex_m = sample_tex_val(UV * uv_tile + flow * 0.14);
			fac = mix(fac * 0.4, tex_m, 0.76);
		}
		float crack = smoothstep(0.68, 0.80, fac);
		float cel_body = smoothstep(0.42, 0.52, fac * 0.7 + ndotv * 0.35);
		col = mix(secondary_color.rgb * 0.72, primary_color.rgb * safe_i, cel_body);
		col = mix(col, core_color.rgb * safe_i, clamp(crack * 0.82, 0.0, 1.0));
		col = mix(col, ink_color.rgb, cel_ink_rim * 0.80);
		alpha_mask = clamp(0.84 + crack * 0.16, 0.0, 1.0);
	} else if (mode >= 1.5 && mode < 2.5) {
		// 2: Swirling Chakra / Gravity / Light Singularity Shell
		float spiral = sin((UV.x * 6.0 + UV.y * 4.0) * 3.14159265 - TIME * spin_speed * 0.85 + n1 * 2.4) * 0.5 + 0.5;
		float tex_v = spiral;
		if (use_vfx_tex > 0.5) {
			float tex_m = sample_tex_val(UV * uv_tile + vec2(TIME * spin_speed * 0.06, -TIME * scroll_speed * 0.12));
			tex_v = mix(spiral, tex_m, 0.60);
		}
		float vein = smoothstep(0.42, 0.54, tex_v + fres * 0.28);
		if (dark_core > 0.5) {
			float abyss = smoothstep(0.22, 0.54, ndotv);
			float halo = smoothstep(0.36, 0.64, fres * 1.25 + (1.0 - abyss) * 0.35);
			col = mix(ink_color.rgb, mix(secondary_color.rgb, primary_color.rgb * safe_i, vein), halo);
			alpha_mask = clamp(max(abyss * 0.96, halo), 0.0, 1.0);
		} else {
			col = mix(secondary_color.rgb, primary_color.rgb * safe_i, vein);
			col = mix(col, core_color.rgb * safe_i, clamp(smoothstep(0.72, 0.84, tex_v) * 0.55, 0.0, 0.78));
			col = mix(col, ink_color.rgb, cel_ink_rim * 0.76);
			alpha_mask = smoothstep(0.22, 0.40, tex_v + 0.28 + fres * 0.28);
		}
	} else if (mode >= 2.5 && mode < 3.5) {
		// 3: Curved Crescent Slash Wave (UV.x = wingtip->wingtip, UV.y = trailing 0 -> leading edge 1)
		float horn = pow(clamp(sin(UV.x * 3.14159265), 0.0, 1.0), 0.52);
		float brush = proc_n;
		if (use_vfx_tex > 0.5) {
			vec2 trail_uv = vec2(clamp(1.0 - UV.y, 0.0, 1.0), UV.x);
			float tex_m = sample_tex_val(trail_uv);
			brush = mix(brush, tex_m, 0.65);
		}
		float trail_tail = clamp(1.0 - UV.y, 0.0, 1.0);
		float wake_cut = smoothstep(trail_tail * 0.72, trail_tail * 0.72 + 0.12, brush + 0.26 * UV.y);
		float lead_clip = 1.0 - smoothstep(0.95, 0.995, UV.y);
		float core_band = smoothstep(0.66, 0.76, UV.y + (brush - 0.5) * 0.12) * (1.0 - smoothstep(0.88, 0.93, UV.y));
		float outer_ink = smoothstep(0.86, 0.92, UV.y) * lead_clip * 0.94;
		col = mix(secondary_color.rgb, primary_color.rgb * safe_i, smoothstep(0.32, 0.48, UV.y + brush * 0.22));
		col = mix(col, core_color.rgb * (safe_i * 1.04), clamp(core_band, 0.0, 1.0));
		col = mix(col, ink_color.rgb, outer_ink);
		alpha_mask = smoothstep(0.14, 0.30, horn * wake_cut * lead_clip * smoothstep(0.04, 0.18, UV.y + brush * 0.15));
	} else if (mode >= 3.5 && mode < 4.5) {
		// 4: Light Lance / Lightning / Supersonic Streak Ribbon
		float streak = proc_n;
		if (use_vfx_tex > 0.5) {
			float tex_m = sample_tex_val(tiled_uv);
			streak = mix(streak * 0.45, tex_m, 0.72);
		}
		float vein = smoothstep(0.38, 0.52, streak + fres * 0.24);
		col = mix(secondary_color.rgb, primary_color.rgb * safe_i, vein);
		col = mix(col, core_color.rgb * safe_i, clamp(smoothstep(0.66, 0.80, streak) * 0.82, 0.0, 0.85));
		col = mix(col, ink_color.rgb, cel_ink_rim * 0.74);
		alpha_mask = smoothstep(0.20, 0.38, streak + 0.24 + fres * 0.18);
	} else if (mode >= 4.5 && mode < 5.5) {
		// 5: Wind Cyclone / Tornado Funnel
		float shear = sin((UV.x * 8.0 + UV.y * 5.0) * 3.14159265 + TIME * max(abs(scroll_speed), 3.0) * 1.4) * 0.5 + 0.5;
		float blade_v = mix(proc_n, shear, 0.52);
		if (use_vfx_tex > 0.5) {
			float tex_m = sample_tex_val(tiled_uv);
			blade_v = mix(blade_v, tex_m, 0.68);
		}
		float band = smoothstep(0.38, 0.52, blade_v + fres * 0.22);
		col = mix(secondary_color.rgb, primary_color.rgb * safe_i, band);
		col = mix(col, core_color.rgb * safe_i, clamp(smoothstep(0.68, 0.82, blade_v) * 0.78, 0.0, 0.80));
		col = mix(col, ink_color.rgb, cel_ink_rim * 0.72);
		alpha_mask = smoothstep(0.24, 0.40, blade_v + 0.24);
	} else if (mode >= 5.5 && mode < 6.5) {
		// 6: Rotating Cutout Sprite Card (crisp cel alpha + dark ink fringe)
		vec2 p = (UV - vec2(0.5)) * 2.0;
		float r = length(p);
		float ang = TIME * spin_speed;
		float rc = cos(ang);
		float rs = sin(ang);
		vec2 rot_p = vec2(p.x * rc - p.y * rs, p.x * rs + p.y * rc);
		vec2 rot_uv = rot_p * 0.5 + vec2(0.5);
		float in_bounds = step(0.0, rot_uv.x) * step(rot_uv.x, 1.0) * step(0.0, rot_uv.y) * step(rot_uv.y, 1.0);
		float mask_v = 1.0 - smoothstep(0.15, 0.95, r);
		float shade_v = mask_v;
		if (use_vfx_tex > 0.5) {
			vec4 ts = texture(vfx_tex, clamp(rot_uv, vec2(0.0), vec2(1.0)));
			float lum = dot(ts.rgb, vec3(0.32, 0.54, 0.14));
			mask_v = (tex_is_alpha > 0.5 ? ts.a : lum) * in_bounds;
			shade_v = clamp(lum * 0.82 + mask_v * 0.24, 0.0, 1.0);
		}
		float hard_cut = smoothstep(0.20, 0.36, mask_v);
		if (dark_core > 0.5) {
			float obs = smoothstep(0.42, 0.64, mask_v * (0.45 + 0.55 * shade_v));
			float rim_f = smoothstep(0.14, 0.40, mask_v);
			col = mix(mix(secondary_color.rgb, primary_color.rgb * safe_i, rim_f), ink_color.rgb, obs * 0.96);
			alpha_mask = hard_cut;
		} else {
			float card_ink = hard_cut * (1.0 - smoothstep(0.34, 0.48, mask_v));
			col = mix(secondary_color.rgb, primary_color.rgb * safe_i, smoothstep(0.32, 0.52, shade_v));
			col = mix(col, core_color.rgb * safe_i, smoothstep(0.68, 0.82, mask_v * shade_v) * 0.68);
			col = mix(col, ink_color.rgb, card_ink * 0.80);
			alpha_mask = hard_cut * (1.0 - smoothstep(0.86, 0.99, r));
		}
	} else {
		// 7: Sonic Shock Ring / Concentric Wave Crest (crisp inked cel ring)
		vec2 p = (UV - vec2(0.5)) * 2.0;
		float r = length(p);
		float tex_m = 1.0 - smoothstep(0.04, 0.14, abs(r - 0.72));
		if (use_vfx_tex > 0.5) {
			float ang = TIME * spin_speed;
			float rc = cos(ang);
			float rs = sin(ang);
			vec2 rot_p = vec2(p.x * rc - p.y * rs, p.x * rs + p.y * rc);
			vec2 rot_uv = rot_p * 0.5 + vec2(0.5);
			float in_bounds = step(0.0, rot_uv.x) * step(rot_uv.x, 1.0) * step(0.0, rot_uv.y) * step(rot_uv.y, 1.0);
			tex_m = sample_tex_val(clamp(rot_uv, vec2(0.0), vec2(1.0))) * in_bounds;
		}
		float hard_r = smoothstep(0.24, 0.40, tex_m);
		float rim_ink = hard_r * (1.0 - smoothstep(0.38, 0.52, tex_m));
		col = mix(secondary_color.rgb, primary_color.rgb * safe_i, smoothstep(0.32, 0.56, tex_m));
		col = mix(col, core_color.rgb * safe_i, smoothstep(0.72, 0.86, tex_m) * 0.68);
		col = mix(col, ink_color.rgb, rim_ink * 0.82);
		alpha_mask = hard_r * (1.0 - smoothstep(0.86, 0.995, r));
	}

	if (fade_ends > 0.001) {
		float edge_y = smoothstep(0.0, 0.22 * fade_ends, UV.y) * smoothstep(1.0, 1.0 - 0.26 * fade_ends, UV.y);
		alpha_mask *= edge_y;
	}

	ALBEDO = clamp(col, vec3(0.0), vec3(1.26));
	ALPHA = clamp(alpha_mask * base_alpha * life_fade, 0.0, 0.96);
}
