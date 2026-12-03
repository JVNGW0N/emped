class_name ChallengeSkillSanitizer
extends RefCounted

## Challenge Mode Anti-BS ("사기 스킬 0개") Filter, Override & Static/Runtime Auditor.
##
## Guarantees zero unfair enemy/boss skills across all 19 recycled roster kits without
## modifying shared PvP CharacterStyleData / SkillRegistry / AwakeningMoves files:
##   1. No unguardable + screen-wide / huge AoE attacks.
##   2. No infinite combos (AI combo cap <= 3 hits, heavy/multi-hit forces knockdown).
##   3. No one-shot / excessive burst damage (hard per-tier caps vs 90~108 player HP).
##   4. No >2.0s disable / stunlock (hitstun <= 1.15s, freeze <= 0.90s, combined <= 1.45s).
##   5. No un-telegraphed rapid ranged barrage (proj_count <= 2, speed <= 24, windup >= 0.26s).
##   6. No unavoidable homing tracking or instant behind-the-back enemy teleports (homing = 0.0).
##   7. All boss strong attacks require >= 1.10s telegraph -> dodge/guardable -> >= 0.75s punish gap.

const CSD := preload("res://scripts/character_style_data.gd")
const SKILL_REG := preload("res://scripts/skill_registry.gd")

# --- Hard Fairness Ceilings (verified by tests/verify_challenge_mode.gd) ---
const MAX_REGULAR_ENEMY_DAMAGE := 10.5
const MAX_ELITE_ENEMY_DAMAGE := 13.5
const MAX_BOSS_DIRECT_DAMAGE := 15.0
const MAX_BOSS_TELEGRAPH_DAMAGE := 18.0

const MAX_HITSTUN_SEC := 1.15
const MAX_FREEZE_SEC := 0.90
const MAX_COMBINED_DISABLE_SEC := 1.45 # Strictly < 2.0s
const STRICT_DISABLE_FORBIDDEN_SEC := 2.0

const MAX_COMBO_CHAIN_HITS := 3
const MAX_UNGUARDABLE_RADIUS := 3.6
const MAX_ENEMY_AOE_RADIUS := 4.4
const MAX_ENEMY_LINE_LENGTH := 10.0

const MAX_PROJECTILE_HOMING := 0.0
const MAX_PROJECTILE_BURST_WITHOUT_TELEGRAPH := 2
const MAX_PROJECTILE_SPEED := 24.0
const MIN_RANGED_WINDUP_SEC := 0.26
const MIN_HEAVY_WINDUP_SEC := 0.28
const MIN_SPECIAL_RECOVERY_SEC := 0.36
const ENEMY_RANGED_BURST_COOLDOWN_SEC := 1.80

const MIN_BOSS_TELEGRAPH_SEC := 1.10
const MAX_BOSS_TELEGRAPH_DISABLE_SEC := 0.95
const BOSS_MIN_PUNISH_RECOVERY_SEC := 0.75
const MAX_BOSS_CIRCLE_ARENA_RATIO := 0.65
const MIN_BOSS_RING_SAFEZONE_RATIO := 0.30
const MIN_BOSS_RING_SAFEZONE_RADIUS := 3.5
const MAX_BOSS_LINE_WIDTH := 4.5
const MAX_BOSS_CONE_RADIUS := 13.5
const BOSS_SCALE_CAP := 2.75

