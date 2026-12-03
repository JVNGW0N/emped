class_name MobileTouchPad
extends Control

# ==============================================================================
# EMPED Mobile Fighting-Game Virtual Touch Pad
# - Left Thumb: 8-way floating/anchored analog joystick (+ outer ring auto-dash & DASH pill)
# - Right Thumb: Ergonomic fighting-game arc (C, X/D-Hold charge, V jump/chase, X+C Guard, Z+C/Z+X/Z+XC, F Grab)
# - True multi-touch finger-index tracking (left thumb moves while right thumb chains combos!)
# - Also works via mouse click/drag on desktop when toggled ON via top HUD [패드] button!
# - 100% NanumGothic-Regular tofu-free Korean labels (zero emoji glyphs).
# ==============================================================================

const COL_BG := Color(0.06, 0.09, 0.16, 0.56)
const COL_RING := Color(0.75, 0.86, 1.0, 0.42)
const COL_CYAN := Color(0.24, 0.88, 1.0, 0.92)
const COL_ORANGE := Color(1.0, 0.54, 0.16, 0.92)
const COL_GOLD := Color(1.0, 0.80, 0.22, 0.92)
const COL_CRIMSON := Color(0.96, 0.26, 0.30, 0.92)
const COL_PURPLE := Color(0.74, 0.42, 1.0, 0.92)
const COL_MINT := Color(0.28, 0.94, 0.66, 0.92)

var _player: PlayerFighter = null
var _ui_font: Font = null

# Geometry (recomputed cleanly on viewport resize for both 1280x720 and 844x390 phones!)
var _joy_center: Vector2 = Vector2(126.0, 586.0)
var _joy_outer_r: float = 78.0
var _joy_knob_r: float = 29.0
var _joy_knob_pos: Vector2 = Vector2(126.0, 586.0)
var _joy_vec: Vector2 = Vector2.ZERO
var _joy_outer_dash: bool = false
var _joy_finger_idx: int = -1 # -1 = none, -2 = mouse

# Action button definitions: id -> {center, radius, title, sub, color, pressed, hold_mode}
var _btns: Dictionary = {}
var _btn_order: Array[String] = ["c", "x", "v", "guard", "dash", "zc", "zx", "zxc", "grab"]
var _finger_to_btn: Dictionary = {} # int (finger_idx or -2 for mouse) -> String btn_id
var _dash_btn_held: bool = false
var _x_charge_ratio: float = 0.0


static func detect_mobile_or_touch() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		var res: Variant = JavaScriptBridge.eval(
			"('ontouchstart' in window) || ((navigator.maxTouchPoints || 0) > 0) || /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent || '')"
		)
		if typeof(res) == TYPE_BOOL and bool(res):
			return true
	return false


func _ready() -> void:
	name = "MobileTouchPad"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_font = ThemeDB.fallback_font
	var f_res := load("res://assets/fonts/NanumGothic-Regular.ttf")
	if f_res is Font:
		_ui_font = f_res
	_init_buttons()
	_relayout()
	get_viewport().size_changed.connect(_relayout)


func bind_player(p: PlayerFighter) -> void:
	_player = p


func reset_all_touches() -> void:
	_joy_finger_idx = -1
	_joy_vec = Vector2.ZERO
	_joy_outer_dash = false
	_joy_knob_pos = _joy_center
	_dash_btn_held = false
	_x_charge_ratio = 0.0
	for k in _btns.keys():
		(_btns[k] as Dictionary)["pressed"] = false
	_finger_to_btn.clear()
	if is_instance_valid(_player):
		_player.touch_release_all()
	queue_redraw()


