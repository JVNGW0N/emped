class_name CustomFighterLab
extends RefCounted

# Modular Barebones + Commercial Prototype Fighter Builder (DEV Custom Fighter Lab).
# Completely isolated from the 19-Mercenary crossover roster & PVE/progression balance.
# Enforces strict slot-tier skill validation (Z+C poke / Z+X main / Z+XC ultimate) and zero buff skills.

const BODY_PRESET_ORDER: Array[String] = ["slim", "standard", "tall", "heavy"]
const FACE_PRESET_ORDER: Array[String] = ["basic", "wide_smile", "scar_sharp", "goggles"]
const HEAD_PRESET_ORDER: Array[String] = ["none", "messy_hair", "straw_hat", "red_bandana", "ninja_hood"]
const TOP_PRESET_ORDER: Array[String] = ["none", "red_vest", "martial_gi", "street_jacket"]
const BOTTOM_PRESET_ORDER: Array[String] = ["none", "denim_sandals", "gi_pants", "combat_boots"]
const WEAPON_PRESET_ORDER: Array[String] = ["none", "wooden_sword", "steel_staff", "power_gauntlet"]

const SKILL_ZC_ORDER: Array[String] = ["zc_none", "zc_elastic_punch", "zc_flame_bullet", "zc_ice_needle", "zc_shadow_shuriken"]
const SKILL_ZX_ORDER: Array[String] = ["zx_none", "zx_elastic_flurry", "zx_ice_wave", "zx_gale_slash", "zx_flame_pillar"]
const SKILL_ZXC_ORDER: Array[String] = ["zxc_none", "zxc_energy_orb", "zxc_meteor_slam", "zxc_storm_slashes", "zxc_zero_shockwave"]
const DEMO_PRESET_ORDER: Array[String] = ["barebones", "straw_pirate", "shadow_ninja"]

static func get_body_presets() -> Dictionary:
	return {
		"slim": {
			"id": "slim",
			"label": "슬림 · 민첩",
			"badge": "HP 94 · SPD +12% · 가속↑",
			"desc": "날씬하고 경쾌한 실루엣 (SPD +12% / 가속 +18% / HP 94 / 몸싸움 넉백저항 -14%)",
			"hp": 94.0,
			"speed_mult": 1.12,
			"accel_mult": 1.18,
			"reach_mult": 0.96,
			"dmg_mult": 0.96,
			"kb_taken_mult": 1.14,
			"jump_mult": 1.05,
			"capsule_radius": 0.35,
			"capsule_height": 1.64,
			"rig_scale": Vector3(0.86, 0.94, 0.86),
			"stats": {"str": 4, "tec": 6, "spd": 8, "jmp": 7, "def": 4},
		},
		"standard": {
			"id": "standard",
			"label": "표준 · 밸런스",
			"badge": "HP 100 · 균형",
			"desc": "표준 밸런스 체형 (HP 100 / 모든 기본 수치 1.00× 균형)",
			"hp": 100.0,
			"speed_mult": 1.00,
			"accel_mult": 1.00,
			"reach_mult": 1.00,
			"dmg_mult": 1.00,
			"kb_taken_mult": 1.00,
			"jump_mult": 1.00,
			"capsule_radius": 0.40,
			"capsule_height": 1.75,
			"rig_scale": Vector3(1.00, 1.00, 1.00),
			"stats": {"str": 5, "tec": 5, "spd": 5, "jmp": 5, "def": 5},
		},
		"tall": {
			"id": "tall",
			"label": "장신 · 리치",
			"badge": "HP 102 · 리치 +14%",
			"desc": "키 크고 팔다리 긴 체형 (공격 리치 +14% / HP 102 / 회피·민첩 -6%)",
			"hp": 102.0,
			"speed_mult": 0.94,
			"accel_mult": 0.92,
			"reach_mult": 1.14,
			"dmg_mult": 1.02,
			"kb_taken_mult": 0.96,
			"jump_mult": 0.96,
			"capsule_radius": 0.39,
			"capsule_height": 1.96,
			"rig_scale": Vector3(0.92, 1.15, 0.92),
			"stats": {"str": 6, "tec": 7, "spd": 4, "jmp": 4, "def": 5},
		},
		"heavy": {
			"id": "heavy",
			"label": "헤비 · 근육",
			"badge": "HP 112 · 저항 +25% · 파워 +8%",
			"desc": "넓고 묵직한 헤비급 체형 (HP 112 / 넉백저항 +25% / 파워 +8% / SPD -10%)",
			"hp": 112.0,
			"speed_mult": 0.90,
			"accel_mult": 0.88,
			"reach_mult": 1.04,
			"dmg_mult": 1.08,
			"kb_taken_mult": 0.75,
			"jump_mult": 0.94,
			"capsule_radius": 0.48,
			"capsule_height": 1.80,
			"rig_scale": Vector3(1.16, 1.02, 1.14),
			"stats": {"str": 8, "tec": 4, "spd": 3, "jmp": 4, "def": 8},
		},
	}

