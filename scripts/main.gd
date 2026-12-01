class_name MainGame
extends Node3D

enum GameMode {
	HQ_TRAINING,
	DUEL_1V1,
	FFA_4P,
	TEAM_2V2,
	CHALLENGE,
}

@onready var arena_node: Node3D = $Arena
@onready var camera_rig: CameraRig = $CameraRig
@onready var player: PlayerFighter = $Player
@onready var enemy_ai: EnemyAIFighter = $EnemyAI
@onready var item_spawner: ItemSpawner = $ItemSpawner
@onready var projectiles_node: Node3D = $Projectiles
@onready var effects_node: Node3D = $Effects
@onready var hud: GameHUD = $UI

const MAX_CHALLENGE_WAVES := 3

var net: NetManager
var current_mode: GameMode = GameMode.HQ_TRAINING
var selected_stage: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA
var match_stocks: int = 3
var items_enabled: bool = true
var dummy_mode: EnemyAIFighter.BrainMode = EnemyAIFighter.BrainMode.DUMMY_IDLE
var challenge_wave: int = 1
var challenge_score: int = 0
var _challenge_start_ms: int = 0

var is_online_match: bool = false
var _extra_fighters: Array[FighterBase] = []
var _all_fighters: Array[FighterBase] = []
var _peer_to_fighter: Dictionary = {} # peer_id -> FighterBase (Host side)
var _match_generation: int = 0
var _match_over: bool = false
var _snap_accum: float = 0.0
var _built_stage_id: int = -1

func _ensure_arena_built() -> void:
	var sid := int(selected_stage)
	if _built_stage_id == sid and arena_node != null and arena_node.get_child_count() > 0:
		return
	ArenaBuilder.build_arena(arena_node, selected_stage)
	_built_stage_id = sid

func _ready() -> void:
	net = NetManager.new()
	net.name = "NetManager"
	add_child(net)
	net.game_packet.connect(_on_net_game_packet)
	net.room_closed.connect(_on_net_room_closed)

	SfxHelper.prewarm()
	_ensure_arena_built()

	player.projectiles_parent = projectiles_node
	player.vfx_parent = effects_node
	player.camera_rig = camera_rig
	player.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
	player.net_input_packet.connect(_on_local_net_input)

	enemy_ai.projectiles_parent = projectiles_node
	enemy_ai.vfx_parent = effects_node
	enemy_ai.camera_rig = camera_rig
	enemy_ai.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
	player.guard_crushed.connect(_on_guard_crushed)
	enemy_ai.guard_crushed.connect(_on_guard_crushed)

	hud.bind_main(self)
	start_mode(GameMode.HQ_TRAINING)

func _physics_process(delta: float) -> void:
	if current_mode == GameMode.CHALLENGE and challenge_wave == 3 and is_instance_valid(enemy_ai) and not enemy_ai.is_dead_or_respawning:
		if enemy_ai.accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO and not enemy_ai.is_awakened and enemy_ai.hp <= enemy_ai.max_hp * 0.60:
			enemy_ai.awakening_gauge = 100.0
			enemy_ai.try_activate_awakening()
			hud.show_event_banner("🔥 백수 카이도우 · 청룡 각성!", 1.8, Color(0.45, 0.72, 1.0))
	if is_online_match and net.is_host():
		_snap_accum += delta
		if _snap_accum >= 0.033:
			_snap_accum = 0.0
			_broadcast_snapshot()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not player.input_blocked:
		if is_online_match and net.is_host():
			start_online_match(current_mode)
		elif not is_online_match:
			start_mode(current_mode)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not hud.handle_escape():
			hud.toggle_waiting_room()

func set_menu_open(is_open: bool) -> void:
	player.input_blocked = is_open

