class_name ArenaBuilder
extends RefCounted

enum StageId {
	SKY_ARENA,
	ROOFTOP_RING,
}

# Expanded GetAmped-scale battle arenas (~2.4x wider than original prototype!)
const ARENA_HALF_X := 16.5
const ARENA_HALF_Z := 12.5
const ROOFTOP_HALF_X := 13.5
const ROOFTOP_HALF_Z := 10.5
const RING_OUT_Y := -9.0

static var current_stage: StageId = StageId.SKY_ARENA
static var _tex_cache: Dictionary = {}

static func get_stage_name(stage: StageId) -> String:
	return "천공 콜로세움 (광활)" if stage == StageId.SKY_ARENA else "네온 타워 옥상 (링아웃)"

static func build_arena(parent: Node3D, stage: StageId = StageId.SKY_ARENA) -> void:
	current_stage = stage
	for c in parent.get_children():
		c.queue_free()
	if stage == StageId.ROOFTOP_RING:
		_build_environment(parent, true)
		_build_rooftop_stage(parent)
	else:
		_build_environment(parent, false)
		_build_sky_colosseum(parent)

static func _build_environment(parent: Node3D, sunset: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-30.0, 46.0, 0.0) if sunset else Vector3(-48.0, 32.0, 0.0)
	sun.light_energy = 1.55 if sunset else 1.40
	sun.light_color = Color(1.0, 0.72, 0.48) if sunset else Color(1.0, 0.96, 0.90)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 95.0
	parent.add_child(sun)

	var fill_light := DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-26.0, -142.0, 0.0)
	fill_light.light_energy = 0.55 if sunset else 0.48
	fill_light.light_color = Color(0.45, 0.42, 0.95) if sunset else Color(0.55, 0.78, 1.0)
	parent.add_child(fill_light)

	var sky_mat := ProceduralSkyMaterial.new()
	if sunset:
		sky_mat.sky_top_color = Color(0.08, 0.06, 0.22)
		sky_mat.sky_horizon_color = Color(0.95, 0.38, 0.24)
		sky_mat.ground_bottom_color = Color(0.04, 0.03, 0.09)
		sky_mat.ground_horizon_color = Color(0.32, 0.14, 0.22)
		sky_mat.sun_angle_max = 18.0
	else:
		sky_mat.sky_top_color = Color(0.08, 0.18, 0.42)
		sky_mat.sky_horizon_color = Color(0.42, 0.68, 0.92)
		sky_mat.ground_bottom_color = Color(0.05, 0.09, 0.18)
		sky_mat.ground_horizon_color = Color(0.24, 0.38, 0.58)

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.22
	env.fog_enabled = true
	env.fog_light_color = Color(0.45, 0.24, 0.32) if sunset else Color(0.38, 0.56, 0.78)
	env.fog_density = 0.0045

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

