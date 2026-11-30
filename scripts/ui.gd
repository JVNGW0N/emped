class_name GameHUD
extends CanvasLayer

# EMPED Neo-Arcade UI (GetAmped x Lost Saga inspired, Godot 4.7 responsive layout)

const COL_BG_DARK := Color(0.052, 0.068, 0.125, 0.90)
const COL_BG_MODAL := Color(0.060, 0.078, 0.145, 0.96)
const COL_BG_CARD := Color(0.092, 0.118, 0.200, 0.92)
const COL_BORDER := Color(0.32, 0.46, 0.72, 0.50)
const COL_CYAN := Color(0.20, 0.84, 1.0)
const COL_GOLD := Color(1.0, 0.80, 0.18)
const COL_CRIMSON := Color(1.0, 0.28, 0.34)
const COL_GREEN := Color(0.22, 0.88, 0.48)
const COL_PURPLE := Color(0.68, 0.38, 1.0)
const COL_TEXT := Color(0.95, 0.97, 1.0)
const COL_SUBTEXT := Color(0.72, 0.80, 0.94)

var _main: MainGame
var _player: FighterBase
var _fighters: Array[FighterBase] = []
var _root: Control
var _ui_theme: Theme

# Player HUD (Top-Left Arcade Frame)
var _p_badge_panel: PanelContainer
var _p_badge_lbl: Label
var _p_name_lbl: Label
var _p_acc_chip: Label
var _p_stocks_lbl: Label
var _p_hp_bar: ProgressBar
var _p_hp_trail: ProgressBar
var _p_hp_val_lbl: Label
var _p_mp_bar: ProgressBar
var _p_mp_fill: StyleBoxFlat
var _p_mp_val_lbl: Label
var _p_gd_bar: ProgressBar
var _p_gd_fill: StyleBoxFlat
var _p_gd_val_lbl: Label
var _p_item_chip: PanelContainer
var _p_item_lbl: Label

# Top-Center Mode Pill, HQ Dock, & Boss HP Bar
var _mode_pill_lbl: Label
var _hq_bar: HBoxContainer
var _dummy_btn: Button
var _match_menu_btn: Button
var _boss_panel: PanelContainer
var _boss_name_lbl: Label
var _boss_hp_bar: ProgressBar
var _boss_hp_trail: ProgressBar
var _boss_hp_lbl: Label
var _boss_fighter: FighterBase = null

# Top-Right Dynamic Opponents / Allies Stack
var _others_container: VBoxContainer
var _other_cards: Dictionary = {} # FighterBase -> {title, hp_bar, hp_trail, hp_lbl, gd_bar, gd_fill, stocks_lbl}

# Bottom Quick Loadout Dock (Clickable Style F1~F4 + Accessory 1~6!)
var _quick_style_btns: Dictionary = {}
var _quick_acc_btns: Dictionary = {}

# Center Event / Result Banner
var _banner_panel: PanelContainer
var _banner_lbl: Label
var _sub_banner_lbl: Label
var _result_btn_row: HBoxContainer
var _banner_timer: float = 0.0
var _match_ended: bool = false

# Arcade Combo Counter (Right-Mid)
var _combo_box: VBoxContainer
var _combo_rank_lbl: Label
var _combo_count_lbl: Label
var _combo_move_lbl: Label
var _combo_pop_scale: float = 1.0

# 2-Column Waiting Room Modal
var _room_overlay: ColorRect
var _room_card: PanelContainer
var _room_summary_lbl: Label
var _room_mode_btns: Dictionary = {}
var _room_stage_btns: Dictionary = {}
var _room_stock_btns: Dictionary = {}
var _room_item_btn: Button
var _net_url_edit: LineEdit
var _net_name_edit: LineEdit
var _net_code_edit: LineEdit
var _net_code_box: PanelContainer
var _net_code_display: Label
var _net_copy_btn: Button
var _net_status_lbl: Label
var _net_slot_labels: Array[Label] = []
var _net_start_btn: Button

# 2-Column My Room Modal
var _myroom_overlay: ColorRect
var _myroom_card: PanelContainer
var _myroom_preview_lbl: Label
var _myroom_desc_lbl: Label
var _myroom_stat_bars: Dictionary = {}
var _myroom_stat_vals: Dictionary = {}
var _myroom_style_btns: Dictionary = {}
var _myroom_acc_btns: Dictionary = {}

func _ready() -> void:
	_ui_theme = _build_theme()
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
	if NetManager.get_web_query_param("room") != "" and _room_overlay and not _room_overlay.visible:
		call_deferred("toggle_waiting_room")

func bind_fighters(player: FighterBase, enemy: FighterBase) -> void:
	bind_fighters_list(player, [player, enemy])

