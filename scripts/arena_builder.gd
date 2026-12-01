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
	sun.light_energy = 1.48 if sunset else 1.38
	sun.light_color = Color(1.0, 0.72, 0.48) if sunset else Color(1.0, 0.96, 0.90)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	parent.add_child(sun)

	var sky_mat := ProceduralSkyMaterial.new()
	if sunset:
		sky_mat.sky_top_color = Color(0.08, 0.06, 0.22)
		sky_mat.sky_horizon_color = Color(0.95, 0.38, 0.24)
		sky_mat.ground_bottom_color = Color(0.16, 0.11, 0.26)
		sky_mat.ground_horizon_color = Color(0.58, 0.26, 0.36)
		sky_mat.sun_angle_max = 18.0
	else:
		sky_mat.sky_top_color = Color(0.08, 0.18, 0.42)
		sky_mat.sky_horizon_color = Color(0.42, 0.68, 0.92)
		sky_mat.ground_bottom_color = Color(0.32, 0.52, 0.78)
		sky_mat.ground_horizon_color = Color(0.56, 0.78, 0.96)

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = not OS.has_feature("web")
	env.glow_intensity = 0.32
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.35
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.48, 0.26, 0.35) if sunset else Color(0.46, 0.66, 0.86)
	env.fog_density = 0.0042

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

	# Central Circular Battle Medallion (flattened flush onto MainFloor + zero shadow casting!)
	var cro := _create_visual_cylinder(floor_body, "CenterRingOuter", Vector3(0.0, 0.753, 0.0), 7.6, 7.6, 0.006, Color(0.32, 0.37, 0.48), 0.3, 0.55)
	cro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cri := _create_visual_cylinder(floor_body, "CenterRingInner", Vector3(0.0, 0.756, 0.0), 5.2, 5.2, 0.006, Color(0.22, 0.26, 0.35), 0.35, 0.50)
	cri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var center_neon := _create_visual_torus(floor_body, "CenterNeonRing", Vector3(0.0, 0.759, 0.0), 7.35, 7.62, Color(0.25, 0.84, 1.0), true)
	center_neon.scale = Vector3(1.0, 0.14, 1.0)
	var inner_gold := _create_visual_torus(floor_body, "InnerGoldRing", Vector3(0.0, 0.761, 0.0), 2.35, 2.52, Color(1.0, 0.78, 0.24), true)
	inner_gold.scale = Vector3(1.0, 0.14, 1.0)

	# Striped Danger Hazard Borders along open Ring-Out cliffs!
	var haz_mat := _make_hazard_material()
	_create_visual_box_mat(floor_body, "WestHazard", Vector3(-ARENA_HALF_X + 0.42, 0.754, 0.0), Vector3(0.75, 0.008, ARENA_HALF_Z * 2.0 - 0.8), haz_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(floor_body, "EastHazard", Vector3(ARENA_HALF_X - 0.42, 0.754, 0.0), Vector3(0.75, 0.008, ARENA_HALF_Z * 2.0 - 0.8), haz_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(floor_body, "SouthHazard", Vector3(0.0, 0.754, ARENA_HALF_Z - 0.42), Vector3(15.2, 0.008, 0.75), haz_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
		# 4 crisp perimeter edge strips (0.12m thick, energy 1.1) — fixes full-top white bloom blowout!
		var strip_y := sz.y * 0.5 + 0.018
		var strip_t := 0.12
		var strip_h := 0.035
		var trim_col := Color(0.22, 0.85, 1.0)
		_create_visual_box(plat, "NeonTrimN", Vector3(0.0, strip_y, -sz.z * 0.5 + strip_t * 0.5), Vector3(sz.x, strip_h, strip_t), trim_col, true, 1.1)
		_create_visual_box(plat, "NeonTrimS", Vector3(0.0, strip_y, sz.z * 0.5 - strip_t * 0.5), Vector3(sz.x, strip_h, strip_t), trim_col, true, 1.1)
		_create_visual_box(plat, "NeonTrimW", Vector3(-sz.x * 0.5 + strip_t * 0.5, strip_y, 0.0), Vector3(strip_t, strip_h, maxf(0.2, sz.z - strip_t * 2.0)), trim_col, true, 1.1)
		_create_visual_box(plat, "NeonTrimE", Vector3(sz.x * 0.5 - strip_t * 0.5, strip_y, 0.0), Vector3(strip_t, strip_h, maxf(0.2, sz.z - strip_t * 2.0)), trim_col, true, 1.1)
		_create_visual_cylinder(parent, "PlatPillar_%d" % (i + 1), Vector3(pos.x, pos.y * 0.5 - 0.1, pos.z), 0.55, 0.78, pos.y - 0.2, Color(0.20, 0.24, 0.34), 0.45, 0.45)

	# 4) Atmospheric Background: Floating Sky Islands, Southern Colosseum Rocks & Cloud Sea Layers!
	var bg_islands := [
		Vector3(-34.0, 4.0, -24.0), Vector3(36.0, 6.0, -22.0),
		Vector3(-28.0, -4.0, 20.0), Vector3(30.0, -3.0, 18.0),
		Vector3(0.0, 10.0, -38.0), Vector3(-18.0, 14.0, -34.0),
		Vector3(20.0, 12.0, -32.0),
	]
	for i in bg_islands.size():
		var ip: Vector3 = bg_islands[i]
		var rad := 4.5 + float(i % 3) * 2.2
		_create_visual_cylinder(parent, "SkyIslandTop_%d" % i, ip, rad, rad * 0.85, 1.6, Color(0.28, 0.36, 0.48), 0.15, 0.82).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_cylinder(parent, "SkyIslandBot_%d" % i, ip + Vector3(0.0, -3.2, 0.0), rad * 0.82, 0.5, 4.8, Color(0.18, 0.22, 0.32), 0.1, 0.90).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var giant_arch := _create_visual_torus(parent, "DistantSkyGate", Vector3(0.0, 7.0, -34.0), 13.0, 14.2, Color(0.28, 0.78, 1.0), true, 1.25)
	giant_arch.rotation_degrees = Vector3(82.0, 0.0, 8.0)

	# Southern floating colosseum rocks (z = +16..+36) filling the lower camera vista below the arena!
	var south_rocks := [
		{"pos": Vector3(-22.0, -5.2, 17.5), "r": 3.8, "h": 4.2, "ruin": true},
		{"pos": Vector3(-11.5, -6.8, 22.5), "r": 3.2, "h": 4.6, "ruin": false},
		{"pos": Vector3(-1.5, -7.8, 26.5), "r": 4.4, "h": 5.2, "ruin": true},
		{"pos": Vector3(10.5, -6.4, 21.0), "r": 3.5, "h": 4.4, "ruin": false},
		{"pos": Vector3(23.5, -5.0, 16.5), "r": 4.0, "h": 4.8, "ruin": true},
		{"pos": Vector3(-17.0, -8.4, 31.5), "r": 4.8, "h": 5.8, "ruin": false},
		{"pos": Vector3(5.5, -9.2, 35.5), "r": 5.4, "h": 6.2, "ruin": true},
		{"pos": Vector3(19.0, -7.6, 30.5), "r": 4.2, "h": 5.0, "ruin": false},
	]
	for i in south_rocks.size():
		var sr: Dictionary = south_rocks[i]
		var sp: Vector3 = sr["pos"]
		var r: float = sr["r"]
		var h: float = sr["h"]
		_create_visual_cylinder(parent, "SouthRockCap_%d" % i, sp, r, r * 0.88, 1.2, Color(0.36, 0.44, 0.56), 0.14, 0.78).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_cylinder(parent, "SouthRockBody_%d" % i, sp + Vector3(0.0, -h * 0.5 - 0.5, 0.0), r * 0.84, r * 0.18, h, Color(0.22, 0.28, 0.39), 0.10, 0.88).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if sr["ruin"]:
			_create_visual_cylinder(parent, "SouthRuinPillar_%d" % i, sp + Vector3(r * 0.22, 1.35, -r * 0.15), 0.34, 0.42, 2.2, Color(0.56, 0.64, 0.76), 0.20, 0.55).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Lower opaque sky-cloud base + 1 lightweight upper mist layer (halves full-screen alpha overdraw!)
	_create_visual_plane(parent, "CloudSeaUpper", Vector3(0.0, -13.0, 6.0), Vector2(220.0, 220.0), _make_cloud_sea_material("sky_cloud_upper", Color(0.92, 0.96, 1.0), 0.48, 5.0))
	_create_visual_plane(parent, "CloudSeaLower", Vector3(0.0, -20.0, 8.0), Vector2(300.0, 300.0), _make_cloud_sea_material("sky_cloud_lower", Color(0.68, 0.84, 0.98), 1.0, 3.2, true))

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
	_create_visual_box(floor_body, "TowerShaft", Vector3(0.0, -14.0, 0.0), Vector3(ROOFTOP_HALF_X * 1.92, 26.0, ROOFTOP_HALF_Z * 1.92), Color(0.11, 0.10, 0.16), false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Helipad Center Ring + Glowing "H" Emblem (flattened flush to prevent floor decal clipping)!
	_create_visual_cylinder(floor_body, "HelipadDisc", Vector3(0.0, 0.753, 0.0), 6.2, 6.2, 0.006, Color(0.19, 0.18, 0.25), 0.18, 0.72).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var heli_ring := _create_visual_torus(floor_body, "HelipadRing", Vector3(0.0, 0.759, 0.0), 5.65, 6.05, Color(1.0, 0.76, 0.18), true)
	heli_ring.scale = Vector3(1.0, 0.14, 1.0)
	_create_visual_box(floor_body, "HeliH_L", Vector3(-1.35, 0.756, 0.0), Vector3(0.55, 0.006, 3.6), Color(1.0, 0.84, 0.35), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box(floor_body, "HeliH_R", Vector3(1.35, 0.756, 0.0), Vector3(0.55, 0.006, 3.6), Color(1.0, 0.84, 0.35), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box(floor_body, "HeliH_M", Vector3(0.0, 0.756, 0.0), Vector3(2.8, 0.006, 0.55), Color(1.0, 0.84, 0.35), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Striped Hazard Perimeter
	var haz_mat := _make_hazard_material()
	_create_visual_box_mat(floor_body, "WHaz", Vector3(-ROOFTOP_HALF_X + 0.42, 0.754, 0.0), Vector3(0.72, 0.008, ROOFTOP_HALF_Z * 2.0 - 0.8), haz_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(floor_body, "EHaz", Vector3(ROOFTOP_HALF_X - 0.42, 0.754, 0.0), Vector3(0.72, 0.008, ROOFTOP_HALF_Z * 2.0 - 0.8), haz_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(floor_body, "NHaz", Vector3(0.0, 0.754, -ROOFTOP_HALF_Z + 0.42), Vector3(ROOFTOP_HALF_X * 2.0 - 0.8, 0.008, 0.72), haz_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(floor_body, "SHaz", Vector3(0.0, 0.754, ROOFTOP_HALF_Z - 0.42), Vector3(ROOFTOP_HALF_X * 2.0 - 0.8, 0.008, 0.72), haz_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4 Corner Neon Bumper Towers for stylish Wall Bounces!
	var steel_mat := _make_tiled_material("steel_pillar", Color(0.32, 0.24, 0.36), Color(0.20, 0.14, 0.24), 0.60, 0.35, 0.6)
	for cx in [-ROOFTOP_HALF_X + 1.2, ROOFTOP_HALF_X - 1.2]:
		for cz in [-ROOFTOP_HALF_Z + 1.2, ROOFTOP_HALF_Z - 1.2]:
			var pil := _create_static_box_mat(parent, "CornerPillar_%d_%d" % [int(cx), int(cz)], Vector3(cx, 1.75, cz), Vector3(1.6, 3.5, 1.6), steel_mat)
			_create_visual_box(pil, "NeonBand", Vector3(0.0, 1.25, 0.0), Vector3(1.68, 0.22, 1.68), Color(1.0, 0.36, 0.18), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_cylinder(pil, "Antenna", Vector3(0.0, 2.9, 0.0), 0.05, 0.10, 2.4, Color(0.65, 0.70, 0.78), 0.8, 0.3)
			_create_visual_sphere(pil, "Beacon", Vector3(0.0, 4.15, 0.0), 0.18, Color(1.0, 0.22, 0.22), true)

	# Two Elevated HVAC / Helideck Side Platforms
	var deck_mat := _make_tiled_material("roof_deck", Color(0.36, 0.30, 0.42), Color(0.25, 0.20, 0.32), 0.45, 0.45, 0.4)
	_create_static_box_mat(parent, "RoofDeckL", Vector3(-7.6, 1.35, -3.5), Vector3(4.2, 2.7, 3.6), deck_mat)
	_create_static_box_mat(parent, "RoofDeckR", Vector3(7.6, 1.35, -3.5), Vector3(4.2, 2.7, 3.6), deck_mat)

	# Distant Cyber City Skyline Silhouette (towering north/side + lower southern buildings!)
	var skyline := [
		[-32, -26, 7, 38, 7], [-20, -30, 8, 46, 8], [-8, -32, 9, 54, 9], [6, -34, 8, 48, 8],
		[20, -29, 9, 42, 8], [33, -25, 7, 36, 7], [-36, -6, 7, 32, 8], [37, -4, 7, 34, 8],
		[-34, 14, 8, 28, 7], [34, 15, 8, 30, 7], [-18, 26, 9, 22, 8], [18, 26, 9, 22, 8],
		[-8, 22, 7, 17, 7], [8, 23, 7, 18, 7], [0, 31, 9, 20, 8], [-27, 29, 8, 20, 7], [27, 29, 8, 20, 7],
	]
	for i in skyline.size():
		var b: Array = skyline[i]
		var bx := float(b[0])
		var bz := float(b[1])
		var bw := float(b[2])
		var bh := float(b[3])
		var bd := float(b[4])
		var bldg := _create_visual_box(parent, "Skyscraper_%d" % i, Vector3(bx, bh * 0.5 - 24.0, bz), Vector3(bw, bh, bd), Color(0.10, 0.08, 0.16), false)
		bldg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var neon_col := Color(1.0, 0.40, 0.22) if (i % 2 == 0) else Color(0.25, 0.80, 1.0)
		var rg := _create_visual_box(bldg, "RoofGlow", Vector3(0.0, bh * 0.5 - 0.8, 0.0), Vector3(bw + 0.15, 0.45, bd + 0.15), neon_col, true, 1.25)
		rg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Lower Neon City Grid at y = -24.0 + warm twilight haze clouds below RING_OUT_Y (-9.0)!
	_create_visual_plane(parent, "LowerNeonCityGrid", Vector3(0.0, -24.0, 4.0), Vector2(260.0, 260.0), _make_city_grid_material())
	_create_visual_plane(parent, "SunsetCloudMist", Vector3(0.0, -14.5, 6.0), Vector2(220.0, 220.0), _make_cloud_sea_material("rooftop_mist", Color(0.55, 0.26, 0.42), 0.34, 4.2))

static func _make_tiled_material(key: String, base_col: Color, line_col: Color, metallic: float, roughness: float, uv_tile: float) -> StandardMaterial3D:
	var tex: ImageTexture = _tex_cache.get(key, null)
	if tex == null:
		var sz := 64
		var bytes := PackedByteArray()
		bytes.resize(sz * sz * 4)
		var rng := RandomNumberGenerator.new()
		rng.seed = key.hash()
		var idx := 0
		for y in sz:
			for x in sz:
				var border := (x < 2 or y < 2 or (x >= 31 and x <= 32) or (y >= 31 and y <= 32))
				var c := line_col if border else base_col
				var jitter := rng.randf_range(-0.032, 0.032)
				bytes[idx] = int(clampf(c.r + jitter, 0.0, 1.0) * 255.0)
				bytes[idx + 1] = int(clampf(c.g + jitter, 0.0, 1.0) * 255.0)
				bytes[idx + 2] = int(clampf(c.b + jitter, 0.0, 1.0) * 255.0)
				bytes[idx + 3] = 255
				idx += 4
		var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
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
		var bytes := PackedByteArray()
		bytes.resize(sz * sz * 4)
		var idx := 0
		for y in sz:
			for x in sz:
				var stripe := ((x + y) / 12) % 2 == 0
				if stripe:
					bytes[idx] = 255; bytes[idx + 1] = 173; bytes[idx + 2] = 26; bytes[idx + 3] = 255
				else:
					bytes[idx] = 36; bytes[idx + 1] = 33; bytes[idx + 2] = 41; bytes[idx + 3] = 255
				idx += 4
		var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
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

static func _make_cloud_sea_material(key: String, tint_col: Color, alpha_scale: float, uv_tile: float, is_opaque: bool = false) -> StandardMaterial3D:
	var tex: ImageTexture = _tex_cache.get(key, null)
	if tex == null:
		var sz := 64
		var bytes := PackedByteArray()
		bytes.resize(sz * sz * 4)
		var idx := 0
		for y in sz:
			var fy := (float(y) / float(sz)) * TAU
			for x in sz:
				var fx := (float(x) / float(sz)) * TAU
				var w1 := sin(fx * 2.0 + cos(fy * 2.0)) * 0.5 + 0.5
				var w2 := cos(fx * 3.0 - fy * 2.0 + 1.1) * 0.5 + 0.5
				var w3 := sin(fx * 5.0 + fy * 4.0) * 0.5 + 0.5
				var cloud := clampf(w1 * 0.48 + w2 * 0.34 + w3 * 0.18, 0.0, 1.0)
				var puff := smoothstep(0.24, 0.84, cloud)
				var shade := lerpf(0.76, 1.0, puff)
				var a := 1.0 if is_opaque else clampf(lerpf(0.32, 1.0, puff) * alpha_scale, 0.0, 1.0)
				bytes[idx] = int(clampf(tint_col.r * shade, 0.0, 1.0) * 255.0)
				bytes[idx + 1] = int(clampf(tint_col.g * shade, 0.0, 1.0) * 255.0)
				bytes[idx + 2] = int(clampf(tint_col.b * shade, 0.0, 1.0) * 255.0)
				bytes[idx + 3] = int(a * 255.0)
				idx += 4
		var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if is_opaque else BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY if is_opaque else BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(uv_tile, uv_tile, 1.0)
	return mat

static func _make_city_grid_material() -> StandardMaterial3D:
	var tex: ImageTexture = _tex_cache.get("neon_city_grid", null)
	if tex == null:
		var sz := 64
		var bytes := PackedByteArray()
		bytes.resize(sz * sz * 4)
		var rng := RandomNumberGenerator.new()
		rng.seed = 407721
		var idx := 0
		for y in sz:
			for x in sz:
				var major_road := (x < 2 or y < 2 or (x >= 31 and x <= 32) or (y >= 31 and y <= 32))
				var minor_road := ((x % 16) == 0 or (y % 16) == 0)
				var col := Color(0.05, 0.04, 0.10, 1.0)
				if major_road:
					var inter := (x < 2 and y < 2) or (absi(x - 32) <= 1 and absi(y - 32) <= 1)
					col = Color(1.0, 0.52, 0.22, 1.0) if inter else Color(0.22, 0.78, 1.0, 1.0)
				elif minor_road:
					col = Color(0.45, 0.24, 0.52, 1.0)
				elif (x % 4) >= 1 and (x % 4) <= 2 and (y % 4) >= 1 and (y % 4) <= 2:
					var r := rng.randf()
					if r > 0.86:
						col = Color(1.0, 0.62, 0.26, 1.0)
					elif r > 0.74:
						col = Color(0.26, 0.74, 0.98, 1.0)
					elif r > 0.62:
						col = Color(0.32, 0.18, 0.42, 1.0)
				bytes[idx] = int(col.r * 255.0)
				bytes[idx + 1] = int(col.g * 255.0)
				bytes[idx + 2] = int(col.b * 255.0)
				bytes[idx + 3] = 255
				idx += 4
		var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
		tex = ImageTexture.create_from_image(img)
		_tex_cache["neon_city_grid"] = tex

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 1.25
	mat.roughness = 0.85
	mat.uv1_scale = Vector3(14.0, 14.0, 1.0)
	return mat

static func _create_visual_plane(parent: Node3D, node_name: String, local_pos: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	parent.add_child(mi)
	return mi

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

static func _create_visual_box(parent: Node3D, node_name: String, local_pos: Vector3, size: Vector3, color: Color, emissive: bool = false, emission_energy: float = 1.25) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = clampf(emission_energy, 1.1, 1.4)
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

static func _create_visual_sphere(parent: Node3D, node_name: String, local_pos: Vector3, radius: float, color: Color, emissive: bool = false, emission_energy: float = 1.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = clampf(emission_energy, 1.1, 1.4)
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _create_visual_torus(parent: Node3D, node_name: String, local_pos: Vector3, inner_r: float, outer_r: float, color: Color, emissive: bool = false, emission_energy: float = 1.30) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		mat.emission_energy_multiplier = clampf(emission_energy, 1.1, 1.4)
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
