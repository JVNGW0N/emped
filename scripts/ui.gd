class_name GameHUD
extends CanvasLayer

# EMPED Authentic GetAmped Full-Screen Lobby -> RED/BLUE Waiting Room -> 3D My Room
# + Naruto Storm Angled Shonen In-Match HUD (Godot 4.7 responsive Control layout)

const COL_BG_DARK := Color(0.055, 0.082, 0.155, 0.92)
const COL_BG_SCREEN := Color(0.082, 0.125, 0.215, 0.99)
const COL_BG_PANEL := Color(0.128, 0.184, 0.302, 0.98)
const COL_BG_CARD := Color(0.168, 0.236, 0.372, 0.98)
const COL_BORDER := Color(0.42, 0.62, 0.92, 0.72)
const COL_CYAN := Color(0.20, 0.86, 1.0)
const COL_BLUE := Color(0.20, 0.58, 0.98)
const COL_ORANGE := Color(0.98, 0.44, 0.12)
const COL_GOLD := Color(1.0, 0.82, 0.20)
const COL_CRIMSON := Color(1.0, 0.28, 0.36)
const COL_GREEN := Color(0.22, 0.88, 0.50)
const COL_PURPLE := Color(0.68, 0.38, 1.0)
const COL_TEXT := Color(0.98, 0.99, 1.0)
const COL_SUBTEXT := Color(0.80, 0.88, 0.98)

const UNIVERSE_ORDER: Array[String] = ["원피스", "나루토", "롤(LoL)", "오리지널"]

const PRESET_ROOMS: Array[Dictionary] = [
	{
		"no": "001",
		"title": "천공 콜로세움 1:1 초보환영",
		"mode": MainGame.GameMode.DUEL_1V1,
		"mode_tag": "1:1 듀얼",
		"stage": ArenaBuilder.StageId.SKY_ARENA,
		"players": "1/2",
		"status": "대기중",
		"accent": Color(0.20, 0.86, 1.0),
	},
	{
		"no": "002",
		"title": "원피스×나루토×롤 올스타 4인 난투",
		"mode": MainGame.GameMode.FFA_4P,
		"mode_tag": "4인 난투",
		"stage": ArenaBuilder.StageId.SKY_ARENA,
		"players": "3/4",
		"status": "모집중",
		"accent": Color(0.98, 0.46, 0.14),
	},
	{
		"no": "003",
		"title": "2:2 레드 vs 블루 팀전",
		"mode": MainGame.GameMode.TEAM_2V2,
		"mode_tag": "2:2 팀전",
		"stage": ArenaBuilder.StageId.ROOFTOP_RING,
		"players": "2/4",
		"status": "대기중",
		"accent": Color(1.0, 0.28, 0.38),
	},
	{
		"no": "004",
		"title": "네온 옥상 링아웃 1:1 진검승부",
		"mode": MainGame.GameMode.DUEL_1V1,
		"mode_tag": "1:1 듀얼",
		"stage": ArenaBuilder.StageId.ROOFTOP_RING,
		"players": "1/2",
		"status": "대기중",
		"accent": Color(0.70, 0.44, 1.0),
	},
	{
		"no": "005",
		"title": "옥상 4인 서바이벌 난투",
		"mode": MainGame.GameMode.FFA_4P,
		"mode_tag": "4인 난투",
		"stage": ArenaBuilder.StageId.ROOFTOP_RING,
		"players": "2/4",
		"status": "모집중",
		"accent": Color(0.22, 0.88, 0.50),
	},
]

var _main: MainGame
var _player: FighterBase
var _fighters: Array[FighterBase] = []
var _root: Control
var _hud_layer: Control
var _ui_theme: Theme

# Player HUD (Top-Left Naruto Storm Angled Frame)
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
var _p_awk_bar: ProgressBar
var _p_awk_fill: StyleBoxFlat
var _p_awk_val_lbl: Label
var _p_awk_btn: Button
var _p_item_chip: PanelContainer
var _p_item_lbl: Label
var _p_badge_style: StyleBoxFlat = null
var _last_p_style_id: int = -1
var _last_p_acc_id: int = -1
var _last_p_awakened: bool = false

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
var _other_cards: Dictionary = {}

# Bottom Quick Loadout Dock (Styles F1~F4 + Universe Switcher + 18 Accessories!)
var _quick_style_btns: Dictionary = {}
var _quick_acc_btns: Dictionary = {}
var _dock_univ_btn: Button
var _dock_acc_container: HBoxContainer
var _dock_universe: String = "원피스"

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

# Screen 1: Full-Screen GetAmped Main Lobby (Normal Game / Challenge+Training + Inline My Info)
var _lobby_overlay: ColorRect
var _lobby_main_tab: String = "normal"
var _lobby_tab_normal_btn: Button
var _lobby_tab_challenge_btn: Button
var _lobby_normal_container: VBoxContainer
var _lobby_challenge_container: VBoxContainer
var _lobby_challenge_stage: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA
var _lobby_chal_stage_btns: Dictionary = {}
var _lobby_preview: Dictionary = {}
var _lobby_loadout_lbl: Label
var _lobby_univ_lbl: Label
var _lobby_player_tag_lbl: Label
var _lobby_stat_bars: Dictionary = {}
var _lobby_stat_vals: Dictionary = {}
var _lobby_style_btns: Dictionary = {}
var _lobby_univ_btns: Dictionary = {}
var _lobby_acc_grid: GridContainer
var _lobby_acc_btns: Dictionary = {}
var _lobby_active_univ: String = "전체"
var _lobby_filter_btns: Dictionary = {}
var _lobby_active_filter: String = "전체"
var _lobby_room_list_vbox: VBoxContainer
var _lobby_code_edit: LineEdit
var _lobby_chat_scroll: ScrollContainer
var _lobby_chat_vbox: VBoxContainer
var _lobby_chat_edit: LineEdit
var _lobby_quick_btn: Button

# Screen 2: Full-Screen RED/BLUE Waiting Room
var _room_overlay: ColorRect
var _room_title_lbl: Label
var _room_selected_title: String = "[001] 천공 콜로세움 1:1 초보환영"
var _room_stage_preview_panel: PanelContainer
var _room_stage_preview_lbl: Label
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
var _room_left_team_hdr: Label
var _room_right_team_hdr: Label
var _room_slot_cards: Array[Dictionary] = []
var _room_3d_stage: Dictionary = {}
var _room_slot_last_sig: Array[String] = ["", "", "", ""]
var _room_stage_thumb_rect: TextureRect
var _room_stage_thumbs: Dictionary = {}
var _room_quick_style_lbl: Label
var _room_quick_acc_lbl: Label
var _room_net_adv_box: VBoxContainer
var _room_chat_scroll: ScrollContainer
var _room_chat_vbox: VBoxContainer
var _room_chat_edit: LineEdit
var _net_start_btn: Button

# Screen 3: Full-Screen 3D My Room & All-Star Armory
var _myroom_overlay: ColorRect
var _myroom_preview: Dictionary = {}
var _myroom_preview_lbl: Label
var _myroom_univ_chip: Label
var _myroom_desc_lbl: Label
var _myroom_stat_bars: Dictionary = {}
var _myroom_stat_vals: Dictionary = {}
var _myroom_style_btns: Dictionary = {}
var _myroom_univ_btns: Dictionary = {}
var _myroom_acc_grid: GridContainer
var _myroom_acc_btns: Dictionary = {}
var _myroom_active_univ: String = "전체"
var _myroom_done_btn: Button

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

	if NetManager.get_web_query_param("room") != "":
		if _room_overlay and not _room_overlay.visible:
			call_deferred("toggle_waiting_room")
	else:
		show_lobby()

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
	_refresh_lobby_overlay()
	_refresh_room_overlay()
	_refresh_myroom_overlay()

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
				_mode_pill_lbl.text = "연습장  |  MP 무한  |  %s" % _short_stage_name(_main.selected_stage)
			MainGame.GameMode.DUEL_1V1:
				_mode_pill_lbl.text = "1:1 듀얼  |  %s  |  %d스톡" % [_short_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.FFA_4P:
				_mode_pill_lbl.text = "4인 난투  |  %s  |  %d스톡" % [_short_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.TEAM_2V2:
				_mode_pill_lbl.text = "2:2 팀전  |  %s  |  %d스톡" % [_short_stage_name(_main.selected_stage), _main.match_stocks]
			MainGame.GameMode.CHALLENGE:
				_mode_pill_lbl.text = "챌린지 W%d/%d  |  %d점  |  %s" % [_main.challenge_wave, MainGame.MAX_CHALLENGE_WAVES, _main.challenge_score, _short_stage_name(_main.selected_stage)]
	_update_dummy_btn_label()
	_refresh_lobby_overlay()
	_refresh_room_overlay()
	_refresh_myroom_overlay()

func show_lobby() -> void:
	if _lobby_overlay == null:
		return
	_room_overlay.visible = false
	_myroom_overlay.visible = false
	_lobby_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	if _main:
		_main.set_menu_open(true)
	_refresh_lobby_overlay()
	_sync_preview_viewports()
	_focus_control(_lobby_quick_btn)

func toggle_waiting_room() -> void:
	if _room_overlay == null:
		return
	if _room_overlay.visible:
		close_all_modals()
		return
	_lobby_overlay.visible = false
	_myroom_overlay.visible = false
	_room_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	if _main:
		_main.set_menu_open(true)
	_refresh_room_overlay()
	_sync_preview_viewports()
	_focus_control(_net_start_btn)

func toggle_myroom() -> void:
	if _myroom_overlay == null:
		return
	if _myroom_overlay.visible:
		close_all_modals()
		return
	_lobby_overlay.visible = false
	_room_overlay.visible = false
	_myroom_overlay.visible = true
	if _hud_layer:
		_hud_layer.visible = false
	if _main:
		_main.set_menu_open(true)
	_refresh_myroom_overlay()
	_sync_preview_viewports()
	_focus_control(_myroom_done_btn)

func close_all_modals() -> void:
	if _lobby_overlay:
		_lobby_overlay.visible = false
	if _room_overlay:
		_room_overlay.visible = false
	if _myroom_overlay:
		_myroom_overlay.visible = false
	if _hud_layer:
		_hud_layer.visible = true
	if _main:
		_main.set_menu_open(false)
	_sync_preview_viewports()
	var vp := get_viewport()
	if vp and vp.gui_get_focus_owner() != null:
		vp.gui_release_focus()

func handle_escape() -> bool:
	var vp := get_viewport()
	if vp:
		var foc := vp.gui_get_focus_owner()
		if foc is LineEdit:
			vp.gui_release_focus()
			return true
	if _lobby_overlay != null and _lobby_overlay.visible:
		return true
	return false

func _focus_control(ctrl: Control) -> void:
	if ctrl != null and ctrl.is_visible_in_tree() and ctrl.focus_mode != Control.FOCUS_NONE:
		ctrl.call_deferred("grab_focus")

func _sync_preview_viewports() -> void:
	var is_headless := (DisplayServer.get_name() == "headless")
	var lobby_vp: SubViewport = _lobby_preview.get("viewport", null)
	if lobby_vp:
		var want_lobby := (not is_headless) and _lobby_overlay != null and _lobby_overlay.visible
		lobby_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_lobby else SubViewport.UPDATE_DISABLED
	var myroom_vp: SubViewport = _myroom_preview.get("viewport", null)
	if myroom_vp:
		var want_myroom := (not is_headless) and _myroom_overlay != null and _myroom_overlay.visible
		myroom_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_myroom else SubViewport.UPDATE_DISABLED
	var room_vp: SubViewport = _room_3d_stage.get("viewport", null)
	if room_vp:
		var want_room := (not is_headless) and _room_overlay != null and _room_overlay.visible
		room_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_room else SubViewport.UPDATE_DISABLED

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

	# Smooth fighting-game delayed damage trail bars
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

	# Animate live 3D Character Turnaround Pedestals ONLY when visible & non-headless
	if DisplayServer.get_name() != "headless":
		var arch := _player.get_weapon_archetype() if is_instance_valid(_player) else "fist"
		if _lobby_overlay != null and _lobby_overlay.visible and not _lobby_preview.is_empty():
			var lpiv: Node3D = _lobby_preview["pivot"]
			var lrig: SDCharacterRig = _lobby_preview["rig"]
			if not bool(_lobby_preview.get("dragging", false)):
				lpiv.rotation.y += delta * 0.42
			lrig.update_pose(delta, 0, true, 0.0, "", "", 0.0, arch)
		if _myroom_overlay != null and _myroom_overlay.visible and not _myroom_preview.is_empty():
			var mpiv: Node3D = _myroom_preview["pivot"]
			var mrig: SDCharacterRig = _myroom_preview["rig"]
			if not bool(_myroom_preview.get("dragging", false)):
				mpiv.rotation.y += delta * 0.34
			mrig.update_pose(delta, 0, true, 0.0, "", "", 0.0, arch)
		if _room_overlay != null and _room_overlay.visible and not _room_3d_stage.is_empty():
			var r_slots: Array = _room_3d_stage.get("slots", [])
			var drag_i: int = int(_room_3d_stage.get("drag_slot", -1))
			for idx in r_slots.size():
				var sl: Dictionary = r_slots[idx]
				var s_rig: SDCharacterRig = sl.get("rig", null)
				if s_rig != null and s_rig.visible:
					var rpiv: Node3D = sl["rig_pivot"]
					if drag_i != idx:
						var target_yaw: float = float(sl.get("base_yaw", 0.0)) + sin(Time.get_ticks_msec() * 0.0014 + float(idx) * 1.1) * 0.06
						rpiv.rotation.y = lerp_angle(rpiv.rotation.y, target_yaw, clampf(delta * 2.2, 0.0, 1.0))
					s_rig.update_pose(delta, 0, true, 0.0, "", "", 0.0, str(sl.get("arch", "fist")))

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

func _get_player_nickname() -> String:
	if _net_name_edit != null:
		var n := _net_name_edit.text.strip_edges()
		if n != "":
			return n
	return "플레이어"

func _format_player_hud_name(fighter_name: String, style_name: String) -> String:
	var f_clean := fighter_name.strip_edges()
	var s_clean := style_name.strip_edges()
	if f_clean != "" and f_clean != s_clean:
		return "%s · %s" % [f_clean, s_clean]
	var nick := _get_player_nickname()
	if nick != "" and nick != "플레이어" and nick != s_clean:
		return "%s · %s" % [nick, s_clean]
	return "1P · %s" % s_clean if s_clean != "" else "1P"

func _short_stage_name(stage: ArenaBuilder.StageId) -> String:
	return "천공 콜로세움" if stage == ArenaBuilder.StageId.SKY_ARENA else "네온 타워 옥상"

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
			continue
		var is_ally := (is_instance_valid(_player) and _player.is_allied_with(f))
		var accent := COL_CYAN if is_ally else COL_CRIMSON

		var card := _make_hud_panel(accent, true)
		card.custom_minimum_size = Vector2(256, 0)
		_others_container.add_child(card)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)

		var stock_lbl := Label.new()
		stock_lbl.add_theme_font_size_override("font_size", 12)
		stock_lbl.add_theme_color_override("font_color", accent)
		top.add_child(stock_lbl)

		var title_lbl := Label.new()
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.clip_text = true
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.add_theme_color_override("font_color", COL_TEXT)
		top.add_child(title_lbl)

		var hp_row := _make_arcade_hp_row(accent, 14, true, true)
		v.add_child(hp_row["container"])

		var gd_row := _make_slim_bar_row("GD", COL_CYAN, 7, false, 24, true)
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
		var acc_name: String = str(_player.accessory_cfg.get("name", ""))
		var acc_col: Color = _player.accessory_cfg.get("color", COL_GOLD)
		var acc_univ: String = str(_player.accessory_cfg.get("universe", "원피스"))
		var style_name: String = str(_player.style_cfg.get("name", ""))
		var style_col: Color = _player.style_cfg.get("color", COL_CYAN)

		var style_changed := (int(_player.style_id) != _last_p_style_id)
		var acc_changed := (int(_player.accessory_id) != _last_p_acc_id)
		var awk_changed := (_player.is_awakened != _last_p_awakened)
		if style_changed or acc_changed:
			_p_name_lbl.text = _format_player_hud_name(_player.fighter_name, style_name)
			_p_acc_chip.text = "★ [%s] %s" % [acc_univ, acc_name]
			_p_acc_chip.add_theme_color_override("font_color", acc_col.lightened(0.26))
			if _p_badge_panel:
				if _p_badge_style == null:
					_p_badge_style = StyleBoxFlat.new()
					_p_badge_style.set_border_width_all(2)
					_p_badge_style.set_corner_radius_all(6)
					_p_badge_style.skew = Vector2(-0.14, 0.0)
					_p_badge_panel.add_theme_stylebox_override("panel", _p_badge_style)
				_p_badge_style.bg_color = style_col
				_p_badge_style.border_color = style_col.lightened(0.45)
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
			_p_mp_fill.bg_color = Color(0.20, 0.76, 1.0) if sp_ready else Color(0.22, 0.42, 0.75)

		var p_gd_ratio := clampf(_player.guard_hp / maxf(_player.max_guard_hp, 1.0), 0.0, 1.0)
		_p_gd_bar.max_value = _player.max_guard_hp
		_p_gd_bar.value = _player.guard_hp
		_p_gd_val_lbl.text = "%d%%" % int(round(p_gd_ratio * 100.0))
		_p_gd_fill.bg_color = _guard_color(p_gd_ratio)

		if _p_awk_bar:
			_p_awk_bar.max_value = _player.max_awakening_gauge
			if _player.is_awakened:
				_p_awk_bar.value = clampf((_player.awakening_timer / maxf(FighterBase.AWAKENING_DURATION, 0.01)) * _player.max_awakening_gauge, 0.0, _player.max_awakening_gauge)
				_p_awk_val_lbl.text = "각성 %.1fs" % maxf(_player.awakening_timer, 0.0)
				_p_awk_fill.bg_color = Color(1.0, 0.78, 0.18)
			elif _player.awakening_gauge >= _player.max_awakening_gauge:
				_p_awk_bar.value = _player.max_awakening_gauge
				_p_awk_val_lbl.text = "[Q] READY!"
				_p_awk_fill.bg_color = Color(1.0, 0.56, 0.14)
			else:
				_p_awk_bar.value = _player.awakening_gauge
				_p_awk_val_lbl.text = "%d%%" % int(floor(_player.awakening_gauge))
				_p_awk_fill.bg_color = Color(0.86, 0.42, 0.14)
		if _p_awk_btn:
			_p_awk_btn.visible = (not _player.is_awakened and _player.awakening_gauge >= _player.max_awakening_gauge)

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

		if style_changed or acc_changed or awk_changed:
			_last_p_style_id = int(_player.style_id)
			_last_p_acc_id = int(_player.accessory_id)
			_last_p_awakened = _player.is_awakened

			if acc_univ != "" and acc_univ != _dock_universe and acc_univ in UNIVERSE_ORDER:
				_dock_universe = acc_univ
				_rebuild_dock_accessories()

			for s_id in _quick_style_btns.keys():
				_style_dock_btn(_quick_style_btns[s_id], s_id == _player.style_id, COL_CYAN)
			for a_id in _quick_acc_btns.keys():
				var acfg := CharacterStyleData.get_accessory_config(a_id)
				_style_dock_btn(_quick_acc_btns[a_id], a_id == _player.accessory_id, acfg.get("color", COL_GOLD))

			if _lobby_overlay != null and _lobby_overlay.visible:
				_refresh_lobby_loadout_display()
			if _room_overlay != null and _room_overlay.visible:
				_refresh_room_overlay()
			if _myroom_overlay != null and _myroom_overlay.visible:
				_sync_preview_rig(_myroom_preview)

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
			_dummy_btn.text = "더미:대기"
		EnemyAIFighter.BrainMode.DUMMY_GUARD:
			_dummy_btn.text = "더미:가드"
		EnemyAIFighter.BrainMode.DUMMY_ATTACK:
			_dummy_btn.text = "더미:반격"

func _build_theme() -> Theme:
	var t := Theme.new()
	var le_norm := StyleBoxFlat.new()
	le_norm.bg_color = Color(0.04, 0.055, 0.105, 0.96)
	le_norm.border_color = Color(0.32, 0.48, 0.78, 0.65)
	le_norm.set_border_width_all(1)
	le_norm.set_corner_radius_all(6)
	le_norm.content_margin_left = 8
	le_norm.content_margin_right = 8
	le_norm.content_margin_top = 5
	le_norm.content_margin_bottom = 5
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

	_hud_layer = Control.new()
	_hud_layer.name = "InMatchHUD"
	_hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud_layer)

	_build_in_match_hud(_hud_layer)
	_build_lobby_screen(_root)
	_build_waiting_room_screen(_root)
	_build_myroom_screen(_root)

