class_name GameHUD
extends CanvasLayer

var _main: MainGame
var _player: FighterBase
var _fighters: Array[FighterBase] = []

# Player HUD
var _p_mode_lbl: Label
var _p_title_lbl: Label
var _p_hp_bar: ProgressBar
var _p_hp_val_lbl: Label
var _p_mp_bar: ProgressBar
var _p_mp_val_lbl: Label
var _p_gd_bar: ProgressBar
var _p_gd_val_lbl: Label
var _p_gd_fill: StyleBoxFlat
var _p_stocks_lbl: Label
var _p_item_lbl: Label

# Top-Right Dynamic Fighter List (supports 1~3 AI opponents/allies!)
var _others_container: VBoxContainer
var _other_cards: Dictionary = {} # FighterBase -> {title, hp_bar, hp_lbl, stocks_lbl}

# Top-Center HQ & Match Action Bar
var _hq_bar: HBoxContainer
var _dummy_btn: Button
var _match_menu_btn: Button

# Center Banner & Result Action Buttons
var _banner_panel: PanelContainer
var _banner_lbl: Label
var _sub_banner_lbl: Label
var _result_btn_row: HBoxContainer
var _banner_timer: float = 0.0
var _match_ended: bool = false

# Arcade Combo Counter
var _combo_box: VBoxContainer
var _combo_count_lbl: Label
var _combo_move_lbl: Label
var _combo_pop_scale: float = 1.0

# Waiting Room Overlay
var _room_overlay: ColorRect
var _room_summary_lbl: Label
var _room_mode_btns: Dictionary = {}
var _room_stage_btns: Dictionary = {}
var _room_stock_btns: Dictionary = {}
var _room_item_btn: Button

# Online Room-Code Controls (Zero-VPN WebSocket Relay)
var _net_url_edit: LineEdit
var _net_name_edit: LineEdit
var _net_code_edit: LineEdit
var _net_code_display: Label
var _net_copy_btn: Button
var _net_status_lbl: Label
var _net_start_btn: Button

# My Room Overlay (Style + Accessory + 5-Stat Bars + Move Guide)
var _myroom_overlay: ColorRect
var _myroom_desc_lbl: Label
var _myroom_stat_bars: Dictionary = {}
var _myroom_stat_vals: Dictionary = {}
var _myroom_style_btns: Dictionary = {}
var _myroom_acc_btns: Dictionary = {}

func _ready() -> void:
	_build_ui()

func bind_main(main_ref: MainGame) -> void:
	_main = main_ref
	if _main and _main.net:
		_main.net.status_changed.connect(func(msg: String) -> void:
			if _net_status_lbl:
				_net_status_lbl.text = msg
			_refresh_room_overlay()
		)
		_main.net.room_created.connect(func(_c: String, _p: Array) -> void: _refresh_room_overlay())
		_main.net.room_joined.connect(func(_c: String, _id: int, _p: Array) -> void: _refresh_room_overlay())
		_main.net.peers_updated.connect(func(_p: Array) -> void: _refresh_room_overlay())
		_main.net.room_closed.connect(func(_r: String) -> void: _refresh_room_overlay())
	# If opened via invite link (?room=XXXX), automatically open Waiting Room!
	if NetManager.get_web_query_param("room") != "" and _room_overlay and not _room_overlay.visible:
		call_deferred("toggle_waiting_room")

func bind_fighters(player: FighterBase, enemy: FighterBase) -> void:
	bind_fighters_list(player, [player, enemy])

func bind_fighters_list(player: FighterBase, all_fighters: Array) -> void:
	_player = player
	_fighters.clear()
	for f in all_fighters:
		if is_instance_valid(f) and f is FighterBase:
			_fighters.append(f)
			if not f.stats_changed.is_connected(_refresh_hud):
				f.stats_changed.connect(_refresh_hud)

	if is_instance_valid(_player) and not _player.combo_updated.is_connected(_on_player_combo_updated):
		_player.combo_updated.connect(_on_player_combo_updated)

	_rebuild_other_cards()
	_refresh_hud()