func _init_buttons() -> void:
	_btns = {
		"c": {"center": Vector2.ZERO, "radius": 42.0, "title": "C", "sub": "평타", "color": COL_CYAN, "pressed": false, "hold": false},
		"x": {"center": Vector2.ZERO, "radius": 40.0, "title": "X", "sub": "강타/꾹", "color": COL_ORANGE, "pressed": false, "hold": true},
		"v": {"center": Vector2.ZERO, "radius": 34.0, "title": "V", "sub": "점프/추격", "color": COL_MINT, "pressed": false, "hold": false},
		"guard": {"center": Vector2.ZERO, "radius": 31.0, "title": "가드", "sub": "X+C", "color": COL_GOLD, "pressed": false, "hold": true},
		"dash": {"center": Vector2.ZERO, "radius": 28.0, "title": "대시", "sub": "D", "color": COL_GOLD, "pressed": false, "hold": true},
		"zc": {"center": Vector2.ZERO, "radius": 27.0, "title": "Z+C", "sub": "스킬1", "color": COL_CYAN, "pressed": false, "hold": false},
		"zx": {"center": Vector2.ZERO, "radius": 27.0, "title": "Z+X", "sub": "스킬2", "color": COL_GOLD, "pressed": false, "hold": false},
		"zxc": {"center": Vector2.ZERO, "radius": 29.0, "title": "Z+XC", "sub": "필살", "color": COL_CRIMSON, "pressed": false, "hold": false},
		"grab": {"center": Vector2.ZERO, "radius": 24.0, "title": "F", "sub": "잡기", "color": COL_PURPLE, "pressed": false, "hold": false},
	}


func _relayout() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 10.0 or vp.y <= 10.0:
		vp = Vector2(1280.0, 720.0)
	var sc := clampf(minf(vp.x / 1280.0, vp.y / 720.0), 0.58, 1.12)

	# Bottom-Left Analog Joystick + Compact DASH button above-right of stick
	_joy_outer_r = 76.0 * sc
	_joy_knob_r = 28.0 * sc
	_joy_center = Vector2(126.0 * sc, vp.y - 122.0 * sc)
	if _joy_finger_idx == -1:
		_joy_knob_pos = _joy_center

	# Bottom-Right Fighting-Game Ergonomic Arc (zero overlap at both 1280x720 and 844x390!)
	var rx := vp.x - 108.0 * sc
	var ry := vp.y - 110.0 * sc

	_set_btn_geom("c", Vector2(rx - 64.0 * sc, ry + 14.0 * sc), 43.0 * sc)
	_set_btn_geom("x", Vector2(rx + 28.0 * sc, ry - 26.0 * sc), 41.0 * sc)
	_set_btn_geom("v", Vector2(rx - 148.0 * sc, ry + 34.0 * sc), 34.0 * sc)
	_set_btn_geom("guard", Vector2(rx - 140.0 * sc, ry - 52.0 * sc), 31.0 * sc)
	_set_btn_geom("grab", Vector2(rx - 208.0 * sc, ry - 20.0 * sc), 25.0 * sc)

	# Upper Skill Arc (Z+C, Z+X, Z+XC) neatly curved above C/X!
	_set_btn_geom("zc", Vector2(rx - 106.0 * sc, ry - 128.0 * sc), 28.0 * sc)
	_set_btn_geom("zx", Vector2(rx - 36.0 * sc, ry - 146.0 * sc), 28.0 * sc)
	_set_btn_geom("zxc", Vector2(rx + 36.0 * sc, ry - 126.0 * sc), 30.0 * sc)

	# Left-side DASH button right above joystick
	_set_btn_geom("dash", Vector2(_joy_center.x + 88.0 * sc, _joy_center.y - 78.0 * sc), 28.0 * sc)
	queue_redraw()


func _set_btn_geom(id: String, center: Vector2, rad: float) -> void:
	if not _btns.has(id):
		return
	var b: Dictionary = _btns[id]
	b["center"] = center
	b["radius"] = rad


func get_button_rects() -> Dictionary:
	var out := {}
	for id in _btn_order:
		var b: Dictionary = _btns[id]
		var c: Vector2 = b["center"]
		var r: float = float(b["radius"])
		out[id] = Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
	out["joystick"] = Rect2(_joy_center - Vector2(_joy_outer_r, _joy_outer_r), Vector2(_joy_outer_r * 2.0, _joy_outer_r * 2.0))
	return out


func _hit_test_button(pos: Vector2) -> String:
	var best_id := ""
	var best_d := 99999.0
	for id in _btn_order:
		var b: Dictionary = _btns[id]
		var c: Vector2 = b["center"]
		var r: float = float(b["radius"]) * 1.12 # Forgiving thumb hitbox
		var d := pos.distance_to(c)
		if d <= r and d < best_d:
			best_d = d
			best_id = id
	return best_id


func _is_in_joy_zone(pos: Vector2) -> bool:
	return pos.distance_to(_joy_center) <= _joy_outer_r * 1.45


