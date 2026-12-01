extends SceneTree

# Comprehensive Performance Benchmark & Regression Guard for EMPED
# Measures:
#  1) 4P FFA + Awakening build spikes (Susanoo, Kaido Dragon, Kaido Hybrid) & frame avg/p95/max (ms)
#  2) Scene tree counts: MeshInstance3D (total / shadow-casting / UI-SubViewport), OmniLight3D, SubViewport (total / active)
#  3) ui.gd _process() & _refresh_hud() 60-frame CPU cost + object allocation delta
#  4) Arena build & VFX spawn burst timings

func _init() -> void:
	call_deferred("_run")

func _count_tree_stats(node: Node, in_subviewport: bool = false) -> Dictionary:
	var stats := {
		"nodes": 0,
		"meshes": 0,
		"shadow_meshes": 0,
		"subviewport_meshes": 0,
		"omni_lights": 0,
		"dir_lights": 0,
		"spot_lights": 0,
		"subviewports": 0,
		"active_subviewports": 0,
		"gpu_particles": 0,
	}
	_walk_stats(node, in_subviewport, stats)
	return stats

func _walk_stats(node: Node, in_subviewport: bool, stats: Dictionary) -> void:
	stats["nodes"] = int(stats["nodes"]) + 1
	var now_in_vp := in_subviewport
	if node is SubViewport:
		var sv := node as SubViewport
		stats["subviewports"] = int(stats["subviewports"]) + 1
		if sv.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			stats["active_subviewports"] = int(stats["active_subviewports"]) + 1
		now_in_vp = true
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		stats["meshes"] = int(stats["meshes"]) + 1
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			stats["shadow_meshes"] = int(stats["shadow_meshes"]) + 1
		if now_in_vp:
			stats["subviewport_meshes"] = int(stats["subviewport_meshes"]) + 1
	elif node is OmniLight3D:
		stats["omni_lights"] = int(stats["omni_lights"]) + 1
	elif node is DirectionalLight3D:
		stats["dir_lights"] = int(stats["dir_lights"]) + 1
	elif node is SpotLight3D:
		stats["spot_lights"] = int(stats["spot_lights"]) + 1
	elif node is GPUParticles3D:
		stats["gpu_particles"] = int(stats["gpu_particles"]) + 1

	for ch in node.get_children():
		_walk_stats(ch, now_in_vp, stats)

func _percentile_sorted(sorted_vals: Array[float], pct: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(ceil(float(sorted_vals.size()) * pct)) - 1, 0, sorted_vals.size() - 1)
	return sorted_vals[idx]