static func get_face_presets() -> Dictionary:
	return {
		"basic": {
			"id": "basic",
			"label": "기본",
			"tex_path": "res://assets/textures/char/custom_face_basic.png",
		},
		"wide_smile": {
			"id": "wide_smile",
			"label": "땡그란 눈+큰 입",
			"tex_path": "res://assets/textures/char/custom_face_wide_smile.png",
		},
		"scar_sharp": {
			"id": "scar_sharp",
			"label": "흉터+날카로운 눈",
			"tex_path": "res://assets/textures/char/custom_face_scar_sharp.png",
		},
		"goggles": {
			"id": "goggles",
			"label": "고글/선글라스",
			"tex_path": "res://assets/textures/char/custom_face_goggles.png",
		},
	}

static func get_head_presets() -> Dictionary:
	return {
		"none": {"id": "none", "label": "맨머리(노장비)"},
		"messy_hair": {"id": "messy_hair", "label": "더벅머리"},
		"straw_hat": {"id": "straw_hat", "label": "밀짚모자(일반 소품)"},
		"red_bandana": {"id": "red_bandana", "label": "빨간 반다나"},
		"ninja_hood": {"id": "ninja_hood", "label": "닌자 두건"},
	}

static func get_top_presets() -> Dictionary:
	return {
		"none": {
			"id": "none",
			"label": "노장비(맨몸)",
			"accent": Color(0.86, 0.72, 0.58),
		},
		"red_vest": {
			"id": "red_vest",
			"label": "빨간 조끼",
			"accent": Color(0.88, 0.16, 0.16),
		},
		"martial_gi": {
			"id": "martial_gi",
			"label": "무술 도복",
			"accent": Color(0.94, 0.92, 0.86),
		},
		"street_jacket": {
			"id": "street_jacket",
			"label": "스트리트 재킷",
			"accent": Color(0.20, 0.76, 0.96),
		},
	}

static func get_bottom_presets() -> Dictionary:
	return {
		"none": {"id": "none", "label": "노장비(기본 반바지)"},
		"denim_sandals": {"id": "denim_sandals", "label": "청반바지 + 샌들"},
		"gi_pants": {"id": "gi_pants", "label": "도복 하의"},
		"combat_boots": {"id": "combat_boots", "label": "전투 부츠"},
	}

static func get_weapon_presets() -> Dictionary:
	return {
		"none": {
			"id": "none",
			"label": "노장비(맨손)",
			"archetype": "fist",
			"reach_bonus": 0.0,
			"dmg_bonus": 0.0,
			"accent": Color(0.75, 0.82, 0.92),
		},
		"wooden_sword": {
			"id": "wooden_sword",
			"label": "목검",
			"archetype": "sword",
			"reach_bonus": 0.08,
			"dmg_bonus": 0.02,
			"accent": Color(0.76, 0.54, 0.28),
		},
		"steel_staff": {
			"id": "steel_staff",
			"label": "강철 봉",
			"archetype": "heavy",
			"reach_bonus": 0.12,
			"dmg_bonus": 0.03,
			"accent": Color(0.74, 0.84, 0.96),
		},
		"power_gauntlet": {
			"id": "power_gauntlet",
			"label": "파워 건틀릿",
			"archetype": "fist",
			"reach_bonus": 0.03,
			"dmg_bonus": 0.05,
			"accent": Color(0.24, 0.88, 1.0),
		},
	}

