class_name ArenaBuilder
extends RefCounted

const ARENA_HALF_X := 11.0
const ARENA_HALF_Z := 8.0
const RING_OUT_Y := -8.0

static func build_arena(parent: Node3D) -> void:
	_build_environment(parent)
	_build_main_floor(parent)
	_build_railings(parent)
	_build_platforms(parent)

static func _build_environment(parent: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	parent.add_child(sun)

	var fill_light := DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-30.0, -145.0, 0.0)
	fill_light.light_energy = 0.35
	fill_light.light_color = Color(0.75, 0.85, 1.0)
	parent.add_child(fill_light)

	var sky_mat := ProceduralSkyMaterial.new()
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
	env.ambient_light_energy = 0.55
	env.glow_enabled = true
	env.glow_intensity = 0.45

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

static func _build_main_floor(parent: Node3D) -> void:
	# Floating arena slab: 22m x 1.2m x 16m, top surface at Y = 0.0
	var floor_body := _create_static_box(
		parent,
		"MainFloor",
		Vector3(0.0, -0.6, 0.0),
		Vector3(ARENA_HALF_X * 2.0, 1.2, ARENA_HALF_Z * 2.0),
		Color(0.23, 0.26, 0.32),
		0.35,
		0.75
	)

	# Visual center ring & grid stripes on top of the floor (non-colliding)
	_create_visual_box(
		floor_body,
		"CenterArenaPad",
		Vector3(0.0, 0.605, 0.0),
		Vector3(12.0, 0.02, 9.0),
		Color(0.28, 0.32, 0.40)
	)
	_create_visual_box(
		floor_body,
		"CenterLine",
		Vector3(0.0, 0.615, 0.0),
		Vector3(0.18, 0.02, 9.0),
		Color(0.45, 0.55, 0.72)
	)

	# Ring-Out hazard strips along West (X = -11), East (X = +11), and South center gap
	var hazard_color := Color(0.95, 0.62, 0.10)
	_create_visual_box(floor_body, "WestHazard", Vector3(-ARENA_HALF_X + 0.35, 0.615, 0.0), Vector3(0.55, 0.02, ARENA_HALF_Z * 2.0 - 0.6), hazard_color)
	_create_visual_box(floor_body, "EastHazard", Vector3(ARENA_HALF_X - 0.35, 0.615, 0.0), Vector3(0.55, 0.02, ARENA_HALF_Z * 2.0 - 0.6), hazard_color)
	_create_visual_box(floor_body, "SouthHazard", Vector3(0.0, 0.615, ARENA_HALF_Z - 0.35), Vector3(11.0, 0.02, 0.55), hazard_color)

	# Under-hull floating thruster core visual
	_create_visual_box(
		floor_body,
		"UnderHull",
		Vector3(0.0, -0.9, 0.0),
		Vector3(14.0, 0.8, 10.0),
		Color(0.12, 0.14, 0.19)
	)

static func _build_railings(parent: Node3D) -> void:
	# North side (Z = -8.0): full protective railing wall
	var rail_color := Color(0.42, 0.48, 0.58)
	var post_color := Color(0.18, 0.56, 0.88)

	_create_static_box(parent, "NorthRailWall", Vector3(0.0, 0.8, -ARENA_HALF_Z + 0.2), Vector3(ARENA_HALF_X * 2.0, 1.6, 0.4), rail_color, 0.4, 0.5)
	for x_pos in [-10.5, -5.25, 0.0, 5.25, 10.5]:
		_create_visual_box(parent, "NorthPost_%d" % int(x_pos * 10), Vector3(x_pos, 1.0, -ARENA_HALF_Z + 0.2), Vector3(0.55, 2.0, 0.55), post_color)

	# South side (Z = +8.0): two corner barriers leaving a huge open center Ring-Out gap (X in [-5.5, 5.5] is open)
	# West & East sides (X = ±11.0) are completely open Ring-Out cliffs!
	_create_static_box(parent, "SouthWestRail", Vector3(-8.25, 0.75, ARENA_HALF_Z - 0.2), Vector3(5.5, 1.5, 0.4), rail_color, 0.4, 0.5)
	_create_static_box(parent, "SouthEastRail", Vector3(8.25, 0.75, ARENA_HALF_Z - 0.2), Vector3(5.5, 1.5, 0.4), rail_color, 0.4, 0.5)
	for x_pos in [-10.7, -5.6, 5.6, 10.7]:
		_create_visual_box(parent, "SouthPost_%d" % int(x_pos * 10), Vector3(x_pos, 0.95, ARENA_HALF_Z - 0.2), Vector3(0.55, 1.9, 0.55), post_color)

static func _build_platforms(parent: Node3D) -> void:
	# Two 2nd-floor elevated platforms on left & right sides, reachable by jumping
	var plat_positions := [
		Vector3(-6.4, 1.9, -1.6),
		Vector3(6.4, 1.9, -1.6),
	]
	var plat_size := Vector3(4.2, 0.45, 4.6)

	for i in plat_positions.size():
		var pos: Vector3 = plat_positions[i]
		var plat := _create_static_box(
			parent,
			"Platform_%d" % (i + 1),
			pos,
			plat_size,
			Color(0.32, 0.38, 0.48),
			0.4,
			0.6
		)
		# Accent trim on platform edges
		_create_visual_box(
			plat,
			"Trim",
			Vector3(0.0, 0.235, 0.0),
			Vector3(plat_size.x - 0.3, 0.04, plat_size.z - 0.3),
			Color(0.22, 0.72, 0.92)
		)
		# Support pillar underneath
		_create_static_box(
			parent,
			"PlatformPillar_%d" % (i + 1),
			Vector3(pos.x, pos.y * 0.5 - 0.1, pos.z),
			Vector3(0.85, pos.y - 0.2, 0.85),
			Color(0.18, 0.21, 0.28),
			0.5,
			0.5
		)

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

static func _create_visual_box(
	parent: Node3D,
	node_name: String,
	local_pos: Vector3,
	size: Vector3,
	color: Color
) -> MeshInstance3D:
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
	# West & East edges are completely open Ring-Out cliffs
	if absf(pos.x) >= ARENA_HALF_X - margin:
		return true
	# South edge center gap (X in [-5.5, 5.5]) is open Ring-Out
	if pos.z >= ARENA_HALF_Z - margin and absf(pos.x) < 5.7:
		return true
	# Off floor vertically
	if pos.y < -0.5:
		return true
	return false