func refresh_mode_ui() -> void:
	if _main == null:
		return
	var is_hq := (_main.current_mode == MainGame.GameMode.HQ_TRAINING)
	if _hq_bar:
		_hq_bar.visible = is_hq
	if _match_menu_btn:
		_match_menu_btn.visible = not is_hq
	if _p_mode_lbl:
		match _main.current_mode:
			MainGame.GameMode.HQ_TRAINING:
				_p_mode_lbl.text = "[본부 · 3D 연습장]  MP 무한 · %s" % ArenaBuilder.get_stage_name(_main.selected_stage)
			MainGame.GameMode.DUEL_1V1:
				_p_mode_lbl.text = "[1:1 듀얼]  %s · %d스톡" % [ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.FFA_4P:
				_p_mode_lbl.text = "[4인 개인 난투]  %s · %d스톡" % [ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.TEAM_2V2:
				_p_mode_lbl.text = "[2:2 팀전]  %s · %d스톡" % [ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.CHALLENGE:
				_p_mode_lbl.text = "[챌린지 WAVE %d/%d]  점수 %d · %s" % [_main.challenge_wave, MainGame.MAX_CHALLENGE_WAVES, _main.challenge_score, ArenaBuilder.get_stage_name(_main.selected_stage)]
	_update_dummy_btn_label()
	_refresh_room_overlay()
	_refresh_myroom_overlay()

func toggle_waiting_room() -> void:
	if _myroom_overlay.visible:
		_myroom_overlay.visible = false
	_room_overlay.visible = not _room_overlay.visible
	if _main:
		_main.set_menu_open(_room_overlay.visible)
	if _room_overlay.visible:
		_refresh_room_overlay()

func toggle_myroom() -> void:
	if _room_overlay.visible:
		_room_overlay.visible = false
	_myroom_overlay.visible = not _myroom_overlay.visible
	if _main:
		_main.set_menu_open(_myroom_overlay.visible)
	if _myroom_overlay.visible:
		_refresh_myroom_overlay()

func close_all_modals() -> void:
	_room_overlay.visible = false
	_myroom_overlay.visible = false
	if _main:
		_main.set_menu_open(false)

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
	_result_btn_row.visible = false
	_banner_panel.visible = true
	_banner_timer = duration

func show_match_result(player_won: bool) -> void:
	show_match_result_custom("YOU WIN!" if player_won else "YOU LOSE!", player_won)

func show_match_result_custom(title: String, player_won: bool) -> void:
	_match_ended = true
	_banner_timer = 0.0
	_banner_lbl.text = title
	_banner_lbl.add_theme_color_override("font_color", Color(0.3, 0.95, 0.45) if player_won else Color(1.0, 0.3, 0.3))
	_sub_banner_lbl.text = "R 키로 즉시 재경기하거나 아래 버튼을 선택하세요"
	_sub_banner_lbl.visible = true
	_result_btn_row.visible = true
	_banner_panel.visible = true

func reset_banners() -> void:
	_match_ended = false
	_banner_timer = 0.0
	_banner_panel.visible = false
	_sub_banner_lbl.visible = false
	_result_btn_row.visible = false
	_refresh_hud()

func _rebuild_other_cards() -> void:
	if _others_container == null:
		return
	for c in _others_container.get_children():
		c.queue_free()
	_other_cards.clear()

	for f in _fighters:
		if f == _player or not is_instance_valid(f):
			continue
		var card := _make_card_panel()
		card.custom_minimum_size = Vector2(300, 0)
		_others_container.add_child(card)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)

		var is_ally := (is_instance_valid(_player) and _player.is_allied_with(f))
		var stock_lbl := Label.new()
		stock_lbl.add_theme_font_size_override("font_size", 15)
		stock_lbl.add_theme_color_override("font_color", Color(0.35, 0.78, 1.0) if is_ally else Color(1.0, 0.36, 0.36))
		top.add_child(stock_lbl)

		var title_lbl := Label.new()
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 15)
		title_lbl.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0) if is_ally else Color(1.0, 0.90, 0.90))
		top.add_child(title_lbl)

		var hp_row := _make_bar_row("HP", Color(0.28, 0.72, 1.0) if is_ally else Color(0.92, 0.25, 0.25))
		v.add_child(hp_row["container"])

		var gd_row := _make_bar_row("GD", Color(0.25, 0.78, 1.0), 26, 11)
		v.add_child(gd_row["container"])

		_other_cards[f] = {
			"title": title_lbl,
			"hp_bar": hp_row["bar"],
			"hp_lbl": hp_row["val"],
			"gd_bar": gd_row["bar"],
			"gd_lbl": gd_row["val"],
			"gd_fill": gd_row["fill"],
			"stocks_lbl": stock_lbl,
		}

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

		var p_gd_ratio := clampf(_player.guard_hp / maxf(_player.max_guard_hp, 1.0), 0.0, 1.0)
		_p_gd_bar.max_value = _player.max_guard_hp
		_p_gd_bar.value = _player.guard_hp
		_p_gd_val_lbl.text = "%d%%" % int(round(p_gd_ratio * 100.0))
		_p_gd_fill.bg_color = _guard_color(p_gd_ratio)

		var is_hq := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING)
		_p_stocks_lbl.text = "∞" if is_hq else _format_stocks(_player.stocks, _main.match_stocks if _main else 3)

		if _player.held_item_type == FieldItem.ItemType.POWER_BAT:
			_p_item_lbl.text = "아이템: 파워 배트 (남은 강타 %d회)" % _player.held_item_durability
			_p_item_lbl.visible = true
		elif _player.held_item_type == FieldItem.ItemType.BOMB:
			_p_item_lbl.text = "아이템: 투척 폭탄 (C/X 투척)"
			_p_item_lbl.visible = true
		else:
			_p_item_lbl.visible = false

	var max_s := _main.match_stocks if _main else 3
	var hq_flag := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING)
	for f in _other_cards.keys():
		if not is_instance_valid(f):
			continue
		var refs: Dictionary = _other_cards[f]
		refs["title"].text = f.fighter_name
		refs["hp_bar"].max_value = f.max_hp
		refs["hp_bar"].value = f.hp
		refs["hp_lbl"].text = "%d / %d" % [int(ceil(f.hp)), int(f.max_hp)]
		var f_gd_ratio := clampf(f.guard_hp / maxf(f.max_guard_hp, 1.0), 0.0, 1.0)
		refs["gd_bar"].max_value = f.max_guard_hp
		refs["gd_bar"].value = f.guard_hp
		refs["gd_lbl"].text = "%d%%" % int(round(f_gd_ratio * 100.0))
		refs["gd_fill"].bg_color = _guard_color(f_gd_ratio)
		refs["stocks_lbl"].text = "∞" if hq_flag else _format_stocks(f.stocks, max_s)