static func get_all_skills() -> Dictionary:
	return {
		# --- Z+C TIER: POKE ONLY (약기술 전용, 버프 0개) ---
		"zc_none": {
			"id": "zc_none",
			"tier": "zc",
			"is_buff": false,
			"label": "노장비 (기본 장풍)",
			"short": "기본 장풍",
			"mp_cost": 10.0,
			"special_mode": "custom_zc_ki_wave",
			"element": "martial_impact",
			"color": Color(0.66, 0.86, 1.0),
			"move": {"id": "a_s_custom_ki", "label": "기본 장풍!", "damage": 4.2, "windup": 0.08, "active": 0.16, "recovery": 0.20, "kb_horiz": 9.0, "kb_vert": 2.2, "hitstun": 0.48, "radius": 1.8, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.66, 0.86, 1.0), "motion_style": "kunai_throw", "vfx_element": "martial_impact"},
		},
		"zc_elastic_punch": {
			"id": "zc_elastic_punch",
			"tier": "zc",
			"is_buff": false,
			"label": "탄성 펀치",
			"short": "탄성 펀치",
			"mp_cost": 12.0,
			"special_mode": "custom_zc_elastic_punch",
			"element": "martial_impact",
			"color": Color(0.96, 0.26, 0.28),
			"move": {"id": "a_s_custom_elastic", "label": "탄성 펀치!", "damage": 4.8, "windup": 0.08, "active": 0.18, "recovery": 0.22, "kb_horiz": 13.5, "kb_vert": 3.4, "hitstun": 0.60, "radius": 2.4, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.96, 0.26, 0.28), "motion_style": "rasengan_charge", "vfx_element": "martial_impact"},
		},
		"zc_flame_bullet": {
			"id": "zc_flame_bullet",
			"tier": "zc",
			"is_buff": false,
			"label": "화염 탄환",
			"short": "화염 탄환",
			"mp_cost": 12.0,
			"special_mode": "custom_zc_flame_bullet",
			"element": "flame",
			"color": Color(1.0, 0.38, 0.10),
			"move": {"id": "a_s_custom_flame", "label": "화염 탄환!", "damage": 4.8, "windup": 0.08, "active": 0.16, "recovery": 0.20, "kb_horiz": 11.0, "kb_vert": 2.8, "hitstun": 0.54, "radius": 2.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(1.0, 0.38, 0.10), "motion_style": "kunai_throw", "vfx_element": "flame"},
		},
		"zc_ice_needle": {
			"id": "zc_ice_needle",
			"tier": "zc",
			"is_buff": false,
			"label": "빙결 침",
			"short": "빙결 침",
			"mp_cost": 13.0,
			"special_mode": "custom_zc_ice_needle",
			"element": "ice_prism",
			"color": Color(0.46, 0.92, 1.0),
			"move": {"id": "a_s_custom_ice", "label": "빙결 침 연사!", "damage": 2.4, "windup": 0.08, "active": 0.18, "recovery": 0.20, "kb_horiz": 8.0, "kb_vert": 2.0, "hitstun": 0.52, "radius": 1.8, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.46, 0.92, 1.0), "motion_style": "kunai_throw", "vfx_element": "ice_prism"},
		},
		"zc_shadow_shuriken": {
			"id": "zc_shadow_shuriken",
			"tier": "zc",
			"is_buff": false,
			"label": "그림자 표창",
			"short": "그림자 표창",
			"mp_cost": 12.0,
			"special_mode": "custom_zc_shadow_shuriken",
			"element": "shadow_cyber",
			"color": Color(0.86, 0.20, 0.54),
			"move": {"id": "a_s_custom_shuriken", "label": "그림자 3연 표창!", "damage": 2.2, "windup": 0.07, "active": 0.18, "recovery": 0.20, "kb_horiz": 9.0, "kb_vert": 2.2, "hitstun": 0.48, "radius": 2.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.86, 0.20, 0.54), "motion_style": "kunai_throw", "vfx_element": "shadow_cyber"},
		},

		# --- Z+X TIER: MAIN HEAVY / GUARD-BREAK ONLY (중/강기술 전용, 버프 0개) ---
		"zx_none": {
			"id": "zx_none",
			"tier": "zx",
			"is_buff": false,
			"label": "노장비 (전진 강타)",
			"short": "전진 강타",
			"mp_cost": 20.0,
			"special_mode": "custom_zx_heavy_palm",
			"element": "martial_impact",
			"color": Color(0.95, 0.72, 0.24),
			"move": {"id": "a_b_custom_palm", "label": "전진 강타!", "damage": 5.6, "windup": 0.11, "active": 0.20, "recovery": 0.26, "kb_horiz": 15.5, "kb_vert": 4.8, "hitstun": 0.84, "radius": 2.7, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(0.95, 0.72, 0.24), "motion_style": "dash_shoulder_ram", "vfx_element": "martial_impact"},
		},
		"zx_elastic_flurry": {
			"id": "zx_elastic_flurry",
			"tier": "zx",
			"is_buff": false,
			"label": "탄성 연타 (팔 난타)",
			"short": "탄성 연타",
			"mp_cost": 22.0,
			"special_mode": "custom_zx_elastic_flurry",
			"element": "martial_impact",
			"color": Color(0.96, 0.24, 0.26),
			"move": {"id": "a_b_custom_flurry", "label": "탄성 난타 러시!", "damage": 6.4, "windup": 0.10, "active": 0.34, "recovery": 0.26, "kb_horiz": 18.0, "kb_vert": 5.6, "hitstun": 0.88, "radius": 3.4, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(0.96, 0.24, 0.26), "motion_style": "rapid_flurry", "vfx_element": "martial_impact"},
		},
		"zx_ice_wave": {
			"id": "zx_ice_wave",
			"tier": "zx",
			"is_buff": false,
			"label": "빙결 돌진 파동",
			"short": "빙결 파동",
			"mp_cost": 22.0,
			"special_mode": "custom_zx_ice_wave",
			"element": "ice_prism",
			"color": Color(0.42, 0.94, 1.0),
			"move": {"id": "a_b_custom_ice_wave", "label": "빙결 돌진 파동!", "damage": 5.6, "windup": 0.10, "active": 0.22, "recovery": 0.26, "kb_horiz": 13.5, "kb_vert": 4.2, "hitstun": 1.15, "radius": 2.9, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": false, "fx_color": Color(0.42, 0.94, 1.0), "motion_style": "rasengan_charge", "vfx_element": "ice_prism"},
		},
		"zx_gale_slash": {
			"id": "zx_gale_slash",
			"tier": "zx",
			"is_buff": false,
			"label": "질풍 횡베기",
			"short": "질풍 횡베기",
			"mp_cost": 20.0,
			"special_mode": "custom_zx_gale_slash",
			"element": "wind_blade",
			"color": Color(0.26, 0.92, 0.84),
			"move": {"id": "a_b_custom_gale", "label": "질풍 횡베기!", "damage": 5.8, "windup": 0.09, "active": 0.20, "recovery": 0.25, "kb_horiz": 15.0, "kb_vert": 6.4, "hitstun": 0.88, "radius": 3.3, "is_strong_mp": false, "opens_chase": true, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(0.26, 0.92, 0.84), "motion_style": "spin_slash_360", "vfx_element": "wind_blade"},
		},
		"zx_flame_pillar": {
			"id": "zx_flame_pillar",
			"tier": "zx",
			"is_buff": false,
			"label": "화염 기둥",
			"short": "화염 기둥",
			"mp_cost": 22.0,
			"special_mode": "custom_zx_flame_pillar",
			"element": "flame",
			"color": Color(1.0, 0.34, 0.08),
			"move": {"id": "a_b_custom_pillar", "label": "화염 기둥 폭발!", "damage": 5.8, "windup": 0.12, "active": 0.20, "recovery": 0.28, "kb_horiz": 9.0, "kb_vert": 11.2, "hitstun": 0.90, "radius": 3.1, "is_strong_mp": false, "opens_chase": true, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(1.0, 0.34, 0.08), "motion_style": "beam_cast", "vfx_element": "flame"},
		},

		# --- Z+XC TIER: ULTIMATE SPECIAL ONLY (초필살기 전용, 버프 0개) ---
		"zxc_none": {
			"id": "zxc_none",
			"tier": "zxc",
			"is_buff": false,
			"label": "노장비 (기합 폭발)",
			"short": "기합 폭발",
			"mp_cost": 32.0,
			"special_mode": "custom_zxc_aura_burst",
			"element": "martial_impact",
			"color": Color(1.0, 0.84, 0.28),
			"move": {"id": "z_custom_burst", "label": "기합 폭발!!", "damage": 16.4, "windup": 0.16, "active": 0.24, "recovery": 0.30, "kb_horiz": 19.0, "kb_vert": 7.0, "hitstun": 0.96, "radius": 4.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "fx_color": Color(1.0, 0.84, 0.28), "motion_style": "beam_cast", "vfx_element": "martial_impact"},
		},
		"zxc_energy_orb": {
			"id": "zxc_energy_orb",
			"tier": "zxc",
			"is_buff": false,
			"label": "거대 에너지 구체",
			"short": "거대 구체",
			"mp_cost": 34.0,
			"special_mode": "custom_zxc_energy_orb",
			"element": "lightning_haki",
			"color": Color(0.58, 0.34, 1.0),
			"move": {"id": "z_custom_orb", "label": "거대 에너지 구체!!", "damage": 17.6, "windup": 0.18, "active": 0.24, "recovery": 0.32, "kb_horiz": 20.5, "kb_vert": 7.8, "hitstun": 1.00, "radius": 4.4, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "fx_color": Color(0.58, 0.34, 1.0), "motion_style": "beam_cast", "vfx_element": "lightning_haki"},
		},
		"zxc_meteor_slam": {
			"id": "zxc_meteor_slam",
			"tier": "zxc",
			"is_buff": false,
			"label": "대폭발 낙하타",
			"short": "대폭발 낙하",
			"mp_cost": 34.0,
			"special_mode": "custom_zxc_meteor_slam",
			"element": "flame",
			"color": Color(1.0, 0.34, 0.10),
			"move": {"id": "z_custom_meteor", "label": "대폭발 낙하타!!", "damage": 17.8, "windup": 0.18, "active": 0.24, "recovery": 0.32, "kb_horiz": 21.0, "kb_vert": 8.2, "hitstun": 1.00, "radius": 4.3, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "fx_color": Color(1.0, 0.34, 0.10), "motion_style": "overhead_slam", "vfx_element": "flame"},
		},
		"zxc_storm_slashes": {
			"id": "zxc_storm_slashes",
			"tier": "zxc",
			"is_buff": false,
			"label": "폭풍 3연참",
			"short": "폭풍 3연참",
			"mp_cost": 34.0,
			"special_mode": "custom_zxc_storm_slashes",
			"element": "wind_blade",
			"color": Color(0.24, 0.92, 0.96),
			"move": {"id": "z_custom_storm3", "label": "폭풍 3연참!!", "damage": 17.4, "windup": 0.14, "active": 0.38, "recovery": 0.30, "kb_horiz": 19.5, "kb_vert": 7.2, "hitstun": 0.98, "radius": 3.8, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "fx_color": Color(0.24, 0.92, 0.96), "motion_style": "spin_slash_360", "vfx_element": "wind_blade"},
		},
		"zxc_zero_shockwave": {
			"id": "zxc_zero_shockwave",
			"tier": "zxc",
			"is_buff": false,
			"label": "절대영도 충격파",
			"short": "절대영도",
			"mp_cost": 36.0,
			"special_mode": "custom_zxc_zero_shockwave",
			"element": "ice_prism",
			"color": Color(0.46, 0.94, 1.0),
			"move": {"id": "z_custom_zero", "label": "절대영도 충격파!!", "damage": 16.8, "windup": 0.18, "active": 0.24, "recovery": 0.32, "kb_horiz": 18.0, "kb_vert": 6.4, "hitstun": 1.15, "radius": 4.2, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "fx_color": Color(0.46, 0.94, 1.0), "motion_style": "beam_cast", "vfx_element": "ice_prism"},
		},
	}

