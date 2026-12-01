class_name ProgressionManager
extends RefCounted

## EMPED Progression, Enhancement, Reward, Mission & Save Manager.
## Independent RefCounted engine compatible with WebGL2 (IndexedDB user://),
## Windows Desktop, and headless automated tests via custom save paths.

signal profile_loaded()
signal currencies_changed(currencies: Dictionary)
signal leveled_up(old_level: int, new_level: int)
signal accessory_enhanced(acc_id: int, result: Dictionary)
signal mission_updated(mission_id: String, progress: int, target: int)
signal mission_claimed(mission_id: String, rewards: Dictionary)

const DEFAULT_SAVE_PATH := "user://emped_profile.json"
const PROFILE_VERSION := 1
const MAX_ENHANCE_LEVEL := 10
const ACCESSORY_COUNT := 19

const STARTER_ACCESSORIES := [
	CharacterStyleData.AccessoryId.FLAME_GAUNTLET,
	CharacterStyleData.AccessoryId.CYBER_BLADE,
	CharacterStyleData.AccessoryId.GRAVITY_HAMMER,
	CharacterStyleData.AccessoryId.WIND_KATANA,
]

## Step index = current level (0 -> +1, ..., 9 -> +10).
## Zero destruction, zero downgrade, deterministic pity cap at 100.0%.
const ENHANCE_TABLE := [
	{"from": 0, "to": 1, "gold": 200, "enhance_stones": 2, "boss_cores": 0, "rate": 100.0, "pity_gain": 0.0},
	{"from": 1, "to": 2, "gold": 350, "enhance_stones": 4, "boss_cores": 0, "rate": 95.0, "pity_gain": 50.0},
	{"from": 2, "to": 3, "gold": 500, "enhance_stones": 6, "boss_cores": 0, "rate": 85.0, "pity_gain": 34.0},
	{"from": 3, "to": 4, "gold": 800, "enhance_stones": 10, "boss_cores": 0, "rate": 75.0, "pity_gain": 25.0},
	{"from": 4, "to": 5, "gold": 1200, "enhance_stones": 15, "boss_cores": 1, "rate": 65.0, "pity_gain": 25.0},
	{"from": 5, "to": 6, "gold": 1800, "enhance_stones": 22, "boss_cores": 2, "rate": 55.0, "pity_gain": 20.0},
	{"from": 6, "to": 7, "gold": 2600, "enhance_stones": 30, "boss_cores": 3, "rate": 45.0, "pity_gain": 17.0},
	{"from": 7, "to": 8, "gold": 3600, "enhance_stones": 40, "boss_cores": 5, "rate": 35.0, "pity_gain": 15.0},
	{"from": 8, "to": 9, "gold": 5000, "enhance_stones": 55, "boss_cores": 7, "rate": 25.0, "pity_gain": 13.0},
	{"from": 9, "to": 10, "gold": 7500, "enhance_stones": 75, "boss_cores": 10, "rate": 15.0, "pity_gain": 12.5},
]

const PVE_ATK_MULT := [1.00, 1.04, 1.08, 1.12, 1.16, 1.22, 1.27, 1.34, 1.39, 1.44, 1.50]
const PVE_DEF_MULT := [1.00, 1.03, 1.06, 1.09, 1.12, 1.16, 1.19, 1.24, 1.27, 1.31, 1.35]
const PVE_INCOMING_DMG_MULT := [1.00, 0.97, 0.94, 0.92, 0.89, 0.86, 0.84, 0.81, 0.79, 0.76, 0.74]
const PVE_HP_MULT := [1.00, 1.04, 1.08, 1.12, 1.16, 1.22, 1.26, 1.32, 1.36, 1.40, 1.45]
const PVE_MP_MULT := [1.00, 1.02, 1.04, 1.06, 1.08, 1.12, 1.15, 1.20, 1.23, 1.26, 1.30]

const RANK_MULTIPLIER := {
	"S": 1.50,
	"A": 1.25,
	"B": 1.00,
	"C": 0.75,
}

const RANK_PRIORITY := {
	"C": 1,
	"B": 2,
	"A": 3,
	"S": 4,
}

const DAILY_MISSION_TEMPLATES := [
	{
		"id": "daily_pve_clear",
		"title": "PVE 전장 돌파",
		"desc": "PVE 챌린지 · 레이드 · 무한의 탑 2회 클리어",
		"event_key": "pve_clear",
		"target": 2,
		"rewards": {"gold": 300, "enhance_stones": 5, "boss_cores": 0, "crystals": 0, "xp": 100},
	},
	{
		"id": "daily_pvp_match",
		"title": "공정한 아레나 승부",
		"desc": "PVP 대전(1:1 / 4인 난투 / 2:2 팀전) 2회 참가",
		"event_key": "pvp_match",
		"target": 2,
		"rewards": {"gold": 250, "enhance_stones": 3, "boss_cores": 0, "crystals": 0, "xp": 80},
	},
	{
		"id": "daily_boss_or_tower",
		"title": "강적 토벌 & 등반",
		"desc": "PVE 보스 토벌 또는 무한의 탑 층 3회 돌파",
		"event_key": "boss_or_tower",
		"target": 3,
		"rewards": {"gold": 350, "enhance_stones": 6, "boss_cores": 1, "crystals": 0, "xp": 120},
	},
	{
		"id": "daily_enhance_gear",
		"title": "장비 단련의 시간",
		"desc": "액세서리 강화 1회 시도",
		"event_key": "enhance_attempt",
		"target": 1,
		"rewards": {"gold": 200, "enhance_stones": 4, "boss_cores": 0, "crystals": 15, "xp": 60},
	},
]

const ACHIEVEMENT_TEMPLATES := [
	{
		"id": "ach_first_enhance_5",
		"title": "에테르 공명 (+5 달성)",
		"desc": "액세서리 강화 +5 돌파 달성",
		"event_key": "reach_enhance_5",
		"target": 1,
		"rewards": {"gold": 600, "enhance_stones": 10, "boss_cores": 0, "crystals": 50, "xp": 150},
	},
	{
		"id": "ach_first_enhance_10",
		"title": "신화의 장인 (+10 초월)",
		"desc": "액세서리 강화 +10 초월 달성",
		"event_key": "reach_enhance_10",
		"target": 1,
		"rewards": {"gold": 2500, "enhance_stones": 0, "boss_cores": 5, "crystals": 200, "xp": 500},
	},
	{
		"id": "ach_tower_10",
		"title": "천공의 도전자 (탑 10층)",
		"desc": "무한의 탑 10층 도달 및 돌파",
		"event_key": "tower_floor",
		"target": 10,
		"rewards": {"gold": 1000, "enhance_stones": 15, "boss_cores": 2, "crystals": 80, "xp": 250},
	},
	{
		"id": "ach_raid_master",
		"title": "레이드 정복자",
		"desc": "PVE 보스 챌린지 · 레이드 5회 클리어",
		"event_key": "raid_or_boss_clear",
		"target": 5,
		"rewards": {"gold": 1500, "enhance_stones": 20, "boss_cores": 3, "crystals": 100, "xp": 300},
	},
	{
		"id": "ach_pvp_veteran",
		"title": "정정당당 파이터",
		"desc": "Fair Play PVP 대전 10회 완료",
		"event_key": "pvp_match",
		"target": 10,
		"rewards": {"gold": 1200, "enhance_stones": 15, "boss_cores": 0, "crystals": 100, "xp": 250},
	},
	{
		"id": "ach_collector_10",
		"title": "올스타 컬렉터",
		"desc": "크로스오버 액세서리 10종 해금",
		"event_key": "unlock_accessory",
		"target": 10,
		"rewards": {"gold": 1500, "enhance_stones": 0, "boss_cores": 0, "crystals": 150, "xp": 250},
	},
]

