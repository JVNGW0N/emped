class_name GameHUD
extends CanvasLayer

var _player: FighterBase
var _enemy: FighterBase

var _p_title_lbl: Label
var _p_hp_bar: ProgressBar
var _p_hp_val_lbl: Label
var _p_mp_bar: ProgressBar
var _p_mp_val_lbl: Label
var _p_stocks_lbl: Label
var _p_item_lbl: Label

var _e_title_lbl: Label
var _e_hp_bar: ProgressBar
var _e_hp_val_lbl: Label
var _e_stocks_lbl: Label

var _banner_panel: PanelContainer
var _banner_lbl: Label
var _sub_banner_lbl: Label
var _banner_timer: float = 0.0
var _match_ended: bool = false

var _combo_box: VBoxContainer
var _combo_count_lbl: Label
var _combo_move_lbl: Label
var _combo_pop_scale: float = 1.0

func _ready() -> void:
	_build_ui()

func bind_fighters(player: FighterBase, enemy: FighterBase) -> void:
	_player = player
	_enemy = enemy
	if not _player.stats_changed.is_connected(_refresh_hud):
		_player.stats_changed.connect(_refresh_hud)
	if not _player.combo_updated.is_connected(_on_player_combo_updated):
		_player.combo_updated.connect(_on_player_combo_updated)
	if not _enemy.stats_changed.is_connected(_refresh_hud):
		_enemy.stats_changed.connect(_refresh_hud)
	_refresh_hud()

func _on_player_combo_updated(count: int, move_label: String) -> void:
	if _combo_box == null:
		return
	if count >= 2:
		_combo_box.visible = true
		_combo_count_lbl.text = "%d HIT!" % count
		_combo_move_lbl.text = move_label
		_combo_pop_scale = 1.35
	else:
		_combo_box.visible = false

func _process(delta: float) -> void:
	if not _match_ended and _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	if _combo_box != null and _combo_box.visible and _combo_pop_scale > 1.0:
		_combo_pop_scale = lerpf(_combo_pop_scale, 1.0, clampf(delta * 14.0, 0.0, 1.0))
		_combo_box.scale = Vector2.ONE * _combo_pop_scale

func show_event_banner(text: String, duration: float = 1.5, color: Color = Color(1.0, 0.85, 0.2)) -> void:
	if _match_ended:
		return
	_banner_lbl.text = text
	_banner_lbl.add_theme_color_override("font_color", color)
	_sub_banner_lbl.visible = false
	_banner_panel.visible = true
	_banner_timer = duration

func show_match_result(player_won: bool) -> void:
	_match_ended = true
	_banner_timer = 0.0
	_banner_lbl.text = "YOU WIN!" if player_won else "YOU LOSE!"
	_banner_lbl.add_theme_color_override("font_color", Color(0.3, 0.95, 0.45) if player_won else Color(1.0, 0.3, 0.3))
	_sub_banner_lbl.text = "R 키를 눌러 새 경기 시작"
	_sub_banner_lbl.visible = true
	_banner_panel.visible = true

func reset_banners() -> void:
	_match_ended = false
	_banner_timer = 0.0
	_banner_panel.visible = false
	_sub_banner_lbl.visible = false
	_refresh_hud()

func _refresh_hud() -> void:
	if is_instance_valid(_player):
		var acc_name: String = _player.accessory_cfg.get("name", "")
		var acc_key: String = _player.accessory_cfg.get("hotkey", "")
		var style_key: String = _player.style_cfg.get("hotkey", "")
		_p_title_lbl.text = "%s (%s)  |  %s [%s]" % [_player.fighter_name, style_key, acc_name, acc_key]

		_p_hp_bar.max_value = _player.max_hp
		_p_hp_bar.value = _player.hp
		_p_hp_val_lbl.text = "%d / %d" % [int(ceil(_player.hp)), int(_player.max_hp)]

		_p_mp_bar.max_value = _player.max_mp
		_p_mp_bar.value = _player.mp
		_p_mp_val_lbl.text = "%d / %d" % [int(floor(_player.mp)), int(_player.max_mp)]

		_p_stocks_lbl.text = _format_stocks(_player.stocks)

		if _player.held_item_type == FieldItem.ItemType.POWER_BAT:
			_p_item_lbl.text = "아이템: 파워 배트 (남은 강타 %d회)" % _player.held_item_durability
			_p_item_lbl.visible = true
		elif _player.held_item_type == FieldItem.ItemType.BOMB:
			_p_item_lbl.text = "아이템: 투척 폭탄 (C/X 투척)"
			_p_item_lbl.visible = true
		else:
			_p_item_lbl.visible = false

	if is_instance_valid(_enemy):
		_e_title_lbl.text = _enemy.fighter_name
		_e_hp_bar.max_value = _enemy.max_hp
		_e_hp_bar.value = _enemy.hp
		_e_hp_val_lbl.text = "%d / %d" % [int(ceil(_enemy.hp)), int(_enemy.max_hp)]
		_e_stocks_lbl.text = _format_stocks(_enemy.stocks)