# ==============================================================================
# IN-MATCH HUD (Naruto Storm Angled Gauges + Universe-Switched 18-Accessory Dock)
# ==============================================================================

func _build_in_match_hud(parent: Control) -> void:
	# 1) Top-Left Player Arcade Frame (offset_left = 24 keeps skewed gauges inside viewport!)
	var left_panel := _make_hud_panel(COL_CYAN, false)
	left_panel.anchor_left = 0.0
	left_panel.anchor_top = 0.0
	left_panel.offset_left = 24
	left_panel.offset_top = 14
	left_panel.custom_minimum_size = Vector2(336, 0)
	parent.add_child(left_panel)

	var l_hbox := HBoxContainer.new()
	l_hbox.add_theme_constant_override("separation", 10)
	left_panel.add_child(l_hbox)

	_p_badge_panel = PanelContainer.new()
	_p_badge_panel.custom_minimum_size = Vector2(46, 46)
	_p_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l_hbox.add_child(_p_badge_panel)
	_p_badge_lbl = Label.new()
	_p_badge_lbl.text = "격"
	_p_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p_badge_lbl.add_theme_font_size_override("font_size", 21)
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
	_p_name_lbl.clip_text = true
	_p_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_p_name_lbl.add_theme_font_size_override("font_size", 14)
	_p_name_lbl.add_theme_color_override("font_color", COL_TEXT)
	p_head.add_child(_p_name_lbl)

	_p_stocks_lbl = Label.new()
	_p_stocks_lbl.add_theme_font_size_override("font_size", 14)
	_p_stocks_lbl.add_theme_color_override("font_color", COL_CYAN)
	p_head.add_child(_p_stocks_lbl)

	_p_acc_chip = Label.new()
	_p_acc_chip.clip_text = true
	_p_acc_chip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_p_acc_chip.add_theme_font_size_override("font_size", 11)
	_p_acc_chip.add_theme_color_override("font_color", COL_GOLD)
	lv.add_child(_p_acc_chip)

	var hp_row := _make_arcade_hp_row(COL_GREEN, 16, true, true)
	_p_hp_bar = hp_row["bar"]
	_p_hp_trail = hp_row["trail"]
	_p_hp_val_lbl = hp_row["val"]
	lv.add_child(hp_row["container"])

	var mp_row := _make_slim_bar_row("MP", Color(0.20, 0.76, 1.0), 11, true, 24, true)
	_p_mp_bar = mp_row["bar"]
	_p_mp_fill = mp_row["fill"]
	_p_mp_val_lbl = mp_row["val"]
	lv.add_child(mp_row["container"])

	var gd_row := _make_slim_bar_row("GD", COL_CYAN, 8, true, 24, true)
	_p_gd_bar = gd_row["bar"]
	_p_gd_fill = gd_row["fill"]
	_p_gd_val_lbl = gd_row["val"]
	lv.add_child(gd_row["container"])

	var awk_row := _make_slim_bar_row("AWK", Color(1.0, 0.56, 0.14), 8, true, 28, true)
	_p_awk_bar = awk_row["bar"]
	_p_awk_fill = awk_row["fill"]
	_p_awk_val_lbl = awk_row["val"]
	lv.add_child(awk_row["container"])

	_p_awk_btn = _make_compact_pill_btn("🔥 [Q] 각성 발동!", Color(0.95, 0.42, 0.10))
	_p_awk_btn.custom_minimum_size = Vector2(0, 22)
	_p_awk_btn.add_theme_font_size_override("font_size", 11)
	_p_awk_btn.visible = false
	_p_awk_btn.pressed.connect(func() -> void:
		if is_instance_valid(_player):
			_player.try_activate_awakening()
	)
	lv.add_child(_p_awk_btn)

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
	_p_item_lbl.add_theme_font_size_override("font_size", 11)
	_p_item_lbl.add_theme_color_override("font_color", COL_GOLD)
	_p_item_chip.add_child(_p_item_lbl)

	# 2) Top-Center Stack: Mode Pill + HQ Dock / Match Button + Boss Bar
	var top_center := VBoxContainer.new()
	top_center.anchor_left = 0.5
	top_center.anchor_right = 0.5
	top_center.offset_left = -228
	top_center.offset_right = 228
	top_center.offset_top = 10
	top_center.add_theme_constant_override("separation", 5)
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(top_center)

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_st := StyleBoxFlat.new()
	p_st.bg_color = Color(0.05, 0.07, 0.13, 0.86)
	p_st.border_color = Color(0.28, 0.68, 0.96, 0.60)
	p_st.set_border_width_all(1)
	p_st.set_corner_radius_all(12)
	p_st.skew = Vector2(-0.14, 0.0)
	p_st.content_margin_left = 14
	p_st.content_margin_right = 14
	p_st.content_margin_top = 4
	p_st.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", p_st)
	top_center.add_child(pill)

	_mode_pill_lbl = Label.new()
	_mode_pill_lbl.text = "연습장"
	_mode_pill_lbl.add_theme_font_size_override("font_size", 12)
	_mode_pill_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	pill.add_child(_mode_pill_lbl)

	_hq_bar = HBoxContainer.new()
	_hq_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_hq_bar.add_theme_constant_override("separation", 5)
	top_center.add_child(_hq_bar)

	var btn_lobby := _make_compact_pill_btn("로비 · 장비", Color(0.14, 0.44, 0.78))
	btn_lobby.pressed.connect(show_lobby)
	_hq_bar.add_child(btn_lobby)

	var btn_room := _make_compact_pill_btn("대기방", Color(0.16, 0.52, 0.94))
	btn_room.pressed.connect(toggle_waiting_room)
	_hq_bar.add_child(btn_room)

	_dummy_btn = _make_compact_pill_btn("더미:대기", Color(0.24, 0.32, 0.44))
	_dummy_btn.pressed.connect(func() -> void:
		if _main:
			_main.cycle_dummy_mode()
			_update_dummy_btn_label()
	)
	_hq_bar.add_child(_dummy_btn)

	var btn_quick := _make_compact_pill_btn("1:1 대전", Color(0.90, 0.36, 0.14))
	btn_quick.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.DUEL_1V1)
	)
	_hq_bar.add_child(btn_quick)

	var btn_chal := _make_compact_pill_btn("보스전", Color(0.86, 0.56, 0.10))
	btn_chal.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
			_main.start_mode(MainGame.GameMode.CHALLENGE)
	)
	_hq_bar.add_child(btn_chal)

	_match_menu_btn = _make_compact_pill_btn("대기방 / 로비 (Esc)", Color(0.20, 0.28, 0.42))
	_match_menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_match_menu_btn.visible = false
	_match_menu_btn.pressed.connect(toggle_waiting_room)
	top_center.add_child(_match_menu_btn)

	# Dedicated Giant BOSS HP Bar
	_boss_panel = _make_hud_panel(COL_GOLD, false)
	_boss_panel.visible = false
	_boss_panel.custom_minimum_size = Vector2(420, 0)
	top_center.add_child(_boss_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(bv)
	var b_top := HBoxContainer.new()
	bv.add_child(b_top)
	_boss_name_lbl = Label.new()
	_boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_lbl.add_theme_font_size_override("font_size", 14)
	_boss_name_lbl.add_theme_color_override("font_color", COL_GOLD)
	b_top.add_child(_boss_name_lbl)
	_boss_hp_lbl = Label.new()
	_boss_hp_lbl.add_theme_font_size_override("font_size", 13)
	_boss_hp_lbl.add_theme_color_override("font_color", COL_TEXT)
	b_top.add_child(_boss_hp_lbl)
	var b_hp := _make_arcade_hp_row(COL_CRIMSON, 18, false, true)
	_boss_hp_bar = b_hp["bar"]
	_boss_hp_trail = b_hp["trail"]
	bv.add_child(b_hp["container"])

	# 3) Top-Right Dynamic Opponents / Allies Stack (offset_right = -24 keeps skewed gauges inside!)
	_others_container = VBoxContainer.new()
	_others_container.anchor_left = 1.0
	_others_container.anchor_right = 1.0
	_others_container.offset_left = -284
	_others_container.offset_top = 14
	_others_container.offset_right = -24
	_others_container.add_theme_constant_override("separation", 8)
	_others_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_others_container)

	# 4) Center Event & Result Banner
	var center_box := CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center_box)

	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.04, 0.055, 0.10, 0.94)
	b_style.border_color = COL_GOLD
	b_style.set_border_width_all(2)
	b_style.set_corner_radius_all(12)
	b_style.set_content_margin_all(24)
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
	_banner_lbl.add_theme_font_size_override("font_size", 44)
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08))
	_banner_lbl.add_theme_constant_override("outline_size", 6)
	banner_vbox.add_child(_banner_lbl)

	_sub_banner_lbl = Label.new()
	_sub_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_banner_lbl.add_theme_font_size_override("font_size", 14)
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

	var room_btn := _make_pill_btn("대전 대기방", Color(0.56, 0.30, 0.88))
	room_btn.pressed.connect(toggle_waiting_room)
	_result_btn_row.add_child(room_btn)

	var lobby_res_btn := _make_pill_btn("메인 로비", Color(0.90, 0.44, 0.14))
	lobby_res_btn.pressed.connect(show_lobby)
	_result_btn_row.add_child(lobby_res_btn)

	var hq_btn := _make_pill_btn("연습장", Color(0.24, 0.65, 0.42))
	hq_btn.pressed.connect(func() -> void:
		if _main:
			close_all_modals()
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
	parent.add_child(_combo_box)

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

	# 6) Bottom Quick-Loadout Dock with Universe Switcher (ALL 18 Accessories 1-Click!)
	var bottom_wrap := VBoxContainer.new()
	bottom_wrap.anchor_left = 0.0
	bottom_wrap.anchor_right = 1.0
	bottom_wrap.anchor_top = 1.0
	bottom_wrap.anchor_bottom = 1.0
	bottom_wrap.offset_left = 12
	bottom_wrap.offset_right = -12
	bottom_wrap.offset_top = -66
	bottom_wrap.offset_bottom = -8
	bottom_wrap.add_theme_constant_override("separation", 4)
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bottom_wrap)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 4)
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

	_dock_univ_btn = _make_dock_btn("원피스 ▸")
	_dock_univ_btn.pressed.connect(func() -> void:
		var idx := UNIVERSE_ORDER.find(_dock_universe)
		_dock_universe = UNIVERSE_ORDER[(idx + 1) % UNIVERSE_ORDER.size()]
		_rebuild_dock_accessories()
	)
	dock_row.add_child(_dock_univ_btn)

	_dock_acc_container = HBoxContainer.new()
	_dock_acc_container.add_theme_constant_override("separation", 3)
	_dock_acc_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_row.add_child(_dock_acc_container)
	_rebuild_dock_accessories()

	var key_bar := PanelContainer.new()
	key_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	key_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kb_st := StyleBoxFlat.new()
	kb_st.bg_color = Color(0.04, 0.055, 0.10, 0.82)
	kb_st.set_corner_radius_all(8)
	kb_st.content_margin_left = 12
	kb_st.content_margin_right = 12
	kb_st.content_margin_top = 3
	kb_st.content_margin_bottom = 3
	key_bar.add_theme_stylebox_override("panel", kb_st)
	bottom_wrap.add_child(key_bar)

	var help_lbl := Label.new()
	help_lbl.text = "[방향×2] 대시 • [V] 점프/낙법 • [C] 약 • [X(꾹)] 강/브레이크 • [X+C] 가드 • [Z] 정지록온 • [Q] 각성 • [F] 잡기 • [1~0] 장비"
	help_lbl.add_theme_font_size_override("font_size", 11)
	help_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	key_bar.add_child(help_lbl)

func _rebuild_dock_accessories() -> void:
	if _dock_acc_container == null:
		return
	for c in _dock_acc_container.get_children():
		c.queue_free()
	_quick_acc_btns.clear()

	if _dock_univ_btn:
		var u_short := _universe_display_short(_dock_universe)
		_dock_univ_btn.text = "%s ▸" % u_short
		_style_dock_btn(_dock_univ_btn, true, _universe_color(_dock_universe))

	var acc_ids := CharacterStyleData.get_accessories_by_universe(_dock_universe)
	for a_id in acc_ids:
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		var hk := str(acfg.get("hotkey", ""))
		var sh := str(acfg.get("short", acfg.get("name", "")))
		var lbl := "%s%s" % [hk, sh] if hk.length() == 1 else sh
		var b := _make_dock_btn(lbl)
		b.pressed.connect(func() -> void:
			if is_instance_valid(_player) and _player.can_swap_loadout():
				_player.equip_accessory(a_id)
		)
		_dock_acc_container.add_child(b)
		_quick_acc_btns[a_id] = b
		var is_active := is_instance_valid(_player) and _player.accessory_id == a_id
		_style_dock_btn(b, is_active, acfg.get("color", COL_GOLD))

func _universe_display_short(univ: String) -> String:
	match univ:
		"원피스":
			return "원피스"
		"나루토":
			return "나루토"
		"롤(LoL)":
			return "롤 LoL"
		"오리지널":
			return "오리지널"
	return univ

func _universe_color(univ: String) -> Color:
	match univ:
		"원피스":
			return COL_CRIMSON
		"나루토":
			return COL_ORANGE
		"롤(LoL)":
			return COL_CYAN
		"오리지널":
			return COL_PURPLE
	return COL_GOLD

# ==============================================================================
# SHARED 3D CHARACTER TURNAROUND PEDESTAL (SubViewport + SDCharacterRig)
# ==============================================================================

func _create_3d_preview_stage(interactive_drag: bool, min_size: Vector2) -> Dictionary:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = min_size
	var fst := StyleBoxFlat.new()
	fst.bg_color = Color(0.10, 0.16, 0.28, 0.98)
	fst.border_color = Color(0.32, 0.78, 1.0, 0.72)
	fst.set_border_width_all(2)
	fst.set_corner_radius_all(10)
	fst.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", fst)

	var overlay_box := Control.new()
	overlay_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(overlay_box)

	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP if interactive_drag else Control.MOUSE_FILTER_PASS
	overlay_box.add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svc.add_child(vp)

	# Crisp studio-blue anime lighting (single directional key + bright ambient for low GPU cost)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.17, 0.30)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.80, 0.98)
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = false
	we.environment = env
	vp.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-28.0, 34.0, 0.0)
	key_light.light_energy = 0.95
	key_light.light_color = Color(1.0, 0.96, 0.90)
	vp.add_child(key_light)

	var cam := Camera3D.new()
	cam.fov = 33.0
	cam.position = Vector3(0.0, 1.04, 3.85)
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.04, 3.85), Vector3(0.0, 0.88, 0.0), Vector3.UP)

	var pivot := Node3D.new()
	pivot.name = "TurnaroundPivot"
	vp.add_child(pivot)

	# Glowing Cyber Pedestal Base
	var base := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.70
	bcyl.bottom_radius = 0.78
	bcyl.height = 0.11
	base.mesh = bcyl
	base.position = Vector3(0.0, -0.02, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.08, 0.12, 0.22)
	bmat.metallic = 0.65
	bmat.roughness = 0.28
	base.material_override = bmat
	pivot.add_child(base)

	var ring := MeshInstance3D.new()
	var rtor := TorusMesh.new()
	rtor.inner_radius = 0.68
	rtor.outer_radius = 0.75
	ring.mesh = rtor
	ring.position = Vector3(0.0, 0.04, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = COL_CYAN
	rmat.emission_enabled = true
	rmat.emission = COL_CYAN
	rmat.emission_energy_multiplier = 1.6
	ring.material_override = rmat
	pivot.add_child(ring)

	var rig := SDCharacterRig.new()
	rig.position = Vector3(0.0, 0.05, 0.0)
	pivot.add_child(rig)
	rig.build()

	if interactive_drag:
		var hint := Label.new()
		hint.text = "◀ 360° 드래그 ▶"
		hint.anchor_left = 0.0
		hint.anchor_right = 1.0
		hint.anchor_top = 1.0
		hint.anchor_bottom = 1.0
		hint.offset_top = -17
		hint.offset_bottom = -1
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.add_theme_font_size_override("font_size", 10)
		hint.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 0.85))
		overlay_box.add_child(hint)

	var stage := {
		"frame": frame,
		"container": svc,
		"viewport": vp,
		"pivot": pivot,
		"rig": rig,
		"ring_mat": rmat,
		"dragging": false,
	}

	if interactive_drag:
		svc.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				stage["dragging"] = ev.pressed
			elif ev is InputEventMouseMotion and bool(stage.get("dragging", false)):
				var p: Node3D = stage["pivot"]
				p.rotation.y += ev.relative.x * 0.014
		)

	return stage