var _save_path: String = DEFAULT_SAVE_PATH
var _rng := RandomNumberGenerator.new()

# Core wallet & player progression
var gold: int = 500
var enhance_stones: int = 5
var boss_cores: int = 0
var crystals: int = 100
var level: int = 1
var xp: int = 0

# Enhancement states keyed by String(acc_id): {"level": int, "pity": float, "attempts": int, "fails": int}
var accessories: Dictionary = {}
var unlocked_accessories: Array[int] = []

# Records & stats
var best_tower_floor: int = 0
var best_tower_reached: int = 0
var tower_milestones_claimed: Array[int] = []
var chapter_clears: Dictionary = {}
var pvp_matches: int = 0
var pvp_wins: int = 0
var pve_clears: int = 0

# Missions & achievements
var daily_date: String = ""
var daily_missions: Dictionary = {}
var achievements: Dictionary = {}

# Healthy BM / Cosmetics / Fair Play preferences (Zero P2W)
var pvp_fair_play_default: bool = true
var preset_slot_count: int = 3
var cosmetics_owned: Array[String] = ["skin_default", "vfx_default", "title_rookie", "pose_default"]
var equipped_cosmetics: Dictionary = {
	"skin": "skin_default",
	"vfx_chroma": "vfx_default",
	"title": "title_rookie",
	"lobby_pose": "pose_default",
	"aura_visible_in_pvp": true,
}
var battle_pass: Dictionary = {
	"season": 1,
	"tier": 1,
	"xp": 0,
	"premium_unlocked": false,
	"claimed_free_tiers": [],
	"claimed_premium_tiers": [],
}

func _init(custom_save_path: String = DEFAULT_SAVE_PATH, auto_load: bool = true) -> void:
	_rng.randomize()
	_save_path = custom_save_path if custom_save_path != "" else DEFAULT_SAVE_PATH
	reset_profile(false)
	if auto_load and FileAccess.file_exists(_save_path):
		load_profile(_save_path)

func set_save_path(path: String) -> void:
	_save_path = path if path != "" else DEFAULT_SAVE_PATH

func get_save_path() -> String:
	return _save_path

func set_rng_seed(seed_value: int) -> void:
	_rng.seed = seed_value

func reset_profile(save_immediately: bool = false) -> void:
	gold = 500
	enhance_stones = 5
	boss_cores = 0
	crystals = 100
	level = 1
	xp = 0

	accessories.clear()
	for i in ACCESSORY_COUNT:
		accessories[str(i)] = _make_default_acc_state()

	unlocked_accessories.clear()
	for acc in STARTER_ACCESSORIES:
		unlocked_accessories.append(int(acc))

	best_tower_floor = 0
	best_tower_reached = 0
	tower_milestones_claimed.clear()
	chapter_clears.clear()
	pvp_matches = 0
	pvp_wins = 0
	pve_clears = 0

	daily_date = _get_today_date()
	_reset_daily_missions()
	_init_achievements()

	pvp_fair_play_default = true
	preset_slot_count = 3
	cosmetics_owned = ["skin_default", "vfx_default", "title_rookie", "pose_default"]
	equipped_cosmetics = {
		"skin": "skin_default",
		"vfx_chroma": "vfx_default",
		"title": "title_rookie",
		"lobby_pose": "pose_default",
		"aura_visible_in_pvp": true,
	}
	battle_pass = {
		"season": 1,
		"tier": 1,
		"xp": 0,
		"premium_unlocked": false,
		"claimed_free_tiers": [],
		"claimed_premium_tiers": [],
	}

	if save_immediately:
		save_profile(_save_path)

# ==============================================================================
# SAVE / LOAD (WebGL2 IndexedDB & Desktop user:// compatible)
# ==============================================================================

func save_profile(custom_path: String = "") -> bool:
	var target_path := custom_path if custom_path != "" else _save_path
	var base_dir := target_path.get_base_dir()
	if base_dir != "" and base_dir != "user://" and base_dir != "res://" and base_dir != ".":
		DirAccess.make_dir_recursive_absolute(base_dir)

	var fa := FileAccess.open(target_path, FileAccess.WRITE)
	if fa == null:
		push_warning("ProgressionManager: Failed to open save path '%s' (err=%d)" % [target_path, FileAccess.get_open_error()])
		return false

	var json_str := JSON.stringify(_serialize_profile(), "\t")
	fa.store_string(json_str)
	# Explicit close guarantees Emscripten IDBFS / IndexedDB persistence on WebGL2.
	fa.close()
	return true