func bind_fighters_list(player: FighterBase, all_fighters: Array) -> void:
	_player = player
	_fighters.clear()
	_boss_fighter = null
	for f in all_fighters:
		if is_instance_valid(f) and f is FighterBase:
			_fighters.append(f)
			if not f.stats_changed.is_connected(_refresh_hud):
				f.stats_changed.connect(_refresh_hud)
			if f != _player and f.fighter_name.begins_with("[BOSS]"):
				_boss_fighter = f

	if is_instance_valid(_player) and not _player.combo_updated.is_connected(_on_player_combo_updated):
		_player.combo_updated.connect(_on_player_combo_updated)

	if _p_hp_trail and is_instance_valid(_player):
		_p_hp_trail.max_value = _player.max_hp
		_p_hp_trail.value = _player.hp

	if _boss_panel:
		_boss_panel.visible = is_instance_valid(_boss_fighter)
		if is_instance_valid(_boss_fighter):
			_boss_name_lbl.text = "👑 %s" % _boss_fighter.fighter_name
			_boss_hp_trail.max_value = _boss_fighter.max_hp
			_boss_hp_trail.value = _boss_fighter.hp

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
	if _mode_pill_lbl:
		match _main.current_mode:
			MainGame.GameMode.HQ_TRAINING:
				_mode_pill_lbl.text = "본부 · 3D 연습장  |  MP 무한  |  %s" % ArenaBuilder.get_stage_name(_main.selected_stage)
			MainGame.GameMode.DUEL_1V1:
				_mode_pill_lbl.text = "1:1 듀얼  |  %s  |  %d스톡" % [ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.FFA_4P:
				_mode_pill_lbl.text = "4인 개인 난투  |  %s  |  %d스톡" % [ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.TEAM_2V2:
				_mode_pill_lbl.text = "2:2 팀전  |  %s  |  %d스톡" % [ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.CHALLENGE:
				_mode_pill_lbl.text = "챌린지 WAVE %d/%d  |  점수 %d  |  %s" % [_main.challenge_wave, MainGame.MAX_CHALLENGE_WAVES, _main.challenge_score, ArenaBuilder.get_stage_name(_main.selected_stage)]
	_update_dummy_btn_label()
	_refresh_room_overlay()
	_refresh_myroom_overlay()

func toggle_waiting_room() -> void:
	if _myroom_overlay.visible:
		_myroom_overlay.visible = false
	var opening := not _room_overlay.visible
	_room_overlay.visible = opening
	if _main:
		_main.set_menu_open(opening)
	if opening:
		_refresh_room_overlay()
		_pop_modal(_room_card)

func toggle_myroom() -> void:
	if _room_overlay.visible:
		_room_overlay.visible = false
	var opening := not _myroom_overlay.visible
	_myroom_overlay.visible = opening
	if _main:
		_main.set_menu_open(opening)
	if opening:
		_refresh_myroom_overlay()
		_pop_modal(_myroom_card)

func close_all_modals() -> void:
	_room_overlay.visible = false
	_myroom_overlay.visible = false
	if _main:
		_main.set_menu_open(false)

func _pop_modal(card: Control) -> void:
	if card == null or DisplayServer.get_name() == "headless":
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.93, 0.93)
	card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.14)

func _on_player_combo_updated(count: int, move_label: String) -> void:
	if _combo_box == null:
		return
	if count >= 2:
		_combo_box.visible = true
		_combo_count_lbl.text = "%d HIT!" % count
		_combo_move_lbl.text = move_label
		if count >= 8:
			_combo_rank_lbl.text = "UNSTOPPABLE!!"
			_combo_count_lbl.add_theme_color_override("font_color", COL_CRIMSON)
			_combo_rank_lbl.add_theme_color_override("font_color", COL_GOLD)
		elif count >= 5:
			_combo_rank_lbl.text = "AMAZING!"
			_combo_count_lbl.add_theme_color_override("font_color", COL_GOLD)
			_combo_rank_lbl.add_theme_color_override("font_color", COL_CYAN)
		else:
			_combo_rank_lbl.text = "COMBO"
			_combo_count_lbl.add_theme_color_override("font_color", COL_CYAN)
			_combo_rank_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
		_combo_pop_scale = 1.38
	else:
		_combo_box.visible = false

func _process(delta: float) -> void:
	if not _match_ended and _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	# Smooth fighting-game delayed damage trail bars!
	var trail_spd := delta * 46.0
	if _p_hp_trail and _p_hp_bar:
		if _p_hp_trail.value > _p_hp_bar.value:
			_p_hp_trail.value = move_toward(_p_hp_trail.value, _p_hp_bar.value, trail_spd)
		else:
			_p_hp_trail.value = _p_hp_bar.value

	if _boss_hp_trail and _boss_hp_bar and _boss_panel and _boss_panel.visible:
		if _boss_hp_trail.value > _boss_hp_bar.value:
			_boss_hp_trail.value = move_toward(_boss_hp_trail.value, _boss_hp_bar.value, trail_spd * 1.4)
		else:
			_boss_hp_trail.value = _boss_hp_bar.value

	for f in _other_cards.keys():
		if not is_instance_valid(f):
			continue
		var refs: Dictionary = _other_cards[f]
		var tr: ProgressBar = refs["hp_trail"]
		var hb: ProgressBar = refs["hp_bar"]
		if tr.value > hb.value:
			tr.value = move_toward(tr.value, hb.value, trail_spd)
		else:
			tr.value = hb.value

	if _combo_box != null and _combo_box.visible and _combo_pop_scale > 1.0:
		_combo_pop_scale = lerpf(_combo_pop_scale, 1.0, clampf(delta * 15.0, 0.0, 1.0))
		_combo_box.scale = Vector2.ONE * _combo_pop_scale

func show_event_banner(text: String, duration: float = 1.5, color: Color = COL_GOLD) -> void:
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
	_banner_lbl.add_theme_color_override("font_color", COL_GREEN if player_won else COL_CRIMSON)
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
		if f == _boss_fighter:
			continue # Boss gets dedicated giant Top-Center Boss Bar!
		var is_ally := (is_instance_valid(_player) and _player.is_allied_with(f))
		var accent := COL_CYAN if is_ally else COL_CRIMSON

		var card := _make_hud_panel(accent, true)
		card.custom_minimum_size = Vector2(278, 0)
		_others_container.add_child(card)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)

		var stock_lbl := Label.new()
		stock_lbl.add_theme_font_size_override("font_size", 13)
		stock_lbl.add_theme_color_override("font_color", accent)
		top.add_child(stock_lbl)

		var title_lbl := Label.new()
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.add_theme_color_override("font_color", COL_TEXT)
		top.add_child(title_lbl)

		var hp_row := _make_arcade_hp_row(accent, 14)
		v.add_child(hp_row["container"])

		var gd_row := _make_slim_bar_row("GD", COL_CYAN, 7)
		v.add_child(gd_row["container"])

		_other_cards[f] = {
			"title": title_lbl,
			"hp_bar": hp_row["bar"],
			"hp_trail": hp_row["trail"],
			"hp_lbl": hp_row["val"],
			"gd_bar": gd_row["bar"],
			"gd_fill": gd_row["fill"],
			"stocks_lbl": stock_lbl,
		}

