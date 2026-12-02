extends SceneTree

## Headless automated verification suite for ProgressionManager.
## Run with: godot --headless --path <emped> --script res://tests/verify_progression.gd

const ProgressionManager := preload("res://scripts/progression_manager.gd")
const TEST_SAVE_PATH := "user://verify_progression_test_tmp.json"
const CORRUPT_SAVE_PATH := "user://verify_progression_corrupt_tmp.json"
const LEGACY_V1_SAVE_PATH := "user://verify_progression_legacy_v1_tmp.json"

var _passed: int = 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run_all")

func _assert(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		var msg := "[FAIL] %s%s" % [name, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)

func _cleanup_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _run_all() -> void:
	_cleanup_file(TEST_SAVE_PATH)
	_cleanup_file(CORRUPT_SAVE_PATH)
	_cleanup_file(LEGACY_V1_SAVE_PATH)

	_test_init_and_currency_guards()
	_test_enhance_probabilities_pity_and_milestones()
	_test_pve_vs_pvp_fair_play_separation()
	_test_match_rewards_xp_and_records()
	_test_missions_achievements_and_duplicate_claim_guard()
	_test_save_load_roundtrip_and_corrupt_recovery()
	_test_f2p_19_unlocks_and_cosmetic_bm()
	_test_modular_custom_parts_presets_and_v1_compat()
	_test_tactical_missions_stagger_rewards_and_weekly_rollover()

	_cleanup_file(TEST_SAVE_PATH)
	_cleanup_file(CORRUPT_SAVE_PATH)
	_cleanup_file(LEGACY_V1_SAVE_PATH)

	print("=== PROGRESSION VERIFY SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _test_init_and_currency_guards() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	_assert(pm.level == 1 and pm.xp == 0, "init_default_level_xp")
	_assert(pm.gold == 500 and pm.enhance_stones == 5 and pm.boss_cores == 0 and pm.crystals == 100, "init_default_currencies")
	_assert(pm.get_daily_missions().size() == 4, "init_has_4_daily_missions")
	_assert(pm.unlocked_accessories.size() == 4, "init_has_4_starter_accessories")

	# Insufficient spend must fail cleanly without mutating wallet
	var fail_spend := pm.spend_currencies({"gold": 9999}, false)
	_assert(not fail_spend and pm.gold == 500, "spend_blocked_when_insufficient_gold")

	var fail_stones := pm.spend_currencies({"enhance_stones": 50}, false)
	_assert(not fail_stones and pm.enhance_stones == 5, "spend_blocked_when_insufficient_stones")

	pm.add_currencies({"gold": 300, "enhance_stones": 10, "boss_cores": 2, "crystals": 50}, false)
	_assert(pm.gold == 800 and pm.enhance_stones == 15 and pm.boss_cores == 2 and pm.crystals == 150, "add_currencies_updates_wallet")

	var ok_spend := pm.spend_currencies({"gold": 200, "enhance_stones": 5, "boss_cores": 1}, false)
	_assert(ok_spend and pm.gold == 600 and pm.enhance_stones == 10 and pm.boss_cores == 1, "spend_deducts_when_affordable")

func _test_enhance_probabilities_pity_and_milestones() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.reset_profile(false)
	var kaido := CharacterStyleData.AccessoryId.OP_KAIDO

	# 1) Block when insufficient currency
	pm.gold = 50
	pm.enhance_stones = 0
	var blocked := pm.try_enhance_accessory(kaido, 0.0, false)
	_assert(not bool(blocked["ok"]) and not bool(blocked["success"]) and str(blocked["reason"]) == "insufficient_gold", "enhance_blocked_no_gold")

	# Grant ample materials to test +0 -> +10 mechanics thoroughly
	pm.add_currencies({"gold": 200000, "enhance_stones": 2000, "boss_cores": 200}, false)

	# 2) +0 -> +1 is 100% rate even with worst roll (99.9)
	var r0 := pm.try_enhance_accessory(kaido, 99.9, false)
	_assert(bool(r0["ok"]) and bool(r0["success"]) and int(r0["new_level"]) == 1, "enhance_0_to_1_100pct_guaranteed")
	_assert(is_equal_approx(pm.get_enhance_pity(kaido), 0.0), "enhance_success_pity_zero")

	# 3) +1 -> +2 (rate 95%, pity_gain 50%): force two failures then verify 100% pity guarantee
	var f1 := pm.try_enhance_accessory(kaido, 99.5, false)
	_assert(bool(f1["ok"]) and not bool(f1["success"]) and int(f1["new_level"]) == 1, "enhance_fail_never_downgrades_or_breaks")
	_assert(is_equal_approx(float(f1["new_pity"]), 50.0), "enhance_fail_adds_50_pity", "pity=%.1f" % float(f1["new_pity"]))

	var f2 := pm.try_enhance_accessory(kaido, 99.5, false)
	_assert(bool(f2["ok"]) and not bool(f2["success"]) and is_equal_approx(float(f2["new_pity"]), 100.0), "enhance_second_fail_reaches_100_pity")

	# Even with forced_roll = 99.9, pity >= 100 MUST guarantee success!
	var g1 := pm.try_enhance_accessory(kaido, 99.9, false)
	_assert(
		bool(g1["ok"]) and bool(g1["success"]) and bool(g1["pity_guaranteed"]) and int(g1["new_level"]) == 2 and is_equal_approx(float(g1["new_pity"]), 0.0),
		"enhance_100_pity_guarantees_success_and_resets_pity",
		str(g1)
	)

	# 4) Advance +2 -> +10 and verify Aura Tiers 0 / 1 (+5) / 2 (+7) / 3 (+10)
	_assert(pm.get_aura_tier(kaido) == 0, "aura_tier_0_below_5")
	while pm.get_enhance_level(kaido) < 5:
		var res := pm.try_enhance_accessory(kaido, 0.0, false)
		_assert(bool(res["success"]), "enhance_step_success_to_%d" % int(res["new_level"]))
	_assert(pm.get_aura_tier(kaido) == 1, "aura_tier_1_at_plus_5")

	while pm.get_enhance_level(kaido) < 7:
		pm.try_enhance_accessory(kaido, 0.0, false)
	_assert(pm.get_aura_tier(kaido) == 2, "aura_tier_2_at_plus_7")

	while pm.get_enhance_level(kaido) < 10:
		pm.try_enhance_accessory(kaido, 0.0, false)
	_assert(pm.get_enhance_level(kaido) == 10 and pm.get_aura_tier(kaido) == 3, "aura_tier_3_at_plus_10")

	# 5) Max level cap guard (+10 cannot go +11, zero cost deducted)
	var gold_before_cap := pm.gold
	var cap_res := pm.try_enhance_accessory("OP_KAIDO", 0.0, false)
	_assert(not bool(cap_res["ok"]) and str(cap_res["reason"]) == "max_level" and pm.gold == gold_before_cap, "enhance_capped_at_plus_10_string_id_supported")

	# 6) Check invalid accessory ID guard + insufficient stones/cores guards
	var inv_res := pm.try_enhance_accessory(999, 0.0, false)
	_assert(not bool(inv_res["ok"]) and str(inv_res["reason"]) == "invalid_accessory", "enhance_rejects_invalid_acc_id")

	var pm_mat := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm_mat.reset_profile(false)
	var ace := CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	pm_mat.gold = 50000
	pm_mat.enhance_stones = 0
	var no_stones := pm_mat.try_enhance_accessory(ace, 0.0, false)
	_assert(not bool(no_stones["ok"]) and str(no_stones["reason"]) == "insufficient_stones", "enhance_blocked_no_stones")

	pm_mat.enhance_stones = 500
	pm_mat.boss_cores = 0
	for _i in 4:
		pm_mat.try_enhance_accessory(ace, 0.0, false) # reach +4
	var info4 := pm_mat.get_next_enhance_info(ace)
	_assert(int(info4["next_level"]) == 5 and int(info4["next_aura_tier"]) == 1 and not bool(info4["can_afford"]), "next_enhance_info_at_4_shows_tier1_and_unaffordable")
	var no_cores := pm_mat.try_enhance_accessory(ace, 0.0, false) # +4->+5 needs 1 core
	_assert(not bool(no_cores["ok"]) and str(no_cores["reason"]) == "insufficient_cores", "enhance_blocked_no_boss_cores_at_plus_4")

	# 7) Natural RNG path (forced_roll = -1.0) must reach +10 safely within pity ceiling
	pm_mat.set_rng_seed(20261201)
	pm_mat.add_currencies({"gold": 300000, "enhance_stones": 3000, "boss_cores": 300}, false)
	var nat_attempts := 0
	while pm_mat.get_enhance_level(ace) < 10 and nat_attempts < 80:
		pm_mat.try_enhance_accessory(ace, -1.0, false)
		nat_attempts += 1
	_assert(pm_mat.get_enhance_level(ace) == 10 and nat_attempts <= 60, "natural_rng_reaches_plus_10_within_pity_bounds", "lv=%d attempts=%d" % [pm_mat.get_enhance_level(ace), nat_attempts])
	var ach5_ok := pm_mat.claim_mission("ach_first_enhance_5", false)
	var ach10_ok := pm_mat.claim_mission("ach_first_enhance_10", false)
	_assert(bool(ach5_ok["ok"]) and bool(ach10_ok["ok"]), "enhance_milestones_auto_unlock_achievements")

func _test_pve_vs_pvp_fair_play_separation() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.reset_profile(false)
	pm.add_currencies({"gold": 200000, "enhance_stones": 2000, "boss_cores": 200}, false)

	var acc := CharacterStyleData.AccessoryId.RUBBER_FIST
	var b0 := pm.get_pve_stat_bonus(acc)
	_assert(is_equal_approx(float(b0["atk_mult"]), 1.0) and is_equal_approx(float(b0["hp_bonus"]), 0.0) and (b0["passives"] as Array).is_empty(), "pve_bonus_at_0_is_baseline")

	for _i in 10:
		pm.try_enhance_accessory(acc, 0.0, false)
	var b10 := pm.get_pve_stat_bonus(acc)
	_assert(
		float(b10["atk_mult"]) >= 1.49 and float(b10["def_mult"]) >= 1.34 and float(b10["incoming_damage_mult"]) <= 0.75 and float(b10["hp_bonus"]) >= 44.0 and float(b10["mp_bonus"]) >= 29.0,
		"pve_bonus_at_10_boosts_all_stats",
		str(b10)
	)
	_assert((b10["passives"] as Array).size() == 3 and int(b10["aura_tier"]) == 3, "pve_bonus_at_10_unlocks_3_passives")

	# PVE Challenge / Tower / Raid / TimeAttack receive 100% enhancement stats
	var chal_stat := pm.get_match_stat_bonus(acc, "challenge")
	var story_stat := pm.get_match_stat_bonus(acc, "story_challenge")
	var tower_stat := pm.get_match_stat_bonus(acc, "endless_tower")
	var raid_stat := pm.get_match_stat_bonus(acc, "boss_raid")
	var ta_stat := pm.get_match_stat_bonus(acc, "time_attack")
	_assert(bool(chal_stat["applied"]) and bool(story_stat["applied"]) and not bool(chal_stat["fair_play_neutralized"]) and is_equal_approx(float(chal_stat["atk_mult"]), float(b10["atk_mult"])), "pve_challenge_gets_full_bonus")
	_assert(bool(tower_stat["applied"]) and bool(raid_stat["applied"]) and bool(ta_stat["applied"]), "pve_tower_raid_timeattack_get_full_bonus")

	# Standard PVP modes MUST neutralize stats via Fair Play
	for pvp_mode in ["duel_1v1", "ffa_4p", "team_2v2", 1, 2, 3]:
		var pvp_stat := pm.get_match_stat_bonus(acc, pvp_mode)
		_assert(
			bool(pvp_stat["fair_play_neutralized"])
			and not bool(pvp_stat["applied"])
			and is_equal_approx(float(pvp_stat["atk_mult"]), 1.0)
			and is_equal_approx(float(pvp_stat["def_mult"]), 1.0)
			and is_equal_approx(float(pvp_stat["incoming_damage_mult"]), 1.0)
			and is_equal_approx(float(pvp_stat["hp_mult"]), 1.0)
			and is_equal_approx(float(pvp_stat["mp_mult"]), 1.0)
			and (pvp_stat["passives"] as Array).is_empty()
			and int(pvp_stat["raw_level"]) == 10
			and int(pvp_stat["visual_aura_tier"]) == 3,
			"pvp_fair_play_neutralizes_%s" % str(pvp_mode),
			str(pvp_stat)
		)

	# Custom friendly room toggle ON allows enhancement stats in PVP
	var custom_pvp := pm.get_match_stat_bonus(acc, "duel_1v1", true)
	_assert(not bool(custom_pvp["fair_play_neutralized"]) and bool(custom_pvp["applied"]) and is_equal_approx(float(custom_pvp["atk_mult"]), float(b10["atk_mult"])), "pvp_custom_room_option_enables_enhance")

func _test_match_rewards_xp_and_records() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.reset_profile(false)

	# Rank S > B comparison on Challenge
	var pm_b := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm_b.reset_profile(false)
	var rw_s := pm.grant_match_reward("challenge", "S", 3, true, false)
	var rw_b := pm_b.grant_match_reward("challenge", "B", 3, true, false)
	_assert(
		int(rw_s["rewards"]["gold"]) > int(rw_b["rewards"]["gold"])
		and int(rw_s["rewards"]["enhance_stones"]) > int(rw_b["rewards"]["enhance_stones"])
		and int(rw_s["rewards"]["boss_cores"]) > int(rw_b["rewards"]["boss_cores"]),
		"rank_s_rewards_beat_rank_b"
	)
	_assert(pm.level >= 2 and bool(rw_s["level_up"]["leveled_up"]), "match_xp_triggers_level_up")
	_assert(int(pm.chapter_clears.get("challenge", {}).get("clears", 0)) == 1 and str(pm.chapter_clears.get("challenge", {}).get("best_rank", "")) == "S", "challenge_chapter_record_updated")

	# Infinite Tower progression + first-clear 5-floor milestone reward (non-repeatable)
	var tw5 := pm.grant_match_reward("tower", "A", 5, true, false)
	_assert(pm.best_tower_floor == 5 and int(tw5["rewards"]["first_clear_crystals"]) == 25 and int(tw5["rewards"]["first_clear_cores"]) == 1, "tower_floor_5_first_clear_milestone")
	var tw5_repeat := pm.grant_match_reward("tower", "S", 5, true, false)
	_assert(int(tw5_repeat["rewards"]["first_clear_crystals"]) == 0, "tower_milestone_not_double_awarded")

	# Defeat at floor 11 updates best_tower_floor to 10 (cleared 10) and grants partial consolation
	var tw11_fail := pm.grant_match_reward("tower", "C", 11, false, false)
	_assert(pm.best_tower_floor == 10 and int(tw11_fail["rewards"]["gold"]) > 0 and int(tw11_fail["rewards"]["first_clear_crystals"]) == 25, "tower_defeat_consolation_and_floor10_record")

	# HQ Training grants zero rewards (anti-farming)
	var hq_rw := pm.grant_match_reward("hq_training", "S", 3, true, false)
	_assert(int(hq_rw["rewards"]["gold"]) == 0 and int(hq_rw["rewards"]["xp"]) == 0, "hq_training_zero_rewards")

	# Raid & PVP match rewards + Lv.5 milestone +30 extra crystals check
	var raid_rw := pm.grant_match_reward("raid", "S", 3, true, false)
	_assert(int(raid_rw["rewards"]["boss_cores"]) >= 4 and int(pm.chapter_clears.get("raid", {}).get("clears", 0)) == 1, "raid_reward_grants_boss_cores_and_record")
	var pvp_win := pm.grant_match_reward("duel_1v1", "A", 1, true, false)
	var pvp_loss := pm.grant_match_reward("ffa_4p", "C", 1, false, false)
	_assert(pm.pvp_matches == 2 and pm.pvp_wins == 1 and int(pvp_win["rewards"]["boss_cores"]) == 0 and int(pvp_loss["rewards"]["gold"]) == 75, "pvp_rewards_and_counters")

	pm.level = 4
	pm.xp = 0
	var needed4 := pm.get_xp_for_next_level(4)
	var lv5_res := pm.add_xp(needed4, false)
	_assert(bool(lv5_res["leveled_up"]) and int(lv5_res["new_level"]) == 5 and int(lv5_res["bonus_crystals"]) == 40, "level_5_milestone_grants_40_crystals", str(lv5_res))

	# PveManager.run_completed bridge test (STORY_CHALLENGE=0, ENDLESS_TOWER=2)
	var pve_story_rw := pm.grant_pve_run_reward({
		"cleared": true,
		"mode": 0,
		"run_id": "ch1_pirate_raid",
		"reached_wave": 4,
		"reached_floor": 1,
		"rank_result": {"rank": "S"},
	}, false)
	_assert(str(pve_story_rw["mode"]) == "challenge" and int(pm.chapter_clears.get("ch1_pirate_raid", {}).get("clears", 0)) == 1, "grant_pve_run_reward_story_bridge")
	var pve_tower_rw := pm.grant_pve_run_reward({
		"cleared": true,
		"mode": 2,
		"run_id": "endless",
		"reached_wave": 1,
		"reached_floor": 20,
		"rank_result": {"rank": "A"},
	}, false)
	_assert(str(pve_tower_rw["mode"]) == "tower" and pm.best_tower_floor == 20 and int(pve_tower_rw["rewards"]["first_clear_crystals"]) == 50, "grant_pve_run_reward_tower_bridge")

func _test_missions_achievements_and_duplicate_claim_guard() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.reset_profile(false)

	# Premature claim blocked
	var premature := pm.claim_mission("daily_pve_clear", false)
	_assert(not bool(premature["ok"]) and str(premature["reason"]) == "not_completed", "mission_premature_claim_blocked")

	# Advance & complete daily_pve_clear (target = 2)
	pm.record_mission_progress("daily_pve_clear", 1, false, false)
	pm.record_mission_progress("pve_clear", 1, false, false)
	var gold_pre := pm.gold
	var stones_pre := pm.enhance_stones
	var claim_ok := pm.claim_mission("daily_pve_clear", false)
	var expected_gold_gain := int(claim_ok["rewards"]["gold"]) + int(claim_ok["level_up"]["bonus_gold"])
	_assert(
		bool(claim_ok["ok"])
		and int(claim_ok["rewards"]["gold"]) == 300
		and pm.gold == gold_pre + expected_gold_gain
		and pm.enhance_stones == stones_pre + 5,
		"mission_claim_grants_exact_rewards",
		"gold=%d expected=%d" % [pm.gold, gold_pre + expected_gold_gain]
	)

	# Duplicate claim MUST be blocked with zero extra gold!
	var gold_after_first := pm.gold
	var claim_dup := pm.claim_mission("daily_pve_clear", false)
	_assert(not bool(claim_dup["ok"]) and str(claim_dup["reason"]) == "already_claimed" and pm.gold == gold_after_first, "mission_duplicate_claim_blocked")

	# Achievement claim & duplicate guard
	pm.record_mission_progress("tower_floor", 10, true, false)
	var ach_ok := pm.claim_mission("ach_tower_10", false)
	var crystals_after_ach := pm.crystals
	var ach_dup := pm.claim_mission("ach_tower_10", false)
	_assert(bool(ach_ok["ok"]) and not bool(ach_dup["ok"]) and pm.crystals == crystals_after_ach, "achievement_claim_and_dup_guard")

	# Daily rollover resets daily missions ONLY, preserving permanent achievements
	pm.daily_date = "2000-01-01"
	var refreshed := pm.refresh_daily_missions_if_needed(false)
	var dailies := pm.get_daily_missions()
	var achs := pm.get_achievements()
	var ach_tower_claimed := false
	for a in achs:
		if str(a["id"]) == "ach_tower_10":
			ach_tower_claimed = bool(a["claimed"])
	_assert(refreshed and int(dailies[0]["progress"]) == 0 and not bool(dailies[0]["claimed"]) and ach_tower_claimed, "daily_rollover_resets_dailies_keeps_achievements")

func _test_save_load_roundtrip_and_corrupt_recovery() -> void:
	var pm1 := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm1.reset_profile(false)
	pm1.add_currencies({"gold": 12000, "enhance_stones": 88, "boss_cores": 12, "crystals": 450}, false)
	pm1.try_enhance_accessory(CharacterStyleData.AccessoryId.NARUTO_ITACHI, 0.0, false) # +1
	pm1.try_enhance_accessory(CharacterStyleData.AccessoryId.NARUTO_ITACHI, 99.5, false) # fail -> pity 50
	pm1.grant_match_reward("tower", "S", 15, true, false)
	pm1.unlock_accessory(CharacterStyleData.AccessoryId.OP_KAIDO, false)
	pm1.buy_cosmetic("skin_gold_nika", 300, "skin", true, false)
	var saved_ok := pm1.save_profile()
	_assert(saved_ok and FileAccess.file_exists(TEST_SAVE_PATH), "save_profile_writes_file")

	# Load into a fresh instance
	var pm2 := ProgressionManager.new(TEST_SAVE_PATH, true)
	_assert(
		pm2.gold == pm1.gold
		and pm2.enhance_stones == pm1.enhance_stones
		and pm2.boss_cores == pm1.boss_cores
		and pm2.crystals == pm1.crystals
		and pm2.level == pm1.level
		and pm2.xp == pm1.xp,
		"load_restores_wallet_and_level"
	)
	_assert(
		pm2.get_enhance_level(CharacterStyleData.AccessoryId.NARUTO_ITACHI) == 1
		and is_equal_approx(pm2.get_enhance_pity(CharacterStyleData.AccessoryId.NARUTO_ITACHI), 50.0),
		"load_restores_enhance_level_and_pity"
	)
	_assert(
		pm2.best_tower_floor == 15
		and pm2.is_accessory_unlocked(CharacterStyleData.AccessoryId.OP_KAIDO)
		and pm2.cosmetics_owned.has("skin_gold_nika")
		and str(pm2.equipped_cosmetics.get("skin", "")) == "skin_gold_nika",
		"load_restores_records_unlocks_and_cosmetics"
	)

	# Corrupt JSON graceful handling
	var fa := FileAccess.open(CORRUPT_SAVE_PATH, FileAccess.WRITE)
	fa.store_string("{corrupted_json:::")
	fa.close()
	var pm_corrupt := ProgressionManager.new(CORRUPT_SAVE_PATH, false)
	var corrupt_loaded := pm_corrupt.load_profile(CORRUPT_SAVE_PATH)
	_assert(not corrupt_loaded and pm_corrupt.level == 1 and pm_corrupt.gold == 500, "corrupt_json_falls_back_safely")

func _test_f2p_19_unlocks_and_cosmetic_bm() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.reset_profile(false)
	var crystals_start := pm.crystals

	# Unlock all 19 accessories purely with GM (0 crystals spent!)
	pm.add_currencies({"gold": 30000}, false)
	for acc_id in CharacterStyleData.get_all_accessory_ids():
		if not pm.is_accessory_unlocked(acc_id):
			var ures := pm.unlock_accessory(acc_id, false)
			_assert(bool(ures["ok"]), "f2p_unlock_acc_%d" % int(acc_id))
	_assert(pm.unlocked_accessories.size() == 19 and pm.crystals == crystals_start, "all_19_accessories_unlocked_f2p_zero_crystals")

	# Cosmetic shop spends crystals only and adds 0 combat stats
	var c_fail := pm.buy_cosmetic("aura_rainbow", 9999, "vfx_chroma", true, false)
	_assert(not bool(c_fail["ok"]) and str(c_fail["reason"]) == "insufficient_crystals", "cosmetic_blocked_when_low_crystals")
	var c_ok := pm.buy_cosmetic("vfx_crimson_haki", 80, "vfx_chroma", true, false)
	_assert(bool(c_ok["ok"]) and pm.crystals == crystals_start - 80 and str(pm.equipped_cosmetics["vfx_chroma"]) == "vfx_crimson_haki", "cosmetic_purchased_and_equipped")
	var stat_after_cosmetic := pm.get_match_stat_bonus(CharacterStyleData.AccessoryId.FLAME_GAUNTLET, "duel_1v1")
	_assert(is_equal_approx(float(stat_after_cosmetic["atk_mult"]), 1.0), "cosmetics_grant_zero_combat_power")

func _test_modular_custom_parts_presets_and_v1_compat() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.reset_profile(false)

	# 1) Starter custom parts present & all catalog entries strictly zero P2W
	var catalog := ProgressionManager.get_custom_part_catalog()
	var all_zero_p2w := not catalog.is_empty()
	for entry in catalog:
		if bool((entry as Dictionary).get("p2w", true)):
			all_zero_p2w = false
	_assert(
		all_zero_p2w and pm.is_custom_part_unlocked("head_default") and pm.is_custom_part_unlocked("skill_vfx_default"),
		"custom_parts_catalog_zero_p2w_and_starters_unlocked"
	)

	# 2) Milestone-only parts blocked from direct crystal buy; shop parts validate crystals
	var milestone_buy := pm.buy_custom_part("head_kaido_horns", -1, false, false)
	_assert(not bool(milestone_buy["ok"]) and str(milestone_buy["reason"]) == "milestone_only_part", "milestone_part_cannot_be_bought_for_zero")

	var low_crys_buy := pm.buy_custom_part("skill_vfx_azure_dragon", -1, true, false)
	_assert(not bool(low_crys_buy["ok"]) and str(low_crys_buy["reason"]) == "insufficient_crystals", "shop_custom_part_blocked_when_low_crystals")

	pm.add_currencies({"crystals": 600, "gold": 100000, "enhance_stones": 1000, "boss_cores": 100}, false)
	var shop_ok := pm.buy_custom_part("skill_vfx_azure_dragon", -1, true, false)
	var shop_head := pm.buy_custom_part("head_itachi_cowl", -1, false, false)
	var equip_ok := pm.equip_custom_part("head", "head_itachi_cowl", false)
	var equip_locked := pm.equip_custom_part("body", "body_oni_plate", false)
	_assert(
		bool(shop_ok["ok"]) and bool(shop_head["ok"]) and bool(equip_ok["ok"])
		and not bool(equip_locked["ok"]) and str(equip_locked["reason"]) == "part_not_unlocked"
		and str(pm.equipped_custom_parts["vfx_pack"]) == "skill_vfx_azure_dragon"
		and str(pm.equipped_custom_parts["head"]) == "head_itachi_cowl",
		"custom_part_shop_purchase_and_equip_guards"
	)

	# 3) Preset save/apply & round-trip persistence
	var bad_preset := pm.save_custom_preset(0, "불법 파츠", 0, {"body": "body_oni_plate"}, false)
	var good_preset := pm.save_custom_preset(0, "청룡 커스텀", CharacterStyleData.AccessoryId.OP_KAIDO, {"head": "head_itachi_cowl", "vfx_pack": "skill_vfx_azure_dragon"}, false)
	pm.equip_custom_part("head", "head_default", false)
	var applied_preset := pm.apply_custom_preset(0, false)
	_assert(
		not bool(bad_preset["ok"]) and bool(good_preset["ok"]) and bool(applied_preset["ok"])
		and str(pm.equipped_custom_parts["head"]) == "head_itachi_cowl"
		and pm.get_all_custom_presets().size() == 1,
		"custom_preset_save_apply_and_locked_guard"
	)

	# Enhance +10 + verify PVP Fair Play stays 1.0x even with custom parts & presets!
	for _i in 10:
		pm.try_enhance_accessory(CharacterStyleData.AccessoryId.OP_KAIDO, 0.0, false)
	for pvp_m in ["duel_1v1", "ffa_4p", "team_2v2"]:
		var st := pm.get_match_stat_bonus(CharacterStyleData.AccessoryId.OP_KAIDO, pvp_m)
		_assert(
			bool(st["fair_play_neutralized"]) and is_equal_approx(float(st["atk_mult"]), 1.0)
			and is_equal_approx(float(st["def_mult"]), 1.0) and is_equal_approx(float(st["hp_mult"]), 1.0)
			and is_equal_approx(float(st["mp_mult"]), 1.0),
			"pvp_zero_p2w_with_custom_parts_%s" % pvp_m
		)

	pm.save_profile(TEST_SAVE_PATH)
	var pm_loaded := ProgressionManager.new(TEST_SAVE_PATH, true)
	_assert(
		pm_loaded.is_custom_part_unlocked("skill_vfx_azure_dragon")
		and pm_loaded.is_custom_part_unlocked("head_itachi_cowl")
		and str(pm_loaded.equipped_custom_parts["head"]) == "head_itachi_cowl"
		and pm_loaded.get_all_custom_presets().size() == 1
		and str(pm_loaded.get_custom_preset(0).get("name", "")) == "청룡 커스텀",
		"custom_parts_and_presets_save_load_roundtrip"
	)

	# 4) Backward compatibility loading legacy v1 JSON profile (missing v2 keys)
	var legacy_v1 := {
		"version": 1,
		"gold": 2222,
		"enhance_stones": 33,
		"boss_cores": 4,
		"crystals": 150,
		"level": 3,
		"xp": 40,
		"best_tower_floor": 12,
		"chapter_clears": {
			"ch1_pirate_raid": {"clears": 1, "attempts": 1, "best_rank": "S", "best_floor": 4}
		},
	}
	var fa := FileAccess.open(LEGACY_V1_SAVE_PATH, FileAccess.WRITE)
	fa.store_string(JSON.stringify(legacy_v1, "\t"))
	fa.close()
	var pm_v1 := ProgressionManager.new(LEGACY_V1_SAVE_PATH, true)
	_assert(
		pm_v1.gold == 2222 and pm_v1.level == 3 and pm_v1.best_tower_floor == 12
		and pm_v1.is_custom_part_unlocked("head_default")
		and pm_v1.is_custom_part_unlocked("head_shanks_straw")
		and pm_v1.is_custom_part_unlocked("weapon_gryphon_crimson")
		and pm_v1.is_custom_part_unlocked("head_tower_crown")
		and pm_v1.get_weekly_missions().size() == 4,
		"legacy_v1_profile_migrates_and_retro_unlocks_milestones"
	)

func _test_tactical_missions_stagger_rewards_and_weekly_rollover() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.reset_profile(false)

	# Run PVE summary with 3-stagger + 2 telegraph counter breaks on Ch.2 Kaido Boss Raid
	var raid_summary := {
		"cleared": true,
		"mode": 1, # BOSS_RAID
		"run_id": "raid_ch2_kaido_descent",
		"reached_wave": 4,
		"reached_floor": 1,
		"boss_id": "boss_kaido",
		"boss_defeated": true,
		"boss_stagger_count": 3,
		"consecutive_stagger_count": 3,
		"triple_stagger_achieved": true,
		"telegraph_interrupt_count": 2,
		"stagger_reward_mult": 1.35,
		"rank_result": {"rank": "S"},
	}
	var rw := pm.grant_pve_run_reward(raid_summary, false)
	var unlocked_arr: Array = rw.get("unlocked_custom_parts", [])
	_assert(
		int(rw["rewards"]["stagger_bonus_gold"]) > 0
		and int(rw["rewards"]["stagger_bonus_stones"]) > 0
		and int(rw["rewards"]["stagger_bonus_cores"]) >= 1
		and is_equal_approx(float(rw["rewards"]["stagger_reward_mult"]), 1.35)
		and pm.total_boss_staggers == 3
		and pm.total_counter_breaks == 2
		and pm.best_consecutive_staggers == 3,
		"pve_stagger_and_counter_break_bonus_rewards_applied",
		str(rw["rewards"])
	)
	_assert(
		unlocked_arr.has("head_kaido_horns")
		and unlocked_arr.has("body_oni_plate")
		and unlocked_arr.has("back_dragon_wings")
		and unlocked_arr.has("skill_vfx_counter_gold")
		and unlocked_arr.has("back_stagger_halo")
		and pm.is_custom_part_unlocked("back_stagger_halo"),
		"pve_boss_milestones_unlock_modular_custom_parts",
		str(unlocked_arr)
	)

	# Check daily tactical bonus missions & weekly missions auto-progressed and claim cleanly
	var bonus_dailies := pm.get_daily_bonus_missions()
	var weeklies := pm.get_weekly_missions()
	_assert(bonus_dailies.size() == 2 and weeklies.size() == 4, "tactical_daily_bonus_2_and_weekly_4_initialized")

	var claim_cb := pm.claim_mission("daily_boss_counter_break", false)
	var claim_ts := pm.claim_mission("daily_triple_stagger", false)
	var dup_ts := pm.claim_mission("daily_triple_stagger", false)
	_assert(
		bool(claim_cb["ok"]) and bool(claim_ts["ok"])
		and not bool(dup_ts["ok"]) and str(dup_ts["reason"]) == "already_claimed",
		"daily_counter_break_and_triple_stagger_missions_claim_once"
	)

	# Complete weekly counter break (needs 6 total, currently 2 -> +4) and triple stagger (+2)
	pm.record_mission_progress("boss_telegraph_interrupt", 4, false, false)
	pm.record_mission_progress("triple_stagger_run", 2, false, false)
	var w_cb := pm.claim_mission("weekly_counter_break_master", false)
	var w_ts := pm.claim_mission("weekly_triple_stagger_3x", false)
	var a_cb := pm.claim_mission("ach_boss_counter_break", false)
	var a_ts := pm.claim_mission("ach_triple_stagger_master", false)
	_assert(
		bool(w_cb["ok"]) and bool(w_ts["ok"]) and bool(a_cb["ok"]) and bool(a_ts["ok"]),
		"weekly_and_achievement_counter_triple_stagger_claimed"
	)

	# Weekly rollover resets weekly_missions ONLY, keeping achievements & custom parts!
	pm.weekly_key = "W_1"
	var wk_refreshed := pm.refresh_weekly_missions_if_needed(false)
	var weeklies_after := pm.get_weekly_missions()
	var ach_cb_still_claimed := false
	for a in pm.get_achievements():
		if str(a["id"]) == "ach_boss_counter_break":
			ach_cb_still_claimed = bool(a["claimed"])
	_assert(
		wk_refreshed and int(weeklies_after[0]["progress"]) == 0 and not bool(weeklies_after[0]["claimed"])
		and ach_cb_still_claimed and pm.is_custom_part_unlocked("back_stagger_halo"),
		"weekly_rollover_resets_weeklies_preserves_achievements_and_parts"
	)