func _sync_preview_rig(stage: Dictionary) -> void:
	if stage.is_empty() or not is_instance_valid(_player):
		return
	var rig: SDCharacterRig = stage["rig"]
	rig.apply_style_visuals(_player.style_id, _player.style_cfg)

	var rmat: StandardMaterial3D = stage["ring_mat"]
	var acc_col: Color = _player.accessory_cfg.get("color", COL_CYAN)
	rmat.albedo_color = acc_col
	rmat.emission = acc_col

	# Build live sculpted 3D accessory meshes directly on preview rig (including torso/shoulders/back/hands/head)
	rig.apply_accessory_visuals(int(_player.accessory_id), acc_col)
	if _player.is_awakened:
		var aw_form := ""
		var aw_col := acc_col
		if _player.awakening_stage >= 2 and _player.accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO:
			aw_form = "kaido_hybrid"
			aw_col = Color(0.58, 0.18, 0.98)
		else:
			var aw := CharacterStyleData.get_awakening_info(_player.accessory_id)
			aw_form = str(aw.get("form", ""))
			aw_col = aw.get("color", acc_col)
		rig.set_awakening_form(aw_form, aw_col, int(_player.accessory_id))
	else:
		rig.set_awakening_form("", acc_col)

func _clone_socket_meshes(src: Node3D, dst: Node3D) -> void:
	if src == null or dst == null:
		return
	for old_c in dst.get_children():
		old_c.queue_free()
	for child in src.get_children():
		if child.is_queued_for_deletion():
			continue
		if is_instance_valid(_player) and child == _player.held_item_visual:
			continue
		var dup := child.duplicate()
		if dup != null:
			dst.add_child(dup)

func _get_slot_weapon_archetype(style_id: CharacterStyleData.StyleId, acc_id: CharacterStyleData.AccessoryId) -> String:
	match acc_id:
		CharacterStyleData.AccessoryId.WIND_KATANA, CharacterStyleData.AccessoryId.LOL_ZED, CharacterStyleData.AccessoryId.NARUTO_PAIN:
			return "dual_sword"
		CharacterStyleData.AccessoryId.CYBER_BLADE, CharacterStyleData.AccessoryId.ADMIRAL_LIGHT, CharacterStyleData.AccessoryId.OP_LAW, CharacterStyleData.AccessoryId.OP_SHANKS, CharacterStyleData.AccessoryId.LOL_YASUO:
			return "sword"
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER, CharacterStyleData.AccessoryId.LOL_LUX, CharacterStyleData.AccessoryId.OP_KAIDO:
			return "heavy"
	if style_id == CharacterStyleData.StyleId.WIND_SAMURAI:
		return "sword"
	return "fist"

func _cycle_player_style(step: int) -> void:
	if not is_instance_valid(_player):
		return
	var styles: Array[CharacterStyleData.StyleId] = [
		CharacterStyleData.StyleId.BRAWLER,
		CharacterStyleData.StyleId.SPY,
		CharacterStyleData.StyleId.ESPER,
		CharacterStyleData.StyleId.WIND_SAMURAI,
	]
	var cur_i := styles.find(_player.style_id)
	if cur_i < 0:
		cur_i = 0
	var next_i := posmod(cur_i + step, styles.size())
	_player.apply_style(styles[next_i], false)
	_refresh_hud()

func _cycle_player_accessory(step: int) -> void:
	if not is_instance_valid(_player):
		return
	var accs := CharacterStyleData.get_all_accessory_ids()
	if accs.is_empty():
		return
	var cur_i := accs.find(_player.accessory_id)
	if cur_i < 0:
		cur_i = 0
	var next_i := posmod(cur_i + step, accs.size())
	_player.equip_accessory(accs[next_i])
	_refresh_hud()

func _make_stage_thumb_texture(stage_id: ArenaBuilder.StageId) -> ImageTexture:
	if _room_stage_thumbs.has(stage_id):
		return _room_stage_thumbs[stage_id]
	var w := 256
	var h := 104
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	var is_sky := (stage_id == ArenaBuilder.StageId.SKY_ARENA)
	for py in h:
		var ny := float(py) / float(h - 1)
		for px in w:
			var nx := (float(px) / float(w - 1)) * 2.0 - 1.0
			var c := Color(0.18, 0.45, 0.85)
			if is_sky:
				# Crisp Sky Colosseum gradient + clouds + floating arena & side platforms
				c = Color(0.16, 0.44, 0.86).lerp(Color(0.58, 0.84, 0.99), ny)
				# Distant floating sky gate halo
				var arch_d := absf(sqrt(nx * nx * 1.4 + pow((ny - 0.34) * 1.6, 2.0)) - 0.34)
				if arch_d < 0.025 and ny < 0.56:
					c = c.lerp(Color(0.65, 0.94, 1.0), 0.72)
				# Lower clouds
				var cloud_top := 0.74 + sin(nx * 5.0) * 0.04 + cos(nx * 11.0) * 0.02
				if ny > cloud_top:
					c = c.lerp(Color(0.95, 0.98, 1.0), clampf((ny - cloud_top) * 9.0, 0.0, 0.92))
				# Side floating platforms
				if ny > 0.46 and ny < 0.56 and absf(absf(nx) - 0.56) < 0.16:
					c = Color(0.32, 0.46, 0.68) if ny < 0.52 else Color(0.24, 0.86, 1.0)
				# Main central arena deck + cyan neon trim + gold center circle
				var deck_y := (ny - 0.62) / 0.19
				var deck_x := nx / 0.50
				var radial := sqrt(deck_x * deck_x + deck_y * deck_y)
				if radial < 1.02:
					if radial > 0.90:
						c = Color(0.25, 0.90, 1.0)
					elif radial < 0.36 and radial > 0.28:
						c = Color(1.0, 0.82, 0.26)
					elif radial < 0.28:
						c = Color(0.22, 0.34, 0.52)
					else:
						var grid := (int(floor((nx + 1.0) * 16.0)) + int(floor(ny * 28.0))) % 2
						c = Color(0.36, 0.46, 0.62) if grid == 0 else Color(0.30, 0.40, 0.56)
				elif ny >= 0.63 and ny <= 0.78 and absf(nx) < 0.42:
					c = Color(0.14, 0.20, 0.32)
			else:
				# Neon Tower Rooftop: sunset sky + skyscraper silhouettes + golden H helipad
				c = Color(0.18, 0.10, 0.34).lerp(Color(0.95, 0.44, 0.22), pow(ny, 0.9))
				# Skyscraper skyline
				var b_idx := int(floor((nx + 1.0) * 9.0))
				var b_h := 0.38 + float((b_idx * 37) % 5) * 0.08
				if ny > b_h:
					c = Color(0.08, 0.07, 0.14)
					if ((px + py * 3) % 13 == 0) and ny < 0.75:
						c = Color(1.0, 0.56, 0.22) if (b_idx % 2 == 0) else Color(0.26, 0.86, 1.0)
				# Helipad deck
				if ny > 0.54 and ny < 0.84 and absf(nx) < 0.52:
					if ny > 0.75:
						c = Color(0.12, 0.11, 0.18)
					elif absf(nx) > 0.46 or ny < 0.57:
						c = Color(1.0, 0.74, 0.18) if ((px / 6 + py / 4) % 2 == 0) else Color(0.14, 0.12, 0.18)
					else:
						c = Color(0.20, 0.19, 0.28)
						var h_d := sqrt(pow(nx / 0.22, 2.0) + pow((ny - 0.65) / 0.08, 2.0))
						if absf(h_d - 0.90) < 0.14:
							c = Color(1.0, 0.78, 0.20)
						if (absf(absf(nx) - 0.07) < 0.025 and absf(ny - 0.65) < 0.045) or (absf(nx) < 0.07 and absf(ny - 0.65) < 0.012):
							c = Color(1.0, 0.88, 0.38)
			var off := (py * w + px) * 4
			bytes[off] = clampi(int(c.r * 255.0), 0, 255)
			bytes[off + 1] = clampi(int(c.g * 255.0), 0, 255)
			bytes[off + 2] = clampi(int(c.b * 255.0), 0, 255)
			bytes[off + 3] = 255
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	var tex := ImageTexture.create_from_image(img)
	_room_stage_thumbs[stage_id] = tex
	return tex

func _create_waiting_room_3d_stage() -> Dictionary:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = Vector2(0, 232)
	var fst := StyleBoxFlat.new()
	fst.bg_color = Color(0.06, 0.10, 0.20, 0.98)
	fst.border_color = Color(0.28, 0.76, 1.0, 0.78)
	fst.set_border_width_all(2)
	fst.set_corner_radius_all(10)
	fst.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", fst)

	var overlay_box := Control.new()
	overlay_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(overlay_box)

	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_box.add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svc.add_child(vp)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.12, 0.24)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.84, 1.0)
	env.ambient_light_energy = 0.84
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = false
	we.environment = env
	vp.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.shadow_enabled = false
	key_light.rotation_degrees = Vector3(-26.0, 28.0, 0.0)
	key_light.light_energy = 1.0
	key_light.light_color = Color(1.0, 0.97, 0.92)
	vp.add_child(key_light)

	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0.0, 1.44, 7.6)
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.44, 7.6), Vector3(0.0, 0.82, 0.0), Vector3.UP)

	var deck := MeshInstance3D.new()
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var d_mesh := PlaneMesh.new()
	d_mesh.size = Vector2(14.0, 7.0)
	deck.mesh = d_mesh
	deck.position = Vector3(0.0, -0.08, 0.0)
	var d_mat := StandardMaterial3D.new()
	d_mat.albedo_color = Color(0.05, 0.08, 0.16)
	d_mat.metallic = 0.55
	d_mat.roughness = 0.35
	deck.material_override = d_mat
	vp.add_child(deck)

	var rear_bar := MeshInstance3D.new()
	rear_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rb_mesh := BoxMesh.new()
	rb_mesh.size = Vector3(11.0, 0.06, 0.08)
	rear_bar.mesh = rb_mesh
	rear_bar.position = Vector3(0.0, -0.02, -1.6)
	var rb_mat := StandardMaterial3D.new()
	rb_mat.albedo_color = Color(0.22, 0.78, 1.0)
	rb_mat.emission_enabled = true
	rb_mat.emission = Color(0.22, 0.78, 1.0)
	rb_mat.emission_energy_multiplier = 1.4
	rear_bar.material_override = rb_mat
	vp.add_child(rear_bar)

	var x_positions := [-2.76, -0.92, 0.92, 2.76]
	var base_yaws := [0.22, 0.14, -0.14, -0.22]
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = 0.68
	cyl_mesh.bottom_radius = 0.78
	cyl_mesh.height = 0.12
	cyl_mesh.radial_segments = 16
	var tor_mesh := TorusMesh.new()
	tor_mesh.inner_radius = 0.66
	tor_mesh.outer_radius = 0.74
	tor_mesh.rings = 20
	tor_mesh.ring_segments = 8
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.56
	beam_mesh.bottom_radius = 0.72
	beam_mesh.height = 2.6
	beam_mesh.radial_segments = 14
	beam_mesh.cap_top = false
	beam_mesh.cap_bottom = false

	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.10, 0.15, 0.26)
	base_mat.metallic = 0.68
	base_mat.roughness = 0.28

	var slots_arr: Array[Dictionary] = []
	for idx in 4:
		var pivot := Node3D.new()
		pivot.name = "RoomPodium_%d" % idx
		pivot.position = Vector3(x_positions[idx], 0.0, 0.0)
		vp.add_child(pivot)

		var base := MeshInstance3D.new()
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		base.mesh = cyl_mesh
		base.position = Vector3(0.0, -0.02, 0.0)
		base.material_override = base_mat
		pivot.add_child(base)

		var ring := MeshInstance3D.new()
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.mesh = tor_mesh
		ring.position = Vector3(0.0, 0.04, 0.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = COL_CYAN
		rmat.emission_enabled = true
		rmat.emission = COL_CYAN
		rmat.emission_energy_multiplier = 1.6
		ring.material_override = rmat
		pivot.add_child(ring)

		var beam := MeshInstance3D.new()
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.mesh = beam_mesh
		beam.position = Vector3(0.0, 1.32, 0.0)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.10)
		bmat.emission_enabled = true
		bmat.emission = COL_CYAN
		bmat.emission_energy_multiplier = 0.85
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bmat
		beam.visible = false
		pivot.add_child(beam)

		var rig_pivot := Node3D.new()
		rig_pivot.position = Vector3(0.0, 0.06, 0.0)
		rig_pivot.rotation.y = base_yaws[idx]
		pivot.add_child(rig_pivot)

		var rig := SDCharacterRig.new()
		rig_pivot.add_child(rig)
		rig.build()
		rig._disable_shadows_recursive(rig)
		rig.visible = false

		slots_arr.append({
			"pivot": pivot,
			"rig_pivot": rig_pivot,
			"rig": rig,
			"ring_mat": rmat,
			"beam": beam,
			"beam_mat": bmat,
			"base_yaw": base_yaws[idx],
			"arch": "fist",
		})

	var stage := {
		"frame": frame,
		"overlay_box": overlay_box,
		"container": svc,
		"viewport": vp,
		"slots": slots_arr,
		"drag_slot": -1,
	}

	svc.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				var w := maxf(1.0, svc.size.x)
				stage["drag_slot"] = clampi(int(floor((ev.position.x / w) * 4.0)), 0, 3)
			else:
				stage["drag_slot"] = -1
		elif ev is InputEventMouseMotion and int(stage.get("drag_slot", -1)) >= 0:
			var ds := int(stage["drag_slot"])
			var s_arr: Array = stage["slots"]
			if ds < s_arr.size():
				var rp: Node3D = s_arr[ds]["rig_pivot"]
				rp.rotation.y += ev.relative.x * 0.015
	)

	return stage

func _sync_waiting_room_3d_slot(idx: int, active: bool, style_id: CharacterStyleData.StyleId, acc_id: CharacterStyleData.AccessoryId, accent: Color, is_awakened: bool) -> void:
	if _room_3d_stage.is_empty():
		return
	var slots_arr: Array = _room_3d_stage.get("slots", [])
	if idx < 0 or idx >= slots_arr.size():
		return
	var sl: Dictionary = slots_arr[idx]
	var rmat: StandardMaterial3D = sl["ring_mat"]
	var beam: MeshInstance3D = sl["beam"]
	var bmat: StandardMaterial3D = sl["beam_mat"]
	var rig: SDCharacterRig = sl["rig"]

	var ring_col := accent if active else Color(0.22, 0.28, 0.42)
	rmat.albedo_color = ring_col
	rmat.emission = ring_col
	rmat.emission_energy_multiplier = 1.8 if active else 0.65
	beam.visible = active
	if active:
		bmat.albedo_color = Color(accent.r, accent.g, accent.b, 0.09)
		bmat.emission = accent

	var sig := "%s:%d:%d:%s:%s" % [str(active), int(style_id), int(acc_id), str(is_awakened), ring_col.to_html()]
	if _room_slot_last_sig[idx] == sig:
		return
	_room_slot_last_sig[idx] = sig

	rig.visible = active
	if not active:
		return
	var st_cfg := CharacterStyleData.get_style_config(style_id)
	var acc_cfg := CharacterStyleData.get_accessory_config(acc_id)
	var acc_col: Color = acc_cfg.get("color", accent)
	rig.apply_style_visuals(style_id, st_cfg)
	rig.apply_accessory_visuals(int(acc_id), acc_col)
	if is_awakened:
		var aw_form := ""
		var aw_col := acc_col
		if is_instance_valid(_player) and _player.awakening_stage >= 2 and acc_id == CharacterStyleData.AccessoryId.OP_KAIDO:
			aw_form = "kaido_hybrid"
			aw_col = Color(0.58, 0.18, 0.98)
		else:
			var aw := CharacterStyleData.get_awakening_info(acc_id)
			aw_form = str(aw.get("form", ""))
			aw_col = aw.get("color", acc_col)
		rig.set_awakening_form(aw_form, aw_col, int(acc_id))
	else:
		rig.set_awakening_form("", acc_col)
	rig._disable_shadows_recursive(rig)
	sl["arch"] = _get_slot_weapon_archetype(style_id, acc_id)

# ==============================================================================
# SCREEN 1: FULL-SCREEN GETAMPED MAIN LOBBY (_lobby_overlay)
# ==============================================================================