static func _build_sky_colosseum(parent: Node3D) -> void:
	# 1) Massive textured stone colosseum deck (33m x 25m)
	var floor_mat := _make_tiled_material("stone_floor", Color(0.26, 0.30, 0.38), Color(0.18, 0.21, 0.28), 0.22, 0.68, 0.22)
	var floor_body := _create_static_box_mat(
		parent,
		"MainFloor",
		Vector3(0.0, -0.75, 0.0),
		Vector3(ARENA_HALF_X * 2.0, 1.5, ARENA_HALF_Z * 2.0),
		floor_mat
	)

	# Stepped architectural underside & glowing floating core below stage
	_create_visual_cylinder(floor_body, "UnderCoreBase", Vector3(0.0, -1.6, 0.0), 11.5, 5.5, 2.2, Color(0.12, 0.15, 0.22), 0.55, 0.45)
	_create_visual_torus(floor_body, "UnderEnergyRing", Vector3(0.0, -1.35, 0.0), 8.2, 8.8, Color(0.20, 0.78, 1.0), true)

	# Central Circular Battle Medallion (breaks up boxy look!)
	_create_visual_cylinder(floor_body, "CenterRingOuter", Vector3(0.0, 0.76, 0.0), 7.6, 7.6, 0.04, Color(0.32, 0.37, 0.48), 0.3, 0.55)
	_create_visual_cylinder(floor_body, "CenterRingInner", Vector3(0.0, 0.78, 0.0), 5.2, 5.2, 0.04, Color(0.22, 0.26, 0.35), 0.35, 0.50)
	_create_visual_torus(floor_body, "CenterNeonRing", Vector3(0.0, 0.79, 0.0), 7.35, 7.62, Color(0.25, 0.84, 1.0), true)
	_create_visual_torus(floor_body, "InnerGoldRing", Vector3(0.0, 0.80, 0.0), 2.35, 2.52, Color(1.0, 0.78, 0.24), true)

	# Striped Danger Hazard Borders along open Ring-Out cliffs!
	var haz_mat := _make_hazard_material()
	_create_visual_box_mat(floor_body, "WestHazard", Vector3(-ARENA_HALF_X + 0.42, 0.765, 0.0), Vector3(0.75, 0.03, ARENA_HALF_Z * 2.0 - 0.8), haz_mat)
	_create_visual_box_mat(floor_body, "EastHazard", Vector3(ARENA_HALF_X - 0.42, 0.765, 0.0), Vector3(0.75, 0.03, ARENA_HALF_Z * 2.0 - 0.8), haz_mat)
	_create_visual_box_mat(floor_body, "SouthHazard", Vector3(0.0, 0.765, ARENA_HALF_Z - 0.42), Vector3(15.2, 0.03, 0.75), haz_mat)

	# 2) North Colosseum Wall + Cylindrical Marble Columns + Glowing Lantern Orbs
	var wall_mat := _make_tiled_material("marble_wall", Color(0.46, 0.52, 0.62), Color(0.32, 0.38, 0.48), 0.35, 0.48, 0.45)
	_create_static_box_mat(parent, "NorthRailWall", Vector3(0.0, 1.0, -ARENA_HALF_Z + 0.35), Vector3(ARENA_HALF_X * 2.0, 2.0, 0.7), wall_mat)
	for x_pos in [-15.5, -10.3, -5.1, 0.0, 5.1, 10.3, 15.5]:
		_create_visual_cylinder(parent, "NorthCol_%d" % int(x_pos * 10), Vector3(x_pos, 2.6, -ARENA_HALF_Z + 0.35), 0.46, 0.56, 5.2, Color(0.55, 0.62, 0.74), 0.25, 0.42)
		_create_visual_sphere(parent, "NorthOrb_%d" % int(x_pos * 10), Vector3(x_pos, 5.45, -ARENA_HALF_Z + 0.35), 0.42, Color(0.30, 0.88, 1.0), true)

	# South-West & South-East Corner Walls (leaving center 15m wide open for dramatic Ring-Outs!)
	_create_static_box_mat(parent, "SouthWestRail", Vector3(-12.2, 0.85, ARENA_HALF_Z - 0.3), Vector3(8.6, 1.7, 0.6), wall_mat)
	_create_static_box_mat(parent, "SouthEastRail", Vector3(12.2, 0.85, ARENA_HALF_Z - 0.3), Vector3(8.6, 1.7, 0.6), wall_mat)
	for x_pos in [-16.0, -8.0, 8.0, 16.0]:
		_create_visual_cylinder(parent, "SouthCol_%d" % int(x_pos * 10), Vector3(x_pos, 1.35, ARENA_HALF_Z - 0.3), 0.42, 0.48, 2.7, Color(0.45, 0.52, 0.64), 0.3, 0.45)
		_create_visual_sphere(parent, "SouthOrb_%d" % int(x_pos * 10), Vector3(x_pos, 2.9, ARENA_HALF_Z - 0.3), 0.32, Color(1.0, 0.75, 0.22), true)

	# 3) Elevated Side Battle Platforms (Left covers (-8.0, 0.0) for test compatibility!) + Step-ups
	var plat_mat := _make_tiled_material("metal_plat", Color(0.34, 0.40, 0.52), Color(0.22, 0.26, 0.36), 0.52, 0.38, 0.35)
	var plat_defs := [
		{"pos": Vector3(-9.0, 2.0, -1.0), "size": Vector3(5.6, 0.5, 6.2)},
		{"pos": Vector3(9.0, 2.0, -1.0), "size": Vector3(5.6, 0.5, 6.2)},
		{"pos": Vector3(0.0, 3.2, -7.8), "size": Vector3(8.8, 0.5, 3.8)},
	]
	for i in plat_defs.size():
		var pd: Dictionary = plat_defs[i]
		var pos: Vector3 = pd["pos"]
		var sz: Vector3 = pd["size"]
		var plat := _create_static_box_mat(parent, "Platform_%d" % (i + 1), pos, sz, plat_mat)
		_create_visual_box(plat, "NeonTrim", Vector3(0.0, sz.y * 0.5 + 0.02, 0.0), Vector3(sz.x - 0.35, 0.04, sz.z - 0.35), Color(0.22, 0.85, 1.0), true)
		_create_visual_cylinder(parent, "PlatPillar_%d" % (i + 1), Vector3(pos.x, pos.y * 0.5 - 0.1, pos.z), 0.55, 0.78, pos.y - 0.2, Color(0.20, 0.24, 0.34), 0.45, 0.45)

	# 4) Atmospheric Background: Floating Sky Islands & Ancient Ring Arches!
	var bg_islands := [
		Vector3(-34.0, 4.0, -24.0), Vector3(36.0, 6.0, -22.0),
		Vector3(-28.0, -4.0, 20.0), Vector3(30.0, -3.0, 18.0),
		Vector3(0.0, 10.0, -38.0), Vector3(-18.0, 14.0, -34.0),
		Vector3(20.0, 12.0, -32.0),
	]
	for i in bg_islands.size():
		var ip: Vector3 = bg_islands[i]
		var rad := 4.5 + float(i % 3) * 2.2
		_create_visual_cylinder(parent, "SkyIslandTop_%d" % i, ip, rad, rad * 0.85, 1.6, Color(0.28, 0.36, 0.48), 0.15, 0.82)
		_create_visual_cylinder(parent, "SkyIslandBot_%d" % i, ip + Vector3(0.0, -3.2, 0.0), rad * 0.82, 0.5, 4.8, Color(0.18, 0.22, 0.32), 0.1, 0.90)
	var giant_arch := _create_visual_torus(parent, "DistantSkyGate", Vector3(0.0, 7.0, -34.0), 13.0, 14.2, Color(0.28, 0.78, 1.0), true)
	giant_arch.rotation_degrees = Vector3(82.0, 0.0, 8.0)