func _refresh_hud() -> void:
	if is_instance_valid(_player):
		var acc_name: String = _player.accessory_cfg.get("name", "")
		var acc_col: Color = _player.accessory_cfg.get("color", COL_GOLD)
		var style_name: String = _player.style_cfg.get("name", "")
		var style_col: Color = _player.style_cfg.get("color", COL_CYAN)
		_p_name_lbl.text = "%s · %s" % [_player.fighter_name, style_name]
		_p_acc_chip.text = "★ %s" % acc_name
		_p_acc_chip.add_theme_color_override("font_color", acc_col.lightened(0.28))

		if _p_badge_panel:
			var bs := StyleBoxFlat.new()
			bs.bg_color = style_col
			bs.border_color = style_col.lightened(0.45)
			bs.set_border_width_all(2)
			bs.set_corner_radius_all(8)
			_p_badge_panel.add_theme_stylebox_override("panel", bs)
		if _p_badge_lbl:
			_p_badge_lbl.text = style_name.substr(0, 1)

		_p_hp_bar.max_value = _player.max_hp
		_p_hp_bar.value = _player.hp
		_p_hp_trail.max_value = _player.max_hp
		_p_hp_val_lbl.text = "%d / %d" % [int(ceil(_player.hp)), int(_player.max_hp)]

		_p_mp_bar.max_value = _player.max_mp
		_p_mp_bar.value = _player.mp
		var sp_ready := _player.mp >= float(_player.accessory_cfg.get("mp_cost", 25.0))
		_p_mp_val_lbl.text = "%d%s" % [int(floor(_player.mp)), " ★" if sp_ready else ""]
		if _p_mp_fill:
			_p_mp_fill.bg_color = Color(0.20, 0.72, 1.0) if sp_ready else Color(0.22, 0.42, 0.75)

		var p_gd_ratio := clampf(_player.guard_hp / maxf(_player.max_guard_hp, 1.0), 0.0, 1.0)
		_p_gd_bar.max_value = _player.max_guard_hp
		_p_gd_bar.value = _player.guard_hp
		_p_gd_val_lbl.text = "%d%%" % int(round(p_gd_ratio * 100.0))
		_p_gd_fill.bg_color = _guard_color(p_gd_ratio)

		var is_hq := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING)
		_p_stocks_lbl.text = "∞" if is_hq else _format_stocks(_player.stocks, _main.match_stocks if _main else 3)

		if _player.held_item_type == FieldItem.ItemType.POWER_BAT:
			_p_item_lbl.text = "장착 아이템: 파워 배트 (%d회)" % _player.held_item_durability
			_p_item_chip.visible = true
		elif _player.held_item_type == FieldItem.ItemType.BOMB:
			_p_item_lbl.text = "장착 아이템: 폭탄 (C/X 투척)"
			_p_item_chip.visible = true
		else:
			_p_item_chip.visible = false

		# Highlight active quick-dock buttons
		for s_id in _quick_style_btns.keys():
			_style_dock_btn(_quick_style_btns[s_id], s_id == _player.style_id, COL_CYAN)
		for a_id in _quick_acc_btns.keys():
			var acfg := CharacterStyleData.get_accessory_config(a_id)
			_style_dock_btn(_quick_acc_btns[a_id], a_id == _player.accessory_id, acfg.get("color", COL_GOLD))

	if is_instance_valid(_boss_fighter) and _boss_panel and _boss_panel.visible:
		_boss_hp_bar.max_value = _boss_fighter.max_hp
		_boss_hp_bar.value = _boss_fighter.hp
		_boss_hp_trail.max_value = _boss_fighter.max_hp
		_boss_hp_lbl.text = "%d / %d" % [int(ceil(_boss_fighter.hp)), int(_boss_fighter.max_hp)]

	var max_s := _main.match_stocks if _main else 3
	var hq_flag := (_main != null and _main.current_mode == MainGame.GameMode.HQ_TRAINING)
	for f in _other_cards.keys():
		if not is_instance_valid(f):
			continue
		var refs: Dictionary = _other_cards[f]
		refs["title"].text = f.fighter_name
		refs["hp_bar"].max_value = f.max_hp
		refs["hp_bar"].value = f.hp
		refs["hp_trail"].max_value = f.max_hp
		refs["hp_lbl"].text = "%d/%d" % [int(ceil(f.hp)), int(f.max_hp)]
		var f_gd_ratio := clampf(f.guard_hp / maxf(f.max_guard_hp, 1.0), 0.0, 1.0)
		refs["gd_bar"].max_value = f.max_guard_hp
		refs["gd_bar"].value = f.guard_hp
		refs["gd_fill"].bg_color = _guard_color(f_gd_ratio)
		refs["stocks_lbl"].text = "∞" if hq_flag else _format_stocks(f.stocks, max_s)

func _guard_color(ratio: float) -> Color:
	if ratio >= 0.70:
		return COL_CYAN
	elif ratio >= 0.30:
		return COL_GOLD
	return COL_CRIMSON

func _format_stocks(count: int, total: int = 3) -> String:
	var cap := maxi(1, mini(total, 5))
	var parts: Array[String] = []
	for i in cap:
		parts.append("◆" if i < count else "◇")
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
			_dummy_btn.text = "더미: 반격"