static func get_tier_skill_order(tier: String) -> Array[String]:
	match tier:
		"zc":
			return SKILL_ZC_ORDER
		"zx":
			return SKILL_ZX_ORDER
		"zxc":
			return SKILL_ZXC_ORDER
	return []

static func get_tier_skills(tier: String) -> Array[Dictionary]:
	var skills := get_all_skills()
	var out: Array[Dictionary] = []
	for sid in get_tier_skill_order(tier):
		if skills.has(sid):
			var d: Dictionary = skills[sid]
			if not bool(d.get("is_buff", false)) and str(d.get("tier", "")) == tier:
				out.append(d)
	return out

static func is_skill_allowed_for_slot(slot_tier: String, skill_id: String) -> bool:
	var skills := get_all_skills()
	if not skills.has(skill_id):
		return false
	var sk: Dictionary = skills[skill_id]
	if bool(sk.get("is_buff", false)):
		return false
	return str(sk.get("tier", "")) == slot_tier

static func set_slot_skill(cfg: Dictionary, slot_tier: String, skill_id: String) -> bool:
	if not is_skill_allowed_for_slot(slot_tier, skill_id):
		return false
	match slot_tier:
		"zc":
			cfg["skill_zc"] = skill_id
			return true
		"zx":
			cfg["skill_zx"] = skill_id
			return true
		"zxc":
			cfg["skill_zxc"] = skill_id
			return true
	return false