static func _build_rooftop_stage(parent: Node3D) -> void:
	# Expanded 27m x 21m Sunset Neon Skyscraper Rooftop — all 4 sides open for epic Ring-Outs!
	var roof_mat := _make_tiled_material("rooftop_conc", Color(0.24, 0.23, 0.30), Color(0.17, 0.16, 0.22), 0.15, 0.78, 0.25)
	var floor_body := _create_static_box_mat(
		parent,
		"MainFloor",
		Vector3(0.0, -0.75, 0.0),
		Vector3(ROOFTOP_HALF_X * 2.0, 1.5, ROOFTOP_HALF_Z * 2.0),
		roof_mat
	)
	# Deep skyscraper tower body beneath rooftop
	_create_visual_box(floor_body, "TowerShaft", Vector3(0.0, -14.0, 0.0), Vector3(ROOFTOP_HALF_X * 1.92, 26.0, ROOFTOP_HALF_Z * 1.92), Color(0.11, 0.10, 0.16), false)

	# Helipad Center Ring + Glowing "H" Emblem!
	_create_visual_cylinder(floor_body, "HelipadDisc", Vector3(0.0, 0.76, 0.0), 6.2, 6.2, 0.03, Color(0.19, 0.18, 0.25), 0.18, 0.72)
	_create_visual_torus(floor_body, "HelipadRing", Vector3(0.0, 0.78, 0.0), 5.65, 6.05, Color(1.0, 0.76, 0.18), true)
	_create_visual_box(floor_body, "HeliH_L", Vector3(-1.35, 0.78, 0.0), Vector3(0.55, 0.03, 3.6), Color(1.0, 0.84, 0.35), true)
	_create_visual_box(floor_body, "HeliH_R", Vector3(1.35, 0.78, 0.0), Vector3(0.55, 0.03, 3.6), Color(1.0, 0.84, 0.35), true)
	_create_visual_box(floor_body, "HeliH_M", Vector3(0.0, 0.78, 0.0), Vector3(2.8, 0.03, 0.55), Color(1.0, 0.84, 0.35), true)

	# Striped Hazard Perimeter
	var haz_mat := _make_hazard_material()
	_create_visual_box_mat(floor_body, "WHaz", Vector3(-ROOFTOP_HALF_X + 0.42, 0.77, 0.0), Vector3(0.72, 0.03, ROOFTOP_HALF_Z * 2.0 - 0.8), haz_mat)
	_create_visual_box_mat(floor_body, "EHaz", Vector3(ROOFTOP_HALF_X - 0.42, 0.77, 0.0), Vector3(0.72, 0.03, ROOFTOP_HALF_Z * 2.0 - 0.8), haz_mat)
	_create_visual_box_mat(floor_body, "NHaz", Vector3(0.0, 0.77, -ROOFTOP_HALF_Z + 0.42), Vector3(ROOFTOP_HALF_X * 2.0 - 0.8, 0.03, 0.72), haz_mat)
	_create_visual_box_mat(floor_body, "SHaz", Vector3(0.0, 0.77, ROOFTOP_HALF_Z - 0.42), Vector3(ROOFTOP_HALF_X * 2.0 - 0.8, 0.03, 0.72), haz_mat)

	# 4 Corner Neon Bumper Towers for stylish Wall Bounces!
	var steel_mat := _make_tiled_material("steel_pillar", Color(0.32, 0.24, 0.36), Color(0.20, 0.14, 0.24), 0.60, 0.35, 0.6)
	for cx in [-ROOFTOP_HALF_X + 1.2, ROOFTOP_HALF_X - 1.2]:
		for cz in [-ROOFTOP_HALF_Z + 1.2, ROOFTOP_HALF_Z - 1.2]:
			var pil := _create_static_box_mat(parent, "CornerPillar_%d_%d" % [int(cx), int(cz)], Vector3(cx, 1.75, cz), Vector3(1.6, 3.5, 1.6), steel_mat)
			_create_visual_box(pil, "NeonBand", Vector3(0.0, 1.25, 0.0), Vector3(1.68, 0.22, 1.68), Color(1.0, 0.36, 0.18), true)
			_create_visual_cylinder(pil, "Antenna", Vector3(0.0, 2.9, 0.0), 0.05, 0.10, 2.4, Color(0.65, 0.70, 0.78), 0.8, 0.3)
			_create_visual_sphere(pil, "Beacon", Vector3(0.0, 4.15, 0.0), 0.18, Color(1.0, 0.22, 0.22), true)

	# Two Elevated HVAC / Helideck Side Platforms
	var deck_mat := _make_tiled_material("roof_deck", Color(0.36, 0.30, 0.42), Color(0.25, 0.20, 0.32), 0.45, 0.45, 0.4)
	_create_static_box_mat(parent, "RoofDeckL", Vector3(-7.6, 1.35, -3.5), Vector3(4.2, 2.7, 3.6), deck_mat)
	_create_static_box_mat(parent, "RoofDeckR", Vector3(7.6, 1.35, -3.5), Vector3(4.2, 2.7, 3.6), deck_mat)

	# Distant Cyber City Skyline Silhouette (16 towering buildings with glowing neon strips!)
	var skyline := [
		[-32, -26, 7, 38, 7], [-20, -30, 8, 46, 8], [-8, -32, 9, 54, 9], [6, -34, 8, 48, 8],
		[20, -29, 9, 42, 8], [33, -25, 7, 36, 7], [-36, -6, 7, 32, 8], [37, -4, 7, 34, 8],
		[-34, 14, 8, 28, 7], [34, 15, 8, 30, 7], [-18, 26, 9, 26, 8], [18, 26, 9, 26, 8],
	]
	for i in skyline.size():
		var b: Array = skyline[i]
		var bx := float(b[0])
		var bz := float(b[1])
		var bw := float(b[2])
		var bh := float(b[3])
		var bd := float(b[4])
		var bldg := _create_visual_box(parent, "Skyscraper_%d" % i, Vector3(bx, bh * 0.5 - 24.0, bz), Vector3(bw, bh, bd), Color(0.10, 0.08, 0.16), false)
		var neon_col := Color(1.0, 0.40, 0.22) if (i % 2 == 0) else Color(0.25, 0.80, 1.0)
		_create_visual_box(bldg, "RoofGlow", Vector3(0.0, bh * 0.5 - 0.8, 0.0), Vector3(bw + 0.15, 0.45, bd + 0.15), neon_col, true)