func _input(event: InputEvent) -> void:
	if not visible or not is_instance_valid(_player) or _player.input_blocked:
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			if _handle_pointer_down(te.index, te.position):
				get_viewport().set_input_as_handled()
		else:
			if _handle_pointer_up(te.index):
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if _handle_pointer_drag(de.index, de.position):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _handle_pointer_down(-2, mb.position):
					get_viewport().set_input_as_handled()
			else:
				if _handle_pointer_up(-2):
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _joy_finger_idx == -2:
			if _handle_pointer_drag(-2, mm.position):
				get_viewport().set_input_as_handled()


func _handle_pointer_down(idx: int, pos: Vector2) -> bool:
	var hit_btn := _hit_test_button(pos)
	if hit_btn != "":
		var already_down: bool = bool((_btns[hit_btn] as Dictionary)["pressed"])
		_finger_to_btn[idx] = hit_btn
		if not already_down:
			_set_btn_pressed(hit_btn, true)
		return true
	if _joy_finger_idx == -1 and _is_in_joy_zone(pos):
		_joy_finger_idx = idx
		_update_joystick(pos)
		return true
	return false


func _handle_pointer_drag(idx: int, pos: Vector2) -> bool:
	if idx == _joy_finger_idx:
		_update_joystick(pos)
		return true
	return _finger_to_btn.has(idx)


func _handle_pointer_up(idx: int) -> bool:
	if idx == _joy_finger_idx:
		_joy_finger_idx = -1
		_joy_vec = Vector2.ZERO
		_joy_outer_dash = false
		_joy_knob_pos = _joy_center
		if is_instance_valid(_player):
			_player.touch_set_joystick(Vector2.ZERO, _dash_btn_held)
		queue_redraw()
		return true
	if _finger_to_btn.has(idx):
		var bid: String = str(_finger_to_btn[idx])
		_finger_to_btn.erase(idx)
		# Only release button if no other finger is holding the same button
		var still_held := false
		for v in _finger_to_btn.values():
			if str(v) == bid:
				still_held = true
				break
		if not still_held:
			_set_btn_pressed(bid, false)
		return true
	return false


func _update_joystick(pos: Vector2) -> void:
	var delta := pos - _joy_center
	var dist := delta.length()
	var clamped_d := minf(dist, _joy_outer_r)
	var dir := delta / dist if dist > 0.001 else Vector2.ZERO
	_joy_knob_pos = _joy_center + dir * clamped_d
	var mag := clampf(dist / maxf(_joy_outer_r, 1.0), 0.0, 1.0)
	if mag < 0.16:
		_joy_vec = Vector2.ZERO
		_joy_outer_dash = false
	else:
		_joy_vec = dir * mag
		_joy_outer_dash = (mag >= 0.84)
	if is_instance_valid(_player):
		_player.touch_set_joystick(_joy_vec, _joy_outer_dash or _dash_btn_held)
	queue_redraw()


func _set_btn_pressed(bid: String, pressed: bool) -> void:
	if not _btns.has(bid):
		return
	var b: Dictionary = _btns[bid]
	b["pressed"] = pressed
	queue_redraw()
	if not is_instance_valid(_player):
		return
	match bid:
		"c":
			if pressed:
				_player.touch_press_weak()
		"x":
			_player.touch_set_strong(pressed)
		"v":
			if pressed:
				_player.touch_press_jump()
		"guard":
			_player.touch_set_guard(pressed)
		"dash":
			_dash_btn_held = pressed
			_player.touch_set_dash(pressed or _joy_outer_dash)
		"grab":
			if pressed:
				_player.touch_press_grab()
		"zc", "zx", "zxc":
			if pressed:
				_player.touch_press_skill(bid)


