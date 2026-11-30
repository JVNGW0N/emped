extends SceneTree

# Multi-resolution headless UI layout verification (based on godot-ui-control skill!)
# Checks ALL 4 UI states (In-Match HUD, Full-Screen Main Lobby, Full-Screen Waiting Room,
# Full-Screen 3D My Room) across 16:9 (1280x720), Ultrawide (1600x720), and 4:3 (1152x864) = 12 screens!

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

		# 1) Check In-Match HUD
		main.hud.close_all_modals()
		await process_frame
		await process_frame
		var p_name_txt: String = main.hud._p_name_lbl.text
		if p_name_txt == "스파이 · 스파이" or p_name_txt.contains("스파이 · 스파이"):
			failed += 1
			printerr("[HUD DUP NAME] %s -> %s" % [str(sz), p_name_txt])
		failed += _check_visible_controls(main.hud, screen, "HUD@%s" % str(sz))
		checked += 1

		# 2) Check Full-Screen Main Lobby
		main.hud.show_lobby()
		await process_frame
		await process_frame
		failed += _check_visible_controls(main.hud, screen, "Lobby@%s" % str(sz))
		checked += 1

		# 3) Check Full-Screen Waiting Room
		main.hud.toggle_waiting_room()
		await process_frame
		await process_frame
		failed += _check_visible_controls(main.hud, screen, "WaitingRoom@%s" % str(sz))
		checked += 1

		# 4) Check Full-Screen 3D My Room (and verify all 18 accessories exist)
		main.hud.toggle_myroom()
		await process_frame
		await process_frame
		if main.hud._myroom_acc_btns.size() != 18:
			failed += 1
			printerr("[MYROOM ACC COUNT] Expected 18 accessories, got %d" % main.hud._myroom_acc_btns.size())
		failed += _check_visible_controls(main.hud, screen, "MyRoom@%s" % str(sz))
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