func _guard_color(ratio: float) -> Color:
	if ratio >= 0.70:
		return Color(0.25, 0.78, 1.0)
	elif ratio >= 0.30:
		return Color(1.0, 0.85, 0.15)
	return Color(1.0, 0.25, 0.20)

func _format_stocks(count: int, total: int = 3) -> String:
	var cap := maxi(1, mini(total, 5))
	var parts: Array[String] = []
	for i in cap:
		parts.append("●" if i < count else "○")
	return " ".join(parts)

func _update_dummy_btn_label() -> void:
	if _dummy_btn == null or _main == null:
		return
	match _main.dummy_mode:
		EnemyAIFighter.BrainMode.DUMMY_IDLE:
			_dummy_btn.text = "더미: 대기"
		EnemyAIFighter.BrainMode.DUMMY_GUARD:
			_dummy_btn.text = "더미: 가드"
		EnemyAIFighter.BrainMode.DUMMY_ATTACK:
			_dummy_btn.text = "더미: 반격연습"

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-Left Player Panel
	var left_panel := _make_card_panel()
	left_panel.position = Vector2(20, 16)
	left_panel.custom_minimum_size = Vector2(375, 0)
	root.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 5)
	left_panel.add_child(lv)

	_p_mode_lbl = Label.new()
	_p_mode_lbl.text = "[본부 · 3D 연습장]"
	_p_mode_lbl.add_theme_font_size_override("font_size", 12)
	_p_mode_lbl.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	lv.add_child(_p_mode_lbl)

	var p_top_row := HBoxContainer.new()
	lv.add_child(p_top_row)

	_p_title_lbl = Label.new()
	_p_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_title_lbl.add_theme_font_size_override("font_size", 16)
	_p_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	p_top_row.add_child(_p_title_lbl)

	_p_stocks_lbl = Label.new()
	_p_stocks_lbl.add_theme_font_size_override("font_size", 17)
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

	var gd_row := _make_bar_row("GD", Color(0.25, 0.78, 1.0), 26, 12)
	_p_gd_bar = gd_row["bar"]
	_p_gd_val_lbl = gd_row["val"]
	_p_gd_fill = gd_row["fill"]
	lv.add_child(gd_row["container"])

	_p_item_lbl = Label.new()
	_p_item_lbl.visible = false
	_p_item_lbl.add_theme_font_size_override("font_size", 13)
	_p_item_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	lv.add_child(_p_item_lbl)

	# Top-Center HQ Action Bar (Lost Saga-style live hub controls!)
	_hq_bar = HBoxContainer.new()
	_hq_bar.anchor_left = 0.5
	_hq_bar.anchor_right = 0.5
	_hq_bar.offset_left = -285
	_hq_bar.offset_right = 285
	_hq_bar.offset_top = 16
	_hq_bar.offset_bottom = 52
	_hq_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_hq_bar.add_theme_constant_override("separation", 8)
	root.add_child(_hq_bar)

	var btn_room := _make_action_btn("대전 대기실", Color(0.18, 0.52, 0.95))
	btn_room.pressed.connect(toggle_waiting_room)
	_hq_bar.add_child(btn_room)

	var btn_myroom := _make_action_btn("마이룸·장비", Color(0.56, 0.30, 0.88))
	btn_myroom.pressed.connect(toggle_myroom)
	_hq_bar.add_child(btn_myroom)

	_dummy_btn = _make_action_btn("더미: 대기", Color(0.28, 0.36, 0.48))
	_dummy_btn.pressed.connect(func() -> void:
		if _main:
			_main.cycle_dummy_mode()
			_update_dummy_btn_label()
	)
	_hq_bar.add_child(_dummy_btn)

	var btn_quick := _make_action_btn("바로 1:1", Color(0.90, 0.36, 0.16))
	btn_quick.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.DUEL_1V1)
	)
	_hq_bar.add_child(btn_quick)

	var btn_chal := _make_action_btn("챌린지(보스)", Color(0.86, 0.58, 0.10))
	btn_chal.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.CHALLENGE)
	)
	_hq_bar.add_child(btn_chal)

	# In-Match Menu Button (Top-Center when in a real match)
	_match_menu_btn = _make_action_btn("대기실 / 본부 (Esc)", Color(0.22, 0.28, 0.38))
	_match_menu_btn.anchor_left = 0.5
	_match_menu_btn.anchor_right = 0.5
	_match_menu_btn.offset_left = -85
	_match_menu_btn.offset_right = 85
	_match_menu_btn.offset_top = 16
	_match_menu_btn.offset_bottom = 48
	_match_menu_btn.visible = false
	_match_menu_btn.pressed.connect(toggle_waiting_room)
	root.add_child(_match_menu_btn)

	# Top-Right Dynamic Opponents / Allies Stack
	_others_container = VBoxContainer.new()
	_others_container.anchor_left = 1.0
	_others_container.anchor_right = 1.0
	_others_container.offset_left = -320
	_others_container.offset_top = 16
	_others_container.offset_right = -20
	_others_container.add_theme_constant_override("separation", 8)
	root.add_child(_others_container)

	# Center KO / RING OUT / WIN / LOSE Banner
	var center_box := CenterContainer.new()
	center_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center_box)

	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.05, 0.06, 0.10, 0.88)
	b_style.border_color = Color(1.0, 1.0, 1.0, 0.28)
	b_style.set_border_width_all(2)
	b_style.set_corner_radius_all(12)
	b_style.set_content_margin_all(24)
	_banner_panel.add_theme_stylebox_override("panel", b_style)
	center_box.add_child(_banner_panel)

	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", 10)
	_banner_panel.add_child(bv)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 50)
	bv.add_child(_banner_lbl)

	_sub_banner_lbl = Label.new()
	_sub_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_banner_lbl.visible = false
	_sub_banner_lbl.add_theme_font_size_override("font_size", 17)
	_sub_banner_lbl.add_theme_color_override("font_color", Color(0.9, 0.92, 0.98))
	bv.add_child(_sub_banner_lbl)

	_result_btn_row = HBoxContainer.new()
	_result_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_result_btn_row.add_theme_constant_override("separation", 10)
	_result_btn_row.visible = false
	bv.add_child(_result_btn_row)

	var rematch_btn := _make_action_btn("다시 싸우기", Color(0.22, 0.72, 0.35))
	rematch_btn.pressed.connect(func() -> void:
		if _main:
			_main.start_mode(_main.current_mode)
	)
	_result_btn_row.add_child(rematch_btn)

	var to_room_btn := _make_action_btn("대기실로", Color(0.18, 0.52, 0.95))
	to_room_btn.pressed.connect(func() -> void:
		reset_banners()
		toggle_waiting_room()
	)
	_result_btn_row.add_child(to_room_btn)

	var to_hq_btn := _make_action_btn("본부(연습장)로", Color(0.42, 0.46, 0.56))
	to_hq_btn.pressed.connect(func() -> void:
		if _main:
			_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	_result_btn_row.add_child(to_hq_btn)

	# Left-Mid Arcade Combo Counter
	_combo_box = VBoxContainer.new()
	_combo_box.position = Vector2(28, 180)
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
	_combo_move_lbl.add_theme_font_size_override("font_size", 16)
	_combo_move_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	_combo_box.add_child(_combo_move_lbl)

	# Bottom Controls Guide
	var help_lbl := Label.new()
	help_lbl.anchor_top = 1.0
	help_lbl.anchor_bottom = 1.0
	help_lbl.anchor_left = 0.0
	help_lbl.anchor_right = 1.0
	help_lbl.offset_top = -32
	help_lbl.offset_bottom = -8
	help_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_lbl.text = "방향키(×2대시) | V: 점프/낙법 | C: 약 | X(꾹=브레이크): 강 | X+C: 가드(대시·공중=필살기) | Z(조준점+C/+X/+XC): 특수/필살기 | F: 잡기 | 1~6: 장비 | F1~4: 태그"
	help_lbl.add_theme_font_size_override("font_size", 12)
	help_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.90))
	root.add_child(help_lbl)

	_build_waiting_room_modal(root)
	_build_myroom_modal(root)