func _build_theme() -> Theme:
	var t := Theme.new()
	var le_norm := StyleBoxFlat.new()
	le_norm.bg_color = Color(0.04, 0.055, 0.10, 0.95)
	le_norm.border_color = Color(0.32, 0.48, 0.78, 0.65)
	le_norm.set_border_width_all(1)
	le_norm.set_corner_radius_all(6)
	le_norm.set_content_margin_all(7)
	var le_foc := le_norm.duplicate()
	le_foc.border_color = COL_CYAN
	le_foc.set_border_width_all(2)
	t.set_stylebox("normal", "LineEdit", le_norm)
	t.set_stylebox("focus", "LineEdit", le_foc)
	t.set_color("font_color", "LineEdit", COL_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.50, 0.58, 0.72))
	return t

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HUDRoot"
	_root.theme = _ui_theme
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 1) Top-Left Player Arcade Frame
	var left_panel := _make_hud_panel(COL_CYAN, false)
	left_panel.anchor_left = 0.0
	left_panel.anchor_top = 0.0
	left_panel.offset_left = 18
	left_panel.offset_top = 14
	left_panel.custom_minimum_size = Vector2(362, 0)
	_root.add_child(left_panel)

	var l_hbox := HBoxContainer.new()
	l_hbox.add_theme_constant_override("separation", 10)
	left_panel.add_child(l_hbox)

	# Class Emblem Portrait Box
	_p_badge_panel = PanelContainer.new()
	_p_badge_panel.custom_minimum_size = Vector2(48, 48)
	_p_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l_hbox.add_child(_p_badge_panel)
	_p_badge_lbl = Label.new()
	_p_badge_lbl.text = "격"
	_p_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p_badge_lbl.add_theme_font_size_override("font_size", 22)
	_p_badge_lbl.add_theme_color_override("font_color", Color.WHITE)
	_p_badge_panel.add_child(_p_badge_lbl)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 4)
	l_hbox.add_child(lv)

	var p_head := HBoxContainer.new()
	lv.add_child(p_head)
	_p_name_lbl = Label.new()
	_p_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_name_lbl.add_theme_font_size_override("font_size", 15)
	_p_name_lbl.add_theme_color_override("font_color", COL_TEXT)
	p_head.add_child(_p_name_lbl)

	_p_stocks_lbl = Label.new()
	_p_stocks_lbl.add_theme_font_size_override("font_size", 15)
	_p_stocks_lbl.add_theme_color_override("font_color", COL_CYAN)
	p_head.add_child(_p_stocks_lbl)

	_p_acc_chip = Label.new()
	_p_acc_chip.add_theme_font_size_override("font_size", 12)
	_p_acc_chip.add_theme_color_override("font_color", COL_GOLD)
	lv.add_child(_p_acc_chip)

	var hp_row := _make_arcade_hp_row(COL_GREEN, 16)
	_p_hp_bar = hp_row["bar"]
	_p_hp_trail = hp_row["trail"]
	_p_hp_val_lbl = hp_row["val"]
	lv.add_child(hp_row["container"])

	var mp_row := _make_slim_bar_row("MP", Color(0.20, 0.72, 1.0), 11, true)
	_p_mp_bar = mp_row["bar"]
	_p_mp_fill = mp_row["fill"]
	_p_mp_val_lbl = mp_row["val"]
	lv.add_child(mp_row["container"])

	var gd_row := _make_slim_bar_row("GD", COL_CYAN, 8, true)
	_p_gd_bar = gd_row["bar"]
	_p_gd_fill = gd_row["fill"]
	_p_gd_val_lbl = gd_row["val"]
	lv.add_child(gd_row["container"])

	_p_item_chip = PanelContainer.new()
	_p_item_chip.visible = false
	var ic_st := StyleBoxFlat.new()
	ic_st.bg_color = Color(0.95, 0.65, 0.12, 0.22)
	ic_st.border_color = COL_GOLD
	ic_st.set_border_width_all(1)
	ic_st.set_corner_radius_all(5)
	ic_st.set_content_margin_all(4)
	_p_item_chip.add_theme_stylebox_override("panel", ic_st)
	lv.add_child(_p_item_chip)
	_p_item_lbl = Label.new()
	_p_item_lbl.add_theme_font_size_override("font_size", 12)
	_p_item_lbl.add_theme_color_override("font_color", COL_GOLD)
	_p_item_chip.add_child(_p_item_lbl)

	# 2) Top-Center Stack: Mode Pill + HQ Dock / Match Button + Boss Bar
	var top_center := VBoxContainer.new()
	top_center.anchor_left = 0.5
	top_center.anchor_right = 0.5
	top_center.offset_left = -255
	top_center.offset_right = 255
	top_center.offset_top = 10
	top_center.add_theme_constant_override("separation", 6)
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_center)

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_st := StyleBoxFlat.new()
	p_st.bg_color = Color(0.05, 0.07, 0.13, 0.84)
	p_st.border_color = Color(0.28, 0.68, 0.96, 0.55)
	p_st.set_border_width_all(1)
	p_st.set_corner_radius_all(14)
	p_st.content_margin_left = 14
	p_st.content_margin_right = 14
	p_st.content_margin_top = 4
	p_st.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", p_st)
	top_center.add_child(pill)

	_mode_pill_lbl = Label.new()
	_mode_pill_lbl.text = "본부 · 3D 연습장"
	_mode_pill_lbl.add_theme_font_size_override("font_size", 12)
	_mode_pill_lbl.add_theme_color_override("font_color", Color(0.80, 0.92, 1.0))
	pill.add_child(_mode_pill_lbl)

	_hq_bar = HBoxContainer.new()
	_hq_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_hq_bar.add_theme_constant_override("separation", 6)
	top_center.add_child(_hq_bar)

	var btn_room := _make_pill_btn("대전 대기실", Color(0.16, 0.50, 0.94))
	btn_room.pressed.connect(toggle_waiting_room)
	_hq_bar.add_child(btn_room)

	var btn_myroom := _make_pill_btn("마이룸·장비", Color(0.52, 0.28, 0.88))
	btn_myroom.pressed.connect(toggle_myroom)
	_hq_bar.add_child(btn_myroom)

	_dummy_btn = _make_pill_btn("더미: 대기", Color(0.24, 0.32, 0.44))
	_dummy_btn.pressed.connect(func() -> void:
		if _main:
			_main.cycle_dummy_mode()
			_update_dummy_btn_label()
	)
	_hq_bar.add_child(_dummy_btn)

	var btn_quick := _make_pill_btn("1:1 대전", Color(0.88, 0.34, 0.18))
	btn_quick.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.DUEL_1V1)
	)
	_hq_bar.add_child(btn_quick)

	var btn_chal := _make_pill_btn("챌린지 보스", Color(0.86, 0.56, 0.10))
	btn_chal.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.CHALLENGE)
	)
	_hq_bar.add_child(btn_chal)

	_match_menu_btn = _make_pill_btn("대기실 / 메뉴 (Esc)", Color(0.20, 0.27, 0.38))
	_match_menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_match_menu_btn.visible = false
	_match_menu_btn.pressed.connect(toggle_waiting_room)
	top_center.add_child(_match_menu_btn)

	# Dedicated Giant BOSS HP Bar (auto-shown during Challenge Wave 3!)
	_boss_panel = _make_hud_panel(COL_GOLD, false)
	_boss_panel.visible = false
	_boss_panel.custom_minimum_size = Vector2(440, 0)
	top_center.add_child(_boss_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(bv)
	var b_top := HBoxContainer.new()
	bv.add_child(b_top)
	_boss_name_lbl = Label.new()
	_boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_lbl.add_theme_font_size_override("font_size", 15)
	_boss_name_lbl.add_theme_color_override("font_color", COL_GOLD)
	b_top.add_child(_boss_name_lbl)
	_boss_hp_lbl = Label.new()
	_boss_hp_lbl.add_theme_font_size_override("font_size", 13)
	_boss_hp_lbl.add_theme_color_override("font_color", COL_TEXT)
	b_top.add_child(_boss_hp_lbl)
	var b_hp := _make_arcade_hp_row(COL_CRIMSON, 18, false)
	_boss_hp_bar = b_hp["bar"]
	_boss_hp_trail = b_hp["trail"]
	bv.add_child(b_hp["container"])

	# 3) Top-Right Dynamic Opponents / Allies Stack
	_others_container = VBoxContainer.new()
	_others_container.anchor_left = 1.0
	_others_container.anchor_right = 1.0
	_others_container.offset_left = -296
	_others_container.offset_top = 14
	_others_container.offset_right = -18
	_others_container.add_theme_constant_override("separation", 8)
	_others_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_others_container)

	# 4) Center Event & Result Banner
	var center_box := CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center_box)

	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.04, 0.055, 0.10, 0.92)
	b_style.border_color = COL_GOLD
	b_style.set_border_width_all(2)
	b_style.set_corner_radius_all(14)
	b_style.set_content_margin_all(26)
	b_style.shadow_size = 18
	b_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_banner_panel.add_theme_stylebox_override("panel", b_style)
	center_box.add_child(_banner_panel)

	var banner_vbox := VBoxContainer.new()
	banner_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_vbox.add_theme_constant_override("separation", 10)
	_banner_panel.add_child(banner_vbox)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 46)
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08))
	_banner_lbl.add_theme_constant_override("outline_size", 6)
	banner_vbox.add_child(_banner_lbl)

	_sub_banner_lbl = Label.new()
	_sub_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_banner_lbl.add_theme_font_size_override("font_size", 15)
	_sub_banner_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	_sub_banner_lbl.visible = false
	banner_vbox.add_child(_sub_banner_lbl)

	_result_btn_row = HBoxContainer.new()
	_result_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_result_btn_row.add_theme_constant_override("separation", 10)
	_result_btn_row.visible = false
	banner_vbox.add_child(_result_btn_row)

	var rematch_btn := _make_pill_btn("다시 하기 (R)", Color(0.18, 0.58, 0.96))
	rematch_btn.pressed.connect(func() -> void:
		if _main:
			_main.start_mode(_main.current_mode)
	)
	_result_btn_row.add_child(rematch_btn)

	var room_btn := _make_pill_btn("대전 대기실", Color(0.56, 0.30, 0.88))
	room_btn.pressed.connect(toggle_waiting_room)
	_result_btn_row.add_child(room_btn)

	var hq_btn := _make_pill_btn("본부 연습장", Color(0.24, 0.65, 0.42))
	hq_btn.pressed.connect(func() -> void:
		if _main:
			_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	_result_btn_row.add_child(hq_btn)

	# 5) Right-Mid Arcade Combo Counter
	_combo_box = VBoxContainer.new()
	_combo_box.anchor_left = 1.0
	_combo_box.anchor_right = 1.0
	_combo_box.anchor_top = 0.42
	_combo_box.anchor_bottom = 0.42
	_combo_box.offset_left = -240
	_combo_box.offset_right = -24
	_combo_box.offset_top = -50
	_combo_box.offset_bottom = 50
	_combo_box.visible = false
	_combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_combo_box)

	_combo_rank_lbl = Label.new()
	_combo_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_rank_lbl.add_theme_font_size_override("font_size", 14)
	_combo_box.add_child(_combo_rank_lbl)

	_combo_count_lbl = Label.new()
	_combo_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_count_lbl.add_theme_font_size_override("font_size", 46)
	_combo_count_lbl.add_theme_color_override("font_color", COL_GOLD)
	_combo_count_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.04))
	_combo_count_lbl.add_theme_constant_override("outline_size", 9)
	_combo_box.add_child(_combo_count_lbl)

	_combo_move_lbl = Label.new()
	_combo_move_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_move_lbl.add_theme_font_size_override("font_size", 14)
	_combo_move_lbl.add_theme_color_override("font_color", COL_TEXT)
	_combo_box.add_child(_combo_move_lbl)

	# 6) Bottom Quick-Loadout Dock + Compact Keycap Guide
	var bottom_wrap := VBoxContainer.new()
	bottom_wrap.anchor_left = 0.0
	bottom_wrap.anchor_right = 1.0
	bottom_wrap.anchor_top = 1.0
	bottom_wrap.anchor_bottom = 1.0
	bottom_wrap.offset_top = -68
	bottom_wrap.offset_bottom = -8
	bottom_wrap.add_theme_constant_override("separation", 5)
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bottom_wrap)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 3)
	dock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_wrap.add_child(dock_row)

	for s_id in [CharacterStyleData.StyleId.BRAWLER, CharacterStyleData.StyleId.SPY, CharacterStyleData.StyleId.ESPER, CharacterStyleData.StyleId.WIND_SAMURAI]:
		var cfg := CharacterStyleData.get_style_config(s_id)
		var b := _make_dock_btn("%s%s" % [cfg["hotkey"], cfg["name"]])
		b.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.try_tag_style(s_id)
		)
		dock_row.add_child(b)
		_quick_style_btns[s_id] = b

	var sep := VSeparator.new()
	dock_row.add_child(sep)

	var dock_acc_defs := [
		[CharacterStyleData.AccessoryId.FLAME_GAUNTLET, "1화염"],
		[CharacterStyleData.AccessoryId.CYBER_BLADE, "2사이버"],
		[CharacterStyleData.AccessoryId.GRAVITY_HAMMER, "3중력"],
		[CharacterStyleData.AccessoryId.LIGHTNING_CLAW, "4뇌전"],
		[CharacterStyleData.AccessoryId.WIND_KATANA, "5삼도류"],
		[CharacterStyleData.AccessoryId.RUBBER_FIST, "6고무"],
		[CharacterStyleData.AccessoryId.RASENGAN_SCROLL, "7나선환"],
		[CharacterStyleData.AccessoryId.ADMIRAL_MAGMA, "8마그마"],
		[CharacterStyleData.AccessoryId.ADMIRAL_ICE, "9얼음"],
		[CharacterStyleData.AccessoryId.ADMIRAL_LIGHT, "0빛"],
	]
	for ad in dock_acc_defs:
		var a_id: CharacterStyleData.AccessoryId = ad[0]
		var b := _make_dock_btn(ad[1])
		b.pressed.connect(func() -> void:
			if is_instance_valid(_player) and _player.can_swap_loadout():
				_player.equip_accessory(a_id)
		)
		dock_row.add_child(b)
		_quick_acc_btns[a_id] = b

	var key_bar := PanelContainer.new()
	key_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	key_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kb_st := StyleBoxFlat.new()
	kb_st.bg_color = Color(0.04, 0.055, 0.10, 0.78)
	kb_st.set_corner_radius_all(8)
	kb_st.content_margin_left = 12
	kb_st.content_margin_right = 12
	kb_st.content_margin_top = 3
	kb_st.content_margin_bottom = 3
	key_bar.add_theme_stylebox_override("panel", kb_st)
	bottom_wrap.add_child(key_bar)

	var help_lbl := Label.new()
	help_lbl.text = "[방향×2] 대시  •  [V] 점프/낙법  •  [C] 약  •  [X(꾹)] 강/브레이크  •  [X+C] 가드  •  [Z] 정지 록온 (+C/+X/+XC)  •  [F] 잡기  •  [1~0] 장비"
	help_lbl.add_theme_font_size_override("font_size", 11)
	help_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	key_bar.add_child(help_lbl)

	_build_waiting_room_modal(_root)
	_build_myroom_modal(_root)

