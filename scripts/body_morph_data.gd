class_name BodyMorphData
extends RefCounted

# Wave 19: 3-Body Archetype System (날렵이 / 평범이 / 뚱이) × Universal Skill Morphing (1 Skill -> 3 Body Morphs).
# - 원/중/근 구분 폐기 (단일 깡맨몸 베이스 + 체형 3종)
# - 같은 포괄 스킬 1개(예: A 발차기, B 돌진격, C 강타/어퍼, D 필살 슬램)를 3체형 중 어디에 끼우느냐에 따라
#   완전히 다른 판정·콤보 역할로 변형 작동:
#   1) 날렵이 (Agile / 하사마 스타일): 공중 연타 콤보 위주 + 공중 바운딩 1회 추가
#   2) 평범이 (Balanced / 솔 배드가이·라그나 스타일): 지상 바운딩 콤보 위주 + 밸런스 연계
#   3) 뚱이   (Heavy / 세비지 버서커·마이티 팔라딘 스타일): 땅찍(다운 슬램) + 확정 고데미지 + 대형 넉백 (콤보 중요도 낮음)

const BODY_AGILE := "body_agile"
const BODY_BALANCED := "body_balanced"
const BODY_HEAVY := "body_heavy"

const BODY_ORDER: Array[String] = [
	BODY_AGILE,
	BODY_BALANCED,
	BODY_HEAVY,
]

const NET_CODE_TO_BODY := {
	"a": BODY_AGILE,
	"b": BODY_BALANCED,
	"h": BODY_HEAVY,
}

const BODY_TO_NET_CODE := {
	BODY_AGILE: "a",
	BODY_BALANCED: "b",
	BODY_HEAVY: "h",
}

# 4 Universal Skill Slots (1/2/3/4) — identical skill equipped on all 3 bodies, morphed by body!
const UNIVERSAL_SKILLS: Array[Dictionary] = [
	{
		"slot_num": 1,
		"slot_key": "a_s",
		"input_key": "Z+C",
		"universal_id": "skill_kick",
		"universal_name": "A. 발차기",
		"short": "발차기",
	},
	{
		"slot_num": 2,
		"slot_key": "d_x",
		"input_key": "D+XC",
		"universal_id": "skill_rush",
		"universal_name": "B. 돌진격",
		"short": "돌진격",
	},
	{
		"slot_num": 3,
		"slot_key": "a_b",
		"input_key": "Z+X",
		"universal_id": "skill_upper",
		"universal_name": "C. 강타/어퍼",
		"short": "강타",
	},
	{
		"slot_num": 4,
		"slot_key": "a_x",
		"input_key": "Z+XC",
		"universal_id": "skill_slam",
		"universal_name": "D. 필살 슬램",
		"short": "슬램",
	},
]

static var _cache: Dictionary = {}


static func is_valid_body_id(body_id: String) -> bool:
	return body_id in BODY_ORDER


static func get_body_slot_index(body_id: String) -> int:
	return BODY_ORDER.find(body_id)


static func get_body_id_by_slot(slot_idx: int) -> String:
	if slot_idx >= 0 and slot_idx < BODY_ORDER.size():
		return BODY_ORDER[slot_idx]
	return BODY_AGILE


static func encode_net_code(body_id: String) -> String:
	return str(BODY_TO_NET_CODE.get(body_id, ""))


static func decode_net_code(code: String) -> String:
	return str(NET_CODE_TO_BODY.get(code, ""))


static func get_backing_accessory_id(body_id: String) -> CharacterStyleData.AccessoryId:
	match body_id:
		BODY_AGILE:
			return CharacterStyleData.AccessoryId.LOL_LEESIN
		BODY_BALANCED:
			return CharacterStyleData.AccessoryId.RUBBER_FIST
		BODY_HEAVY:
			return CharacterStyleData.AccessoryId.OP_KAIDO
	return CharacterStyleData.AccessoryId.LOL_LEESIN


static func get_body_id_for_accessory(acc_id: int) -> String:
	match acc_id:
		int(CharacterStyleData.AccessoryId.LOL_LEESIN):
			return BODY_AGILE
		int(CharacterStyleData.AccessoryId.RUBBER_FIST):
			return BODY_BALANCED
		int(CharacterStyleData.AccessoryId.OP_KAIDO):
			return BODY_HEAVY
	return ""


static func get_body_meta(body_id: String) -> Dictionary:
	var cfg := get_body_config(body_id)
	if cfg.is_empty():
		return {}
	return {
		"id": body_id,
		"slot_num": get_body_slot_index(body_id) + 1,
		"name": str(cfg["name"]),
		"short": str(cfg["short"]),
		"role": str(cfg["role_badge"]),
		"combo_style": str(cfg["combo_style"]),
		"gimmick": str(cfg["gimmick"]),
		"desc": str(cfg["desc"]),
		"color": cfg["color"] as Color,
		"accent": cfg["accent"] as Color,
		"hp": float(cfg["max_hp"]),
		"backing_acc_id": get_backing_accessory_id(body_id),
		"morph_summary": cfg["morph_summary"] as Array,
	}