func _build_lobby_screen(parent: Control) -> void:
	_lobby_overlay = ColorRect.new()
	_lobby_overlay.name = "MainLobbyScreen"
	_lobby_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lobby_overlay.color = COL_BG_SCREEN
	_lobby_overlay.visible = false
	parent.add_child(_lobby_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_lobby_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	# --- TOP BAR: Neon Logo + Normal/Challenge Tabs + Waiting Room + Player Rank/GM Badge ---
	var top_bar := _make_header_bar_panel(COL_CYAN)
	root_v.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_h)

	var logo_box := HBoxContainer.new()
	logo_box.add_theme_constant_override("separation", 6)
	top_h.add_child(logo_box)

	var logo_lbl := Label.new()
	logo_lbl.text = "EMPED"
	logo_lbl.add_theme_font_size_override("font_size", 24)
	logo_lbl.add_theme_color_override("font_color", COL_GOLD)
	logo_lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.36, 0.72))
	logo_lbl.add_theme_constant_override("outline_size", 4)
	logo_box.add_child(logo_lbl)

	var ch_badge := Label.new()
	ch_badge.text = "CH-01 자유 대전"
	ch_badge.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	ch_badge.add_theme_font_size_override("font_size", 11)
	ch_badge.add_theme_color_override("font_color", COL_CYAN)
	logo_box.add_child(ch_badge)

	var nav_row := HBoxContainer.new()
	nav_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 8)
	top_h.add_child(nav_row)

	_lobby_tab_normal_btn = _make_nav_tab_btn("⚔ 일반 게임", true, COL_CYAN)
	_lobby_tab_normal_btn.add_theme_font_size_override("font_size", 15)
	_lobby_tab_normal_btn.pressed.connect(func() -> void: set_lobby_main_tab("normal"))
	nav_row.add_child(_lobby_tab_normal_btn)

	_lobby_tab_challenge_btn = _make_nav_tab_btn("🏆 챌린지 · 연습장", false, COL_GOLD)
	_lobby_tab_challenge_btn.add_theme_font_size_override("font_size", 15)
	_lobby_tab_challenge_btn.pressed.connect(func() -> void: set_lobby_main_tab("challenge"))
	nav_row.add_child(_lobby_tab_challenge_btn)

	var tab_room := _make_nav_tab_btn("게임 대기방", false, COL_BLUE)
	tab_room.pressed.connect(toggle_waiting_room)
	nav_row.add_child(tab_room)

	var rank_panel := PanelContainer.new()
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.18, 0.14, 0.05, 0.94)
	rst.border_color = COL_GOLD
	rst.set_border_width_all(1)
	rst.set_corner_radius_all(8)
	rst.content_margin_left = 10
	rst.content_margin_right = 10
	rst.content_margin_top = 5
	rst.content_margin_bottom = 5
	rank_panel.add_theme_stylebox_override("panel", rst)
	top_h.add_child(rank_panel)

	var rank_lbl := Label.new()
	rank_lbl.text = "★ Lv.12 에이스  |  12,400 GM"
	rank_lbl.add_theme_font_size_override("font_size", 12)
	rank_lbl.add_theme_color_override("font_color", COL_GOLD)
	rank_panel.add_child(rank_lbl)

	# --- MIDDLE 2-COLUMN BODY ---
	var mid_h := HBoxContainer.new()
	mid_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_h.add_theme_constant_override("separation", 12)
	root_v.add_child(mid_h)

	# LEFT COLUMN: "내 정보" (3D Preview + Stats + Inline Class Style & 18-Accessory Swap)
	var left_panel := _make_screen_panel(COL_CYAN)
	left_panel.custom_minimum_size = Vector2(364, 0)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.35
	mid_h.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_panel.add_child(lv)

	var my_hdr := _make_panel_header_strip("내 정보  |  MY INFO", "1P · 플레이어", COL_CYAN)
	lv.add_child(my_hdr)
	var hdr_hbox := my_hdr.get_child(0) as HBoxContainer
	if hdr_hbox and hdr_hbox.get_child_count() >= 2:
		_lobby_player_tag_lbl = hdr_hbox.get_child(1) as Label

	# Upper split: Interactive 360-drag 3D Model (left) + Active Loadout & 5-Stat Bars (right)
	var upper_split := HBoxContainer.new()
	upper_split.add_theme_constant_override("separation", 8)
	lv.add_child(upper_split)

	_lobby_preview = _create_3d_preview_stage(true, Vector2(146, 156))
	_lobby_preview["frame"].size_flags_stretch_ratio = 0.48
	upper_split.add_child(_lobby_preview["frame"])

	var stat_col := VBoxContainer.new()
	stat_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_col.size_flags_stretch_ratio = 0.52
	stat_col.add_theme_constant_override("separation", 4)
	upper_split.add_child(stat_col)

	var chip_panel := _make_sub_panel(COL_GOLD)
	stat_col.add_child(chip_panel)
	var chip_v := VBoxContainer.new()
	chip_v.add_theme_constant_override("separation", 2)
	chip_panel.add_child(chip_v)

	_lobby_loadout_lbl = Label.new()
	_lobby_loadout_lbl.text = "격투가 + 이글 화염 주먹"
	_lobby_loadout_lbl.clip_text = true
	_lobby_loadout_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lobby_loadout_lbl.add_theme_font_size_override("font_size", 12)
	_lobby_loadout_lbl.add_theme_color_override("font_color", COL_TEXT)
	chip_v.add_child(_lobby_loadout_lbl)

	_lobby_univ_lbl = Label.new()
	_lobby_univ_lbl.text = "★ [원피스] Z+C / Z+X / Z+XC"
	_lobby_univ_lbl.clip_text = true
	_lobby_univ_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lobby_univ_lbl.add_theme_font_size_override("font_size", 10)
	_lobby_univ_lbl.add_theme_color_override("font_color", COL_GOLD)
	chip_v.add_child(_lobby_univ_lbl)

	var stat_box := _make_sub_panel(COL_BORDER)
	stat_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stat_col.add_child(stat_box)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	stat_box.add_child(sv)

	_lobby_stat_bars.clear()
	_lobby_stat_vals.clear()
	for sd in [
		["str", "STR", Color(0.98, 0.36, 0.30)],
		["tec", "TEC", Color(0.28, 0.82, 1.0)],
		["spd", "SPD", Color(0.26, 0.92, 0.52)],
		["jmp", "JMP", Color(1.0, 0.82, 0.24)],
		["def", "DEF", Color(0.74, 0.50, 1.0)],
	]:
		var key: String = sd[0]
		var srow := _make_slim_bar_row(sd[1], sd[2], 9, true, 32, true, 22)
		var bar: ProgressBar = srow["bar"]
		bar.max_value = 10
		sv.add_child(srow["container"])
		_lobby_stat_bars[key] = bar
		_lobby_stat_vals[key] = srow["val"]

	# Inline Class Style Row (F1~F4)
	var style_row := HBoxContainer.new()
	style_row.add_theme_constant_override("separation", 5)
	lv.add_child(style_row)
	_lobby_style_btns.clear()
	for s_id in [CharacterStyleData.StyleId.BRAWLER, CharacterStyleData.StyleId.SPY, CharacterStyleData.StyleId.ESPER, CharacterStyleData.StyleId.WIND_SAMURAI]:
		var cfg := CharacterStyleData.get_style_config(s_id)
		var sb := _make_card_btn(str(cfg["name"]), true)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.add_theme_font_size_override("font_size", 11)
		sb.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.apply_style(s_id, false)
				_refresh_lobby_loadout_display()
		)
		style_row.add_child(sb)
		_lobby_style_btns[s_id] = sb

	# Inline Universe Filter Row
	var univ_row := HBoxContainer.new()
	univ_row.add_theme_constant_override("separation", 4)
	lv.add_child(univ_row)
	_lobby_univ_btns.clear()
	for ut in [
		["전체", "전체"],
		["원피스", "원피스"],
		["나루토", "나루토"],
		["롤(LoL)", "롤"],
		["오리지널", "오리지널"],
	]:
		var u_key: String = ut[0]
		var ub := _make_card_btn(ut[1], true)
		ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ub.add_theme_font_size_override("font_size", 10)
		ub.pressed.connect(func() -> void:
			_lobby_active_univ = u_key
			_rebuild_lobby_accessory_grid()
			_refresh_lobby_loadout_display()
		)
		univ_row.add_child(ub)
		_lobby_univ_btns[u_key] = ub

	# Inline Scrollable 2-Column Accessory Selector (All 18 Accessories!)
	var l_acc_scroll := ScrollContainer.new()
	l_acc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_acc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(l_acc_scroll)

	_lobby_acc_grid = GridContainer.new()
	_lobby_acc_grid.columns = 2
	_lobby_acc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_acc_grid.add_theme_constant_override("h_separation", 5)
	_lobby_acc_grid.add_theme_constant_override("v_separation", 4)
	l_acc_scroll.add_child(_lobby_acc_grid)
	_rebuild_lobby_accessory_grid()

	# RIGHT/CENTER MAIN AREA: Switches cleanly between [일반 게임] Room List and [챌린지 · 연습장]
	var center_panel := _make_screen_panel(COL_BLUE)
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_stretch_ratio = 0.65
	mid_h.add_child(center_panel)

	var center_stack := VBoxContainer.new()
	center_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_stack.add_theme_constant_override("separation", 0)
	center_panel.add_child(center_stack)

	# --- TAB A: NORMAL GAME (Room List + Filters + Online 4-Char Code Bar) ---
	_lobby_normal_container = VBoxContainer.new()
	_lobby_normal_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lobby_normal_container.add_theme_constant_override("separation", 7)
	center_stack.add_child(_lobby_normal_container)

	_lobby_normal_container.add_child(_make_panel_header_strip("일반 게임  |  대전 방 목록", "ROOM LIST", COL_BLUE))

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	_lobby_normal_container.add_child(filter_row)

	var filter_hint := Label.new()
	filter_hint.text = "모드 필터:"
	filter_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_hint.add_theme_font_size_override("font_size", 12)
	filter_hint.add_theme_color_override("font_color", COL_SUBTEXT)
	filter_row.add_child(filter_hint)

	for f_name in ["전체", "1:1 듀얼", "4인 난투", "2:2 팀전"]:
		var fb := _make_card_btn(f_name, true)
		fb.pressed.connect(func() -> void:
			_lobby_active_filter = f_name
			_rebuild_lobby_room_list()
		)
		filter_row.add_child(fb)
		_lobby_filter_btns[f_name] = fb

	# Table Column Header Strip
	var tbl_hdr_panel := PanelContainer.new()
	var th_st := StyleBoxFlat.new()
	th_st.bg_color = Color(0.08, 0.12, 0.22, 0.98)
	th_st.border_color = Color(0.38, 0.58, 0.88, 0.65)
	th_st.border_width_bottom = 1
	th_st.set_corner_radius_all(6)
	th_st.content_margin_left = 10
	th_st.content_margin_right = 10
	th_st.content_margin_top = 4
	th_st.content_margin_bottom = 4
	tbl_hdr_panel.add_theme_stylebox_override("panel", th_st)
	_lobby_normal_container.add_child(tbl_hdr_panel)

	var th_h := HBoxContainer.new()
	th_h.add_theme_constant_override("separation", 8)
	tbl_hdr_panel.add_child(th_h)
	_add_table_hdr_lbl(th_h, "No.", 46, HORIZONTAL_ALIGNMENT_CENTER)
	_add_table_hdr_lbl(th_h, "방 제목 (클릭하여 즉시 입장)", 0, HORIZONTAL_ALIGNMENT_LEFT, true)
	_add_table_hdr_lbl(th_h, "모드", 86, HORIZONTAL_ALIGNMENT_CENTER)
	_add_table_hdr_lbl(th_h, "스테이지", 104, HORIZONTAL_ALIGNMENT_CENTER)
	_add_table_hdr_lbl(th_h, "인원", 46, HORIZONTAL_ALIGNMENT_CENTER)
	_add_table_hdr_lbl(th_h, "상태", 64, HORIZONTAL_ALIGNMENT_CENTER)

	var room_scroll := ScrollContainer.new()
	room_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lobby_normal_container.add_child(room_scroll)

	_lobby_room_list_vbox = VBoxContainer.new()
	_lobby_room_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_room_list_vbox.add_theme_constant_override("separation", 5)
	room_scroll.add_child(_lobby_room_list_vbox)
	_rebuild_lobby_room_list()

	# Quick 4-Char Online Room Code Join Bar
	var code_bar := _make_sub_panel(COL_CYAN)
	_lobby_normal_container.add_child(code_bar)
	var code_h := HBoxContainer.new()
	code_h.add_theme_constant_override("separation", 8)
	code_bar.add_child(code_h)

	var code_lbl := Label.new()
	code_lbl.text = "온라인 방코드 빠른 참가:"
	code_lbl.add_theme_font_size_override("font_size", 12)
	code_lbl.add_theme_color_override("font_color", COL_CYAN)
	code_h.add_child(code_lbl)

	_lobby_code_edit = LineEdit.new()
	_lobby_code_edit.placeholder_text = "예: A7K2"
	_lobby_code_edit.max_length = 6
	_lobby_code_edit.custom_minimum_size = Vector2(100, 30)
	_lobby_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_h.add_child(_lobby_code_edit)

	var l_join_btn := _make_pill_btn("코드 입장", Color(0.18, 0.72, 0.42), true)
	l_join_btn.pressed.connect(func() -> void:
		var code := _lobby_code_edit.text.strip_edges().to_upper()
		if _net_code_edit:
			_net_code_edit.text = code
		if _main and _main.net and code.length() >= 4:
			var url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
			_main.net.join_room(url, code, _get_player_nickname())
		toggle_waiting_room()
	)
	code_h.add_child(l_join_btn)

	var l_host_btn := _make_pill_btn("온라인 방 생성", Color(0.16, 0.52, 0.94), true)
	l_host_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			var url := _net_url_edit.text if _net_url_edit else NetManager.DEFAULT_RELAY_URL
			_main.net.create_room(url, _get_player_nickname())
		toggle_waiting_room()
	)
	code_h.add_child(l_host_btn)

	# --- TAB B: CHALLENGE & TRAINING ARENA CONTAINER ---
	_lobby_challenge_container = VBoxContainer.new()
	_lobby_challenge_container.visible = false
	_lobby_challenge_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lobby_challenge_container.add_theme_constant_override("separation", 8)
	center_stack.add_child(_lobby_challenge_container)

	_lobby_challenge_container.add_child(_make_panel_header_strip("챌린지 · 연습장  |  훈련 및 보스 도전", "SOLO / CO-OP", COL_GOLD))

	var c_stage_row := HBoxContainer.new()
	c_stage_row.add_theme_constant_override("separation", 6)
	_lobby_challenge_container.add_child(c_stage_row)

	var c_stage_lbl := Label.new()
	c_stage_lbl.text = "도전 스테이지 선택:"
	c_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_stage_lbl.add_theme_font_size_override("font_size", 12)
	c_stage_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	c_stage_row.add_child(c_stage_lbl)

	_lobby_chal_stage_btns.clear()
	for st_id in [ArenaBuilder.StageId.SKY_ARENA, ArenaBuilder.StageId.ROOFTOP_RING]:
		var sb := _make_card_btn(_short_stage_name(st_id), true)
		sb.pressed.connect(func() -> void:
			_lobby_challenge_stage = st_id
			_refresh_challenge_stage_btns()
		)
		c_stage_row.add_child(sb)
		_lobby_chal_stage_btns[st_id] = sb
	_refresh_challenge_stage_btns()

	var chal_scroll := ScrollContainer.new()
	chal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lobby_challenge_container.add_child(chal_scroll)

	var chal_vbox := VBoxContainer.new()
	chal_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chal_vbox.add_theme_constant_override("separation", 10)
	chal_scroll.add_child(chal_vbox)

	chal_vbox.add_child(_make_challenge_card(
		"연습장  (자유 훈련 모드)",
		"[연습모드 · 무한 MP]",
		"무한 MP · 연습 샌드백(대기/가드/반격 전환) · [내 정보]에서 고른 19종 액세서리 & Q각성 자유 테스트!",
		COL_GREEN,
		"연습장 입장",
		func() -> void:
			if _main:
				_main.selected_stage = _lobby_challenge_stage
				close_all_modals()
				_main.start_mode(MainGame.GameMode.HQ_TRAINING),
		"대기방 설정",
		func() -> void:
			if _main:
				_main.current_mode = MainGame.GameMode.HQ_TRAINING
				_main.selected_stage = _lobby_challenge_stage
			_room_selected_title = "[연습장] 자유 훈련 모드"
			toggle_waiting_room()
	))

	chal_vbox.add_child(_make_challenge_card(
		"챌린지 : 3-WAVE 보스 러시",
		"[3-WAVE BOSS]",
		"WAVE 1 수련생 → WAVE 2 뇌전 암부×밀짚 해적 → FINAL BOSS 백수 카이도우 (HP 230 · 청룡 각성) 연속 토벌!",
		COL_GOLD,
		"챌린지 시작",
		func() -> void:
			if _main:
				_main.selected_stage = _lobby_challenge_stage
				close_all_modals()
				_main.start_mode(MainGame.GameMode.CHALLENGE),
		"대기방 설정",
		func() -> void:
			if _main:
				_main.current_mode = MainGame.GameMode.CHALLENGE
				_main.selected_stage = _lobby_challenge_stage
			_room_selected_title = "[챌린지] 3-WAVE 보스 러시"
			toggle_waiting_room()
	))

	chal_vbox.add_child(_make_challenge_card(
		"챌린지 : 네온 옥상 링아웃 서바이벌",
		"[고난도 · 옥상 아레나]",
		"좁은 네온 타워 옥상 무대에서 3-WAVE 보스 군단과 스릴 넘치는 초고속 링아웃 승부!",
		COL_CRIMSON,
		"옥상 챌린지 시작",
		func() -> void:
			if _main:
				_main.selected_stage = ArenaBuilder.StageId.ROOFTOP_RING
				close_all_modals()
				_main.start_mode(MainGame.GameMode.CHALLENGE),
		"",
		Callable()
	))

	# --- BOTTOM AREA: Persistent-Cursor Lobby Chat + Arcade Action Buttons ---
	var bot_h := HBoxContainer.new()
	bot_h.custom_minimum_size = Vector2(0, 136)
	bot_h.add_theme_constant_override("separation", 12)
	root_v.add_child(bot_h)

	var chat_panel := _make_screen_panel(COL_BORDER)
	chat_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_panel.size_flags_stretch_ratio = 0.65
	bot_h.add_child(chat_panel)

	var chat_v := VBoxContainer.new()
	chat_v.add_theme_constant_override("separation", 4)
	chat_panel.add_child(chat_v)

	var ch_hdr := Label.new()
	ch_hdr.text = "로비 채팅  |  CH-01 전체 채팅  (Enter 연속 입력 유지)"
	ch_hdr.add_theme_font_size_override("font_size", 11)
	ch_hdr.add_theme_color_override("font_color", COL_CYAN)
	chat_v.add_child(ch_hdr)

	_lobby_chat_scroll = ScrollContainer.new()
	_lobby_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lobby_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_v.add_child(_lobby_chat_scroll)

	_lobby_chat_vbox = VBoxContainer.new()
	_lobby_chat_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_chat_vbox.add_theme_constant_override("separation", 2)
	_lobby_chat_scroll.add_child(_lobby_chat_vbox)

	var chat_in_row := HBoxContainer.new()
	chat_in_row.add_theme_constant_override("separation", 6)
	chat_v.add_child(chat_in_row)

	_lobby_chat_edit = LineEdit.new()
	_lobby_chat_edit.placeholder_text = "로비 채팅 메시지를 입력하고 Enter를 누르세요..."
	_lobby_chat_edit.keep_editing_on_text_submit = true
	_lobby_chat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_chat_edit.text_submitted.connect(_on_lobby_chat_submitted)
	chat_in_row.add_child(_lobby_chat_edit)

	var send_btn := _make_pill_btn("전송", Color(0.20, 0.48, 0.88), false)
	send_btn.pressed.connect(func() -> void: _on_lobby_chat_submitted(_lobby_chat_edit.text))
	chat_in_row.add_child(send_btn)

	_append_chat_line(_lobby_chat_vbox, _lobby_chat_scroll, "[시스템]", "EMPED ALL-STAR ARENA 로비에 오신 것을 환영합니다!", COL_GOLD)
	_append_chat_line(_lobby_chat_vbox, _lobby_chat_scroll, "[안내]", "왼쪽 [내 정보]에서 클래스·19종 액세서리를 바로 교체하고, [챌린지 · 연습장] 탭에서 연습장/보스전에 입장하세요!", COL_CYAN)
	_append_chat_line(_lobby_chat_vbox, _lobby_chat_scroll, "[에이스]", "4인 올스타 난투 하실 분 [002] 방 클릭해서 바로 입장하세요!", COL_TEXT)

	# Arcade Action Buttons Column
	var cta_col := VBoxContainer.new()
	cta_col.custom_minimum_size = Vector2(268, 0)
	cta_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cta_col.size_flags_stretch_ratio = 0.35
	cta_col.add_theme_constant_override("separation", 8)
	bot_h.add_child(cta_col)

	_lobby_quick_btn = _make_pill_btn("⚡ 빠른 대전  (QUICK START)", COL_ORANGE, true)
	_lobby_quick_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lobby_quick_btn.add_theme_font_size_override("font_size", 17)
	_lobby_quick_btn.pressed.connect(func() -> void:
		if _main:
			var target := MainGame.GameMode.CHALLENGE if _lobby_main_tab == "challenge" else _main.current_mode
			if _lobby_main_tab == "normal" and target in [MainGame.GameMode.HQ_TRAINING, MainGame.GameMode.CHALLENGE]:
				target = MainGame.GameMode.DUEL_1V1
			if _lobby_main_tab == "challenge":
				_main.selected_stage = _lobby_challenge_stage
			close_all_modals()
			_main.start_mode(target)
	)
	cta_col.add_child(_lobby_quick_btn)

	var create_btn := _make_pill_btn("＋ 방 만들기  (CREATE ROOM)", COL_BLUE, true)
	create_btn.custom_minimum_size = Vector2(0, 48)
	create_btn.add_theme_font_size_override("font_size", 15)
	create_btn.pressed.connect(toggle_waiting_room)
	cta_col.add_child(create_btn)

