extends SceneTree

# Headless QA Suite #16: Verifies EMPED's 150+ clip commercial-legal 3D Motion Library
# (Base 46 + UAL2 43 + KayKit CC0 90 + CMU Commercial-OK 30 = 209 clips):
# 1) Process-cached MotionLibraryLoader registration on SDCharacterRig
# 2) Zero NaN/Inf/broken track paths across all kk/* and cmu/* clips
# 3) Real Skeleton3D bone deformation vs A_TPose rest across every clip
# 4) CombatMotionChoreographer.pick_base_clip_candidates() & SDCharacterRig.update_pose() playback

const RIG_SCRIPT := preload("res://scripts/sd_character_rig.gd")
const LOADER_SCRIPT := preload("res://scripts/rig/motion_library_loader.gd")
const CHOREO_SCRIPT := preload("res://scripts/rig/combat_motion_choreographer.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var rig: SDCharacterRig = RIG_SCRIPT.new()
	root.add_child(rig)
	rig.build()
	await process_frame

	assert(rig.is_using_glb(), "SDCharacterRig must use base_fighter.glb")
	var ap: AnimationPlayer = rig.get_animation_player()
	var skel: Skeleton3D = rig.get_skeleton()
	assert(ap != null and skel != null, "AnimationPlayer and Skeleton3D must exist")

	# 1. Verify clip counts & static caching
	var counts: Dictionary = LOADER_SCRIPT.get_clip_breakdown(ap)
	var kk_cnt: int = int(counts.get("kk", 0))
	var cmu_cnt: int = int(counts.get("cmu", 0))
	var total_cnt: int = int(counts.get("total", 0))
	assert(kk_cnt >= 80, "Expected >= 80 KayKit CC0 clips, got %d" % kk_cnt)
	assert(cmu_cnt >= 20, "Expected >= 20 CMU Commercial-OK clips, got %d" % cmu_cnt)
	assert(total_cnt >= 150, "Expected >= 150 total clips, got %d" % total_cnt)

	var rig2: SDCharacterRig = RIG_SCRIPT.new()
	root.add_child(rig2)
	rig2.build()
	await process_frame
	var ap2: AnimationPlayer = rig2.get_animation_player()
	assert(ap2 != null and ap2.get_animation_library("kk") == ap.get_animation_library("kk"), "KayKit library must be cached process-wide")
	assert(ap2.get_animation_library("cmu") == ap.get_animation_library("cmu"), "CMU library must be cached process-wide")
	rig2.queue_free()

	# Capture A_TPose reference bone transforms
	ap.play("A_TPose", 0.0, 1.0)
	ap.seek(0.0, true)
	ap.advance(0.0)
	var rest_bones := [
		"DEF-hips", "DEF-spine.002", "DEF-spine.003", "DEF-head",
		"DEF-upper_arm.L", "DEF-forearm.L", "DEF-hand.L",
		"DEF-upper_arm.R", "DEF-forearm.R", "DEF-hand.R",
		"DEF-thigh.L", "DEF-shin.L", "DEF-foot.L",
		"DEF-thigh.R", "DEF-shin.R", "DEF-foot.R",
	]
	var rest_origins: Dictionary = {}
	var rest_quats: Dictionary = {}
	for bname in rest_bones:
		var bi: int = skel.find_bone(bname)
		assert(bi >= 0, "Missing base bone %s" % bname)
		var gp: Transform3D = skel.get_bone_global_pose(bi)
		rest_origins[bname] = gp.origin
		rest_quats[bname] = skel.get_bone_pose_rotation(bi)

	# 2. Validate every kk/* and cmu/* clip: finite keys, valid bone paths, non-static real skeleton pose
	var new_clips_checked := 0
	for cname in ap.get_animation_list():
		if not (cname.begins_with("kk/") or cname.begins_with("cmu/")):
			continue
		var anim: Animation = ap.get_animation(cname)
		assert(anim != null and anim.length > 0.04 and is_finite(anim.length), "Invalid animation %s" % cname)
		var tc: int = anim.get_track_count()
		assert(tc >= 20, "Clip %s has too few tracks (%d)" % [cname, tc])

		for ti in tc:
			var tp: String = str(anim.track_get_path(ti))
			var colon_i: int = tp.find(":")
			assert(colon_i > 0, "Malformed track path %s in %s" % [tp, cname])
			var bone_part: String = tp.substr(colon_i + 1)
			assert(skel.find_bone(bone_part) >= 0, "Unknown target bone %s in %s" % [bone_part, cname])
			var ttype: int = anim.track_get_type(ti)
			var kcnt: int = anim.track_get_key_count(ti)
			assert(kcnt >= 1, "Empty track %s in %s" % [tp, cname])
			for ki in kcnt:
				var kv: Variant = anim.track_get_key_value(ti, ki)
				if ttype == Animation.TYPE_POSITION_3D:
					var pv: Vector3 = kv as Vector3
					assert(pv.is_finite(), "Non-finite position in %s track %s key %d" % [cname, tp, ki])
				elif ttype == Animation.TYPE_ROTATION_3D:
					var qv: Quaternion = kv as Quaternion
					assert(qv.is_finite(), "Non-finite quaternion in %s track %s key %d" % [cname, tp, ki])
					assert(absf(qv.length() - 1.0) < 0.02, "Unnormalized quaternion in %s track %s" % [cname, tp])

		# Evaluate mid-clip pose on Skeleton3D and verify bones actually deform cleanly
		ap.play(cname, 0.0, 1.0)
		ap.seek(anim.length * 0.45, true)
		ap.advance(0.0)
		var pose_delta := 0.0
		for bname in rest_bones:
			var bi: int = skel.find_bone(bname)
			var gp: Transform3D = skel.get_bone_global_pose(bi)
			assert(gp.origin.is_finite() and gp.basis.is_finite(), "Non-finite global pose on %s in %s" % [bname, cname])
			pose_delta += gp.origin.distance_to(rest_origins[bname] as Vector3)
			pose_delta += (skel.get_bone_pose_rotation(bi)).angle_to(rest_quats[bname] as Quaternion)
		assert(pose_delta >= 0.15, "Clip %s did not deform Skeleton3D meaningfully vs T-Pose (delta=%.3f)" % [cname, pose_delta])
		new_clips_checked += 1

	# 3. Verify CombatMotionChoreographer routing for all key styles & archetypes
	var choreo: CombatMotionChoreographer = rig._choreographer
	assert(choreo != null, "Choreographer must be bound")

	var route_cases := [
		[4, "active", "roundhouse_kick", "fist", "", "cmu/karate_roundhouse_kick"],
		[4, "active", "air_dive_kick", "fist", "", "cmu/karate_side_kick"],
		[4, "active", "overhead_slam", "heavy", "", "kk/Melee_2H_Attack_Chop"],
		[4, "active", "spin_slash_360", "heavy", "", "kk/Melee_2H_Attack_Spin"],
		[4, "active", "jab_left", "dual_sword", "", "kk/Melee_Dualwield_Attack_Slice"],
		[4, "active", "cross_right", "dual_sword", "", "kk/Melee_Dualwield_Attack_Chop"],
		[4, "active", "jab_left", "sword", "", "kk/Melee_1H_Attack_Slice_Diagonal"],
		[4, "active", "iaido_draw_slash", "sword", "", "cmu/swordplay_slash_c"],
		[4, "active", "beam_cast", "fist", "", "kk/Ranged_Magic_Shoot"],
		[4, "active", "rasengan_charge", "fist", "", "kk/Ranged_Magic_Spellcasting"],
		[4, "active", "guard_counter", "fist", "", "kk/Melee_Block_Attack"],
		[8, "", "", "fist", "", "kk/Melee_Block_Attack"],
		[14, "", "dodge", "fist", "", "kk/Dodge_Forward"],
		[0, "", "awakening", "fist", "", "kk/Skeletons_Taunt"],
	]
	for rc in route_cases:
		var cands: PackedStringArray = choreo.pick_base_clip_candidates(int(rc[0]), str(rc[1]), str(rc[2]), str(rc[3]), str(rc[4]))
		assert(cands.size() > 0, "Empty candidates for %s" % str(rc))
		var expected: String = str(rc[5])
		assert(cands[0] == expected, "Expected primary candidate %s for style=%s arch=%s, got %s" % [expected, str(rc[2]), str(rc[3]), cands[0]])
		assert(ap.has_animation(cands[0]), "AnimationPlayer missing candidate %s" % cands[0])

	# 4. Exercise SDCharacterRig.update_pose across representative styles and verify live emit sockets
	var style_cfg := CharacterStyleData.get_style_config(CharacterStyleData.StyleId.BRAWLER)
	rig.apply_style_visuals(CharacterStyleData.StyleId.BRAWLER, style_cfg)
	var live_tests := [
		["roundhouse_kick", "fist", "right_foot", "cmu/karate_roundhouse_kick"],
		["overhead_slam", "heavy", "weapon_tip", "kk/Melee_2H_Attack_Chop"],
		["jab_left", "dual_sword", "weapon_tip", "kk/Melee_Dualwield_Attack_Slice"],
		["beam_cast", "fist", "right_hand", "kk/Ranged_Magic_Shoot"],
		["guard_counter", "fist", "chest", "kk/Melee_Block_Attack"],
	]
	for lt in live_tests:
		var mstyle: String = str(lt[0])
		var warch: String = str(lt[1])
		var sock: String = str(lt[2])
		var exp_clip: String = str(lt[3])
		rig.update_pose(0.016, 4, true, 0.0, "windup", "test_" + mstyle, 0.2, warch, 0.4, mstyle, 0)
		var xf_w: Transform3D = rig.get_attack_emit_transform(sock)
		for _f in 3:
			rig.update_pose(0.016, 4, true, 0.0, "active", "test_" + mstyle, 0.55, warch, 0.5, mstyle, 0)
		var xf_a: Transform3D = rig.get_attack_emit_transform(sock)
		assert(rig._current_anim == exp_clip, "Expected active rig clip %s, got %s" % [exp_clip, rig._current_anim])
		assert(xf_w.origin.is_finite() and xf_a.origin.is_finite(), "Emit transform non-finite for %s" % mstyle)
		assert(xf_w.origin.distance_to(xf_a.origin) >= 0.05, "Emit socket %s static on %s" % [sock, mstyle])

	rig.queue_free()
	print("VERIFY_MOTION_LIBRARY_PASS: total=%d base=%d ual2=%d kk=%d cmu=%d validated_new=%d" % [
		total_cnt, int(counts.get("base", 0)), int(counts.get("ual2", 0)), kk_cnt, cmu_cnt, new_clips_checked
	])
	quit(0)
