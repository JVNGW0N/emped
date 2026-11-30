class_name MainGame
extends Node3D

enum GameMode {
	HQ_TRAINING,
	DUEL_1V1,
	FFA_4P,
	TEAM_2V2,
}

@onready var arena_node: Node3D = $Arena
@onready var camera_rig: CameraRig = $CameraRig
@onready var player: PlayerFighter = $Player
@onready var enemy_ai: EnemyAIFighter = $EnemyAI
@onready var item_spawner: ItemSpawner = $ItemSpawner
@onready var projectiles_node: Node3D = $Projectiles
@onready var effects_node: Node3D = $Effects
@onready var hud: GameHUD = $UI

var current_mode: GameMode = GameMode.HQ_TRAINING
var selected_stage: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA
var match_stocks: int = 3
var items_enabled: bool = true
var dummy_mode: EnemyAIFighter.BrainMode = EnemyAIFighter.BrainMode.DUMMY_IDLE

var _extra_bots: Array[EnemyAIFighter] = []
var _all_fighters: Array[FighterBase] = []
var _match_generation: int = 0
var _match_over: bool = false

func _ready() -> void:
	ArenaBuilder.build_arena(arena_node, selected_stage)

	player.projectiles_parent = projectiles_node
	player.vfx_parent = effects_node
	player.camera_rig = camera_rig
	player.ko_or_ringout.connect(_on_fighter_ko_or_ringout)

	enemy_ai.projectiles_parent = projectiles_node
	enemy_ai.vfx_parent = effects_node
	enemy_ai.camera_rig = camera_rig
	enemy_ai.ko_or_ringout.connect(_on_fighter_ko_or_ringout)

	hud.bind_main(self)
	start_mode(GameMode.HQ_TRAINING)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not player.input_blocked:
		start_mode(current_mode)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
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
	if current_mode == GameMode.HQ_TRAINING and is_instance_valid(enemy_ai):
		enemy_ai.set_brain_mode(dummy_mode)
	return dummy_mode

func start_mode(mode: GameMode) -> void:
	current_mode = mode
	_match_generation += 1
	_match_over = false

	# Rebuild selected stage cleanly
	ArenaBuilder.build_arena(arena_node, selected_stage)

	# Clear projectiles, effects & old extra bots
	for p in projectiles_node.get_children():
		p.queue_free()
	for fx in effects_node.get_children():
		fx.queue_free()
	for b in _extra_bots:
		if is_instance_valid(b):
			b.queue_free()
	_extra_bots.clear()

	# Configure participants per mode
	_all_fighters.clear()
	_all_fighters.append(player)
	_all_fighters.append(enemy_ai)

	var is_hq := (mode == GameMode.HQ_TRAINING)
	player.training_infinite_mp = is_hq
	player.team_id = 0 if mode == GameMode.TEAM_2V2 else -1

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
		enemy_ai.apply_style(CharacterStyleData.StyleId.AI_ENEMY, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
		enemy_ai.fighter_name = "AI 격투가"
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

		var bot2 := _spawn_bot("AI 스파이", CharacterStyleData.StyleId.SPY, CharacterStyleData.AccessoryId.CYBER_BLADE, -1)
		var bot3 := _spawn_bot("AI 에스퍼", CharacterStyleData.StyleId.ESPER, CharacterStyleData.AccessoryId.GRAVITY_HAMMER, -1)
		_all_fighters.append(bot2)
		_all_fighters.append(bot3)
	elif mode == GameMode.TEAM_2V2:
		enemy_ai.team_id = 1
		enemy_ai.apply_style(CharacterStyleData.StyleId.AI_ENEMY, true)
		enemy_ai.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
		enemy_ai.fighter_name = "[RED] 파이터"
		enemy_ai.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)

		var ally := _spawn_bot("[BLUE] 스파이", CharacterStyleData.StyleId.SPY, CharacterStyleData.AccessoryId.CYBER_BLADE, 0)
		var red2 := _spawn_bot("[RED] 해머", CharacterStyleData.StyleId.ESPER, CharacterStyleData.AccessoryId.GRAVITY_HAMMER, 1)
		_all_fighters.append(ally)
		_all_fighters.append(red2)

	# Spawn positions tailored to stage & fighter count
	var spawns: Array[Vector3] = [
		Vector3(-4.2, 0.25, 0.0),
		Vector3(4.2, 0.25, 0.0),
		Vector3(-4.2, 0.25, -3.4),
		Vector3(4.2, 0.25, 3.4),
	]
	if mode == GameMode.TEAM_2V2:
		spawns = [
			Vector3(-4.5, 0.25, 2.0),
			Vector3(4.5, 0.25, 2.0),
			Vector3(-4.5, 0.25, -2.2),
			Vector3(4.5, 0.25, -2.2),
		]

	for i in _all_fighters.size():
		var f := _all_fighters[i]
		var sp := spawns[i % spawns.size()]
		var dir := Vector3.RIGHT if sp.x < 0.0 else Vector3.LEFT
		f.reset_for_match(sp, dir)
		f.stocks = 99 if is_hq else match_stocks
		f.opponent = enemy_ai if f == player else player
		f.stats_changed.emit()

	item_spawner.reset_spawner()
	item_spawner.set_enabled(items_enabled and not is_hq)

	camera_rig.set_fighters(_all_fighters)
	hud.bind_fighters_list(player, _all_fighters)
	hud.reset_banners()
	hud.refresh_mode_ui()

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
	add_child(bot)
	bot.fighter_name = bot_name
	bot.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	_extra_bots.append(bot)
	return bot