func set_lobby_main_tab(tab_key: String) -> void:
	_lobby_main_tab = tab_key
	var is_chal := (tab_key == "challenge")
	if _lobby_normal_container:
		_lobby_normal_container.visible = not is_chal
	if _lobby_challenge_container:
		_lobby_challenge_container.visible = is_chal
	if _lobby_tab_normal_btn:
		_style_nav_tab_btn(_lobby_tab_normal_btn, not is_chal, COL_CYAN)
	if _lobby_tab_challenge_btn:
		_style_nav_tab_btn(_lobby_tab_challenge_btn, is_chal, COL_GOLD)
	if _lobby_quick_btn:
		_lobby_quick_btn.text = "🏆 보스 챌린지 시작" if is_chal else "⚡ 빠른 대전  (QUICK START)"

func _refresh_challenge_stage_btns() -> void:
	for st_id in _lobby_chal_stage_btns.keys():
		_set_card_btn_active(_lobby_chal_stage_btns[st_id], st_id == _lobby_challenge_stage, COL_GOLD)

func _make_challenge_card(title_txt: String, badge_txt: String, desc_txt: String, accent: Color, primary_lbl: String, primary_cb: Callable, secondary_lbl: String, secondary_cb: Callable) -> PanelContainer:
	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.15, 0.21, 0.34, 0.98)
	st.border_color = accent
	st.border_width_left = 6
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.set_corner_radius_all(9)
	st.set_content_margin_all(11)
	card.add_theme_stylebox_override("panel", st)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 4)
	row.add_child(left_v)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	left_v.add_child(top_h)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", 15)
	t_lbl.add_theme_color_override("font_color", COL_TEXT)
	top_h.add_child(t_lbl)

	var badge := Label.new()
	badge.text = badge_txt
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", accent.lightened(0.25))
	top_h.add_child(badge)

	var d_lbl := Label.new()
	d_lbl.text = desc_txt
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	left_v.add_child(d_lbl)

	var btn_col := VBoxContainer.new()
	btn_col.custom_minimum_size = Vector2(142, 0)
	btn_col.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_col.add_theme_constant_override("separation", 5)
	row.add_child(btn_col)

	var p_btn := _make_pill_btn(primary_lbl, accent.darkened(0.12), true)
	p_btn.pressed.connect(primary_cb)
	btn_col.add_child(p_btn)

	if secondary_lbl != "" and secondary_cb.is_valid():
		var s_btn := _make_compact_pill_btn(secondary_lbl, Color(0.24, 0.34, 0.52))
		s_btn.pressed.connect(secondary_cb)
		btn_col.add_child(s_btn)

	return card

func _rebuild_lobby_accessory_grid() -> void:
	if _lobby_acc_grid == null:
		return
	for c in _lobby_acc_grid.get_children():
		c.queue_free()
	_lobby_acc_btns.clear()

	var ids := CharacterStyleData.get_accessories_by_universe(_lobby_active_univ)
	for a_id in ids:
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		var btn := _make_card_btn(str(acfg.get("name", "")), true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 30)
		btn.clip_text = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.equip_accessory(a_id)
				_refresh_lobby_loadout_display()
		)
		_lobby_acc_grid.add_child(btn)
		_lobby_acc_btns[a_id] = btn

func _add_table_hdr_lbl(parent: HBoxContainer, txt: String, min_w: int, align: HorizontalAlignment, expand: bool = false) -> void:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size = Vector2(min_w, 0)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", COL_SUBTEXT)
	parent.add_child(l)

func _rebuild_lobby_room_list() -> void:
	if _lobby_room_list_vbox == null:
		return
	for f_key in _lobby_filter_btns.keys():
		_set_card_btn_active(_lobby_filter_btns[f_key], f_key == _lobby_active_filter, COL_CYAN)
	for c in _lobby_room_list_vbox.get_children():
		c.queue_free()

	for r in PRESET_ROOMS:
		var m_tag := str(r["mode_tag"])
		if _lobby_active_filter != "전체" and m_tag != _lobby_active_filter:
			continue
		var accent: Color = r["accent"]
		var row_btn := Button.new()
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_btn.custom_minimum_size = Vector2(0, 44)
		row_btn.focus_mode = Control.FOCUS_ALL
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.145, 0.205, 0.335, 0.98)
		st.border_color = accent
		st.border_width_left = 6
		st.border_width_top = 1
		st.border_width_right = 1
		st.border_width_bottom = 2
		st.set_corner_radius_all(8)
		var hov := st.duplicate()
		hov.bg_color = Color(0.205, 0.285, 0.445, 0.99)
		var prs := st.duplicate()
		prs.bg_color = Color(accent.r * 0.35 + 0.08, accent.g * 0.35 + 0.10, accent.b * 0.35 + 0.16, 0.99)
		row_btn.add_theme_stylebox_override("normal", st)
		row_btn.add_theme_stylebox_override("hover", hov)
		row_btn.add_theme_stylebox_override("pressed", prs)

		var rh := HBoxContainer.new()
		rh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rh.offset_left = 10
		rh.offset_right = -10
		rh.add_theme_constant_override("separation", 8)
		rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(rh)

		var no_lbl := Label.new()
		no_lbl.text = "[%s]" % str(r["no"])
		no_lbl.custom_minimum_size = Vector2(46, 0)
		no_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		no_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		no_lbl.add_theme_font_size_override("font_size", 12)
		no_lbl.add_theme_color_override("font_color", COL_GOLD)
		rh.add_child(no_lbl)

		var t_lbl := Label.new()
		t_lbl.text = str(r["title"])
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t_lbl.clip_text = true
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_lbl.add_theme_font_size_override("font_size", 13)
		t_lbl.add_theme_color_override("font_color", COL_TEXT)
		rh.add_child(t_lbl)

		var m_lbl := Label.new()
		m_lbl.text = m_tag
		m_lbl.custom_minimum_size = Vector2(86, 0)
		m_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		m_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_lbl.add_theme_font_size_override("font_size", 12)
		m_lbl.add_theme_color_override("font_color", accent.lightened(0.28))
		rh.add_child(m_lbl)

		var st_lbl := Label.new()
		st_lbl.text = _short_stage_name(r["stage"])
		st_lbl.custom_minimum_size = Vector2(104, 0)
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st_lbl.add_theme_font_size_override("font_size", 11)
		st_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
		rh.add_child(st_lbl)

		var p_lbl := Label.new()
		p_lbl.text = str(r["players"])
		p_lbl.custom_minimum_size = Vector2(46, 0)
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p_lbl.add_theme_font_size_override("font_size", 12)
		p_lbl.add_theme_color_override("font_color", COL_TEXT)
		rh.add_child(p_lbl)

		var s_lbl := Label.new()
		s_lbl.text = str(r["status"])
		s_lbl.custom_minimum_size = Vector2(64, 0)
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s_lbl.add_theme_font_size_override("font_size", 11)
		s_lbl.add_theme_color_override("font_color", COL_GREEN)
		rh.add_child(s_lbl)

		row_btn.pressed.connect(func() -> void:
			if _main:
				_main.current_mode = r["mode"]
				_main.selected_stage = r["stage"]
			_room_selected_title = "[%s] %s" % [str(r["no"]), str(r["title"])]
			toggle_waiting_room()
		)
		_lobby_room_list_vbox.add_child(row_btn)

func _on_lobby_chat_submitted(raw_text: String) -> void:
	var txt := raw_text.strip_edges()
	if txt != "":
		_lobby_chat_edit.text = ""
		_append_chat_line(_lobby_chat_vbox, _lobby_chat_scroll, "[%s]" % _get_player_nickname(), txt, COL_TEXT)
	if _lobby_chat_edit:
		_lobby_chat_edit.call_deferred("grab_focus")
		_lobby_chat_edit.call_deferred("set_caret_column", _lobby_chat_edit.text.length())

func _append_chat_line(vbox: VBoxContainer, scroll: ScrollContainer, sender: String, msg: String, col: Color) -> void:
	if vbox == null:
		return
	var lbl := Label.new()
	lbl.text = "%s %s" % [sender, msg]
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col)
	vbox.add_child(lbl)
	while vbox.get_child_count() > 40:
		vbox.get_child(0).queue_free()
	if scroll:
		scroll.call_deferred("set_v_scroll", 999999)

func _refresh_lobby_loadout_display() -> void:
	if not is_instance_valid(_player) or _lobby_loadout_lbl == null:
		return
	var s_name := str(_player.style_cfg.get("name", "격투가"))
	var a_name := str(_player.accessory_cfg.get("name", "이글 화염 주먹"))
	var a_univ := str(_player.accessory_cfg.get("universe", "원피스"))
	var a_col: Color = _player.accessory_cfg.get("color", COL_GOLD)
	var awk_info := CharacterStyleData.get_awakening_info(_player.accessory_id)
	var awk_title := str(awk_info.get("title", "각성"))
	_lobby_loadout_lbl.text = "%s  +  %s" % [s_name, a_name]
	_lobby_univ_lbl.text = "★ [%s] Q각성: %s" % [a_univ, awk_title]
	_lobby_univ_lbl.add_theme_color_override("font_color", a_col.lightened(0.28))
	if _lobby_player_tag_lbl:
		_lobby_player_tag_lbl.text = "1P · %s" % _get_player_nickname()

	var eff := _player.get_effective_stats()
	for key in _lobby_stat_bars.keys():
		var v: int = int(eff[key])
		_lobby_stat_bars[key].value = v
		_lobby_stat_vals[key].text = "%d" % v

	for s_id in _lobby_style_btns.keys():
		var cfg := CharacterStyleData.get_style_config(s_id)
		_set_card_btn_active(_lobby_style_btns[s_id], s_id == _player.style_id, cfg.get("color", COL_CYAN))
	for u_key in _lobby_univ_btns.keys():
		_set_card_btn_active(_lobby_univ_btns[u_key], u_key == _lobby_active_univ, _universe_color(u_key))
	for a_id in _lobby_acc_btns.keys():
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		_set_card_btn_active(_lobby_acc_btns[a_id], a_id == _player.accessory_id, acfg.get("color", COL_GOLD), true)

	_sync_preview_rig(_lobby_preview)

func _refresh_lobby_overlay() -> void:
	if _lobby_overlay == null:
		return
	_refresh_lobby_loadout_display()

# ==============================================================================
# SCREEN 2: FULL-SCREEN GETAMPED RED/BLUE WAITING ROOM (_room_overlay)
# ==============================================================================

