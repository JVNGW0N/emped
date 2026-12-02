class_name AwakeningMovesLoLOrig
extends RefCounted

# Awakened Transformation Special Moveset Module (Wave 7E):
#   - Original 2: CYBER_BLADE (1), GRAVITY_HAMMER (2)
#   - LoL 4:      LOL_YASUO (14), LOL_LEESIN (15), LOL_ZED (16), LOL_LUX (17)
# Pure data module (zero circular preloads of CharacterStyleData).

const SUPPORTED_IDS: Array[int] = [1, 2, 14, 15, 16, 17]
const PROJ_ESPER_WAVE := 0
const PROJ_CYBER_WAVE := 2
const PROJ_SONIC_WAVE := 5
const PROJ_SHURIKEN := 7
static var _cache: Dictionary = {}


static func get_supported_ids() -> Array[int]:
	return SUPPORTED_IDS.duplicate()


static func get_awakened_moves(acc_id: int) -> Dictionary:
	if _cache.has(acc_id):
		return _cache[acc_id]
	var built := _build_for_id(acc_id)
	if not built.is_empty():
		_cache[acc_id] = built
	return built


static func _make_awk_move(
	id: String,
	label: String,
	slot: String,
	special_mode: String,
	damage: float,
	windup: float,
	active: float,
	recovery: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	radius: float,
	fx_color: Color,
	opts: Dictionary = {}
) -> Dictionary:
	var is_ax := (slot == "a_x")
	var mv := {
		"id": id,
		"label": label,
		"slot": slot,
		"special_mode": special_mode,
		"awakened_skill": true,
		"damage": damage,
		"windup": windup,
		"active": active,
		"recovery": recovery,
		"kb_horiz": kb_horiz,
		"kb_vert": kb_vert,
		"hitstun": hitstun,
		"radius": radius,
		"is_strong_mp": false,
		"gains_mp": false,
		"opens_chase": bool(opts.get("opens_chase", false)),
		"spawns_projectile": bool(opts.get("spawns_projectile", false)),
		"proj_kind": int(opts.get("proj_kind", -1)),
		"vfx_style": str(opts.get("vfx_style", "")),
		"fx_color": fx_color,
		"hits": int(opts.get("hits", 1)),
		"breaks_guard": bool(opts.get("breaks_guard", is_ax or slot == "a_b")),
		"causes_knockdown": bool(opts.get("causes_knockdown", slot != "a_s" or is_ax)),
		"hyper_armor": bool(opts.get("hyper_armor", is_ax)),
		"super_armor": bool(opts.get("super_armor", is_ax)),
		"causes_bounce": bool(opts.get("causes_bounce", false)),
		"bounce_vy": float(opts.get("bounce_vy", 8.4)),
		"hitstop_bonus": float(opts.get("hitstop_bonus", 0.036 if is_ax else (0.024 if slot != "a_s" else 0.016))),
		"shape": str(opts.get("shape", "melee")),
		"vfx_element": str(opts.get("vfx_element", "lightning_haki")),
		"motion_style": str(opts.get("motion_style", "beam_cast")),
		"emit_socket": str(opts.get("emit_socket", "right_hand")),
		"step_in_impulse": float(opts.get("step_in_impulse", 6.0)),
		"hit_reaction_kind": str(opts.get("hit_reaction_kind", "knockback" if slot != "a_s" else "heavy")),
	}
	return mv