static func get_skill_entry(slot_tier: String, skill_id: String) -> Dictionary:
	var skills := get_all_skills()
	if is_skill_allowed_for_slot(slot_tier, skill_id):
		return (skills[skill_id] as Dictionary).duplicate(true)
	match slot_tier:
		"zc":
			return (skills["zc_none"] as Dictionary).duplicate(true)
		"zx":
			return (skills["zx_none"] as Dictionary).duplicate(true)
		_:
			return (skills["zxc_none"] as Dictionary).duplicate(true)

static func get_barebones_config() -> Dictionary:
	return {
		"enabled": true,
		"name": "노장비 파이터",
		"preset_id": "barebones",
		"body_type": "standard",
		"face_id": "basic",
		"head_id": "none",
		"top_id": "none",
		"bottom_id": "none",
		"weapon_id": "none",
		"skill_zc": "zc_none",
		"skill_zx": "zx_none",
		"skill_zxc": "zxc_none",
	}

static func get_demo_presets() -> Dictionary:
	return {
		"barebones": {
			"id": "barebones",
			"label": "완전 맨몸 (노장비)",
			"desc": "모든 파츠/무기/스킬 OFF — 순수 노장비 기본 바디 & 맨손 기본기",
			"config": get_barebones_config(),
		},
		"straw_pirate": {
			"id": "straw_pirate",
			"label": "밀짚 해적 컨셉 조합",
			"desc": "슬림 체형 + 땡그란 눈·큰 입 + 밀짚모자·더벅머리 + 빨간 조끼 + 청반바지 + 탄성 펀치/탄성 연타/대폭발 낙하타",
			"config": {
				"enabled": true,
				"name": "커스텀 밀짚 해적",
				"preset_id": "straw_pirate",
				"body_type": "slim",
				"face_id": "wide_smile",
				"head_id": "straw_hat",
				"top_id": "red_vest",
				"bottom_id": "denim_sandals",
				"weapon_id": "none",
				"skill_zc": "zc_elastic_punch",
				"skill_zx": "zx_elastic_flurry",
				"skill_zxc": "zxc_meteor_slam",
			},
		},
		"shadow_ninja": {
			"id": "shadow_ninja",
			"label": "그림자 닌자 조합",
			"desc": "슬림 체형 + 흉터·날카로운 눈 + 닌자 두건 + 스트리트 재킷 + 전투 부츠 + 그림자 표창/질풍 횡베기/거대 에너지 구체",
			"config": {
				"enabled": true,
				"name": "커스텀 그림자 닌자",
				"preset_id": "shadow_ninja",
				"body_type": "slim",
				"face_id": "scar_sharp",
				"head_id": "ninja_hood",
				"top_id": "street_jacket",
				"bottom_id": "combat_boots",
				"weapon_id": "none",
				"skill_zc": "zc_shadow_shuriken",
				"skill_zx": "zx_gale_slash",
				"skill_zxc": "zxc_energy_orb",
			},
		},
	}

