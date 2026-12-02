class_name ItemSpawner
extends Node

const SPAWN_INTERVAL := 10.0
const MAX_ITEMS := 3

var _timer: float = 4.0
var _enabled: bool = true

func reset_spawner() -> void:
	for node in get_tree().get_nodes_in_group("field_items"):
		if is_instance_valid(node):
			node.queue_free()
	_timer = 4.0
	_enabled = true

func set_enabled(val: bool) -> void:
	_enabled = val

func _process(delta: float) -> void:
	if not _enabled:
		return
	var current_items := get_tree().get_nodes_in_group("field_items")
	if current_items.size() >= MAX_ITEMS:
		return

	_timer -= delta
	if _timer <= 0.0:
		_timer = SPAWN_INTERVAL
		_spawn_random_item()

func _spawn_random_item() -> void:
	var item := FieldItem.new()
	var item_type := FieldItem.ItemType.POWER_BAT if randf() < 0.5 else FieldItem.ItemType.BOMB
	var is_rooftop := ArenaBuilder.current_stage == ArenaBuilder.StageId.ROOFTOP_RING
	var half_x: float = ArenaBuilder.ROOFTOP_HALF_X if is_rooftop else ArenaBuilder.ARENA_HALF_X
	var half_z: float = ArenaBuilder.ROOFTOP_HALF_Z if is_rooftop else ArenaBuilder.ARENA_HALF_Z
	var max_x: float = half_x - 3.2
	var max_z: float = half_z - 3.2
	var rx := 0.0
	var rz := 0.0
	for _attempt in range(12):
		rx = randf_range(-max_x, max_x)
		rz = randf_range(-max_z, max_z)
		if ArenaBuilder.is_position_near_open_edge(Vector3(rx, 0.0, rz), 2.8):
			continue
		if is_rooftop and absf(rx) > half_x - 3.6 and absf(rz) > half_z - 3.6:
			continue
		if not is_rooftop and rz < -half_z + 2.2:
			continue
		break
	item.position = Vector3(rx, 6.5, rz)
	add_child(item)
	item.setup(item_type)
