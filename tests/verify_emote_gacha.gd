extends SceneTree

## Headless automated verification suite for HeroCraft (by BioForge)
## PVP Victory/Taunt Emote Random Box & 3-Body Universal EmoteAnimator.
## Run with:
##   godot --headless --rendering-method gl_compatibility --path <emped> --script res://tests/verify_emote_gacha.gd

const EmoteGachaCatalog := preload("res://scripts/emote_gacha_catalog.gd")
const ProgressionManager := preload("res://scripts/progression_manager.gd")
const EmoteAnimator := preload("res://scripts/rig/emote_animator.gd")
const SDCharacterRig := preload("res://scripts/sd_character_rig.gd")
const BodyMorphData := preload("res://scripts/body_morph_data.gd")

const TEST_SAVE_PATH := "user://verify_emote_gacha_tmp.json"
const LEGACY_SAVE_PATH := "user://verify_emote_gacha_legacy_tmp.json"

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


func _count_meshes(node: Node) -> int:
	if node == null or not is_instance_valid(node):
		return 0
	var c := 1 if node is MeshInstance3D else 0
	for ch in node.get_children():
		c += _count_meshes(ch)
	return c


func _has_non_bmp_emoji(s: String) -> bool:
	for i in s.length():
		if s.unicode_at(i) > 0xFFFF:
			return true
	return false


