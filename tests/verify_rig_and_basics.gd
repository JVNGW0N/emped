extends SceneTree

# Comprehensive headless verification for:
# 1. All 19 sculpted crossover accessories (RigDispatcher.build_accessory)
# 2. All 19 Awakening forms + Kaido 2-stage progression (Base -> kaido_dragon -> kaido_hybrid -> Base)
# 3. LoL Legendary Skin Awakenings (Storm Dragon Lee Sin, Nightbringer Yasuo, Galaxy Slayer Zed, Cosmic Lux)
# 4. All 19 dedicated basic moves (C/X/D+C/D+X/Air+C/Air+X) & dedicated VFX

const RIG_DISPATCHER := preload("res://scripts/rig/rig_dispatcher.gd")
const ACC_BASIC_MOVES := preload("res://scripts/rig/accessory_basic_moves.gd")

func _init() -> void:
	call_deferred("_run")

func _count_meshes(node: Node) -> int:
	var c := 0
	if node is MeshInstance3D:
		c += 1
	for ch in node.get_children():
		c += _count_meshes(ch)
	return c

func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var p: FighterBase = main.player
	assert(p != null, "Player must exist")
	assert(p.sd_rig != null, "SDCharacterRig must exist")
	p.training_infinite_mp = true

	var all_accs: Array = CharacterStyleData.AccessoryId.values()
	assert(all_accs.size() == 19, "Expected 19 crossover accessories, got %d" % all_accs.size())

	var total_acc_meshes := 0
	var total_awk_meshes := 0
	var total_basic_checks := 0

	for acc_id in all_accs:
		p.equip_accessory(acc_id)
		await process_frame
		var acc_meshes := (
			_count_meshes(p.sd_rig.left_hand_attach)
			+ _count_meshes(p.sd_rig.right_hand_attach)
			+ _count_meshes(p.sd_rig.accessory_head_attach)
			+ _count_meshes(p.sd_rig.accessory_back_attach)
			+ _count_meshes(p.sd_rig.accessory_torso_attach)
		)
		assert(acc_meshes >= 4, "Accessory %d built too few meshes (%d)" % [int(acc_id), acc_meshes])
		total_acc_meshes += acc_meshes

		# Activate Stage 1 Awakening
		p.awakening_gauge = 100.0
		var ok1 := p.try_activate_awakening()
		assert(ok1 and p.is_awakened and p.awakening_stage == 1, "Stage 1 Awakening failed for acc %d" % int(acc_id))
		await process_frame
		var awk1_meshes := _count_meshes(p.sd_rig.awakening_rig_root)
		assert(awk1_meshes >= 5, "Awakening Stage 1 meshes too low for acc %d (%d)" % [int(acc_id), awk1_meshes])
		total_awk_meshes += awk1_meshes

		# Step pose updates across Idle / Dash / Attack active
		p.sd_rig.update_pose(0.016, 0, true, 0.0, "", "", 0.0, p.get_weapon_archetype(), 0.0)
		p.sd_rig.update_pose(0.016, 2, true, 1.0, "", "", 0.0, p.get_weapon_archetype(), 0.0)
		p.sd_rig.update_pose(0.016, 4, true, 0.0, "active", "a_s_kaido_bolo" if acc_id == CharacterStyleData.AccessoryId.OP_KAIDO else "c1", 0.5, p.get_weapon_archetype(), 0.5)

		if acc_id == CharacterStyleData.AccessoryId.OP_KAIDO:
			# Stage 1 Kaido MUST hide human body (Full Azure Dragon)
			assert(p.sd_rig.head_pivot.visible == false, "Kaido Stage 1 Full Dragon must hide human head")
			assert(p.sd_rig.awakening_rig_root.visible == true, "Kaido Stage 1 Dragon rig root must stay visible")

			# Stage 2 Kaido: Azure Dragon Hybrid via second [Q]
			p._awakening_stage_lock = 0.0
			var ok2 := p.try_activate_awakening()
			assert(ok2 and p.is_awakened and p.awakening_stage == 2, "Kaido Stage 2 Hybrid awakening failed")
			await process_frame
			var awk2_meshes := _count_meshes(p.sd_rig.awakening_rig_root)
			assert(awk2_meshes >= 10, "Kaido Stage 2 Hybrid meshes too low (%d)" % awk2_meshes)
			assert(p.sd_rig.head_pivot.visible == true, "Kaido Stage 2 Hybrid must restore human head/body")
			assert(p.sd_rig.scale.x >= 1.28, "Kaido Stage 2 Hybrid scale should be >= 1.28")
			p.sd_rig.update_pose(0.016, 4, true, 0.0, "active", "x1", 0.5, p.get_weapon_archetype(), 0.5)
			total_awk_meshes += awk2_meshes

		# Verify all 6 basic slots customized + VFX spawn cleanly
		var style_cfg: Dictionary = p.style_cfg
		for slot_kind in ["c", "x", "d_c", "d_x", "air_c", "air_x"]:
			var base_mv: Dictionary
			if slot_kind == "c":
				base_mv = style_cfg["c_combo"][0]
			elif slot_kind == "x":
				base_mv = style_cfg["x_combo"][0]
			else:
				base_mv = style_cfg[slot_kind]
			var cust: Dictionary = ACC_BASIC_MOVES.customize_move(base_mv, int(acc_id), slot_kind, 0, p.is_awakened, p.awakening_stage, p.accessory_cfg.get("color", Color.WHITE))
			assert(str(cust.get("acc_vfx_tag", "")) != "", "Missing acc_vfx_tag for acc %d slot %s" % [int(acc_id), slot_kind])
			var vfx_ok: bool = ACC_BASIC_MOVES.spawn_basic_vfx(p.vfx_parent, p.global_position + Vector3(0, 1, 0), p.global_position, Vector3.FORWARD, cust, 1.0)
			assert(vfx_ok, "Dedicated basic VFX returned false for acc %d slot %s" % [int(acc_id), slot_kind])
			total_basic_checks += 1

		# End awakening and verify full human body restore
		p._end_awakening()
		await process_frame
		assert(not p.is_awakened and p.awakening_stage == 0, "End awakening must reset stage to 0")
		assert(p.sd_rig.head_pivot.visible == true, "End awakening must restore human body visibility")

	print("VERIFY_RIG_AND_BASICS_PASS: accs=%d acc_meshes=%d awk_meshes=%d basic_vfx_checks=%d" % [
		all_accs.size(), total_acc_meshes, total_awk_meshes, total_basic_checks
	])
	quit(0)