## Unfair instant teleport / multi-barrage / screen-wide special_modes remapped to fair readable equivalents.
const FAIR_SPECIAL_MODE_REMAP := {
	# Instant behind-the-back teleports or unavoidable position swaps
	"aim_hiraishin": "aim_chidori",
	"aim_law_shambles": "aim_zoro_pound",
	"aim_law_radio": "aim_cyber_laser",
	"aim_light_yata": "aim_cyber_laser",
	"zed_death_mark": "aim_zed_e",
	"yasuo_last_breath": "aim_yasuo_e",
	"awk_zed_galaxy_mark": "aim_zed_e",
	"awk_kizaru_yata_kick": "aim_light_sword",
	"awk_law_kroom_injection": "aim_cyber_laser",
	"awk_shanks_divine_kamusari": "aim_shanks_slash",
	"awk_shanks_haki_rush": "shanks_charge",
	"awk_yasuo_nightbringer_r": "aim_yasuo_e",
	# Un-telegraphed multi-wave AoE / barrage spam modes
	"aim_ice_partisan": "aim_cyber_twin",
	"light_yasakani": "aim_cyber_laser",
	"magma_meteor_rain": "aim_magma_meigo",
	"awk_kizaru_yasakani_storm": "aim_cyber_laser",
	"awk_kizaru_air_barrage": "aim_cyber_laser",
	"awk_kizaru_laser_salvo": "aim_cyber_laser",
	"awk_sasuke_chidori_senbon": "aim_chidori",
	"awk_ace_hiken_barrage": "aim_fireball",
	"awk_cyber_meteor_rain": "cyber_slash",
	"awk_naruto_mini_bijuudama": "aim_rasengan",
	"awk_itachi_yasaka_magatama": "aim_itachi_fireball",
	"awk_pain_asura_missiles": "aim_pain_bansho",
	# Huge freeze / AoE nukes converted to fair bounded specials
	"ice_age": "aim_ice_time",
	"awk_aokiji_ice_age": "aim_ice_time",
}


static func get_max_hit_damage(is_boss: bool, is_elite: bool) -> float:
	if is_boss:
		return MAX_BOSS_DIRECT_DAMAGE
	if is_elite:
		return MAX_ELITE_ENEMY_DAMAGE
	return MAX_REGULAR_ENEMY_DAMAGE


static func is_forbidden_special_mode(mode_name: String) -> bool:
	return FAIR_SPECIAL_MODE_REMAP.has(mode_name)


static func remap_special_mode(mode_name: String) -> String:
	if FAIR_SPECIAL_MODE_REMAP.has(mode_name):
		return str(FAIR_SPECIAL_MODE_REMAP[mode_name])
	return mode_name