func cycle_dummy_mode() -> EnemyAIFighter.BrainMode:
	match dummy_mode:
		EnemyAIFighter.BrainMode.DUMMY_IDLE:
			dummy_mode = EnemyAIFighter.BrainMode.DUMMY_GUARD
		EnemyAIFighter.BrainMode.DUMMY_GUARD:
			dummy_mode = EnemyAIFighter.BrainMode.DUMMY_ATTACK
		_:
			dummy_mode = EnemyAIFighter.BrainMode.DUMMY_IDLE
	if current_mode == GameMode.HQ_TRAINING and not is_online_match and is_instance_valid(enemy_ai):
		enemy_ai.set_brain_mode(dummy_mode)
	return dummy_mode

func _clear_match_entities() -> void:
	for p in projectiles_node.get_children():
		p.queue_free()
	for fx in effects_node.get_children():
		fx.queue_free()
	for f in _extra_fighters:
		if is_instance_valid(f):
			f.queue_free()
	_extra_fighters.clear()
	_peer_to_fighter.clear()
	_all_fighters.clear()

	# Restore base scene nodes visibility & puppet flags
	player.net_client_puppet = false
	player.net_peer_id = 0
	player.visible = true
	player.scale = Vector3.ONE
	enemy_ai.net_client_puppet = false
	enemy_ai.net_peer_id = 0
	enemy_ai.visible = true
	enemy_ai.scale = Vector3.ONE
	enemy_ai.set_physics_process(true)

func start_mode(mode: GameMode) -> void:
	# If currently Host of a multi-player room, launch online match for everyone!
	if net != null and net.is_host() and net.peers.size() >= 2:
		start_online_match(mode)
		return

	is_online_match = false
	current_mode = mode
	_match_generation += 1
	_match_over = false

	_ensure_arena_built()
	_clear_match_entities()

	_all_fighters.append(player)
	_all_fighters.append(enemy_ai)

	var is_hq := (mode == GameMode.HQ_TRAINING)
	player.training_infinite_mp = is_hq
	player.team_id = 0 if mode in [GameMode.TEAM_2V2, GameMode.CHALLENGE] else -1

	if mode == GameMode.CHALLENGE:
		challenge_wave = 1
		challenge_score = 0
		_challenge_start_ms = Time.get_ticks_msec()
		player.reset_for_match(Vector3(-4.5, 0.25, 0.0), Vector3.RIGHT)
		player.stocks = match_stocks
		_setup_challenge_wave(1)
		return

	if mode == GameMode.HQ_TRAINING:
		enemy_ai.team_id = -1
		enemy_ai.apply_style(CharacterStyleData.StyleId.AI_ENEMY, true)
		enemy_ai.fighter_name = "연습 샌드백"
		enemy_ai.set_brain_mode(dummy_mode)
	elif mode == GameMode.DUEL_1V1:
		enemy_ai.team_id = -1
		enemy_ai.apply_style(CharacterStyleData.StyleId.AI_ENEMY, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
		enemy_ai.fighter_name = "AI 파이터"
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	elif mode == GameMode.FFA_4P:
		enemy_ai.team_id = -1
		enemy_ai.apply_style(CharacterStyleData.StyleId.WIND_SAMURAI, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.LOL_YASUO)
		enemy_ai.fighter_name = "AI 야스오"
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

		var bot2 := _spawn_bot("AI 제드", CharacterStyleData.StyleId.SPY, CharacterStyleData.AccessoryId.LOL_ZED, -1)
		var bot3 := _spawn_bot("AI 이타치", CharacterStyleData.StyleId.ESPER, CharacterStyleData.AccessoryId.NARUTO_ITACHI, -1)
		_all_fighters.append(bot2)
		_all_fighters.append(bot3)
	elif mode == GameMode.TEAM_2V2:
		enemy_ai.team_id = 1
		enemy_ai.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.OP_SHANKS)
		enemy_ai.fighter_name = "[RED] 샹크스"
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

		var ally := _spawn_bot("[BLUE] 로우", CharacterStyleData.StyleId.WIND_SAMURAI, CharacterStyleData.AccessoryId.OP_LAW, 0)
		var red2 := _spawn_bot("[RED] 럭스", CharacterStyleData.StyleId.ESPER, CharacterStyleData.AccessoryId.LOL_LUX, 1)
		_all_fighters.append(ally)
		_all_fighters.append(red2)

	_place_and_bind_fighters(is_hq)