func _build_waiting_room_modal(parent: Control) -> void:
	_room_overlay = ColorRect.new()
	_room_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_room_overlay.color = Color(0.03, 0.04, 0.08, 0.72)
	_room_overlay.visible = false
	parent.add_child(_room_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_room_overlay.add_child(cc)

	var panel := _make_card_panel()
	panel.custom_minimum_size = Vector2(620, 0)
	cc.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "EMPED 대전 대기실 (WAITING ROOM)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
	vb.add_child(hdr)

	# Mode row
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	vb.add_child(_make_section_label("1. 게임 모드 선택"))
	vb.add_child(mode_row)
	var mode_defs := [
		[MainGame.GameMode.DUEL_1V1, "1:1 듀얼"],
		[MainGame.GameMode.FFA_4P, "4인 난투"],
		[MainGame.GameMode.TEAM_2V2, "2:2 팀전"],
		[MainGame.GameMode.CHALLENGE, "챌린지(보스)"],
		[MainGame.GameMode.HQ_TRAINING, "본부 연습장"],
	]
	for md in mode_defs:
		var m_id: MainGame.GameMode = md[0]
		var btn := _make_action_btn(md[1], Color(0.24, 0.30, 0.42))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.current_mode = m_id
				_refresh_room_overlay()
		)
		mode_row.add_child(btn)
		_room_mode_btns[m_id] = btn

	# Stage row
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 8)
	vb.add_child(_make_section_label("2. 스테이지 선택"))
	vb.add_child(st_row)
	for st_id in [ArenaBuilder.StageId.SKY_ARENA, ArenaBuilder.StageId.ROOFTOP_RING]:
		var btn := _make_action_btn(ArenaBuilder.get_stage_name(st_id), Color(0.24, 0.30, 0.42))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.selected_stage = st_id
				_refresh_room_overlay()
		)
		st_row.add_child(btn)
		_room_stage_btns[st_id] = btn

	# Rules row (Stocks + Items)
	var rule_row := HBoxContainer.new()
	rule_row.add_theme_constant_override("separation", 8)
	vb.add_child(_make_section_label("3. 규칙 설정 (스톡 · 필드 아이템)"))
	vb.add_child(rule_row)
	for s_val in [1, 3, 5]:
		var btn := _make_action_btn("%d 스톡" % s_val, Color(0.24, 0.30, 0.42))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.match_stocks = s_val
				_refresh_room_overlay()
		)
		rule_row.add_child(btn)
		_room_stock_btns[s_val] = btn

	_room_item_btn = _make_action_btn("아이템: ON", Color(0.25, 0.56, 0.36))
	_room_item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_item_btn.pressed.connect(func() -> void:
		if _main:
			_main.items_enabled = not _main.items_enabled
			_refresh_room_overlay()
	)
	rule_row.add_child(_room_item_btn)

	_room_summary_lbl = Label.new()
	_room_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_room_summary_lbl.add_theme_font_size_override("font_size", 13)
	_room_summary_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 1.0))
	vb.add_child(_room_summary_lbl)

	# 4. Online Room-Code Panel (Zero-VPN WebSocket Relay!)
	vb.add_child(_make_section_label("4. 온라인 멀티 (방코드 · 무VPN)"))

	var net_cfg_row := HBoxContainer.new()
	net_cfg_row.add_theme_constant_override("separation", 6)
	vb.add_child(net_cfg_row)

	_net_name_edit = LineEdit.new()
	_net_name_edit.text = "플레이어"
	_net_name_edit.placeholder_text = "닉네임"
	_net_name_edit.custom_minimum_size = Vector2(115, 34)
	net_cfg_row.add_child(_net_name_edit)

	_net_url_edit = LineEdit.new()
	var q_relay := NetManager.get_web_query_param("relay")
	_net_url_edit.text = q_relay if q_relay != "" else NetManager.DEFAULT_RELAY_URL
	_net_url_edit.placeholder_text = "중계 서버 주소 (wss://emped-relay.onrender.com)"
	_net_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	net_cfg_row.add_child(_net_url_edit)

	var pub_btn := _make_action_btn("온라인", Color(0.20, 0.44, 0.72))
	pub_btn.pressed.connect(func() -> void:
		_net_url_edit.text = NetManager.PUBLIC_RELAY_URL
	)
	net_cfg_row.add_child(pub_btn)

	var loc_btn := _make_action_btn("로컬", Color(0.32, 0.36, 0.45))
	loc_btn.pressed.connect(func() -> void:
		_net_url_edit.text = NetManager.LOCAL_RELAY_URL
	)
	net_cfg_row.add_child(loc_btn)

	var net_act_row := HBoxContainer.new()
	net_act_row.add_theme_constant_override("separation", 6)
	vb.add_child(net_act_row)

	var host_btn := _make_action_btn("방 만들기 (코드 생성)", Color(0.18, 0.56, 0.92))
	host_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.create_room(_net_url_edit.text, _net_name_edit.text)
	)
	net_act_row.add_child(host_btn)

	_net_code_edit = LineEdit.new()
	_net_code_edit.placeholder_text = "4자리 코드"
	_net_code_edit.max_length = 6
	_net_code_edit.custom_minimum_size = Vector2(110, 34)
	var q_room := NetManager.get_web_query_param("room").to_upper()
	if q_room != "":
		_net_code_edit.text = q_room
	net_act_row.add_child(_net_code_edit)

	var join_btn := _make_action_btn("방코드 참가", Color(0.24, 0.70, 0.42))
	join_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.join_room(_net_url_edit.text, _net_code_edit.text, _net_name_edit.text)
	)
	net_act_row.add_child(join_btn)

	var disc_btn := _make_action_btn("끊기", Color(0.55, 0.25, 0.25))
	disc_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.disconnect_room()
	)
	net_act_row.add_child(disc_btn)

	var code_row := HBoxContainer.new()
	code_row.alignment = BoxContainer.ALIGNMENT_CENTER
	code_row.add_theme_constant_override("separation", 10)
	vb.add_child(code_row)

	_net_code_display = Label.new()
	_net_code_display.visible = false
	_net_code_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_code_display.add_theme_font_size_override("font_size", 20)
	_net_code_display.add_theme_color_override("font_color", Color(1.0, 0.88, 0.22))
	code_row.add_child(_net_code_display)

	_net_copy_btn = _make_action_btn("초대 링크 복사", Color(0.82, 0.56, 0.14))
	_net_copy_btn.visible = false
	_net_copy_btn.pressed.connect(func() -> void:
		if _main and _main.net and _main.net.room_code != "":
			var share_url := NetManager.build_share_url(_main.net.room_code, _net_url_edit.text)
			DisplayServer.clipboard_set(share_url)
			_net_status_lbl.text = "초대 링크 복사 완료! 친구에게 붙여넣기: %s" % share_url
	)
	code_row.add_child(_net_copy_btn)

	_net_status_lbl = Label.new()
	_net_status_lbl.text = "오프라인 (솔로/AI 모드)"
	_net_status_lbl.add_theme_font_size_override("font_size", 12)
	_net_status_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 0.98))
	vb.add_child(_net_status_lbl)

	# Bottom start / close buttons
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	vb.add_child(bot_row)

	_net_start_btn = _make_action_btn("게임 시작! (READY → START)", Color(0.92, 0.38, 0.14))
	_net_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_start_btn.custom_minimum_size = Vector2(0, 44)
	_net_start_btn.pressed.connect(func() -> void:
		if _main:
			if _main.net and _main.net.is_online() and not _main.net.is_host():
				return
			var target_m := _main.current_mode
			close_all_modals()
			_main.start_mode(target_m)
	)
	bot_row.add_child(_net_start_btn)

	var myroom_shortcut := _make_action_btn("마이룸·장비", Color(0.56, 0.30, 0.88))
	myroom_shortcut.custom_minimum_size = Vector2(120, 44)
	myroom_shortcut.pressed.connect(toggle_myroom)
	bot_row.add_child(myroom_shortcut)

	var close_btn := _make_action_btn("닫기", Color(0.32, 0.35, 0.42))
	close_btn.custom_minimum_size = Vector2(90, 44)
	close_btn.pressed.connect(close_all_modals)
	bot_row.add_child(close_btn)