static func _make_tiled_material(key: String, base_col: Color, line_col: Color, metallic: float, roughness: float, uv_tile: float) -> StandardMaterial3D:
	var tex: ImageTexture = _tex_cache.get(key, null)
	if tex == null:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = key.hash()
		for y in sz:
			for x in sz:
				var border := (x < 3 or y < 3 or (x >= 63 and x <= 65) or (y >= 63 and y <= 65))
				var c := line_col if border else base_col
				var jitter := rng.randf_range(-0.032, 0.032)
				img.set_pixel(x, y, Color(clampf(c.r + jitter, 0.0, 1.0), clampf(c.g + jitter, 0.0, 1.0), clampf(c.b + jitter, 0.0, 1.0), 1.0))
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.metallic = metallic
	mat.roughness = roughness
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * uv_tile
	return mat

static func _make_hazard_material() -> StandardMaterial3D:
	var tex: ImageTexture = _tex_cache.get("hazard_stripe", null)
	if tex == null:
		var sz := 64
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in sz:
			for x in sz:
				var stripe := ((x + y) / 12) % 2 == 0
				img.set_pixel(x, y, Color(1.0, 0.68, 0.10) if stripe else Color(0.14, 0.13, 0.16))
		tex = ImageTexture.create_from_image(img)
		_tex_cache["hazard_stripe"] = tex
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.45
	mat.emission_enabled = true
	mat.emission = Color(0.42, 0.24, 0.04)
	mat.emission_energy_multiplier = 0.6
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.85
	return mat