func _run_all() -> void:
	_cleanup_file(TEST_SAVE_PATH)
	_cleanup_file(LEGACY_SAVE_PATH)

	_test_catalog_13_emotes_weights_and_seeds()
	_test_feature_flag_init_and_faucets()
	_test_pulls_1x_5x_and_rare_plus_guarantee()
	_test_duplicate_refunds_all_4_tiers()
	_test_pity_15_epic_and_30_legendary()
	_test_token_exchange_and_locker_equip()
	_test_save_load_and_legacy_migration()
	await _test_emote_animator_3_bodies_all_13_emotes()
	await _test_ingame_taunt_cancel_victory_and_multiplayer_sync()

	_cleanup_file(TEST_SAVE_PATH)
	_cleanup_file(LEGACY_SAVE_PATH)
	EmoteAnimator.cleanup_caches()

	print("=== EMOTE GACHA VERIFY SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("VERIFY_EMOTE_GACHA_PASS")
		quit(0)
	else:
		quit(1)


func _test_catalog_13_emotes_weights_and_seeds() -> void:
	var all_emotes := EmoteGachaCatalog.get_all_emotes()
	_assert(all_emotes.size() == 13, "catalog_has_exact_13_emotes", "got=%d" % all_emotes.size())

	var total_w := EmoteGachaCatalog.get_total_tier_weight()
	_assert(is_equal_approx(total_w, 100.0), "tier_weights_sum_exact_100pct", "sum=%.4f" % total_w)
	_assert(
		is_equal_approx(EmoteGachaCatalog.get_tier_weight("common"), 50.0)
		and is_equal_approx(EmoteGachaCatalog.get_tier_weight("rare"), 30.0)
		and is_equal_approx(EmoteGachaCatalog.get_tier_weight("epic"), 15.0)
		and is_equal_approx(EmoteGachaCatalog.get_tier_weight("legendary"), 5.0),
		"tier_weights_match_50_30_15_5"
	)

	var all_zero_p2w := true
	var all_3body_compat := true
	var no_tofu_emoji := true
	for e in all_emotes:
		if bool(e.get("p2w", true)) or int(e.get("stat_bonus", 1)) != 0:
			all_zero_p2w = false
		var bc: Array = e.get("body_compatible", [])
		if not (bc.has("body_agile") and bc.has("body_balanced") and bc.has("body_heavy")):
			all_3body_compat = false
		if _has_non_bmp_emoji(str(e.get("name", ""))) or _has_non_bmp_emoji(str(e.get("tagline", ""))) or _has_non_bmp_emoji(str(e.get("desc", ""))):
			no_tofu_emoji = false
		var idx := EmoteGachaCatalog.get_net_emote_index(str(e["id"]))
		if EmoteGachaCatalog.get_emote_id_by_net_index(idx) != str(e["id"]):
			all_3body_compat = false
	_assert(all_zero_p2w, "all_13_emotes_strictly_zero_p2w_zero_stats")
	_assert(all_3body_compat, "all_13_emotes_3body_compatible_and_net_indexed")
	_assert(no_tofu_emoji, "all_13_emotes_zero_tofu_non_bmp_glyphs")

	# Verify CEO Meme Seed #1: emote_take_the_l
	var take_l := EmoteGachaCatalog.get_emote("emote_take_the_l")
	_assert(
		not take_l.is_empty()
		and str(take_l["tier"]) == "epic"
		and str(take_l["name"]) == "L을 가져가 스텝"
		and str(take_l["tagline"]) == "L 챙겨가세요~"
		and is_equal_approx(float(take_l["duration"]), 3.2)
		and str(take_l["sfx"]) == "emote_take_the_l"
		and bool(take_l["camera_zoom"])
		and str(take_l["vfx_style"]) == "neon_l_hologram",
		"ceo_seed_1_emote_take_the_l_exact_spec",
		str(take_l)
	)

	# Verify CEO Meme Seed #2: emote_cream_cheese_honey
	var cch := EmoteGachaCatalog.get_emote("emote_cream_cheese_honey")
	_assert(
		not cch.is_empty()
		and str(cch["tier"]) == "legendary"
		and str(cch["name"]) == "크림치즈허니 스웨이"
		and str(cch["tagline"]) == "달달하게 발렸죠?~"
		and is_equal_approx(float(cch["duration"]), 3.4)
		and str(cch["sfx"]) == "emote_cream_cheese_honey"
		and bool(cch["camera_zoom"])
		and str(cch["vfx_style"]) == "sparkle_hearts",
		"ceo_seed_2_emote_cream_cheese_honey_exact_spec",
		str(cch)
	)

	# Verify all 4 Legendary emotes have camera_zoom and dedicated VFX styles
	var legs := EmoteGachaCatalog.get_emotes_by_tier("legendary")
	_assert(legs.size() == 4, "legendary_tier_has_4_emotes", "got=%d" % legs.size())
	var leg_ok := true
	for lg in legs:
		if not bool(lg["camera_zoom"]) or str(lg["vfx_style"]) == "none":
			leg_ok = false
	_assert(leg_ok, "all_legendary_emotes_enable_camera_zoom_and_3d_vfx")


func _test_feature_flag_init_and_faucets() -> void:
	_assert(not ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI, "feature_flag_gear_enhancement_ui_hidden")

	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	_assert(
		pm.gold == 500 and pm.enhance_stones == 5 and pm.boss_cores == 0 and pm.crystals == 100,
		"legacy_currencies_preserved_100pct"
	)
	_assert(pm.emote_coins == 1500 and pm.emote_tokens == 0, "init_emote_coins_1500_tokens_0")
	_assert(
		pm.owned_emotes.size() == 2
		and pm.is_emote_owned("emote_dust_shoulder")
		and pm.is_emote_owned("emote_yawn_stretch")
		and pm.equipped_victory_emote == "emote_dust_shoulder"
		and pm.equipped_taunt_emotes.size() == 2
		and pm.equipped_taunt_emotes[0] == "emote_dust_shoulder"
		and pm.equipped_taunt_emotes[1] == "emote_yawn_stretch",
		"init_starters_and_default_locker_slots"
	)

	# Reward faucets: PVP loss (+180), PVP win (+300), PVE clear (+250), HQ training (+0)
	var c0 := pm.emote_coins
	var rw_pvp_loss := pm.grant_match_reward("duel_1v1", "C", 1, false, false)
	_assert(int(rw_pvp_loss["rewards"]["emote_coins"]) == 180 and pm.emote_coins == c0 + 180, "pvp_play_grants_180_emote_coins")

	var c1 := pm.emote_coins
	var rw_pvp_win := pm.grant_match_reward("duel_1v1", "A", 1, true, false)
	_assert(int(rw_pvp_win["rewards"]["emote_coins"]) == 300 and pm.emote_coins == c1 + 300, "pvp_win_grants_300_emote_coins")

	var c2 := pm.emote_coins
	var rw_pve := pm.grant_pve_run_reward({
		"cleared": true,
		"mode": 0,
		"run_id": "ch1_pirate_raid",
		"reached_wave": 3,
		"reached_floor": 1,
		"rank_result": {"rank": "A"},
	}, false)
	_assert(int(rw_pve["rewards"]["emote_coins"]) == 250 and pm.emote_coins == c2 + 250, "pve_clear_grants_250_emote_coins")

	var c3 := pm.emote_coins
	var rw_hq := pm.grant_match_reward("hq_training", "S", 1, true, false)
	_assert(int(rw_hq["rewards"]["emote_coins"]) == 0 and pm.emote_coins == c3, "hq_training_grants_0_emote_coins")


func _test_pulls_1x_5x_and_rare_plus_guarantee() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.set_rng_seed(20261203)

	# Insufficient coin guard
	pm.emote_coins = 100
	var fail_1 := pm.pull_emote_1x(false)
	var fail_5 := pm.pull_emote_5x(false)
	_assert(
		not bool(fail_1["ok"]) and str(fail_1["reason"]) == "insufficient_emote_coins"
		and not bool(fail_5["ok"]) and str(fail_5["reason"]) == "insufficient_emote_coins"
		and pm.emote_coins == 100,
		"pull_blocked_when_insufficient_emote_coins"
	)

	# 1x pull deducts exact 150 (plus any dup refund if common starter hits)
	pm.emote_coins = 1500
	var p1 := pm.pull_emote_1x(false)
	_assert(
		bool(p1["ok"])
		and int(p1["cost"]) == 150
		and (p1["results"] as Array).size() == 1
		and pm.emote_coins == 1500 - 150 + int(p1["total_refund_coins"]),
		"pull_1x_cost_150_and_exact_wallet_delta",
		str(p1)
	)

	# 5x pull deducts exact 700 and guarantees >= 1 Rare+ across 40 consecutive 5-pulls!
	pm.emote_coins = 50000
	var all_batches_had_rare_plus := true
	for _b in 40:
		var pre_c := pm.emote_coins
		var p5 := pm.pull_emote_5x(false)
		if not bool(p5["ok"]) or (p5["results"] as Array).size() != 5 or int(p5["cost"]) != 700:
			all_batches_had_rare_plus = false
			break
		if pm.emote_coins != pre_c - 700 + int(p5["total_refund_coins"]):
			all_batches_had_rare_plus = false
			break
		var has_rare_plus := false
		for r in (p5["results"] as Array):
			if EmoteGachaCatalog.get_tier_rank(str((r as Dictionary)["tier"])) >= 1:
				has_rare_plus = true
				break
		if not has_rare_plus:
			all_batches_had_rare_plus = false
			break
	_assert(all_batches_had_rare_plus, "pull_5x_40_batches_all_guarantee_at_least_1_rare_plus")


func _test_duplicate_refunds_all_4_tiers() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.set_rng_seed(77777)
	# Own every emote so every tier pull triggers duplicate refund
	pm.owned_emotes.clear()
	for eid in EmoteGachaCatalog.get_emote_ids():
		pm.owned_emotes.append(eid)
	pm.emote_coins = 10000
	pm.emote_tokens = 0

	var expected := {
		"common": [35, 30],
		"rare": [75, 60],
		"epic": [140, 100],
		"legendary": [280, 180],
	}
	for tier_key in ["common", "rare", "epic", "legendary"]:
		var pre_tok := pm.emote_tokens
		var pre_coin := pm.emote_coins
		var res := pm.pull_emote_gacha(1, false, tier_key)
		var item: Dictionary = (res["results"] as Array)[0]
		var exp_tok: int = expected[tier_key][0]
		var exp_coin: int = expected[tier_key][1]
		_assert(
			bool(res["ok"])
			and bool(item["is_duplicate"])
			and not bool(item["is_new"])
			and int(item["refund_tokens"]) == exp_tok
			and int(item["refund_coins"]) == exp_coin
			and pm.emote_tokens == pre_tok + exp_tok
			and pm.emote_coins == pre_coin - 150 + exp_coin,
			"duplicate_refund_exact_%s" % tier_key,
			str(item)
		)


func _test_pity_15_epic_and_30_legendary() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.set_rng_seed(123456)
	pm.emote_coins = 5000

	# 1) Epic+ pity at 15th pull guarantees unowned Epic or Legendary & resets epic pity
	pm.emote_pity_epic = 14
	pm.emote_pity_legendary = 14
	var ep_res := pm.pull_emote_1x(false)
	var ep_item: Dictionary = (ep_res["results"] as Array)[0]
	var ep_rank := EmoteGachaCatalog.get_tier_rank(str(ep_item["tier"]))
	_assert(
		bool(ep_res["ok"])
		and ep_rank >= 2
		and bool(ep_item["is_new"])
		and str(ep_item["pity_triggered"]) == "epic"
		and pm.emote_pity_epic == 0,
		"pity_15_guarantees_unowned_epic_plus_and_resets",
		str(ep_item)
	)

	# 2) Legendary pity at 30th pull guarantees unowned Legendary & resets BOTH epic and legendary pity
	pm.emote_pity_epic = 9
	pm.emote_pity_legendary = 29
	var leg_res := pm.pull_emote_1x(false)
	var leg_item: Dictionary = (leg_res["results"] as Array)[0]
	_assert(
		bool(leg_res["ok"])
		and str(leg_item["tier"]) == "legendary"
		and bool(leg_item["is_new"])
		and str(leg_item["pity_triggered"]) == "legendary"
		and pm.emote_pity_legendary == 0
		and pm.emote_pity_epic == 0,
		"pity_30_guarantees_unowned_legendary_and_resets_both",
		str(leg_item)
	)

	# 3) Verify 4 consecutive legendary pity triggers unlock all 4 distinct legendaries without duplicates!
	var pm_all := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm_all.set_rng_seed(987654)
	pm_all.emote_coins = 5000
	var got_legs: Array[String] = []
	for _k in 4:
		pm_all.emote_pity_legendary = 29
		var r := pm_all.pull_emote_1x(false)
		var it: Dictionary = (r["results"] as Array)[0]
		if bool(it["is_new"]) and str(it["tier"]) == "legendary":
			got_legs.append(str(it["id"]))
	_assert(
		got_legs.size() == 4 and got_legs.has("emote_cream_cheese_honey"),
		"pity_30_prioritizes_all_4_unowned_legendaries_including_cream_cheese_honey",
		str(got_legs)
	)


func _test_token_exchange_and_locker_equip() -> void:
	var pm := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm.emote_tokens = 100

	# Insufficient tokens blocked
	var low_rare := pm.exchange_emote_with_tokens("emote_slow_clap", false)
	_assert(not bool(low_rare["ok"]) and str(low_rare["reason"]) == "insufficient_emote_tokens", "token_exchange_blocked_when_low")

	# Exact costs: rare=120, epic=200, legendary=300
	pm.emote_tokens = 620
	var ex_rare := pm.exchange_emote_with_tokens("emote_slow_clap", false)
	var ex_epic := pm.exchange_emote_with_tokens("emote_take_the_l", false)
	var ex_leg := pm.exchange_emote_with_tokens("emote_cream_cheese_honey", false)
	_assert(
		bool(ex_rare["ok"]) and int(ex_rare["cost_tokens"]) == 120
		and bool(ex_epic["ok"]) and int(ex_epic["cost_tokens"]) == 200
		and bool(ex_leg["ok"]) and int(ex_leg["cost_tokens"]) == 300
		and pm.emote_tokens == 0
		and pm.is_emote_owned("emote_slow_clap")
		and pm.is_emote_owned("emote_take_the_l")
		and pm.is_emote_owned("emote_cream_cheese_honey"),
		"token_exchange_exact_120_200_300_unlocks_emotes"
	)

	# Already owned & invalid emote guards
	var dup_ex := pm.exchange_emote_with_tokens("emote_take_the_l", false)
	var bad_ex := pm.exchange_emote_with_tokens("emote_nonexistent", false)
	_assert(
		not bool(dup_ex["ok"]) and str(dup_ex["reason"]) == "already_owned"
		and not bool(bad_ex["ok"]) and str(bad_ex["reason"]) == "invalid_emote",
		"token_exchange_already_owned_and_invalid_guards"
	)

	# Locker equip & unowned/slot guards
	var unowned_eq := pm.equip_victory_emote("emote_thunder_overlord", false)
	var bad_slot := pm.equip_taunt_emote(2, "emote_take_the_l", false)
	var ok_vic := pm.equip_victory_emote("emote_cream_cheese_honey", false)
	var ok_t0 := pm.equip_taunt_emote(0, "emote_take_the_l", false)
	var ok_t1 := pm.equip_taunt_emote(1, "emote_slow_clap", false)
	_assert(
		not bool(unowned_eq["ok"]) and str(unowned_eq["reason"]) == "emote_not_owned"
		and not bool(bad_slot["ok"]) and str(bad_slot["reason"]) == "invalid_taunt_slot"
		and bool(ok_vic["ok"]) and bool(ok_t0["ok"]) and bool(ok_t1["ok"])
		and pm.get_equipped_victory_emote() == "emote_cream_cheese_honey"
		and pm.get_equipped_taunt_emote(0) == "emote_take_the_l"
		and pm.get_equipped_taunt_emote(1) == "emote_slow_clap",
		"locker_equip_victory_and_2_taunt_slots_with_guards"
	)

	var st := pm.get_emote_state()
	_assert(
		not bool(st["enable_gear_enhancement_ui"])
		and int(st["total_count"]) == 13
		and int(st["owned_count"]) == 5
		and str(st["equipped_victory_emote"]) == "emote_cream_cheese_honey"
		and (st["probability_table"] as Array).size() == 4,
		"get_emote_state_returns_complete_ui_snapshot"
	)


func _test_save_load_and_legacy_migration() -> void:
	var pm1 := ProgressionManager.new(TEST_SAVE_PATH, false)
	pm1.set_rng_seed(55555)
	pm1.emote_tokens = 320
	pm1.exchange_emote_with_tokens("emote_take_the_l", false)
	pm1.pull_emote_5x(false)
	pm1.equip_victory_emote("emote_take_the_l", false)
	pm1.equip_taunt_emote(1, "emote_take_the_l", false)
	var saved := pm1.save_profile(TEST_SAVE_PATH)
	_assert(saved, "emote_gacha_save_profile_ok")

	var pm2 := ProgressionManager.new(TEST_SAVE_PATH, true)
	_assert(
		pm2.emote_coins == pm1.emote_coins
		and pm2.emote_tokens == pm1.emote_tokens
		and pm2.owned_emotes.size() == pm1.owned_emotes.size()
		and pm2.is_emote_owned("emote_take_the_l")
		and pm2.equipped_victory_emote == "emote_take_the_l"
		and pm2.equipped_taunt_emotes[1] == "emote_take_the_l"
		and pm2.emote_pity_epic == pm1.emote_pity_epic
		and pm2.emote_pity_legendary == pm1.emote_pity_legendary
		and pm2.emote_total_pulls == pm1.emote_total_pulls,
		"emote_gacha_save_load_roundtrip_exact"
	)

	# Legacy profile without emote_gacha block MUST auto-grant 1,500 emote_coins & 2 starters!
	var legacy_json := {
		"version": 2,
		"gold": 4321,
		"enhance_stones": 12,
		"boss_cores": 2,
		"crystals": 200,
		"level": 6,
		"xp": 55,
	}
	var fa := FileAccess.open(LEGACY_SAVE_PATH, FileAccess.WRITE)
	fa.store_string(JSON.stringify(legacy_json, "\t"))
	fa.close()

	var pm_leg := ProgressionManager.new(LEGACY_SAVE_PATH, true)
	_assert(
		pm_leg.gold == 4321
		and pm_leg.emote_coins == 1500
		and pm_leg.emote_tokens == 0
		and pm_leg.owned_emotes.size() == 2
		and pm_leg.is_emote_owned("emote_dust_shoulder")
		and pm_leg.is_emote_owned("emote_yawn_stretch")
		and pm_leg.equipped_victory_emote == "emote_dust_shoulder",
		"legacy_save_migration_grants_1500_emote_coins_and_starters"
	)


func _test_emote_animator_3_bodies_all_13_emotes() -> void:
	var host := Node3D.new()
	host.name = "EmoteTestStage"
	root.add_child(host)

	var all_ids := EmoteAnimator.get_supported_emote_ids()
	_assert(all_ids.size() == 13, "emote_animator_supports_all_13_emotes")

	var bodies := [BodyMorphData.BODY_AGILE, BodyMorphData.BODY_BALANCED, BodyMorphData.BODY_HEAVY]
	var total_pose_steps := 0
	var total_vfx_meshes := 0
	var all_finite := true
	var all_vfx_ok := true
	var vfx_styles_checked := {}

	for body_id in bodies:
		var rig := SDCharacterRig.new()
		host.add_child(rig)
		rig.build()
		rig.apply_body_morph_visuals(body_id, null, BodyMorphData.WEAPON_BARE)
		await process_frame

		for eid in all_ids:
			var info := EmoteGachaCatalog.get_emote(eid)
			var dur := float(info.get("duration", 2.4))
			var vfx_style := str(info.get("vfx_style", "none"))

			var vfx_root := EmoteAnimator.spawn_emote_vfx(rig, eid)
			if vfx_root == null or not is_instance_valid(vfx_root):
				all_vfx_ok = false
			else:
				var m_cnt := _count_meshes(vfx_root)
				total_vfx_meshes += m_cnt
				if vfx_style != "none" and m_cnt < 4:
					all_vfx_ok = false
				vfx_styles_checked[vfx_style] = m_cnt

			for frac in [0.0, 0.25, 0.55, 0.85]:
				var t := dur * float(frac)
				var res := EmoteAnimator.apply_emote_pose(rig, eid, t, 0.016, body_id)
				if not bool(res.get("ok", false)):
					all_finite = false
				var bp: Vector3 = res.get("body_pos", Vector3.ZERO)
				var br: Vector3 = res.get("body_rot", Vector3.ZERO)
				if not bp.is_finite() or not br.is_finite():
					all_finite = false
				if rig.body_pivot != null and (not rig.body_pivot.position.is_finite() or not rig.body_pivot.rotation.is_finite()):
					all_finite = false
				var skel := rig.get_skeleton()
				if skel != null:
					var h_idx := skel.find_bone("DEF-hips")
					if h_idx >= 0:
						var q := skel.get_bone_pose_rotation(h_idx)
						if not q.is_finite():
							all_finite = false
				EmoteAnimator.update_emote_vfx(vfx_root, t, 0.016)
				total_pose_steps += 1

			EmoteAnimator.clear_emote_vfx(rig)
			if rig.get_node_or_null(EmoteAnimator.EMOTE_VFX_NODE_NAME) != null:
				all_vfx_ok = false
			EmoteAnimator.reset_emote_pose(rig)

		host.remove_child(rig)
		rig.free()

	root.remove_child(host)
	host.free()

	_assert(total_pose_steps == 3 * 13 * 4, "emote_animator_ran_all_3bodies_x_13emotes_x_4frames", "steps=%d" % total_pose_steps)
	_assert(all_finite, "emote_animator_all_bone_and_pivot_transforms_finite")
	_assert(
		all_vfx_ok
		and int(vfx_styles_checked.get("neon_l_hologram", 0)) >= 8
		and int(vfx_styles_checked.get("sparkle_hearts", 0)) >= 20
		and int(vfx_styles_checked.get("golden_crown", 0)) >= 20
		and int(vfx_styles_checked.get("thunder_overlord", 0)) >= 18
		and int(vfx_styles_checked.get("spotlight_dance", 0)) >= 20
		and int(vfx_styles_checked.get("single_spotlight", 0)) >= 8,
		"emote_animator_all_6_showstopper_3d_vfx_built_and_cleaned",
		"meshes=%s total=%d" % [str(vfx_styles_checked), total_vfx_meshes]
	)


func _test_ingame_taunt_cancel_victory_and_multiplayer_sync() -> void:
	var main: MainGame = load("res://main.tscn").instantiate()
	root.add_child(main)
	for _i in 10:
		await physics_frame

	main.hud.close_all_modals()
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	for _i in 10:
		await physics_frame

	# Unlock & equip G = emote_take_the_l, T = emote_cream_cheese_honey, Victory = emote_golden_crown
	main.progression.emote_tokens = 900
	main.progression.exchange_emote_with_tokens("emote_take_the_l", false)
	main.progression.exchange_emote_with_tokens("emote_cream_cheese_honey", false)
	main.progression.exchange_emote_with_tokens("emote_golden_crown_throne", false)
	main.progression.equip_taunt_emote(0, "emote_take_the_l", false)
	main.progression.equip_taunt_emote(1, "emote_cream_cheese_honey", false)
	main.progression.equip_victory_emote("emote_golden_crown_throne", false)

	var player: PlayerFighter = main.player
	player.invincible_timer = 0.0
	player.wakeup_invincible_timer = 0.0
	player.velocity = Vector3.ZERO
	player.state = FighterBase.State.IDLE

	# 1) G taunt starts emote_take_the_l + spawns EmoteVfxRoot + Tagline at Y=2.46..2.52 (X-offset beside Neon L) + instant replacement/cancel cleanup!
	var started_g := player.trigger_taunt_slot(0)
	var tag_lbl_1: Label3D = player._active_emote_tagline_lbl as Label3D
	var tag_1_dy := (tag_lbl_1.global_position.y - player.global_position.y) if is_instance_valid(tag_lbl_1) else -1.0
	var tag_1_dx := (tag_lbl_1.global_position.x - player.global_position.x) if is_instance_valid(tag_lbl_1) else 0.0
	_assert(
		started_g
		and player.active_emote_id == "emote_take_the_l"
		and not player.active_emote_is_victory
		and player.get_node_or_null(EmoteAnimator.EMOTE_VFX_NODE_NAME) != null
		and is_instance_valid(tag_lbl_1)
		and tag_lbl_1.text == "L 챙겨가세요~"
		and tag_lbl_1.font != null
		and tag_1_dy >= 2.46 and tag_1_dy <= 2.52
		and tag_1_dx >= 0.45,
		"ingame_g_taunt_starts_take_the_l_with_3d_vfx_and_aligned_tagline",
		"dy=%.3f dx=%.3f" % [tag_1_dy, tag_1_dx]
	)

	# 1b) Direct emote switch WITHOUT cancel_emote() immediately frees previous tagline label on the same frame!
	var switched_t := player.trigger_taunt_slot(1)
	var prev_lbl_freed_immediately := not is_instance_valid(tag_lbl_1)
	var tag_lbl_2: Label3D = player._active_emote_tagline_lbl as Label3D
	var tag_2_dy := (tag_lbl_2.global_position.y - player.global_position.y) if is_instance_valid(tag_lbl_2) else -1.0
	var active_tag_cnt := 0
	var tag_host: Node = player.vfx_parent if is_instance_valid(player.vfx_parent) else player
	for ch in tag_host.get_children():
		if ch is Label3D and ch.name.begins_with("EmoteTaglineLabel"):
			active_tag_cnt += 1
	_assert(
		switched_t
		and prev_lbl_freed_immediately
		and active_tag_cnt == 1
		and is_instance_valid(tag_lbl_2)
		and tag_lbl_2.text == "달달하게 발렸죠?~"
		and tag_2_dy >= 2.46 and tag_2_dy <= 2.52,
		"emote_switch_immediately_frees_previous_tagline_label_and_spawns_new",
		"prev_freed=%s cnt=%d dy=%.3f" % [str(prev_lbl_freed_immediately), active_tag_cnt, tag_2_dy]
	)

	player.cancel_emote()
	_assert(
		player.active_emote_id == ""
		and player.get_node_or_null(EmoteAnimator.EMOTE_VFX_NODE_NAME) == null
		and not is_instance_valid(player._active_emote_tagline_lbl)
		and not is_instance_valid(tag_lbl_2),
		"ingame_g_taunt_1frame_instant_cancel_clears_vfx_and_tagline"
	)

	# 2) T taunt starts emote_cream_cheese_honey + cancels immediately on incoming damage/hit!
	var started_t := player.trigger_taunt_slot(1)
	_assert(
		started_t and player.active_emote_id == "emote_cream_cheese_honey",
		"ingame_t_taunt_starts_cream_cheese_honey"
	)
	var snap := player.to_net_snapshot()
	_assert(
		str(snap.get("em", "")) == "emote_cream_cheese_honey" and not bool(snap.get("ev", true)),
		"net_snapshot_exports_active_emote_id",
		str(snap.get("em", ""))
	)
	var foe: FighterBase = main._all_fighters[1] if main._all_fighters.size() > 1 else null
	if is_instance_valid(foe):
		player.receive_hit(foe, 4.0, Vector3.BACK, 2.0, 0.0, 0.22, Color.ORANGE)
	_assert(
		player.active_emote_id == "",
		"ingame_taunt_auto_cancels_immediately_on_hit"
	)

	# 3) Multiplayer {"t":"emote"} packet + snapshot sync on RemotePlayerFighter!
	var remote := RemotePlayerFighter.new()
	remote.net_peer_id = 2
	remote.fighter_name = "RemoteRival"
	main.arena_node.add_child(remote)
	remote.equip_body_morph(BodyMorphData.BODY_BALANCED, true)
	for _i in 6:
		await physics_frame
	main._peer_to_fighter[2] = remote

	main._on_net_game_packet(2, {"t": "emote", "eid": "emote_take_the_l", "vic": false})
	_assert(
		remote.active_emote_id == "emote_take_the_l"
		and not remote.active_emote_is_victory
		and remote.get_node_or_null(EmoteAnimator.EMOTE_VFX_NODE_NAME) != null,
		"multiplayer_emote_packet_triggers_remote_fighter_vfx"
	)

	var snap_vic := remote.to_net_snapshot()
	snap_vic["em"] = "emote_cream_cheese_honey"
	snap_vic["ev"] = 1
	remote.apply_net_snapshot(snap_vic)
	_assert(
		remote.active_emote_id == "emote_cream_cheese_honey"
		and remote.active_emote_is_victory
		and remote.get_node_or_null(EmoteAnimator.EMOTE_VFX_NODE_NAME) != null,
		"multiplayer_snapshot_syncs_victory_emote_to_defeated_screen"
	)

	# 4) Victory ceremony auto-zoom & victory emote trigger
	main._trigger_victory_ceremony(player)
	_assert(
		player.active_emote_id == "emote_golden_crown_throne" and player.active_emote_is_victory,
		"pvp_victory_ceremony_triggers_equipped_victory_emote_and_closeup"
	)

	main._peer_to_fighter.erase(2)
	root.remove_child(main)
	main.free()
	await process_frame