func _build_waiting_room_screen(parent: Control) -> void:
	_room_overlay = ColorRect.new()
	_room_overlay.name = "WaitingRoomScreen"
	_room_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room_overlay.color = COL_BG_SCREEN
	_room_overlay.visible = false
	parent.add_child(_room_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_room_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	margin.add_child(root_v)

	# --- TOP BAR: Back-to-Lobby + Room Title + Online 4-Char Code Banner & Copy ---
	var top_bar := _make_header_bar_panel(COL_BLUE)
	root_v.add_child(top_bar)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 10)
	top_bar.add_child(hdr_h)

	var back_btn := _make_pill_btn("◀ 로비로", Color(0.22, 0.30, 0.46), true)
	back_btn.pressed.connect(show_lobby)
	hdr_h.add_child(back_btn)

	_room_title_lbl = Label.new()
	_room_title_lbl.text = _room_selected_title
	_room_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_title_lbl.clip_text = true
	_room_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_title_lbl.add_theme_font_size_override("font_size", 17)
	_room_title_lbl.add_theme_color_override("font_color", COL_GOLD)
	hdr_h.add_child(_room_title_lbl)

	# Online 4-Char Room Code Banner
	_net_code_box = PanelContainer.new()
	var cb_st := StyleBoxFlat.new()
	cb_st.bg_color = Color(0.14, 0.11, 0.04, 0.92)
	cb_st.border_color = COL_GOLD
	cb_st.set_border_width_all(2)
	cb_st.set_corner_radius_all(8)
	cb_st.content_margin_left = 10
	cb_st.content_margin_right = 8
	cb_st.content_margin_top = 4
	cb_st.content_margin_bottom = 4
	_net_code_box.add_theme_stylebox_override("panel", cb_st)
	hdr_h.add_child(_net_code_box)

	var cb_h := HBoxContainer.new()
	cb_h.add_theme_constant_override("separation", 8)
	_net_code_box.add_child(cb_h)

	_net_code_display = Label.new()
	_net_code_display.text = "방 코드: OFFLINE"
	_net_code_display.add_theme_font_size_override("font_size", 13)
	_net_code_display.add_theme_color_override("font_color", COL_GOLD)
	cb_h.add_child(_net_code_display)

	_net_copy_btn = _make_compact_pill_btn("초대 링크 복사", Color(0.86, 0.56, 0.12))
	_net_copy_btn.visible = false
	_net_copy_btn.pressed.connect(func() -> void:
		if _main and _main.net and _main.net.room_code != "":
			var share_url := NetManager.build_share_url(_main.net.room_code, _net_url_edit.text)
			DisplayServer.clipboard_set(share_url)
			_net_status_lbl.text = "초대 링크 복사 완료! 친구에게 붙여넣기 하세요."
	)
	cb_h.add_child(_net_copy_btn)

	var close_btn := _make_pill_btn("✕ 닫기", Color(0.32, 0.36, 0.48), true)
	close_btn.pressed.connect(close_all_modals)
	hdr_h.add_child(close_btn)

	# --- MAIN GETAMPED 2-COLUMN BODY (Left = 3D Podiums + Gear + Chat | Right = Map Card + Rules + Start) ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	root_v.add_child(cols)

	# === LEFT / CENTER COLUMN: LIVE 3D PODIUM STAGE + QUICK GEAR BAR + ROOM CHAT ===
	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.size_flags_stretch_ratio = 0.66
	center_col.add_theme_constant_override("separation", 7)
	cols.add_child(center_col)

	_room_summary_lbl = Label.new()
	_room_summary_lbl.clip_text = true
	_room_summary_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_summary_lbl.add_theme_font_size_override("font_size", 12)
	_room_summary_lbl.add_theme_color_override("font_color", COL_CYAN)
	center_col.add_child(_room_summary_lbl)

	# 1) LIVE 3D PODIUM STAGE + 4 TRANSPARENT SLOT OVERLAYS
	_room_3d_stage = _create_waiting_room_3d_stage()
	var stage_frame: PanelContainer = _room_3d_stage["frame"]
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_frame.size_flags_stretch_ratio = 0.62
	center_col.add_child(stage_frame)

	var stage_overlay_box: Control = _room_3d_stage["overlay_box"]
	var stage_hud_margin := MarginContainer.new()
	stage_hud_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_hud_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_hud_margin.add_theme_constant_override("margin_left", 8)
	stage_hud_margin.add_theme_constant_override("margin_right", 8)
	stage_hud_margin.add_theme_constant_override("margin_top", 6)
	stage_hud_margin.add_theme_constant_override("margin_bottom", 6)
	stage_overlay_box.add_child(stage_hud_margin)

	var stage_hud_v := VBoxContainer.new()
	stage_hud_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_hud_v.add_theme_constant_override("separation", 4)
	stage_hud_margin.add_child(stage_hud_v)

	# Top Team / Side Strip with VS badge
	var vs_strip := HBoxContainer.new()
	vs_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_strip.add_theme_constant_override("separation", 8)
	stage_hud_v.add_child(vs_strip)

	_room_left_team_hdr = _make_team_banner_label("BLUE TEAM", COL_BLUE)
	_room_left_team_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_left_team_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_strip.add_child(_room_left_team_hdr)

	var vs_chip := PanelContainer.new()
	vs_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs_st := StyleBoxFlat.new()
	vs_st.bg_color = Color(0.18, 0.12, 0.03, 0.92)
	vs_st.border_color = COL_GOLD
	vs_st.set_border_width_all(1)
	vs_st.set_corner_radius_all(6)
	vs_st.skew = Vector2(-0.14, 0.0)
	vs_st.content_margin_left = 8
	vs_st.content_margin_right = 8
	vs_st.content_margin_top = 1
	vs_st.content_margin_bottom = 1
	vs_chip.add_theme_stylebox_override("panel", vs_st)
	vs_strip.add_child(vs_chip)

	var vs_lbl := Label.new()
	vs_lbl.text = "VS"
	vs_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_lbl.add_theme_font_size_override("font_size", 11)
	vs_lbl.add_theme_color_override("font_color", COL_GOLD)
	vs_chip.add_child(vs_lbl)

	_room_right_team_hdr = _make_team_banner_label("RED TEAM", COL_CRIMSON)
	_room_right_team_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_right_team_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_strip.add_child(_room_right_team_hdr)

	# 4-Column Overlay Cards over the 4 3D Podiums
	var slots_row := HBoxContainer.new()
	slots_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_row.add_theme_constant_override("separation", 6)
	stage_hud_v.add_child(slots_row)

	_room_slot_cards.clear()
	for idx in 4:
		var slot_card := _make_player_slot_card(idx)
		slots_row.add_child(slot_card["panel"])
		_room_slot_cards.append(slot_card)

	# 2) IN-ROOM QUICK GEAR BAR (Swap Style & Accessory Live on Pedestal #1)
	var gear_bar := _make_sub_panel(COL_GOLD)
	center_col.add_child(gear_bar)

	var gear_h := HBoxContainer.new()
	gear_h.add_theme_constant_override("separation", 6)
	gear_bar.add_child(gear_h)

	var gear_hdr := Label.new()
	gear_hdr.text = "내 장비"
	gear_hdr.add_theme_font_size_override("font_size", 12)
	gear_hdr.add_theme_color_override("font_color", COL_GOLD)
	gear_h.add_child(gear_hdr)

	var st_prev := _make_compact_pill_btn("◀", Color(0.22, 0.30, 0.46))
	st_prev.pressed.connect(func() -> void: _cycle_player_style(-1))
	gear_h.add_child(st_prev)

	_room_quick_style_lbl = Label.new()
	_room_quick_style_lbl.text = "격투가"
	_room_quick_style_lbl.custom_minimum_size = Vector2(76, 0)
	_room_quick_style_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_quick_style_lbl.clip_text = true
	_room_quick_style_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_quick_style_lbl.add_theme_font_size_override("font_size", 12)
	_room_quick_style_lbl.add_theme_color_override("font_color", COL_CYAN)
	gear_h.add_child(_room_quick_style_lbl)

	var st_next := _make_compact_pill_btn("▶", Color(0.22, 0.30, 0.46))
	st_next.pressed.connect(func() -> void: _cycle_player_style(1))
	gear_h.add_child(st_next)

	var acc_prev := _make_compact_pill_btn("◀", Color(0.22, 0.30, 0.46))
	acc_prev.pressed.connect(func() -> void: _cycle_player_accessory(-1))
	gear_h.add_child(acc_prev)

	_room_quick_acc_lbl = Label.new()
	_room_quick_acc_lbl.text = "이글 화염 주먹"
	_room_quick_acc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_quick_acc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_quick_acc_lbl.clip_text = true
	_room_quick_acc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_quick_acc_lbl.add_theme_font_size_override("font_size", 12)
	_room_quick_acc_lbl.add_theme_color_override("font_color", COL_TEXT)
	gear_h.add_child(_room_quick_acc_lbl)

	var acc_next := _make_compact_pill_btn("▶", Color(0.22, 0.30, 0.46))
	acc_next.pressed.connect(func() -> void: _cycle_player_accessory(1))
	gear_h.add_child(acc_next)

	var lobby_gear_btn := _make_compact_pill_btn("로비 전체장비", Color(0.22, 0.44, 0.78))
	lobby_gear_btn.pressed.connect(show_lobby)
	gear_h.add_child(lobby_gear_btn)

	# 3) ROOM CHAT + GETAMPED QUICK MACROS
	var rchat_panel := _make_screen_panel(COL_BORDER)
	rchat_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rchat_panel.size_flags_stretch_ratio = 0.34
	rchat_panel.custom_minimum_size = Vector2(0, 112)
	center_col.add_child(rchat_panel)

	var rcv := VBoxContainer.new()
	rcv.add_theme_constant_override("separation", 4)
	rchat_panel.add_child(rcv)

	var rch_top := HBoxContainer.new()
	rch_top.add_theme_constant_override("separation", 5)
	rcv.add_child(rch_top)

	var rch_lbl := Label.new()
	rch_lbl.text = "대기방 채팅"
	rch_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rch_lbl.add_theme_font_size_override("font_size", 11)
	rch_lbl.add_theme_color_override("font_color", COL_CYAN)
	rch_top.add_child(rch_lbl)

	for macro in ["레디!", "고고!", "팀전ㄱㄱ", "한판더!"]:
		var m_btn := _make_compact_pill_btn(macro, Color(0.16, 0.22, 0.34))
		m_btn.pressed.connect(func() -> void: _on_room_chat_submitted(macro))
		rch_top.add_child(m_btn)

	_room_chat_scroll = ScrollContainer.new()
	_room_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rcv.add_child(_room_chat_scroll)

	_room_chat_vbox = VBoxContainer.new()
	_room_chat_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_chat_vbox.add_theme_constant_override("separation", 2)
	_room_chat_scroll.add_child(_room_chat_vbox)

	var rc_in := HBoxContainer.new()
	rc_in.add_theme_constant_override("separation", 6)
	rcv.add_child(rc_in)

	_room_chat_edit = LineEdit.new()
	_room_chat_edit.placeholder_text = "대기방 채팅 입력..."
	_room_chat_edit.keep_editing_on_text_submit = true
	_room_chat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_chat_edit.text_submitted.connect(_on_room_chat_submitted)
	rc_in.add_child(_room_chat_edit)

	var rc_send := _make_compact_pill_btn("전송", Color(0.22, 0.48, 0.86))
	rc_send.pressed.connect(func() -> void: _on_room_chat_submitted(_room_chat_edit.text))
	rc_in.add_child(rc_send)

	_append_chat_line(_room_chat_vbox, _room_chat_scroll, "[안내]", "캐릭터를 드래그해 회전하고 GAME START! 를 누르세요.", COL_CYAN)

	# === RIGHT SIDEBAR: MAP THUMBNAIL + MODE & RULES + COMPACT ONLINE + GAME START CTA ===
	var right_panel := _make_screen_panel(COL_CYAN)
	right_panel.custom_minimum_size = Vector2(320, 0)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.34
	cols.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right_panel.add_child(rv)

	rv.add_child(_make_section_label("STAGE · 맵 선택"))
	_room_stage_preview_panel = _make_sub_panel(COL_GOLD)
	rv.add_child(_room_stage_preview_panel)

	var thumb_wrap := Control.new()
	thumb_wrap.custom_minimum_size = Vector2(0, 92)
	thumb_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_stage_preview_panel.add_child(thumb_wrap)

	_room_stage_thumb_rect = TextureRect.new()
	_room_stage_thumb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room_stage_thumb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_room_stage_thumb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_room_stage_thumb_rect.texture = _make_stage_thumb_texture(ArenaBuilder.StageId.SKY_ARENA)
	thumb_wrap.add_child(_room_stage_thumb_rect)

	var thumb_cap := PanelContainer.new()
	thumb_cap.anchor_left = 0.0
	thumb_cap.anchor_right = 1.0
	thumb_cap.anchor_top = 1.0
	thumb_cap.anchor_bottom = 1.0
	thumb_cap.offset_top = -24
	thumb_cap.offset_bottom = 0
	var tc_st := StyleBoxFlat.new()
	tc_st.bg_color = Color(0.04, 0.06, 0.12, 0.84)
	tc_st.content_margin_left = 8
	tc_st.content_margin_right = 8
	tc_st.content_margin_top = 2
	tc_st.content_margin_bottom = 2
	thumb_cap.add_theme_stylebox_override("panel", tc_st)
	thumb_wrap.add_child(thumb_cap)

	_room_stage_preview_lbl = Label.new()
	_room_stage_preview_lbl.text = "천공 콜로세움 — 구름 위 결투장"
	_room_stage_preview_lbl.clip_text = true
	_room_stage_preview_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_stage_preview_lbl.add_theme_font_size_override("font_size", 11)
	_room_stage_preview_lbl.add_theme_color_override("font_color", COL_GOLD)
	thumb_cap.add_child(_room_stage_preview_lbl)

	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 6)
	rv.add_child(st_row)
	for st_id in [ArenaBuilder.StageId.SKY_ARENA, ArenaBuilder.StageId.ROOFTOP_RING]:
		var btn := _make_card_btn(_short_stage_name(st_id), true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.selected_stage = st_id
				_refresh_room_overlay()
		)
		st_row.add_child(btn)
		_room_stage_btns[st_id] = btn

	rv.add_child(_make_section_label("MODE · 게임 모드"))
	var mode_grid := GridContainer.new()
	mode_grid.columns = 3
	mode_grid.add_theme_constant_override("h_separation", 5)
	mode_grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(mode_grid)
	var mode_defs := [
		[MainGame.GameMode.DUEL_1V1, "1:1 듀얼"],
		[MainGame.GameMode.FFA_4P, "4인 난투"],
		[MainGame.GameMode.TEAM_2V2, "2:2 팀전"],
		[MainGame.GameMode.CHALLENGE, "챌린지"],
		[MainGame.GameMode.HQ_TRAINING, "연습장"],
	]
	for md in mode_defs:
		var m_id: MainGame.GameMode = md[0]
		var btn := _make_card_btn(md[1], true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.current_mode = m_id
				_refresh_room_overlay()
		)
		mode_grid.add_child(btn)
		_room_mode_btns[m_id] = btn

	rv.add_child(_make_section_label("RULES · 스톡 & 아이템"))
	var rule_row := HBoxContainer.new()
	rule_row.add_theme_constant_override("separation", 4)
	rv.add_child(rule_row)
	for s_val in [1, 3, 5]:
		var btn := _make_card_btn("%d스톡" % s_val, true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if _main:
				_main.match_stocks = s_val
				_refresh_room_overlay()
		)
		rule_row.add_child(btn)
		_room_stock_btns[s_val] = btn
	_room_item_btn = _make_card_btn("아이템 ON", true)
	_room_item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_item_btn.pressed.connect(func() -> void:
		if _main:
			_main.items_enabled = not _main.items_enabled
			_refresh_room_overlay()
	)
	rule_row.add_child(_room_item_btn)

	# Compact Online Multiplay Box (collapsible URL settings)
	var net_box := _make_sub_panel(COL_CYAN)
	rv.add_child(net_box)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 4)
	net_box.add_child(nv)

	nv.add_child(_make_section_label("MULTI · 온라인 4자리 방코드"))

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 4)
	nv.add_child(name_row)

	_net_name_edit = LineEdit.new()
	_net_name_edit.text = "플레이어"
	_net_name_edit.placeholder_text = "닉네임"
	_net_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_name_edit.text_changed.connect(func(_t: String) -> void:
		_refresh_hud()
		_refresh_lobby_loadout_display()
		_refresh_room_overlay()
	)
	name_row.add_child(_net_name_edit)

	var host_btn := _make_compact_pill_btn("방 만들기", Color(0.16, 0.54, 0.94))
	host_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.create_room(_net_url_edit.text, _get_player_nickname())
	)
	name_row.add_child(host_btn)

	var adv_btn := _make_compact_pill_btn("서버⚙", Color(0.24, 0.30, 0.42))
	adv_btn.pressed.connect(func() -> void:
		if _room_net_adv_box:
			_room_net_adv_box.visible = not _room_net_adv_box.visible
	)
	name_row.add_child(adv_btn)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 4)
	nv.add_child(act_row)

	_net_code_edit = LineEdit.new()
	_net_code_edit.placeholder_text = "4자리코드"
	_net_code_edit.max_length = 6
	_net_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var q_room := NetManager.get_web_query_param("room").to_upper()
	if q_room != "":
		_net_code_edit.text = q_room
	act_row.add_child(_net_code_edit)

	var join_btn := _make_compact_pill_btn("참가", Color(0.20, 0.70, 0.42))
	join_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.join_room(_net_url_edit.text, _net_code_edit.text, _get_player_nickname())
	)
	act_row.add_child(join_btn)

	var disc_btn := _make_compact_pill_btn("끊기", Color(0.60, 0.24, 0.28))
	disc_btn.pressed.connect(func() -> void:
		if _main and _main.net:
			_main.net.disconnect_room()
	)
	act_row.add_child(disc_btn)

	_room_net_adv_box = VBoxContainer.new()
	_room_net_adv_box.visible = false
	_room_net_adv_box.add_theme_constant_override("separation", 4)
	nv.add_child(_room_net_adv_box)

	var adv_row := HBoxContainer.new()
	adv_row.add_theme_constant_override("separation", 4)
	_room_net_adv_box.add_child(adv_row)

	_net_url_edit = LineEdit.new()
	var q_relay := NetManager.get_web_query_param("relay")
	_net_url_edit.text = q_relay if q_relay != "" else NetManager.DEFAULT_RELAY_URL
	_net_url_edit.placeholder_text = "wss://emped-relay.onrender.com"
	_net_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	adv_row.add_child(_net_url_edit)

	var pub_btn := _make_compact_pill_btn("온라인", Color(0.18, 0.48, 0.84))
	pub_btn.pressed.connect(func() -> void: _net_url_edit.text = NetManager.PUBLIC_RELAY_URL)
	adv_row.add_child(pub_btn)

	var loc_btn := _make_compact_pill_btn("로컬", Color(0.28, 0.34, 0.46))
	loc_btn.pressed.connect(func() -> void: _net_url_edit.text = NetManager.LOCAL_RELAY_URL)
	adv_row.add_child(loc_btn)

	_net_status_lbl = Label.new()
	_net_status_lbl.text = "오프라인 (솔로 / AI 대전)"
	_net_status_lbl.clip_text = true
	_net_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_net_status_lbl.add_theme_font_size_override("font_size", 11)
	_net_status_lbl.add_theme_color_override("font_color", COL_CYAN)
	nv.add_child(_net_status_lbl)

	var right_spacer := Control.new()
	right_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(right_spacer)

	# GIANT GAME START CTA (always pinned at bottom-right!)
	_net_start_btn = _make_pill_btn("GAME START!  (전투 개시)", COL_ORANGE, true)
	_net_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_start_btn.custom_minimum_size = Vector2(0, 48)
	_net_start_btn.add_theme_font_size_override("font_size", 18)
	_net_start_btn.pressed.connect(func() -> void:
		if _main:
			if _main.net and _main.net.is_online() and not _main.net.is_host():
				return
			var target_m := _main.current_mode
			close_all_modals()
			_main.start_mode(target_m)
	)
	rv.add_child(_net_start_btn)

func _on_room_chat_submitted(raw_text: String) -> void:
	var txt := raw_text.strip_edges()
	if txt != "":
		_room_chat_edit.text = ""
		_append_chat_line(_room_chat_vbox, _room_chat_scroll, "[%s]" % _get_player_nickname(), txt, COL_TEXT)
	if _room_chat_edit:
		_room_chat_edit.call_deferred("grab_focus")
		_room_chat_edit.call_deferred("set_caret_column", _room_chat_edit.text.length())

func _make_team_banner_label(title: String, accent: Color) -> Label:
	var l := Label.new()
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", accent.lightened(0.24))
	return l

