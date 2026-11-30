class_name MainGame
extends Node3D

@onready var arena_node: Node3D = $Arena
@onready var camera_rig: CameraRig = $CameraRig
@onready var player: PlayerFighter = $Player
@onready var enemy_ai: EnemyAIFighter = $EnemyAI
@onready var item_spawner: ItemSpawner = $ItemSpawner
@onready var projectiles_node: Node3D = $Projectiles
@onready var effects_node: Node3D = $Effects
@onready var hud: GameHUD = $UI

var _match_generation: int = 0
var _match_over: bool = false

func _ready() -> void:
	ArenaBuilder.build_arena(arena_node)

	player.opponent = enemy_ai
	player.projectiles_parent = projectiles_node
	player.vfx_parent = effects_node
	player.camera_rig = camera_rig

	enemy_ai.opponent = player
	enemy_ai.projectiles_parent = projectiles_node
	enemy_ai.vfx_parent = effects_node
	enemy_ai.camera_rig = camera_rig

	player.ko_or_ringout.connect(_on_fighter_ko_or_ringout)
	enemy_ai.ko_or_ringout.connect(_on_fighter_ko_or_ringout)

	camera_rig.set_targets(player, enemy_ai)
	hud.bind_fighters(player, enemy_ai)
	_start_new_match()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		_start_new_match()

func _start_new_match() -> void:
	_match_generation += 1
	_match_over = false

	for p in projectiles_node.get_children():
		p.queue_free()
	for fx in effects_node.get_children():
		fx.queue_free()

	item_spawner.reset_spawner()
	player.reset_for_match(Vector3(-4.5, 0.25, 0.0), Vector3.RIGHT)
	enemy_ai.reset_for_match(Vector3(4.5, 0.25, 0.0), Vector3.LEFT)
	hud.reset_banners()

func _on_fighter_ko_or_ringout(fighter: FighterBase, reason: String) -> void:
	if _match_over:
		return

	var gen := _match_generation
	var banner_color := Color(1.0, 0.35, 0.25) if reason == "RING OUT!" else Color(1.0, 0.85, 0.2)
	camera_rig.add_shake(0.95)
	camera_rig.add_fov_punch(6.0)
	camera_rig.trigger_slowmo(0.24, 0.22)
	hud.show_event_banner(reason, 1.5, banner_color)

	if fighter.stocks <= 0:
		_match_over = true
		item_spawner.set_enabled(false)
		var player_won := (fighter == enemy_ai)
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if gen != _match_generation:
				return
			hud.show_match_result(player_won)
		)
	else:
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if gen != _match_generation or _match_over:
				return
			var offset_x := -1.2 if fighter == player else 1.2
			fighter.respawn_at_center(Vector3(offset_x, 6.5, 0.0))
		)