func _format_stocks(count: int) -> String:
	var parts: Array[String] = []
	for i in 3:
		parts.append("●" if i < count else "○")
	return " ".join(parts)

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-Left Player Panel
	var left_panel := _make_card_panel()
	left_panel.position = Vector2(20, 18)
	left_panel.custom_minimum_size = Vector2(360, 0)
	root.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_panel.add_child(lv)

	var p_top_row := HBoxContainer.new()
	lv.add_child(p_top_row)

	_p_title_lbl = Label.new()
	_p_title_lbl.text = "격투가 (F1) | 화염 건틀릿 [1]"
	_p_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_title_lbl.add_theme_font_size_override("font_size", 16)
	_p_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	p_top_row.add_child(_p_title_lbl)

	_p_stocks_lbl = Label.new()
	_p_stocks_lbl.text = "● ● ●"
	_p_stocks_lbl.add_theme_font_size_override("font_size", 18)
	_p_stocks_lbl.add_theme_color_override("font_color", Color(0.35, 0.78, 1.0))
	p_top_row.add_child(_p_stocks_lbl)

	var hp_row := _make_bar_row("HP", Color(0.22, 0.82, 0.36))
	_p_hp_bar = hp_row["bar"]
	_p_hp_val_lbl = hp_row["val"]
	lv.add_child(hp_row["container"])

	var mp_row := _make_bar_row("MP", Color(0.22, 0.56, 0.98))
	_p_mp_bar = mp_row["bar"]
	_p_mp_val_lbl = mp_row["val"]
	lv.add_child(mp_row["container"])

	_p_item_lbl = Label.new()
	_p_item_lbl.visible = false
	_p_item_lbl.add_theme_font_size_override("font_size", 13)
	_p_item_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	lv.add_child(_p_item_lbl)

	# Top-Right Enemy Panel
	var right_panel := _make_card_panel()
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.offset_left = -340
	right_panel.offset_top = 18
	right_panel.offset_right = -20
	right_panel.custom_minimum_size = Vector2(320, 0)
	root.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right_panel.add_child(rv)

	var e_top_row := HBoxContainer.new()
	rv.add_child(e_top_row)

	_e_stocks_lbl = Label.new()
	_e_stocks_lbl.text = "● ● ●"
	_e_stocks_lbl.add_theme_font_size_override("font_size", 18)
	_e_stocks_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.36))
	e_top_row.add_child(_e_stocks_lbl)

	_e_title_lbl = Label.new()
	_e_title_lbl.text = "AI 파이터"
	_e_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_e_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_e_title_lbl.add_theme_font_size_override("font_size", 16)
	_e_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.90))
	e_top_row.add_child(_e_title_lbl)

	var e_hp_row := _make_bar_row("HP", Color(0.92, 0.25, 0.25))
	_e_hp_bar = e_hp_row["bar"]
	_e_hp_val_lbl = e_hp_row["val"]
	rv.add_child(e_hp_row["container"])

	# Center KO / RING OUT / WIN / LOSE Banner
	var center_box := CenterContainer.new()
	center_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center_box)

	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.05, 0.06, 0.10, 0.82)
	b_style.border_color = Color(1.0, 1.0, 1.0, 0.25)
	b_style.set_border_width_all(2)
	b_style.set_corner_radius_all(12)
	b_style.set_content_margin_all(24)
	_banner_panel.add_theme_stylebox_override("panel", b_style)
	center_box.add_child(_banner_panel)

	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", 8)
	_banner_panel.add_child(bv)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 54)
	bv.add_child(_banner_lbl)

	_sub_banner_lbl = Label.new()
	_sub_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_banner_lbl.visible = false
	_sub_banner_lbl.add_theme_font_size_override("font_size", 20)
	_sub_banner_lbl.add_theme_color_override("font_color", Color(0.9, 0.92, 0.98))
	bv.add_child(_sub_banner_lbl)

	# Left-Mid Arcade Combo Counter
	_combo_box = VBoxContainer.new()
	_combo_box.position = Vector2(28, 170)
	_combo_box.visible = false
	root.add_child(_combo_box)

	_combo_count_lbl = Label.new()
	_combo_count_lbl.text = "2 HIT!"
	_combo_count_lbl.add_theme_font_size_override("font_size", 40)
	_combo_count_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.18))
	_combo_count_lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02))
	_combo_count_lbl.add_theme_constant_override("outline_size", 8)
	_combo_box.add_child(_combo_count_lbl)

	_combo_move_lbl = Label.new()
	_combo_move_lbl.text = ""
	_combo_move_lbl.add_theme_font_size_override("font_size", 16)
	_combo_move_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	_combo_box.add_child(_combo_move_lbl)

	# Bottom Controls Guide
	var help_lbl := Label.new()
	help_lbl.anchor_top = 1.0
	help_lbl.anchor_bottom = 1.0
	help_lbl.anchor_left = 0.0
	help_lbl.anchor_right = 1.0
	help_lbl.offset_top = -34
	help_lbl.offset_bottom = -8
	help_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_lbl.text = "이동/대시: 방향키(×2) | 점프/낙법: V(Space) | 약: C | 강(꾹=브레이크): X | 가드: 서서 X+C(막고 C/X 반격) | 필살기: Z / 대시·공중 X+C | 잡기: F | 태그: F1~3"
	help_lbl.add_theme_font_size_override("font_size", 13)
	help_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.88))
	root.add_child(help_lbl)

func _make_card_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.78)
	style.border_color = Color(0.45, 0.55, 0.75, 0.4)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_bar_row(tag: String, fill_color: Color) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.custom_minimum_size = Vector2(26, 0)
	tag_lbl.add_theme_font_size_override("font_size", 13)
	hbox.add_child(tag_lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.16, 0.22, 0.95)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	hbox.add_child(bar)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(68, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 13)
	hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "val": val_lbl}
