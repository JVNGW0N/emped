class_name FieldItem
extends Node3D

enum ItemType {
	POWER_BAT,
	BOMB,
}

const DEFAULT_TTL := 25.0

var item_type: ItemType = ItemType.POWER_BAT
var durability: int = 3
var _bob_time: float = 0.0
var _visual: Node3D
var _fall_vel: float = 0.0
var _grounded: bool = false
var _ground_y: float = 0.45
var _ttl: float = DEFAULT_TTL

func setup(type_val: ItemType) -> void:
	item_type = type_val
	durability = 3 if item_type == ItemType.POWER_BAT else 1
	_grounded = false
	_fall_vel = 0.0
	_ttl = DEFAULT_TTL
	_build_visual()

func _ready() -> void:
	add_to_group("field_items")
	if _visual == null:
		_build_visual()

func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	if item_type == ItemType.POWER_BAT:
		var mesh_inst := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.10
		cyl.bottom_radius = 0.06
		cyl.height = 1.25
		mesh_inst.mesh = cyl
		mesh_inst.rotation_degrees = Vector3(0.0, 0.0, 58.0)

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.30, 0.12)
		mat.roughness = 0.55
		mesh_inst.material_override = mat
		_visual.add_child(mesh_inst)
	else:
		var mesh_inst := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.34
		sphere.height = 0.68
		mesh_inst.mesh = sphere

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.09, 0.09, 0.11)
		mat.roughness = 0.35
		mat.metallic = 0.3
		mesh_inst.material_override = mat
		_visual.add_child(mesh_inst)

		var fuse := MeshInstance3D.new()
		var fs := SphereMesh.new()
		fs.radius = 0.09
		fs.height = 0.18
		fuse.mesh = fs
		fuse.position = Vector3(0.0, 0.36, 0.0)
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(1.0, 0.25, 0.08)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.4, 0.1)
		fmat.emission_energy_multiplier = 2.5
		fuse.material_override = fmat
		_visual.add_child(fuse)

	# Ground pickup ring indicator
	var ring := MeshInstance3D.new()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc := CylinderMesh.new()
	disc.top_radius = 0.55
	disc.bottom_radius = 0.55
	disc.height = 0.03
	ring.mesh = disc
	ring.position = Vector3(0.0, -0.35, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.9, 0.3, 0.45) if item_type == ItemType.POWER_BAT else Color(1.0, 0.35, 0.2, 0.45)
	rmat.emission_enabled = true
	rmat.emission = rmat.albedo_color
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	_visual.add_child(ring)

func _physics_process(delta: float) -> void:
	_bob_time += delta
	_ttl -= delta
	if _ttl <= 0.0:
		queue_free()
		return
	if not _grounded:
		_ground_y = 0.45
		var space_state := get_world_3d().direct_space_state if get_world_3d() else null
		if space_state != null:
			var from_pos := Vector3(global_position.x, global_position.y + 0.10, global_position.z)
			var to_pos := Vector3(global_position.x, -12.0, global_position.z)
			var q := PhysicsRayQueryParameters3D.create(from_pos, to_pos)
			q.collision_mask = 1
			var hit := space_state.intersect_ray(q)
			if not hit.is_empty():
				_ground_y = hit["position"].y + 0.45

		if global_position.y > _ground_y:
			_fall_vel += 18.0 * delta
			global_position.y = maxf(_ground_y, global_position.y - _fall_vel * delta)
		if global_position.y <= _ground_y:
			global_position.y = _ground_y
			_fall_vel = 0.0
			_grounded = true
	if is_instance_valid(_visual):
		_visual.rotation.y += 1.8 * delta
		_visual.position.y = sin(_bob_time * 3.5) * 0.08
		_visual.visible = true if _ttl > 4.0 else (fmod(_ttl * 6.0, 1.0) > 0.35)

static func get_item_display_name(type_val: ItemType) -> String:
	return "파워 배트" if type_val == ItemType.POWER_BAT else "투척 폭탄"