## Sanitizes any enemy/boss move dictionary into a guaranteed fair Challenge Mode move.
static func sanitize_enemy_move(
	raw_move: Dictionary,
	is_boss: bool = false,
	is_elite: bool = false,
	slot_key: String = ""
) -> Dictionary:
	if raw_move.is_empty():
		return {}
	var mv := raw_move.duplicate(true)
	var eff_slot := slot_key if slot_key != "" else str(mv.get("slot", ""))
	var smode := str(mv.get("special_mode", ""))
	if FAIR_SPECIAL_MODE_REMAP.has(smode):
		mv["original_special_mode"] = smode
		mv["special_mode"] = str(FAIR_SPECIAL_MODE_REMAP[smode])
		smode = str(mv["special_mode"])

	# 1. Damage ceiling (Zero one-shot / absurd burst)
	var dmg_cap := get_max_hit_damage(is_boss, is_elite)
	var cur_dmg := float(mv.get("damage", 5.0))
	mv["damage"] = minf(snappedf(clampf(cur_dmg, 1.0, dmg_cap), 0.1), dmg_cap)

	# 2. Disable / Stunlock ceiling (Strictly < 2.0s combined)
	var cur_stun := clampf(float(mv.get("hitstun", 0.55)), 0.15, MAX_HITSTUN_SEC)
	var cur_freeze := clampf(float(mv.get("inflict_freeze", 0.0)), 0.0, MAX_FREEZE_SEC)
	if cur_stun + cur_freeze > MAX_COMBINED_DISABLE_SEC:
		var excess := (cur_stun + cur_freeze) - MAX_COMBINED_DISABLE_SEC
		if cur_freeze > 0.0:
			var cut_f := minf(cur_freeze, excess)
			cur_freeze -= cut_f
			excess -= cut_f
		if excess > 0.0:
			cur_stun = maxf(0.25, cur_stun - excess)
	mv["hitstun"] = minf(snappedf(cur_stun, 0.01), MAX_HITSTUN_SEC)
	if mv.has("inflict_freeze") or cur_freeze > 0.0:
		mv["inflict_freeze"] = minf(snappedf(cur_freeze, 0.01), MAX_FREEZE_SEC)

	# 3. Anti-infinite-combo rule (heavy / multi-hit forces knockdown so Ukemi activates)
	var hits := clampi(int(mv.get("hits", 1)), 1, MAX_COMBO_CHAIN_HITS)
	mv["hits"] = hits
	if cur_stun >= 0.88 or hits >= 3 or eff_slot in ["a_x", "d_x", "j_x"]:
		mv["causes_knockdown"] = true
		mv["opens_chase"] = false

	# 4. Area / Reach / Guard-Break fairness (No unguardable + wide/screen-wide AoE)
	var rad := clampf(float(mv.get("radius", 2.4)), 0.8, MAX_ENEMY_AOE_RADIUS)
	mv["radius"] = snappedf(rad, 0.05)
	if mv.has("aoe_radius"):
		mv["aoe_radius"] = snappedf(clampf(float(mv["aoe_radius"]), 0.8, MAX_ENEMY_AOE_RADIUS), 0.05)
	if mv.has("line_length") and float(mv["line_length"]) > 0.0:
		mv["line_length"] = snappedf(minf(float(mv["line_length"]), MAX_ENEMY_LINE_LENGTH), 0.1)

	var shape := str(mv.get("hitbox_shape", mv.get("shape", "melee")))
	var is_ranged_or_proj := bool(mv.get("spawns_projectile", false)) or shape == "projectile" or int(mv.get("proj_count", 0)) > 0
	var eff_aoe_r := maxf(rad, float(mv.get("aoe_radius", rad)))
	var wide_hit := (eff_aoe_r > MAX_UNGUARDABLE_RADIUS) or (shape in ["aoe", "line", "projectile"]) or float(mv.get("line_length", 0.0)) > 8.5
	if wide_hit or is_ranged_or_proj:
		mv["breaks_guard"] = false
		mv["guard_break"] = false

	# 5. Zero unavoidable homing & capped ranged barrage
	mv["proj_homing"] = MAX_PROJECTILE_HOMING
	if is_ranged_or_proj:
		var p_cnt := int(mv.get("proj_count", 1))
		mv["proj_count"] = clampi(p_cnt, 1, MAX_PROJECTILE_BURST_WITHOUT_TELEGRAPH)
		if float(mv.get("proj_speed", 0.0)) > 0.0:
			mv["proj_speed"] = snappedf(minf(float(mv["proj_speed"]), MAX_PROJECTILE_SPEED), 0.1)

	# 6. Readable startup telegraph windup & guaranteed counter-attack recovery window
	var is_heavy := bool(mv.get("breaks_guard", false)) or float(mv["damage"]) >= 8.0 or eff_slot in ["a_b", "a_x", "d_x", "j_x"]
	var min_windup := MIN_HEAVY_WINDUP_SEC if is_heavy else (MIN_RANGED_WINDUP_SEC if is_ranged_or_proj else 0.14)
	mv["windup"] = snappedf(maxf(float(mv.get("windup", min_windup)), min_windup), 0.01)
	mv["recovery"] = snappedf(maxf(float(mv.get("recovery", MIN_SPECIAL_RECOVERY_SEC)), MIN_SPECIAL_RECOVERY_SEC), 0.01)
	mv["telegraph"] = is_heavy or is_ranged_or_proj
	mv["challenge_sanitized"] = true
	return mv


## Builds a fully sanitized 5-slot special kit (+ optional awakened kit) for any of the 19 AccessoryIds.
static func get_sanitized_kit_for_accessory(
	acc_id: int,
	is_boss: bool = false,
	is_elite: bool = false
) -> Dictionary:
	var normal_slots := {}
	for slot in SKILL_REG.SLOTS:
		var raw_mv := SKILL_REG.get_slot_move(acc_id, slot, {})
		if not raw_mv.is_empty():
			normal_slots[slot] = sanitize_enemy_move(raw_mv, is_boss, is_elite, slot)

	var awk_slots := {}
	var raw_awk := CSD.get_awakened_moves(acc_id)
	for slot in SKILL_REG.SLOTS:
		if raw_awk.has(slot) and raw_awk[slot] is Dictionary:
			awk_slots[slot] = sanitize_enemy_move(raw_awk[slot] as Dictionary, is_boss, is_elite, slot)

	return {
		"accessory_id": acc_id,
		"normal": normal_slots,
		"awakened": awk_slots,
	}