func start_online_match(mode: GameMode) -> void:
	if not net.is_host():
		return
	current_mode = mode
	var roster: Array = []
	var peer_list: Array = net.peers.duplicate()
	var human_count := peer_list.size()

	# Build roster slots (slot 0 = Host peer 1, slots 1..N = joined peers, rest = AI bots if mode wants 4)
	for i in human_count:
		var p: Dictionary = peer_list[i]
		var pid := int(p.get("peer_id", i + 1))
		var pname := str(p.get("name", "P%d" % pid))
		var t_id := -1
		if mode == GameMode.TEAM_2V2:
			t_id = 0 if i < 2 else 1
		var st_idx := int(player.style_id) if pid == 1 else (i % 3)
		var ac_idx := int(player.accessory_id) if pid == 1 else (i % 3)
		roster.append({
			"peer_id": pid,
			"name": pname,
			"is_bot": false,
			"team_id": t_id,
			"style": st_idx,
			"acc": ac_idx,
		})

	var target_total := 4 if mode in [GameMode.FFA_4P, GameMode.TEAM_2V2] else maxi(2, human_count)
	var bot_idx := 0
	var bot_names := ["AI 야스오", "AI 제드", "AI 이타치"]
	var bot_styles := [int(CharacterStyleData.StyleId.WIND_SAMURAI), int(CharacterStyleData.StyleId.SPY), int(CharacterStyleData.StyleId.ESPER)]
	var bot_accs := [int(CharacterStyleData.AccessoryId.LOL_YASUO), int(CharacterStyleData.AccessoryId.LOL_ZED), int(CharacterStyleData.AccessoryId.NARUTO_ITACHI)]
	while roster.size() < target_total:
		var t_id := -1
		if mode == GameMode.TEAM_2V2:
			t_id = 1 if roster.size() >= 2 else 0
		roster.append({
			"peer_id": 0,
			"name": ("[RED] " if t_id == 1 else ("[BLUE] " if t_id == 0 else "")) + bot_names[bot_idx % bot_names.size()],
			"is_bot": true,
			"team_id": t_id,
			"style": bot_styles[bot_idx % bot_styles.size()],
			"acc": bot_accs[bot_idx % bot_accs.size()],
		})
		bot_idx += 1

	var start_pkt := {
		"k": "start",
		"mode": int(mode),
		"stage": int(selected_stage),
		"stocks": match_stocks,
		"items": items_enabled,
		"roster": roster,
	}
	net.send_to_all(start_pkt)
	_apply_online_start(start_pkt, true)

