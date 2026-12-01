extends RefCounted

# Itachi Mangekyo Awakening: Colossal Perfect Susanoo — Tengu War-God Giant
# Faithful to Naruto Shippuden / Ultimate Ninja Storm:
# - Towering ~5.2m heroic V-tapered samurai spirit (rig_scale = 2.45, hide_human_body = true)
# - Sculpted fierce Tengu-Oni war mask (angular brow, glowing slit eyes, long Tengu nose,
#   fanged menpo jaw, massive Kabuto crescent horns, forehead diamond sanctum with Itachi inside!)
# - Layered O-yoroi samurai armor + glowing inner skeletal ribcage + translucent blazing chakra aura shell
# - Broad 4-tier curved O-sode shoulder pauldrons, thick hakama armored legs, shimenawa waist rope
# - Arched towering 8-feather Tengu flame wings, colossal Sake-Gourd Totsuka Blade & Yata Mirror Shield!

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")

const STATE_IDLE := 0
const STATE_MOVE := 1
const STATE_DASH := 2
const STATE_ATTACK := 4
const STATE_CHASE_DASH := 5
const STATE_GUARD := 8
const STATE_CHARGING := 11


static func build(
	root: Node3D,
	_rig: Node,
	_form_id: String,
	accent_col: Color,
	_accessory_id: int
) -> Dictionary:
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "susanoo"}

	var flame_red: Color = Color(0.92, 0.22, 0.04).lerp(accent_col, 0.18)

	# --- Layered Susanoo Materials (deep fiery armor + translucent blazing chakra shell!) ---
	var armor_crimson: ShaderMaterial = MB.make_toon_mat(
		flame_red,
		Color(1.0, 0.68, 0.18),
		0.85,
		0.015,
		Color(0.22, 0.02, 0.01, 1.0)
	)
	var armor_deep: ShaderMaterial = MB.make_toon_mat(
		Color(0.32, 0.05, 0.03),
		Color(1.0, 0.42, 0.08),
		0.62,
		0.014,
		Color(0.12, 0.01, 0.01, 1.0)
	)
	var armor_obsidian: ShaderMaterial = MB.make_toon_mat(
		Color(0.16, 0.03, 0.04),
		Color(0.96, 0.28, 0.06),
		0.55,
		0.012,
		Color(0.08, 0.01, 0.02, 1.0)
	)
	var armor_gold: ShaderMaterial = MB.make_toon_mat(
		Color(1.0, 0.66, 0.14),
		Color(1.0, 0.94, 0.52),
		0.85,
		0.012,
		Color(0.28, 0.06, 0.01, 1.0)
	)
	var chakra_shell: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.28, 0.03),
		Color(1.0, 0.82, 0.24),
		0.56,
		1.55,
		3.6,
		5.2
	)
	var flame_wing_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.98, 0.26, 0.03),
		Color(1.0, 0.84, 0.28),
		0.84,
		1.75,
		4.0,
		5.4
	)
	var totsuka_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.36, 0.04),
		Color(1.0, 0.94, 0.48),
		0.92,
		1.95,
		5.4,
		6.8
	)
	var yata_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.30, 0.04),
		Color(1.0, 0.90, 0.40),
		0.82,
		1.70,
		3.2,
		4.8
	)
	var eye_glow: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.96, 0.72), 2.4, 1.0)
	var rib_glow: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.48, 0.08),
		Color(1.0, 0.95, 0.56),
		0.90,
		1.85,
		2.8,
		4.2
	)

	var susanoo_root := Node3D.new()
	susanoo_root.name = "SusanooWarGodRoot"
	root.add_child(susanoo_root)

	# ==========================================================================
	# 1. BROAD PELVIS, SHIMENAWA ROPE BELT & 8-PANEL O-YOROI KUSAZURI SKIRT
	# ==========================================================================
	var pelvis_piv := Node3D.new()
	pelvis_piv.name = "SusanooPelvis"
	pelvis_piv.position = Vector3(0.0, -0.06, 0.0)
	susanoo_root.add_child(pelvis_piv)

	MB.add_cyl(pelvis_piv, 0.23, 0.21, 0.18, Vector3(0.0, 0.02, 0.0), armor_obsidian, Vector3.ZERO, 12)
	# Thick braided Shimenawa war-god waist rope + front knot & hanging tassels
	var rope_pts := PackedVector3Array()
	var rope_rads := PackedFloat32Array()
	for ri in 17:
		var ang: float = (float(ri) / 16.0) * TAU
		var swell: float = 0.048 + 0.012 * sin(ang * 4.0)
		rope_pts.append(Vector3(sin(ang) * 0.255, 0.06 + cos(ang * 2.0) * 0.012, cos(ang) * 0.235))
		rope_rads.append(swell)
	MB.add_mesh(pelvis_piv, MB.build_lofted_tube(rope_pts, rope_rads, 8, false, false), armor_gold)
	MB.add_sphere(pelvis_piv, 0.072, Vector3(0.0, 0.06, 0.26), armor_gold, Vector3(1.25, 0.95, 0.85))
	for ts in [-1.0, 1.0]:
		var s: float = float(ts)
		var t_pts := PackedVector3Array([
			Vector3(s * 0.04, 0.04, 0.25),
			Vector3(s * 0.09, -0.10, 0.27),
			Vector3(s * 0.12, -0.26, 0.24),
		])
		MB.add_mesh(pelvis_piv, MB.build_lofted_tube(t_pts, PackedFloat32Array([0.036, 0.042, 0.014]), 7, true, true), armor_gold)

	# 8 Wide Layered Samurai Kusazuri Armor Skirt Panels flaring outward
	var skirt_plate: ArrayMesh = _build_curved_plate(0.24, 0.24, 42.0, 0.44, 0.034, 6, 4, 0.06)
	for ti in 8:
		var tang: float = (float(ti) / 8.0) * TAU
		var mat_t: Material = armor_crimson if (ti % 2 == 0) else armor_deep
		MB.add_mesh(
			pelvis_piv, skirt_plate, mat_t,
			Vector3(0.0, -0.15, 0.0),
			Vector3(0.0, rad_to_deg(tang), 0.0)
		)
	# Subtle outer chakra flame veil around hips
	var hip_veil: ArrayMesh = MB.build_curved_cape(0.56, 0.96, 0.68, 0.22, -0.24, 8, 5, 0.02)
	MB.add_mesh(pelvis_piv, hip_veil, chakra_shell, Vector3(0.0, -0.24, -0.06))

	# ==========================================================================
	# 2. HEAVY ARMORED SAMURAI HAKAMA LEGS & WAR BOOTS (grounded cleanly at y = -0.90)
	# ==========================================================================
	var hakama_pts := PackedVector3Array([
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, -0.16, 0.02),
		Vector3(0.0, -0.34, 0.01),
		Vector3(0.0, -0.40, 0.0),
	])
	var hakama_rads := PackedFloat32Array([0.165, 0.185, 0.155, 0.118])
	var hakama_mesh: ArrayMesh = MB.build_lofted_tube(hakama_pts, hakama_rads, 10, true, true, Vector2(1.06, 1.08))

	var greave_pts := PackedVector3Array([
		Vector3(0.0, 0.02, 0.0),
		Vector3(0.0, -0.18, -0.01),
		Vector3(0.0, -0.36, 0.0),
	])
	var greave_rads := PackedFloat32Array([0.125, 0.145, 0.108])
	var greave_mesh: ArrayMesh = MB.build_lofted_tube(greave_pts, greave_rads, 10, true, true)
	var knee_crest: ArrayMesh = MB.build_faceted_shard(0.22, 0.082, 5, 0.42)
	var ankle_guard: ArrayMesh = MB.build_band_ring(0.118, 0.125, 0.085, 0.028, 12)

	var leg_pivs: Array = []
	var knee_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var l_piv := Node3D.new()
		l_piv.name = "SusanooLegL" if side < 0.0 else "SusanooLegR"
		l_piv.position = Vector3(side * 0.21, -0.02, 0.0)
		var l_base_rot := Vector3(deg_to_rad(-8.0), side * deg_to_rad(-8.0), side * deg_to_rad(8.0))
		l_piv.rotation = l_base_rot
		pelvis_piv.add_child(l_piv)
		MB.add_mesh(l_piv, hakama_mesh, armor_obsidian)
		# Outer thigh armor plate
		var thigh_plate: ArrayMesh = _build_curved_plate(0.16, 0.16, 110.0, 0.28, 0.026, 6, 3, 0.02)
		MB.add_mesh(l_piv, thigh_plate, armor_crimson, Vector3(0.0, -0.18, 0.0), Vector3(0.0, side * 70.0, 0.0))

		var k_piv := Node3D.new()
		k_piv.name = "SusanooKneeL" if side < 0.0 else "SusanooKneeR"
		k_piv.position = Vector3(0.0, -0.40, 0.0)
		var k_base_rot := Vector3(deg_to_rad(10.0), 0.0, -side * deg_to_rad(5.0))
		k_piv.rotation = k_base_rot
		l_piv.add_child(k_piv)
		MB.add_mesh(k_piv, greave_mesh, armor_deep)
		MB.add_mesh(k_piv, knee_crest, armor_gold, Vector3(0.0, -0.01, 0.135), Vector3(16.0, 0.0, 0.0))
		MB.add_mesh(k_piv, ankle_guard, armor_gold, Vector3(0.0, -0.32, 0.0))

		# Heavy Samurai Iron War Boots (soles rest cleanly at y_local = -0.90!)
		MB.add_cyl(k_piv, 0.115, 0.145, 0.085, Vector3(0.0, -0.375, 0.04), armor_obsidian, Vector3.ZERO, 10)
		MB.add_sphere(k_piv, 0.112, Vector3(0.0, -0.365, 0.14), armor_crimson, Vector3(1.10, 0.62, 1.48))
		# Armored upturned toe-plate
		var toe_horn: ArrayMesh = MB.build_curved_horn(0.14, 0.052, 0.014, 0.0, 0.05, 5, 6)
		MB.add_mesh(k_piv, toe_horn, armor_gold, Vector3(0.0, -0.375, 0.22), Vector3(58.0, 0.0, 0.0))

		leg_pivs.append({"node": l_piv, "base": l_base_rot, "side": side})
		knee_pivs.append({"node": k_piv, "base": k_base_rot, "side": side})

	# ==========================================================================
	# 3. HEROIC V-TAPERED SAMURAI TORSO, GLOWING RIBCAGE & CHAKRA SHELL
	# ==========================================================================
	var upper_piv := Node3D.new()
	upper_piv.name = "SusanooUpperTorso"
	upper_piv.position = Vector3(0.0, 0.02, 0.0)
	susanoo_root.add_child(upper_piv)

	# Massive V-tapered armored torso core (narrow waist 0.21 -> broad heroic chest 0.42!)
	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.04, 0.0),
		Vector3(0.0, 0.16, 0.02),
		Vector3(0.0, 0.38, 0.04),
		Vector3(0.0, 0.56, 0.01),
	])
	var torso_rads := PackedFloat32Array([0.21, 0.27, 0.39, 0.33])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(torso_pts, torso_rads, 14, true, true, Vector2(1.24, 0.84)), armor_obsidian)

	# Sculpted Layered O-yoroi Pectoral Breastplates (left & right armored chest pecs!)
	var pec_plate: ArrayMesh = _build_curved_plate(0.24, 0.22, 68.0, 0.24, 0.042, 7, 4, 0.02)
	for ps in [-1.0, 1.0]:
		var s: float = float(ps)
		MB.add_mesh(upper_piv, pec_plate, armor_crimson, Vector3(s * 0.14, 0.38, 0.07), Vector3(-12.0, s * 22.0, -s * 8.0))
	# Abdominal layered armor plates (3-tier horizontal samurai lamellae)
	for ai in 3:
		var ay: float = 0.08 + float(ai) * 0.085
		var aw: float = 0.21 + float(ai) * 0.028
		var ab_plate: ArrayMesh = _build_curved_plate(aw, 0.20, 118.0, 0.078, 0.032, 8, 2, 0.015)
		MB.add_mesh(upper_piv, ab_plate, armor_deep if ai == 1 else armor_crimson, Vector3(0.0, ay, 0.04))

	# Dramatic High Armored Samurai Collar & Clavicle Spikes
	var collar_outer: ArrayMesh = MB.build_band_ring(0.26, 0.26, 0.15, 0.036, 16)
	MB.add_mesh(upper_piv, collar_outer, armor_deep, Vector3(0.0, 0.57, -0.02), Vector3(-14.0, 0.0, 0.0))
	var collar_trim: ArrayMesh = MB.build_band_ring(0.28, 0.28, 0.04, 0.024, 16)
	MB.add_mesh(upper_piv, collar_trim, armor_gold, Vector3(0.0, 0.63, -0.04), Vector3(-14.0, 0.0, 0.0))

	# 4 Pairs of Blazing Spectral Skeletal Ribs wrapping prominently around the chest!
	var rib_ys: Array[float] = [0.10, 0.22, 0.34, 0.46]
	var rib_ws: Array[float] = [0.30, 0.38, 0.44, 0.42]
	for ri in 4:
		var ry: float = rib_ys[ri]
		var rw: float = rib_ws[ri]
		for side_val in [-1.0, 1.0]:
			var side: float = float(side_val)
			var r_pts := PackedVector3Array([
				Vector3(side * 0.05, ry + 0.03, -0.26),
				Vector3(side * (rw * 0.78), ry + 0.05, -0.19),
				Vector3(side * rw, ry + 0.01, 0.04),
				Vector3(side * (rw * 0.76), ry - 0.03, 0.24),
				Vector3(side * 0.10, ry - 0.04, 0.31),
			])
			var r_rads := PackedFloat32Array([0.036, 0.044, 0.048, 0.038, 0.024])
			MB.add_mesh(upper_piv, MB.build_lofted_tube(r_pts, r_rads, 8, true, true), rib_glow)

	# Glowing Sternum Spine & Blazing Translucent Chakra Torso Aura Shell
	var spine_pts := PackedVector3Array([
		Vector3(0.0, 0.02, -0.27),
		Vector3(0.0, 0.28, -0.29),
		Vector3(0.0, 0.56, -0.24),
	])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(spine_pts, PackedFloat32Array([0.06, 0.075, 0.065]), 8, true, true), rib_glow)
	var torso_aura_rads := PackedFloat32Array([0.25, 0.33, 0.46, 0.39])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(torso_pts, torso_aura_rads, 14, true, true, Vector2(1.26, 0.90)), chakra_shell)

	# ==========================================================================
	# 4. FIERCE SCULPTED TENGU-ONI WAR-GOD HEAD & KABUTO HELMET (NO POTATO HEAD!)
	# ==========================================================================
	var head_piv := Node3D.new()
	head_piv.name = "SusanooHead"
	head_piv.position = Vector3(0.0, 0.63, 0.02)
	upper_piv.add_child(head_piv)

	# Muscular Armored Neck Column
	MB.add_cyl(head_piv, 0.125, 0.155, 0.16, Vector3(0.0, 0.04, -0.01), armor_obsidian, Vector3(6.0, 0.0, 0.0), 10)

	# Angular Sculpted Skull & Armored Kabuto Dome (faceted samurai helmet silhouette!)
	var dome_mesh: ArrayMesh = _build_kabuto_dome(0.215, 0.24)
	MB.add_mesh(head_piv, dome_mesh, armor_crimson, Vector3(0.0, 0.24, -0.01))
	# Recessed dark shadow face cavity so glowing eyes & fierce jaw pop like anime!
	MB.add_cyl(head_piv, 0.145, 0.115, 0.19, Vector3(0.0, 0.17, 0.03), armor_obsidian, Vector3(6.0, 0.0, 0.0), 10)

	# Fierce V-Angled Scowling Brow Armor Ridge (gives intense angry War-God expression!)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var brow_pts := PackedVector3Array([
			Vector3(0.0, 0.225, 0.195),
			Vector3(side * 0.09, 0.245, 0.185),
			Vector3(side * 0.185, 0.285, 0.125),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(brow_pts, PackedFloat32Array([0.028, 0.034, 0.022]), 7, true, true), armor_gold)

		# Piercing Slanted Glowing Spirit Eyes tucked fiercely under the brow ridge!
		var eye_pts := PackedVector3Array([
			Vector3(side * 0.032, 0.195, 0.178),
			Vector3(side * 0.088, 0.214, 0.172),
			Vector3(side * 0.132, 0.236, 0.145),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(eye_pts, PackedFloat32Array([0.012, 0.022, 0.008]), 6, true, true), eye_glow)

		# Sharp Angular Cheekbone Armor Plates
		var cheek_pts := PackedVector3Array([
			Vector3(side * 0.07, 0.135, 0.175),
			Vector3(side * 0.145, 0.155, 0.145),
			Vector3(side * 0.185, 0.205, 0.05),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(cheek_pts, PackedFloat32Array([0.022, 0.032, 0.024]), 6, true, true), armor_crimson)

	# Iconic Long Sharp Hooked TENGU NOSE (signature of Itachi's Susanoo!)
	var nose_pts := PackedVector3Array([
		Vector3(0.0, 0.22, 0.175),
		Vector3(0.0, 0.205, 0.275),
		Vector3(0.0, 0.165, 0.345),
	])
	MB.add_mesh(head_piv, MB.build_lofted_tube(nose_pts, PackedFloat32Array([0.044, 0.034, 0.010]), 8, true, true), armor_crimson)

	# Fierce Armored Menpo Lower Jaw + Snarling Fangs + Goatee Flame Beard!
	var jaw_plate: ArrayMesh = _build_curved_plate(0.145, 0.155, 130.0, 0.095, 0.032, 8, 3, 0.02)
	MB.add_mesh(head_piv, jaw_plate, armor_deep, Vector3(0.0, 0.095, 0.045), Vector3(14.0, 0.0, 0.0))
	for fs in [-1.0, 1.0]:
		var s: float = float(fs)
		var fang: ArrayMesh = MB.build_curved_horn(0.068, 0.016, 0.003, s * 0.01, 0.015, 5, 6)
		MB.add_mesh(head_piv, fang, eye_glow, Vector3(s * 0.055, 0.105, 0.172), Vector3(12.0, 0.0, -s * 14.0))
	var chin_guard: ArrayMesh = MB.build_curved_horn(0.18, 0.042, 0.008, 0.0, 0.04, 6, 7)
	MB.add_mesh(head_piv, chin_guard, armor_gold, Vector3(0.0, 0.075, 0.165), Vector3(160.0, 0.0, 0.0))

	# Forehead Diamond Crystal Sanctum + Itachi Silhouette Standing Inside!
	var sanctum_mat: ShaderMaterial = MB.make_aura_mat(Color(1.0, 0.62, 0.12), Color(1.0, 0.96, 0.65), 0.52, 1.6, 1.8, 3.0)
	var sanctum_gem: ArrayMesh = MB.build_faceted_shard(0.26, 0.088, 4, 0.48)
	MB.add_mesh(head_piv, sanctum_gem, sanctum_mat, Vector3(0.0, 0.25, 0.185), Vector3(8.0, 45.0, 0.0))
	var itachi_sil: ShaderMaterial = MB.make_toon_mat(Color(0.04, 0.03, 0.06), Color(1.0, 0.28, 0.08), 0.35, 0.004)
	var itachi_eye: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.05, 0.08), 3.0, 1.0)
	MB.add_cyl(head_piv, 0.020, 0.032, 0.088, Vector3(0.0, 0.345, 0.195), itachi_sil, Vector3.ZERO, 8)
	MB.add_sphere(head_piv, 0.022, Vector3(0.0, 0.402, 0.198), itachi_sil)
	for es in [-1.0, 1.0]:
		MB.add_sphere(head_piv, 0.005, Vector3(float(es) * 0.008, 0.405, 0.216), itachi_eye)

	# Massive Sweeping Samurai Kabuto Maedate (Twin Crescent Horns + Swept Ear Blades + Layered Shikoro)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var horn_pts := PackedVector3Array([
			Vector3(side * 0.06, 0.31, 0.17),
			Vector3(side * 0.24, 0.40, 0.15),
			Vector3(side * 0.42, 0.56, 0.09),
			Vector3(side * 0.48, 0.78, 0.02),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(horn_pts, PackedFloat32Array([0.046, 0.056, 0.038, 0.008]), 8, true, true, Vector2(1.4, 0.65)), armor_gold)
		# Swept side-temple kabuto wing-fins (Fukigaeshi)
		var ear_fin: ArrayMesh = MB.build_wing_feather(0.32, 0.14, 0.026, 0.08)
		MB.add_mesh(head_piv, ear_fin, armor_crimson, Vector3(side * 0.19, 0.24, 0.02), Vector3(-24.0, side * 112.0, -side * 16.0))
		# 2-tier neck-guard flaps (Shikoro) framing the head dramatically
		for si in 2:
			var flap: ArrayMesh = _build_curved_plate(0.22 + float(si) * 0.04, 0.22 + float(si) * 0.04, 95.0, 0.11, 0.026, 6, 2, 0.03)
			MB.add_mesh(head_piv, flap, armor_deep if si == 0 else armor_crimson, Vector3(0.0, 0.18 - float(si) * 0.09, -0.02), Vector3(0.0, side * 115.0, 0.0))

	# Sweeping Back Flame Mane Plumes streaming from helmet crown
	for mi in 5:
		var mf: float = float(mi) - 2.0
		var plume: ArrayMesh = MB.build_wing_feather(0.56 - absf(mf) * 0.06, 0.13, 0.022, 0.12)
		MB.add_mesh(head_piv, plume, flame_wing_mat, Vector3(mf * 0.085, 0.34 - absf(mf) * 0.03, -0.14), Vector3(-56.0, 180.0 - mf * 16.0, mf * 14.0))

	# ==========================================================================
	# 5. TOWERING ARCHED PERFECT SUSANOO TENGU WINGS (8 Blazing Flame Blades/Side!)
	# ==========================================================================
	var wing_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var w_piv := Node3D.new()
		w_piv.name = "SusanooWingL" if side < 0.0 else "SusanooWingR"
		w_piv.position = Vector3(side * 0.28, 0.48, -0.24)
		var w_base := Vector3(deg_to_rad(10.0), side * deg_to_rad(-18.0), -side * deg_to_rad(8.0))
		w_piv.rotation = w_base
		upper_piv.add_child(w_piv)

		# Arched Muscular Armored Wing-Arm Spar rising high above shoulders then sweeping wide!
		var spar_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.36, 0.46, -0.10),
			Vector3(side * 0.92, 0.64, -0.18),
			Vector3(side * 1.48, 0.42, -0.26),
		])
		var spar_rads := PackedFloat32Array([0.068, 0.056, 0.044, 0.016])
		MB.add_mesh(w_piv, MB.build_lofted_tube(spar_pts, spar_rads, 8, true, true), armor_crimson)
		# Wing elbow claw spike
		var wing_claw: ArrayMesh = MB.build_curved_horn(0.32, 0.042, 0.007, side * 0.08, 0.06, 6, 7)
		MB.add_mesh(w_piv, wing_claw, armor_gold, Vector3(side * 0.90, 0.64, -0.16), Vector3(12.0, 0.0, -side * 22.0))

		# 8 Towering Layered Flame-Blade Feathers fanning dramatically along the wing arch!
		for fi in 8:
			var t_f: float = float(fi) / 7.0
			var anchor: Vector3 = spar_pts[1].lerp(spar_pts[3], t_f)
			var f_len: float = lerpf(1.38, 1.82, sin(t_f * PI * 0.85))
			var f_wid: float = lerpf(0.24, 0.16, t_f)
			var f_mesh: ArrayMesh = MB.build_wing_feather(f_len, f_wid, 0.028, 0.15)
			MB.add_mesh(
				w_piv,
				f_mesh,
				flame_wing_mat if (fi % 2 == 0) else totsuka_mat,
				anchor,
				Vector3(18.0 - t_f * 26.0, side * (98.0 - t_f * 24.0), -side * (42.0 - t_f * 58.0))
			)
		wing_pivs.append({"node": w_piv, "base": w_base, "side": side})

	# ==========================================================================
	# 6. MASSIVE BROAD-SHOULDERED SAMURAI ARMS + 4-TIER O-SODE + TOTSUKA & YATA!
	# ==========================================================================
	var upper_arm_pts := PackedVector3Array([
		Vector3(0.0, 0.02, 0.0),
		Vector3(0.0, -0.18, 0.02),
		Vector3(0.0, -0.36, 0.04),
	])
	var upper_arm_rads := PackedFloat32Array([0.135, 0.122, 0.102])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, upper_arm_rads, 10, true, true)

	var forearm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.02, 0.18),
		Vector3(0.0, 0.0, 0.38),
	])
	var forearm_rads := PackedFloat32Array([0.108, 0.132, 0.095])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, forearm_rads, 10, true, true)
	var sode_curved: ArrayMesh = _build_curved_plate(0.24, 0.24, 118.0, 0.145, 0.032, 7, 3, 0.03)
	var vambrace_fin: ArrayMesh = MB.build_wing_feather(0.36, 0.12, 0.024, 0.06)

	var pauldrons: Array = []

	# --- RIGHT ARM (+X): Proud Wide Stance wielding Colossal Sake-Gourd TOTSUKA BLADE ---
	var r_arm_piv := Node3D.new()
	r_arm_piv.name = "SusanooRightArm"
	r_arm_piv.position = Vector3(0.52, 0.46, 0.02)
	var r_arm_base := Vector3(deg_to_rad(-22.0), deg_to_rad(-26.0), deg_to_rad(-30.0))
	r_arm_piv.rotation = r_arm_base
	upper_piv.add_child(r_arm_piv)
	MB.add_mesh(r_arm_piv, upper_arm_mesh, armor_obsidian)
	MB.add_mesh(r_arm_piv, MB.build_lofted_tube(upper_arm_pts, PackedFloat32Array([0.155, 0.142, 0.122]), 10, true, true), chakra_shell)

	# 4-Tier Massive Curved O-Sode Shoulder Armor + Upward Oni Horn
	var r_sode := Node3D.new()
	r_sode.position = Vector3(0.04, 0.10, 0.0)
	var r_sode_base := Vector3(0.0, 0.0, deg_to_rad(-16.0))
	r_sode.rotation = r_sode_base
	r_arm_piv.add_child(r_sode)
	for li in 4:
		var lf: float = float(li)
		var smat: Material = armor_gold if li == 0 else (armor_crimson if li % 2 == 1 else armor_deep)
		MB.add_mesh(r_sode, sode_curved, smat, Vector3(0.02 + lf * 0.025, 0.04 - lf * 0.095, 0.0), Vector3(0.0, 90.0, -(12.0 + lf * 6.0)))
	MB.add_mesh(r_sode, MB.build_curved_horn(0.34, 0.052, 0.008, 0.12, -0.04, 6, 7), armor_gold, Vector3(0.06, 0.10, 0.0), Vector3(0.0, 0.0, -32.0))
	pauldrons.append({"node": r_sode, "base": r_sode_base, "side": 1.0})

	var r_elbow_piv := Node3D.new()
	r_elbow_piv.name = "SusanooRightElbow"
	r_elbow_piv.position = Vector3(0.0, -0.34, 0.04)
	var r_elbow_base := Vector3(deg_to_rad(-12.0), deg_to_rad(18.0), deg_to_rad(8.0))
	r_elbow_piv.rotation = r_elbow_base
	r_arm_piv.add_child(r_elbow_piv)
	MB.add_mesh(r_elbow_piv, forearm_mesh, armor_crimson)
	MB.add_mesh(r_elbow_piv, vambrace_fin, armor_gold, Vector3(0.10, 0.02, 0.12), Vector3(0.0, 14.0, -35.0))
	MB.add_sphere(r_elbow_piv, 0.112, Vector3(0.0, 0.0, 0.40), armor_deep, Vector3(1.08, 0.96, 1.18))

	# Colossal Sake-Gourd (Hisagu) + Blazing Spiraling TOTSUKA SPIRIT BLADE (2.15m!)
	var totsuka_root := Node3D.new()
	totsuka_root.name = "TotsukaBlade"
	totsuka_root.position = Vector3(0.02, 0.04, 0.42)
	totsuka_root.rotation_degrees = Vector3(-34.0, -18.0, 12.0)
	r_elbow_piv.add_child(totsuka_root)

	var gourd_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.34),
		Vector3(0.0, 0.0, -0.24),
		Vector3(0.0, 0.0, -0.14),
		Vector3(0.0, 0.0, -0.06),
		Vector3(0.0, 0.0, 0.06),
	])
	var gourd_rads := PackedFloat32Array([0.036, 0.128, 0.058, 0.095, 0.072])
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(gourd_pts, gourd_rads, 12, true, true), armor_gold)
	MB.add_torus(totsuka_root, 0.052, 0.075, Vector3(0.0, 0.0, -0.14), armor_crimson, Vector3(90.0, 0.0, 0.0))

	var totsuka_blade: ArrayMesh = MB.build_blade_mesh(2.15, 0.30, 0.068, 0.18, 14, false)
	var totsuka_core: ArrayMesh = MB.build_blade_mesh(1.98, 0.12, 0.030, 0.15, 10, false)
	MB.add_mesh(totsuka_root, totsuka_blade, totsuka_mat, Vector3(0.0, 0.0, 0.06))
	MB.add_mesh(totsuka_root, totsuka_core, eye_glow, Vector3(0.0, 0.0, 0.08))
	# Coiling fire spiral ribbon erupting out of the sake gourd along the Totsuka blade!
	var sp_pts := PackedVector3Array()
	var sp_rads := PackedFloat32Array()
	for si in 14:
		var ts: float = float(si) / 13.0
		var ang: float = ts * TAU * 2.2
		var sr: float = lerpf(0.12, 0.03, ts)
		sp_pts.append(Vector3(cos(ang) * sr, sin(ang) * sr + ts * ts * 0.16, 0.08 + ts * 1.92))
		sp_rads.append(lerpf(0.038, 0.008, ts))
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(sp_pts, sp_rads, 7, true, true), flame_wing_mat)

	# --- LEFT ARM (-X): Broad Heroic Stance holding Colossal YATA MIRROR SHIELD ---
	var l_arm_piv := Node3D.new()
	l_arm_piv.name = "SusanooLeftArm"
	l_arm_piv.position = Vector3(-0.52, 0.46, 0.02)
	var l_arm_base := Vector3(deg_to_rad(-16.0), deg_to_rad(24.0), deg_to_rad(32.0))
	l_arm_piv.rotation = l_arm_base
	upper_piv.add_child(l_arm_piv)
	MB.add_mesh(l_arm_piv, upper_arm_mesh, armor_obsidian)
	MB.add_mesh(l_arm_piv, MB.build_lofted_tube(upper_arm_pts, PackedFloat32Array([0.155, 0.142, 0.122]), 10, true, true), chakra_shell)

	var l_sode := Node3D.new()
	l_sode.position = Vector3(-0.04, 0.10, 0.0)
	var l_sode_base := Vector3(0.0, 0.0, deg_to_rad(16.0))
	l_sode.rotation = l_sode_base
	l_arm_piv.add_child(l_sode)
	for li in 4:
		var lf: float = float(li)
		var smat: Material = armor_gold if li == 0 else (armor_crimson if li % 2 == 1 else armor_deep)
		MB.add_mesh(l_sode, sode_curved, smat, Vector3(-(0.02 + lf * 0.025), 0.04 - lf * 0.095, 0.0), Vector3(0.0, -90.0, 12.0 + lf * 6.0))
	MB.add_mesh(l_sode, MB.build_curved_horn(0.34, 0.052, 0.008, -0.12, -0.04, 6, 7), armor_gold, Vector3(-0.06, 0.10, 0.0), Vector3(0.0, 0.0, 32.0))
	pauldrons.append({"node": l_sode, "base": l_sode_base, "side": -1.0})

	var l_elbow_piv := Node3D.new()
	l_elbow_piv.name = "SusanooLeftElbow"
	l_elbow_piv.position = Vector3(0.0, -0.34, 0.04)
	var l_elbow_base := Vector3(deg_to_rad(-18.0), deg_to_rad(-18.0), 0.0)
	l_elbow_piv.rotation = l_elbow_base
	l_arm_piv.add_child(l_elbow_piv)
	MB.add_mesh(l_elbow_piv, forearm_mesh, armor_crimson)
	MB.add_mesh(l_elbow_piv, vambrace_fin, armor_gold, Vector3(-0.10, 0.02, 0.12), Vector3(0.0, -14.0, 35.0))
	MB.add_sphere(l_elbow_piv, 0.112, Vector3(0.0, 0.0, 0.40), armor_deep, Vector3(1.08, 0.96, 1.18))

	var yata_root := Node3D.new()
	yata_root.name = "YataMirrorShield"
	yata_root.position = Vector3(-0.14, 0.04, 0.42)
	yata_root.rotation_degrees = Vector3(4.0, -48.0, 0.0)
	l_elbow_piv.add_child(yata_root)

	var yata_dome: ArrayMesh = _build_hex_mirror_mesh(0.56, 0.16)
	MB.add_mesh(yata_root, yata_dome, yata_mat)
	var yata_rim: ArrayMesh = MB.build_band_ring(0.55, 0.55, 0.068, 0.054, 6)
	MB.add_mesh(yata_root, yata_rim, armor_gold, Vector3(0.0, 0.0, 0.02), Vector3(90.0, 0.0, 0.0))
	var yata_inner: ArrayMesh = MB.build_band_ring(0.28, 0.28, 0.042, 0.030, 6)
	MB.add_mesh(yata_root, yata_inner, eye_glow, Vector3(0.0, 0.0, 0.095), Vector3(90.0, 0.0, 0.0))
	var hex_spike: ArrayMesh = MB.build_curved_horn(0.26, 0.038, 0.005, 0.038, 0.048, 5, 6)
	for hi in 6:
		var hang: float = (float(hi) / 6.0) * TAU
		MB.add_mesh(yata_root, hex_spike, totsuka_mat, Vector3(cos(hang) * 0.56, sin(hang) * 0.56, 0.015), Vector3(0.0, 0.0, rad_to_deg(hang) - 90.0))

	# ==========================================================================
	# 7. BLAZING WAR-GOD GROUND SEAL & SURGING CHAKRA FLAME PILLARS
	# ==========================================================================
	var floor_ring: MeshInstance3D = MB.add_torus(susanoo_root, 0.72, 0.82, Vector3(0.0, -0.86, 0.0), flame_wing_mat)
	floor_ring.set_meta("orbit_spin", 1.3)
	floor_ring.set_meta("orbit_axis", "y")
	orbiters.append(floor_ring)

	# 8 surging ground flame tongues around Susanoo's feet
	var ground_flame: ArrayMesh = MB.build_curved_horn(0.58, 0.078, 0.008, 0.06, -0.06, 6, 7)
	var flame_ring_piv := Node3D.new()
	flame_ring_piv.position = Vector3(0.0, -0.88, 0.0)
	susanoo_root.add_child(flame_ring_piv)
	for fi in 8:
		var fang: float = (float(fi) / 8.0) * TAU
		MB.add_mesh(flame_ring_piv, ground_flame, chakra_shell, Vector3(cos(fang) * 0.76, 0.0, sin(fang) * 0.76), Vector3(0.0, -rad_to_deg(fang), 0.0))
	flame_ring_piv.set_meta("orbit_spin", -0.85)
	flame_ring_piv.set_meta("orbit_axis", "y")
	orbiters.append(flame_ring_piv)

	anim_parts["susanoo_root"] = susanoo_root
	anim_parts["pelvis"] = pelvis_piv
	anim_parts["upper"] = upper_piv
	anim_parts["legs"] = leg_pivs
	anim_parts["knees"] = knee_pivs
	anim_parts["wings"] = wing_pivs
	anim_parts["pauldrons"] = pauldrons
	anim_parts["r_arm"] = r_arm_piv
	anim_parts["r_arm_base"] = r_arm_base
	anim_parts["r_elbow"] = r_elbow_piv
	anim_parts["r_elbow_base"] = r_elbow_base
	anim_parts["l_arm"] = l_arm_piv
	anim_parts["l_arm_base"] = l_arm_base
	anim_parts["l_elbow"] = l_elbow_piv
	anim_parts["l_elbow_base"] = l_elbow_base

	return {
		"hide_human_body": true,
		"rig_scale": 2.45,
		"hover_y": 0.0,
		"chains": [],
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(1.0, 0.44, 0.10),
			"iris": Color(1.0, 0.08, 0.08),
			"iris_emit": Color(1.0, 0.18, 0.06),
		},
		"custom_animate": Callable(load("res://scripts/rig/awakening_susanoo.gd"), "animate"),
	}