func _make_player_slot_card(idx: int) -> Dictionary:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.05, 0.10, 0.0)
	st.border_color = COL_BLUE if idx < 2 else COL_CRIMSON
	st.border_width_left = 1
	st.border_width_top = 2
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.set_corner_radius_all(8)
	st.set_content_margin_all(5)
	p.add_theme_stylebox_override("panel", st)

	var outer_v := VBoxContainer.new()
	outer_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_theme_constant_override("separation", 4)
	p.add_child(outer_v)

	# Top row: Slot tag badge + READY/HOST pill
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 4)
	outer_v.add_child(top)

	var badge_panel := PanelContainer.new()
	badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bst := StyleBoxFlat.new()
	bst.bg_color = COL_BLUE if idx < 2 else COL_CRIMSON
	bst.border_color = bst.bg_color.lightened(0.4)
	bst.set_border_width_all(1)
	bst.set_corner_radius_all(5)
	bst.skew = Vector2(-0.12, 0.0)
	bst.content_margin_left = 6
	bst.content_margin_right = 6
	bst.content_margin_top = 1
	bst.content_margin_bottom = 1
	badge_panel.add_theme_stylebox_override("panel", bst)
	top.add_child(badge_panel)

	var badge_lbl := Label.new()
	badge_lbl.text = "%dP" % (idx + 1)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl.add_theme_font_size_override("font_size", 10)
	badge_lbl.add_theme_color_override("font_color", Color.WHITE)
	badge_panel.add_child(badge_lbl)

	var team_lbl := Label.new()
	team_lbl.text = ""
	team_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	team_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	team_lbl.clip_text = true
	team_lbl.add_theme_font_size_override("font_size", 10)
	team_lbl.add_theme_color_override("font_color", COL_CYAN if idx < 2 else COL_CRIMSON)
	top.add_child(team_lbl)

	var ready_pill := PanelContainer.new()
	ready_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.10, 0.34, 0.20, 0.92)
	rst.border_color = COL_GREEN
	rst.set_border_width_all(1)
	rst.set_corner_radius_all(5)
	rst.content_margin_left = 6
	rst.content_margin_right = 6
	rst.content_margin_top = 1
	rst.content_margin_bottom = 1
	ready_pill.add_theme_stylebox_override("panel", rst)
	top.add_child(ready_pill)

	var ready_lbl := Label.new()
	ready_lbl.text = "READY"
	ready_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ready_lbl.add_theme_font_size_override("font_size", 9)
	ready_lbl.add_theme_color_override("font_color", COL_GREEN)
	ready_pill.add_child(ready_lbl)

	# Middle clear window over 3D fighter podium
	var open_mid := CenterContainer.new()
	open_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	open_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_child(open_mid)

	var open_hint_lbl := Label.new()
	open_hint_lbl.text = "+ 빈 슬롯"
	open_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	open_hint_lbl.visible = false
	open_hint_lbl.add_theme_font_size_override("font_size", 11)
	open_hint_lbl.add_theme_color_override("font_color", Color(0.55, 0.64, 0.78, 0.72))
	open_mid.add_child(open_hint_lbl)

	# Bottom compact dark glass nameplate
	var nameplate := PanelContainer.new()
	nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nst := StyleBoxFlat.new()
	nst.bg_color = Color(0.05, 0.08, 0.15, 0.88)
	nst.border_color = COL_BLUE if idx < 2 else COL_CRIMSON
	nst.border_width_top = 2
	nst.set_corner_radius_all(6)
	nst.content_margin_left = 6
	nst.content_margin_right = 6
	nst.content_margin_top = 3
	nst.content_margin_bottom = 3
	nameplate.add_theme_stylebox_override("panel", nst)
	outer_v.add_child(nameplate)

	var np_v := VBoxContainer.new()
	np_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np_v.add_theme_constant_override("separation", 1)
	nameplate.add_child(np_v)

	var name_lbl := Label.new()
	name_lbl.text = "대기 슬롯"
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", COL_TEXT)
	np_v.add_child(name_lbl)

	var loadout_lbl := Label.new()
	loadout_lbl.text = "격투가 + 이글 화염 주먹"
	loadout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_lbl.clip_text = true
	loadout_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	loadout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loadout_lbl.add_theme_font_size_override("font_size", 10)
	loadout_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	np_v.add_child(loadout_lbl)

	return {
		"panel": p,
		"style": st,
		"badge_style": bst,
		"badge_lbl": badge_lbl,
		"ready_style": rst,
		"team_lbl": team_lbl,
		"name_lbl": name_lbl,
		"ready_lbl": ready_lbl,
		"loadout_lbl": loadout_lbl,
		"open_hint_lbl": open_hint_lbl,
		"nameplate_style": nst,
	}

func _refresh_room_overlay() -> void:
	if _main == null or _room_overlay == null:
		return
	for m_id in _room_mode_btns.keys():
		_set_card_btn_active(_room_mode_btns[m_id], m_id == _main.current_mode, COL_CYAN)
	for st_id in _room_stage_btns.keys():
		_set_card_btn_active(_room_stage_btns[st_id], st_id == _main.selected_stage, COL_GOLD)
	for s_val in _room_stock_btns.keys():
		_set_card_btn_active(_room_stock_btns[s_val], s_val == _main.match_stocks, COL_GREEN)
	_room_item_btn.text = "아이템 ON" if _main.items_enabled else "아이템 OFF"
	_set_card_btn_active(_room_item_btn, _main.items_enabled, COL_GREEN)

	if _room_title_lbl:
		_room_title_lbl.text = _room_selected_title

	if _room_stage_thumb_rect:
		_room_stage_thumb_rect.texture = _make_stage_thumb_texture(_main.selected_stage)

	if _room_stage_preview_lbl:
		if _main.selected_stage == ArenaBuilder.StageId.SKY_ARENA:
			_room_stage_preview_lbl.text = "☁ 천공 콜로세움  —  구름 위 2.4배 결투장"
			_room_stage_preview_lbl.add_theme_color_override("font_color", COL_CYAN)
		else:
			_room_stage_preview_lbl.text = "🌆 네온 타워 옥상  —  초고속 링아웃 아레나"
			_room_stage_preview_lbl.add_theme_color_override("font_color", COL_ORANGE)

	var is_team := (_main.current_mode == MainGame.GameMode.TEAM_2V2)
	if _room_left_team_hdr and _room_right_team_hdr:
		if is_team:
			_room_left_team_hdr.text = "◆ BLUE TEAM"
			_room_right_team_hdr.text = "◆ RED TEAM"
		elif _main.current_mode == MainGame.GameMode.CHALLENGE:
			_room_left_team_hdr.text = "◆ 도전자"
			_room_right_team_hdr.text = "◆ 3-WAVE 보스"
		else:
			_room_left_team_hdr.text = "◆ 1P · 2P 포디움"
			_room_right_team_hdr.text = "◆ 3P · 4P 포디움"

	var roster_desc := ""
	match _main.current_mode:
		MainGame.GameMode.DUEL_1V1:
			roster_desc = "1:1 듀얼 — 기본 스타일 & 액세서리 진검승부!"
		MainGame.GameMode.FFA_4P:
			roster_desc = "4인 개인 난투 — 최후의 1인이 남을 때까지 난전!"
		MainGame.GameMode.TEAM_2V2:
			roster_desc = "2:2 팀전 — BLUE vs RED 협동전!"
		MainGame.GameMode.CHALLENGE:
			roster_desc = "3-WAVE 챌린지 — 수련생 → 닌자×해적단 → FINAL BOSS!"
		MainGame.GameMode.HQ_TRAINING:
			roster_desc = "연습장 — 무한 MP & 샌드백 콤보 연습!"
	_room_summary_lbl.text = "%s  |  %s  |  %d스톡  |  아이템 %s" % [roster_desc, _short_stage_name(_main.selected_stage), _main.match_stocks, "ON" if _main.items_enabled else "OFF"]

	var my_style := str(_player.style_cfg.get("name", "격투가")) if is_instance_valid(_player) else "격투가"
	var my_acc := str(_player.accessory_cfg.get("name", "이글 화염 주먹")) if is_instance_valid(_player) else "이글 화염 주먹"
	var my_style_id := _player.style_id if is_instance_valid(_player) else CharacterStyleData.StyleId.BRAWLER
	var my_acc_id := _player.accessory_id if is_instance_valid(_player) else CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	var my_awakened := _player.is_awakened if is_instance_valid(_player) else false
	var my_nick := _get_player_nickname()

	if _room_quick_style_lbl:
		_room_quick_style_lbl.text = my_style
	if _room_quick_acc_lbl:
		_room_quick_acc_lbl.text = my_acc

	var is_online := (_main.net != null and _main.net.is_online())
	if is_online:
		_net_code_display.text = "ROOM CODE: %s" % _main.net.room_code
		_net_copy_btn.visible = true
		var peer_styles: Array[CharacterStyleData.StyleId] = [
			my_style_id,
			CharacterStyleData.StyleId.SPY,
			CharacterStyleData.StyleId.WIND_SAMURAI,
			CharacterStyleData.StyleId.ESPER,
		]
		var peer_accs: Array[CharacterStyleData.AccessoryId] = [
			my_acc_id,
			CharacterStyleData.AccessoryId.CYBER_BLADE,
			CharacterStyleData.AccessoryId.LOL_YASUO,
			CharacterStyleData.AccessoryId.OP_KAIDO,
		]
		for idx in 4:
			var sc: Dictionary = _room_slot_cards[idx]
			var team_tag := ("BLUE" if idx < 2 else "RED") if is_team else ""
			var accent := (COL_BLUE if idx < 2 else COL_CRIMSON) if is_team else (COL_CYAN if idx == 0 else COL_GOLD)
			var is_connected := idx < _main.net.peers.size()
			sc["style"].border_color = accent if is_connected else Color(COL_BORDER.r, COL_BORDER.g, COL_BORDER.b, 0.55)
			sc["nameplate_style"].border_color = accent if is_connected else COL_BORDER
			sc["badge_style"].bg_color = accent.darkened(0.18) if is_connected else Color(0.10, 0.12, 0.18)
			sc["badge_style"].border_color = accent.lightened(0.35) if is_connected else COL_BORDER
			sc["badge_lbl"].text = "%dP" % (idx + 1)
			sc["team_lbl"].text = team_tag
			sc["team_lbl"].add_theme_color_override("font_color", accent.lightened(0.2))
			sc["open_hint_lbl"].visible = not is_connected
			if is_connected:
				var p: Dictionary = _main.net.peers[idx]
				var is_h := bool(p.get("is_host", false))
				sc["name_lbl"].text = "%s %s" % ["★" if is_h else "●", str(p.get("name", "Player"))]
				sc["name_lbl"].add_theme_color_override("font_color", COL_GOLD if is_h else COL_TEXT)
				sc["ready_lbl"].text = "HOST ★" if is_h else "READY ●"
				var rcol := COL_GOLD if is_h else COL_GREEN
				sc["ready_lbl"].add_theme_color_override("font_color", rcol)
				sc["ready_style"].border_color = rcol
				sc["ready_style"].bg_color = Color(rcol.r * 0.22, rcol.g * 0.22, rcol.b * 0.22, 0.90)
				sc["loadout_lbl"].text = "%s + %s" % [my_style, my_acc] if idx == 0 else "온라인 참가자 (준비 완료)"
				_sync_waiting_room_3d_slot(idx, true, peer_styles[idx], peer_accs[idx], accent, my_awakened and idx == 0)
			else:
				sc["name_lbl"].text = "빈 슬롯"
				sc["name_lbl"].add_theme_color_override("font_color", COL_SUBTEXT)
				sc["ready_lbl"].text = "EMPTY"
				sc["ready_lbl"].add_theme_color_override("font_color", COL_SUBTEXT)
				sc["ready_style"].border_color = COL_BORDER
				sc["ready_style"].bg_color = Color(0.08, 0.10, 0.16, 0.85)
				sc["loadout_lbl"].text = "4자리 코드로 친구 초대"
				_sync_waiting_room_3d_slot(idx, false, peer_styles[idx], peer_accs[idx], accent, false)
		if _main.net.is_host():
			_net_start_btn.disabled = false
			_net_start_btn.text = "GAME START!  (%d명 온라인 접속 중)" % _main.net.peers.size()
		else:
			_net_start_btn.disabled = true
			_net_start_btn.text = "방장이 게임을 시작할 때까지 대기 중..."
	else:
		_net_code_display.text = "로컬 / AI 대기방"
		_net_copy_btn.visible = false
		var presets := _get_local_slot_preview(_main.current_mode, my_nick, my_style, my_acc, my_style_id, my_acc_id)
		for idx in 4:
			var sc: Dictionary = _room_slot_cards[idx]
			var info: Dictionary = presets[idx]
			var accent: Color = info["accent"]
			var is_act := bool(info["active"])
			sc["style"].border_color = accent if is_act else Color(COL_BORDER.r, COL_BORDER.g, COL_BORDER.b, 0.45)
			sc["nameplate_style"].border_color = accent if is_act else COL_BORDER
			sc["badge_style"].bg_color = accent.darkened(0.18) if is_act else Color(0.10, 0.12, 0.18)
			sc["badge_style"].border_color = accent.lightened(0.32) if is_act else COL_BORDER
			sc["badge_lbl"].text = str(info["tag"])
			sc["team_lbl"].text = ""
			sc["open_hint_lbl"].visible = not is_act
			sc["name_lbl"].text = str(info["name"])
			sc["name_lbl"].add_theme_color_override("font_color", COL_GOLD if idx == 0 else (COL_TEXT if is_act else COL_SUBTEXT))
			sc["ready_lbl"].text = str(info["status"])
			var rcol := COL_GREEN if is_act else COL_SUBTEXT
			sc["ready_lbl"].add_theme_color_override("font_color", rcol)
			sc["ready_style"].border_color = rcol if is_act else COL_BORDER
			sc["ready_style"].bg_color = Color(0.08, 0.30, 0.18, 0.90) if is_act else Color(0.08, 0.10, 0.16, 0.85)
			sc["loadout_lbl"].text = str(info["loadout"])
			sc["loadout_lbl"].add_theme_color_override("font_color", accent.lightened(0.28) if is_act else COL_SUBTEXT)
			var s_style_id: CharacterStyleData.StyleId = info.get("style_id", my_style_id)
			var s_acc_id: CharacterStyleData.AccessoryId = info.get("acc_id", my_acc_id)
			_sync_waiting_room_3d_slot(idx, is_act, s_style_id, s_acc_id, accent, my_awakened and idx == 0)
		if _net_start_btn:
			_net_start_btn.disabled = false
			_net_start_btn.text = "GAME START!  (전투 개시)"