static func get_demo_preset_config(preset_id: String) -> Dictionary:
	var demos := get_demo_presets()
	if demos.has(preset_id):
		return validate_and_sanitize_config((demos[preset_id] as Dictionary)["config"])
	return get_barebones_config()

static func validate_and_sanitize_config(raw_cfg: Dictionary) -> Dictionary:
	var out := get_barebones_config()
	if raw_cfg.is_empty():
		return out
	out["enabled"] = bool(raw_cfg.get("enabled", true))
	var nm := str(raw_cfg.get("name", "")).strip_edges()
	out["name"] = nm if nm != "" else "커스텀 파이터"
	out["preset_id"] = str(raw_cfg.get("preset_id", "custom"))

	var b_id := str(raw_cfg.get("body_type", "standard"))
	out["body_type"] = b_id if get_body_presets().has(b_id) else "standard"

	var f_id := str(raw_cfg.get("face_id", "basic"))
	out["face_id"] = f_id if get_face_presets().has(f_id) else "basic"

	var h_id := str(raw_cfg.get("head_id", "none"))
	out["head_id"] = h_id if get_head_presets().has(h_id) else "none"

	var t_id := str(raw_cfg.get("top_id", "none"))
	out["top_id"] = t_id if get_top_presets().has(t_id) else "none"

	var bt_id := str(raw_cfg.get("bottom_id", "none"))
	out["bottom_id"] = bt_id if get_bottom_presets().has(bt_id) else "none"

	var w_id := str(raw_cfg.get("weapon_id", "none"))
	out["weapon_id"] = w_id if get_weapon_presets().has(w_id) else "none"

	var s_zc := str(raw_cfg.get("skill_zc", "zc_none"))
	out["skill_zc"] = s_zc if is_skill_allowed_for_slot("zc", s_zc) else "zc_none"

	var s_zx := str(raw_cfg.get("skill_zx", "zx_none"))
	out["skill_zx"] = s_zx if is_skill_allowed_for_slot("zx", s_zx) else "zx_none"

	var s_zxc := str(raw_cfg.get("skill_zxc", "zxc_none"))
	out["skill_zxc"] = s_zxc if is_skill_allowed_for_slot("zxc", s_zxc) else "zxc_none"

	if out["name"] == "노장비 파이터" and not is_barebones(out):
		out["name"] = "커스텀 파이터"
	return out

static func is_barebones(cfg: Dictionary) -> bool:
	return (
		str(cfg.get("head_id", "none")) == "none"
		and str(cfg.get("top_id", "none")) == "none"
		and str(cfg.get("bottom_id", "none")) == "none"
		and str(cfg.get("weapon_id", "none")) == "none"
		and str(cfg.get("skill_zc", "zc_none")) == "zc_none"
		and str(cfg.get("skill_zx", "zx_none")) == "zx_none"
		and str(cfg.get("skill_zxc", "zxc_none")) == "zxc_none"
	)

static func get_weapon_archetype(cfg: Dictionary) -> String:
	var w_id := str(cfg.get("weapon_id", "none"))
	var w_map := get_weapon_presets()
	if w_map.has(w_id):
		return str((w_map[w_id] as Dictionary).get("archetype", "fist"))
	return "fist"

static func get_custom_5stats(cfg: Dictionary) -> Dictionary:
	var clean := validate_and_sanitize_config(cfg)
	var b_cfg: Dictionary = get_body_presets()[clean["body_type"]]
	var base: Dictionary = (b_cfg["stats"] as Dictionary).duplicate()
	match str(clean["weapon_id"]):
		"wooden_sword":
			base["tec"] = clampi(int(base["tec"]) + 1, 1, 10)
		"steel_staff":
			base["tec"] = clampi(int(base["tec"]) + 1, 1, 10)
			base["def"] = clampi(int(base["def"]) + 1, 1, 10)
		"power_gauntlet":
			base["str"] = clampi(int(base["str"]) + 1, 1, 10)
	return base

static func get_accent_color(cfg: Dictionary) -> Color:
	var clean := validate_and_sanitize_config(cfg)
	if str(clean["top_id"]) != "none":
		var t_cfg: Dictionary = get_top_presets()[clean["top_id"]]
		return t_cfg.get("accent", Color(0.28, 0.78, 0.96)) as Color
	if str(clean["weapon_id"]) != "none":
		var w_cfg: Dictionary = get_weapon_presets()[clean["weapon_id"]]
		return w_cfg.get("accent", Color(0.28, 0.78, 0.96)) as Color
	var zxc_cfg := get_skill_entry("zxc", clean["skill_zxc"])
	return zxc_cfg.get("color", Color(0.70, 0.78, 0.90)) as Color

