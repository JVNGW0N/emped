extends SceneTree

# Comprehensive Headless Verification for StageId.CLOSED_ARENA ("결계 격투장 (번지 없음 · 벽꽝)")
# Verifies:
#   1) Metadata, stage half extents, open-edge suppression, SunLight SHADOW_ORTHOGONAL
#   2) 4-wall hermetic physics box (thickness >= 2.0m, clear height >= 26.0m, corner seals)
#   3) South camera-side zero-occlusion geometry (curb <= 0.35m, 0.60m translucent barrier shader, 0 ceiling/roof)
#   4) Extreme 38 m/s knockback + vy=22 high-launch across all 4 walls + 4 corners + high-air:
#        - 0% Ring-Out (min_y >= -0.20, stays inside bounds, 0 deaths)
#        - 100% 4-wall wall_splat / wall_bounce activation
#   5) CameraRig & ItemSpawner boundary clamping for CLOSED_ARENA
#   6) Cold/warm build caching & 60fps draw-call/shadow/mesh budget

var _failures: Array[String] = []
var _passed: int = 0

func _init() -> void:
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		var msg := "[FAIL] %s%s" % [label, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)

func _step(frames: int) -> void:
	for _i in frames:
		await physics_frame

func _count_tree_stats(node: Node) -> Dictionary:
	var stats := {
		"meshes": 0,
		"shadow_meshes": 0,
		"omni_lights": 0,
		"dir_lights": 0,
	}
	_walk_stats(node, stats)
	return stats