## Audits a sanitized enemy move against EVERY anti-BS rule. Returns {"fair": bool, "violations": Array[String]}.
static func audit_move_fairness(mv: Dictionary, is_boss: bool = false, is_elite: bool = false) -> Dictionary:
	var violations: Array[String] = []
	var mid := str(mv.get("id", "unknown"))
	var smode := str(mv.get("special_mode", ""))
	var dmg := float(mv.get("damage", 0.0))
	var dmg_cap := get_max_hit_damage(is_boss, is_elite)
	if dmg > dmg_cap + 0.01:
		violations.append("%s:damage_over_cap(%.1f>%.1f)" % [mid, dmg, dmg_cap])
	if dmg >= 45.0:
		violations.append("%s:oneshot_damage(%.1f)" % [mid, dmg])

	var stun := float(mv.get("hitstun", 0.0))
	var frz := float(mv.get("inflict_freeze", 0.0))
	if stun > MAX_HITSTUN_SEC + 0.01:
		violations.append("%s:hitstun_over_cap(%.2f)" % [mid, stun])
	if frz > MAX_FREEZE_SEC + 0.01:
		violations.append("%s:freeze_over_cap(%.2f)" % [mid, frz])
	if stun + frz >= STRICT_DISABLE_FORBIDDEN_SEC or (stun + frz) > MAX_COMBINED_DISABLE_SEC + 0.01:
		violations.append("%s:disable_over_limit(%.2f)" % [mid, stun + frz])

	if is_forbidden_special_mode(smode):
		violations.append("%s:forbidden_special_mode(%s)" % [mid, smode])

	var homing := float(mv.get("proj_homing", 0.0))
	if homing > MAX_PROJECTILE_HOMING + 0.001:
		violations.append("%s:unavoidable_homing(%.2f)" % [mid, homing])

	var p_cnt := int(mv.get("proj_count", 0))
	if p_cnt > MAX_PROJECTILE_BURST_WITHOUT_TELEGRAPH:
		violations.append("%s:untelegraphed_ranged_barrage(count=%d)" % [mid, p_cnt])

	var p_spd := float(mv.get("proj_speed", 0.0))
	if p_spd > MAX_PROJECTILE_SPEED + 0.01:
		violations.append("%s:projectile_too_fast(%.1f)" % [mid, p_spd])

	var rad := float(mv.get("radius", 0.0))
	var aoe_r := float(mv.get("aoe_radius", rad))
	var breaks_g := bool(mv.get("breaks_guard", false))
	var shape := str(mv.get("hitbox_shape", mv.get("shape", "melee")))
	if maxf(rad, aoe_r) > MAX_ENEMY_AOE_RADIUS + 0.01:
		violations.append("%s:aoe_radius_too_wide(%.2f)" % [mid, maxf(rad, aoe_r)])
	if breaks_g and (maxf(rad, aoe_r) > MAX_UNGUARDABLE_RADIUS + 0.01 or shape in ["aoe", "line", "projectile"]):
		violations.append("%s:unguardable_wide_or_ranged(shape=%s,r=%.2f)" % [mid, shape, maxf(rad, aoe_r)])

	var hits := int(mv.get("hits", 1))
	if hits > MAX_COMBO_CHAIN_HITS:
		violations.append("%s:multi_hit_loop_risk(hits=%d)" % [mid, hits])
	if hits >= 3 and not bool(mv.get("causes_knockdown", false)):
		violations.append("%s:multi_hit_without_knockdown" % mid)

	var windup := float(mv.get("windup", 0.0))
	var rec := float(mv.get("recovery", 0.0))
	if (breaks_g or dmg >= 8.0) and windup < MIN_HEAVY_WINDUP_SEC - 0.005:
		violations.append("%s:heavy_windup_too_short(%.2f)" % [mid, windup])
	if (bool(mv.get("spawns_projectile", false)) or p_cnt > 0) and windup < MIN_RANGED_WINDUP_SEC - 0.005:
		violations.append("%s:ranged_windup_too_short(%.2f)" % [mid, windup])
	if rec < MIN_SPECIAL_RECOVERY_SEC - 0.005:
		violations.append("%s:recovery_too_short(%.2f)" % [mid, rec])

	return {
		"fair": violations.is_empty(),
		"violations": violations,
	}


