extends RefCounted

# Itachi Mangekyo Awakening: Colossal Perfect Susanoo — Tengu War-God Giant
# Faithful to ref_susanoo.png & VISUAL_SPEC.md:
# - 8.5-head towering samurai war-god (rig_scale = 2.45, hide_human_body = true)
# - Deep smoky crimson chakra core (#2A0A04) + vibrant chakra-orange Yoroi plates (#E85412)
#   + HDR incandescent Fresnel rim (#FFE999) + rising flame UV turbulence (WebGL2 safe)
# - Long-nosed Tengu demon mask, Kabuto horns, glowing forehead diamond sanctum w/ Itachi silhouette
# - 7-tier chest Yoroi, 4-tier O-sode pauldrons, 3-panel Kusazuri skirt over dark smoky Hakama
# - Sweeping arched giant chakra wings (~2.0H wingspan) drooping gracefully to calf height
# - Right hand: pinched double-bulb Sake Gourd + blazing wavy Totsuka Flame Greatsword
# - Left hand: translucent hemispherical Yata Mirror Fresnel dome shield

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

	# --- Reference Color Palette (VISUAL_SPEC 2-1) ---
	var col_core := Color.html("#2A0A04")
	var col_shadow := Color.html("#7E1E08")
	var col_main := Color.html("#E85412").lerp(accent_col, 0.12)
	var col_tang := Color.html("#FF9A2E")
	var col_rim := Color.html("#FFE999")
	var col_pilot := Color.html("#1B0905")

	# 1) Dark smoky inner chakra body (arms/sleeves/hakama thighs) — heavy dark core, crisp bright rim
	var body_smoke_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.88),
		Color(col_shadow.r * 0.85, col_shadow.g * 0.85, col_shadow.b * 0.85, 0.90),
		col_rim,
		2.2,
		2.6,
		0.72,
		0.14,
		0.0,
		0.0,
		Vector2(0.05, -0.55)
	)
	# 2) Layered O-Yoroi horizontal lamellar armor (chest & kusazuri — crisp dark horizontal bands!)
	var armor_lame_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.92),
		Color(col_main.r, col_main.g, col_main.b, 0.94),
		col_rim,
		2.3,
		2.6,
		0.32,
		0.86,
		6.0,
		0.0,
		Vector2(0.04, -0.45)
	)
	# 3) Smooth sculpted chakra armor (kabuto, horns, tengu mask, greaves, gourd)
	var armor_plate_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.92),
		Color(col_main.r, col_main.g, col_main.b, 0.95),
		col_rim,
		2.3,
		2.7,
		0.28,
		0.88,
		0.0,
		0.0,
		Vector2(0.04, -0.40)
	)
	# 4) Deep vermilion mask / shadow armor (menpo jaw, shikoro inner flaps, shimenawa sash)
	var armor_deep_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.92),
		Color(col_shadow.r, col_shadow.g, col_shadow.b, 0.94),
		col_tang,
		2.2,
		2.4,
		0.40,
		0.76,
		0.0,
		0.0,
		Vector2(0.05, -0.50)
	)
	# 5) Translucent chakra wings (rich vermilion-orange vanes + HDR gold rim + upward flame flow)
	var wing_feather_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_shadow.r * 0.85, col_shadow.g * 0.85, col_shadow.b * 0.85, 0.78),
		Color(col_main.r, col_main.g, col_main.b, 0.88),
		col_rim,
		2.8,
		2.3,
		0.20,
		0.86,
		0.0,
		0.0,
		Vector2(0.08, -1.05)
	)
	var wing_covert_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.84),
		Color(col_shadow.r * 1.25, col_shadow.g * 1.25, col_shadow.b * 1.25, 0.90),
		col_tang,
		2.6,
		2.2,
		0.24,
		0.84,
		0.0,
		0.0,
		Vector2(0.06, -0.90)
	)
	# 6) Totsuka Flame Blade (waving jagged fire edge + fiery orange tongues around #FFE999 core)
	var totsuka_flame_mat: ShaderMaterial = MB.make_flame_blade_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.96),
		col_rim,
		2.6,
		0.065,
		9.5,
		0.0,
		col_core,
		0.14,
		0.52,
		0.95,
		Vector2(0.08, -1.85)
	)
	# 7) Yata Mirror Translucent Dome Shield
	var yata_dome_mat: ShaderMaterial = MB.make_dome_shield_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.16),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.95),
		1.8,
		2.9,
		2.4
	)
	# 8) Incandescent Eye Glow & Sanctum Pilot Silhouette
	var eye_glow: StandardMaterial3D = MB.make_glow_mat(col_rim, 3.6, 1.0)
	var pilot_mat := StandardMaterial3D.new()
	pilot_mat.albedo_color = col_pilot
	pilot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fang_mat := MB.make_glow_mat(Color(1.0, 0.94, 0.78), 1.8, 1.0)

	var susanoo_root := Node3D.new()
	susanoo_root.name = "SusanooWarGodRoot"
	root.add_child(susanoo_root)

	# ==========================================================================
	# 1. SLIM CINCHED PELVIS, SHIMENAWA SASH & 3-SPLIT KUSAZURI SKIRT
	# ==========================================================================
	var pelvis_piv := Node3D.new()
	pelvis_piv.name = "SusanooPelvis"
	pelvis_piv.position = Vector3(0.0, -0.02, 0.0)
	susanoo_root.add_child(pelvis_piv)

	# Dark smoky chakra hip core
	MB.add_cyl(pelvis_piv, 0.175, 0.195, 0.18, Vector3(0.0, 0.01, 0.0), body_smoke_mat, Vector3.ZERO, 14)

	# Twisted chakra Obi belt & front bow knot (exact match to ref_susanoo.png waist)
	var obi_pts := PackedVector3Array()
	var obi_rads := PackedFloat32Array()
	for ri in 21:
		var ang: float = (float(ri) / 20.0) * TAU
		var twist: float = 0.032 + 0.006 * sin(ang * 6.0)
		obi_pts.append(Vector3(sin(ang) * 0.195, 0.065 + cos(ang * 2.0) * 0.008, cos(ang) * 0.165))
		obi_rads.append(twist)
	MB.add_mesh(pelvis_piv, MB.build_lofted_tube(obi_pts, obi_rads, 8, false, false), armor_plate_mat)
	MB.add_sphere(pelvis_piv, 0.056, Vector3(0.0, 0.068, 0.178), armor_plate_mat, Vector3(1.32, 0.86, 0.78))
	for ts in [-1.0, 1.0]:
		var s: float = float(ts)
		var sash_pts := PackedVector3Array([
			Vector3(s * 0.032, 0.065, 0.175),
			Vector3(s * 0.115, 0.048, 0.165),
			Vector3(s * 0.165, 0.008, 0.125),
		])
		MB.add_mesh(pelvis_piv, MB.build_lofted_tube(sash_pts, PackedFloat32Array([0.026, 0.030, 0.014]), 7, true, true), armor_plate_mat)

	# 3-Split Samurai Kusazuri Hip Tassets (front panel + left/right hip panels, 3 tiers each!)
	# Leaving dark smoky Hakama thighs visible between front and side tassets like ref_susanoo.png!
	var front_tasset: ArrayMesh = MB.build_curved_plate(0.18, 0.165, 58.0, 0.34, 0.026, 6, 4, 0.045)
	MB.add_mesh(pelvis_piv, front_tasset, armor_lame_mat, Vector3(0.0, -0.14, 0.025), Vector3(-6.0, 0.0, 0.0))
	var back_tasset: ArrayMesh = MB.build_curved_plate(0.19, 0.17, 68.0, 0.34, 0.026, 6, 4, 0.05)
	MB.add_mesh(pelvis_piv, back_tasset, armor_lame_mat, Vector3(0.0, -0.14, -0.02), Vector3(6.0, 180.0, 0.0))
	var side_tasset: ArrayMesh = MB.build_curved_plate(0.185, 0.17, 68.0, 0.30, 0.026, 6, 4, 0.055)
	for ss in [-1.0, 1.0]:
		var s: float = float(ss)
		MB.add_mesh(pelvis_piv, side_tasset, armor_lame_mat, Vector3(s * 0.03, -0.12, 0.0), Vector3(0.0, s * 86.0, -s * 10.0))

	# ==========================================================================
	# 2. ATHLETIC 8.5-HEAD HAKAMA LEGS & ARMORED GREAVES (soles at y = -0.90)
	# ==========================================================================
	# Pelvis is at y = -0.02; hip joint at y = -0.04 -> world_local = -0.06
	# Upper leg len = 0.41, knee = -0.47; Lower leg + foot sole = -0.43 -> total -0.90!
	var hakama_pts := PackedVector3Array([
		Vector3(0.0, 0.03, 0.0),
		Vector3(0.0, -0.16, 0.018),
		Vector3(0.0, -0.32, 0.010),
		Vector3(0.0, -0.41, 0.0),
	])
	var hakama_rads := PackedFloat32Array([0.132, 0.156, 0.135, 0.088])
	var hakama_mesh: ArrayMesh = MB.build_lofted_tube(hakama_pts, hakama_rads, 12, true, true, Vector2(1.06, 1.08))

	var greave_pts := PackedVector3Array([
		Vector3(0.0, 0.02, 0.0),
		Vector3(0.0, -0.15, -0.008),
		Vector3(0.0, -0.34, 0.0),
	])
	var greave_rads := PackedFloat32Array([0.086, 0.104, 0.072])
	var greave_mesh: ArrayMesh = MB.build_lofted_tube(greave_pts, greave_rads, 12, true, true)
	var shin_plate: ArrayMesh = MB.build_curved_plate(0.082, 0.092, 130.0, 0.30, 0.022, 6, 4, 0.005)
	var knee_plate: ArrayMesh = MB.build_curved_plate(0.078, 0.086, 110.0, 0.11, 0.022, 6, 3, 0.015)

	var leg_pivs: Array = []
	var knee_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var l_piv := Node3D.new()
		l_piv.name = "SusanooLegL" if side < 0.0 else "SusanooLegR"
		l_piv.position = Vector3(side * 0.145, -0.04, 0.0)
		var l_base_rot := Vector3(deg_to_rad(-5.0), side * deg_to_rad(-10.0), side * deg_to_rad(6.0))
		l_piv.rotation = l_base_rot
		pelvis_piv.add_child(l_piv)
		# Dark smoky Hakama thigh (strong contrast against orange kusazuri & shin!)
		MB.add_mesh(l_piv, hakama_mesh, body_smoke_mat)

		var k_piv := Node3D.new()
		k_piv.name = "SusanooKneeL" if side < 0.0 else "SusanooKneeR"
		k_piv.position = Vector3(0.0, -0.41, 0.0)
		var k_base_rot := Vector3(deg_to_rad(6.0), 0.0, -side * deg_to_rad(4.0))
		k_piv.rotation = k_base_rot
		l_piv.add_child(k_piv)
		MB.add_mesh(k_piv, greave_mesh, body_smoke_mat)
		# Ornate front shin armor + sculpted poleyn knee guard
		MB.add_mesh(k_piv, shin_plate, armor_plate_mat, Vector3(0.0, -0.19, 0.01))
		MB.add_mesh(k_piv, knee_plate, armor_plate_mat, Vector3(0.0, 0.01, 0.024), Vector3(-12.0, 0.0, 0.0))
		# Cord ties around top and bottom of greave
		MB.add_torus(k_piv, 0.082, 0.098, Vector3(0.0, -0.06, 0.005), armor_plate_mat)
		MB.add_torus(k_piv, 0.068, 0.084, Vector3(0.0, -0.34, 0.005), armor_plate_mat)

		# Sleek Samurai Armored Boots / Sandals resting cleanly at y_local = -0.90!
		MB.add_sphere(k_piv, 0.072, Vector3(0.0, -0.39, 0.065), armor_deep_mat, Vector3(0.95, 0.56, 1.72))
		MB.add_cyl(k_piv, 0.072, 0.082, 0.036, Vector3(0.0, -0.415, 0.065), armor_plate_mat, Vector3.ZERO, 10)

		leg_pivs.append({"node": l_piv, "base": l_base_rot, "side": side})
		knee_pivs.append({"node": k_piv, "base": k_base_rot, "side": side})

	# ==========================================================================
	# 3. V-TAPERED HEROIC SAMURAI TORSO (7-TIER YOROI ARMOR OVER DARK CORE)
	# ==========================================================================
	var upper_piv := Node3D.new()
	upper_piv.name = "SusanooUpperTorso"
	upper_piv.position = Vector3(0.0, 0.04, 0.0)
	susanoo_root.add_child(upper_piv)

	# Dark smoky chakra under-body core (slim in Z so 7-tier chest Yoroi always sits proudly in front!)
	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.03, 0.0),
		Vector3(0.0, 0.16, 0.01),
		Vector3(0.0, 0.40, 0.01),
		Vector3(0.0, 0.60, 0.0),
	])
	var torso_rads := PackedFloat32Array([0.162, 0.205, 0.285, 0.245])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(torso_pts, torso_rads, 16, true, true, Vector2(1.18, 0.66)), body_smoke_mat)

	# Layered Horizontal 7-Tier O-Yoroi Chest & Belly Carapace (exact match to ref_susanoo.png!)
	var do_plate: ArrayMesh = MB.build_curved_plate(0.240, 0.215, 165.0, 0.46, 0.034, 12, 8, -0.042)
	MB.add_mesh(upper_piv, do_plate, armor_lame_mat, Vector3(0.0, 0.25, 0.025))
	# Back Yoroi carapace
	var back_do: ArrayMesh = MB.build_curved_plate(0.235, 0.210, 155.0, 0.46, 0.032, 10, 6, -0.038)
	MB.add_mesh(upper_piv, back_do, armor_lame_mat, Vector3(0.0, 0.25, -0.020), Vector3(0.0, 180.0, 0.0))

	# Upper chest Munaita collar bib + shoulder straps (Watagami)
	var bib_plate: ArrayMesh = MB.build_curved_plate(0.235, 0.205, 118.0, 0.125, 0.028, 8, 3, -0.01)
	MB.add_mesh(upper_piv, bib_plate, armor_plate_mat, Vector3(0.0, 0.49, 0.018), Vector3(-12.0, 0.0, 0.0))
	for ws in [-1.0, 1.0]:
		var s: float = float(ws)
		var strap_pts := PackedVector3Array([
			Vector3(s * 0.13, 0.51, 0.175),
			Vector3(s * 0.16, 0.62, 0.03),
			Vector3(s * 0.15, 0.56, -0.15),
		])
		MB.add_mesh(upper_piv, MB.build_lofted_tube(strap_pts, PackedFloat32Array([0.040, 0.044, 0.038]), 7, true, true, Vector2(1.4, 0.45)), armor_plate_mat)

	# Standing Samurai Gorget / Collar framing the neck cleanly
	var collar_ring: ArrayMesh = MB.build_band_ring(0.165, 0.160, 0.11, 0.026, 18)
	MB.add_mesh(upper_piv, collar_ring, armor_deep_mat, Vector3(0.0, 0.61, -0.01), Vector3(-8.0, 0.0, 0.0))

	# ==========================================================================
	# 4. SHARP TENGU DEMON MASK + KABUTO HORNS + FOREHEAD SANCTUM + ITACHI
	# ==========================================================================
	var head_piv := Node3D.new()
	head_piv.name = "SusanooHead"
	head_piv.position = Vector3(0.0, 0.69, 0.02)
	upper_piv.add_child(head_piv)

	# Muscular dark smoky neck
	MB.add_cyl(head_piv, 0.092, 0.112, 0.12, Vector3(0.0, 0.02, -0.01), body_smoke_mat, Vector3(6.0, 0.0, 0.0), 12)

	# Sculpted Tengu Face Skull (tapered jaw, prominent cheekbones, fierce brow)
	var face_pts := PackedVector3Array([
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, 0.11, 0.025),
		Vector3(0.0, 0.19, 0.020),
		Vector3(0.0, 0.27, 0.0),
	])
	var face_rads := PackedFloat32Array([0.088, 0.116, 0.128, 0.115])
	MB.add_mesh(head_piv, MB.build_lofted_tube(face_pts, face_rads, 14, true, true, Vector2(0.95, 1.04)), armor_deep_mat)

	# Iconic LONG SHARP TENGU DEMON NOSE (prominent in front AND 3/4 view!)
	var nose_pts := PackedVector3Array([
		Vector3(0.0, 0.205, 0.115),
		Vector3(0.0, 0.188, 0.205),
		Vector3(0.0, 0.158, 0.282),
		Vector3(0.0, 0.128, 0.330),
	])
	var nose_rads := PackedFloat32Array([0.036, 0.028, 0.019, 0.008])
	MB.add_mesh(head_piv, MB.build_lofted_tube(nose_pts, nose_rads, 10, true, true, Vector2(0.84, 1.12)), armor_plate_mat)

	# Angry Scowling Brow Ridges + Piercing Blazing #FFE999 Eyes + Cheek Armor
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var brow_pts := PackedVector3Array([
			Vector3(side * 0.010, 0.205, 0.140),
			Vector3(side * 0.068, 0.228, 0.132),
			Vector3(side * 0.122, 0.252, 0.085),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(brow_pts, PackedFloat32Array([0.020, 0.024, 0.016]), 7, true, true), armor_plate_mat)

		# Piercing slanted eye flame
		var eye_pts := PackedVector3Array([
			Vector3(side * 0.028, 0.184, 0.134),
			Vector3(side * 0.068, 0.198, 0.128),
			Vector3(side * 0.105, 0.214, 0.104),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(eye_pts, PackedFloat32Array([0.009, 0.016, 0.005]), 6, true, true), eye_glow)

		# Cheekbone armor ridges framing the snarling face
		var cheek_pts := PackedVector3Array([
			Vector3(side * 0.052, 0.135, 0.130),
			Vector3(side * 0.105, 0.152, 0.102),
			Vector3(side * 0.126, 0.188, 0.032),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(cheek_pts, PackedFloat32Array([0.018, 0.024, 0.018]), 6, true, true), armor_plate_mat)

	# Fierce Snarling Mouth Cavity + Upper & Lower Tengu Fangs + Menpo Chin Guard
	MB.add_sphere(head_piv, 0.048, Vector3(0.0, 0.104, 0.112), pilot_mat, Vector3(1.45, 0.56, 0.55))
	for fs in [-1.0, 1.0]:
		var s: float = float(fs)
		var u_fang: ArrayMesh = MB.build_curved_horn(0.038, 0.009, 0.002, s * 0.004, 0.008, 4, 6)
		MB.add_mesh(head_piv, u_fang, fang_mat, Vector3(s * 0.044, 0.118, 0.132), Vector3(168.0, 0.0, s * 10.0))
		var l_fang: ArrayMesh = MB.build_curved_horn(0.042, 0.010, 0.002, s * 0.004, 0.008, 4, 6)
		MB.add_mesh(head_piv, l_fang, fang_mat, Vector3(s * 0.036, 0.086, 0.134), Vector3(12.0, 0.0, -s * 10.0))
	var chin_plate: ArrayMesh = MB.build_curved_plate(0.095, 0.115, 115.0, 0.068, 0.020, 7, 2, 0.012)
	MB.add_mesh(head_piv, chin_plate, armor_plate_mat, Vector3(0.0, 0.068, 0.026), Vector3(16.0, 0.0, 0.0))

	# Samurai Kabuto Helmet Dome + Visor Peak + Wide Layered Shikoro Neck-Guards
	var dome_mesh: ArrayMesh = _build_kabuto_dome(0.155, 0.165)
	MB.add_mesh(head_piv, dome_mesh, armor_plate_mat, Vector3(0.0, 0.255, -0.01))
	var mabizashi_visor: ArrayMesh = MB.build_curved_plate(0.145, 0.145, 130.0, 0.048, 0.022, 8, 2, 0.038)
	MB.add_mesh(head_piv, mabizashi_visor, armor_plate_mat, Vector3(0.0, 0.238, 0.015), Vector3(-22.0, 0.0, 0.0))
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		# Layered flaring Kabuto Shikoro side-flaps
		for si in 3:
			var flap: ArrayMesh = MB.build_curved_plate(0.145 + float(si) * 0.026, 0.145 + float(si) * 0.026, 84.0, 0.064, 0.018, 6, 2, 0.026)
			MB.add_mesh(
				head_piv, flap, armor_plate_mat if si != 1 else armor_deep_mat,
				Vector3(0.0, 0.205 - float(si) * 0.048, -0.02),
				Vector3(-8.0, side * 112.0, 0.0)
			)

	# Sweeping Crescent Kabuto Maedate Horns framing Forehead Diamond Sanctum!
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var horn_pts := PackedVector3Array([
			Vector3(side * 0.045, 0.265, 0.135),
			Vector3(side * 0.165, 0.345, 0.120),
			Vector3(side * 0.245, 0.455, 0.085),
			Vector3(side * 0.185, 0.565, 0.055),
		])
		MB.add_mesh(
			head_piv,
			MB.build_lofted_tube(horn_pts, PackedFloat32Array([0.030, 0.042, 0.032, 0.008]), 8, true, true, Vector2(1.45, 0.52)),
			armor_plate_mat
		)

	# Forehead Diamond Crystal Sanctum (height = ~0.75 * face_height) + Itachi Silhouette Inside!
	var sanctum_pos := Vector3(0.0, 0.355, 0.155)
	# Crisp upright diamond frame facing +Z cleanly in front of helmet dome
	var sanctum_rim: ArrayMesh = MB.build_band_ring(0.095, 0.095, 0.024, 0.018, 4)
	MB.add_mesh(head_piv, sanctum_rim, armor_plate_mat, sanctum_pos, Vector3(90.0, 0.0, 0.0), Vector3(0.76, 1.0, 1.18))
	# Glowing incandescent crystal diamond backdrop inside frame
	var sanctum_back: ArrayMesh = MB.build_faceted_shard(0.18, 0.072, 4, 0.50)
	MB.add_mesh(head_piv, sanctum_back, eye_glow, sanctum_pos + Vector3(0.0, -0.090, -0.006), Vector3(0.0, 45.0, 0.0), Vector3(0.92, 1.0, 0.18))
	# Crisp dark ninja silhouette (#1B0905) standing inside forehead diamond!
	var pilot_root := Node3D.new()
	pilot_root.name = "ItachiPilotSilhouette"
	pilot_root.position = sanctum_pos + Vector3(0.0, -0.056, 0.014)
	head_piv.add_child(pilot_root)
	MB.add_cyl(pilot_root, 0.014, 0.026, 0.072, Vector3(0.0, 0.036, 0.0), pilot_mat, Vector3.ZERO, 8)
	MB.add_sphere(pilot_root, 0.016, Vector3(0.0, 0.082, 0.0), pilot_mat)

	# ==========================================================================
	# 5. COLOSSAL ARCHED TENGU CHAKRA WINGS (~2.0H span, drooping to calf height!)
	# ==========================================================================
	var wing_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var w_piv := Node3D.new()
		w_piv.name = "SusanooWingL" if side < 0.0 else "SusanooWingR"
		w_piv.position = Vector3(side * 0.18, 0.56, -0.18)
		var w_base := Vector3(deg_to_rad(4.0), side * deg_to_rad(-12.0), 0.0)
		w_piv.rotation = w_base
		upper_piv.add_child(w_piv)

		# Smooth 9-point organic arched bat/tengu wing-arm spar rising above helmet horns (+0.15H) then sweeping gracefully!
		var spar_pts := PackedVector3Array()
		var spar_rads := PackedFloat32Array()
		for sp_i in 9:
			var ts: float = float(sp_i) / 8.0
			var sx: float = side * lerpf(0.0, 1.56, pow(ts, 0.92))
			var sy: float = sin(ts * PI * 0.84) * 0.72 + ts * 0.08
			var sz: float = -0.14 * sin(ts * PI * 0.65)
			spar_pts.append(Vector3(sx, sy, sz))
			spar_rads.append(lerpf(0.054, 0.012, pow(ts, 0.85)))
		MB.add_mesh(w_piv, MB.build_lofted_tube(spar_pts, spar_rads, 10, true, true), armor_plate_mat)
		# Sharp upward wing-crest claw at arch apex
		var apex_claw: ArrayMesh = MB.build_curved_horn(0.24, 0.036, 0.005, side * 0.04, -0.02, 5, 7)
		MB.add_mesh(w_piv, apex_claw, armor_plate_mat, Vector3(side * 0.66, 0.71, -0.11), Vector3(-6.0, 0.0, -side * 10.0))

		# 8 Broad Overlapping Swept-Down Chakra Feather Blades anchored seamlessly into the wing spar!
		var feather_ts: Array[float] = [0.94, 0.82, 0.70, 0.58, 0.46, 0.35, 0.24, 0.14]
		var feather_lens: Array[float] = [0.94, 1.24, 1.50, 1.72, 1.84, 1.58, 1.30, 1.02]
		var feather_wids: Array[float] = [0.34, 0.38, 0.40, 0.41, 0.41, 0.38, 0.35, 0.32]
		var feather_rzs: Array[float] = [-30.0, -22.0, -15.0, -9.0, -4.0, -1.0, 3.0, 7.0]
		for fi in feather_ts.size():
			var ts: float = feather_ts[fi]
			var sx: float = side * lerpf(0.0, 1.56, pow(ts, 0.92))
			var sy: float = sin(ts * PI * 0.84) * 0.72 + ts * 0.08 + 0.02
			var sz: float = -0.14 * sin(ts * PI * 0.65)
			var f_pos := Vector3(sx, sy, sz)
			var f_len: float = feather_lens[fi]
			var f_wid: float = feather_wids[fi]
			var f_rz: float = side * feather_rzs[fi]
			var f_arch: float = side * lerpf(0.09, 0.02, float(fi) / 7.0)
			var f_mesh: ArrayMesh = MB.build_hanging_feather(f_len, f_wid, 0.012, f_arch, 0.03, 10)
			MB.add_mesh(w_piv, f_mesh, wing_feather_mat, f_pos, Vector3(4.0, -side * 6.0, f_rz))

			# Upper overlapping covert feather layer tucked seamlessly across the spar!
			var cov_mesh: ArrayMesh = MB.build_hanging_feather(f_len * 0.52, f_wid * 1.38, 0.014, f_arch * 0.6, 0.04, 8)
			MB.add_mesh(w_piv, cov_mesh, wing_covert_mat, f_pos + Vector3(0.0, 0.035, 0.022), Vector3(6.0, -side * 8.0, f_rz - side * 4.0))

		wing_pivs.append({"node": w_piv, "base": w_base, "side": side})

	# ==========================================================================
	# 6. BROAD SHOULDERS, 4-TIER O-SODE, DARK ARMS, TOTSUKA SWORD & YATA DOME
	# ==========================================================================
	var upper_arm_pts := PackedVector3Array([
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, -0.17, 0.015),
		Vector3(0.0, -0.34, 0.03),
	])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, PackedFloat32Array([0.132, 0.112, 0.088]), 12, true, true)

	var forearm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.01, 0.16),
		Vector3(0.0, 0.0, 0.34),
	])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, PackedFloat32Array([0.086, 0.105, 0.078]), 12, true, true)
	var kote_plate: ArrayMesh = MB.build_curved_plate(0.084, 0.092, 165.0, 0.28, 0.020, 7, 4, 0.01)
	var sode_curved: ArrayMesh = MB.build_curved_plate(0.185, 0.185, 118.0, 0.11, 0.024, 7, 3, 0.025)

	var pauldrons: Array = []

	# --- RIGHT ARM (+X): Natural hero A-stance holding Sake Gourd + Diagonal Flame Totsuka Sword ---
	var r_arm_piv := Node3D.new()
	r_arm_piv.name = "SusanooRightArm"
	r_arm_piv.position = Vector3(0.36, 0.56, 0.01)
	var r_arm_base := Vector3(deg_to_rad(-8.0), deg_to_rad(10.0), deg_to_rad(26.0))
	r_arm_piv.rotation = r_arm_base
	upper_piv.add_child(r_arm_piv)
	MB.add_mesh(r_arm_piv, upper_arm_mesh, body_smoke_mat)

	# 4-Tier Layered Curved O-Sode Shoulder Armor
	var r_sode := Node3D.new()
	r_sode.position = Vector3(0.055, 0.085, 0.015)
	var r_sode_base := Vector3(0.0, 0.0, deg_to_rad(-18.0))
	r_sode.rotation = r_sode_base
	r_arm_piv.add_child(r_sode)
	for li in 4:
		var lf: float = float(li)
		MB.add_mesh(
			r_sode, sode_curved, armor_lame_mat if li % 2 == 0 else armor_plate_mat,
			Vector3(0.015 + lf * 0.020, 0.03 - lf * 0.072, 0.0),
			Vector3(0.0, 82.0, -(12.0 + lf * 5.0))
		)
	pauldrons.append({"node": r_sode, "base": r_sode_base, "side": 1.0})

	var r_elbow_piv := Node3D.new()
	r_elbow_piv.name = "SusanooRightElbow"
	r_elbow_piv.position = Vector3(0.0, -0.34, 0.03)
	var r_elbow_base := Vector3(deg_to_rad(28.0), deg_to_rad(14.0), deg_to_rad(-6.0))
	r_elbow_piv.rotation = r_elbow_base
	r_arm_piv.add_child(r_elbow_piv)
	MB.add_mesh(r_elbow_piv, forearm_mesh, body_smoke_mat)
	MB.add_mesh(r_elbow_piv, kote_plate, armor_plate_mat, Vector3(0.0, 0.01, 0.16), Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(r_elbow_piv, 0.088, Vector3(0.0, 0.0, 0.36), armor_plate_mat, Vector3(1.04, 0.96, 1.15))

	# Sake-Gourd (Hisagu) + Blazing Wavy Flame TOTSUKA GREATSWORD (~1.15H = ~1.85m blade, diagonal flare!)
	var totsuka_root := Node3D.new()
	totsuka_root.name = "TotsukaBlade"
	totsuka_root.position = Vector3(0.04, 0.02, 0.38)
	totsuka_root.rotation_degrees = Vector3(-76.0, 22.0, -14.0)
	r_elbow_piv.add_child(totsuka_root)

	# Double-bulb Sake Gourd in hand (pinched waist at z=0 inside fist!)
	var gourd_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.34),
		Vector3(0.0, 0.0, -0.22),
		Vector3(0.0, 0.0, -0.10),
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.11),
		Vector3(0.0, 0.0, 0.22),
	])
	var gourd_rads := PackedFloat32Array([0.024, 0.115, 0.068, 0.040, 0.088, 0.048])
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(gourd_pts, gourd_rads, 14, true, true), armor_plate_mat)
	MB.add_torus(totsuka_root, 0.042, 0.058, Vector3(0.0, 0.0, 0.0), armor_deep_mat, Vector3(90.0, 0.0, 0.0))

	# Blazing Flame Sword emerging out of gourd mouth (curved wavy flame edge!)
	var totsuka_core: ArrayMesh = MB.build_blade_mesh(1.48, 0.055, 0.018, 0.18, 12, true)
	MB.add_mesh(totsuka_root, totsuka_core, eye_glow, Vector3(0.0, 0.0, 0.22))
	var totsuka_flame_sheet: ArrayMesh = MB.build_flame_blade_sheet(1.68, 0.42, 0.20, 16)
	MB.add_mesh(totsuka_root, totsuka_flame_sheet, totsuka_flame_mat, Vector3(0.0, 0.0, 0.20))

	# --- LEFT ARM (-X): Natural hero A-stance holding Translucent Yata Mirror Dome Shield ---
	var l_arm_piv := Node3D.new()
	l_arm_piv.name = "SusanooLeftArm"
	l_arm_piv.position = Vector3(-0.36, 0.56, 0.01)
	var l_arm_base := Vector3(deg_to_rad(-10.0), deg_to_rad(-14.0), deg_to_rad(-24.0))
	l_arm_piv.rotation = l_arm_base
	upper_piv.add_child(l_arm_piv)
	MB.add_mesh(l_arm_piv, upper_arm_mesh, body_smoke_mat)

	var l_sode := Node3D.new()
	l_sode.position = Vector3(-0.055, 0.085, 0.015)
	var l_sode_base := Vector3(0.0, 0.0, deg_to_rad(18.0))
	l_sode.rotation = l_sode_base
	l_arm_piv.add_child(l_sode)
	for li in 4:
		var lf: float = float(li)
		MB.add_mesh(
			l_sode, sode_curved, armor_lame_mat if li % 2 == 0 else armor_plate_mat,
			Vector3(-(0.015 + lf * 0.020), 0.03 - lf * 0.072, 0.0),
			Vector3(0.0, -82.0, 12.0 + lf * 5.0)
		)
	pauldrons.append({"node": l_sode, "base": l_sode_base, "side": -1.0})

	var l_elbow_piv := Node3D.new()
	l_elbow_piv.name = "SusanooLeftElbow"
	l_elbow_piv.position = Vector3(0.0, -0.34, 0.03)
	var l_elbow_base := Vector3(deg_to_rad(12.0), deg_to_rad(-10.0), deg_to_rad(6.0))
	l_elbow_piv.rotation = l_elbow_base
	l_arm_piv.add_child(l_elbow_piv)
	MB.add_mesh(l_elbow_piv, forearm_mesh, body_smoke_mat)
	MB.add_mesh(l_elbow_piv, kote_plate, armor_plate_mat, Vector3(0.0, 0.01, 0.16), Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(l_elbow_piv, 0.088, Vector3(0.0, 0.0, 0.36), armor_plate_mat, Vector3(1.04, 0.96, 1.15))

	# Yata Mirror Translucent Hemispherical Dome Shield (~0.42H diameter = ~0.41m radius!)
	var yata_root := Node3D.new()
	yata_root.name = "YataMirrorShield"
	yata_root.position = Vector3(-0.16, 0.02, 0.22)
	yata_root.rotation_degrees = Vector3(4.0, -52.0, 0.0)
	l_elbow_piv.add_child(yata_root)

	var yata_dome: ArrayMesh = MB.build_hemisphere_dome(0.41, 0.24, 24, 10)
	MB.add_mesh(yata_root, yata_dome, yata_dome_mat)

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
	var upper_rot := Vector3(breath * 0.018, 0.0, 0.0)
	var r_target: Vector3 = r_base + Vector3(breath * 0.04, 0.0, -breath * 0.03)
	var r_etarget: Vector3 = r_ebase + Vector3(breath * 0.03, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.03, 0.0, breath * 0.03)
	var l_etarget: Vector3 = l_ebase + Vector3(-breath * 0.02, 0.0, 0.0)
	var wing_flare: float = breath * 0.06
	var wing_sweep: float = 0.0

	if is_moving:
		var stride: float = sin(t * 9.5)
		root_rot.x = 0.08
		upper_rot = Vector3(0.06, -stride * 0.12, 0.0)
		r_target = r_base + Vector3(-stride * 0.24, 0.0, 0.0)
		l_target = l_base + Vector3(stride * 0.18, 0.0, 0.0)
		wing_sweep = 0.14
	elif is_dashing:
		root_rot.x = 0.20
		upper_rot = Vector3(0.12, 0.14, 0.0)
		r_target = r_base + Vector3(deg_to_rad(28.0), deg_to_rad(24.0), deg_to_rad(12.0))
		l_target = l_base + Vector3(deg_to_rad(-28.0), deg_to_rad(-22.0), deg_to_rad(-10.0))
		wing_sweep = 0.42
	elif is_guarding:
		upper_rot = Vector3(-0.04, 0.36, 0.0)
		l_target = Vector3(deg_to_rad(-48.0), deg_to_rad(42.0), deg_to_rad(-6.0))
		l_etarget = Vector3(deg_to_rad(-12.0), deg_to_rad(38.0), 0.0)
		r_target = Vector3(deg_to_rad(-36.0), deg_to_rad(24.0), deg_to_rad(18.0))
		wing_flare = -0.20
	elif is_attacking:
		var is_heavy: bool = attack_id.begins_with("x") or attack_id.begins_with("z_") or attack_id.begins_with("a_b_")
		if attack_phase == "windup" or attack_phase == "startup":
			upper_rot = Vector3(-0.16, 0.46, 0.0)
			r_target = Vector3(deg_to_rad(-96.0), deg_to_rad(36.0), deg_to_rad(24.0))
			r_etarget = Vector3(deg_to_rad(-32.0), deg_to_rad(-14.0), 0.0)
			l_target = Vector3(deg_to_rad(-28.0), deg_to_rad(-24.0), deg_to_rad(-20.0))
			wing_flare = 0.28
		elif attack_phase == "active":
			var slash_yaw: float = -48.0 if is_heavy else -32.0
			upper_rot = Vector3(0.20, -0.52 if is_heavy else -0.40, 0.0)
			r_target = Vector3(deg_to_rad(-44.0), deg_to_rad(slash_yaw), deg_to_rad(-12.0))
			r_etarget = Vector3(deg_to_rad(10.0), deg_to_rad(-22.0), 0.0)
			l_target = Vector3(deg_to_rad(-44.0), deg_to_rad(18.0), deg_to_rad(-12.0))
			wing_flare = 0.34
			blend = clampf(dt * 24.0, 0.0, 1.0)
		else:
			upper_rot = Vector3(0.06, -0.20, 0.0)
			r_target = Vector3(deg_to_rad(-26.0), deg_to_rad(-14.0), deg_to_rad(8.0))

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
			lt.x = -0.06 + ph * 0.36
			kt.x = maxf(0.06, 0.28 - ph * 0.30)
		elif is_dashing:
			lt.x = 0.24 * side
			kt.x = 0.40
		elif is_attacking:
			lt.x = -0.18 if side < 0.0 else 0.20
			kt.x = 0.28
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
			p_node.rotation = p_node.rotation.lerp(Vector3(pbase.x, pbase.y, pbase.z - pside * (0.14 if is_attacking else breath * 0.04)), blend)


static func _build_kabuto_dome(radius: float = 0.155, height: float = 0.165) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 14
	var rings: int = 6
	var grid: Array = []
	for ir in rings + 1:
		var t: float = float(ir) / float(rings)
		var phi: float = t * PI * 0.52
		var r: float = radius * cos(phi)
		var y: float = height * sin(phi) - 0.025
		var row := PackedVector3Array()
		for iseg in segs + 1:
			var a: float = (float(iseg) / float(segs)) * TAU
			var ridge: float = 1.0 + 0.04 * cos(a * 8.0)
			row.append(Vector3(sin(a) * r * ridge * 1.02, y, cos(a) * r * ridge * 1.08))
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