func _apply_online_start(pkt: Dictionary, host_authority: bool) -> void:
	is_online_match = true
	current_mode = int(pkt.get("mode", int(GameMode.DUEL_1V1))) as GameMode
	selected_stage = int(pkt.get("stage", int(ArenaBuilder.StageId.SKY_ARENA))) as ArenaBuilder.StageId
	match_stocks = int(pkt.get("stocks", 3))
	items_enabled = bool(pkt.get("items", true))
	_match_generation += 1
	_match_over = false
	_snap_accum = 0.0

	_ensure_arena_built()
	_clear_match_entities()

	# Hide unused scene EnemyAI node during online roster spawning (we instantiate exact slots cleanly)
	enemy_ai.visible = false
	enemy_ai.is_dead_or_respawning = true
	enemy_ai.stocks = 0
	enemy_ai.set_physics_process(false)

	var roster: Array = pkt.get("roster", [])
	var is_hq := (current_mode == GameMode.HQ_TRAINING)
	var my_pid := net.my_peer_id
	var my_fighter: FighterBase = player

	for entry in roster:
		var pid := int(entry.get("peer_id", 0))
		var is_bot := bool(entry.get("is_bot", false))
		var t_id := int(entry.get("team_id", -1))
		var st_id := int(entry.get("style", 0)) as CharacterStyleData.StyleId
		var ac_id := int(entry.get("acc", 0)) as CharacterStyleData.AccessoryId
		var fname := str(entry.get("name", "Fighter"))

		var f: FighterBase
		if pid == my_pid and pid > 0:
			f = player
			f.net_peer_id = pid
			f.net_client_puppet = not host_authority
			my_fighter = f
		elif not is_bot:
			var rf := RemotePlayerFighter.new()
			rf.style_id = st_id
			rf.accessory_id = ac_id
			rf.net_peer_id = pid
			rf.net_client_puppet = not host_authority
			rf.projectiles_parent = projectiles_node
			rf.vfx_parent = effects_node
			rf.camera_rig = camera_rig
			if host_authority:
				rf.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
				rf.guard_crushed.connect(_on_guard_crushed)
			add_child(rf)
			_extra_fighters.append(rf)
			f = rf
		else:
			var bot := _spawn_bot(fname, st_id, ac_id, t_id)
			bot.net_client_puppet = not host_authority
			f = bot

		f.team_id = t_id
		f.training_infinite_mp = is_hq
		f.apply_style(st_id, true)
		f.equip_accessory(ac_id)
		f.fighter_name = fname
		_all_fighters.append(f)
		if pid > 0:
			_peer_to_fighter[pid] = f

	_place_and_bind_fighters(is_hq, my_fighter, host_authority)
	hud.close_all_modals()

func _place_and_bind_fighters(is_hq: bool, hud_local_fighter: FighterBase = null, run_spawner: bool = true) -> void:
	var spawns: Array[Vector3] = [
		Vector3(-4.2, 0.25, 0.0),
		Vector3(4.2, 0.25, 0.0),
		Vector3(-4.2, 0.25, -3.4),
		Vector3(4.2, 0.25, 3.4),
	]
	if current_mode == GameMode.TEAM_2V2:
		spawns = [
			Vector3(-4.5, 0.25, 2.0),
			Vector3(-4.5, 0.25, -2.2),
			Vector3(4.5, 0.25, 2.0),
			Vector3(4.5, 0.25, -2.2),
		]

	for i in _all_fighters.size():
		var f := _all_fighters[i]
		var sp := spawns[i % spawns.size()]
		var dir := Vector3.RIGHT if sp.x < 0.0 else Vector3.LEFT
		f.reset_for_match(sp, dir)
		f.stocks = 99 if is_hq else match_stocks
		f.opponent = _all_fighters[(i + 1) % _all_fighters.size()]
		f.stats_changed.emit()

	item_spawner.reset_spawner()
	item_spawner.set_enabled(run_spawner and items_enabled and not is_hq)

	var local_f := hud_local_fighter if hud_local_fighter != null else player
	camera_rig.set_fighters(_all_fighters)
	hud.bind_fighters_list(local_f, _all_fighters)
	hud.reset_banners()
	hud.refresh_mode_ui()

func _broadcast_snapshot() -> void:
	var arr: Array = []
	for f in _all_fighters:
		if is_instance_valid(f):
			arr.append(f.to_net_snapshot())
	net.send_to_all({"k": "snap", "f": arr})

func _on_local_net_input(pkt: Dictionary) -> void:
	if is_online_match and net.is_online() and not net.is_host():
		net.send_to_host(pkt)