static func get_body_palette(body_id: String) -> Dictionary:
	match body_id:
		BODY_AGILE:
			# Sleek lean agile fighter: crisp dark navy tights + cyan accents + warm skin
			return {
				"primary": Color(0.16, 0.72, 0.92),
				"secondary": Color(0.10, 0.14, 0.22),
				"inner": Color(0.93, 0.75, 0.62),
				"skin": Color(0.93, 0.75, 0.62),
				"hair": Color(0.08, 0.12, 0.20),
				"pants": Color(0.11, 0.14, 0.22),
				"glove": Color(0.18, 0.78, 0.96),
				"shoe": Color(0.12, 0.16, 0.24),
				"rim": Color(0.32, 0.92, 1.0),
			}
		BODY_BALANCED:
			# Balanced hero (Sol / Ragna / Jin feel): clean white-charcoal training top + crimson wraps
			return {
				"primary": Color(0.86, 0.20, 0.22),
				"secondary": Color(0.16, 0.17, 0.22),
				"inner": Color(0.94, 0.92, 0.88),
				"skin": Color(0.93, 0.74, 0.60),
				"hair": Color(0.12, 0.10, 0.14),
				"pants": Color(0.15, 0.17, 0.24),
				"glove": Color(0.84, 0.16, 0.18),
				"shoe": Color(0.14, 0.14, 0.18),
				"rim": Color(1.0, 0.66, 0.26),
			}
		BODY_HEAVY:
			# Heavy powerhouse bruiser (Savage Berserker / Mighty Paladin feel): amber-gold + charcoal iron + warm skin
			return {
				"primary": Color(0.86, 0.56, 0.14),
				"secondary": Color(0.18, 0.14, 0.14),
				"inner": Color(0.92, 0.72, 0.56),
				"skin": Color(0.91, 0.71, 0.56),
				"hair": Color(0.18, 0.12, 0.10),
				"pants": Color(0.18, 0.15, 0.14),
				"glove": Color(0.88, 0.52, 0.12),
				"shoe": Color(0.18, 0.14, 0.12),
				"rim": Color(1.0, 0.76, 0.22),
			}
	return {}


static func get_body_config(body_id: String) -> Dictionary:
	if not is_valid_body_id(body_id):
		return {}
	if _cache.has(body_id):
		return (_cache[body_id] as Dictionary).duplicate(true)
	var built: Dictionary = {}
	match body_id:
		BODY_AGILE:
			built = _build_agile()
		BODY_BALANCED:
			built = _build_balanced()
		BODY_HEAVY:
			built = _build_heavy()
	if not built.is_empty():
		built["reach_mult"] = float(built.get("reach_mult", 1.0))
		built["speed_mult"] = float(built.get("speed_mult", 1.0))
		built["jump_mult"] = float(built.get("jump_mult", 1.0))
		built["atk_speed_mult"] = float(built.get("atk_speed_mult", 1.0))
		built["kb_taken_mult"] = float(built.get("kb_taken_mult", 1.0))
		built["chase_speed"] = float(built.get("chase_speed", 24.0))
		if built.has("dash_c") and not built.has("d_c"):
			built["d_c"] = built["dash_c"]
		if built.has("dash_x") and not built.has("d_x"):
			built["d_x"] = built["dash_x"]
		if not built.has("c_chase") and built.has("air_c"):
			var cc: Dictionary = (built["air_c"] as Dictionary).duplicate(true)
			cc["id"] = "c_chase"
			built["c_chase"] = cc
		if not built.has("x_chase") and built.has("air_x"):
			var xc: Dictionary = (built["air_x"] as Dictionary).duplicate(true)
			xc["id"] = "x_chase"
			built["x_chase"] = xc
	_cache[body_id] = built
	return built.duplicate(true)