static func _build_for_id(acc_id: int) -> Dictionary:
	match acc_id:
		1: # CYBER_BLADE — 오버드라이브 각성
			var col := Color(0.24, 0.96, 1.0)
			return {
				"a_s": _make_awk_move(
					"awk_a_s_cyber_plasma3",
					"[각성] 하이퍼 플라즈마 3연검기",
					"a_s",
					"awk_cyber_plasma3",
					7.5, 0.070, 0.22, 0.20, 12.5, 3.4, 0.62, 2.8, col,
					{"spawns_projectile": true, "proj_kind": PROJ_CYBER_WAVE, "vfx_style": "cyber_plasma_slash", "hits": 3, "opens_chase": false, "causes_knockdown": true, "shape": "projectile", "vfx_element": "shadow_cyber", "motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip", "step_in_impulse": 3.0, "hit_reaction_kind": "heavy"}
				),
				"a_b": _make_awk_move(
					"awk_a_b_cyber_orbital",
					"[각성] 오버드라이브 궤도 레이저",
					"a_b",
					"awk_cyber_orbital",
					11.5, 0.095, 0.22, 0.26, 17.5, 5.0, 0.88, 3.2, Color(0.32, 0.98, 1.0),
					{"breaks_guard": true, "causes_knockdown": true, "shape": "line", "vfx_element": "shadow_cyber", "motion_style": "beam_cast", "emit_socket": "weapon_tip", "step_in_impulse": 1.0}
				),
				"a_x": _make_awk_move(
					"awk_z_cyber_dimension",
					"[각성] 차원 절단 광속 일섬!!",
					"a_x",
					"awk_cyber_dimension",
					21.5, 0.115, 0.26, 0.30, 22.0, 7.2, 1.05, 4.0, Color(1.0, 0.88, 0.26),
					{"breaks_guard": true, "hyper_armor": true, "super_armor": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.4, "shape": "melee", "vfx_element": "shadow_cyber", "motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip", "step_in_impulse": 18.0}
				),
				"d_x": _make_awk_move(
					"awk_d_z_cyber_overdrive",
					"[각성] 오버드라이브 팬텀 돌파",
					"d_x",
					"awk_cyber_overdrive_dash",
					10.6, 0.065, 0.22, 0.26, 19.0, 6.0, 0.90, 3.5, col,
					{"breaks_guard": true, "causes_knockdown": true, "shape": "melee", "vfx_element": "shadow_cyber", "motion_style": "dash_shoulder_ram", "emit_socket": "weapon_tip", "step_in_impulse": 17.0}
				),
				"j_x": _make_awk_move(
					"awk_j_z_cyber_rain",
					"[각성] 사이버 메테오 블레이드 레인",
					"j_x",
					"awk_cyber_meteor_rain",
					10.2, 0.080, 0.26, 0.26, 16.5, 4.8, 0.78, 3.6, col,
					{"spawns_projectile": true, "proj_kind": PROJ_CYBER_WAVE, "vfx_style": "cyber_plasma_slash", "hits": 5, "breaks_guard": true, "causes_knockdown": true, "shape": "projectile", "vfx_element": "shadow_cyber", "motion_style": "beam_cast", "emit_socket": "weapon_tip", "step_in_impulse": 0.0}
				),
			}

		2: # GRAVITY_HAMMER — 패왕 중력 각성
			var col := Color(0.68, 0.38, 1.0)
			return {
				"a_s": _make_awk_move(
					"awk_a_s_gravity_blackhole",
					"[각성] 성좌 블랙홀 인력탄",
					"a_s",
					"awk_gravity_blackhole",
					7.2, 0.085, 0.20, 0.22, 13.5, 4.2, 0.72, 5.8, col,
					{"opens_chase": true, "causes_knockdown": false, "shape": "aoe", "vfx_element": "lightning_haki", "motion_style": "beam_cast", "emit_socket": "left_hand", "step_in_impulse": 0.0, "hit_reaction_kind": "heavy"}
				),
				"a_b": _make_awk_move(
					"awk_a_b_gravity_earthshatter",
					"[각성] 성좌 대지 분쇄타",
					"a_b",
					"awk_gravity_earthshatter",
					12.4, 0.110, 0.22, 0.28, 19.5, 7.0, 0.96, 4.4, Color(0.76, 0.44, 1.0),
					{"breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.4, "shape": "aoe", "vfx_element": "lightning_haki", "motion_style": "overhead_slam", "emit_socket": "weapon_tip", "step_in_impulse": 5.5}
				),
				"a_x": _make_awk_move(
					"awk_z_gravity_meteor_impact",
					"[각성] 성좌 메테오 임팩트!!",
					"a_x",
					"awk_gravity_meteor_impact",
					22.5, 0.140, 0.26, 0.32, 22.5, 8.6, 1.08, 5.4, Color(1.0, 0.82, 0.30),
					{"breaks_guard": true, "hyper_armor": true, "super_armor": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.6, "shape": "aoe", "vfx_element": "lightning_haki", "motion_style": "overhead_slam", "emit_socket": "weapon_tip", "step_in_impulse": 4.0}
				),
				"d_x": _make_awk_move(
					"awk_d_z_gravity_vortex",
					"[각성] 성좌 중력 폭풍 회전",
					"d_x",
					"awk_gravity_vortex_spin",
					11.2, 0.075, 0.42, 0.26, 19.0, 6.8, 0.88, 3.6, col,
					{"hits": 4, "breaks_guard": true, "causes_knockdown": true, "shape": "aoe", "vfx_element": "lightning_haki", "motion_style": "spin_slash_360", "emit_socket": "weapon_tip", "step_in_impulse": 12.5}
				),
				"j_x": _make_awk_move(
					"awk_j_z_gravity_nebula",
					"[각성] 패왕 성운 낙하 강타",
					"j_x",
					"awk_gravity_nebula_drop",
					11.0, 0.095, 0.62, 0.30, 19.5, 7.6, 0.96, 4.8, col,
					{"breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.4, "shape": "aoe", "vfx_element": "lightning_haki", "motion_style": "overhead_slam", "emit_socket": "weapon_tip", "step_in_impulse": 4.0}
				),
			}

		14: # LOL_YASUO — 어둠의 인도자 야스오 각성
			var col := Color(1.0, 0.30, 0.08)
			return {
				"a_s": _make_awk_move(
					"awk_a_s_yasuo_tornado",
					"[각성] 강철 폭풍 회오리",
					"a_s",
					"awk_yasuo_crimson_tornado",
					7.6, 0.080, 0.20, 0.22, 8.0, 12.8, 0.96, 3.2, col,
					{"opens_chase": true, "causes_knockdown": false, "shape": "line", "vfx_element": "flame", "motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip", "step_in_impulse": 5.0, "hit_reaction_kind": "launch"}
				),
				"a_b": _make_awk_move(
					"awk_a_b_yasuo_twin",
					"[각성] 질풍 쌍연참",
					"a_b",
					"awk_yasuo_gale_twin",
					11.4, 0.075, 0.24, 0.24, 17.5, 6.2, 0.90, 3.5, Color(1.0, 0.42, 0.12),
					{"hits": 2, "opens_chase": true, "breaks_guard": true, "causes_knockdown": true, "shape": "melee", "vfx_element": "flame", "motion_style": "rapid_flurry", "emit_socket": "weapon_tip", "step_in_impulse": 17.0, "hit_reaction_kind": "launch"}
				),
				"a_x": _make_awk_move(
					"awk_z_yasuo_nightbringer",
					"[각성] 어둠의 최후의 숨결!!",
					"a_x",
					"awk_yasuo_nightbringer_r",
					22.0, 0.095, 0.42, 0.28, 21.0, -5.8, 1.06, 4.0, Color(1.0, 0.24, 0.06),
					{"hits": 3, "breaks_guard": true, "hyper_armor": true, "super_armor": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.6, "shape": "melee", "vfx_element": "flame", "motion_style": "rapid_flurry", "emit_socket": "weapon_tip", "step_in_impulse": 5.0, "hit_reaction_kind": "ground_bounce"}
				),
				"d_x": _make_awk_move(
					"awk_d_z_yasuo_hellfire",
					"[각성] 업화 질풍 돌파",
					"d_x",
					"awk_yasuo_hellfire_dash",
					10.8, 0.065, 0.20, 0.26, 18.5, 6.8, 0.94, 3.6, col,
					{"opens_chase": true, "breaks_guard": true, "causes_knockdown": true, "shape": "melee", "vfx_element": "flame", "motion_style": "spin_slash_360", "emit_socket": "weapon_tip", "step_in_impulse": 16.5, "hit_reaction_kind": "launch"}
				),
				"j_x": _make_awk_move(
					"awk_j_z_yasuo_skyrend",
					"[각성] 어둠의 창공 일섬",
					"j_x",
					"awk_yasuo_sky_rend",
					10.6, 0.085, 0.62, 0.28, 17.5, 8.6, 0.96, 4.6, col,
					{"opens_chase": true, "breaks_guard": true, "causes_knockdown": false, "shape": "aoe", "vfx_element": "flame", "motion_style": "overhead_slam", "emit_socket": "weapon_tip", "step_in_impulse": 6.5, "hit_reaction_kind": "launch"}
				),
			}

		15: # LOL_LEESIN — 폭풍용 리 신 각성
			var col := Color(0.32, 0.90, 1.0)
			return {
				"a_s": _make_awk_move(
					"awk_a_s_leesin_sonic",
					"[각성] 폭풍용 음파 충격탄",
					"a_s",
					"awk_leesin_storm_sonic",
					7.4, 0.065, 0.18, 0.18, 8.5, 2.8, 0.60, 2.4, col,
					{"spawns_projectile": true, "proj_kind": PROJ_SONIC_WAVE, "vfx_style": "leesin_sonic", "causes_knockdown": false, "shape": "projectile", "vfx_element": "lightning_haki", "motion_style": "beam_cast", "emit_socket": "right_hand", "step_in_impulse": 1.0, "hit_reaction_kind": "heavy"}
				),
				"a_b": _make_awk_move(
					"awk_a_b_leesin_resonate",
					"[각성] 뇌룡 공명의 일격",
					"a_b",
					"awk_leesin_thunder_resonate",
					11.8, 0.090, 0.20, 0.26, 17.0, 6.2, 0.95, 4.4, Color(0.46, 0.95, 1.0),
					{"breaks_guard": true, "causes_knockdown": true, "shape": "aoe", "vfx_element": "lightning_haki", "motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 2.0}
				),
				"a_x": _make_awk_move(
					"awk_z_leesin_storm_rage",
					"[각성] 폭풍용의 분노 각성킥!!",
					"a_x",
					"awk_leesin_storm_rage",
					22.8, 0.110, 0.22, 0.30, 29.5, 8.2, 1.06, 4.2, Color(1.0, 0.84, 0.26),
					{"breaks_guard": true, "hyper_armor": true, "super_armor": true, "causes_knockdown": true, "shape": "melee", "vfx_element": "lightning_haki", "motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 7.0}
				),
				"d_x": _make_awk_move(
					"awk_d_z_leesin_dragon_rush",
					"[각성] 폭풍용 뇌격 돌진",
					"d_x",
					"awk_leesin_dragon_rush",
					11.0, 0.065, 0.20, 0.26, 19.5, 6.4, 0.92, 3.7, col,
					{"breaks_guard": true, "causes_knockdown": true, "shape": "melee", "vfx_element": "lightning_haki", "motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 16.5}
				),
				"j_x": _make_awk_move(
					"awk_j_z_leesin_thunder_drop",
					"[각성] 천둥 용권 낙하타",
					"j_x",
					"awk_leesin_thunder_drop",
					10.8, 0.085, 0.62, 0.28, 18.5, 7.2, 0.94, 4.6, col,
					{"breaks_guard": true, "causes_knockdown": true, "shape": "aoe", "vfx_element": "lightning_haki", "motion_style": "air_dive_kick", "emit_socket": "right_foot", "step_in_impulse": 5.5}
				),
			}

		16: # LOL_ZED — 은하계 학살자 제드 각성
			var col := Color(0.86, 0.24, 1.0)
			return {
				"a_s": _make_awk_move(
					"awk_a_s_zed_galaxy_shuriken",
					"[각성] 은하계 그림자 3중 표창",
					"a_s",
					"awk_zed_galaxy_shuriken",
					7.8, 0.070, 0.20, 0.20, 12.5, 3.2, 0.60, 2.5, col,
					{"spawns_projectile": true, "proj_kind": PROJ_SHURIKEN, "vfx_style": "zed_shuriken", "hits": 3, "causes_knockdown": true, "shape": "projectile", "vfx_element": "shadow_cyber", "motion_style": "kunai_throw", "emit_socket": "right_hand", "step_in_impulse": 2.0, "hit_reaction_kind": "heavy"}
				),
				"a_b": _make_awk_move(
					"awk_a_b_zed_shadow_cross",
					"[각성] 그림자 분신 교차참",
					"a_b",
					"awk_zed_shadow_cross",
					11.6, 0.075, 0.20, 0.24, 17.5, 5.4, 0.88, 4.2, Color(0.95, 0.30, 0.78),
					{"breaks_guard": true, "causes_knockdown": true, "shape": "aoe", "vfx_element": "shadow_cyber", "motion_style": "spin_slash_360", "emit_socket": "weapon_tip", "step_in_impulse": 4.0}
				),
				"a_x": _make_awk_move(
					"awk_z_zed_galaxy_mark",
					"[각성] 죽음의 표식·은하계 폭살!!",
					"a_x",
					"awk_zed_galaxy_mark",
					23.0, 0.105, 0.24, 0.30, 21.5, 7.6, 1.06, 4.8, Color(0.76, 0.24, 1.0),
					{"breaks_guard": true, "hyper_armor": true, "super_armor": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.4, "shape": "aoe", "vfx_element": "shadow_cyber", "motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip", "step_in_impulse": 15.0}
				),
				"d_x": _make_awk_move(
					"awk_d_z_zed_nebula_dash",
					"[각성] 성운 그림자 역습",
					"d_x",
					"awk_zed_nebula_dash",
					10.8, 0.065, 0.20, 0.26, 18.5, 6.2, 0.92, 3.6, col,
					{"breaks_guard": true, "causes_knockdown": true, "shape": "melee", "vfx_element": "shadow_cyber", "motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 16.5}
				),
				"j_x": _make_awk_move(
					"awk_j_z_zed_cosmic_drop",
					"[각성] 은하 암살 낙하 일섬",
					"j_x",
					"awk_zed_cosmic_drop",
					10.6, 0.085, 0.62, 0.28, 18.0, 6.8, 0.94, 4.5, col,
					{"breaks_guard": true, "causes_knockdown": true, "shape": "aoe", "vfx_element": "shadow_cyber", "motion_style": "overhead_slam", "emit_socket": "weapon_tip", "step_in_impulse": 10.0}
				),
			}

		17: # LOL_LUX — 원소술사 럭스 각성
			var col := Color(1.0, 0.92, 0.42)
			return {
				"a_s": _make_awk_move(
					"awk_a_s_lux_cosmic_bind",
					"[각성] 우주 빛의 속박 연발",
					"a_s",
					"awk_lux_cosmic_bind",
					7.2, 0.080, 0.20, 0.22, 6.0, 2.0, 1.30, 2.8, col,
					{"causes_knockdown": false, "shape": "line", "vfx_element": "ice_prism", "motion_style": "beam_cast", "emit_socket": "weapon_tip", "step_in_impulse": 2.0, "hit_reaction_kind": "heavy"}
				),
				"a_b": _make_awk_move(
					"awk_a_b_lux_singularity",
					"[각성] 광휘의 특이점 대폭발",
					"a_b",
					"awk_lux_singularity",
					12.0, 0.105, 0.22, 0.26, 18.0, 6.8, 0.94, 4.8, Color(0.96, 0.88, 1.0),
					{"proj_kind": PROJ_ESPER_WAVE, "vfx_style": "lux_starlight", "breaks_guard": true, "causes_knockdown": true, "shape": "aoe", "vfx_element": "ice_prism", "motion_style": "beam_cast", "emit_socket": "weapon_tip", "step_in_impulse": 0.0}
				),
				"a_x": _make_awk_move(
					"awk_z_lux_super_spark",
					"[각성] 초광속 파이널 스파크!!",
					"a_x",
					"awk_lux_super_spark",
					23.5, 0.140, 0.26, 0.34, 24.0, 8.0, 1.08, 3.8, Color(1.0, 0.96, 0.50),
					{"breaks_guard": true, "hyper_armor": true, "super_armor": true, "causes_knockdown": true, "shape": "line", "vfx_element": "ice_prism", "motion_style": "beam_cast", "emit_socket": "weapon_tip", "step_in_impulse": 0.0}
				),
				"d_x": _make_awk_move(
					"awk_d_z_lux_prism_rush",
					"[각성] 성광 프리즘 돌진",
					"d_x",
					"awk_lux_prism_rush",
					10.4, 0.070, 0.20, 0.26, 18.5, 6.2, 0.92, 3.7, col,
					{"breaks_guard": true, "causes_knockdown": true, "shape": "melee", "vfx_element": "ice_prism", "motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 16.0}
				),
				"j_x": _make_awk_move(
					"awk_j_z_lux_starlight_drop",
					"[각성] 은하 성운 대섬광 낙하",
					"j_x",
					"awk_lux_starlight_drop",
					10.8, 0.090, 0.62, 0.28, 18.5, 7.2, 0.94, 4.8, col,
					{"breaks_guard": true, "causes_knockdown": true, "shape": "aoe", "vfx_element": "ice_prism", "motion_style": "overhead_slam", "emit_socket": "weapon_tip", "step_in_impulse": 0.0}
				),
			}
	return {}
