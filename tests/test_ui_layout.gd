extends SceneTree

# Multi-resolution headless UI layout & behavior verification (based on godot-ui-control skill!)
# Checks ALL UI states (In-Match HUD, BattleFX, Lobby Normal + Inline Enhancement,
# Lobby Challenge/PVE/Missions, Full-Screen Waiting Room, MyRoom Armory+Enhancement,
# PVE 3-Choice Buff Modal, PVE S/A/B/C Result Settlement Modal) across
# 16:9 (1280x720), Ultrawide (1600x720), and 4:3 (1152x864)!

const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 720),
	Vector2i(1152, 864),
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failed := 0
	var checked := 0

	for sz in SIZES:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)

		var main: MainGame = load("res://main.tscn").instantiate()
		vp.add_child(main)
		await process_frame
		await process_frame
		await process_frame

		var screen := Rect2(Vector2(-2, -2), Vector2(sz) + Vector2(4, 4))

		# Verify no duplicate fighter name on HUD badge (e.g. never "스파이 · 스파이")
		main.player.apply_style(CharacterStyleData.StyleId.SPY, false)
		await process_frame

		# 1) Check In-Match HUD + no "3D 연습장" / "3D 본부" wording
		main.hud.close_all_modals()
		await process_frame
		await process_frame
		var p_name_txt: String = main.hud._p_name_lbl.text
		if p_name_txt == "스파이 · 스파이" or p_name_txt.contains("스파이 · 스파이"):
			failed += 1
			printerr("[HUD DUP NAME] %s -> %s" % [str(sz), p_name_txt])
		var pill_txt: String = main.hud._mode_pill_lbl.text
		if pill_txt.contains("3D 연습장") or pill_txt.contains("3D 본부"):
			failed += 1
			printerr("[HUD 3D WORDING] %s -> %s" % [str(sz), pill_txt])
		if main.hud._p_awk_bar == null:
			failed += 1
			printerr("[HUD AWK BAR] Missing _p_awk_bar at %s" % str(sz))
		# Verify collapsible command mini cheat-sheet (expanded + collapsed toggle)
		main.hud.set_command_sheet_open(true)
		await process_frame
		if not main.hud._cmd_sheet_panel.visible or main.hud._cmd_sheet_rows_cache.size() != 6:
			failed += 1
			printerr("[HUD CMD SHEET] Expected visible 6-row cheat sheet at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "HUD@%s" % str(sz))
		checked += 1

		# 1B) Check In-Match Battle Effects: Awakening Cut-In, KO Stamp, 20-Hit Combo Grade, Collapsed Sheet
		main.hud.toggle_command_sheet()
		if main.hud._cmd_sheet_panel.visible:
			failed += 1
			printerr("[HUD CMD SHEET TOGGLE] Expected collapsed after toggle at %s" % str(sz))
		main.hud.show_awakening_cutin("구미 차크라 모드 각성!!", Color(1.0, 0.56, 0.08), "나루토")
		main.hud.show_ko_stamp("K.O.!!", Color(0.92, 0.16, 0.22), "ROUND FINISH")
		main.hud._on_player_combo_updated(10, "풍둔 나선수리검!")
		main.hud._on_player_combo_updated(20, "미수옥 브레스!")
		await process_frame
		await process_frame
		if not main.hud._cutin_root.visible or not main.hud._ko_root.visible:
			failed += 1
			printerr("[HUD BATTLE FX] Cut-in or KO stamp did not become visible at %s" % str(sz))
		if main.hud._combo_rank_lbl.text != "UNBELIEVABLE!!" or not main.hud._combo_milestone_lbl.text.contains("20 HIT"):
			failed += 1
			printerr("[HUD COMBO GRADE] Expected UNBELIEVABLE!! + 20 HIT at %s, got %s / %s" % [str(sz), main.hud._combo_rank_lbl.text, main.hud._combo_milestone_lbl.text])
		failed += _check_visible_controls(main.hud, screen, "HUDBattleFX@%s" % str(sz))
		checked += 1
		main.hud.reset_banners()
		main.hud._on_player_combo_updated(0, "")
		main.hud.set_command_sheet_open(true)

		# 2) Check Main Lobby (Normal Game tab + Currency Bar + Enhancement Panel + 19 accessories + chat focus)
		main.hud.show_lobby()
		main.hud.set_lobby_main_tab("normal")
		await process_frame
		await process_frame
		if main.hud._lobby_acc_btns.size() != 19:
			failed += 1
			printerr("[LOBBY INLINE ACC COUNT] Expected 19 accessories in My Info, got %d" % main.hud._lobby_acc_btns.size())
		if main.hud._lobby_currency_lbl == null or not main.hud._lobby_currency_lbl.text.contains("GM"):
			failed += 1
			printerr("[LOBBY CURRENCY BAR] Missing currency text at %s" % str(sz))
		if main.hud._lobby_enh_btn == null:
			failed += 1
			printerr("[LOBBY ENH PANEL] Missing _lobby_enh_btn at %s" % str(sz))
		main.hud._lobby_chat_edit.grab_focus()
		main.hud._lobby_chat_edit.text = "테스트 채팅"
		main.hud._on_lobby_chat_submitted("테스트 채팅")
		await process_frame
		await process_frame
		if not main.hud._lobby_chat_edit.keep_editing_on_text_submit or vp.gui_get_focus_owner() != main.hud._lobby_chat_edit:
			failed += 1
			printerr("[LOBBY CHAT FOCUS] Expected focus retained on _lobby_chat_edit at %s, got %s" % [str(sz), str(vp.gui_get_focus_owner())])
		failed += _check_visible_controls(main.hud, screen, "LobbyNormal@%s" % str(sz))
		checked += 1

		# 3) Check Main Lobby (Challenge & PVE tab: Practice + Endless Tower + 4 Story Chapters + 4 Daily Missions)
		main.hud.set_lobby_main_tab("challenge")
		await process_frame
		await process_frame
		if not main.hud._lobby_challenge_container.visible:
			failed += 1
			printerr("[LOBBY CHALLENGE TAB] Expected _lobby_challenge_container visible at %s" % str(sz))
		var chal_txt := _collect_visible_text(main.hud._lobby_challenge_container)
		if not chal_txt.contains("연습장") or not chal_txt.contains("무한의 탑") or not chal_txt.contains("CH.1") or not chal_txt.contains("CH.4") or not chal_txt.contains("일일 미션"):
			failed += 1
			printerr("[LOBBY CHALLENGE PVE] Missing Practice/Tower/4Chapters/Missions in Challenge tab at %s" % str(sz))
		if chal_txt.contains("3D 연습장") or chal_txt.contains("3D 본부"):
			failed += 1
			printerr("[LOBBY CHALLENGE WORDING] Found forbidden '3D 연습장' text at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "LobbyChallenge@%s" % str(sz))
		checked += 1

		# 4) Check Full-Screen Waiting Room
		main.hud.toggle_waiting_room()
		await process_frame
		await process_frame
		failed += _check_visible_controls(main.hud, screen, "WaitingRoom@%s" % str(sz))
		checked += 1

		# 5) Check Full-Screen MyRoom Armory & Enhancement Panel (and Currency live update)
		main.hud.toggle_myroom()
		await process_frame
		await process_frame
		if not main.hud._myroom_overlay.visible or main.hud._myroom_enh_btn == null or main.hud._myroom_currency_lbl == null:
			failed += 1
			printerr("[MYROOM] Overlay or enhancement/currency panel missing at %s" % str(sz))
		if sz == SIZES[0]:
			var test_acc := int(main.player.accessory_id)
			main.progression.accessories[str(test_acc)] = {"unlocked": true, "level": 0, "pity": 0.0}
			var pre_lv := main.progression.get_enhance_level(test_acc)
			main.progression.add_currencies({"gold": 500, "enhance_stones": 10}, false)
			main.hud._on_enhance_pressed(true)
			await process_frame
			var post_lv := main.progression.get_enhance_level(test_acc)
			if post_lv != pre_lv + 1:
				failed += 1
				printerr("[MYROOM ENHANCE] Expected enhance %d -> %d, got %d" % [pre_lv, pre_lv + 1, post_lv])
		failed += _check_visible_controls(main.hud, screen, "MyRoom@%s" % str(sz))
		checked += 1

		# 6) Check PVE 3-Choice Roguelite Buff Modal (+ Key 1 selection test)
		main.hud.close_all_modals()
		var dummy_choices := main.pve.roll_buff_choices(3)
		main.hud.show_pve_buff_modal(dummy_choices, true, 2, 2)
		await process_frame
		await process_frame
		if not main.hud._pve_buff_overlay.visible:
			failed += 1
			printerr("[PVE BUFF MODAL] Overlay not visible at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "PveBuffModal@%s" % str(sz))
		checked += 1
		main.hud.close_all_modals()

		# 7) Check PVE S/A/B/C Rank & Reward Settlement Modal
		var mock_summary := {
			"cleared": true,
			"mode": PveManager.PveMode.STORY_CHALLENGE,
			"run_id": "ch1_pirate_raid",
			"reached_wave": 4,
			"reached_floor": 0,
			"active_buffs": [{"id": "berserk_core", "name": "광전사의 투지", "stacks": 2}],
			"rank_result": {
				"rank": "S",
				"score": 960,
				"grade_title": "전설의 전사",
				"breakdown": {"time_score": 250, "survival_score": 240, "combo_score": 230, "ko_score": 240},
			},
		}
		var mock_reward := {
			"rewards": {"gold": 480, "enhance_stones": 6, "boss_cores": 2, "crystals": 50, "xp": 320, "first_clear_crystals": 50},
			"level_up": {"leveled_up": true, "old_level": 1, "new_level": 2, "bonus_gold": 100, "bonus_crystals": 15},
			"new_record": true,
		}
		main.hud.show_pve_result_modal(mock_summary, mock_reward)
		await process_frame
		await process_frame
		if not main.hud._pve_result_overlay.visible or main.hud._pve_res_rank_lbl.text != "S":
			failed += 1
			printerr("[PVE RESULT MODAL] Not visible or wrong rank at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "PveResultModal@%s" % str(sz))
		checked += 1

		vp.queue_free()
		await process_frame

	print("=== UI LAYOUT VERIFY: %d screens checked, %d off-screen violations ===" % [checked, failed])
	quit(0 if failed == 0 else 1)

func _collect_visible_text(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node is Button:
		out += (node as Button).text + "\n"
	for ch in node.get_children():
		out += _collect_visible_text(ch)
	return out

func _check_visible_controls(hud: Node, screen: Rect2, tag: String) -> int:
	var result := {"errs": 0, "count": 0}
	_walk_controls(hud, hud, screen, tag, result)
	if int(result["count"]) == 0:
		printerr("[UI EMPTY SCREEN] %s had 0 visible controls!" % tag)
		return int(result["errs"]) + 1
	return int(result["errs"])

func _walk_controls(root_hud: Node, node: Node, screen: Rect2, tag: String, result: Dictionary) -> void:
	for child in node.get_children():
		# Skip 3D SubViewport internals (3D preview stages live inside SubViewport)
		if child is SubViewport:
			continue
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree():
				continue
			if c.size.x > 1.0 and c.size.y > 1.0:
				result["count"] = int(result["count"]) + 1
				var r := c.get_global_rect()
				if not screen.encloses(r):
					result["errs"] = int(result["errs"]) + 1
					printerr("[UI OFF-SCREEN] %s -> %s rect=%s screen=%s" % [tag, root_hud.get_path_to(c), r, screen])
			# ScrollContainer children are intentionally larger than the viewport and clipped by ScrollContainer
			if c is ScrollContainer:
				continue
		_walk_controls(root_hud, child, screen, tag, result)