func _get_local_slot_preview(
	mode: MainGame.GameMode,
	nick: String,
	st: String,
	acc: String,
	p_style_id: CharacterStyleData.StyleId = CharacterStyleData.StyleId.BRAWLER,
	p_acc_id: CharacterStyleData.AccessoryId = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
) -> Array[Dictionary]:
	var p1 := {
		"tag": "1P BLUE" if mode == MainGame.GameMode.TEAM_2V2 else "1P ★",
		"name": "★ 나 (%s)" % nick,
		"loadout": "%s  +  %s" % [st, acc],
		"status": "READY ●",
		"active": true,
		"accent": COL_BLUE if mode == MainGame.GameMode.TEAM_2V2 else COL_CYAN,
		"style_id": p_style_id,
		"acc_id": p_acc_id,
	}
	match mode:
		MainGame.GameMode.TEAM_2V2:
			return [
				p1,
				{"tag": "2P BLUE", "name": "[BLUE] AI 스파이", "loadout": "스파이 + 사이버 블레이드", "status": "READY ●", "active": true, "accent": COL_BLUE, "style_id": CharacterStyleData.StyleId.SPY, "acc_id": CharacterStyleData.AccessoryId.CYBER_BLADE},
				{"tag": "3P RED", "name": "[RED] AI 파이터", "loadout": "AI 파이터 + 이글 화염 주먹", "status": "READY ●", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.AI_ENEMY, "acc_id": CharacterStyleData.AccessoryId.FLAME_GAUNTLET},
				{"tag": "4P RED", "name": "[RED] AI 해머", "loadout": "에스퍼 + 사황 중력 해머", "status": "READY ●", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.ESPER, "acc_id": CharacterStyleData.AccessoryId.GRAVITY_HAMMER},
			]
		MainGame.GameMode.FFA_4P:
			return [
				p1,
				{"tag": "2P AI", "name": "AI 격투가", "loadout": "AI 파이터 + 이글 화염 주먹", "status": "READY ●", "active": true, "accent": COL_ORANGE, "style_id": CharacterStyleData.StyleId.AI_ENEMY, "acc_id": CharacterStyleData.AccessoryId.FLAME_GAUNTLET},
				{"tag": "3P AI", "name": "AI 스파이", "loadout": "스파이 + 사이버 블레이드", "status": "READY ●", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.SPY, "acc_id": CharacterStyleData.AccessoryId.CYBER_BLADE},
				{"tag": "4P AI", "name": "AI 에스퍼", "loadout": "에스퍼 + 사황 중력 해머", "status": "READY ●", "active": true, "accent": COL_PURPLE, "style_id": CharacterStyleData.StyleId.ESPER, "acc_id": CharacterStyleData.AccessoryId.GRAVITY_HAMMER},
			]
		MainGame.GameMode.CHALLENGE:
			return [
				p1,
				{"tag": "WAVE 1", "name": "수련 격투단", "loadout": "이글 화염 주먹", "status": "WAVE 1", "active": true, "accent": COL_GOLD, "style_id": CharacterStyleData.StyleId.BRAWLER, "acc_id": CharacterStyleData.AccessoryId.FLAME_GAUNTLET},
				{"tag": "WAVE 2", "name": "밀짚 해적단", "loadout": "고무 해적 주먹", "status": "WAVE 2", "active": true, "accent": COL_ORANGE, "style_id": CharacterStyleData.StyleId.SPY, "acc_id": CharacterStyleData.AccessoryId.RUBBER_FIST},
				{"tag": "BOSS", "name": "👑 대검호 보스", "loadout": "검사 + 삼도류 귀기검", "status": "FINAL", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.WIND_SAMURAI, "acc_id": CharacterStyleData.AccessoryId.WIND_KATANA},
			]
		MainGame.GameMode.HQ_TRAINING:
			return [
				p1,
				{"tag": "DUMMY", "name": "연습 샌드백", "loadout": "대기/가드/반격 테스트", "status": "TRAINING", "active": true, "accent": COL_GREEN, "style_id": CharacterStyleData.StyleId.AI_ENEMY, "acc_id": CharacterStyleData.AccessoryId.FLAME_GAUNTLET},
				{"tag": "3P", "name": "(미사용)", "loadout": "무한 MP 19종 테스트", "status": "LOCKED", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
				{"tag": "4P", "name": "(미사용)", "loadout": "실시간 장비 교체", "status": "LOCKED", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
			]
		_:
			return [
				p1,
				{"tag": "2P", "name": "(빈 슬롯)", "loadout": "2:2·난투 시 활성화", "status": "EMPTY", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
				{"tag": "2P RIVAL", "name": "AI 파이터", "loadout": "AI 파이터 + 이글 화염 주먹", "status": "READY ●", "active": true, "accent": COL_CRIMSON, "style_id": CharacterStyleData.StyleId.AI_ENEMY, "acc_id": CharacterStyleData.AccessoryId.FLAME_GAUNTLET},
				{"tag": "4P", "name": "(빈 슬롯)", "loadout": "4자리 코드 친구 초대", "status": "EMPTY", "active": false, "accent": COL_BORDER, "style_id": p_style_id, "acc_id": p_acc_id},
			]

# ==============================================================================
# SCREEN 3: FULL-SCREEN 3D MY ROOM & ALL-STAR ARMORY (_myroom_overlay)
# ==============================================================================

func _build_myroom_screen(parent: Control) -> void:
	_myroom_overlay = ColorRect.new()
	_myroom_overlay.name = "MyRoomScreen"
	_myroom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_myroom_overlay.color = COL_BG_SCREEN
	_myroom_overlay.visible = false
	parent.add_child(_myroom_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_myroom_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	# --- TOP BAR ---
	var top_bar := _make_header_bar_panel(COL_PURPLE)
	root_v.add_child(top_bar)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 10)
	top_bar.add_child(hdr_h)

	var back_lobby := _make_pill_btn("◀ 로비로", Color(0.22, 0.30, 0.46), true)
	back_lobby.pressed.connect(show_lobby)
	hdr_h.add_child(back_lobby)

	var title := Label.new()
	title.text = "장비 보관함  (19종 액세서리)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.88, 0.74, 1.0))
	hdr_h.add_child(title)

	var to_room := _make_pill_btn("게임 대기방", Color(0.16, 0.50, 0.94), true)
	to_room.pressed.connect(toggle_waiting_room)
	hdr_h.add_child(to_room)

	var close_btn := _make_pill_btn("✕ 닫기", Color(0.32, 0.36, 0.48), true)
	close_btn.pressed.connect(close_all_modals)
	hdr_h.add_child(close_btn)

	# --- MAIN 2-COLUMN BODY ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	root_v.add_child(cols)

	# LEFT COLUMN: Interactive 3D Turnaround Pedestal + Live 5-Stat Bars + Move Command Card
	var left_panel := _make_screen_panel(COL_PURPLE)
	left_panel.custom_minimum_size = Vector2(340, 0)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.38
	cols.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_panel.add_child(lv)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	lv.add_child(head_row)

	_myroom_preview_lbl = Label.new()
	_myroom_preview_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_myroom_preview_lbl.clip_text = true
	_myroom_preview_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_myroom_preview_lbl.add_theme_font_size_override("font_size", 15)
	_myroom_preview_lbl.add_theme_color_override("font_color", COL_GOLD)
	head_row.add_child(_myroom_preview_lbl)

	_myroom_univ_chip = Label.new()
	_myroom_univ_chip.text = "[원피스]"
	_myroom_univ_chip.add_theme_font_size_override("font_size", 12)
	_myroom_univ_chip.add_theme_color_override("font_color", COL_CRIMSON)
	head_row.add_child(_myroom_univ_chip)

	_myroom_preview = _create_3d_preview_stage(true, Vector2(270, 195))
	lv.add_child(_myroom_preview["frame"])

	var stat_box := _make_sub_panel(COL_BORDER)
	lv.add_child(stat_box)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	stat_box.add_child(sv)

	var stat_defs := [
		["str", "STR 힘", Color(0.96, 0.34, 0.28)],
		["tec", "TEC 기술", Color(0.28, 0.80, 1.0)],
		["spd", "SPD 속도", Color(0.26, 0.90, 0.50)],
		["jmp", "JMP 점프", Color(1.0, 0.80, 0.22)],
		["def", "DEF 방어", Color(0.72, 0.48, 1.0)],
	]
	for sd in stat_defs:
		var key: String = sd[0]
		var row := _make_slim_bar_row(sd[1], sd[2], 11, true, 66, true)
		var bar: ProgressBar = row["bar"]
		bar.max_value = 10
		sv.add_child(row["container"])
		_myroom_stat_bars[key] = bar
		_myroom_stat_vals[key] = row["val"]

	var desc_box := _make_sub_panel(COL_PURPLE)
	desc_box.custom_minimum_size = Vector2(0, 92)
	lv.add_child(desc_box)
	_myroom_desc_lbl = Label.new()
	_myroom_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_myroom_desc_lbl.add_theme_font_size_override("font_size", 11)
	_myroom_desc_lbl.add_theme_color_override("font_color", COL_TEXT)
	desc_box.add_child(_myroom_desc_lbl)

	# RIGHT COLUMN: 4 Base Styles + Universe Filter Tabs + Scrollable 18-Accessory 2-Col Grid
	var right_panel := _make_screen_panel(COL_CYAN)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.62
	cols.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_panel.add_child(rv)

	rv.add_child(_make_section_label("1. 기본 클래스 스타일 (F1~F4)"))
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 8)
	rv.add_child(st_row)
	for s_id in [CharacterStyleData.StyleId.BRAWLER, CharacterStyleData.StyleId.SPY, CharacterStyleData.StyleId.ESPER, CharacterStyleData.StyleId.WIND_SAMURAI]:
		var cfg := CharacterStyleData.get_style_config(s_id)
		var btn := _make_card_btn("%s %s" % [cfg["hotkey"], cfg["name"]], true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.apply_style(s_id, false)
				_refresh_myroom_overlay()
		)
		st_row.add_child(btn)
		_myroom_style_btns[s_id] = btn

	rv.add_child(_make_section_label("2. 세계관 필터 · 올스타 액세서리 (19종 즉시 장착)"))
	var univ_row := HBoxContainer.new()
	univ_row.add_theme_constant_override("separation", 6)
	rv.add_child(univ_row)

	var univ_tabs := [
		["전체", "전체 (%d)" % CharacterStyleData.get_all_accessory_ids().size()],
		["원피스", "원피스 (%d)" % CharacterStyleData.get_accessories_by_universe("원피스").size()],
		["나루토", "나루토 (%d)" % CharacterStyleData.get_accessories_by_universe("나루토").size()],
		["롤(LoL)", "롤 LoL (%d)" % CharacterStyleData.get_accessories_by_universe("롤(LoL)").size()],
		["오리지널", "오리지널 (%d)" % CharacterStyleData.get_accessories_by_universe("오리지널").size()],
	]
	for ut in univ_tabs:
		var u_key: String = ut[0]
		var u_lbl: String = ut[1]
		var btn := _make_card_btn(u_lbl, true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			_myroom_active_univ = u_key
			_rebuild_myroom_accessory_grid()
			_refresh_myroom_overlay()
		)
		univ_row.add_child(btn)
		_myroom_univ_btns[u_key] = btn

	var acc_scroll := ScrollContainer.new()
	acc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	acc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(acc_scroll)

	_myroom_acc_grid = GridContainer.new()
	_myroom_acc_grid.columns = 2
	_myroom_acc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_myroom_acc_grid.add_theme_constant_override("h_separation", 8)
	_myroom_acc_grid.add_theme_constant_override("v_separation", 7)
	acc_scroll.add_child(_myroom_acc_grid)
	_rebuild_myroom_accessory_grid()

	# --- BOTTOM CTA BAR ---
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	root_v.add_child(bot_row)

	_myroom_done_btn = _make_pill_btn("장착 완료 · 로비로", Color(0.56, 0.30, 0.88), true)
	_myroom_done_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_myroom_done_btn.custom_minimum_size = Vector2(0, 44)
	_myroom_done_btn.add_theme_font_size_override("font_size", 15)
	_myroom_done_btn.pressed.connect(show_lobby)
	bot_row.add_child(_myroom_done_btn)

	var test_hq_btn := _make_pill_btn("연습장에서 써보기", Color(0.18, 0.70, 0.44), true)
	test_hq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_hq_btn.custom_minimum_size = Vector2(0, 44)
	test_hq_btn.add_theme_font_size_override("font_size", 15)
	test_hq_btn.pressed.connect(func() -> void:
		close_all_modals()
		if _main and _main.current_mode != MainGame.GameMode.HQ_TRAINING:
			_main.start_mode(MainGame.GameMode.HQ_TRAINING)
	)
	bot_row.add_child(test_hq_btn)

func _rebuild_myroom_accessory_grid() -> void:
	if _myroom_acc_grid == null:
		return
	for c in _myroom_acc_grid.get_children():
		c.queue_free()
	_myroom_acc_btns.clear()

	var ids := CharacterStyleData.get_accessories_by_universe(_myroom_active_univ)
	for a_id in ids:
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		var univ := _universe_display_short(str(acfg.get("universe", "")))
		var hk := str(acfg.get("hotkey", ""))
		var tag := "%s·%s" % [univ, hk] if hk.length() == 1 else univ
		var btn := _make_card_btn("[%s]  %s" % [tag, str(acfg.get("name", ""))], true)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.clip_text = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.equip_accessory(a_id)
				_refresh_myroom_overlay()
		)
		_myroom_acc_grid.add_child(btn)
		_myroom_acc_btns[a_id] = btn

func _refresh_myroom_overlay() -> void:
	if _myroom_overlay == null:
		return
	for u_key in _myroom_univ_btns.keys():
		_set_card_btn_active(_myroom_univ_btns[u_key], u_key == _myroom_active_univ, _universe_color(u_key))
	if not is_instance_valid(_player):
		return
	for s_id in _myroom_style_btns.keys():
		var cfg := CharacterStyleData.get_style_config(s_id)
		_set_card_btn_active(_myroom_style_btns[s_id], s_id == _player.style_id, cfg.get("color", COL_CYAN))
	for a_id in _myroom_acc_btns.keys():
		var acfg := CharacterStyleData.get_accessory_config(a_id)
		_set_card_btn_active(_myroom_acc_btns[a_id], a_id == _player.accessory_id, acfg.get("color", COL_GOLD), true)

	var s_name := str(_player.style_cfg.get("name", ""))
	var a_name := str(_player.accessory_cfg.get("name", ""))
	var a_univ := str(_player.accessory_cfg.get("universe", ""))
	_myroom_preview_lbl.text = "%s  +  %s" % [s_name, a_name]
	_myroom_univ_chip.text = "[%s]" % _universe_display_short(a_univ)
	_myroom_univ_chip.add_theme_color_override("font_color", _universe_color(a_univ).lightened(0.2))

	var eff := _player.get_effective_stats()
	for key in _myroom_stat_bars.keys():
		var v: int = int(eff[key])
		_myroom_stat_bars[key].value = v
		_myroom_stat_vals[key].text = "%d / 10" % v

	var s_desc := str(_player.style_cfg.get("desc", ""))
	var a_desc := str(_player.accessory_cfg.get("desc", ""))
	_myroom_desc_lbl.text = "▶ 커맨드: %s\n▶ 클래스: %s" % [a_desc, s_desc]
	_sync_preview_rig(_myroom_preview)

# ==============================================================================
# NEO-ARCADE & NARUTO STORM STYLE BUILDERS
# ==============================================================================

func _make_header_bar_panel(accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.052, 0.074, 0.145, 0.98)
	s.border_color = Color(accent.r, accent.g, accent.b, 0.78)
	s.border_width_bottom = 2
	s.border_width_top = 1
	s.border_width_left = 1
	s.border_width_right = 1
	s.set_corner_radius_all(10)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_screen_panel(accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COL_BG_PANEL
	s.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	s.set_border_width_all(1)
	s.border_width_top = 2
	s.set_corner_radius_all(10)
	s.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_hud_panel(accent: Color, right_accent: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = COL_BG_DARK
	s.border_color = Color(accent.r, accent.g, accent.b, 0.78)
	s.border_width_left = 1 if right_accent else 4
	s.border_width_right = 4 if right_accent else 1
	s.border_width_top = 1
	s.border_width_bottom = 2
	s.set_corner_radius_all(8)
	s.skew = Vector2(-0.08, 0.0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_size = 10
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_sub_panel(accent: Color = COL_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COL_BG_CARD
	s.border_color = Color(accent.r, accent.g, accent.b, 0.48)
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", s)
	return p

func _make_section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", COL_CYAN)
	return l

func _make_nav_tab_btn(label_txt: String, active: bool, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 13)
	_style_nav_tab_btn(btn, active, accent)
	return btn

func _style_nav_tab_btn(btn: Button, active: bool, accent: Color) -> void:
	btn.add_theme_color_override("font_color", Color.WHITE if active else COL_SUBTEXT)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.44 + 0.08, accent.g * 0.44 + 0.10, accent.b * 0.44 + 0.16, 0.98) if active else Color(0.12, 0.17, 0.28, 0.94)
	st.border_color = accent if active else Color(0.36, 0.52, 0.78, 0.55)
	st.border_width_bottom = 3 if active else 1
	st.border_width_top = 1
	st.border_width_left = 1
	st.border_width_right = 1
	st.set_corner_radius_all(8)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	var hov := st.duplicate()
	hov.bg_color = st.bg_color.lightened(0.14)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)

func _make_pill_btn(label_txt: String, bg_col: Color, focusable: bool = false) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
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
	var foc := st.duplicate()
	foc.border_color = COL_GOLD
	foc.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", foc)
	return btn

func _make_compact_pill_btn(label_txt: String, bg_col: Color) -> Button:
	var btn := _make_pill_btn(label_txt, bg_col, false)
	btn.add_theme_font_size_override("font_size", 12)
	for sn in ["normal", "hover", "pressed"]:
		var st := btn.get_theme_stylebox(sn).duplicate() as StyleBoxFlat
		st.content_margin_left = 8
		st.content_margin_right = 8
		st.content_margin_top = 4
		st.content_margin_bottom = 4
		btn.add_theme_stylebox_override(sn, st)
	return btn

func _make_card_btn(label_txt: String, focusable: bool = false) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", COL_TEXT)
	_set_card_btn_active(btn, false, COL_CYAN)
	return btn

func _set_card_btn_active(btn: Button, active: bool, accent: Color, show_idle_stripe: bool = false) -> void:
	var bg_col := Color(accent.r * 0.36, accent.g * 0.36, accent.b * 0.36, 0.96) if active else Color(0.10, 0.13, 0.22, 0.94)
	var bd_col := accent if active else (Color(accent.r, accent.g, accent.b, 0.58) if show_idle_stripe else Color(0.28, 0.38, 0.56, 0.48))
	var bw_left := 5 if (active or show_idle_stripe) else 2
	if btn.has_meta("_cached_card_st"):
		var st: StyleBoxFlat = btn.get_meta("_cached_card_st")
		var hov: StyleBoxFlat = btn.get_meta("_cached_card_hov")
		st.bg_color = bg_col
		st.border_color = bd_col
		st.border_width_left = bw_left
		hov.bg_color = bg_col.lightened(0.12)
		hov.border_color = bd_col
		hov.border_width_left = bw_left
		return
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = bd_col
	st.border_width_left = bw_left
	st.border_width_right = 1
	st.border_width_top = 1
	st.border_width_bottom = 2
	st.set_corner_radius_all(7)
	st.content_margin_left = 9
	st.content_margin_right = 9
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	var hov := st.duplicate()
	hov.bg_color = bg_col.lightened(0.12)
	var foc := st.duplicate()
	foc.border_color = COL_GOLD
	btn.set_meta("_cached_card_st", st)
	btn.set_meta("_cached_card_hov", hov)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", foc)

func _make_dock_btn(label_txt: String) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_color_override("font_color", COL_TEXT)
	_style_dock_btn(btn, false, COL_CYAN)
	return btn

func _style_dock_btn(btn: Button, active: bool, accent: Color) -> void:
	var bg_col := Color(accent.r * 0.42, accent.g * 0.42, accent.b * 0.42, 0.95) if active else Color(0.06, 0.08, 0.14, 0.84)
	var bd_col := accent if active else Color(0.32, 0.42, 0.60, 0.40)
	var bw := 2 if active else 1
	if btn.has_meta("_cached_dock_st"):
		var st: StyleBoxFlat = btn.get_meta("_cached_dock_st")
		var hov: StyleBoxFlat = btn.get_meta("_cached_dock_hov")
		st.bg_color = bg_col
		st.border_color = bd_col
		st.set_border_width_all(bw)
		hov.bg_color = bg_col.lightened(0.16)
		hov.border_color = bd_col
		hov.set_border_width_all(bw)
		return
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = bd_col
	st.set_border_width_all(bw)
	st.set_corner_radius_all(6)
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	var hov := st.duplicate()
	hov.bg_color = bg_col.lightened(0.16)
	btn.set_meta("_cached_dock_st", st)
	btn.set_meta("_cached_dock_hov", hov)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)

func _make_arcade_hp_row(fill_col: Color, bar_h: int = 16, show_val: bool = true, skewed: bool = true) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.custom_minimum_size = Vector2(0, bar_h)
	hbox.add_child(stack)

	var skew_vec := Vector2(-0.18, 0.0) if skewed else Vector2.ZERO

	# Trailing delayed damage bar (orange-gold glow behind main HP bar)
	var trail := ProgressBar.new()
	trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	bg.border_color = Color(0.32, 0.44, 0.64, 0.65)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	bg.skew = skew_vec
	var tr_fg := StyleBoxFlat.new()
	tr_fg.bg_color = Color(1.0, 0.72, 0.18, 0.94)
	tr_fg.set_corner_radius_all(3)
	tr_fg.skew = skew_vec
	trail.add_theme_stylebox_override("background", bg)
	trail.add_theme_stylebox_override("fill", tr_fg)
	stack.add_child(trail)

	# Foreground real HP bar
	var bar := ProgressBar.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	var clear_bg := StyleBoxEmpty.new()
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(3)
	fg.skew = skew_vec
	bar.add_theme_stylebox_override("background", clear_bg)
	bar.add_theme_stylebox_override("fill", fg)
	stack.add_child(bar)

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(58, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 11)
		val_lbl.add_theme_color_override("font_color", COL_TEXT)
		hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "trail": trail, "val": val_lbl}

func _make_slim_bar_row(tag: String, fill_col: Color, bar_h: int = 10, show_val: bool = false, tag_w: int = 24, skewed: bool = true, val_w: int = 48) -> Dictionary:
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

	var skew_vec := Vector2(-0.18, 0.0) if skewed else Vector2.ZERO
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.10, 0.16, 0.95)
	bg.border_color = Color(0.28, 0.38, 0.56, 0.45)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	bg.skew = skew_vec
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(3)
	fg.skew = skew_vec
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	hbox.add_child(bar)

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(val_w, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 11)
		val_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
		hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "val": val_lbl, "fill": fg}

func _make_panel_header_strip(title_txt: String, badge_txt: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(accent.r * 0.44 + 0.06, accent.g * 0.44 + 0.08, accent.b * 0.44 + 0.14, 0.98)
	s.border_color = accent.lightened(0.25)
	s.border_width_left = 4
	s.border_width_bottom = 2
	s.border_width_top = 1
	s.border_width_right = 1
	s.set_corner_radius_all(7)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", s)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", Color.WHITE)
	h.add_child(t_lbl)

	if badge_txt != "":
		var b_lbl := Label.new()
		b_lbl.text = badge_txt
		b_lbl.add_theme_font_size_override("font_size", 11)
		b_lbl.add_theme_color_override("font_color", COL_GOLD)
		h.add_child(b_lbl)

	return p