func load_profile(custom_path: String = "") -> bool:
	var target_path := custom_path if custom_path != "" else _save_path
	if not FileAccess.file_exists(target_path):
		return false

	var fa := FileAccess.open(target_path, FileAccess.READ)
	if fa == null:
		return false
	var raw_text := fa.get_as_text()
	fa.close()

	if raw_text.strip_edges() == "":
		return false

	var json := JSON.new()
	if json.parse(raw_text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("ProgressionManager: Invalid JSON profile at '%s'" % target_path)
		return false

	_deserialize_profile(json.data as Dictionary)
	refresh_daily_missions_if_needed(false)
	profile_loaded.emit()
	currencies_changed.emit(get_currencies())
	return true

func _serialize_profile() -> Dictionary:
	return {
		"version": PROFILE_VERSION,
		"gold": gold,
		"enhance_stones": enhance_stones,
		"boss_cores": boss_cores,
		"crystals": crystals,
		"level": level,
		"xp": xp,
		"accessories": accessories.duplicate(true),
		"unlocked_accessories": unlocked_accessories.duplicate(),
		"best_tower_floor": best_tower_floor,
		"best_tower_reached": best_tower_reached,
		"tower_milestones_claimed": tower_milestones_claimed.duplicate(),
		"chapter_clears": chapter_clears.duplicate(true),
		"pvp_matches": pvp_matches,
		"pvp_wins": pvp_wins,
		"pve_clears": pve_clears,
		"daily_date": daily_date,
		"daily_missions": daily_missions.duplicate(true),
		"achievements": achievements.duplicate(true),
		"pvp_fair_play_default": pvp_fair_play_default,
		"preset_slot_count": preset_slot_count,
		"cosmetics_owned": cosmetics_owned.duplicate(),
		"equipped_cosmetics": equipped_cosmetics.duplicate(true),
		"battle_pass": battle_pass.duplicate(true),
	}

func _deserialize_profile(data: Dictionary) -> void:
	reset_profile(false)

	gold = maxi(0, int(data.get("gold", gold)))
	enhance_stones = maxi(0, int(data.get("enhance_stones", enhance_stones)))
	boss_cores = maxi(0, int(data.get("boss_cores", boss_cores)))
	crystals = maxi(0, int(data.get("crystals", crystals)))
	level = maxi(1, int(data.get("level", level)))
	xp = maxi(0, int(data.get("xp", xp)))

	var raw_accs: Variant = data.get("accessories", {})
	if typeof(raw_accs) == TYPE_DICTIONARY:
		for i in ACCESSORY_COUNT:
			var k := str(i)
			if (raw_accs as Dictionary).has(k) and typeof(raw_accs[k]) == TYPE_DICTIONARY:
				var st: Dictionary = raw_accs[k]
				accessories[k] = {
					"level": clampi(int(st.get("level", 0)), 0, MAX_ENHANCE_LEVEL),
					"pity": clampf(float(st.get("pity", 0.0)), 0.0, 100.0),
					"attempts": maxi(0, int(st.get("attempts", 0))),
					"fails": maxi(0, int(st.get("fails", 0))),
				}

	var raw_unlocked: Variant = data.get("unlocked_accessories", [])
	if typeof(raw_unlocked) == TYPE_ARRAY and not (raw_unlocked as Array).is_empty():
		unlocked_accessories.clear()
		for item in (raw_unlocked as Array):
			var aid := int(item)
			if aid >= 0 and aid < ACCESSORY_COUNT and not unlocked_accessories.has(aid):
				unlocked_accessories.append(aid)
		for starter in STARTER_ACCESSORIES:
			if not unlocked_accessories.has(int(starter)):
				unlocked_accessories.append(int(starter))

	best_tower_floor = maxi(0, int(data.get("best_tower_floor", 0)))
	best_tower_reached = maxi(best_tower_floor, int(data.get("best_tower_reached", 0)))

	var raw_milestones: Variant = data.get("tower_milestones_claimed", [])
	if typeof(raw_milestones) == TYPE_ARRAY:
		tower_milestones_claimed.clear()
		for m in (raw_milestones as Array):
			var mv := int(m)
			if mv > 0 and not tower_milestones_claimed.has(mv):
				tower_milestones_claimed.append(mv)

	var raw_chapters: Variant = data.get("chapter_clears", {})
	if typeof(raw_chapters) == TYPE_DICTIONARY:
		chapter_clears.clear()
		for ch_key in (raw_chapters as Dictionary).keys():
			var rec_v: Variant = raw_chapters[ch_key]
			if typeof(rec_v) == TYPE_DICTIONARY:
				var rec: Dictionary = rec_v
				chapter_clears[str(ch_key)] = {
					"clears": maxi(0, int(rec.get("clears", 0))),
					"attempts": maxi(0, int(rec.get("attempts", 0))),
					"best_rank": str(rec.get("best_rank", "C")),
					"best_floor": maxi(0, int(rec.get("best_floor", 0))),
				}

	pvp_matches = maxi(0, int(data.get("pvp_matches", 0)))
	pvp_wins = maxi(0, int(data.get("pvp_wins", 0)))
	pve_clears = maxi(0, int(data.get("pve_clears", 0)))

	daily_date = str(data.get("daily_date", _get_today_date()))
	var raw_daily: Variant = data.get("daily_missions", {})
	if typeof(raw_daily) == TYPE_DICTIONARY:
		_merge_mission_dict(daily_missions, raw_daily as Dictionary)

	var raw_ach: Variant = data.get("achievements", {})
	if typeof(raw_ach) == TYPE_DICTIONARY:
		_merge_mission_dict(achievements, raw_ach as Dictionary)

	pvp_fair_play_default = bool(data.get("pvp_fair_play_default", true))
	preset_slot_count = clampi(int(data.get("preset_slot_count", 3)), 3, 10)

	var raw_cosm: Variant = data.get("cosmetics_owned", [])
	if typeof(raw_cosm) == TYPE_ARRAY and not (raw_cosm as Array).is_empty():
		cosmetics_owned.clear()
		for c in (raw_cosm as Array):
			var cs := str(c)
			if cs != "" and not cosmetics_owned.has(cs):
				cosmetics_owned.append(cs)

	var raw_eq: Variant = data.get("equipped_cosmetics", {})
	if typeof(raw_eq) == TYPE_DICTIONARY:
		for k in equipped_cosmetics.keys():
			if (raw_eq as Dictionary).has(k):
				equipped_cosmetics[k] = raw_eq[k]

	var raw_bp: Variant = data.get("battle_pass", {})
	if typeof(raw_bp) == TYPE_DICTIONARY:
		var bp: Dictionary = raw_bp
		battle_pass["season"] = maxi(1, int(bp.get("season", 1)))
		battle_pass["tier"] = maxi(1, int(bp.get("tier", 1)))
		battle_pass["xp"] = maxi(0, int(bp.get("xp", 0)))
		battle_pass["premium_unlocked"] = bool(bp.get("premium_unlocked", false))
		battle_pass["claimed_free_tiers"] = _to_int_array(bp.get("claimed_free_tiers", []))
		battle_pass["claimed_premium_tiers"] = _to_int_array(bp.get("claimed_premium_tiers", []))

# ==============================================================================
# CURRENCIES & LEVEL / XP
# ==============================================================================

func get_currencies() -> Dictionary:
	return {
		"gold": gold,
		"enhance_stones": enhance_stones,
		"boss_cores": boss_cores,
		"crystals": crystals,
		"level": level,
		"xp": xp,
		"xp_needed": get_xp_for_next_level(level),
	}

func get_xp_for_next_level(lv: int = -1) -> int:
	var target_lv := level if lv < 1 else lv
	var d := target_lv - 1
	return 100 + d * 50 + d * d * 10

func get_player_rank_title(lv: int = -1) -> String:
	var target_lv := level if lv < 1 else lv
	if target_lv >= 25:
		return "패왕"
	if target_lv >= 15:
		return "마스터"
	if target_lv >= 10:
		return "에이스"
	if target_lv >= 5:
		return "파이터"
	return "루키"

func add_currencies(deltas: Dictionary, auto_save: bool = true) -> Dictionary:
	gold = maxi(0, gold + int(deltas.get("gold", 0)))
	enhance_stones = maxi(0, enhance_stones + int(deltas.get("enhance_stones", 0)))
	boss_cores = maxi(0, boss_cores + int(deltas.get("boss_cores", 0)))
	crystals = maxi(0, crystals + int(deltas.get("crystals", 0)))
	if auto_save:
		save_profile(_save_path)
	var snap := get_currencies()
	currencies_changed.emit(snap)
	return snap

func can_afford(cost: Dictionary) -> bool:
	return (
		gold >= int(cost.get("gold", 0))
		and enhance_stones >= int(cost.get("enhance_stones", 0))
		and boss_cores >= int(cost.get("boss_cores", 0))
		and crystals >= int(cost.get("crystals", 0))
	)

func spend_currencies(cost: Dictionary, auto_save: bool = true) -> bool:
	if not can_afford(cost):
		return false
	gold -= maxi(0, int(cost.get("gold", 0)))
	enhance_stones -= maxi(0, int(cost.get("enhance_stones", 0)))
	boss_cores -= maxi(0, int(cost.get("boss_cores", 0)))
	crystals -= maxi(0, int(cost.get("crystals", 0)))
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	return true

func add_xp(amount: int, auto_save: bool = true) -> Dictionary:
	var gained := maxi(0, amount)
	var old_lv := level
	var bonus_gold := 0
	var bonus_crystals := 0

	xp += gained
	while xp >= get_xp_for_next_level(level):
		xp -= get_xp_for_next_level(level)
		level += 1
		bonus_gold += 100
		bonus_crystals += 10
		if level % 5 == 0:
			bonus_crystals += 30

	var levels_gained := level - old_lv
	if levels_gained > 0:
		gold += bonus_gold
		crystals += bonus_crystals
		leveled_up.emit(old_lv, level)
		currencies_changed.emit(get_currencies())

	if auto_save:
		save_profile(_save_path)

	return {
		"leveled_up": levels_gained > 0,
		"old_level": old_lv,
		"new_level": level,
		"levels_gained": levels_gained,
		"xp": xp,
		"xp_needed": get_xp_for_next_level(level),
		"bonus_gold": bonus_gold,
		"bonus_crystals": bonus_crystals,
	}

# ==============================================================================
# ACCESSORY ENHANCEMENT (+0 -> +10, NO BREAK, 100% PITY GUARANTEE)
# ==============================================================================

func get_enhance_level(acc_id: Variant) -> int:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return 0
	var st: Dictionary = accessories.get(str(idx), {})
	return clampi(int(st.get("level", 0)), 0, MAX_ENHANCE_LEVEL)

func get_enhance_pity(acc_id: Variant) -> float:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return 0.0
	var st: Dictionary = accessories.get(str(idx), {})
	return clampf(float(st.get("pity", 0.0)), 0.0, 100.0)

func get_aura_tier(acc_id: Variant) -> int:
	return get_aura_tier_for_level(get_enhance_level(acc_id))

static func get_aura_tier_for_level(enhance_lv: int) -> int:
	if enhance_lv >= 10:
		return 3
	if enhance_lv >= 7:
		return 2
	if enhance_lv >= 5:
		return 1
	return 0

func get_next_enhance_info(acc_id: Variant) -> Dictionary:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return {"valid": false, "is_max": false}
	var lv := get_enhance_level(idx)
	var pity := get_enhance_pity(idx)
	if lv >= MAX_ENHANCE_LEVEL:
		return {
			"valid": true,
			"acc_id": idx,
			"current_level": lv,
			"next_level": lv,
			"is_max": true,
			"pity": pity,
			"pity_guaranteed": false,
			"base_rate": 0.0,
			"effective_rate": 0.0,
			"pity_gain_on_fail": 0.0,
			"cost": {"gold": 0, "enhance_stones": 0, "boss_cores": 0},
			"can_afford": false,
			"aura_tier": get_aura_tier_for_level(lv),
			"next_aura_tier": get_aura_tier_for_level(lv),
		}
	var row: Dictionary = ENHANCE_TABLE[lv]
	var cost := {
		"gold": int(row["gold"]),
		"enhance_stones": int(row["enhance_stones"]),
		"boss_cores": int(row["boss_cores"]),
	}
	var guaranteed := pity >= 100.0
	var base_rate := float(row["rate"])
	return {
		"valid": true,
		"acc_id": idx,
		"current_level": lv,
		"next_level": lv + 1,
		"is_max": false,
		"pity": pity,
		"pity_guaranteed": guaranteed,
		"base_rate": base_rate,
		"effective_rate": 100.0 if guaranteed else base_rate,
		"pity_gain_on_fail": float(row["pity_gain"]),
		"cost": cost,
		"can_afford": can_afford(cost),
		"aura_tier": get_aura_tier_for_level(lv),
		"next_aura_tier": get_aura_tier_for_level(lv + 1),
	}

## Attempts to enhance an accessory (+0 -> +10).
## Never destroys or downgrades equipment; failures accumulate pity toward 100% guaranteed success.
## Optional `forced_roll` (0.0..100.0) enables deterministic unit testing.
func try_enhance_accessory(acc_id: Variant, forced_roll: float = -1.0, auto_save: bool = true) -> Dictionary:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return {
			"ok": false,
			"success": false,
			"reason": "invalid_accessory",
			"acc_id": -1,
			"old_level": 0,
			"new_level": 0,
			"old_pity": 0.0,
			"new_pity": 0.0,
			"pity_guaranteed": false,
			"base_rate": 0.0,
			"effective_rate": 0.0,
			"cost": {"gold": 0, "enhance_stones": 0, "boss_cores": 0},
			"aura_tier": 0,
			"milestone_unlocked": false,
		}

	var key := str(idx)
	var st: Dictionary = accessories.get(key, _make_default_acc_state())
	var old_lv := clampi(int(st.get("level", 0)), 0, MAX_ENHANCE_LEVEL)
	var old_pity := clampf(float(st.get("pity", 0.0)), 0.0, 100.0)

	if old_lv >= MAX_ENHANCE_LEVEL:
		return {
			"ok": false,
			"success": false,
			"reason": "max_level",
			"acc_id": idx,
			"old_level": old_lv,
			"new_level": old_lv,
			"old_pity": old_pity,
			"new_pity": old_pity,
			"pity_guaranteed": false,
			"base_rate": 0.0,
			"effective_rate": 0.0,
			"cost": {"gold": 0, "enhance_stones": 0, "boss_cores": 0},
			"aura_tier": get_aura_tier_for_level(old_lv),
			"milestone_unlocked": false,
		}

	var row: Dictionary = ENHANCE_TABLE[old_lv]
	var cost := {
		"gold": int(row["gold"]),
		"enhance_stones": int(row["enhance_stones"]),
		"boss_cores": int(row["boss_cores"]),
	}

	var lack_reason := _get_afford_fail_reason(cost)
	if lack_reason != "":
		return {
			"ok": false,
			"success": false,
			"reason": lack_reason,
			"acc_id": idx,
			"old_level": old_lv,
			"new_level": old_lv,
			"old_pity": old_pity,
			"new_pity": old_pity,
			"pity_guaranteed": old_pity >= 100.0,
			"base_rate": float(row["rate"]),
			"effective_rate": 100.0 if old_pity >= 100.0 else float(row["rate"]),
			"cost": cost,
			"aura_tier": get_aura_tier_for_level(old_lv),
			"milestone_unlocked": false,
		}

	# Deduct enhancement cost
	gold -= int(cost["gold"])
	enhance_stones -= int(cost["enhance_stones"])
	boss_cores -= int(cost["boss_cores"])
	st["attempts"] = int(st.get("attempts", 0)) + 1

	var base_rate := float(row["rate"])
	var pity_guaranteed := old_pity >= 100.0
	var effective_rate := 100.0 if pity_guaranteed else base_rate

	var succeeded := false
	if pity_guaranteed or effective_rate >= 100.0:
		succeeded = true
	else:
		var roll := clampf(forced_roll, 0.0, 99.9999) if forced_roll >= 0.0 else _rng.randf_range(0.0, 100.0)
		succeeded = roll < effective_rate

	var new_lv := old_lv
	var new_pity := old_pity
	var reason := ""
	var milestone_unlocked := false

	if succeeded:
		new_lv = old_lv + 1
		new_pity = 0.0
		st["level"] = new_lv
		st["pity"] = new_pity
		reason = "pity_guaranteed_success" if pity_guaranteed else "success"
		milestone_unlocked = new_lv in [5, 7, 10]
	else:
		st["fails"] = int(st.get("fails", 0)) + 1
		new_pity = minf(100.0, old_pity + float(row["pity_gain"]))
		st["pity"] = new_pity
		reason = "failed_pity_added"

	accessories[key] = st

	# Auto-track daily enhancement mission & milestone achievements
	record_mission_progress("enhance_attempt", 1, false, false)
	if new_lv >= 5:
		record_mission_progress("reach_enhance_5", 1, true, false)
	if new_lv >= 10:
		record_mission_progress("reach_enhance_10", 1, true, false)

	if auto_save:
		save_profile(_save_path)

	var res := {
		"ok": true,
		"success": succeeded,
		"reason": reason,
		"acc_id": idx,
		"old_level": old_lv,
		"new_level": new_lv,
		"old_pity": old_pity,
		"new_pity": new_pity,
		"pity_guaranteed": pity_guaranteed,
		"base_rate": base_rate,
		"effective_rate": effective_rate,
		"cost": cost,
		"aura_tier": get_aura_tier_for_level(new_lv),
		"milestone_unlocked": milestone_unlocked,
	}
	currencies_changed.emit(get_currencies())
	accessory_enhanced.emit(idx, res)
	return res

# ==============================================================================
# PVE STAT BONUS vs PVP FAIR PLAY SEPARATION
# ==============================================================================

## Returns PVE combat stat multipliers & unlocked milestone passives for `acc_id`.
func get_pve_stat_bonus(acc_id: Variant) -> Dictionary:
	var lv := get_enhance_level(acc_id)
	var hp_m := float(PVE_HP_MULT[lv])
	var mp_m := float(PVE_MP_MULT[lv])
	var aura := get_aura_tier_for_level(lv)
	return {
		"acc_id": _normalize_acc_id(acc_id),
		"level": lv,
		"raw_level": lv,
		"atk_mult": float(PVE_ATK_MULT[lv]),
		"def_mult": float(PVE_DEF_MULT[lv]),
		"incoming_damage_mult": float(PVE_INCOMING_DMG_MULT[lv]),
		"hp_mult": hp_m,
		"mp_mult": mp_m,
		"hp_bonus": snappedf((hp_m - 1.0) * 100.0, 0.1),
		"mp_bonus": snappedf((mp_m - 1.0) * 100.0, 0.1),
		"aura_tier": aura,
		"visual_aura_tier": aura,
		"passives": _get_passives_for_level(lv),
		"fair_play_neutralized": false,
		"applied": true,
	}

## Returns mode-aware stat multipliers.
## PVE modes apply 100% enhancement bonuses; standard PVP enforces Fair Play (1.0x)
## unless `custom_pvp_enhance_enabled` is explicitly toggled ON in a custom room.
func get_match_stat_bonus(acc_id: Variant, mode: Variant, custom_pvp_enhance_enabled: bool = false) -> Dictionary:
	var mode_key := _normalize_mode(mode)
	var is_pve := is_pve_mode(mode_key)
	var is_pvp := is_pvp_mode(mode_key)

	if is_pve or (is_pvp and custom_pvp_enhance_enabled) or (mode_key == "hq_training" and custom_pvp_enhance_enabled):
		return get_pve_stat_bonus(acc_id)

	var idx := _normalize_acc_id(acc_id)
	var raw_lv := get_enhance_level(idx)
	var visual_aura := get_aura_tier_for_level(raw_lv) if bool(equipped_cosmetics.get("aura_visible_in_pvp", true)) else 0
	return {
		"acc_id": idx,
		"level": 0,
		"raw_level": raw_lv,
		"atk_mult": 1.0,
		"def_mult": 1.0,
		"incoming_damage_mult": 1.0,
		"hp_mult": 1.0,
		"mp_mult": 1.0,
		"hp_bonus": 0.0,
		"mp_bonus": 0.0,
		"aura_tier": 0,
		"visual_aura_tier": visual_aura,
		"passives": [],
		"fair_play_neutralized": true,
		"applied": false,
	}

static func get_pve_passive_info(tier: int) -> Dictionary:
	match tier:
		1:
			return {
				"id": "aether_resonance",
				"name": "에테르 공명 (+5)",
				"desc": "PVE 시작 MP +15%, 가드 반격 MP 소모 -20%",
				"start_mp_bonus_pct": 15.0,
				"counter_mp_discount_pct": 20.0,
			}
		2:
			return {
				"id": "overdrive_surge",
				"name": "패왕 폭풍 (+7)",
				"desc": "PVE 각성 게이지 획득 +20%, 보스 브레이크 피해 +12%",
				"awakening_gain_mult": 1.20,
				"boss_break_dmg_mult": 1.12,
			}
		3:
			return {
				"id": "transcendent_crown",
				"name": "신화 초월 (+10)",
				"desc": "PVE HP 30% 이하 위기 시 1회 슈아+MP 풀충전(쿨 45초), 처치 시 HP 8% 흡수",
				"crisis_shield_cd": 45.0,
				"ko_lifesteal_pct": 8.0,
			}
	return {}

func _get_passives_for_level(lv: int) -> Array[String]:
	var res: Array[String] = []
	if lv >= 5:
		res.append("aether_resonance")
	if lv >= 7:
		res.append("overdrive_surge")
	if lv >= 10:
		res.append("transcendent_crown")
	return res

# ==============================================================================
# MATCH REWARDS & RECORDS (PVE Challenge / Tower / Raid + Fair PVP)
# ==============================================================================

func grant_match_reward(
	mode: Variant,
	rank: String = "B",
	floor_reached: int = 1,
	won: bool = true,
	auto_save: bool = true,
	chapter_id: String = ""
) -> Dictionary:
	var mode_key := _normalize_mode(mode)
	var clean_rank := rank.strip_edges().to_upper()
	if not RANK_MULTIPLIER.has(clean_rank):
		clean_rank = "B"
	var rank_mult := float(RANK_MULTIPLIER[clean_rank])
	var floor_clamped := maxi(0, floor_reached)

	var reward_gold := 0
	var reward_stones := 0
	var reward_cores := 0
	var reward_crystals := 0
	var reward_xp := 0
	var first_clear_crystals := 0
	var first_clear_cores := 0
	var new_record := false

	if mode_key == "hq_training":
		return {
			"ok": true,
			"mode": mode_key,
			"rank": clean_rank,
			"floor_reached": floor_clamped,
			"won": won,
			"rewards": {"gold": 0, "enhance_stones": 0, "boss_cores": 0, "crystals": 0, "xp": 0},
			"level_up": add_xp(0, false),
			"new_record": false,
			"best_tower_floor": best_tower_floor,
			"chapter_record": {},
		}

	elif mode_key == "challenge" or mode_key == "time_attack":
		var waves := maxi(1, floor_clamped)
		if won:
			reward_gold = roundi((180.0 + float(waves) * 90.0) * rank_mult)
			reward_stones = roundi((3.0 + float(waves) * 2.0) * rank_mult)
			reward_cores = 2 if clean_rank == "S" else 1
			reward_xp = roundi((120.0 + float(waves) * 60.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi((70.0 + float(waves) * 45.0) * rank_mult)
			reward_stones = maxi(1, roundi(float(waves) * 1.0 * rank_mult))
			reward_cores = 0
			reward_xp = roundi((50.0 + float(waves) * 25.0) * rank_mult)

	elif mode_key == "tower":
		var cleared_floor := floor_clamped if won else maxi(0, floor_clamped - 1)
		if won:
			var f_eff := maxi(1, cleared_floor)
			var milestone_stone_bonus := int(f_eff / 5) * 3
			reward_gold = roundi((120.0 + float(f_eff) * 45.0) * rank_mult)
			reward_stones = roundi(float(2 + f_eff) * rank_mult) + milestone_stone_bonus
			reward_cores = int(f_eff / 5) + (1 if (clean_rank == "S" and f_eff >= 5) else 0)
			reward_xp = roundi((90.0 + float(f_eff) * 30.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi((50.0 + float(cleared_floor) * 25.0) * rank_mult)
			reward_stones = maxi(1, roundi((1.0 + float(cleared_floor) * 0.5) * rank_mult))
			reward_cores = int(cleared_floor / 5)
			reward_xp = roundi((40.0 + float(cleared_floor) * 16.0) * rank_mult)

		var prev_best := best_tower_floor
		if cleared_floor > best_tower_floor:
			best_tower_floor = cleared_floor
			new_record = true
		best_tower_reached = maxi(best_tower_reached, floor_clamped)

		# First-time 5-floor milestone crystal & boss core drops
		var m := 5
		while m <= best_tower_floor:
			if prev_best < m and not tower_milestones_claimed.has(m):
				tower_milestones_claimed.append(m)
				first_clear_crystals += 25
				first_clear_cores += 1
			m += 5
		reward_crystals += first_clear_crystals
		reward_cores += first_clear_cores

	elif mode_key == "raid":
		var tier := maxi(1, floor_clamped)
		if won:
			reward_gold = roundi((260.0 + float(tier) * 120.0) * rank_mult)
			reward_stones = roundi((5.0 + float(tier) * 3.0) * rank_mult)
			reward_cores = 2 + int(tier / 2) + (1 if clean_rank == "S" else 0)
			reward_xp = roundi((180.0 + float(tier) * 80.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi((110.0 + float(tier) * 55.0) * rank_mult)
			reward_stones = maxi(2, roundi(float(tier) * 1.5 * rank_mult))
			reward_cores = 1 if tier >= 2 else 0
			reward_xp = roundi((80.0 + float(tier) * 35.0) * rank_mult)

	elif mode_key == "pve":
		var stage_n := maxi(1, floor_clamped)
		if won:
			reward_gold = roundi((150.0 + float(stage_n) * 60.0) * rank_mult)
			reward_stones = roundi((3.0 + float(stage_n) * 2.0) * rank_mult)
			reward_cores = 1 if stage_n >= 3 else 0
			reward_xp = roundi((100.0 + float(stage_n) * 40.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi(70.0 * rank_mult)
			reward_stones = 1
			reward_xp = roundi(45.0 * rank_mult)

	else:
		# Fair Play PVP modes (duel_1v1, ffa_4p, team_2v2, pvp)
		pvp_matches += 1
		if won:
			pvp_wins += 1
			var multi_bonus := 40.0 if mode_key in ["ffa_4p", "team_2v2"] else 0.0
			reward_gold = roundi((160.0 + multi_bonus) * rank_mult)
			reward_stones = 3 if clean_rank == "S" else 2
			reward_cores = 0
			reward_xp = roundi(110.0 * rank_mult)
		else:
			reward_gold = 75
			reward_stones = 1
			reward_cores = 0
			reward_xp = 50

	# Update chapter / mode clear record for PVE chapters & raids
	var chapter_rec := {}
	if is_pve_mode(mode_key) and mode_key != "tower":
		var ch_key := chapter_id if chapter_id != "" else mode_key
		if not chapter_clears.has(ch_key):
			chapter_clears[ch_key] = {
				"clears": 0,
				"attempts": 0,
				"best_rank": "C",
				"best_floor": 0,
			}
		var rec: Dictionary = chapter_clears[ch_key]
		rec["attempts"] = int(rec.get("attempts", 0)) + 1
		if won:
			if int(rec.get("clears", 0)) == 0:
				new_record = true
			rec["clears"] = int(rec.get("clears", 0)) + 1
			var old_rank := str(rec.get("best_rank", "C"))
			if int(RANK_PRIORITY.get(clean_rank, 1)) > int(RANK_PRIORITY.get(old_rank, 0)):
				rec["best_rank"] = clean_rank
				new_record = true
			if floor_clamped > int(rec.get("best_floor", 0)):
				rec["best_floor"] = floor_clamped
				new_record = true
		chapter_clears[ch_key] = rec
		chapter_rec = rec.duplicate(true)

	# Grant currencies & XP
	gold += reward_gold
	enhance_stones += reward_stones
	boss_cores += reward_cores
	crystals += reward_crystals
	var lv_info := add_xp(reward_xp, false)

	# Update matching daily missions & achievements
	if is_pve_mode(mode_key):
		if won:
			record_mission_progress("pve_clear", 1, false, false)
		if mode_key == "tower":
			var cleared_f := floor_clamped if won else maxi(0, floor_clamped - 1)
			if cleared_f > 0:
				record_mission_progress("boss_or_tower", cleared_f, false, false)
			record_mission_progress("tower_floor", best_tower_floor, true, false)
		elif won and (mode_key == "challenge" or mode_key == "raid" or mode_key == "time_attack"):
			record_mission_progress("boss_or_tower", 1, false, false)
			record_mission_progress("raid_or_boss_clear", 1, false, false)
	elif is_pvp_mode(mode_key):
		record_mission_progress("pvp_match", 1, false, false)

	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())

	return {
		"ok": true,
		"mode": mode_key,
		"rank": clean_rank,
		"floor_reached": floor_clamped,
		"won": won,
		"rewards": {
			"gold": reward_gold,
			"enhance_stones": reward_stones,
			"boss_cores": reward_cores,
			"crystals": reward_crystals,
			"xp": reward_xp,
			"first_clear_crystals": first_clear_crystals,
			"first_clear_cores": first_clear_cores,
		},
		"level_up": lv_info,
		"new_record": new_record,
		"best_tower_floor": best_tower_floor,
		"chapter_record": chapter_rec,
	}

## Bridge helper for Team 16: consumes PveManager.finish_run() / run_completed summary directly.
func grant_pve_run_reward(pve_summary: Dictionary, auto_save: bool = true) -> Dictionary:
	var raw_mode := int(pve_summary.get("mode", 0))
	var mode_str := "challenge"
	var progress_num := maxi(1, int(pve_summary.get("reached_wave", 1)))
	match raw_mode:
		0: # PveManager.PveMode.STORY_CHALLENGE
			mode_str = "challenge"
			progress_num = maxi(1, int(pve_summary.get("reached_wave", 1)))
		1: # PveManager.PveMode.BOSS_RAID
			mode_str = "raid"
			progress_num = maxi(1, int(pve_summary.get("reached_wave", 2)))
		2: # PveManager.PveMode.ENDLESS_TOWER
			mode_str = "tower"
			progress_num = maxi(1, int(pve_summary.get("reached_floor", 1)))
		3: # PveManager.PveMode.TIME_ATTACK
			mode_str = "time_attack"
			progress_num = maxi(1, int(pve_summary.get("reached_wave", 1)))

	var rank_res: Dictionary = pve_summary.get("rank_result", {})
	var rank_str := str(rank_res.get("rank", "B"))
	var won := bool(pve_summary.get("cleared", false))
	var run_id := str(pve_summary.get("run_id", ""))
	return grant_match_reward(mode_str, rank_str, progress_num, won, auto_save, run_id)

# ==============================================================================
# DAILY MISSIONS (4 TYPES) & ACHIEVEMENTS
# ==============================================================================

func refresh_daily_missions_if_needed(auto_save: bool = true) -> bool:
	var today := _get_today_date()
	if daily_date != today:
		daily_date = today
		_reset_daily_missions()
		if auto_save:
			save_profile(_save_path)
		return true
	return false

func get_daily_missions() -> Array[Dictionary]:
	refresh_daily_missions_if_needed(false)
	var out: Array[Dictionary] = []
	for tpl in DAILY_MISSION_TEMPLATES:
		var mid := str(tpl["id"])
		var state: Dictionary = daily_missions.get(mid, {"progress": 0, "claimed": false})
		var target := int(tpl["target"])
		var prog := clampi(int(state.get("progress", 0)), 0, target)
		var claimed := bool(state.get("claimed", false))
		out.append({
			"id": mid,
			"kind": "daily",
			"title": str(tpl["title"]),
			"desc": str(tpl["desc"]),
			"event_key": str(tpl["event_key"]),
			"progress": prog,
			"target": target,
			"completed": prog >= target,
			"claimed": claimed,
			"claimable": prog >= target and not claimed,
			"rewards": (tpl["rewards"] as Dictionary).duplicate(true),
		})
	return out

func get_achievements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tpl in ACHIEVEMENT_TEMPLATES:
		var aid := str(tpl["id"])
		var state: Dictionary = achievements.get(aid, {"progress": 0, "claimed": false})
		var target := int(tpl["target"])
		var prog := clampi(int(state.get("progress", 0)), 0, target)
		var claimed := bool(state.get("claimed", false))
		out.append({
			"id": aid,
			"kind": "achievement",
			"title": str(tpl["title"]),
			"desc": str(tpl["desc"]),
			"event_key": str(tpl["event_key"]),
			"progress": prog,
			"target": target,
			"completed": prog >= target,
			"claimed": claimed,
			"claimable": prog >= target and not claimed,
			"rewards": (tpl["rewards"] as Dictionary).duplicate(true),
		})
	return out

## Advances daily missions and achievements matching either `id` or `event_key`.
func record_mission_progress(
	event_or_mission_id: String,
	amount: int = 1,
	set_as_max: bool = false,
	auto_save: bool = true
) -> Array[String]:
	refresh_daily_missions_if_needed(false)
	if amount <= 0:
		return []

	var updated_ids: Array[String] = []
	for tpl in DAILY_MISSION_TEMPLATES:
		var mid := str(tpl["id"])
		if mid == event_or_mission_id or str(tpl["event_key"]) == event_or_mission_id:
			if _apply_progress_to_entry(daily_missions, mid, int(tpl["target"]), amount, set_as_max):
				updated_ids.append(mid)

	for tpl in ACHIEVEMENT_TEMPLATES:
		var aid := str(tpl["id"])
		if aid == event_or_mission_id or str(tpl["event_key"]) == event_or_mission_id:
			if _apply_progress_to_entry(achievements, aid, int(tpl["target"]), amount, set_as_max):
				updated_ids.append(aid)

	if auto_save and not updated_ids.is_empty():
		save_profile(_save_path)
	return updated_ids

func claim_mission(mission_id: String, auto_save: bool = true) -> Dictionary:
	refresh_daily_missions_if_needed(false)

	var tpl := _find_mission_template(DAILY_MISSION_TEMPLATES, mission_id)
	var store := daily_missions
	var kind := "daily"
	if tpl.is_empty():
		tpl = _find_mission_template(ACHIEVEMENT_TEMPLATES, mission_id)
		store = achievements
		kind = "achievement"

	if tpl.is_empty():
		return {"ok": false, "reason": "not_found", "id": mission_id, "rewards": {}}

	var st: Dictionary = store.get(mission_id, {"progress": 0, "claimed": false})
	var target := int(tpl["target"])
	var prog := int(st.get("progress", 0))
	var claimed := bool(st.get("claimed", false))

	if claimed:
		return {"ok": false, "reason": "already_claimed", "id": mission_id, "kind": kind, "rewards": {}}
	if prog < target:
		return {"ok": false, "reason": "not_completed", "id": mission_id, "kind": kind, "progress": prog, "target": target, "rewards": {}}

	st["claimed"] = true
	store[mission_id] = st

	var rw: Dictionary = (tpl["rewards"] as Dictionary).duplicate(true)
	gold += int(rw.get("gold", 0))
	enhance_stones += int(rw.get("enhance_stones", 0))
	boss_cores += int(rw.get("boss_cores", 0))
	crystals += int(rw.get("crystals", 0))
	var lv_info := add_xp(int(rw.get("xp", 0)), false)

	if auto_save:
		save_profile(_save_path)

	currencies_changed.emit(get_currencies())
	mission_claimed.emit(mission_id, rw)
	return {
		"ok": true,
		"reason": "claimed",
		"id": mission_id,
		"kind": kind,
		"rewards": rw,
		"level_up": lv_info,
	}

func claim_achievement(achievement_id: String, auto_save: bool = true) -> Dictionary:
	return claim_mission(achievement_id, auto_save)

# ==============================================================================
# HEALTHY BM: F2P 19-ACCESSORY UNLOCKS & COSMETIC SHOP (ZERO P2W)
# ==============================================================================

func get_accessory_unlock_cost(acc_id: Variant) -> int:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return 0
	if idx in [
		int(CharacterStyleData.AccessoryId.FLAME_GAUNTLET),
		int(CharacterStyleData.AccessoryId.CYBER_BLADE),
		int(CharacterStyleData.AccessoryId.GRAVITY_HAMMER),
		int(CharacterStyleData.AccessoryId.WIND_KATANA),
	]:
		return 0
	if idx in [
		int(CharacterStyleData.AccessoryId.OP_SHANKS),
		int(CharacterStyleData.AccessoryId.NARUTO_ITACHI),
		int(CharacterStyleData.AccessoryId.OP_KAIDO),
	]:
		return 2500
	if idx in [
		int(CharacterStyleData.AccessoryId.RUBBER_FIST),
		int(CharacterStyleData.AccessoryId.ADMIRAL_MAGMA),
		int(CharacterStyleData.AccessoryId.ADMIRAL_ICE),
		int(CharacterStyleData.AccessoryId.ADMIRAL_LIGHT),
		int(CharacterStyleData.AccessoryId.OP_LAW),
		int(CharacterStyleData.AccessoryId.NARUTO_PAIN),
		int(CharacterStyleData.AccessoryId.LOL_YASUO),
	]:
		return 1500
	return 800

func is_accessory_unlocked(acc_id: Variant) -> bool:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return false
	return unlocked_accessories.has(idx)

func unlock_accessory(acc_id: Variant, auto_save: bool = true) -> Dictionary:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return {"ok": false, "reason": "invalid_accessory", "acc_id": -1}
	if unlocked_accessories.has(idx):
		return {"ok": false, "reason": "already_unlocked", "acc_id": idx, "cost_gold": 0}
	var cost_gm := get_accessory_unlock_cost(idx)
	if gold < cost_gm:
		return {"ok": false, "reason": "insufficient_gold", "acc_id": idx, "cost_gold": cost_gm}

	gold -= cost_gm
	unlocked_accessories.append(idx)
	record_mission_progress("unlock_accessory", unlocked_accessories.size(), true, false)
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	return {"ok": true, "reason": "unlocked", "acc_id": idx, "cost_gold": cost_gm}

func buy_cosmetic(
	cosmetic_id: String,
	crystal_cost: int,
	equip_slot: String = "",
	auto_equip: bool = false,
	auto_save: bool = true
) -> Dictionary:
	var clean_id := cosmetic_id.strip_edges()
	if clean_id == "":
		return {"ok": false, "reason": "invalid_cosmetic"}
	if cosmetics_owned.has(clean_id):
		return {"ok": false, "reason": "already_owned", "id": clean_id}
	var cost := maxi(0, crystal_cost)
	if crystals < cost:
		return {"ok": false, "reason": "insufficient_crystals", "id": clean_id, "cost": cost}

	crystals -= cost
	cosmetics_owned.append(clean_id)
	if auto_equip and equip_slot != "":
		equipped_cosmetics[equip_slot] = clean_id
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	return {"ok": true, "reason": "purchased", "id": clean_id, "cost": cost}

func equip_cosmetic(slot: String, cosmetic_id: String, auto_save: bool = true) -> bool:
	if slot == "" or not cosmetics_owned.has(cosmetic_id):
		return false
	equipped_cosmetics[slot] = cosmetic_id
	if auto_save:
		save_profile(_save_path)
	return true

# ==============================================================================
# MODE HELPERS & INTERNAL UTILITIES
# ==============================================================================

static func is_pve_mode(mode: Variant) -> bool:
	return _normalize_mode(mode) in ["challenge", "tower", "raid", "pve", "time_attack"]

static func is_pvp_mode(mode: Variant) -> bool:
	return _normalize_mode(mode) in ["duel_1v1", "ffa_4p", "team_2v2", "pvp"]

static func _normalize_mode(mode: Variant) -> String:
	var t := typeof(mode)
	if t == TYPE_INT or t == TYPE_FLOAT:
		match int(mode):
			0:
				return "hq_training"
			1:
				return "duel_1v1"
			2:
				return "ffa_4p"
			3:
				return "team_2v2"
			4:
				return "challenge"
			5:
				return "tower"
			6:
				return "raid"
			_:
				return "pvp"

	var s := str(mode).strip_edges().to_lower()
	match s:
		"hq_training", "training", "hq", "practice":
			return "hq_training"
		"duel_1v1", "duel", "1v1":
			return "duel_1v1"
		"ffa_4p", "ffa", "4p":
			return "ffa_4p"
		"team_2v2", "team", "2v2":
			return "team_2v2"
		"pvp", "ranked", "arena":
			return "pvp"
		"challenge", "pve_challenge", "boss_rush", "story_challenge":
			return "challenge"
		"time_attack":
			return "time_attack"
		"tower", "infinite_tower", "endless_tower":
			return "tower"
		"raid", "boss_raid", "coop_raid":
			return "raid"
		"pve", "story":
			return "pve"
		_:
			return "pvp"

static func _normalize_acc_id(acc_id: Variant) -> int:
	var t := typeof(acc_id)
	if t == TYPE_INT or t == TYPE_FLOAT:
		var idx := int(acc_id)
		return idx if (idx >= 0 and idx < ACCESSORY_COUNT) else -1
	if t == TYPE_STRING:
		var s := str(acc_id).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return iv if (iv >= 0 and iv < ACCESSORY_COUNT) else -1
		var upper := s.to_upper()
		var enum_keys := CharacterStyleData.AccessoryId.keys()
		for k in enum_keys:
			if str(k) == upper:
				return int(CharacterStyleData.AccessoryId[k])
	return -1

func _make_default_acc_state() -> Dictionary:
	return {
		"level": 0,
		"pity": 0.0,
		"attempts": 0,
		"fails": 0,
	}

func _get_afford_fail_reason(cost: Dictionary) -> String:
	if gold < int(cost.get("gold", 0)):
		return "insufficient_gold"
	if enhance_stones < int(cost.get("enhance_stones", 0)):
		return "insufficient_stones"
	if boss_cores < int(cost.get("boss_cores", 0)):
		return "insufficient_cores"
	if crystals < int(cost.get("crystals", 0)):
		return "insufficient_crystals"
	return ""

func _get_today_date() -> String:
	return Time.get_date_string_from_system()

func _reset_daily_missions() -> void:
	daily_missions.clear()
	for tpl in DAILY_MISSION_TEMPLATES:
		daily_missions[str(tpl["id"])] = {"progress": 0, "claimed": false}

func _init_achievements() -> void:
	achievements.clear()
	for tpl in ACHIEVEMENT_TEMPLATES:
		achievements[str(tpl["id"])] = {"progress": 0, "claimed": false}

func _merge_mission_dict(dest: Dictionary, raw: Dictionary) -> void:
	for k in dest.keys():
		if raw.has(k) and typeof(raw[k]) == TYPE_DICTIONARY:
			var src: Dictionary = raw[k]
			dest[k] = {
				"progress": maxi(0, int(src.get("progress", 0))),
				"claimed": bool(src.get("claimed", false)),
			}

func _apply_progress_to_entry(
	store: Dictionary,
	id: String,
	target: int,
	amount: int,
	set_as_max: bool
) -> bool:
	var st: Dictionary = store.get(id, {"progress": 0, "claimed": false})
	var old_prog := int(st.get("progress", 0))
	var new_prog := clampi(maxi(old_prog, amount) if set_as_max else (old_prog + amount), 0, target)
	if new_prog == old_prog:
		return false
	st["progress"] = new_prog
	store[id] = st
	mission_updated.emit(id, new_prog, target)
	return true

func _find_mission_template(templates: Array, mission_id: String) -> Dictionary:
	for tpl in templates:
		if str(tpl["id"]) == mission_id:
			return tpl
	return {}

func _to_int_array(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) == TYPE_ARRAY:
		for v in (raw as Array):
			out.append(int(v))
	return out
