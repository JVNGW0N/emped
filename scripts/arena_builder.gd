class_name ArenaBuilder
extends RefCounted

enum StageId {
	SKY_ARENA,
	ROOFTOP_RING,
}

const ARENA_HALF_X := 11.0
const ARENA_HALF_Z := 8.0
const ROOFTOP_HALF_X := 8.5
const ROOFTOP_HALF_Z := 6.5
const RING_OUT_Y := -8.0

static var current_stage: StageId = StageId.SKY_ARENA

static func get_stage_name(stage: StageId) -> String:
	return "스카이 아레나" if stage == StageId.SKY_ARENA else "옥상 링아웃"

static func build_arena(parent: Node3D, stage: StageId = StageId.SKY_ARENA) -> void:
	current_stage = stage
	for c in parent.get_children():
		c.queue_free()
	if stage == StageId.ROOFTOP_RING:
		_build_environment(parent, true)
		_build_rooftop_stage(parent)
	else:
		_build_environment(parent, false)
		_build_main_floor(parent)
		_build_railings(parent)
		_build_platforms(parent)

static func _build_environment(parent: Node3D, sunset: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-34.0, 42.0, 0.0) if sunset else Vector3(-52.0, 28.0, 0.0)
	sun.light_energy = 1.35 if sunset else 1.25
	sun.light_color = Color(1.0, 0.80, 0.62) if sunset else Color.WHITE
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	parent.add_child(sun)

	var fill_light := DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-30.0, -145.0, 0.0)
	fill_light.light_energy = 0.42 if sunset else 0.35
	fill_light.light_color = Color(0.55, 0.45, 0.85) if sunset else Color(0.75, 0.85, 1.0)
	parent.add_child(fill_light)

	var sky_mat := ProceduralSkyMaterial.new()
	if sunset:
		sky_mat.sky_top_color = Color(0.16, 0.10, 0.28)
		sky_mat.sky_horizon_color = Color(0.92, 0.46, 0.28)
		sky_mat.ground_bottom_color = Color(0.08, 0.06, 0.12)
		sky_mat.ground_horizon_color = Color(0.42, 0.22, 0.24)
	else:
		sky_mat.sky_top_color = Color(0.14, 0.24, 0.44)
		sky_mat.sky_horizon_color = Color(0.48, 0.62, 0.82)
		sky_mat.ground_bottom_color = Color(0.06, 0.08, 0.14)
		sky_mat.ground_horizon_color = Color(0.24, 0.30, 0.42)

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.58
	env.glow_enabled = true
	env.glow_intensity = 0.48

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

static func _build_rooftop_stage(parent: Node3D) -> void:
	# Compact 17m x 13m sunset rooftop ring — all 4 sides open for high-stakes Ring-Outs!
	var floor_body := _create_static_box(
		parent,
		"MainFloor",
		Vector3(0.0, -0.6, 0.0),
		Vector3(ROOFTOP_HALF_X * 2.0, 1.2, ROOFTOP_HALF_Z * 2.0),
		Color(0.25, 0.22, 0.28),
		0.25,
		0.72
	)
	_create_visual_box(floor_body, "InnerRing", Vector3(0.0, 0.605, 0.0), Vector3(11.0, 0.02, 8.0), Color(0.34, 0.28, 0.36))
	var hazard := Color(1.0, 0.42, 0.12)
	_create_visual_box(floor_body, "WHaz", Vector3(-ROOFTOP_HALF_X + 0.35, 0.615, 0.0), Vector3(0.5, 0.02, ROOFTOP_HALF_Z * 2.0 - 0.6), hazard)
	_create_visual_box(floor_body, "EHaz", Vector3(ROOFTOP_HALF_X - 0.35, 0.615, 0.0), Vector3(0.5, 0.02, ROOFTOP_HALF_Z * 2.0 - 0.6), hazard)
	_create_visual_box(floor_body, "NHaz", Vector3(0.0, 0.615, -ROOFTOP_HALF_Z + 0.35), Vector3(ROOFTOP_HALF_X * 2.0 - 0.6, 0.02, 0.5), hazard)
	_create_visual_box(floor_body, "SHaz", Vector3(0.0, 0.615, ROOFTOP_HALF_Z - 0.35), Vector3(ROOFTOP_HALF_X * 2.0 - 0.6, 0.02, 0.5), hazard)

	# 4 corner bumper pillars for awesome Wall Bounce angles!
	var pillar_col := Color(0.88, 0.36, 0.20)
	for cx in [-ROOFTOP_HALF_X + 0.9, ROOFTOP_HALF_X - 0.9]:
		for cz in [-ROOFTOP_HALF_Z + 0.9, ROOFTOP_HALF_Z - 0.9]:
			_create_static_box(parent, "CornerPillar_%d_%d" % [int(cx), int(cz)], Vector3(cx, 1.35, cz), Vector3(1.4, 2.7, 1.4), pillar_col, 0.35, 0.45)

	# Raised center fighting platform
	var center_plat := _create_static_box(parent, "CenterDais", Vector3(0.0, 0.4, 0.0), Vector3(4.6, 0.8, 4.6), Color(0.38, 0.32, 0.44), 0.3, 0.6)
	_create_visual_box(center_plat, "CenterTrim", Vector3(0.0, 0.41, 0.0), Vector3(4.2, 0.04, 4.2), Color(1.0, 0.72, 0.22))