func _build_waiting_room_modal(parent: Control) -> void:
	_room_overlay = ColorRect.new()
	_room_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room_overlay.color = Color(0.02, 0.03, 0.07, 0.76)
	_room_overlay.visible = false
	parent.add_child(_room_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room_overlay.add_child(cc)

	_room_card = _make_modal_panel(COL_CYAN)
	_room_card.custom_minimum_size = Vector2(840, 0)
	cc.add_child(_room_card)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	_room_card.add_child(root_v)

	# Modal Header
	var hdr_row := HBoxContainer.new()
	root_v.add_child(hdr_row)
	var hdr := Label.new()
	hdr.text = "EMPED 대전 대기실  |  WAITING ROOM"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", COL_GOLD)
	hdr_row.add_child(hdr)

	var x_btn := _make_pill_btn("✕ 닫기", Color(0.30, 0.34, 0.44))
	x_btn.pressed.connect(close_all_modals)
	hdr_row.add_child(x_btn)

	# 2-Column Body
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	root_v.add_child(cols)

	# LEFT COLUMN: Game Mode, Stage, Rules
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.05
	left_col.add_theme_constant_override("separation", 10)
	cols.add_child(left_col)

	left_col.add_child(_make_section_label("1. 게임 모드"))
	var mode_grid := GridContainer.new()
	mode_grid.columns = 3
	mode_grid.add_theme_constant_override("h_separation", 6)
	mode_grid.add_theme_constant_override("v_separation", 6)
	left_col.add_child(mode_grid)
	var mode_defs := [
		[MainGame.GameMode.DUEL_1V1, "1:1 듀얼"],
		[MainGame.GameMode.FFA_4P, "4인 난투"],
		[MainGame.GameMode.TEAM_2V2, "2:2 팀전"],
		[MainGame.GameMode.CHALLENGE, "챌린지 (보스)"],
		[MainGame.GameMode.HQ_TRAINING, "본부 연습장"],
	]
	for md in mode_defs:
		var m_id: MainGame.GameMode = md[0]
		var btn := _make_card_btn(md[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.current_mode = m_id
				_refresh_room_overlay()
		)
		mode_grid.add_child(btn)
		_room_mode_btns[m_id] = btn

	left_col.add_child(_make_section_label("2. 스테이지 (2.4배 광활 맵)"))
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 8)
	left_col.add_child(st_row)
	for st_id in [ArenaBuilder.StageId.SKY_ARENA, ArenaBuilder.StageId.ROOFTOP_RING]:
		var btn := _make_card_btn(ArenaBuilder.get_stage_name(st_id))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.selected_stage = st_id
				_refresh_room_overlay()
		)
		st_row.add_child(btn)
		_room_stage_btns[st_id] = btn

	left_col.add_child(_make_section_label("3. 규칙 (스톡 · 필드 아이템)"))
	var rule_row := HBoxContainer.new()
	rule_row.add_theme_constant_override("separation", 6)
	left_col.add_child(rule_row)
	for s_val in [1, 3, 5]:
		var btn := _make_card_btn("%d스톡" % s_val)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.match_stocks = s_val
				_refresh_room_overlay()
		)
		rule_row.add_child(btn)
		_room_stock_btns[s_val] = btn
	_room_item_btn = _make_card_btn("아이템: ON")
	_room_item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_item_btn.pressed.connect(func() -> void:
		if _main:
			_main.items_enabled = not _main.items_enabled
			_refresh_room_overlay()
	)
	rule_row.add_child(_room_item_btn)

	var sum_panel := _make_sub_panel()
	left_col.add_child(sum_panel)
	_room_summary_lbl = Label.new()
	_room_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_room_summary_lbl.add_theme_font_size_override("font_size", 12)
	_room_summary_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	sum_panel.add_child(_room_summary_lbl)

	# RIGHT COLUMN: Online Zero-VPN Room-Code Panel
	var net_panel := _make_sub_panel(COL_CYAN)
	net_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	net_panel.size_flags_stretch_ratio = 0.95
	cols.add_child(net_panel)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 8)
	net_panel.add_child(nv)

	nv.add_child(_make_section_label("4. 온라인 멀티 (4자리 방코드 · 무VPN)"))

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	nv.add_child(name_row)
	_net_name_edit = LineEdit.new()
	_net_name_edit.text = "플레이어"
	_net_name_edit.placeholder_text = "닉네임"
	_net_name_edit.custom_minimum_size = Vector2(100, 32)
	name_row.add_child(_net_name_edit)

	var pub_btn := _make_pill_btn("온라인", Color(0.18, 0.46, 0.78))
	pub_btn.pressed.connect(func() -> void: _net_url_edit.text = NetManager.PUBLIC_RELAY_URL)
	name_row.add_child(pub_btn)

	var loc_btn := _make_pill_btn("로컬", Color(0.30, 0.34, 0.44))
	loc_btn.pressed.connect(func() -> void: _net_url_edit.text = NetManager.LOCAL_RELAY_URL)
	name_row.add_child(loc_btn)

	_net_url_edit = LineEdit.new()
	var q_relay := NetManager.get_web_query_param("relay")
	_net_url_edit.text = q_relay if q_relay != "" else NetManager.DEFAULT_RELAY_URL
	_net_url_edit.placeholder_text = "wss://emped-relay.onrender.com"
	nv.add_child(_net_url_edit)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	nv.add_child(act_row)

	var host_btn := _make_pill_btn("방 만들기", Color(0.18, 0.56, 0.94))
	host_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.create_room(_net_url_edit.text, _net_name_edit.text)
	)
	act_row.add_child(host_btn)

	_net_code_edit = LineEdit.new()
	_net_code_edit.placeholder_text = "코드 4자리"
	_net_code_edit.max_length = 6
	_net_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var q_room := NetManager.get_web_query_param("room").to_upper()
	if q_room != "":
		_net_code_edit.text = q_room
	act_row.add_child(_net_code_edit)

	var join_btn := _make_pill_btn("참가", Color(0.22, 0.70, 0.42))
	join_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.join_room(_net_url_edit.text, _net_code_edit.text, _net_name_edit.text)
	)
	act_row.add_child(join_btn)

	var disc_btn := _make_pill_btn("끊기", Color(0.58, 0.24, 0.26))
	disc_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.disconnect_room()
	)
	act_row.add_child(disc_btn)

	# Big Neon Room Code Display Box + Copy Invite Button
	_net_code_box = PanelContainer.new()
	_net_code_box.visible = false
	var cb_st := StyleBoxFlat.new()
	cb_st.bg_color = Color(0.16, 0.12, 0.04, 0.85)
	cb_st.border_color = COL_GOLD
	cb_st.set_border_width_all(2)
	cb_st.set_corner_radius_all(8)
	cb_st.set_content_margin_all(8)
	_net_code_box.add_theme_stylebox_override("panel", cb_st)
	nv.add_child(_net_code_box)

	var cb_h := HBoxContainer.new()
	cb_h.add_theme_constant_override("separation", 8)
	_net_code_box.add_child(cb_h)
	_net_code_display = Label.new()
	_net_code_display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_code_display.add_theme_font_size_override("font_size", 20)
	_net_code_display.add_theme_color_override("font_color", COL_GOLD)
	cb_h.add_child(_net_code_display)

	_net_copy_btn = _make_pill_btn("초대 복사", Color(0.85, 0.56, 0.12))
	_net_copy_btn.pressed.connect(func() -> void:
		if _main and _main.net and _main.net.room_code != "":
			var share_url := NetManager.build_share_url(_main.net.room_code, _net_url_edit.text)
			DisplayServer.clipboard_set(share_url)
			_net_status_lbl.text = "초대 링크 복사 완료! 친구에게 붙여넣기 하세요."
	)
	cb_h.add_child(_net_copy_btn)

	# 4-Player Visual Slot Cards
	var slot_grid := GridContainer.new()
	slot_grid.columns = 2
	slot_grid.add_theme_constant_override("h_separation", 6)
	slot_grid.add_theme_constant_override("v_separation", 6)
	nv.add_child(slot_grid)
	_net_slot_labels.clear()
	for idx in 4:
		var sp := _make_sub_panel()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sl := Label.new()
		sl.text = "%dP  대기 슬롯" % (idx + 1)
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", COL_SUBTEXT)
		sp.add_child(sl)
		slot_grid.add_child(sp)
		_net_slot_labels.append(sl)

	_net_status_lbl = Label.new()
	_net_status_lbl.text = "오프라인 (솔로 / AI 대전)"
	_net_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_net_status_lbl.add_theme_font_size_override("font_size", 12)
	_net_status_lbl.add_theme_color_override("font_color", COL_CYAN)
	nv.add_child(_net_status_lbl)

	# Bottom CTA Bar
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	root_v.add_child(bot_row)

	_net_start_btn = _make_pill_btn("게임 시작!  (READY → START)", Color(0.92, 0.36, 0.14))
	_net_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_start_btn.custom_minimum_size = Vector2(0, 44)
	_net_start_btn.add_theme_font_size_override("font_size", 16)
	_net_start_btn.pressed.connect(func() -> void:
		if _main:
			if _main.net and _main.net.is_online() and not _main.net.is_host():
				return
			var target_m := _main.current_mode
			close_all_modals()
			_main.start_mode(target_m)
	)
	bot_row.add_child(_net_start_btn)

	var myroom_shortcut := _make_pill_btn("마이룸 · 장비", Color(0.54, 0.28, 0.88))
	myroom_shortcut.custom_minimum_size = Vector2(140, 44)
	myroom_shortcut.pressed.connect(toggle_myroom)
	bot_row.add_child(myroom_shortcut)