func _walk_stats(node: Node, stats: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		stats["meshes"] = int(stats["meshes"]) + 1
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			stats["shadow_meshes"] = int(stats["shadow_meshes"]) + 1
	elif node is OmniLight3D:
		stats["omni_lights"] = int(stats["omni_lights"]) + 1
	elif node is DirectionalLight3D:
		stats["dir_lights"] = int(stats["dir_lights"]) + 1
	for ch in node.get_children():
		_walk_stats(ch, stats)

func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for ch in node.get_children():
		_collect_meshes(ch, out)

func _get_wall_box_bounds(wall_body: StaticBody3D) -> Dictionary:
	if wall_body == null:
		return {"ok": false}
	for ch in wall_body.get_children():
		if ch is CollisionShape3D and (ch as CollisionShape3D).shape is BoxShape3D:
			var cs := ch as CollisionShape3D
			var sz: Vector3 = (cs.shape as BoxShape3D).size
			var c: Vector3 = wall_body.global_position + cs.position
			return {
				"ok": true,
				"center": c,
				"size": sz,
				"min": c - sz * 0.5,
				"max": c + sz * 0.5,
			}
	return {"ok": false}

func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate() as MainGame
	root.add_child(main)
	await _step(12)
	main.hud.close_all_modals()
	await _step(4)

	# ------------------------------------------------------------------
	# 1. Stage Metadata & Helper Contract
	# ------------------------------------------------------------------
	var stage_name := ArenaBuilder.get_stage_name(ArenaBuilder.StageId.CLOSED_ARENA)
	_assert(stage_name == "결계 격투장 (번지 없음 · 벽꽝)", "stage_name_exact", "got='%s'" % stage_name)
	var ext := ArenaBuilder.get_stage_half_extents(ArenaBuilder.StageId.CLOSED_ARENA)
	_assert(is_equal_approx(ext.x, 17.5) and is_equal_approx(ext.y, 13.5), "stage_half_extents_exact", "got=%s" % str(ext))

	# Cold build timing & warm rebuild timing
	var t_cold0 := Time.get_ticks_usec()
	main.selected_stage = ArenaBuilder.StageId.CLOSED_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	var cold_build_ms := float(Time.get_ticks_usec() - t_cold0) / 1000.0
	await _step(6)
	_assert(ArenaBuilder.current_stage == ArenaBuilder.StageId.CLOSED_ARENA, "current_stage_is_closed_arena")
	_assert(not ArenaBuilder.is_position_near_open_edge(Vector3(17.0, 0.1, 13.0), 2.0), "no_open_edge_on_closed_floor")
	_assert(not ArenaBuilder.is_position_near_open_edge(Vector3(-17.0, 0.1, -13.0), 2.0), "no_open_edge_nw_corner")

	# Warm rebuild check
	var t_warm0 := Time.get_ticks_usec()
	ArenaBuilder.build_arena(main.arena_node, ArenaBuilder.StageId.CLOSED_ARENA)
	var warm_build_ms := float(Time.get_ticks_usec() - t_warm0) / 1000.0
	await _step(4)

	# ------------------------------------------------------------------
	# 2. Hermetic 4-Wall Collider Geometry, Lighting & Zero-Occlusion Audit
	# ------------------------------------------------------------------
	var sun := main.arena_node.get_node_or_null("SunLight") as DirectionalLight3D
	_assert(
		sun != null and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL,
		"sunlight_orthogonal_contract"
	)

	var nw := _get_wall_box_bounds(main.arena_node.get_node_or_null("NorthClosedWall") as StaticBody3D)
	var sw := _get_wall_box_bounds(main.arena_node.get_node_or_null("SouthClosedWall") as StaticBody3D)
	var ww := _get_wall_box_bounds(main.arena_node.get_node_or_null("WestClosedWall") as StaticBody3D)
	var ew := _get_wall_box_bounds(main.arena_node.get_node_or_null("EastClosedWall") as StaticBody3D)
	var walls_ok := (
		bool(nw.get("ok", false)) and bool(sw.get("ok", false)) and bool(ww.get("ok", false)) and bool(ew.get("ok", false))
		and (nw["size"] as Vector3).z >= 2.0 and (sw["size"] as Vector3).z >= 2.0
		and (ww["size"] as Vector3).x >= 2.0 and (ew["size"] as Vector3).x >= 2.0
		and (nw["max"] as Vector3).y >= 26.0 and (sw["max"] as Vector3).y >= 26.0
		and (ww["max"] as Vector3).y >= 26.0 and (ew["max"] as Vector3).y >= 26.0
		and is_equal_approx((nw["max"] as Vector3).z, -ArenaBuilder.CLOSED_HALF_Z)
		and is_equal_approx((sw["min"] as Vector3).z, ArenaBuilder.CLOSED_HALF_Z)
		and is_equal_approx((ww["max"] as Vector3).x, -ArenaBuilder.CLOSED_HALF_X)
		and is_equal_approx((ew["min"] as Vector3).x, ArenaBuilder.CLOSED_HALF_X)
		and (nw["min"] as Vector3).x <= -ArenaBuilder.CLOSED_HALF_X - 2.0
		and (nw["max"] as Vector3).x >= ArenaBuilder.CLOSED_HALF_X + 2.0
		and (sw["min"] as Vector3).x <= -ArenaBuilder.CLOSED_HALF_X - 2.0
		and (sw["max"] as Vector3).x >= ArenaBuilder.CLOSED_HALF_X + 2.0
	)
	_assert(walls_ok, "four_hermetic_walls_thickness_height_and_corners")

	var south_curb := main.arena_node.get_node_or_null("SouthCurbVisual") as MeshInstance3D
	var south_curb_ok := false
	if south_curb != null and south_curb.mesh is BoxMesh:
		var curb_sz := (south_curb.mesh as BoxMesh).size
		var curb_top := south_curb.global_position.y + curb_sz.y * 0.5
		south_curb_ok = (curb_sz.y <= 0.35 and curb_top <= 0.35 and south_curb.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_assert(south_curb_ok, "south_curb_low_profile_le_0_35m")

	var south_barrier := main.arena_node.get_node_or_null("SouthBarrierField") as MeshInstance3D
	var barrier_ok := false
	if south_barrier != null and south_barrier.material_override is ShaderMaterial:
		var sm := south_barrier.material_override as ShaderMaterial
		var sh_path := sm.shader.resource_path if sm.shader != null else ""
		var qsz := (south_barrier.mesh as QuadMesh).size if south_barrier.mesh is QuadMesh else Vector2.ZERO
		barrier_ok = (
			sh_path.ends_with("arena_barrier_field.gdshader")
			and qsz.y <= 0.65
			and south_barrier.global_position.y + qsz.y * 0.5 <= 0.96
			and south_barrier.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
	_assert(barrier_ok, "south_barrier_shader_and_height_band")

	# Verify ZERO ceiling/roof vertices overhanging playable interior AND ZERO opaque South wall > 0.36m!
	var arena_meshes: Array[MeshInstance3D] = []
	_collect_meshes(main.arena_node, arena_meshes)
	var ceiling_violation := ""
	var south_occlusion_violation := ""
	for mi in arena_meshes:
		if mi.name == "SouthBarrierField" or mi.name == "CloudSeaUpper" or mi.mesh == null:
			continue
		var xf := mi.global_transform
		var sc := mi.mesh.get_surface_count()
		for s in sc:
			var arr := mi.mesh.surface_get_arrays(s)
			if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for v in verts:
				var wv: Vector3 = xf * v
				if ceiling_violation == "" and wv.y > 1.0:
					if absf(wv.x) < (ArenaBuilder.CLOSED_HALF_X - 0.6) and absf(wv.z) < (ArenaBuilder.CLOSED_HALF_Z - 0.6):
						ceiling_violation = "%s vertex=%s" % [mi.name, str(wv)]
				if south_occlusion_violation == "" and wv.y > 0.36:
					if wv.z > (ArenaBuilder.CLOSED_HALF_Z - 0.05) and absf(wv.x) < (ArenaBuilder.CLOSED_HALF_X - 0.05):
						south_occlusion_violation = "%s vertex=%s" % [mi.name, str(wv)]
			if ceiling_violation != "" and south_occlusion_violation != "":
				break
	_assert(ceiling_violation == "", "zero_ceiling_overhang_above_arena", ceiling_violation)
	_assert(south_occlusion_violation == "", "zero_south_opaque_occlusion_above_curb", south_occlusion_violation)

	# ------------------------------------------------------------------
	# 3. 4-Wall Extreme Knockback (38 m/s) + High Launch (vy=22) Physics Test
	#    Verify: 0% Ring-Out AND 100% 4-Wall wall_splat Activation!
	# ------------------------------------------------------------------
	var player: FighterBase = main.player
	var enemy: FighterBase = main._all_fighters[1]
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

	var cardinal_cases: Array[Dictionary] = [
		{"tag": "east_wall", "pos": Vector3(ArenaBuilder.CLOSED_HALF_X - 2.4, 0.1, 0.0), "dir": Vector3.RIGHT, "expect_inward": Vector3.LEFT},
		{"tag": "west_wall", "pos": Vector3(-ArenaBuilder.CLOSED_HALF_X + 2.4, 0.1, 0.0), "dir": Vector3.LEFT, "expect_inward": Vector3.RIGHT},
		{"tag": "north_wall", "pos": Vector3(0.0, 0.1, -ArenaBuilder.CLOSED_HALF_Z + 2.4), "dir": Vector3.FORWARD, "expect_inward": Vector3.BACK},
		{"tag": "south_wall", "pos": Vector3(0.0, 0.1, ArenaBuilder.CLOSED_HALF_Z - 2.4), "dir": Vector3.BACK, "expect_inward": Vector3.FORWARD},
	]
	var ringout_count := 0
	var walls_splatted := 0
	for cc in cardinal_cases:
		var tag: String = str(cc["tag"])
		var start_pos: Vector3 = cc["pos"]
		var hit_dir: Vector3 = cc["dir"]
		var exp_in: Vector3 = cc["expect_inward"]

		player.reset_for_match(start_pos - hit_dir * 2.0, hit_dir)
		enemy.reset_for_match(start_pos, -hit_dir)
		enemy.max_hp = 500.0
		enemy.hp = 500.0
		enemy._wall_bounce_cd = 0.0
		if enemy is EnemyAIFighter:
			(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		await _step(6)

		var hp_after_hit := 0.0
		enemy.receive_hit(player, 15.0, hit_dir, 38.0, 22.0, 1.45, Color.ORANGE, false, true)
		hp_after_hit = enemy.hp

		var saw_splat := false
		var saw_inward_rebound := false
		var min_y := 999.0
		var max_abs_x := 0.0
		var max_abs_z := 0.0
		for _f in 120:
			await physics_frame
			min_y = minf(min_y, enemy.global_position.y)
			max_abs_x = maxf(max_abs_x, absf(enemy.global_position.x))
			max_abs_z = maxf(max_abs_z, absf(enemy.global_position.z))
			if enemy._wall_bounce_cd > 0.0:
				saw_splat = true
				var flat_kb := Vector3(enemy.knockback_vel.x, 0.0, enemy.knockback_vel.z)
				if flat_kb.dot(exp_in) > 4.0:
					saw_inward_rebound = true
			if enemy.is_dead_or_respawning or enemy.global_position.y < -0.20:
				ringout_count += 1
				break

		var wall_dmg_applied := enemy.hp < hp_after_hit - 1.0
		var stayed_inside := (min_y >= -0.20 and max_abs_x <= ArenaBuilder.CLOSED_HALF_X + 0.15 and max_abs_z <= ArenaBuilder.CLOSED_HALF_Z + 0.15 and not enemy.is_dead_or_respawning)
		var splat_ok := saw_splat and saw_inward_rebound and wall_dmg_applied
		if splat_ok:
			walls_splatted += 1
		_assert(
			stayed_inside and splat_ok,
			"extreme_38ms_vy22_%s" % tag,
			"inside=%s(min_y=%.2f maxX=%.2f maxZ=%.2f dead=%s) splat=%s rebound=%s wdmg=%s" % [
				str(stayed_inside), min_y, max_abs_x, max_abs_z, str(enemy.is_dead_or_respawning),
				str(saw_splat), str(saw_inward_rebound), str(wall_dmg_applied)
			]
		)

	_assert(walls_splatted == 4, "all_4_walls_triggered_wall_splat", "count=%d/4" % walls_splatted)

	# Diagonal 4-Corner & High-Air Escape Stress Tests (38 m/s + vy=22 from y=7.5m!)
	var corner_cases: Array[Dictionary] = [
		{"tag": "corner_NE", "pos": Vector3(ArenaBuilder.CLOSED_HALF_X - 2.2, 0.1, -ArenaBuilder.CLOSED_HALF_Z + 2.2), "dir": Vector3(1.0, 0.0, -1.0).normalized()},
		{"tag": "corner_NW", "pos": Vector3(-ArenaBuilder.CLOSED_HALF_X + 2.2, 0.1, -ArenaBuilder.CLOSED_HALF_Z + 2.2), "dir": Vector3(-1.0, 0.0, -1.0).normalized()},
		{"tag": "corner_SE", "pos": Vector3(ArenaBuilder.CLOSED_HALF_X - 2.2, 0.1, ArenaBuilder.CLOSED_HALF_Z - 2.2), "dir": Vector3(1.0, 0.0, 1.0).normalized()},
		{"tag": "corner_SW", "pos": Vector3(-ArenaBuilder.CLOSED_HALF_X + 2.2, 0.1, ArenaBuilder.CLOSED_HALF_Z - 2.2), "dir": Vector3(-1.0, 0.0, 1.0).normalized()},
		{"tag": "high_air_south", "pos": Vector3(0.0, 7.5, ArenaBuilder.CLOSED_HALF_Z - 2.0), "dir": Vector3.BACK},
		{"tag": "high_air_east", "pos": Vector3(ArenaBuilder.CLOSED_HALF_X - 2.0, 7.5, 0.0), "dir": Vector3.RIGHT},
	]
	for ec in corner_cases:
		var tag: String = str(ec["tag"])
		var start_pos: Vector3 = ec["pos"]
		var hit_dir: Vector3 = ec["dir"]
		player.reset_for_match(Vector3.ZERO, hit_dir)
		enemy.reset_for_match(start_pos, -hit_dir)
		enemy.global_position = start_pos
		enemy.max_hp = 500.0
		enemy.hp = 500.0
		enemy._wall_bounce_cd = 0.0
		if enemy is EnemyAIFighter:
			(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		await _step(2)
		enemy.global_position = start_pos
		enemy.receive_hit(player, 12.0, hit_dir, 38.0, 22.0, 1.50, Color.CYAN, false, true)
		var min_y := 999.0
		var max_abs_x := 0.0
		var max_abs_z := 0.0
		var bounced := false
		for _f in 135:
			await physics_frame
			min_y = minf(min_y, enemy.global_position.y)
			max_abs_x = maxf(max_abs_x, absf(enemy.global_position.x))
			max_abs_z = maxf(max_abs_z, absf(enemy.global_position.z))
			if enemy._wall_bounce_cd > 0.0:
				bounced = true
			if enemy.is_dead_or_respawning or enemy.global_position.y < -0.20:
				ringout_count += 1
				break
		var sealed_ok := (min_y >= -0.20 and max_abs_x <= ArenaBuilder.CLOSED_HALF_X + 0.15 and max_abs_z <= ArenaBuilder.CLOSED_HALF_Z + 0.15 and not enemy.is_dead_or_respawning)
		_assert(
			sealed_ok and bounced,
			"sealed_escape_proof_%s" % tag,
			"sealed=%s(min_y=%.2f maxX=%.2f maxZ=%.2f) bounced=%s" % [str(sealed_ok), min_y, max_abs_x, max_abs_z, str(bounced)]
		)

	_assert(ringout_count == 0, "zero_ringouts_across_all_10_extreme_launches", "ringouts=%d" % ringout_count)

	# ------------------------------------------------------------------
	# 4. CameraRig & ItemSpawner Boundary Clamp Checks
	# ------------------------------------------------------------------
	var cf_pos := main.camera_rig._clamped_focus(Vector3(35.0, -4.0, 28.0))
	var cf_neg := main.camera_rig._clamped_focus(Vector3(-35.0, 22.0, -28.0))
	var cam_ok := (
		cf_pos.x <= ArenaBuilder.CLOSED_HALF_X - 2.49
		and cf_pos.z <= ArenaBuilder.CLOSED_HALF_Z - 1.99
		and cf_pos.y >= 0.0
		and cf_neg.x >= -(ArenaBuilder.CLOSED_HALF_X - 2.49)
		and cf_neg.z >= -(ArenaBuilder.CLOSED_HALF_Z - 1.99)
		and cf_neg.y <= 14.01
	)
	_assert(cam_ok, "camera_rig_clamped_inside_closed_walls", "pos=%s neg=%s" % [str(cf_pos), str(cf_neg)])

	var spawner := main.get_node_or_null("ItemSpawner") as ItemSpawner
	var items_ok := (spawner != null)
	if spawner != null:
		spawner.reset_spawner()
		for _i in 20:
			spawner._spawn_random_item()
		var spawned := get_nodes_in_group("field_items")
		items_ok = spawned.size() >= 20
		for it in spawned:
			var p3 := (it as Node3D).position
			if absf(p3.x) > ArenaBuilder.CLOSED_HALF_X - 2.75 or absf(p3.z) > ArenaBuilder.CLOSED_HALF_Z - 2.75:
				items_ok = false
				break
		spawner.reset_spawner()
	_assert(items_ok, "item_spawner_clamped_inside_closed_arena")

	# ------------------------------------------------------------------
	# 5. Performance Budget Verification (60fps Mesh / Shadow / Light Guard)
	# ------------------------------------------------------------------
	var stats := _count_tree_stats(main.arena_node)
	_assert(stats["meshes"] <= 40, "closed_arena_mesh_budget_le_40", "meshes=%d" % stats["meshes"])
	_assert(stats["shadow_meshes"] <= 6, "closed_arena_shadow_budget_le_6", "shadow_meshes=%d" % stats["shadow_meshes"])
	_assert(stats["omni_lights"] == 0, "closed_arena_zero_omni_lights", "omni=%d" % stats["omni_lights"])
	_assert(warm_build_ms < 25.0, "closed_arena_warm_rebuild_fast", "warm_ms=%.2f" % warm_build_ms)

	# 60-frame 4P FFA combat sanity in CLOSED_ARENA
	main.selected_stage = ArenaBuilder.StageId.CLOSED_ARENA
	main.start_mode(MainGame.GameMode.FFA_4P)
	await _step(4)
	var total_ms := 0.0
	for _i in 60:
		var ft0 := Time.get_ticks_usec()
		await process_frame
		total_ms += float(Time.get_ticks_usec() - ft0) / 1000.0
	var avg_ms := total_ms / 60.0
	_assert(avg_ms < 16.67, "closed_arena_ffa4p_60fps_budget", "avg_ms=%.3f" % avg_ms)

	print("=== CLOSED_ARENA SUMMARY ===")
	print("passed=%d failed=%d cold_ms=%.2f warm_ms=%.2f meshes=%d shadow_meshes=%d omni=%d ffa4p_avg_ms=%.3f" % [
		_passed, _failures.size(), cold_build_ms, warm_build_ms,
		stats["meshes"], stats["shadow_meshes"], stats["omni_lights"], avg_ms
	])
	if _failures.is_empty():
		print("VERIFY_CLOSED_ARENA_PASS")
		quit(0)
	else:
		printerr("VERIFY_CLOSED_ARENA_FAIL (%d failures)" % _failures.size())
		quit(1)