static func animate(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var blend: float = clampf(dt * 14.0, 0.0, 1.0)
	var is_moving: bool = (state == STATE_MOVE)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_guarding: bool = (state == STATE_GUARD)
	var breath: float = sin(t * 2.8)

	var susanoo_root: Node3D = anim_parts.get("susanoo_root") as Node3D
	var upper: Node3D = anim_parts.get("upper") as Node3D
	var r_arm: Node3D = anim_parts.get("r_arm") as Node3D
	var r_elbow: Node3D = anim_parts.get("r_elbow") as Node3D
	var l_arm: Node3D = anim_parts.get("l_arm") as Node3D
	var l_elbow: Node3D = anim_parts.get("l_elbow") as Node3D
	var r_base: Vector3 = anim_parts.get("r_arm_base", Vector3.ZERO)
	var r_ebase: Vector3 = anim_parts.get("r_elbow_base", Vector3.ZERO)
	var l_base: Vector3 = anim_parts.get("l_arm_base", Vector3.ZERO)
	var l_ebase: Vector3 = anim_parts.get("l_elbow_base", Vector3.ZERO)

	var root_rot := Vector3.ZERO
	var upper_rot := Vector3(breath * 0.02, 0.16, 0.0)
	var r_target: Vector3 = r_base + Vector3(breath * 0.05, 0.0, -breath * 0.03)
	var r_etarget: Vector3 = r_ebase + Vector3(breath * 0.04, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.04, 0.0, breath * 0.03)
	var l_etarget: Vector3 = l_ebase + Vector3(-breath * 0.03, 0.0, 0.0)
	var wing_flare: float = breath * 0.07
	var wing_sweep: float = 0.0

	if is_moving:
		var stride: float = sin(t * 9.5)
		root_rot.x = 0.08
		upper_rot = Vector3(0.06, -stride * 0.12, 0.0)
		r_target = r_base + Vector3(-stride * 0.26, 0.0, 0.0)
		l_target = l_base + Vector3(stride * 0.18, 0.0, 0.0)
		wing_sweep = 0.14
	elif is_dashing:
		root_rot.x = 0.20
		upper_rot = Vector3(0.12, 0.16, 0.0)
		r_target = r_base + Vector3(deg_to_rad(28.0), deg_to_rad(-24.0), deg_to_rad(-16.0))
		l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(-28.0), deg_to_rad(10.0))
		wing_sweep = 0.42
	elif is_guarding:
		upper_rot = Vector3(-0.04, -0.36, 0.0)
		l_target = Vector3(deg_to_rad(-52.0), deg_to_rad(-44.0), deg_to_rad(6.0))
		l_etarget = Vector3(deg_to_rad(-14.0), deg_to_rad(-38.0), 0.0)
		r_target = Vector3(deg_to_rad(-36.0), deg_to_rad(-24.0), deg_to_rad(-22.0))
		wing_flare = -0.20
	elif is_attacking:
		var is_heavy: bool = attack_id.begins_with("x") or attack_id.begins_with("z_") or attack_id.begins_with("a_b_")
		if attack_phase == "windup" or attack_phase == "startup":
			upper_rot = Vector3(-0.16, -0.52, 0.0)
			r_target = Vector3(deg_to_rad(-104.0), deg_to_rad(-38.0), deg_to_rad(-28.0))
			r_etarget = Vector3(deg_to_rad(-36.0), deg_to_rad(16.0), 0.0)
			l_target = Vector3(deg_to_rad(-28.0), deg_to_rad(32.0), deg_to_rad(24.0))
			wing_flare = 0.28
		elif attack_phase == "active":
			var slash_yaw: float = 58.0 if is_heavy else 38.0
			upper_rot = Vector3(0.20, 0.58 if is_heavy else 0.44, 0.0)
			r_target = Vector3(deg_to_rad(-44.0), deg_to_rad(slash_yaw), deg_to_rad(12.0))
			r_etarget = Vector3(deg_to_rad(10.0), deg_to_rad(26.0), 0.0)
			l_target = Vector3(deg_to_rad(-44.0), deg_to_rad(-20.0), deg_to_rad(12.0))
			wing_flare = 0.34
			blend = clampf(dt * 24.0, 0.0, 1.0)
		else:
			upper_rot = Vector3(0.06, 0.22, 0.0)
			r_target = Vector3(deg_to_rad(-26.0), deg_to_rad(16.0), deg_to_rad(-8.0))

	if is_instance_valid(susanoo_root):
		susanoo_root.rotation = susanoo_root.rotation.lerp(root_rot, blend)
	if is_instance_valid(upper):
		upper.rotation = upper.rotation.lerp(upper_rot, blend)
	if is_instance_valid(r_arm):
		r_arm.rotation = r_arm.rotation.lerp(r_target, blend)
	if is_instance_valid(r_elbow):
		r_elbow.rotation = r_elbow.rotation.lerp(r_etarget, blend)
	if is_instance_valid(l_arm):
		l_arm.rotation = l_arm.rotation.lerp(l_target, blend)
	if is_instance_valid(l_elbow):
		l_elbow.rotation = l_elbow.rotation.lerp(l_etarget, blend)

	var legs: Array = anim_parts.get("legs", [])
	var knees: Array = anim_parts.get("knees", [])
	for i in mini(legs.size(), knees.size()):
		var ld: Dictionary = legs[i]
		var kd: Dictionary = knees[i]
		var l_node: Node3D = ld.get("node") as Node3D
		var k_node: Node3D = kd.get("node") as Node3D
		var side: float = float(ld.get("side", 1.0))
		var lbase: Vector3 = ld.get("base", Vector3.ZERO)
		var kbase: Vector3 = kd.get("base", Vector3.ZERO)
		var lt: Vector3 = lbase
		var kt: Vector3 = kbase
		if is_moving:
			var ph: float = sin(t * 9.5) * side
			lt.x = -0.06 + ph * 0.38
			kt.x = maxf(0.08, 0.30 - ph * 0.32)
		elif is_dashing:
			lt.x = 0.26 * side
			kt.x = 0.42
		elif is_attacking:
			lt.x = -0.20 if side < 0.0 else 0.22
			kt.x = 0.30
		if is_instance_valid(l_node):
			l_node.rotation = l_node.rotation.lerp(lt, blend)
		if is_instance_valid(k_node):
			k_node.rotation = k_node.rotation.lerp(kt, blend)

	var wings: Array = anim_parts.get("wings", [])
	for w_item in wings:
		var wd: Dictionary = w_item
		var w_node: Node3D = wd.get("node") as Node3D
		if is_instance_valid(w_node):
			var wbase: Vector3 = wd.get("base", Vector3.ZERO)
			var wside: float = float(wd.get("side", 1.0))
			var wt := Vector3(wbase.x + wing_sweep * 0.28, wbase.y - wside * (wing_sweep + wing_flare), wbase.z - wside * wing_flare * 0.35)
			w_node.rotation = w_node.rotation.lerp(wt, blend)

	var pauldrons: Array = anim_parts.get("pauldrons", [])
	for p_item in pauldrons:
		var pd: Dictionary = p_item
		var p_node: Node3D = pd.get("node") as Node3D
		if is_instance_valid(p_node):
			var pbase: Vector3 = pd.get("base", Vector3.ZERO)
			var pside: float = float(pd.get("side", 1.0))
			p_node.rotation = p_node.rotation.lerp(Vector3(pbase.x, pbase.y, pbase.z - pside * (0.16 if is_attacking else breath * 0.04)), blend)