func _refresh_room_overlay() -> void:
	if _main == null or _room_overlay == null:
		return
	for m_id in _room_mode_btns.keys():
		_set_card_btn_active(_room_mode_btns[m_id], m_id == _main.current_mode, COL_CYAN)
	for st_id in _room_stage_btns.keys():
		_set_card_btn_active(_room_stage_btns[st_id], st_id == _main.selected_stage, COL_GOLD)
	for s_val in _room_stock_btns.keys():
		_set_card_btn_active(_room_stock_btns[s_val], s_val == _main.match_stocks, COL_GREEN)
	_room_item_btn.text = "아이템: ON" if _main.items_enabled else "아이템: OFF"
	_set_card_btn_active(_room_item_btn, _main.items_enabled, COL_GREEN)

	var roster := ""
	match _main.current_mode:
		MainGame.GameMode.DUEL_1V1:
			roster = "1:1 진검승부 — 기본 캐릭터 & 액세서리 실력 대결!"
		MainGame.GameMode.FFA_4P:
			roster = "4인 개인 난투 — 최후의 1인이 남을 때까지 난전!"
		MainGame.GameMode.TEAM_2V2:
			roster = "2:2 팀전 — BLUE vs RED (아군 오사 OFF)!"
		MainGame.GameMode.CHALLENGE:
			roster = "3-WAVE 챌린지 — 수련생 → 닌자×해적단 → FINAL BOSS [질풍의 대검호]!"
		MainGame.GameMode.HQ_TRAINING:
			roster = "3D 본부 연습장 — 무한 MP & 더미로 콤보·조준·가드반격 연습!"
	_room_summary_lbl.text = "%s\n스테이지: %s  |  %d스톡  |  아이템 %s" % [roster, ArenaBuilder.get_stage_name(_main.selected_stage), _main.match_stocks, "ON" if _main.items_enabled else "OFF"]

	if _main.net and _main.net.is_online():
		_net_code_box.visible = true
		_net_code_display.text = "방 코드: %s" % _main.net.room_code
		for idx in 4:
			if idx < _main.net.peers.size():
				var p: Dictionary = _main.net.peers[idx]
				var tag := "★ 방장" if bool(p.get("is_host", false)) else "● 참가"
				_net_slot_labels[idx].text = "%dP  %s  %s" % [idx + 1, tag, str(p.get("name", ""))]
				_net_slot_labels[idx].add_theme_color_override("font_color", COL_GOLD if bool(p.get("is_host", false)) else COL_GREEN)
			else:
				_net_slot_labels[idx].text = "%dP  (빈 슬롯 / AI 자동 채움)" % (idx + 1)
				_net_slot_labels[idx].add_theme_color_override("font_color", COL_SUBTEXT)
		if _main.net.is_host():
			_net_start_btn.disabled = false
			_net_start_btn.text = "멀티 게임 시작! (%d명 접속 중)" % _main.net.peers.size()
		else:
			_net_start_btn.disabled = true
			_net_start_btn.text = "방장이 게임을 시작할 때까지 대기 중..."
	else:
		if _net_code_box:
			_net_code_box.visible = false
		for idx in 4:
			_net_slot_labels[idx].text = "1P  ★ 나 (로컬)" if idx == 0 else "%dP  AI 파이터" % (idx + 1)
			_net_slot_labels[idx].add_theme_color_override("font_color", COL_CYAN if idx == 0 else COL_SUBTEXT)
		if _net_start_btn:
			_net_start_btn.disabled = false
			_net_start_btn.text = "게임 시작!  (READY → START)"