static func _make_mv(
	id: String,
	label: String,
	dmg: float,
	windup: float,
	active: float,
	recovery: float,
	kbh: float,
	kbv: float,
	hitstun: float,
	rad: float,
	is_strong: bool,
	opens_chase: bool,
	fx_col: Color,
	hits: int,
	motion_style: String,
	socket: String,
	step_in: float,
	react: String,
	vfx_elem: String = "martial_impact"
) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"damage": dmg,
		"windup": windup,
		"active": active,
		"recovery": recovery,
		"kb_horiz": kbh,
		"kb_vert": kbv,
		"hitstun": hitstun,
		"radius": rad,
		"is_strong_mp": is_strong,
		"opens_chase": opens_chase,
		"spawns_projectile": false,
		"fx_color": fx_col,
		"hits": hits,
		"gains_mp": true,
		"motion_style": motion_style,
		"emit_socket": socket,
		"step_in_impulse": step_in,
		"hit_reaction_kind": react,
		"vfx_element": vfx_elem,
	}

static func build_runtime_style_cfg(cfg: Dictionary) -> Dictionary:
	var clean := validate_and_sanitize_config(cfg)
	var b_cfg: Dictionary = get_body_presets()[clean["body_type"]]
	var w_cfg: Dictionary = get_weapon_presets()[clean["weapon_id"]]
	var arch := str(w_cfg.get("archetype", "fist"))
	var accent := get_accent_color(clean)
	var reach_total := float(b_cfg["reach_mult"]) + float(w_cfg["reach_bonus"])
	var dmg_total := float(b_cfg["dmg_mult"]) + float(w_cfg["dmg_bonus"])
	var vfx_elem := "wind_blade" if arch == "sword" else "martial_impact"

	var c1_lbl := "목검 횡베기" if arch == "sword" else ("봉 찌르기" if arch == "heavy" else "맨손 잽")
	var c2_lbl := "목검 올려베기" if arch == "sword" else ("봉 횡타" if arch == "heavy" else "스트레이트")
	var c3_lbl := "목검 2연참" if arch == "sword" else ("봉 회전 연타" if arch == "heavy" else "더블 훅")
	var c4_lbl := "회전 베기" if arch == "sword" else ("대시 로우킥" if arch == "fist" else "봉 후려치기")
	var c5_lbl := "일섬 강타" if arch == "sword" else ("분쇄 강타" if arch == "heavy" else "피니시 블로우")
	var sock1 := "weapon_tip" if arch != "fist" else "left_hand"
	var sock2 := "weapon_tip" if arch != "fist" else "right_hand"
	var ms1 := "iaido_draw_slash" if arch == "sword" else "jab_left"
	var ms2 := "cross_right" if arch != "sword" else "spin_slash_360"
	var ms5 := "overhead_slam" if arch == "heavy" else "cross_right"

	var c_combo := [
		_make_mv("c1", c1_lbl, 2.0, 0.075, 0.13, 0.17, 0.85, 0.0, 0.44, 2.15, false, false, accent, 1, ms1, sock1, 4.2, "light", vfx_elem),
		_make_mv("c2", c2_lbl, 2.2, 0.075, 0.13, 0.17, 0.90, 0.0, 0.46, 2.20, false, false, accent, 1, ms2, sock2, 4.6, "light", vfx_elem),
		_make_mv("c3", c3_lbl, 1.5, 0.070, 0.20, 0.19, 0.95, 0.0, 0.48, 2.25, false, false, accent, 2, "rapid_flurry", sock2, 5.0, "light", vfx_elem),
		_make_mv("c4", c4_lbl, 2.5, 0.085, 0.15, 0.21, 1.25, 0.0, 0.52, 2.35, false, false, accent, 1, "roundhouse_kick" if arch == "fist" else "spin_slash_360", "right_foot" if arch == "fist" else "weapon_tip", 5.6, "heavy", vfx_elem),
		_make_mv("c5", c5_lbl, 3.4, 0.105, 0.18, 0.28, 12.8, 4.2, 0.72, 2.45, false, true, accent, 1, ms5, sock2, 6.4, "knockback", vfx_elem),
	]
	c_combo[4]["causes_knockdown"] = true
	c_combo[4]["causes_bounce"] = true
	c_combo[4]["bounce_vy"] = 8.0

	var x_combo := [
		_make_mv("x1", "강타 경직타", 4.6, 0.12, 0.18, 0.24, 1.6, 1.8, 0.84, 2.30, true, false, accent, 1, "overhead_slam" if arch == "heavy" else "uppercut_launch", sock2, 5.2, "heavy", vfx_elem),
		_make_mv("x2", "어퍼 런처", 5.0, 0.11, 0.18, 0.26, 1.5, 9.8, 1.00, 2.35, true, true, accent, 1, "uppercut_launch", sock2, 5.6, "launch", vfx_elem),
		_make_mv("x3", "헤비 피니시", 6.2, 0.13, 0.20, 0.30, 14.5, 5.0, 0.82, 2.50, true, false, accent, 1, "overhead_slam", sock2, 6.5, "knockback", vfx_elem),
	]
	x_combo[2]["causes_knockdown"] = true
	x_combo[2]["causes_bounce"] = true

	var cx_branch := _make_mv("cx_branch", "콤보 올려치기", 4.9, 0.078, 0.18, 0.22, 1.6, 9.8, 1.02, 2.35, true, true, accent, 1, "uppercut_launch", sock2, 5.5, "launch", vfx_elem)
	var d_c := _make_mv("d_c", "대시 숄더 어택", 2.6, 0.068, 0.17, 0.21, 2.3, 0.8, 0.66, 2.15, false, false, accent, 1, "dash_shoulder_ram", "chest", 6.2, "heavy", vfx_elem)
	var d_x := _make_mv("d_x", "대시 회전 킥", 5.2, 0.095, 0.20, 0.28, 13.8, 4.4, 0.72, 2.35, true, true, accent, 1, "roundhouse_kick" if arch == "fist" else "spin_slash_360", "right_foot" if arch == "fist" else "weapon_tip", 7.2, "launch", vfx_elem)
	var air_c := _make_mv("air_c", "공중 회전차기", 2.5, 0.075, 0.24, 0.28, 5.8, 2.4, 0.50, 2.20, false, false, accent, 1, "roundhouse_kick" if arch == "fist" else "spin_slash_360", "right_foot" if arch == "fist" else "weapon_tip", 4.3, "light", vfx_elem)
	var air_x := _make_mv("air_x", "공중 급강하 강타", 5.4, 0.095, 0.36, 0.32, 8.8, 3.6, 0.76, 2.65, true, false, accent, 1, "air_dive_kick" if arch == "fist" else "overhead_slam", "right_foot" if arch == "fist" else "weapon_tip", 6.0, "ground_bounce", vfx_elem)
	air_x["causes_bounce"] = true
	air_x["bounce_vy"] = 8.2

	return {
		"id": CharacterStyleData.StyleId.BRAWLER,
		"category": "커스텀",
		"name": str(clean["name"]),
		"hotkey": "DEV",
		"desc": "%s · %s" % [str(b_cfg["label"]), str(w_cfg["label"])],
		"stats": get_custom_5stats(clean),
		"color": accent,
		"visor_color": accent.lightened(0.35),
		"capsule_radius": float(b_cfg["capsule_radius"]),
		"capsule_height": float(b_cfg["capsule_height"]),
		"max_hp": float(b_cfg["hp"]),
		"max_mp": 100.0,
		"speed_mult": float(b_cfg["speed_mult"]),
		"accel_mult": float(b_cfg["accel_mult"]),
		"atk_speed_mult": 1.0,
		"jump_mult": float(b_cfg["jump_mult"]),
		"reach_mult": reach_total,
		"dmg_mult": dmg_total,
		"kb_taken_mult": float(b_cfg["kb_taken_mult"]),
		"chase_speed": 26.0,
		"c_combo": c_combo,
		"c_chase": _make_mv("c_chase", "공중 추격 강타", 5.6, 0.08, 0.20, 0.32, 11.2, 3.6, 0.68, 2.30, true, false, accent, 1, "cross_right", sock2, 7.2, "knockback", vfx_elem),
		"x_combo": x_combo,
		"cx_branch": cx_branch,
		"x_chase": [
			_make_mv("x_chase", "공중 도약 스매시", 5.6, 0.08, 0.22, 0.32, 10.8, -2.5, 0.66, 2.35, true, false, accent, 1, "overhead_slam", sock2, 6.4, "ground_bounce", vfx_elem),
		],
		"air_c": air_c,
		"air_x": air_x,
		"d_c": d_c,
		"d_x": d_x,
	}