static func _build_main_floor(parent: Node3D) -> void:
	var floor_body := _create_static_box(
		parent,
		"MainFloor",
		Vector3(0.0, -0.6, 0.0),
		Vector3(ARENA_HALF_X * 2.0, 1.2, ARENA_HALF_Z * 2.0),
		Color(0.23, 0.26, 0.32),
		0.35,
		0.75
	)

	_create_visual_box(floor_body, "CenterArenaPad", Vector3(0.0, 0.605, 0.0), Vector3(12.0, 0.02, 9.0), Color(0.28, 0.32, 0.40))
	_create_visual_box(floor_body, "CenterLine", Vector3(0.0, 0.615, 0.0), Vector3(0.18, 0.02, 9.0), Color(0.45, 0.55, 0.72))

	var hazard_color := Color(0.95, 0.62, 0.10)
	_create_visual_box(floor_body, "WestHazard", Vector3(-ARENA_HALF_X + 0.35, 0.615, 0.0), Vector3(0.55, 0.02, ARENA_HALF_Z * 2.0 - 0.6), hazard_color)
	_create_visual_box(floor_body, "EastHazard", Vector3(ARENA_HALF_X - 0.35, 0.615, 0.0), Vector3(0.55, 0.02, ARENA_HALF_Z * 2.0 - 0.6), hazard_color)
	_create_visual_box(floor_body, "SouthHazard", Vector3(0.0, 0.615, ARENA_HALF_Z - 0.35), Vector3(11.0, 0.02, 0.55), hazard_color)

	_create_visual_box(floor_body, "UnderHull", Vector3(0.0, -0.9, 0.0), Vector3(14.0, 0.8, 10.0), Color(0.12, 0.14, 0.19))

static func _build_railings(parent: Node3D) -> void:
	var rail_color := Color(0.42, 0.48, 0.58)
	var post_color := Color(0.18, 0.56, 0.88)

	_create_static_box(parent, "NorthRailWall", Vector3(0.0, 0.8, -ARENA_HALF_Z + 0.2), Vector3(ARENA_HALF_X * 2.0, 1.6, 0.4), rail_color, 0.4, 0.5)
	for x_pos in [-10.5, -5.25, 0.0, 5.25, 10.5]:
		_create_visual_box(parent, "NorthPost_%d" % int(x_pos * 10), Vector3(x_pos, 1.0, -ARENA_HALF_Z + 0.2), Vector3(0.55, 2.0, 0.55), post_color)

	_create_static_box(parent, "SouthWestRail", Vector3(-8.25, 0.75, ARENA_HALF_Z - 0.2), Vector3(5.5, 1.5, 0.4), rail_color, 0.4, 0.5)
	_create_static_box(parent, "SouthEastRail", Vector3(8.25, 0.75, ARENA_HALF_Z - 0.2), Vector3(5.5, 1.5, 0.4), rail_color, 0.4, 0.5)
	for x_pos in [-10.7, -5.6, 5.6, 10.7]:
		_create_visual_box(parent, "SouthPost_%d" % int(x_pos * 10), Vector3(x_pos, 0.95, ARENA_HALF_Z - 0.2), Vector3(0.55, 1.9, 0.55), post_color)

static func _build_platforms(parent: Node3D) -> void:
	var plat_positions := [
		Vector3(-6.4, 1.9, -1.6),
		Vector3(6.4, 1.9, -1.6),
	]
	var plat_size := Vector3(4.2, 0.45, 4.6)

	for i in plat_positions.size():
		var pos: Vector3 = plat_positions[i]
		var plat := _create_static_box(parent, "Platform_%d" % (i + 1), pos, plat_size, Color(0.32, 0.38, 0.48), 0.4, 0.6)
		_create_visual_box(plat, "Trim", Vector3(0.0, 0.235, 0.0), Vector3(plat_size.x - 0.3, 0.04, plat_size.z - 0.3), Color(0.22, 0.72, 0.92))
		_create_static_box(parent, "PlatformPillar_%d" % (i + 1), Vector3(pos.x, pos.y * 0.5 - 0.1, pos.z), Vector3(0.85, pos.y - 0.2, 0.85), Color(0.18, 0.21, 0.28), 0.5, 0.5)

static func _create_static_box(
	parent: Node3D,
	node_name: String,
	pos: Vector3,
	size: Vector3,
	color: Color,
	metallic: float = 0.1,
	roughness: float = 0.8
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_inst.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	parent.add_child(body)
	return body

static func _create_visual_box(parent: Node3D, node_name: String, local_pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	mesh_inst.position = local_pos
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_inst.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
	return mesh_inst

static func is_position_near_open_edge(pos: Vector3, margin: float = 1.8) -> bool:
	if current_stage == StageId.ROOFTOP_RING:
		if absf(pos.x) >= ROOFTOP_HALF_X - margin or absf(pos.z) >= ROOFTOP_HALF_Z - margin:
			return true
		return pos.y < -0.5
	if absf(pos.x) >= ARENA_HALF_X - margin:
		return true
	if pos.z >= ARENA_HALF_Z - margin and absf(pos.x) < 5.7:
		return true
	if pos.y < -0.5:
		return true
	return false