static func _create_static_box_mat(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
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
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	parent.add_child(body)
	return body

static func _create_visual_box_mat(parent: Node3D, node_name: String, local_pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	mesh_inst.position = local_pos
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_inst.mesh = mesh
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
	return mesh_inst

static func _create_visual_box(parent: Node3D, node_name: String, local_pos: Vector3, size: Vector3, color: Color, emissive: bool = false) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.0
	return _create_visual_box_mat(parent, node_name, local_pos, size, mat)

static func _create_visual_cylinder(parent: Node3D, node_name: String, local_pos: Vector3, top_r: float, bot_r: float, height: float, color: Color, metallic: float = 0.2, roughness: float = 0.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = 24
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _create_visual_sphere(parent: Node3D, node_name: String, local_pos: Vector3, radius: float, color: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.6
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _create_visual_torus(parent: Node3D, node_name: String, local_pos: Vector3, inner_r: float, outer_r: float, color: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = 32
	tm.ring_segments = 16
	mi.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.2
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func is_position_near_open_edge(pos: Vector3, margin: float = 2.0) -> bool:
	if current_stage == StageId.ROOFTOP_RING:
		if absf(pos.x) >= ROOFTOP_HALF_X - margin or absf(pos.z) >= ROOFTOP_HALF_Z - margin:
			return true
		return pos.y < -0.5
	if absf(pos.x) >= ARENA_HALF_X - margin:
		return true
	if pos.z >= ARENA_HALF_Z - margin and absf(pos.x) < 8.0:
		return true
	if pos.y < -0.5:
		return true
	return false