static func _make_move(
	id: String,
	label: String,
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
	var mv := {
		"id": id,
		"label": label,
		"damage": damage,
		"windup": windup,
		"active": active,
		"recovery": recovery,
		"kb_horiz": kb_horiz,
		"kb_vert": kb_vert,
		"hitstun": hitstun,
		"radius": radius,
		"is_strong_mp": bool(opts.get("is_strong_mp", false)),
		"gains_mp": bool(opts.get("gains_mp", true)),
		"opens_chase": bool(opts.get("opens_chase", false)),
		"spawns_projectile": bool(opts.get("spawns_projectile", false)),
		"breaks_guard": bool(opts.get("breaks_guard", false)),
		"causes_knockdown": bool(opts.get("causes_knockdown", false)),
		"causes_bounce": bool(opts.get("causes_bounce", false)),
		"bounce_vy": float(opts.get("bounce_vy", 7.8)),
		"kneel_stagger": bool(opts.get("kneel_stagger", false)),
		"hyper_armor": bool(opts.get("hyper_armor", false)),
		"ground_slam_crush": bool(opts.get("ground_slam_crush", false)),
		"extra_air_bound": bool(opts.get("extra_air_bound", false)),
		"fx_color": fx_color,
		"motion_style": str(opts.get("motion_style", "cross_right")),
		"emit_socket": str(opts.get("emit_socket", "right_hand")),
		"step_in_impulse": float(opts.get("step_in_impulse", 4.2)),
		"vfx_element": str(opts.get("vfx_element", "martial_impact")),
		"hitstop_bonus": float(opts.get("hitstop_bonus", 0.0)),
	}
	if opts.has("melee_reach"):
		mv["melee_reach"] = float(opts["melee_reach"])
	if opts.has("fighter_hit_reaction"):
		mv["fighter_hit_reaction"] = str(opts["fighter_hit_reaction"])
	if opts.has("hits"):
		mv["hits"] = int(opts["hits"])
	if opts.has("special_mode"):
		mv["special_mode"] = str(opts["special_mode"])
	if opts.has("mp_cost"):
		mv["mp_cost"] = float(opts["mp_cost"])
		mv["is_special_skill"] = true
		mv["gains_mp"] = false
	if opts.has("slot"):
		mv["slot"] = str(opts["slot"])
	return mv


# ==============================================================================
# 1. ⚡ 날렵이 (Agile / 호리호리 — 공중 연타 콤보 + 공중 추가 바운딩!)
# ==============================================================================
static func _build_agile() -> Dictionary:
	var col_c := Color(0.24, 0.90, 1.0)
	var col_s := Color(0.58, 0.96, 1.0)
	return {
		"id": BODY_AGILE,
		"name": "날렵이",
		"short": "날렵이",
		"role_badge": "공중 연타",
		"combo_style": "공중 연타 콤보 · 추가 공중 바운딩",
		"native_style": CharacterStyleData.StyleId.SPY,
		"weapon_archetype": "fist",
		"color": col_c,
		"accent": col_s,
		"max_hp": 94.0,
		"max_mp": 100.0,
		"max_guard_hp": 95.0,
		"move_speed": 8.4,
		"dash_speed": 14.8,
		"jump_velocity": 11.4,
		"speed_mult": 1.12,
		"jump_mult": 1.08,
		"reach_mult": 0.98,
		"atk_speed_mult": 1.04,
		"kb_taken_mult": 1.12,
		"capsule_radius": 0.35,
		"capsule_height": 1.66,
		"rig_scale": Vector3(0.84, 0.96, 0.84),
		"stats": {"str": 5, "tec": 9, "spd": 9, "jmp": 9, "def": 4},
		"gimmick": "호리호리 · 공중 연타 콤보 · 포괄 스킬이 공중 추격/추가 바운딩으로 변형!",
		"desc": "빠른 기동과 공중 연타 특화 체형. 같은 발차기·돌진격·어퍼를 껴도 공중 띄우기 & 공중 추가 바운딩 버전으로 작동!",
		"awk_title": "질풍 공중 각성!!",
		"awk_color": col_c,
		"morph_summary": [
			"A.발차기(Z+C) → 공중 3연 발차기 (공중 바운딩 +1회!)",
			"B.돌진격(D+XC) → 초고속 급습 띄우기 (V 점프캔슬!)",
			"C.강타(Z+X) → 초풍 수직 2단 어퍼 (에어 콤보 직결!)",
			"D.슬램(Z+XC) → 공중 6연타 난무 피니시!",
		],
		"c_combo": [
			_make_move("c1", "고속 잽", 1.5, 0.068, 0.11, 0.19, 0.24, 0.0, 0.58, 1.85, col_c, {
				"motion_style": "jab_left", "emit_socket": "left_hand", "step_in_impulse": 4.2, "melee_reach": 1.85,
			}),
			_make_move("c2", "연속 하이킥", 1.7, 0.072, 0.11, 0.20, 0.26, 0.0, 0.60, 1.90, col_c, {
				"motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 4.5, "melee_reach": 1.90,
			}),
			_make_move("c3", "회전 니킥", 2.0, 0.076, 0.12, 0.21, 0.28, 0.0, 0.68, 1.92, col_s, {
				"motion_style": "cross_right", "emit_socket": "right_hand", "step_in_impulse": 4.8, "melee_reach": 1.92,
			}),
			_make_move("c4", "수직 올려차기 (띄우기!)", 2.8, 0.082, 0.15, 0.23, 0.34, 9.2, 1.12, 2.02, col_c, {
				"opens_chase": true, "motion_style": "uppercut_launch", "emit_socket": "right_foot",
				"step_in_impulse": 5.4, "vfx_element": "lightning_haki", "hitstop_bonus": 0.014,
			}),
		],
		"cx_branch": _make_move("cx_branch", "질풍 올려차기 (공중 시동!)", 3.8, 0.078, 0.15, 0.22, 0.30, 9.4, 1.15, 2.05, col_c, {
			"is_strong_mp": true, "opens_chase": true,
			"motion_style": "uppercut_launch", "emit_socket": "right_foot", "step_in_impulse": 5.6,
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
		}),
		"x_combo": [
			_make_move("x1", "급소 찌르기 (그로기)", 3.4, 0.088, 0.13, 0.22, 0.22, 0.0, 0.86, 1.95, col_c, {
				"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
				"motion_style": "cross_right", "emit_socket": "right_hand", "step_in_impulse": 4.8, "hitstop_bonus": 0.012,
			}),
			_make_move("x2", "고속 수직 띄우기!", 4.0, 0.084, 0.15, 0.22, 0.32, 9.4, 1.15, 2.04, col_s, {
				"is_strong_mp": true, "opens_chase": true,
				"motion_style": "uppercut_launch", "emit_socket": "right_hand", "step_in_impulse": 5.4,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
			}),
		],
		"dash_c": _make_move("d_c", "로우 슬라이딩 (그로기)", 3.0, 0.072, 0.15, 0.22, 0.24, 0.0, 0.86, 2.05, col_c, {
			"kneel_stagger": true, "fighter_hit_reaction": "kneel",
			"motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 12.2,
		}),
		"dash_x": _make_move("d_x", "질풍 상승 킥!", 4.2, 0.082, 0.16, 0.24, 0.38, 9.2, 1.10, 2.10, col_s, {
			"is_strong_mp": true, "opens_chase": true,
			"motion_style": "uppercut_launch", "emit_socket": "right_foot", "step_in_impulse": 13.0,
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.015,
		}),
		"air_c": _make_move("air_c", "공중 3연타 킥!", 3.2, 0.064, 0.18, 0.18, 0.36, 5.4, 0.90, 2.15, col_c, {
			"opens_chase": true, "hits": 3,
			"motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 4.2,
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.010,
		}),
		"air_x": _make_move("air_x", "공중 추가 바운딩 킥!", 3.8, 0.076, 0.16, 0.21, 0.38, -5.8, 0.98, 2.25, col_s, {
			"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 8.2, "extra_air_bound": true, "opens_chase": true,
			"motion_style": "overhead_slam", "emit_socket": "right_foot", "step_in_impulse": 3.4,
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
		}),
		"specials": {
			# A. 발차기 -> 날렵이 변형: 공중 3연 발차기 + 공중 바운딩 1회 추가!
			"a_s": _make_move("morph_agile_kick", "[날렵·발차기] 공중 3연 바운딩 킥!", 4.8, 0.072, 0.24, 0.21, 0.34, 8.8, 1.12, 2.25, col_c, {
				"slot": "a_s", "mp_cost": 12.0, "special_mode": "morph_agile_kick",
				"opens_chase": true, "causes_bounce": true, "bounce_vy": 8.4, "extra_air_bound": true, "hits": 3,
				"motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 6.4,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
			}),
			# B. 돌진격 -> 날렵이 변형: 초고속 급습 띄우기!
			"d_x": _make_move("morph_agile_rush", "[날렵·돌진격] 초고속 급습 띄우기!", 4.6, 0.070, 0.22, 0.22, 0.40, 8.8, 1.06, 2.35, col_s, {
				"slot": "d_x", "mp_cost": 18.0, "special_mode": "morph_agile_rush", "opens_chase": true,
				"motion_style": "dash_shoulder_ram", "emit_socket": "right_hand", "step_in_impulse": 15.2,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.015,
			}),
			# C. 강타/어퍼 -> 날렵이 변형: 초풍 수직 2단 어퍼!
			"a_b": _make_move("morph_agile_upper", "[날렵·강타] 초풍 수직 2단 어퍼!", 5.8, 0.082, 0.22, 0.23, 0.34, 9.6, 1.15, 2.30, col_c, {
				"slot": "a_b", "mp_cost": 20.0, "special_mode": "morph_agile_upper", "opens_chase": true, "hits": 2,
				"motion_style": "uppercut_launch", "emit_socket": "right_hand", "step_in_impulse": 6.8,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
			}),
			# D. 필살 슬램 -> 날렵이 변형: 공중 6연타 난무 피니시!
			"a_x": _make_move("morph_agile_slam", "[날렵·슬램] 공중 6연타 난무 피니시!", 11.6, 0.110, 0.50, 0.28, 7.6, 6.8, 1.02, 2.45, col_c, {
				"slot": "a_x", "mp_cost": 30.0, "special_mode": "morph_agile_slam", "breaks_guard": true,
				"causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.0, "hits": 6, "hyper_armor": true,
				"motion_style": "rapid_flurry", "emit_socket": "right_foot", "step_in_impulse": 7.4,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
			}),
			"j_x": _make_move("morph_agile_air_fin", "[날렵·공중] 에어 스크류 바운딩!", 5.4, 0.078, 0.38, 0.24, 0.55, -6.2, 1.02, 2.75, col_s, {
				"slot": "j_x", "mp_cost": 20.0, "special_mode": "morph_agile_air_fin",
				"causes_bounce": true, "bounce_vy": 8.4, "extra_air_bound": true, "opens_chase": true,
				"motion_style": "overhead_slam", "emit_socket": "right_foot", "step_in_impulse": 4.2,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
			}),
		},
	}


# ==============================================================================
# 2. ⚖️ 평범이 (Balanced / 솔 배드가이·라그나 — 지상 바운딩 콤보 위주!)
# ==============================================================================
static func _build_balanced() -> Dictionary:
	var col_r := Color(0.96, 0.26, 0.22)
	var col_g := Color(1.0, 0.78, 0.24)
	return {
		"id": BODY_BALANCED,
		"name": "평범이",
		"short": "평범이",
		"role_badge": "지상 바운딩",
		"combo_style": "지상 바운딩 콤보 · 밸런스 연계",
		"native_style": CharacterStyleData.StyleId.BRAWLER,
		"weapon_archetype": "fist",
		"color": col_r,
		"accent": col_g,
		"max_hp": 102.0,
		"max_mp": 100.0,
		"max_guard_hp": 100.0,
		"move_speed": 7.6,
		"dash_speed": 13.6,
		"jump_velocity": 10.6,
		"speed_mult": 1.00,
		"jump_mult": 1.00,
		"reach_mult": 1.02,
		"atk_speed_mult": 1.00,
		"kb_taken_mult": 1.00,
		"capsule_radius": 0.40,
		"capsule_height": 1.75,
		"rig_scale": Vector3(1.00, 1.00, 1.00),
		"stats": {"str": 7, "tec": 7, "spd": 7, "jmp": 6, "def": 6},
		"gimmick": "표준 밸런스 · 지상 바운딩 콤보 · 포괄 스킬이 바닥 바운스 연계로 변형!",
		"desc": "솔 배드가이/라그나 감성의 표준 밸런스 체형. 같은 발차기·돌진격·강타를 껴도 바닥 바운딩 리듬 콤보 버전으로 작동!",
		"awk_title": "화염 바운딩 각성!!",
		"awk_color": col_r,
		"morph_summary": [
			"A.발차기(Z+C) → 바운딩 도끼차기 (바닥 튕김 후 지상추격!)",
			"B.돌진격(D+XC) → 바운딩 돌파 강타 (C/X/스킬 연계!)",
			"C.강타(Z+X) → 그라운드 바운딩 펀치 (가브 + 바운스!)",
			"D.슬램(Z+XC) → 바운딩 3연 강타 피니시!",
		],
		"c_combo": [
			_make_move("c1", "원 잽", 1.9, 0.078, 0.12, 0.21, 0.26, 0.0, 0.58, 1.92, col_g, {
				"motion_style": "jab_left", "emit_socket": "left_hand", "step_in_impulse": 4.0, "melee_reach": 1.92,
			}),
			_make_move("c2", "투 스트레이트", 2.1, 0.080, 0.12, 0.22, 0.28, 0.0, 0.60, 1.96, col_g, {
				"motion_style": "cross_right", "emit_socket": "right_hand", "step_in_impulse": 4.4, "melee_reach": 1.96,
			}),
			_make_move("c3", "미들 훅", 2.5, 0.086, 0.14, 0.23, 0.34, 0.0, 0.68, 2.00, col_r, {
				"motion_style": "cross_right", "emit_socket": "left_hand", "step_in_impulse": 4.8, "melee_reach": 2.00, "hitstop_bonus": 0.012,
			}),
			_make_move("c4", "바운딩 내려찍기!", 3.4, 0.094, 0.16, 0.25, 1.6, -4.5, 0.96, 2.08, col_r, {
				"causes_bounce": true, "bounce_vy": 8.0, "opens_chase": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 5.2,
				"vfx_element": "flame", "hitstop_bonus": 0.016,
			}),
		],
		"cx_branch": _make_move("cx_branch", "바운딩 브레이커 (지상 바운스!)", 4.6, 0.088, 0.16, 0.24, 0.60, -4.8, 1.02, 2.10, col_r, {
			"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 8.2, "opens_chase": true,
			"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 5.6,
			"vfx_element": "flame", "hitstop_bonus": 0.018,
		}),
		"x_combo": [
			_make_move("x1", "복부 강타 (그로기)", 4.2, 0.098, 0.14, 0.24, 0.26, 0.0, 0.88, 2.02, col_g, {
				"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
				"motion_style": "cross_right", "emit_socket": "right_hand", "step_in_impulse": 4.8, "hitstop_bonus": 0.014,
			}),
			_make_move("x2", "지상 바운딩 어퍼!", 4.8, 0.094, 0.16, 0.24, 0.55, -4.8, 1.02, 2.08, col_r, {
				"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 8.2, "opens_chase": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 5.4,
				"vfx_element": "flame", "hitstop_bonus": 0.018,
			}),
			_make_move("x3", "화염 붕권 피니시!", 5.8, 0.110, 0.17, 0.28, 8.2, 4.4, 0.90, 2.18, col_r, {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 7.6,
				"motion_style": "dash_shoulder_ram", "emit_socket": "right_hand", "step_in_impulse": 7.5,
				"vfx_element": "flame", "hitstop_bonus": 0.020,
			}),
		],
		"dash_c": _make_move("d_c", "나락쓸기 (그로기!)", 3.8, 0.082, 0.15, 0.24, 0.26, 0.0, 0.86, 2.10, col_g, {
			"kneel_stagger": true, "fighter_hit_reaction": "kneel",
			"motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 11.2,
		}),
		"dash_x": _make_move("d_x", "대시 바운딩 강타!", 5.2, 0.098, 0.17, 0.26, 1.2, -4.6, 0.96, 2.16, col_r, {
			"is_strong_mp": true, "breaks_guard": true, "causes_bounce": true, "bounce_vy": 8.0, "opens_chase": true,
			"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 12.6,
			"vfx_element": "flame", "hitstop_bonus": 0.018,
		}),
		"air_c": _make_move("air_c", "공중 돌려차기", 2.8, 0.074, 0.14, 0.20, 0.45, 4.2, 0.80, 2.05, col_g, {
			"opens_chase": true, "motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 3.8,
		}),
		"air_x": _make_move("air_x", "공중 바운딩 슬램!", 4.4, 0.084, 0.16, 0.23, 0.45, -5.6, 0.96, 2.22, col_r, {
			"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 8.2, "opens_chase": true,
			"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 3.2,
			"vfx_element": "flame", "hitstop_bonus": 0.018,
		}),
		"specials": {
			# A. 발차기 -> 평범이 변형: 바닥 바운딩 도끼차기!
			"a_s": _make_move("morph_bal_kick", "[평범·발차기] 바운딩 도끼차기!", 5.2, 0.088, 0.17, 0.23, 0.65, -5.0, 1.02, 2.30, col_r, {
				"slot": "a_s", "mp_cost": 12.0, "special_mode": "morph_bal_kick",
				"causes_bounce": true, "bounce_vy": 8.2, "opens_chase": true,
				"motion_style": "overhead_slam", "emit_socket": "right_foot", "step_in_impulse": 6.0,
				"vfx_element": "flame", "hitstop_bonus": 0.018,
			}),
			# B. 돌진격 -> 평범이 변형: 바운딩 돌파 강타!
			"d_x": _make_move("morph_bal_rush", "[평범·돌진격] 바운딩 돌파 강타!", 5.4, 0.082, 0.22, 0.24, 0.85, -4.6, 0.98, 2.40, col_g, {
				"slot": "d_x", "mp_cost": 18.0, "special_mode": "morph_bal_rush",
				"causes_bounce": true, "bounce_vy": 8.0, "opens_chase": true,
				"motion_style": "dash_shoulder_ram", "emit_socket": "right_hand", "step_in_impulse": 13.8,
				"vfx_element": "flame", "hitstop_bonus": 0.018,
			}),
			# C. 강타/어퍼 -> 평범이 변형: 그라운드 바운딩 강펀치 (가브+바운스)!
			"a_b": _make_move("morph_bal_upper", "[평범·강타] 그라운드 바운딩 강펀치!", 6.4, 0.110, 0.18, 0.26, 1.2, -5.4, 1.04, 2.50, col_r, {
				"slot": "a_b", "mp_cost": 20.0, "special_mode": "morph_bal_upper",
				"breaks_guard": true, "causes_bounce": true, "bounce_vy": 8.4, "opens_chase": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 8.5,
				"vfx_element": "flame", "hitstop_bonus": 0.022,
			}),
			# D. 필살 슬램 -> 평범이 변형: 바운딩 3연 강타 피니시!
			"a_x": _make_move("morph_bal_slam", "[평범·슬램] 바운딩 3연 강타 피니시!", 12.4, 0.125, 0.46, 0.30, 9.8, 6.2, 1.04, 2.60, col_r, {
				"slot": "a_x", "mp_cost": 30.0, "special_mode": "morph_bal_slam", "breaks_guard": true,
				"causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.2, "hits": 3, "hyper_armor": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 6.5,
				"vfx_element": "flame", "hitstop_bonus": 0.026,
			}),
			"j_x": _make_move("morph_bal_air_fin", "[평범·공중] 스카이 바운딩 찍기!", 6.0, 0.088, 0.42, 0.26, 1.0, -6.0, 1.00, 2.85, col_g, {
				"slot": "j_x", "mp_cost": 22.0, "special_mode": "morph_bal_air_fin",
				"causes_bounce": true, "bounce_vy": 8.4, "opens_chase": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 3.8,
				"vfx_element": "flame", "hitstop_bonus": 0.020,
			}),
		},
	}


# ==============================================================================
# 3. 💪 뚱이 (Heavy / 세비지 버서커·마이티 팔라딘 — 땅찍 + 큰 데미지 + 강력 넉백!)
# ==============================================================================
static func _build_heavy() -> Dictionary:
	var col_a := Color(1.0, 0.62, 0.14)
	var col_f := Color(0.98, 0.32, 0.10)
	return {
		"id": BODY_HEAVY,
		"name": "뚱이",
		"short": "뚱이",
		"role_badge": "땅찍 · 고딜",
		"combo_style": "땅찍 슬램 · 확정 고데미지 · 대형 넉백",
		"native_style": CharacterStyleData.StyleId.BRAWLER,
		"weapon_archetype": "heavy",
		"color": col_a,
		"accent": col_f,
		"max_hp": 120.0,
		"max_mp": 100.0,
		"max_guard_hp": 120.0,
		"move_speed": 6.5,
		"dash_speed": 11.4,
		"jump_velocity": 9.4,
		"speed_mult": 0.86,
		"jump_mult": 0.90,
		"reach_mult": 1.14,
		"atk_speed_mult": 0.92,
		"kb_taken_mult": 0.72,
		"capsule_radius": 0.50,
		"capsule_height": 1.84,
		"rig_scale": Vector3(1.26, 1.06, 1.24),
		"stats": {"str": 10, "tec": 4, "spd": 3, "jmp": 4, "def": 9},
		"gimmick": "묵직한 헤비급 · 느리지만 슈퍼아머 + 포괄 스킬이 땅찍/고데미지/대형넉백으로 변형!",
		"desc": "세비지 버서커·마이티 팔라딘 감성! 콤보 연타는 짧고 느리지만, 한 방 적중 시 바닥 땅찍 + 압도적 데미지 + 링아웃급 넉백을 확실히 보장!",
		"awk_title": "버서커 타이탄 각성!!",
		"awk_color": col_a,
		"morph_summary": [
			"A.발차기(Z+C) → 대지 스톰프 땅찍 (광역 고딜 + 넉백!)",
			"B.돌진격(D+XC) → 세비지 불도저 (슈퍼아머 + 가브 + 대형넉백!)",
			"C.강타(Z+X) → 타이탄 해머 크러시 (슈아 땅찍 초고딜!)",
			"D.슬램(Z+XC) → 대지 분쇄 땅찍 (최강 단발 딜 + 초대형 넉백!)",
		],
		# Short, devastating 3-hit heavy chain (low combo dependence, huge single-hit return!)
		"c_combo": [
			_make_move("c1", "헤비 래리어트", 3.6, 0.118, 0.15, 0.27, 1.2, 0.0, 0.68, 2.20, col_a, {
				"motion_style": "cross_right", "emit_socket": "right_hand", "step_in_impulse": 4.4, "melee_reach": 2.20, "hitstop_bonus": 0.016,
			}),
			_make_move("c2", "양손 해머 강타", 4.6, 0.128, 0.16, 0.28, 2.4, 0.0, 0.76, 2.28, col_f, {
				"motion_style": "cross_right", "emit_socket": "left_hand", "step_in_impulse": 5.0, "melee_reach": 2.28, "hitstop_bonus": 0.020,
			}),
			_make_move("c3", "대지 땅찍 슬램!", 7.2, 0.145, 0.19, 0.34, 11.8, 5.2, 0.96, 2.65, col_f, {
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 7.0,
				"ground_slam_crush": true, "hyper_armor": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 5.8,
				"vfx_element": "magma", "hitstop_bonus": 0.028,
			}),
		],
		"cx_branch": _make_move("cx_branch", "헤비 숄더 크러시!", 7.8, 0.135, 0.18, 0.33, 12.6, 5.0, 0.94, 2.55, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "ground_slam_crush": true,
			"motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 8.4,
			"vfx_element": "magma", "hitstop_bonus": 0.026,
		}),
		"x_combo": [
			_make_move("x1", "슈퍼아머 땅찍!", 7.4, 0.145, 0.18, 0.34, 4.8, -5.8, 0.96, 2.75, col_a, {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 6.8,
				"hyper_armor": true, "ground_slam_crush": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 5.2,
				"vfx_element": "magma", "hitstop_bonus": 0.028,
			}),
			_make_move("x2", "홈런 넉백 크래시!", 9.2, 0.160, 0.20, 0.38, 15.2, 6.4, 1.05, 2.80, col_f, {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true,
				"motion_style": "dash_shoulder_ram", "emit_socket": "right_hand", "step_in_impulse": 7.5,
				"vfx_element": "magma", "hitstop_bonus": 0.032,
			}),
		],
		"dash_c": _make_move("d_c", "헤비 몸통 박치기!", 5.4, 0.115, 0.18, 0.30, 9.6, 3.6, 0.86, 2.40, col_a, {
			"hyper_armor": true, "causes_knockdown": true,
			"motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 11.2,
			"vfx_element": "magma", "hitstop_bonus": 0.022,
		}),
		"dash_x": _make_move("d_x", "버서커 불도저 태클!", 8.2, 0.138, 0.20, 0.35, 14.2, 5.4, 0.98, 2.65, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true,
			"motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 12.4,
			"vfx_element": "magma", "hitstop_bonus": 0.028,
		}),
		"air_c": _make_move("air_c", "공중 해머 펀치", 4.6, 0.108, 0.16, 0.26, 7.2, -3.5, 0.82, 2.35, col_a, {
			"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 3.0, "hitstop_bonus": 0.018,
		}),
		"air_x": _make_move("air_x", "바디프레스 땅찍!", 7.2, 0.125, 0.20, 0.32, 11.4, -6.5, 0.96, 3.10, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 7.0,
			"ground_slam_crush": true,
			"motion_style": "overhead_slam", "emit_socket": "chest", "step_in_impulse": 2.5,
			"vfx_element": "magma", "hitstop_bonus": 0.028,
		}),
		"specials": {
			# A. 발차기 -> 뚱이 변형: 대지 스톰프 땅찍 (광역 고딜 + 큰 넉백!)
			"a_s": _make_move("morph_heavy_kick", "[뚱이·발차기] 대지 스톰프 땅찍!", 8.4, 0.135, 0.19, 0.32, 11.8, 5.2, 0.96, 3.30, col_a, {
				"slot": "a_s", "mp_cost": 14.0, "special_mode": "morph_heavy_kick",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 6.8,
				"hyper_armor": true, "ground_slam_crush": true,
				"motion_style": "overhead_slam", "emit_socket": "right_foot", "step_in_impulse": 4.2,
				"vfx_element": "magma", "hitstop_bonus": 0.028,
			}),
			# B. 돌진격 -> 뚱이 변형: 세비지 불도저 돌격 (슈아 + 가브 + 링아웃급 넉백!)
			"d_x": _make_move("morph_heavy_rush", "[뚱이·돌진격] 세비지 불도저 돌격!", 9.4, 0.128, 0.26, 0.34, 15.6, 5.8, 1.00, 2.85, col_f, {
				"slot": "d_x", "mp_cost": 20.0, "special_mode": "morph_heavy_rush",
				"breaks_guard": true, "causes_knockdown": true, "hyper_armor": true,
				"motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 13.4,
				"vfx_element": "magma", "hitstop_bonus": 0.030,
			}),
			# C. 강타/어퍼 -> 뚱이 변형: 타이탄 해머 크러시 (슈아 땅찍 초고딜!)
			"a_b": _make_move("morph_heavy_upper", "[뚱이·강타] 타이탄 해머 땅찍!", 11.2, 0.155, 0.20, 0.36, 15.2, 6.2, 1.04, 3.35, col_f, {
				"slot": "a_b", "mp_cost": 22.0, "special_mode": "morph_heavy_upper",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 7.0,
				"hyper_armor": true, "ground_slam_crush": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 6.4,
				"vfx_element": "magma", "hitstop_bonus": 0.034,
			}),
			# D. 필살 슬램 -> 뚱이 변형: 대지 분쇄 땅찍 (최강 단발 고딜 + 초대형 넉백!)
			"a_x": _make_move("morph_heavy_slam", "[뚱이·슬램] 대지 분쇄 땅찍!!", 17.5, 0.195, 0.24, 0.42, 19.5, 7.6, 1.15, 4.40, col_f, {
				"slot": "a_x", "mp_cost": 32.0, "special_mode": "morph_heavy_slam",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 7.4,
				"hyper_armor": true, "ground_slam_crush": true,
				"motion_style": "overhead_slam", "emit_socket": "right_hand", "step_in_impulse": 5.5,
				"vfx_element": "magma", "hitstop_bonus": 0.040,
			}),
			"j_x": _make_move("morph_heavy_air_fin", "[뚱이·공중] 메테오 바디프레스!", 10.4, 0.125, 0.48, 0.34, 14.2, 6.4, 1.02, 3.90, col_f, {
				"slot": "j_x", "mp_cost": 22.0, "special_mode": "morph_heavy_air_fin",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": true, "bounce_vy": 7.2,
				"hyper_armor": true, "ground_slam_crush": true,
				"motion_style": "overhead_slam", "emit_socket": "chest", "step_in_impulse": 2.8,
				"vfx_element": "magma", "hitstop_bonus": 0.032,
			}),
		},
	}
