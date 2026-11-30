class_name CameraRig
extends Node3D

@export var follow_speed: float = 6.5
@export var base_offset: Vector3 = Vector3(0.0, 12.8, 13.8)
@export var pitch_degrees: float = -42.5

var target_a: Node3D
var target_b: Node3D
var camera: Camera3D

func _ready() -> void:
	camera = get_node_or_null("Camera3D")
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.fov = 46.0
	camera.current = true
	camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	position = base_offset

func set_targets(a: Node3D, b: Node3D) -> void:
	target_a = a
	target_b = b

func _process(delta: float) -> void:
	var focus := Vector3.ZERO
	var separation := 0.0

	if is_instance_valid(target_a) and is_instance_valid(target_b):
		var pa := _clamped_focus(target_a.global_position)
		var pb := _clamped_focus(target_b.global_position)
		focus = (pa + pb) * 0.5
		separation = pa.distance_to(pb)
	elif is_instance_valid(target_a):
		focus = _clamped_focus(target_a.global_position)
	elif is_instance_valid(target_b):
		focus = _clamped_focus(target_b.global_position)

	var zoom_extra := clampf((separation - 6.0) * 0.45, 0.0, 6.5)
	var desired_pos := focus + base_offset + Vector3(0.0, zoom_extra * 0.75, zoom_extra * 0.85)
	global_position = global_position.lerp(desired_pos, clampf(follow_speed * delta, 0.0, 1.0))

func _clamped_focus(pos: Vector3) -> Vector3:
	return Vector3(
		clampf(pos.x, -11.0, 11.0),
		clampf(pos.y, -2.0, 5.0),
		clampf(pos.z, -8.0, 8.0)
	)