func _run() -> void:
	var t_boot0 := Time.get_ticks_usec()
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate() as MainGame
	root.add_child(main)
	await process_frame
	await process_frame
	var boot_ms := float(Time.get_ticks_usec() - t_boot0) / 1000.0

	# Ensure combat state (modals closed)
	main.hud.close_all_modals()
	await process_frame

	# ------------------------------------------------------------------
	# 1. Start 4P FFA + Measure Awakening Build Spikes (Susanoo & Kaido)
	# ------------------------------------------------------------------
	main.start_mode(MainGame.GameMode.FFA_4P)
	await process_frame
	await process_frame

	var p: FighterBase = main.player
	var f1: FighterBase = main._all_fighters[1]
	var f2: FighterBase = main._all_fighters[2]
	var f3: FighterBase = main._all_fighters[3]
	for f in main._all_fighters:
		f.training_infinite_mp = true
		if f is EnemyAIFighter:
			(f as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

	# Susanoo Cold & Warm Spike
	p.equip_accessory(CharacterStyleData.AccessoryId.NARUTO_ITACHI)
	await process_frame
	p.awakening_gauge = 100.0
	var t0 := Time.get_ticks_usec()
	var ok_sus_cold := p.try_activate_awakening()
	var sus_cold_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	assert(ok_sus_cold, "Susanoo cold activation failed")
	p._end_awakening()
	await process_frame

	p.awakening_gauge = 100.0
	t0 = Time.get_ticks_usec()
	var ok_sus_warm := p.try_activate_awakening()
	var sus_warm_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	assert(ok_sus_warm, "Susanoo warm activation failed")
	p._end_awakening()
	await process_frame

	# Kaido Dragon + Hybrid Cold & Warm Spike
	p.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	await process_frame
	p.awakening_gauge = 100.0
	t0 = Time.get_ticks_usec()
	var ok_kd_cold := p.try_activate_awakening()
	var kd_cold_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	assert(ok_kd_cold, "Kaido Dragon cold activation failed")

	p._awakening_stage_lock = 0.0
	t0 = Time.get_ticks_usec()
	var ok_kh_cold := p.try_activate_awakening()
	var kh_cold_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	assert(ok_kh_cold, "Kaido Hybrid cold activation failed")
	p._end_awakening()
	await process_frame

	p.awakening_gauge = 100.0
	t0 = Time.get_ticks_usec()
	p.try_activate_awakening()
	var kd_warm_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	p._awakening_stage_lock = 0.0
	t0 = Time.get_ticks_usec()
	p.try_activate_awakening()
	var kh_warm_ms := float(Time.get_ticks_usec() - t0) / 1000.0

	# Awaken remaining 3 fighters in 4P FFA (Susanoo + LoL Yasuo + LoL Zed)
	f1.equip_accessory(CharacterStyleData.AccessoryId.NARUTO_ITACHI)
	f2.equip_accessory(CharacterStyleData.AccessoryId.LOL_YASUO)
	f3.equip_accessory(CharacterStyleData.AccessoryId.LOL_ZED)
	await process_frame
	t0 = Time.get_ticks_usec()
	for f in [f1, f2, f3]:
		f.awakening_gauge = 100.0
		f.try_activate_awakening()
	var ffa_3bots_awk_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	await process_frame

	# ------------------------------------------------------------------
	# 2. Scene Tree Counts during 4P FFA Awakened Combat
	# ------------------------------------------------------------------
	var combat_stats := _count_tree_stats(main)
	# Also verify Lobby / WaitingRoom / MyRoom SubViewport gating in non-combat vs combat
	assert(combat_stats["active_subviewports"] == 0, "Expected 0 active SubViewports during combat, got %d" % combat_stats["active_subviewports"])

	# ------------------------------------------------------------------
	# 3. 120-Frame 4P FFA Awakened Combat + VFX Frame Time Benchmark
	# ------------------------------------------------------------------
	var frame_times_ms: Array[float] = []
	var max_frame_ms := 0.0
	var total_frame_ms := 0.0
	var vfx_colors := [Color(1.0, 0.35, 0.08), Color(0.25, 0.88, 1.0), Color(0.95, 0.16, 0.45), Color(0.62, 0.22, 0.98)]

	var t_vfx0 := Time.get_ticks_usec()
	var vfx_obj0 := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	for k in 10:
		var pos := Vector3(float(k % 4) - 1.5, 1.0, 0.0)
		var col: Color = vfx_colors[k % vfx_colors.size()]
		VfxHelper.spawn_hit_sparks(main.effects_node, pos, col, 10, 2.4, 0.22)
		VfxHelper.spawn_slash_arc(main.effects_node, pos, Vector3.RIGHT, col, Vector3(2.2, 0.25, 1.0), 0.20, 14.0)
		VfxHelper.spawn_burst(main.effects_node, pos, col, 0.35, 2.5, 0.24)
	var vfx_burst_ms := float(Time.get_ticks_usec() - t_vfx0) / 1000.0
	var vfx_obj_delta := int(Performance.get_monitor(Performance.OBJECT_COUNT)) - vfx_obj0
	var vfx_stats := _count_tree_stats(main.effects_node)

	for i in 120:
		var ft0 := Time.get_ticks_usec()
		if i % 15 == 0:
			var col: Color = vfx_colors[(i / 15) % vfx_colors.size()]
			var pos := Vector3(sin(float(i)) * 3.0, 1.0, cos(float(i)) * 2.0)
			VfxHelper.spawn_hit_sparks(main.effects_node, pos, col, 10, 2.2, 0.20)
			VfxHelper.spawn_slash_arc(main.effects_node, pos, Vector3.FORWARD, col, Vector3(2.0, 0.24, 0.9), 0.18, 12.0)
			VfxHelper.spawn_shockwave_ring(main.effects_node, pos, col, 0.3, 3.0, 0.22)
		if i % 30 == 0:
			VfxHelper.spawn_haki_lightning(main.effects_node, Vector3(0.0, 1.0, 0.0), 3.4, 6, 0.28)
			VfxHelper.spawn_floor_decal(main.effects_node, Vector3.ZERO, 3.0, "magma", 0.6)
		await process_frame
		var dt_ms := float(Time.get_ticks_usec() - ft0) / 1000.0
		frame_times_ms.append(dt_ms)
		total_frame_ms += dt_ms
		if dt_ms > max_frame_ms:
			max_frame_ms = dt_ms

	var avg_frame_ms := total_frame_ms / float(frame_times_ms.size())
	frame_times_ms.sort()
	var p95_frame_ms := _percentile_sorted(frame_times_ms, 0.95)

	# ------------------------------------------------------------------
	# 4. ui.gd _process() & _refresh_hud() 60-frame Benchmark
	# ------------------------------------------------------------------
	var obj_before_idle := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var t_ui0 := Time.get_ticks_usec()
	for _i in 60:
		main.hud._process(0.016667)
	var ui_process_60_ms := float(Time.get_ticks_usec() - t_ui0) / 1000.0
	var obj_after_idle := int(Performance.get_monitor(Performance.OBJECT_COUNT))

	var t_ref0 := Time.get_ticks_usec()
	for _i in 60:
		main.hud._refresh_hud()
	var ui_refresh_idle_60_ms := float(Time.get_ticks_usec() - t_ref0) / 1000.0

	# Active HUD refresh (simulating continuous MP/HP/AWK changes at 60 calls)
	var t_ref_act0 := Time.get_ticks_usec()
	for i in 60:
		p.hp = maxf(10.0, p.max_hp - float(i % 20))
		p.mp = float((i * 3) % 100)
		main.hud._refresh_hud()
	var ui_refresh_active_60_ms := float(Time.get_ticks_usec() - t_ref_act0) / 1000.0

	# ------------------------------------------------------------------
	# 5. Accessory 19-swap & Arena Rebuild Timings
	# ------------------------------------------------------------------
	var all_accs := CharacterStyleData.get_all_accessory_ids()
	var t_acc_cold0 := Time.get_ticks_usec()
	for acc_id in all_accs:
		p.equip_accessory(acc_id)
	var acc_19_cold_ms := float(Time.get_ticks_usec() - t_acc_cold0) / 1000.0

	var t_acc_warm0 := Time.get_ticks_usec()
	for acc_id in all_accs:
		p.equip_accessory(acc_id)
	var acc_19_warm_ms := float(Time.get_ticks_usec() - t_acc_warm0) / 1000.0

	var t_arena_sky0 := Time.get_ticks_usec()
	ArenaBuilder.build_arena(main.arena_node, ArenaBuilder.StageId.SKY_ARENA)
	var arena_sky_ms := float(Time.get_ticks_usec() - t_arena_sky0) / 1000.0
	await process_frame
	var sky_stats := _count_tree_stats(main.arena_node)

	var t_arena_roof0 := Time.get_ticks_usec()
	ArenaBuilder.build_arena(main.arena_node, ArenaBuilder.StageId.ROOFTOP_RING)
	var arena_roof_ms := float(Time.get_ticks_usec() - t_arena_roof0) / 1000.0
	await process_frame
	var roof_stats := _count_tree_stats(main.arena_node)

	# ------------------------------------------------------------------
	# 6. UI Modal SubViewport Mode Transitions Check
	# ------------------------------------------------------------------
	main.hud.show_lobby()
	await process_frame
	var lobby_vp_mode: int = (main.hud._lobby_preview.get("viewport") as SubViewport).render_target_update_mode
	main.hud.toggle_waiting_room()
	await process_frame
	var room_lobby_vp_mode: int = (main.hud._lobby_preview.get("viewport") as SubViewport).render_target_update_mode
	main.hud.toggle_myroom()
	await process_frame
	var myroom_lobby_vp_mode: int = (main.hud._lobby_preview.get("viewport") as SubViewport).render_target_update_mode
	main.hud.close_all_modals()
	await process_frame
	var combat_after_modals := _count_tree_stats(main)
	assert(combat_after_modals["active_subviewports"] == 0, "Combat must have 0 active SubViewports after closing modals")
	assert(room_lobby_vp_mode == SubViewport.UPDATE_DISABLED and myroom_lobby_vp_mode == SubViewport.UPDATE_DISABLED, "Hidden Lobby SubViewport must be disabled")
	assert(combat_stats["omni_lights"] == 0, "Expected 0 OmniLight3D nodes during combat")
	assert((obj_after_idle - obj_before_idle) == 0, "ui._process() must allocate 0 objects per 60 idle frames")
	assert(sky_stats["meshes"] <= 60 and roof_stats["meshes"] <= 40, "Merged arena decor meshes exceeded budget")
	assert(sky_stats["shadow_meshes"] <= 6 and roof_stats["shadow_meshes"] <= 6, "Arena shadow-casting meshes exceeded budget")
	assert(sus_warm_ms < 25.0 and kd_warm_ms < 25.0 and kh_warm_ms < 25.0, "Warm awakening activation exceeded regression budget")
	assert(vfx_obj_delta < 250, "Pooled VFX burst object allocation exceeded budget")
	assert(ui_refresh_idle_60_ms < 3.0, "Idle _refresh_hud() 60x cost exceeded budget")
	var _unused_lobby_mode := lobby_vp_mode

	print("=== PERF BENCHMARK SUMMARY ===")
	print("boot_ms=%.2f" % boot_ms)
	print("awakening_susanoo_cold_ms=%.2f warm_ms=%.2f" % [sus_cold_ms, sus_warm_ms])
	print("awakening_kaido_dragon_cold_ms=%.2f warm_ms=%.2f" % [kd_cold_ms, kd_warm_ms])
	print("awakening_kaido_hybrid_cold_ms=%.2f warm_ms=%.2f" % [kh_cold_ms, kh_warm_ms])
	print("awakening_4p_3bots_ms=%.2f" % ffa_3bots_awk_ms)
	print("acc_19_cold_ms=%.2f warm_ms=%.2f" % [acc_19_cold_ms, acc_19_warm_ms])
	print("ffa4p_awakened_120f_avg_ms=%.3f p95_ms=%.3f max_ms=%.3f" % [avg_frame_ms, p95_frame_ms, max_frame_ms])
	print("vfx_10burst_ms=%.2f vfx_obj_delta=%d vfx_meshes=%d vfx_gpu_particles=%d" % [vfx_burst_ms, vfx_obj_delta, vfx_stats["meshes"], vfx_stats["gpu_particles"]])
	print("arena_sky_ms=%.2f sky_meshes=%d sky_shadow_meshes=%d" % [arena_sky_ms, sky_stats["meshes"], sky_stats["shadow_meshes"]])
	print("arena_roof_ms=%.2f roof_meshes=%d roof_shadow_meshes=%d" % [arena_roof_ms, roof_stats["meshes"], roof_stats["shadow_meshes"]])
	print("scene_nodes=%d meshes=%d shadow_meshes=%d subvp_meshes=%d omni=%d dir=%d subvp=%d active_subvp=%d" % [
		combat_stats["nodes"], combat_stats["meshes"], combat_stats["shadow_meshes"],
		combat_stats["subviewport_meshes"], combat_stats["omni_lights"],
		combat_stats["dir_lights"], combat_stats["subviewports"], combat_stats["active_subviewports"]
	])
	print("ui_process_60f_ms=%.3f obj_delta=%d ui_refresh_idle_60_ms=%.3f ui_refresh_active_60_ms=%.3f" % [
		ui_process_60_ms, (obj_after_idle - obj_before_idle), ui_refresh_idle_60_ms, ui_refresh_active_60_ms
	])
	print("VERIFY_PERFORMANCE_PASS")
	quit(0)