func _refresh_room_overlay() -> void:
	if _main == null or _room_overlay == null:
		return
	for m_id in _room_mode_btns.keys():
		_set_btn_highlight(_room_mode_btns[m_id], m_id == _main.current_mode, Color(0.18, 0.56, 0.95))
	for st_id in _room_stage_btns.keys():
		_set_btn_highlight(_room_stage_btns[st_id], st_id == _main.selected_stage, Color(0.85, 0.46, 0.18))
	for s_val in _room_stock_btns.keys():
		_set_btn_highlight(_room_stock_btns[s_val], s_val == _main.match_stocks, Color(0.24, 0.72, 0.42))
	_room_item_btn.text = "아이템: ON" if _main.items_enabled else "아이템: OFF"
	_set_btn_highlight(_room_item_btn, _main.items_enabled, Color(0.24, 0.65, 0.40))

	var roster := ""
	match _main.current_mode:
		MainGame.GameMode.DUEL_1V1:
			roster = "참가자: [나] vs [AI 파이터] — 정통 1:1 진검승부!"
		MainGame.GameMode.FFA_4P:
			roster = "참가자: [나] vs [AI 격투가] vs [AI 스파이] vs [AI 에스퍼] — 4인 최후의 1인 난투!"
		MainGame.GameMode.TEAM_2V2:
			roster = "BLUE팀: [나 + AI 스파이]  vs  RED팀: [AI 파이터 + AI 해머] — 아군 오사 OFF!"
		MainGame.GameMode.CHALLENGE:
			roster = "챌린지 모드 (3 WAVE): 수련생 → 닌자×해적단 → FINAL BOSS [질풍의 대검호] 도전!"
		MainGame.GameMode.HQ_TRAINING:
			roster = "본부 연습장: 무한 MP + 자동 회복 샌드백으로 콤보·반격·액세서리 자유 연습!"
	_room_summary_lbl.text = "%s\n스테이지: %s | 스톡: %d | 아이템: %s" % [roster, ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks, "ON" if _main.items_enabled else "OFF"]

	if _main.net and _main.net.is_online():
		var p_names: Array[String] = []
		for p in _main.net.peers:
			var tag := "[방장]" if bool(p.get("is_host", false)) else "[참가]"
			p_names.append("%s %s" % [tag, str(p.get("name", ""))])
		_net_code_display.visible = true
		_net_code_display.text = "방 코드: %s   (%s)" % [_main.net.room_code, " / ".join(p_names)]
		if _net_copy_btn:
			_net_copy_btn.visible = true
		if _main.net.is_host():
			_net_start_btn.disabled = false
			_net_start_btn.text = "멀티 게임 시작! (%d명 접속 중)" % _main.net.peers.size()
		else:
			_net_start_btn.disabled = true
			_net_start_btn.text = "방장이 게임을 시작할 때까지 대기 중..."
	else:
		if _net_code_display:
			_net_code_display.visible = false
		if _net_copy_btn:
			_net_copy_btn.visible = false
		if _net_start_btn:
			_net_start_btn.disabled = false
			_net_start_btn.text = "게임 시작! (READY → START)"