func _on_net_game_packet(from_peer: int, data: Dictionary) -> void:
	var k := str(data.get("k", ""))
	if k == "start" and not net.is_host():
		_apply_online_start(data, false)
	elif k == "in" and net.is_host() and is_online_match:
		var f = _peer_to_fighter.get(from_peer, null)
		if is_instance_valid(f) and f is RemotePlayerFighter:
			(f as RemotePlayerFighter).apply_remote_input(data)
	elif k == "snap" and not net.is_host() and is_online_match:
		var arr: Array = data.get("f", [])
		for i in mini(arr.size(), _all_fighters.size()):
			var f := _all_fighters[i]
			if is_instance_valid(f) and arr[i] is Dictionary:
				f.apply_net_snapshot(arr[i])
	elif k == "banner" and not net.is_host() and is_online_match:
		var txt := str(data.get("txt", ""))
		var is_over := bool(data.get("over", false))
		if is_over:
			var won := (int(data.get("win_peer", -1)) == net.my_peer_id) or (int(data.get("win_team", -9)) == player.team_id and player.team_id >= 0)
			hud.show_match_result_custom(txt, won)
		else:
			camera_rig.add_shake(0.8)
			hud.show_event_banner(txt, 1.35, Color(1.0, 0.78, 0.22))

func _on_net_room_closed(reason: String) -> void:
	if is_online_match:
		is_online_match = false
		start_mode(GameMode.HQ_TRAINING)
		hud.show_event_banner(reason, 2.0, Color(1.0, 0.45, 0.3))

func _spawn_bot(bot_name: String, st_id: CharacterStyleData.StyleId, acc_id: CharacterStyleData.AccessoryId, t_id: int) -> EnemyAIFighter:
	var bot := EnemyAIFighter.new()
	bot.style_id = st_id
	bot.accessory_id = acc_id
	bot.custom_display_name = bot_name
	bot.team_id = t_id
	bot.projectiles_parent = projectiles_node
	bot.vfx_parent = effects_node
	bot.camera_rig = camera_rig
	bot.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
	bot.guard_crushed.connect(_on_guard_crushed)
	add_child(bot)
	bot.fighter_name = bot_name
	bot.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	_extra_fighters.append(bot)
	return bot

func _on_guard_crushed(_fighter: FighterBase) -> void:
	if _match_over:
		return
	hud.show_event_banner("GUARD CRUSH!", 1.1, Color(1.0, 0.32, 0.18))