func _build_myroom_modal(parent: Control) -> void:
	_myroom_overlay = ColorRect.new()
	_myroom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_myroom_overlay.color = Color(0.02, 0.03, 0.07, 0.76)
	_myroom_overlay.visible = false
	parent.add_child(_myroom_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_myroom_overlay.add_child(cc)

	_myroom_card = _make_modal_panel(COL_PURPLE)
	_myroom_card.custom_minimum_size = Vector2(840, 0)
	cc.add_child(_myroom_card)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	_myroom_card.add_child(root_v)

	var hdr_row := HBoxContainer.new()
	root_v.add_child(hdr_row)
	var hdr := Label.new()
	hdr.text = "마이룸 · 기본 캐릭터 & 액세서리  |  MY ROOM"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", Color(0.88, 0.70, 1.0))
	hdr_row.add_child(hdr)

	var x_btn := _make_pill_btn("✕ 닫기", Color(0.30, 0.34, 0.44))
	x_btn.pressed.connect(close_all_modals)
	hdr_row.add_child(x_btn)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	root_v.add_child(cols)

	# LEFT COLUMN: Base Classes + Anime/Champion Accessories
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.15
	left_col.add_theme_constant_override("separation", 10)
	cols.add_child(left_col)

	left_col.add_child(_make_section_label("기본 캐릭터 (F1~F4)"))
	var st_grid := GridContainer.new()
	st_grid.columns = 2
	st_grid.add_theme_constant_override("h_separation", 8)
	st_grid.add_theme_constant_override("v_separation", 8)
	left_col.add_child(st_grid)
	for s_id in [CharacterStyleData.StyleId.BRAWLER, CharacterStyleData.StyleId.SPY, CharacterStyleData.StyleId.ESPER, CharacterStyleData.StyleId.WIND_SAMURAI]:
		var cfg := CharacterStyleData.get_style_config(s_id)
		var btn := _make_card_btn("%s (%s)" % [cfg["name"], cfg["hotkey"]])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.apply_style(s_id, false)
				_refresh_myroom_overlay()
		)
		st_grid.add_child(btn)
		_myroom_style_btns[s_id] = btn

	left_col.add_child(_make_section_label("액세서리 — 원피스 3대장 · 나루토 · 사이버 (1~0)"))
	var acc_grid := GridContainer.new()
	acc_grid.columns = 2
	acc_grid.add_theme_constant_override("h_separation", 6)
	acc_grid.add_theme_constant_override("v_separation", 6)
	left_col.add_child(acc_grid)
	for a_id in [
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET,
		CharacterStyleData.AccessoryId.CYBER_BLADE,
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER,
		CharacterStyleData.AccessoryId.LIGHTNING_CLAW,
		CharacterStyleData.AccessoryId.WIND_KATANA,
		CharacterStyleData.AccessoryId.RUBBER_FIST,
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL,
		CharacterStyleData.AccessoryId.ADMIRAL_MAGMA,
		CharacterStyleData.AccessoryId.ADMIRAL_ICE,
		CharacterStyleData.AccessoryId.ADMIRAL_LIGHT,
	]:
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		var btn := _make_card_btn("[%s] %s" % [acfg["hotkey"], acfg["name"]])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.equip_accessory(a_id)
				_refresh_myroom_overlay()
		)
		acc_grid.add_child(btn)
		_myroom_acc_btns[a_id] = btn

	# RIGHT COLUMN: Stat Profile + Move Spec
	var right_panel := _make_sub_panel(COL_PURPLE)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.85
	cols.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_panel.add_child(rv)

	_myroom_preview_lbl = Label.new()
	_myroom_preview_lbl.add_theme_font_size_override("font_size", 17)
	_myroom_preview_lbl.add_theme_color_override("font_color", COL_GOLD)
	rv.add_child(_myroom_preview_lbl)

	rv.add_child(_make_section_label("5대 전투 능력치 (STR·TEC·SPD·JMP·DEF)"))
	var stat_defs := [
		["str", "STR 힘", Color(0.96, 0.34, 0.28)],
		["tec", "TEC 기술", Color(0.28, 0.80, 1.0)],
		["spd", "SPD 속도", Color(0.26, 0.90, 0.50)],
		["jmp", "JMP 점프", Color(1.0, 0.80, 0.22)],
		["def", "DEF 방어", Color(0.72, 0.48, 1.0)],
	]
	for sd in stat_defs:
		var key: String = sd[0]
		var row := _make_slim_bar_row(sd[1], sd[2], 14, true, 76)
		var bar: ProgressBar = row["bar"]
		bar.max_value = 10
		rv.add_child(row["container"])
		_myroom_stat_bars[key] = bar
		_myroom_stat_vals[key] = row["val"]

	var desc_box := _make_sub_panel()
	rv.add_child(desc_box)
	_myroom_desc_lbl = Label.new()
	_myroom_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_myroom_desc_lbl.add_theme_font_size_override("font_size", 12)
	_myroom_desc_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	desc_box.add_child(_myroom_desc_lbl)

	var done_btn := _make_pill_btn("장착 완료 · 바로 연습하기", Color(0.56, 0.30, 0.88))
	done_btn.custom_minimum_size = Vector2(0, 42)
	done_btn.pressed.connect(close_all_modals)
	root_v.add_child(done_btn)