func _build_myroom_modal(parent: Control) -> void:
	_myroom_overlay = ColorRect.new()
	_myroom_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_myroom_overlay.color = Color(0.03, 0.04, 0.08, 0.72)
	_myroom_overlay.visible = false
	parent.add_child(_myroom_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_myroom_overlay.add_child(cc)

	var panel := _make_card_panel()
	panel.custom_minimum_size = Vector2(640, 0)
	cc.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "마이룸 · 스타일 & 액세서리 (MY ROOM)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", Color(0.85, 0.65, 1.0))
	vb.add_child(hdr)

	vb.add_child(_make_section_label("기본 캐릭터 선택 (격투가 · 스파이 · 에스퍼 · 검사 — F1~F4)"))
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 6)
	vb.add_child(st_row)
	for s_id in [CharacterStyleData.StyleId.BRAWLER, CharacterStyleData.StyleId.SPY, CharacterStyleData.StyleId.ESPER, CharacterStyleData.StyleId.WIND_SAMURAI]:
		var cfg := CharacterStyleData.get_style_config(s_id)
		var btn := _make_action_btn("[%s]\n%s (%s)" % [cfg.get("category", ""), cfg["name"], cfg["hotkey"]], Color(0.24, 0.30, 0.42))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.apply_style(s_id, false)
				_refresh_myroom_overlay()
		)
		st_row.add_child(btn)
		_myroom_style_btns[s_id] = btn

	vb.add_child(_make_section_label("액세서리 — 클래식(1~2) · 닌자 비술(4) · 챔피언 무구(3,5) · 해적 패기(6)"))
	var acc_row := HBoxContainer.new()
	acc_row.add_theme_constant_override("separation", 5)
	vb.add_child(acc_row)
	for a_id in [CharacterStyleData.AccessoryId.FLAME_GAUNTLET, CharacterStyleData.AccessoryId.CYBER_BLADE, CharacterStyleData.AccessoryId.GRAVITY_HAMMER, CharacterStyleData.AccessoryId.LIGHTNING_CLAW, CharacterStyleData.AccessoryId.WIND_KATANA, CharacterStyleData.AccessoryId.RUBBER_FIST]:
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		var btn := _make_action_btn("[%s]\n%s [%s]" % [acfg.get("category", ""), acfg["name"], acfg["hotkey"]], Color(0.24, 0.30, 0.42))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.equip_accessory(a_id)
				_refresh_myroom_overlay()
		)
		acc_row.add_child(btn)
		_myroom_acc_btns[a_id] = btn

	vb.add_child(_make_section_label("종합 5대 능력치 (스타일 + 액세서리 보정)"))
	var stat_colors := {
		"str": ["STR (공격)", Color(0.95, 0.36, 0.25)],
		"tec": ["TEC (조준)", Color(0.32, 0.82, 0.95)],
		"spd": ["SPD (속도)", Color(0.32, 0.90, 0.48)],
		"jmp": ["JMP (점프)", Color(0.98, 0.82, 0.24)],
		"def": ["DEF (방어)", Color(0.68, 0.52, 0.98)],
	}
	for k in ["str", "tec", "spd", "jmp", "def"]:
		var row := _make_bar_row(stat_colors[k][0], stat_colors[k][1], 88)
		row["bar"].max_value = 10
		vb.add_child(row["container"])
		_myroom_stat_bars[k] = row["bar"]
		_myroom_stat_vals[k] = row["val"]

	_myroom_desc_lbl = Label.new()
	_myroom_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_myroom_desc_lbl.add_theme_font_size_override("font_size", 13)
	_myroom_desc_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
	vb.add_child(_myroom_desc_lbl)

	var close_btn := _make_action_btn("적용하고 본부로 돌아가기", Color(0.22, 0.72, 0.38))
	close_btn.custom_minimum_size = Vector2(0, 42)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)