## Audits a boss telegraph / pattern dictionary against every Boss Fairness contract.
static func audit_boss_telegraph_fairness(
	tel: Dictionary,
	arena_half_x: float = 23.0,
	arena_half_z: float = 17.5
) -> Dictionary:
	var violations: Array[String] = []
	var tid := str(tel.get("id", "telegraph"))
	var shape := str(tel.get("shape", "circle"))
	var charge_s := float(tel.get("charge_sec", 0.0))
	var dmg := float(tel.get("damage", 0.0))
	var stun := float(tel.get("hitstun", 0.65))
	var breaks_g := bool(tel.get("breaks_guard", false))
	var homing := float(tel.get("homing", 0.0))
	var rad := float(tel.get("radius", 0.0))
	var width := float(tel.get("width", 0.0))
	var punish_rec := float(tel.get("punish_recovery_sec", 0.85))
	var safe_ratio := float(tel.get("safezone_ratio", 0.32))

	if charge_s < MIN_BOSS_TELEGRAPH_SEC - 0.005:
		violations.append("%s:telegraph_too_short(%.2fs<%.2fs)" % [tid, charge_s, MIN_BOSS_TELEGRAPH_SEC])
	if dmg <= 0.0 or dmg > MAX_BOSS_TELEGRAPH_DAMAGE + 0.01:
		violations.append("%s:boss_damage_out_of_band(%.1f)" % [tid, dmg])
	if stun >= STRICT_DISABLE_FORBIDDEN_SEC or stun > MAX_BOSS_TELEGRAPH_DISABLE_SEC + 0.01:
		violations.append("%s:boss_disable_too_long(%.2fs)" % [tid, stun])
	if breaks_g:
		violations.append("%s:unguardable_boss_telegraph" % tid)
	if homing > 0.001:
		violations.append("%s:boss_telegraph_homing(%.2f)" % [tid, homing])
	if punish_rec < BOSS_MIN_PUNISH_RECOVERY_SEC - 0.005:
		violations.append("%s:punish_window_too_short(%.2fs)" % [tid, punish_rec])

	var min_half := minf(arena_half_x, arena_half_z)
	if shape == "circle":
		if rad > min_half * MAX_BOSS_CIRCLE_ARENA_RATIO:
			violations.append("%s:circle_covers_arena(r=%.2f,max=%.2f)" % [tid, rad, min_half * MAX_BOSS_CIRCLE_ARENA_RATIO])
	elif shape == "ring":
		var safe_r := rad * safe_ratio
		if safe_ratio < MIN_BOSS_RING_SAFEZONE_RATIO - 0.005 or safe_r < MIN_BOSS_RING_SAFEZONE_RADIUS - 0.01:
			violations.append("%s:ring_safezone_too_small(ratio=%.2f,r=%.2f)" % [tid, safe_ratio, safe_r])
	elif shape == "line":
		if width > MAX_BOSS_LINE_WIDTH + 0.01:
			violations.append("%s:line_too_wide(w=%.2f)" % [tid, width])
	elif shape == "cone":
		if rad > MAX_BOSS_CONE_RADIUS + 0.01:
			violations.append("%s:cone_too_huge(r=%.2f)" % [tid, rad])

	return {
		"fair": violations.is_empty(),
		"violations": violations,
	}