func _refresh_myroom_overlay() -> void:
	if not is_instance_valid(_player) or _myroom_overlay == null:
		return
	for s_id in _myroom_style_btns.keys():
		var cfg := CharacterStyleData.get_style_config(s_id)
		_set_card_btn_active(_myroom_style_btns[s_id], s_id == _player.style_id, cfg.get("color", COL_CYAN))
	for a_id in _myroom_acc_btns.keys():
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		_set_card_btn_active(_myroom_acc_btns[a_id], a_id == _player.accessory_id, acfg.get("color", COL_GOLD))

	_myroom_preview_lbl.text = "%s  +  %s" % [_player.style_cfg.get("name", ""), _player.accessory_cfg.get("name", "")]
	var eff := _player.get_effective_stats()
	for key in _myroom_stat_bars.keys():
		var v: int = int(eff[key])
		_myroom_stat_bars[key].value = v
		_myroom_stat_vals[key].text = "%d / 10" % v

	var s_desc: String = _player.style_cfg.get("desc", "")
	var a_desc: String = _player.accessory_cfg.get("desc", "")
	_myroom_desc_lbl.text = "• 클래스: %s\n• 액세서리: %s\n• 정지 조준: Z 꾹(이동 정지 + 방향키 회전) + C / X / XC!" % [s_desc, a_desc]

# --- Neo-Arcade UI Builders ---

func _make_hud_panel(accent: Color, right_accent: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = COL_BG_DARK
	s.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	s.border_width_left = 1 if right_accent else 4
	s.border_width_right = 4 if right_accent else 1
	s.border_width_top = 1
	s.border_width_bottom = 1
	s.set_corner_radius_all(10)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	s.shadow_size = 10
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_modal_panel(accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COL_BG_MODAL
	s.border_color = Color(accent.r, accent.g, accent.b, 0.75)
	s.set_border_width_all(2)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(20)
	s.shadow_size = 24
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_sub_panel(accent: Color = COL_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COL_BG_CARD
	s.border_color = Color(accent.r, accent.g, accent.b, 0.45)
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", COL_CYAN)
	return l

func _make_pill_btn(label_txt: String, bg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = bg_col.lightened(0.35)
	st.border_width_top = 1
	st.border_width_bottom = 2
	st.set_corner_radius_all(8)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	var hov := st.duplicate()
	hov.bg_color = bg_col.lightened(0.14)
	var prs := st.duplicate()
	prs.bg_color = bg_col.darkened(0.15)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	return btn

func _make_card_btn(label_txt: String) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", COL_TEXT)
	_set_card_btn_active(btn, false, COL_CYAN)
	return btn

func _set_card_btn_active(btn: Button, active: bool, accent: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.34, accent.g * 0.34, accent.b * 0.34, 0.95) if active else Color(0.11, 0.14, 0.22, 0.92)
	st.border_color = accent if active else Color(0.28, 0.36, 0.52, 0.45)
	st.border_width_left = 4 if active else 2
	st.border_width_right = 1
	st.border_width_top = 1
	st.border_width_bottom = 2
	st.set_corner_radius_all(8)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	var hov := st.duplicate()
	hov.bg_color = st.bg_color.lightened(0.12)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)

func _make_dock_btn(label_txt: String) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_color_override("font_color", COL_TEXT)
	_style_dock_btn(btn, false, COL_CYAN)
	return btn

func _style_dock_btn(btn: Button, active: bool, accent: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.40, accent.g * 0.40, accent.b * 0.40, 0.94) if active else Color(0.06, 0.08, 0.14, 0.82)
	st.border_color = accent if active else Color(0.32, 0.42, 0.60, 0.38)
	st.set_border_width_all(2 if active else 1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	var hov := st.duplicate()
	hov.bg_color = st.bg_color.lightened(0.16)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)

func _make_arcade_hp_row(fill_col: Color, bar_h: int = 16, show_val: bool = true) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.custom_minimum_size = Vector2(0, bar_h)
	hbox.add_child(stack)

	# Trailing delayed damage bar (orange-gold glow behind main HP bar!)
	var trail := ProgressBar.new()
	trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.09, 0.11, 0.17, 0.96)
	bg.border_color = Color(0.28, 0.36, 0.52, 0.55)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(4)
	var tr_fg := StyleBoxFlat.new()
	tr_fg.bg_color = Color(1.0, 0.72, 0.18, 0.92)
	tr_fg.set_corner_radius_all(4)
	trail.add_theme_stylebox_override("background", bg)
	trail.add_theme_stylebox_override("fill", tr_fg)
	stack.add_child(trail)

	# Foreground real HP bar (transparent background so trail shows through!)
	var bar := ProgressBar.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	var clear_bg := StyleBoxEmpty.new()
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", clear_bg)
	bar.add_theme_stylebox_override("fill", fg)
	stack.add_child(bar)

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(62, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 12)
		val_lbl.add_theme_color_override("font_color", COL_TEXT)
		hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "trail": trail, "val": val_lbl}

func _make_slim_bar_row(tag: String, fill_col: Color, bar_h: int = 10, show_val: bool = false, tag_w: int = 24) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.custom_minimum_size = Vector2(tag_w, 0)
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	hbox.add_child(tag_lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size = Vector2(0, bar_h)
	bar.show_percentage = false

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.09, 0.11, 0.17, 0.94)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	hbox.add_child(bar)

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(54, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 11)
		val_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
		hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "val": val_lbl, "fill": fg}