func _refresh_myroom_overlay() -> void:
	if not is_instance_valid(_player) or _myroom_overlay == null:
		return
	for s_id in _myroom_style_btns.keys():
		_set_btn_highlight(_myroom_style_btns[s_id], s_id == _player.style_id, Color(0.20, 0.56, 0.96))
	for a_id in _myroom_acc_btns.keys():
		_set_btn_highlight(_myroom_acc_btns[a_id], a_id == _player.accessory_id, Color(0.75, 0.32, 0.95))

	var stats := _player.get_effective_stats()
	for k in ["str", "tec", "spd", "jmp", "def"]:
		var val: int = int(stats[k])
		_myroom_stat_bars[k].value = val
		_myroom_stat_vals[k].text = "%d / 10" % val

	var s_desc: String = _player.style_cfg.get("desc", "")
	var a_desc: String = _player.accessory_cfg.get("desc", "")
	_myroom_desc_lbl.text = "• 스타일: %s\n• 액세서리: %s\n• 조작 요약: Z(홀드) 조준 + C(약특수) / X(강특수) / XC(지상필) · 대시/공중 X+C(필살기) · X꾹(가드브레이크) · F(잡기)" % [s_desc, a_desc]

func _make_section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.70, 0.82, 1.0))
	return l

func _make_action_btn(label_txt: String, bg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color.WHITE)
	_apply_btn_color(btn, bg_col)
	return btn

func _set_btn_highlight(btn: Button, active: bool, active_col: Color) -> void:
	_apply_btn_color(btn, active_col if active else Color(0.20, 0.24, 0.32))

func _apply_btn_color(btn: Button, col: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(6)
	st.set_content_margin_all(8)
	var hover := st.duplicate()
	hover.bg_color = col.lightened(0.14)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", st)

func _make_card_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.84)
	style.border_color = Color(0.45, 0.55, 0.75, 0.45)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_bar_row(tag: String, fill_color: Color, tag_min_w: int = 26, bar_height: int = 18) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.custom_minimum_size = Vector2(tag_min_w, 0)
	tag_lbl.add_theme_font_size_override("font_size", 13)
	hbox.add_child(tag_lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, bar_height)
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

	return {"container": hbox, "bar": bar, "val": val_lbl, "fill": fg}