static func _build_curved_plate(
	rad_x: float,
	rad_z: float,
	arc_deg: float,
	height: float,
	thickness: float,
	segs_u: int,
	segs_v: int,
	flare: float
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_arc: float = deg_to_rad(arc_deg * 0.5)
	var out_grid: Array = []
	var in_grid: Array = []
	for iv in segs_v + 1:
		var tv: float = float(iv) / float(segs_v)
		var y: float = (0.5 - tv) * height
		var f: float = tv * flare
		var o_row := PackedVector3Array()
		var i_row := PackedVector3Array()
		for iu in segs_u + 1:
			var tu: float = float(iu) / float(segs_u)
			var a: float = lerpf(-half_arc, half_arc, tu)
			var sx: float = sin(a)
			var cz: float = cos(a)
			o_row.append(Vector3(sx * (rad_x + thickness + f), y, cz * (rad_z + thickness + f)))
			i_row.append(Vector3(sx * (rad_x + f), y, cz * (rad_z + f)))
		out_grid.append(o_row)
		in_grid.append(i_row)

	for iv in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		for iu in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			var a: Vector3 = out_grid[iv][iu]
			var b: Vector3 = out_grid[iv][iu + 1]
			var c: Vector3 = out_grid[iv + 1][iu + 1]
			var d: Vector3 = out_grid[iv + 1][iu]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(d)

			var ia: Vector3 = in_grid[iv][iu]
			var ib: Vector3 = in_grid[iv][iu + 1]
			var ic: Vector3 = in_grid[iv + 1][iu + 1]
			var id_: Vector3 = in_grid[iv + 1][iu]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(ia)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(ic)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(ib)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(ia)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(id_)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(ic)
	st.generate_normals()
	return st.commit()


static func _build_kabuto_dome(radius: float = 0.215, height: float = 0.24) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 12
	var rings: int = 5
	var grid: Array = []
	for ir in rings + 1:
		var t: float = float(ir) / float(rings)
		var phi: float = t * PI * 0.52
		var r: float = radius * cos(phi)
		var y: float = height * sin(phi) - 0.04
		var row := PackedVector3Array()
		for iseg in segs + 1:
			var a: float = (float(iseg) / float(segs)) * TAU
			var ridge: float = 1.0 + 0.05 * cos(a * 6.0)
			row.append(Vector3(sin(a) * r * ridge * 1.04, y, cos(a) * r * ridge * 1.12))
		grid.append(row)
	for ir in rings:
		for iseg in segs:
			var a: Vector3 = grid[ir][iseg]
			var b: Vector3 = grid[ir][iseg + 1]
			var c: Vector3 = grid[ir + 1][iseg + 1]
			var d: Vector3 = grid[ir + 1][iseg]
			st.set_uv(Vector2(float(iseg) / float(segs), float(ir) / float(rings))); st.add_vertex(a)
			st.set_uv(Vector2(float(iseg + 1) / float(segs), float(ir + 1) / float(rings))); st.add_vertex(c)
			st.set_uv(Vector2(float(iseg + 1) / float(segs), float(ir) / float(rings))); st.add_vertex(b)
			st.set_uv(Vector2(float(iseg) / float(segs), float(ir) / float(rings))); st.add_vertex(a)
			st.set_uv(Vector2(float(iseg) / float(segs), float(ir + 1) / float(rings))); st.add_vertex(d)
			st.set_uv(Vector2(float(iseg + 1) / float(segs), float(ir + 1) / float(rings))); st.add_vertex(c)
	st.generate_normals()
	return st.commit()


static func _build_hex_mirror_mesh(radius: float = 0.56, depth: float = 0.16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var center_front := Vector3(0.0, 0.0, depth)
	var center_back := Vector3(0.0, 0.0, -0.02)
	var mid_r: float = radius * 0.56
	var mid_z: float = depth * 0.68

	var inner_ring := PackedVector3Array()
	var outer_ring := PackedVector3Array()
	for i in 6:
		var a: float = (float(i) / 6.0) * TAU
		inner_ring.append(Vector3(cos(a) * mid_r, sin(a) * mid_r, mid_z))
		outer_ring.append(Vector3(cos(a) * radius, sin(a) * radius, 0.0))

	for i in 6:
		var ni: int = (i + 1) % 6
		var u0: float = float(i) / 6.0
		var u1: float = float(i + 1) / 6.0

		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_front)
		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])

		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_back)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])

	st.generate_normals()
	return st.commit()