func _on_fighter_ko_or_ringout(fighter: FighterBase, reason: String) -> void:
	if _match_over:
		return

	var gen := _match_generation
	var banner_color := Color(1.0, 0.35, 0.25) if reason == "RING OUT!" else Color(1.0, 0.85, 0.2)
	camera_rig.add_shake(0.95)
	camera_rig.add_fov_punch(6.0)
	camera_rig.trigger_slowmo(0.24, 0.22)
	hud.show_event_banner("%s %s" % [fighter.fighter_name, reason], 1.35, banner_color)

	# In HQ Training Mode, auto-respawn immediately without ending!
	if current_mode == GameMode.HQ_TRAINING:
		fighter.stocks = 99
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if gen != _match_generation:
				return
			var off_x := -2.5 if fighter == player else 2.5
			fighter.respawn_at_center(Vector3(off_x, 4.5, 0.0))
		)
		return

	# Check match-end conditions across 1v1, 4P FFA, and 2v2 Teams!
	var winner_text := _evaluate_match_winner()
	if winner_text != "":
		_match_over = true
		item_spawner.set_enabled(false)
		var player_won := winner_text.begins_with("YOU") or winner_text.begins_with("BLUE")
		get_tree().create_timer(1.4).timeout.connect(func() -> void:
			if gen != _match_generation:
				return
			hud.show_match_result_custom(winner_text, player_won)
		)
	elif fighter.stocks > 0:
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if gen != _match_generation or _match_over:
				return
			var off_x := randf_range(-2.4, 2.4)
			var off_z := randf_range(-1.8, 1.8)
			fighter.respawn_at_center(Vector3(off_x, 6.5, off_z))
		)

func _evaluate_match_winner() -> String:
	if current_mode == GameMode.TEAM_2V2:
		var blue_alive := 0
		var red_alive := 0
		for f in _all_fighters:
			if not is_instance_valid(f):
				continue
			if f.stocks > 0:
				if f.team_id == 0:
					blue_alive += 1
				else:
					red_alive += 1
		if red_alive == 0:
			return "BLUE TEAM WIN!"
		if blue_alive == 0:
			return "RED TEAM WIN!"
		return ""
	else:
		var alive_fighters: Array[FighterBase] = []
		for f in _all_fighters:
			if is_instance_valid(f) and f.stocks > 0:
				alive_fighters.append(f)
		if player.stocks <= 0:
			return "YOU LOSE!"
		if alive_fighters.size() <= 1:
			if alive_fighters.size() == 1 and alive_fighters[0] == player:
				return "YOU WIN!"
			return "YOU LOSE!"
		return ""