func _on_fighter_ko_or_ringout(fighter: FighterBase, reason: String) -> void:
	if _match_over:
		return
	if is_online_match and not net.is_host():
		return

	var gen := _match_generation
	var banner_color := Color(1.0, 0.35, 0.25) if reason == "RING OUT!" else Color(1.0, 0.85, 0.2)
	var ko_txt := "%s %s" % [fighter.fighter_name, reason]
	camera_rig.add_shake(0.95)
	camera_rig.add_fov_punch(6.0)
	camera_rig.trigger_slowmo(0.24, 0.22)
	camera_rig.trigger_impact_frame(2, banner_color, 0.28)
	hud.show_event_banner(ko_txt, 1.35, banner_color)
	if is_online_match and net.is_host():
		net.send_to_all({"k": "banner", "txt": ko_txt, "over": false})

	if current_mode == GameMode.HQ_TRAINING:
		fighter.stocks = 99
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if gen != _match_generation:
				return
			var off_x := -2.5 if fighter == player else 2.5
			fighter.respawn_at_center(Vector3(off_x, 4.5, 0.0))
		)
		return

	if current_mode == GameMode.CHALLENGE:
		if fighter != player:
			challenge_score += 500 * challenge_wave
		if player.stocks <= 0:
			_match_over = true
			item_spawner.set_enabled(false)
			var fail_txt := "CHALLENGE FAILED! (WAVE %d · %d점)" % [challenge_wave, challenge_score]
			get_tree().create_timer(1.2).timeout.connect(func() -> void:
				if gen == _match_generation:
					hud.show_match_result_custom(fail_txt, false)
			)
			return
		var enemies_left := 0
		for f in _all_fighters:
			if is_instance_valid(f) and f != player and f.stocks > 0:
				enemies_left += 1
		if enemies_left == 0:
			if challenge_wave < MAX_CHALLENGE_WAVES:
				challenge_wave += 1
				hud.show_event_banner("WAVE CLEAR! → WAVE %d 준비!" % challenge_wave, 1.5, Color(0.35, 0.96, 0.55))
				get_tree().create_timer(1.6).timeout.connect(func() -> void:
					if gen != _match_generation or _match_over:
						return
					player.hp = minf(player.max_hp, player.hp + 45.0)
					player.mp = player.max_mp
					player.stats_changed.emit()
					_setup_challenge_wave(challenge_wave)
				)
			else:
				_match_over = true
				item_spawner.set_enabled(false)
				var sec := float(Time.get_ticks_msec() - _challenge_start_ms) / 1000.0
				challenge_score += player.stocks * 400
				var clr_txt := "CHALLENGE CLEAR! (%.1f초 · %d점)" % [sec, challenge_score]
				get_tree().create_timer(1.3).timeout.connect(func() -> void:
					if gen == _match_generation:
						hud.show_match_result_custom(clr_txt, true)
				)
			return
		elif fighter == player and player.stocks > 0:
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if gen != _match_generation or _match_over:
					return
				player.respawn_at_center(Vector3(-3.5, 6.0, 0.0))
			)
		return

	var result := _evaluate_match_winner()
	if result["ended"]:
		_match_over = true
		item_spawner.set_enabled(false)
		var win_txt: String = result["text"]
		var win_peer: int = int(result["win_peer"])
		var win_team: int = int(result["win_team"])
		var host_won := (win_peer == player.net_peer_id and not is_online_match) or (is_online_match and win_peer == 1) or (win_team == player.team_id and player.team_id >= 0)
		get_tree().create_timer(1.4).timeout.connect(func() -> void:
			if gen != _match_generation:
				return
			hud.show_match_result_custom(win_txt, host_won)
			if is_online_match and net.is_host():
				net.send_to_all({"k": "banner", "txt": win_txt, "over": true, "win_peer": win_peer, "win_team": win_team})
		)
	elif fighter.stocks > 0:
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if gen != _match_generation or _match_over:
				return
			var off_x := randf_range(-2.4, 2.4)
			var off_z := randf_range(-1.8, 1.8)
			fighter.respawn_at_center(Vector3(off_x, 6.5, off_z))
		)

