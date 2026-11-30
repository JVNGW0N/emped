extends SceneTree

# Multi-resolution headless UI layout verification (based on godot-ui-control skill!)
# Checks HUD, Waiting Room modal, and My Room modal across 16:9, Ultrawide, and 4:3 viewports.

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
		# 1) Check default HQ HUD
		failed += _check_visible_controls(main.hud, screen, "HUD@%s" % str(sz))
		checked += 1

		# 2) Check Waiting Room modal
		main.hud.toggle_waiting_room()
		await process_frame
		await process_frame
		failed += _check_visible_controls(main.hud, screen, "WaitingRoom@%s" % str(sz))
		checked += 1

		# 3) Check My Room modal
		main.hud.toggle_myroom()
		await process_frame
		await process_frame
		failed += _check_visible_controls(main.hud, screen, "MyRoom@%s" % str(sz))
		checked += 1

		vp.queue_free()
		await process_frame

	print("=== UI LAYOUT VERIFY: %d screens checked, %d off-screen violations ===" % [checked, failed])
	quit(0 if failed == 0 else 1)

func _check_visible_controls(hud: Node, screen: Rect2, tag: String) -> int:
	var errs := 0
	for node in hud.find_children("*", "Control", true, false):
		var c := node as Control
		if c == null or not c.is_visible_in_tree():
			continue
		if c.size.x <= 1.0 or c.size.y <= 1.0:
			continue
		var r := c.get_global_rect()
		if not screen.encloses(r):
			errs += 1
			printerr("[UI OFF-SCREEN] %s -> %s rect=%s screen=%s" % [tag, hud.get_path_to(c), r, screen])
	return errs
