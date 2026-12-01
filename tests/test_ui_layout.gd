extends SceneTree

# Multi-resolution headless UI layout & behavior verification (based on godot-ui-control skill!)
# Checks ALL 4 UI states (In-Match HUD, Lobby Normal + Inline My Info, Lobby Challenge/Training,
# Full-Screen Waiting Room) across 16:9 (1280x720), Ultrawide (1600x720), and 4:3 (1152x864) = 12 screens!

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

		# 2) Check Main Lobby (Normal Game tab + Inline My Info 19 accessories + persistent chat focus)
		main.hud.show_lobby()
		main.hud.set_lobby_main_tab("normal")
		await process_frame
		await process_frame
		if main.hud._lobby_acc_btns.size() != 19:
			failed += 1
			printerr("[LOBBY INLINE ACC COUNT] Expected 19 accessories in My Info, got %d" % main.hud._lobby_acc_btns.size())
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

		# 3) Check Main Lobby (Challenge & Training tab)
		main.hud.set_lobby_main_tab("challenge")
		await process_frame
		await process_frame
		if not main.hud._lobby_challenge_container.visible:
			failed += 1
			printerr("[LOBBY CHALLENGE TAB] Expected _lobby_challenge_container visible at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "LobbyChallenge@%s" % str(sz))
		checked += 1

		# 4) Check Full-Screen Waiting Room
		main.hud.toggle_waiting_room()
		await process_frame
		await process_frame
		failed += _check_visible_controls(main.hud, screen, "WaitingRoom@%s" % str(sz))
		checked += 1

		vp.queue_free()
		await process_frame

	print("=== UI LAYOUT VERIFY: %d screens checked, %d off-screen violations ===" % [checked, failed])
	quit(0 if failed == 0 else 1)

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