func _setup_challenge_wave(wave_num: int) -> void:
	for f in _extra_fighters:
		if is_instance_valid(f):
			f.queue_free()
	_extra_fighters.clear()
	_all_fighters.clear()
	_all_fighters.append(player)
	_all_fighters.append(enemy_ai)

	enemy_ai.visible = true
	enemy_ai.scale = Vector3.ONE
	enemy_ai.team_id = 1
	enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

	var wave_title := ""
	var wave_bots: Array[FighterBase] = []
	if wave_num == 1:
		wave_title = "수련생 돌파"
		enemy_ai.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
		enemy_ai.fighter_name = "수련 격투가"
		enemy_ai.reset_for_match(Vector3(5.5, 1.5, -2.5), Vector3.LEFT)
		enemy_ai.max_hp = 72.0
		enemy_ai.hp = 72.0
		enemy_ai.stocks = 1

		var b2 := _spawn_bot("수련 스파이", CharacterStyleData.StyleId.SPY, CharacterStyleData.AccessoryId.CYBER_BLADE, 1)
		b2.reset_for_match(Vector3(5.5, 1.5, 2.5), Vector3.LEFT)
		b2.max_hp = 68.0
		b2.hp = 68.0
		b2.stocks = 1
		wave_bots.append(b2)
	elif wave_num == 2:
		wave_title = "올스타 크로스오버 · 그림자 × 만화경!"
		enemy_ai.apply_style(CharacterStyleData.StyleId.SPY, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.LOL_ZED)
		enemy_ai.fighter_name = "그림자 제드"
		enemy_ai.reset_for_match(Vector3(6.5, 2.5, -3.0), Vector3.LEFT)
		enemy_ai.max_hp = 95.0
		enemy_ai.hp = 95.0
		enemy_ai.stocks = 1

		var b2 := _spawn_bot("만화경 이타치", CharacterStyleData.StyleId.ESPER, CharacterStyleData.AccessoryId.NARUTO_ITACHI, 1)
		b2.reset_for_match(Vector3(6.5, 2.5, 3.0), Vector3.LEFT)
		b2.max_hp = 105.0
		b2.hp = 105.0
		b2.stocks = 1
		wave_bots.append(b2)
	else:
		wave_title = "FINAL BOSS · 백수 카이도우 & 사황 샹크스!"
		enemy_ai.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
		enemy_ai.fighter_name = "[BOSS] 백수 카이도우"
		enemy_ai.reset_for_match(Vector3(7.0, 2.5, 0.0), Vector3.LEFT)
		enemy_ai.scale = Vector3(1.35, 1.35, 1.35)
		enemy_ai.max_hp = 230.0
		enemy_ai.hp = 230.0
		enemy_ai.mp = 100.0
		enemy_ai.stocks = 1

		var guard_bot := _spawn_bot("[호위] 사황 샹크스", CharacterStyleData.StyleId.WIND_SAMURAI, CharacterStyleData.AccessoryId.OP_SHANKS, 1)
		guard_bot.reset_for_match(Vector3(5.0, 2.5, -4.0), Vector3.LEFT)
		guard_bot.max_hp = 105.0
		guard_bot.hp = 105.0
		guard_bot.stocks = 1
		wave_bots.append(guard_bot)

	for wb in wave_bots:
		_all_fighters.append(wb)
	for f in _all_fighters:
		f.opponent = enemy_ai if f == player else player
		f.stats_changed.emit()

	item_spawner.reset_spawner()
	item_spawner.set_enabled(items_enabled)
	camera_rig.set_fighters(_all_fighters)
	hud.bind_fighters_list(player, _all_fighters)
	hud.reset_banners()
	hud.refresh_mode_ui()
	hud.show_event_banner("WAVE %d / %d — %s" % [wave_num, MAX_CHALLENGE_WAVES, wave_title], 2.0, Color(1.0, 0.80, 0.22))

func _evaluate_match_winner() -> Dictionary:
	if current_mode == GameMode.TEAM_2V2:
		var blue_alive := 0
		var red_alive := 0
		for f in _all_fighters:
			if is_instance_valid(f) and f.stocks > 0:
				if f.team_id == 0: blue_alive += 1
				else: red_alive += 1
		if red_alive == 0:
			return {"ended": true, "text": "BLUE TEAM WIN!", "win_peer": -1, "win_team": 0}
		if blue_alive == 0:
			return {"ended": true, "text": "RED TEAM WIN!", "win_peer": -1, "win_team": 1}
		return {"ended": false}
	else:
		var alive_fighters: Array[FighterBase] = []
		for f in _all_fighters:
			if is_instance_valid(f) and f.stocks > 0:
				alive_fighters.append(f)
		if not is_online_match and player.stocks <= 0:
			return {"ended": true, "text": "YOU LOSE!", "win_peer": -1, "win_team": -9}
		if alive_fighters.size() <= 1:
			if alive_fighters.size() == 1:
				var w := alive_fighters[0]
				var txt := "YOU WIN!" if (not is_online_match and w == player) else ("%s WIN!" % w.fighter_name)
				return {"ended": true, "text": txt, "win_peer": w.net_peer_id, "win_team": -9}
			return {"ended": true, "text": "DRAW!", "win_peer": -1, "win_team": -9}
		return {"ended": false}