static func build_runtime_accessory_cfg(cfg: Dictionary) -> Dictionary:
	var clean := validate_and_sanitize_config(cfg)
	var sk_zc := get_skill_entry("zc", clean["skill_zc"])
	var sk_zx := get_skill_entry("zx", clean["skill_zx"])
	var sk_zxc := get_skill_entry("zxc", clean["skill_zxc"])
	var b_cfg: Dictionary = get_body_presets()[clean["body_type"]]
	var accent := get_accent_color(clean)
	return {
		"id": -1,
		"universe": "커스텀",
		"category": "DEV 연구실",
		"name": str(clean["name"]),
		"short": str(clean["name"]),
		"hotkey": "DEV",
		"mp_cost": float(sk_zxc.get("mp_cost", 32.0)),
		"dash_mp_cost": 22.0,
		"air_mp_cost": 22.0,
		"aim_weak_mp_cost": float(sk_zc.get("mp_cost", 10.0)),
		"aim_strong_mp_cost": float(sk_zx.get("mp_cost", 20.0)),
		"color": accent,
		"stat_mod": {"str": 0, "tec": 0, "spd": 0, "jmp": 0, "def": 0},
		"desc": "[%s] Z+C %s / Z+X %s / Z+XC %s" % [
			str(b_cfg["label"]),
			str(sk_zc["short"]),
			str(sk_zx["short"]),
			str(sk_zxc["short"]),
		],
	}