func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(_player):
		return
	var new_cr := 0.0
	if _player.state == FighterBase.State.CHARGING:
		new_cr = clampf(_player._charge_elapsed / maxf(FighterBase.CHARGE_BREAK_TIME, 0.01), 0.0, 1.0)
	if absf(new_cr - _x_charge_ratio) > 0.02:
		_x_charge_ratio = new_cr
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	# 1) Left Analog Joystick Base + Outer Dash Ring + Thumb Knob
	draw_circle(_joy_center, _joy_outer_r, COL_BG)
	draw_arc(_joy_center, _joy_outer_r, 0.0, TAU, 40, COL_GOLD if (_joy_outer_dash or _dash_btn_held) else COL_RING, 2.5, true)
	draw_arc(_joy_center, _joy_outer_r * 0.84, 0.0, TAU, 32, Color(1.0, 0.82, 0.28, 0.24), 1.5, true)
	# Subtle 4-way ticks
	for dir_v in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var p1: Vector2 = _joy_center + dir_v * (_joy_outer_r * 0.55)
		var p2: Vector2 = _joy_center + dir_v * (_joy_outer_r * 0.78)
		draw_line(p1, p2, Color(0.85, 0.92, 1.0, 0.26), 2.0, true)
	var knob_col := COL_GOLD if _joy_outer_dash else (COL_CYAN if _joy_finger_idx != -1 else Color(0.86, 0.92, 1.0, 0.78))
	draw_circle(_joy_knob_pos, _joy_knob_r, Color(knob_col.r, knob_col.g, knob_col.b, 0.42))
	draw_arc(_joy_knob_pos, _joy_knob_r, 0.0, TAU, 28, knob_col, 2.5, true)

	# 2) Right Action Buttons + Skill Arc
	var cur_mp := _player.mp if is_instance_valid(_player) else 100.0
	var inf_mp := _player.training_infinite_mp if is_instance_valid(_player) else false
	for id in _btn_order:
		var b: Dictionary = _btns[id]
		var c: Vector2 = b["center"]
		var r: float = float(b["radius"])
		var col: Color = b["color"]
		var is_down: bool = bool(b["pressed"])
		var dim_mp := false
		if id == "grab" and is_instance_valid(_player) and _player.body_morph_id != "":
			dim_mp = true
		if not inf_mp and id in ["zc", "zx", "zxc"]:
			var req := 12.0 if id == "zc" else (20.0 if id == "zx" else 30.0)
			if cur_mp < req:
				dim_mp = true
		var fill_a := 0.52 if is_down else (0.14 if dim_mp else 0.28)
		var rim_a := 1.0 if is_down else (0.38 if dim_mp else 0.92)
		draw_circle(c, r, Color(0.04, 0.06, 0.12, 0.74))
		draw_circle(c, r * (0.94 if is_down else 0.88), Color(col.r, col.g, col.b, fill_a))
		draw_arc(c, r, 0.0, TAU, 32, Color(col.r, col.g, col.b, rim_a), 3.2 if is_down else 2.4, true)

		# Live D-Hold charge progress ring on X button!
		if id == "x" and _x_charge_ratio > 0.01:
			draw_arc(c, r + 4.5, -PI * 0.5, -PI * 0.5 + TAU * _x_charge_ratio, 32, COL_GOLD, 4.2, true)

		if _ui_font != null:
			var t_str: String = str(b["title"])
			var s_str: String = str(b["sub"])
			var f_big := maxi(12, int(round(r * (0.43 if t_str.length() <= 2 else 0.31))))
			var f_sub := maxi(10, int(round(r * 0.24)))
			var txt_col := Color(0.70, 0.74, 0.82, 0.60) if dim_mp else Color(1.0, 1.0, 1.0, 0.98)
			var sub_col := Color(0.66, 0.72, 0.82, 0.52) if dim_mp else col.lightened(0.35)
			var out_col := Color(0.02, 0.03, 0.06, 0.92)
			var t_sz := _ui_font.get_string_size(t_str, HORIZONTAL_ALIGNMENT_CENTER, -1, f_big)
			var s_sz := _ui_font.get_string_size(s_str, HORIZONTAL_ALIGNMENT_CENTER, -1, f_sub)
			var t_pos := Vector2(c.x - t_sz.x * 0.5, c.y + f_big * 0.12)
			var s_pos := Vector2(c.x - s_sz.x * 0.5, c.y + r * 0.58)
			draw_string_outline(_ui_font, t_pos, t_str, HORIZONTAL_ALIGNMENT_LEFT, -1, f_big, 3, out_col)
			draw_string(_ui_font, t_pos, t_str, HORIZONTAL_ALIGNMENT_LEFT, -1, f_big, txt_col)
			draw_string_outline(_ui_font, s_pos, s_str, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sub, 2, out_col)
			draw_string(_ui_font, s_pos, s_str, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sub, sub_col)
