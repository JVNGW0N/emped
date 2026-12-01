extends RefCounted

# Naruto-series Awakening Transformations for EMPED (Godot 4.7 WebGL2 / gl_compatibility)
# 1. kurama_9tails : Naruto Kurama Chakra Mode (KCM2) — 9 sculpted 3-joint lofted fox tails,
#                    golden chakra cloak mantle + Six Paths collar, twin fox-ear flares, 6 Truth-Seeking Orbs
# 2. susanoo       : Itachi Mangekyo Armored Susanoo — arched 3D lofted ribcage + vertebral spine,
#                    layered samurai shoulder pauldrons, tengu spirit crown, colossal arms gripping
#                    Totsuka Spirit Blade (+X) & curved hexagonal Yata Mirror shield (-X)
# 3. curse_mark    : Sasuke Curse Mark Stage 2 — giant articulated clawed demon-hand wings
#                    (5 curved finger-blades + webbed membranes), crackling cyan/purple Chidori arcs,
#                    starry nose cross emblem & wild dark hair plumes
# 4. rinnegan_six  : Pain Six Paths Rinnegan — double concentric sacred violet Rinnegan halos,
#                    6 orbiting glossy obsidian Truth-Seeking Orbs, 6 floating black chakra receiver spears

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")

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
	form_id: String,
	accent_col: Color,
	accessory_id: int
) -> Dictionary:
	if form_id == "kurama_9tails":
		return _build_kurama_9tails(root)
	if form_id == "susanoo":
		return _build_susanoo(root, accent_col)
	if form_id == "curse_mark" or accessory_id == int(CSD.AccessoryId.LIGHTNING_CLAW):
		return _build_curse_mark(root)
	if form_id == "rinnegan_six" or accessory_id == int(CSD.AccessoryId.NARUTO_PAIN):
		return _build_rinnegan_six(root, accent_col)
	if accessory_id == int(CSD.AccessoryId.NARUTO_ITACHI):
		return _build_susanoo(root, accent_col)
	return _build_kurama_9tails(root)


# ==============================================================================
# 1. KURAMA NINE-TAILED CHAKRA BEAST (ref_kurama.png & VISUAL_SPEC 2-4)
#    Four-legged muscular golden chakra fox + bold black/crimson seal markings
#    + 9 S-curved flame tails fan + 6 matte obsidian Truth-Seeking Orbs (±18/48/78°)
# ==============================================================================
static func _build_kurama_9tails(root: Node3D) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "kurama_9tails"}

	var col_core := Color.html("#471E05")
	var col_amber := Color.html("#B85A0B")
	var col_gold := Color.html("#F5AD1B")
	var col_rim := Color.html("#FFF5B8")
	var col_seal := Color.html("#140907")
	var col_seal_edge := Color.html("#6E180B")
	var col_tso := Color.html("#0B0C10")
	var col_tso_rim := Color.html("#C8D0DC")

	var body_chakra: ShaderMaterial = MB.make_kurama_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.88),
		Color(col_gold.r, col_gold.g, col_gold.b, 0.94),
		col_rim,
		2.2,
		2.7,
		0.52,
		0.45,
		0.0,
		0.0
	)
	var limb_chakra: ShaderMaterial = MB.make_kurama_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.88),
		Color(col_amber.r * 1.15, col_amber.g * 1.15, col_amber.b * 1.15, 0.92),
		col_rim,
		2.1,
		2.6,
		0.56,
		0.38,
		0.0,
		0.0
	)
	var seal_mat: ShaderMaterial = MB.make_cel_mat(
		col_seal,
		Color(0.03, 0.01, 0.01),
		col_seal_edge,
		0.75,
		0.006,
		col_seal_edge,
		0.02
	)
	var eye_glow: StandardMaterial3D = MB.make_glow_mat(col_rim, 3.6, 1.0)
	var flame_fin_mat: ShaderMaterial = MB.make_flame_blade_mat(
		Color(col_gold.r, col_gold.g, col_gold.b, 0.86),
		col_rim,
		2.6,
		0.035,
		7.5,
		0.0,
		col_core,
		0.20,
		0.48,
		0.84,
		Vector2(0.06, -1.4)
	)
	var tso_mat: ShaderMaterial = MB.make_cel_mat(
		col_tso,
		Color(0.02, 0.02, 0.03),
		col_tso_rim,
		1.35,
		0.010,
		col_tso_rim,
		0.04
	)
	tso_mat.set_shader_parameter("rim_power", 4.6)

	var fox_root := Node3D.new()
	fox_root.name = "KuramaFoxBeastRoot"
	root.add_child(fox_root)

	# --- A) Sleek Crouching Predator Wolf/Fox Torso (length ~ 1.35x shoulder height) ---
	var torso_piv := Node3D.new()
	torso_piv.name = "KuramaTorso"
	torso_piv.position = Vector3(0.0, -0.22, 0.04)
	fox_root.add_child(torso_piv)

	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.02, -0.52),
		Vector3(0.0, 0.02, -0.26),
		Vector3(0.0, 0.00, 0.02),
		Vector3(0.0, 0.06, 0.28),
		Vector3(0.0, 0.14, 0.46),
	])
	var torso_rads := PackedFloat32Array([0.165, 0.215, 0.175, 0.265, 0.195])
	MB.add_mesh(torso_piv, MB.build_lofted_tube(torso_pts, torso_rads, 14, true, true, Vector2(0.95, 1.05)), body_chakra)

	# Bold Black/Crimson Seal Stripes on Chest & Spine (exact ref_kurama.png anchor!)
	var chest_v_pts := PackedVector3Array([
		Vector3(0.0, -0.04, 0.50),
		Vector3(0.0, 0.14, 0.48),
		Vector3(0.0, 0.24, 0.42),
	])
	MB.add_mesh(torso_piv, MB.build_lofted_tube(chest_v_pts, PackedFloat32Array([0.042, 0.058, 0.040]), 8, true, true, Vector2(1.4, 0.5)), seal_mat)
	for bi in 3:
		var bz: float = -0.08 - float(bi) * 0.14
		var back_band := MB.build_curved_plate(0.18, 0.18, 120.0, 0.055, 0.015, 8, 2, 0.0)
		MB.add_mesh(torso_piv, back_band, seal_mat, Vector3(0.0, 0.15, bz), Vector3(-90.0, 0.0, 0.0))

	# --- B) Sculpted Fox Neck, Fierce Snarling Fox Head & Long Pointed Ears ---
	var head_piv := Node3D.new()
	head_piv.name = "KuramaHead"
	head_piv.position = Vector3(0.0, 0.22, 0.46)
	torso_piv.add_child(head_piv)

	# Forward-angled muscular neck -> fox skull -> elongated fox snout!
	var head_pts := PackedVector3Array([
		Vector3(0.0, -0.04, -0.04),
		Vector3(0.0, 0.10, 0.12),
		Vector3(0.0, 0.14, 0.26),
		Vector3(0.0, 0.09, 0.42),
		Vector3(0.0, 0.06, 0.54),
	])
	var head_rads := PackedFloat32Array([0.165, 0.175, 0.135, 0.072, 0.036])
	MB.add_mesh(head_piv, MB.build_lofted_tube(head_pts, head_rads, 14, true, true, Vector2(1.06, 0.92)), body_chakra)

	# Snarling lower jaw + black fox nose tip
	var jaw_pts := PackedVector3Array([Vector3(0.0, 0.06, 0.24), Vector3(0.0, 0.03, 0.40), Vector3(0.0, 0.03, 0.51)])
	MB.add_mesh(head_piv, MB.build_lofted_tube(jaw_pts, PackedFloat32Array([0.085, 0.056, 0.028]), 10, true, true, Vector2(1.12, 0.56)), limb_chakra)
	MB.add_sphere(head_piv, 0.026, Vector3(0.0, 0.070, 0.555), seal_mat)

	# Fierce eyes, 3 cheek whisker-stripes, and tall swept-back Fox Ears (1.15x head length!)
	var fox_ears: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		# Cheek fur ruff spikes
		for ci in 2:
			var ruff := MB.build_curved_horn(0.18 - float(ci) * 0.03, 0.036, 0.005, side * 0.06, -0.04, 5, 7)
			MB.add_mesh(head_piv, ruff, body_chakra, Vector3(side * 0.14, 0.08 - float(ci) * 0.04, 0.20), Vector3(-24.0, 0.0, -side * (62.0 + float(ci) * 18.0)))

		# Slanted blazing platinum-gold predator eyes
		var eye_pts := PackedVector3Array([
			Vector3(side * 0.045, 0.155, 0.34),
			Vector3(side * 0.082, 0.172, 0.32),
			Vector3(side * 0.115, 0.192, 0.27),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(eye_pts, PackedFloat32Array([0.009, 0.019, 0.006]), 6, true, true), eye_glow)

		# 3 bold black cheek whisker-stripes (exact ref_kurama.png look!)
		for wi in 3:
			var wy: float = 0.140 - float(wi) * 0.024
			var w_pts := PackedVector3Array([
				Vector3(side * 0.085, wy, 0.33 - float(wi) * 0.015),
				Vector3(side * 0.148, wy + 0.012, 0.26 - float(wi) * 0.015),
				Vector3(side * 0.165, wy + 0.022, 0.18 - float(wi) * 0.015),
			])
			MB.add_mesh(head_piv, MB.build_lofted_tube(w_pts, PackedFloat32Array([0.008, 0.012, 0.005]), 6, true, true), seal_mat)

		# Tall Pointed Fox Ear (length ~ 0.44m) + dark inner cavity!
		var ear_piv := Node3D.new()
		ear_piv.name = "KuramaEarL" if side < 0.0 else "KuramaEarR"
		ear_piv.position = Vector3(side * 0.11, 0.22, 0.16)
		var base_ear_rot := Vector3(deg_to_rad(-28.0), deg_to_rad(side * 14.0), deg_to_rad(-side * 18.0))
		ear_piv.rotation = base_ear_rot
		head_piv.add_child(ear_piv)
		MB.add_mesh(ear_piv, MB.build_curved_horn(0.46, 0.072, 0.008, side * 0.02, -0.06, 8, 9), body_chakra)
		MB.add_mesh(ear_piv, MB.build_curved_horn(0.34, 0.036, 0.005, side * 0.01, -0.02, 6, 7), seal_mat, Vector3(0.0, 0.02, 0.036))
		fox_ears.append({"node": ear_piv, "base_rot": base_ear_rot, "side": side})

	# --- C) 4 Muscular Fox Legs & 4-Toed Clawed Paws (grounded at y = -0.90!) ---
	# torso_piv is at y=-0.22, so legs descend -0.68 down to -0.90!
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		# Integrated sculpted shoulder-blade -> upper arm -> curved elbow -> foreleg (no protruding ball-joint!)
		var f_leg_pts := PackedVector3Array([
			Vector3(side * 0.19, 0.10, 0.28),
			Vector3(side * 0.25, -0.06, 0.33),
			Vector3(side * 0.27, -0.26, 0.38),
			Vector3(side * 0.26, -0.45, 0.45),
			Vector3(side * 0.24, -0.63, 0.54),
		])
		MB.add_mesh(torso_piv, MB.build_lofted_tube(f_leg_pts, PackedFloat32Array([0.135, 0.118, 0.095, 0.072, 0.060]), 12, true, true, Vector2(0.92, 1.08)), limb_chakra)
		# Bold circular shoulder seal ring hugged right onto upper shoulder!
		MB.add_torus(torso_piv, 0.064, 0.088, Vector3(side * 0.28, 0.05, 0.31), seal_mat, Vector3(0.0, 0.0, 90.0))
		# Forearm fluff & 2 dark forearm stripes
		var elbow_fluff := MB.build_curved_horn(0.18, 0.036, 0.005, side * 0.03, -0.08, 6, 7)
		MB.add_mesh(torso_piv, elbow_fluff, limb_chakra, Vector3(side * 0.26, -0.26, 0.34), Vector3(-68.0, 0.0, -side * 16.0))
		for fi in 2:
			var fy: float = -0.40 - float(fi) * 0.09
			MB.add_torus(torso_piv, 0.054, 0.070, Vector3(side * 0.255, fy, 0.47 + float(fi) * 0.04), seal_mat, Vector3(28.0, 0.0, side * 16.0))
		# 4-toed front paw resting on ground y = -0.90 (-0.22 + -0.68)
		MB.add_sphere(torso_piv, 0.072, Vector3(side * 0.24, -0.64, 0.58), body_chakra, Vector3(1.18, 0.48, 1.45))
		for ci in 4:
			var cx: float = (float(ci) - 1.5) * 0.030
			MB.add_mesh(torso_piv, MB.build_curved_horn(0.055, 0.011, 0.002, 0.0, 0.012, 4, 5), seal_mat, Vector3(side * 0.24 + cx, -0.66, 0.66), Vector3(84.0, 0.0, 0.0))

		# Anatomical digitigrade fox hind leg (muscular thigh -> backward-bent hock -> slender ankle -> paw!)
		var h_leg_pts := PackedVector3Array([
			Vector3(side * 0.16, 0.04, -0.32),
			Vector3(side * 0.25, -0.14, -0.42),
			Vector3(side * 0.28, -0.34, -0.58),
			Vector3(side * 0.27, -0.48, -0.44),
			Vector3(side * 0.26, -0.63, -0.32),
		])
		MB.add_mesh(torso_piv, MB.build_lofted_tube(h_leg_pts, PackedFloat32Array([0.148, 0.118, 0.078, 0.062, 0.056]), 12, true, true, Vector2(0.90, 1.12)), limb_chakra)
		MB.add_sphere(torso_piv, 0.068, Vector3(side * 0.26, -0.64, -0.26), body_chakra, Vector3(1.12, 0.46, 1.38))
		for ci in 4:
			var cx: float = (float(ci) - 1.5) * 0.026
			MB.add_mesh(torso_piv, MB.build_curved_horn(0.048, 0.010, 0.002, 0.0, 0.010, 4, 5), seal_mat, Vector3(side * 0.26 + cx, -0.66, -0.19), Vector3(84.0, 0.0, 0.0))

	# --- D) 9 Lush S-Curved Tapered Flame Tails (3.6x shoulder width fan!) ---
	# Staggered depth layers: center tail highest & slightly behind, outer pairs fanning dramatically!
	var tail_roots: Array = []
	for ti in 9:
		var t_norm: float = (float(ti) / 8.0) * 2.0 - 1.0 # -1.0 .. +1.0
		var center_w: float = 1.0 - absf(t_norm)
		var is_outer: bool = (absf(t_norm) > 0.45)

		var t_mat: ShaderMaterial = MB.make_kurama_mat(
			Color(col_core.r, col_core.g, col_core.b, 0.88),
			Color(col_gold.r, col_gold.g, col_gold.b, 0.94),
			col_rim,
			2.1,
			2.8,
			0.45,
			0.42,
			0.055,
			float(ti) * 0.78
		)

		var j0 := Node3D.new()
		j0.name = "KuramaTail_%d" % ti
		j0.position = Vector3(t_norm * 0.14, -0.18 + center_w * 0.08, -0.46)
		# Fan out wide across X/Y so front & 3/4 view display the iconic 9-tail peacock flame fan!
		var r0 := Vector3(
			deg_to_rad(-18.0 + center_w * 42.0),
			deg_to_rad(-t_norm * 66.0),
			deg_to_rad(-t_norm * 24.0)
		)
		j0.rotation = r0
		fox_root.add_child(j0)

		# Smooth 10-point S-curved tapered flame fox tail (narrow root -> lush belly -> hooked flame tip!)
		var tail_len: float = lerpf(1.22, 1.72, center_w)
		var t_pts := PackedVector3Array()
		var t_rads := PackedFloat32Array()
		for k in 10:
			var u: float = float(k) / 9.0
			var sx: float = sin(u * PI * 1.45) * 0.14 * (-signf(t_norm) if absf(t_norm) > 0.05 else 1.0)
			var sy: float = pow(u, 1.15) * tail_len * 0.78 + sin(u * PI) * 0.12
			var sz: float = -sin(u * PI * 0.85) * (0.48 if is_outer else 0.34) - u * 0.25
			t_pts.append(Vector3(sx, sy, sz))
			var bell: float = sin(clampf(u, 0.08, 0.96) * PI * 0.86 + 0.14)
			t_rads.append(maxf(0.008, (0.048 + 0.145 * bell) * (1.0 - pow(u, 2.2) * 0.92)))
		MB.add_mesh(j0, MB.build_lofted_tube(t_pts, t_rads, 10, true, true, Vector2(1.06, 0.96)), t_mat)

		# Flame-tongue fin blade along outer tail spine for crisp fiery silhouette hooks!
		var fin_sheet: ArrayMesh = MB.build_flame_blade_sheet(tail_len * 0.62, 0.26, 0.16, 10)
		MB.add_mesh(j0, fin_sheet, flame_fin_mat, t_pts[4], Vector3(-62.0, 0.0, 0.0))

		chains.append({
			"nodes": [j0],
			"base_rots": [r0],
			"phase": float(ti) * 0.75,
			"amp": 0.085,
			"speed": 3.8,
		})
		tail_roots.append({"node": j0, "t_norm": t_norm, "base_rot": r0})

	# --- E) EXACTLY 6 Matte Obsidian Truth-Seeking Orbs (symmetric semicircle ±18°, ±48°, ±78°!) ---
	var tso_arc_pivot := Node3D.new()
	tso_arc_pivot.name = "KuramaTSOArc"
	tso_arc_pivot.position = Vector3(0.0, 0.16, -0.44)
	fox_root.add_child(tso_arc_pivot)

	var tso_angles_deg: Array[float] = [-78.0, -48.0, -18.0, 18.0, 48.0, 78.0]
	var tso_orbs: Array = []
	var arc_rad: float = 1.05
	for oi in 6:
		var ang: float = deg_to_rad(tso_angles_deg[oi])
		var base_pos := Vector3(sin(ang) * arc_rad, cos(ang) * arc_rad - 0.02, -0.06)
		var orb_piv := Node3D.new()
		orb_piv.name = "KuramaTSO_%d" % oi
		orb_piv.position = base_pos
		tso_arc_pivot.add_child(orb_piv)
		# Pure matte obsidian sphere with crisp thin silver Fresnel rim (#C8D0DC), NO gold torus!
		MB.add_sphere(orb_piv, 0.105, Vector3.ZERO, tso_mat)
		tso_orbs.append({"node": orb_piv, "base_pos": base_pos, "index": oi})

	anim_parts["fox_root"] = fox_root
	anim_parts["head"] = head_piv
	anim_parts["fox_ears"] = fox_ears
	anim_parts["tso_arc"] = tso_arc_pivot
	anim_parts["tso_orbs"] = tso_orbs
	anim_parts["tail_roots"] = tail_roots

	return {
		"hide_human_body": true,
		"rig_scale": 1.42,
		"hover_y": 0.0,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {},
		"custom_animate": animate,
	}


# ==============================================================================
# 2. ITACHI MANGEKYO ARMORED SUSANOO (Ribcage + Pauldrons + Totsuka + Yata Mirror)
# ==============================================================================
static func _build_susanoo(root: Node3D, accent_col: Color) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "susanoo"}

	var flame_core: Color = Color(1.0, 0.30, 0.04).lerp(accent_col, 0.25)
	var flame_rim: Color = Color(1.0, 0.88, 0.36)

	var rib_aura: ShaderMaterial = MB.make_aura_mat(flame_core, flame_rim, 0.72, 2.05, 2.8, 4.4)
	var armor_aura: ShaderMaterial = MB.make_aura_mat(Color(0.96, 0.22, 0.04), Color(1.0, 0.82, 0.26), 0.84, 2.25, 2.2, 3.8)
	var armor_toon: ShaderMaterial = MB.make_toon_mat(
		Color(1.0, 0.36, 0.08),
		Color(1.0, 0.92, 0.46),
		0.85,
		0.016,
		Color(0.28, 0.04, 0.02, 1.0)
	)
	var totsuka_aura: ShaderMaterial = MB.make_aura_mat(Color(1.0, 0.42, 0.05), Color(1.0, 0.98, 0.68), 0.90, 2.65, 4.6, 6.2)
	var totsuka_core_glow: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.96, 0.72), 3.0, 0.92)
	var yata_aura: ShaderMaterial = MB.make_aura_mat(Color(1.0, 0.36, 0.06), Color(1.0, 0.96, 0.64), 0.84, 2.45, 3.2, 5.2)
	var eye_glow: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.95, 0.58), 3.2, 1.0)

	var susanoo_shell := Node3D.new()
	susanoo_shell.name = "SusanooShell"
	root.add_child(susanoo_shell)

	# --- A) Articulated Spine + Vertebral Dorsal Spikes ---
	var spine_pts := PackedVector3Array([
		Vector3(0.0, -0.34, -0.52),
		Vector3(0.0, -0.06, -0.58),
		Vector3(0.0, 0.24, -0.60),
		Vector3(0.0, 0.56, -0.56),
		Vector3(0.0, 0.86, -0.44),
	])
	var spine_rads := PackedFloat32Array([0.075, 0.105, 0.115, 0.105, 0.078])
	var spine_mesh: ArrayMesh = MB.build_lofted_tube(spine_pts, spine_rads, 10, true, true, Vector2(1.15, 0.88))
	MB.add_mesh(susanoo_shell, spine_mesh, rib_aura)

	var vert_spike: ArrayMesh = MB.build_faceted_shard(0.24, 0.055, 6, 0.28)
	for vi in 6:
		var vy: float = -0.22 + float(vi) * 0.19
		var vz: float = -0.56 - sin(float(vi) / 5.0 * PI) * 0.06
		MB.add_mesh(susanoo_shell, vert_spike, armor_aura, Vector3(0.0, vy, vz), Vector3(-102.0, 0.0, 0.0))

	# --- B) 4 Pairs of Curved Arched 3D Skeletal Ribs (Spine -> Flanks -> Sternum) ---
	var rib_ys: Array[float] = [-0.14, 0.08, 0.30, 0.52]
	var rib_ws: Array[float] = [0.56, 0.72, 0.84, 0.76]
	var rib_front_zs: Array[float] = [0.32, 0.42, 0.46, 0.40]
	for ri in 4:
		var ry: float = rib_ys[ri]
		var rw: float = rib_ws[ri]
		var rfz: float = rib_front_zs[ri]
		for side_val in [-1.0, 1.0]:
			var side: float = float(side_val)
			var r_pts := PackedVector3Array([
				Vector3(side * 0.06, ry + 0.06, -0.56),
				Vector3(side * (rw * 0.56), ry + 0.08, -0.46),
				Vector3(side * (rw * 0.96), ry + 0.03, -0.18),
				Vector3(side * rw, ry - 0.03, 0.12),
				Vector3(side * (rw * 0.68), ry - 0.07, rfz * 0.82),
				Vector3(side * 0.20, ry - 0.09, rfz),
			])
			var r_rads := PackedFloat32Array([0.056, 0.064, 0.068, 0.062, 0.052, 0.036])
			var rib_mesh: ArrayMesh = MB.build_lofted_tube(r_pts, r_rads, 8, true, true, Vector2(0.72, 1.32))
			MB.add_mesh(susanoo_shell, rib_mesh, rib_aura)

	# Upper collarbone / clavicle armor arch connecting shoulders
	var clav_pts := PackedVector3Array([
		Vector3(-0.74, 0.62, -0.18),
		Vector3(-0.46, 0.70, -0.32),
		Vector3(0.0, 0.74, -0.38),
		Vector3(0.46, 0.70, -0.32),
		Vector3(0.74, 0.62, -0.18),
	])
	var clav_rads := PackedFloat32Array([0.068, 0.082, 0.092, 0.082, 0.068])
	MB.add_mesh(susanoo_shell, MB.build_lofted_tube(clav_pts, clav_rads, 10, true, true), armor_aura)

	# --- C) Dramatic Flaming Samurai Armor Shoulder Pauldrons (Layered Sode) ---
	var sode_plate: ArrayMesh = MB.build_wing_feather(0.56, 0.22, 0.036, 0.12)
	var pauldron_horn: ArrayMesh = MB.build_curved_horn(0.46, 0.072, 0.010, 0.14, -0.06, 8, 8)
	var pauldrons: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var p_piv := Node3D.new()
		p_piv.name = "SusanooPauldronL" if side < 0.0 else "SusanooPauldronR"
		p_piv.position = Vector3(side * 0.74, 0.68, -0.08)
		var p_base_rot := Vector3(0.0, 0.0, -side * deg_to_rad(14.0))
		p_piv.rotation = p_base_rot
		susanoo_shell.add_child(p_piv)
		for li in 4:
			var lf: float = float(li)
			MB.add_mesh(
				p_piv,
				sode_plate,
				armor_aura if li % 2 == 0 else armor_toon,
				Vector3(side * (0.04 + lf * 0.06), 0.10 - lf * 0.11, -0.04 + lf * 0.02),
				Vector3(16.0 - lf * 8.0, side * (86.0 - lf * 4.0), -side * (24.0 + lf * 10.0)),
				Vector3(1.0, 1.0 - lf * 0.08, 1.0)
			)
		MB.add_mesh(
			p_piv,
			pauldron_horn,
			armor_aura,
			Vector3(side * 0.06, 0.12, -0.04),
			Vector3(-14.0, 0.0, -side * 28.0),
			Vector3(side, 1.0, 1.0)
		)
		pauldrons.append({"node": p_piv, "base_rot": p_base_rot, "side": side})

	# --- D) Fiery Tengu / Oni Spirit Crown Crest Behind & Above Head ---
	var crown_piv := Node3D.new()
	crown_piv.name = "SusanooCrown"
	crown_piv.position = Vector3(0.0, 0.94, -0.26)
	susanoo_shell.add_child(crown_piv)

	# Hooded tengu brow arch
	var brow_pts := PackedVector3Array([
		Vector3(-0.38, -0.06, -0.02),
		Vector3(-0.20, 0.08, 0.14),
		Vector3(0.0, 0.02, 0.22),
		Vector3(0.20, 0.08, 0.14),
		Vector3(0.38, -0.06, -0.02),
	])
	var brow_rads := PackedFloat32Array([0.048, 0.068, 0.076, 0.068, 0.048])
	MB.add_mesh(crown_piv, MB.build_lofted_tube(brow_pts, brow_rads, 8, true, true), armor_aura)

	# Fierce glowing Susanoo eyes + central tengu nose ridge
	var eye_mesh: ArrayMesh = MB.build_faceted_shard(0.14, 0.036, 4, 0.5)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_mesh(
			crown_piv,
			eye_mesh,
			eye_glow,
			Vector3(side * 0.15, -0.02, 0.16),
			Vector3(0.0, side * 14.0, -side * 76.0)
		)
	var nose_mesh: ArrayMesh = MB.build_curved_horn(0.20, 0.045, 0.012, 0.0, 0.10, 6, 8)
	MB.add_mesh(crown_piv, nose_mesh, armor_toon, Vector3(0.0, -0.02, 0.16), Vector3(72.0, 0.0, 0.0))

	# Twin sweeping Kabuto / Oni crescent horns + central blazing crest jewel
	var kabuto_horn: ArrayMesh = MB.build_curved_horn(0.66, 0.082, 0.010, 0.28, -0.08, 10, 10)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_mesh(
			crown_piv,
			kabuto_horn,
			armor_aura,
			Vector3(side * 0.22, 0.08, 0.02),
			Vector3(-10.0, 0.0, -side * 24.0),
			Vector3(side, 1.0, 1.0)
		)
	var crest_jewel: ArrayMesh = MB.build_faceted_shard(0.32, 0.068, 6, 0.34)
	MB.add_mesh(crown_piv, crest_jewel, totsuka_aura, Vector3(0.0, 0.08, 0.16), Vector3(12.0, 0.0, 0.0))

	# Flaming spirit mane plumes fanning upward behind crown
	var mane_plume: ArrayMesh = MB.build_wing_feather(0.56, 0.14, 0.026, 0.14)
	for mi in 5:
		var mf: float = float(mi) - 2.0
		MB.add_mesh(
			crown_piv,
			mane_plume,
			rib_aura,
			Vector3(mf * 0.14, 0.16 - absf(mf) * 0.04, -0.10),
			Vector3(-56.0, 180.0 - mf * 16.0, mf * 18.0)
		)

	# --- E) Two Colossal Ethereal Articulated Arms (+X = Totsuka Blade, -X = Yata Mirror) ---
	var upper_arm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.22, 0.04),
		Vector3(0.0, -0.46, 0.10),
	])
	var upper_arm_rads := PackedFloat32Array([0.155, 0.138, 0.118])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, upper_arm_rads, 10, true, true)

	var forearm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.05, 0.22),
		Vector3(0.0, -0.04, 0.48),
		Vector3(0.0, 0.0, 0.64),
	])
	var forearm_rads := PackedFloat32Array([0.125, 0.152, 0.126, 0.102])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, forearm_rads, 10, true, true)

	var finger_claw: ArrayMesh = MB.build_curved_horn(0.22, 0.032, 0.008, 0.02, 0.08, 6, 6)
	var vambrace_plate: ArrayMesh = MB.build_wing_feather(0.42, 0.13, 0.026, 0.06)

	# Right Arm (+X): Gripping Blazing TOTSUKA SPIRIT BLADE
	var r_arm_piv := Node3D.new()
	r_arm_piv.name = "SusanooRightArm"
	r_arm_piv.position = Vector3(0.86, 0.56, -0.04)
	var r_arm_base := Vector3(deg_to_rad(-16.0), deg_to_rad(-14.0), deg_to_rad(-12.0))
	r_arm_piv.rotation = r_arm_base
	susanoo_shell.add_child(r_arm_piv)
	MB.add_mesh(r_arm_piv, upper_arm_mesh, rib_aura)

	var r_elbow_piv := Node3D.new()
	r_elbow_piv.name = "SusanooRightElbow"
	r_elbow_piv.position = Vector3(0.0, -0.44, 0.10)
	var r_elbow_base := Vector3(deg_to_rad(-10.0), deg_to_rad(10.0), 0.0)
	r_elbow_piv.rotation = r_elbow_base
	r_arm_piv.add_child(r_elbow_piv)
	MB.add_mesh(r_elbow_piv, forearm_mesh, rib_aura)
	MB.add_mesh(r_elbow_piv, vambrace_plate, armor_aura, Vector3(0.11, 0.04, 0.14), Vector3(0.0, 12.0, -35.0))

	# Gripping spirit fist + claws
	MB.add_sphere(r_elbow_piv, 0.14, Vector3(0.0, 0.0, 0.68), armor_aura, Vector3(1.05, 0.96, 1.15))
	for fi in 4:
		var ff: float = (float(fi) - 1.5) * 0.045
		MB.add_mesh(r_elbow_piv, finger_claw, armor_toon, Vector3(-0.08, ff, 0.72), Vector3(84.0, -28.0, 0.0))

	# Totsuka Blade (Sake Gourd Hilt + Blazing Ethereal Katana)
	var totsuka_root := Node3D.new()
	totsuka_root.name = "TotsukaBlade"
	totsuka_root.position = Vector3(0.0, 0.02, 0.72)
	totsuka_root.rotation_degrees = Vector3(-18.0, -6.0, 0.0)
	r_elbow_piv.add_child(totsuka_root)

	# Sculpted Sake Gourd Hilt (pinched double-bulb lofted tube along -Z to 0)
	var gourd_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.44),
		Vector3(0.0, 0.0, -0.34),
		Vector3(0.0, 0.0, -0.22),
		Vector3(0.0, 0.0, -0.12),
		Vector3(0.0, 0.0, -0.02),
		Vector3(0.0, 0.0, 0.08),
	])
	var gourd_rads := PackedFloat32Array([0.040, 0.145, 0.072, 0.112, 0.056, 0.088])
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(gourd_pts, gourd_rads, 12, true, true), armor_toon)

	# Blazing Totsuka Spirit Blade (outer flame blade + incandescent inner core + hilt flames)
	var totsuka_blade_mesh: ArrayMesh = MB.build_blade_mesh(1.92, 0.24, 0.062, 0.16, 12, false)
	var totsuka_core_mesh: ArrayMesh = MB.build_blade_mesh(1.78, 0.11, 0.032, 0.14, 10, false)
	MB.add_mesh(totsuka_root, totsuka_blade_mesh, totsuka_aura, Vector3(0.0, 0.0, 0.08))
	MB.add_mesh(totsuka_root, totsuka_core_mesh, totsuka_core_glow, Vector3(0.0, 0.0, 0.10))

	var hilt_wisp: ArrayMesh = MB.build_curved_horn(0.36, 0.048, 0.006, 0.08, 0.14, 7, 8)
	for wi in 3:
		var wang: float = float(wi) * TAU / 3.0
		MB.add_mesh(
			totsuka_root,
			hilt_wisp,
			totsuka_aura,
			Vector3(cos(wang) * 0.06, sin(wang) * 0.06, 0.08),
			Vector3(65.0, 0.0, rad_to_deg(wang))
		)

	# Left Arm (-X): Gripping Curved Hexagonal YATA MIRROR SHIELD
	var l_arm_piv := Node3D.new()
	l_arm_piv.name = "SusanooLeftArm"
	l_arm_piv.position = Vector3(-0.86, 0.56, -0.04)
	var l_arm_base := Vector3(deg_to_rad(-18.0), deg_to_rad(18.0), deg_to_rad(14.0))
	l_arm_piv.rotation = l_arm_base
	susanoo_shell.add_child(l_arm_piv)
	MB.add_mesh(l_arm_piv, upper_arm_mesh, rib_aura)

	var l_elbow_piv := Node3D.new()
	l_elbow_piv.name = "SusanooLeftElbow"
	l_elbow_piv.position = Vector3(0.0, -0.44, 0.10)
	var l_elbow_base := Vector3(deg_to_rad(-12.0), deg_to_rad(-16.0), 0.0)
	l_elbow_piv.rotation = l_elbow_base
	l_arm_piv.add_child(l_elbow_piv)
	MB.add_mesh(l_elbow_piv, forearm_mesh, rib_aura)
	MB.add_mesh(l_elbow_piv, vambrace_plate, armor_aura, Vector3(-0.11, 0.04, 0.14), Vector3(0.0, -12.0, 35.0))
	MB.add_sphere(l_elbow_piv, 0.14, Vector3(0.0, 0.0, 0.66), armor_aura, Vector3(1.05, 0.96, 1.15))

	# Yata Mirror Hexagonal Curved Shield
	var yata_root := Node3D.new()
	yata_root.name = "YataMirrorShield"
	yata_root.position = Vector3(-0.08, 0.04, 0.72)
	yata_root.rotation_degrees = Vector3(4.0, -24.0, 0.0)
	l_elbow_piv.add_child(yata_root)

	var yata_dome: ArrayMesh = _build_hex_mirror_mesh(0.56, 0.16)
	MB.add_mesh(yata_root, yata_dome, yata_aura)
	var yata_rim: ArrayMesh = MB.build_band_ring(0.54, 0.54, 0.072, 0.055, 6)
	MB.add_mesh(yata_root, yata_rim, armor_toon, Vector3(0.0, 0.0, 0.02), Vector3(90.0, 0.0, 0.0))
	var yata_inner_ring: ArrayMesh = MB.build_band_ring(0.28, 0.28, 0.045, 0.032, 6)
	MB.add_mesh(yata_root, yata_inner_ring, totsuka_core_glow, Vector3(0.0, 0.0, 0.10), Vector3(90.0, 0.0, 0.0))

	# 6 corner flame spikes around the Yata Mirror hex frame
	var hex_spike: ArrayMesh = MB.build_curved_horn(0.26, 0.040, 0.006, 0.04, 0.06, 6, 6)
	for hi in 6:
		var hang: float = (float(hi) / 6.0) * TAU
		var hpos := Vector3(cos(hang) * 0.56, sin(hang) * 0.56, 0.02)
		MB.add_mesh(yata_root, hex_spike, totsuka_aura, hpos, Vector3(0.0, 0.0, rad_to_deg(hang) - 90.0))

	anim_parts["shell"] = susanoo_shell
	anim_parts["crown"] = crown_piv
	anim_parts["pauldrons"] = pauldrons
	anim_parts["r_arm"] = r_arm_piv
	anim_parts["r_arm_base"] = r_arm_base
	anim_parts["r_elbow"] = r_elbow_piv
	anim_parts["r_elbow_base"] = r_elbow_base
	anim_parts["l_arm"] = l_arm_piv
	anim_parts["l_arm_base"] = l_arm_base
	anim_parts["l_elbow"] = l_elbow_piv
	anim_parts["l_elbow_base"] = l_elbow_base
	anim_parts["totsuka"] = totsuka_root
	anim_parts["yata"] = yata_root

	return {
		"hide_human_body": false,
		"rig_scale": 1.0,
		"hover_y": 0.06,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(1.0, 0.44, 0.10),
			"iris": Color(1.0, 0.08, 0.08),
			"iris_emit": Color(1.0, 0.18, 0.06),
		},
		"custom_animate": animate,
	}


# ==============================================================================
# 3. SASUKE CURSE MARK STAGE 2 (Demon-Hand Wings + Chidori Arcs + Star Nose Mark)
# ==============================================================================
static func _build_curse_mark(root: Node3D) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "curse_mark"}

	var wing_skin: ShaderMaterial = MB.make_toon_mat(
		Color(0.32, 0.28, 0.38),
		Color(0.62, 0.52, 0.86),
		0.48,
		0.018,
		Color(0.03, 0.02, 0.06, 1.0)
	)
	var wing_web: ShaderMaterial = MB.make_toon_mat(
		Color(0.19, 0.16, 0.26),
		Color(0.50, 0.42, 0.78),
		0.44,
		0.016,
		Color(0.02, 0.02, 0.05, 1.0)
	)
	var claw_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.07, 0.06, 0.11),
		Color(0.68, 0.56, 0.96),
		0.55,
		0.014,
		Color(0.01, 0.01, 0.03, 1.0)
	)
	var dark_hair_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.09, 0.10, 0.22),
		Color(0.40, 0.52, 0.92),
		0.46,
		0.016,
		Color(0.02, 0.02, 0.05, 1.0)
	)
	var chidori_cyan: ShaderMaterial = MB.make_aura_mat(
		Color(0.20, 0.68, 1.0),
		Color(0.90, 0.98, 1.0),
		0.86,
		2.6,
		5.4,
		8.2
	)
	var chidori_dark: ShaderMaterial = MB.make_aura_mat(
		Color(0.42, 0.14, 0.86),
		Color(0.78, 0.54, 1.0),
		0.78,
		2.3,
		4.2,
		6.8
	)
	var mark_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.07, 0.05, 0.12),
		Color(0.55, 0.36, 0.94),
		0.45,
		0.008,
		Color(0.02, 0.01, 0.04, 1.0)
	)

	# --- A) Twin Massive Sculpted Clawed Demon-Hand Wings ---
	var wings: Array = []
	var stalk_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.20, 0.10, -0.08),
		Vector3(0.42, 0.22, -0.14),
		Vector3(0.58, 0.28, -0.12),
	])
	var stalk_rads := PackedFloat32Array([0.095, 0.088, 0.080, 0.105])
	var stalk_mesh: ArrayMesh = MB.build_lofted_tube(stalk_pts, stalk_rads, 10, true, true, Vector2(1.0, 0.82))

	var knuckle_ridge: ArrayMesh = MB.build_faceted_shard(0.16, 0.048, 6, 0.35)
	var web_blade_long: ArrayMesh = MB.build_wing_feather(0.98, 0.26, 0.026, 0.12)
	var web_blade_mid: ArrayMesh = MB.build_wing_feather(0.84, 0.24, 0.024, 0.10)
	var claw_tip_mesh: ArrayMesh = MB.build_curved_horn(0.20, 0.032, 0.005, 0.04, 0.06, 6, 8)

	# 5 finger-blade specs: [length, base_rad, z_angle_deg, y_sweep_deg, curve_x, curve_z]
	var finger_specs: Array = [
		[0.64, 0.048, -118.0, 14.0, 0.10, 0.08],  # Lower demonic thumb
		[1.10, 0.058, -32.0, -8.0, 0.18, -0.10],  # Upper leading index-blade
		[1.24, 0.062, -52.0, -14.0, 0.22, -0.14], # Longest middle wing-finger
		[1.06, 0.054, -74.0, -16.0, 0.18, -0.12], # Ring wing-finger
		[0.86, 0.046, -96.0, -12.0, 0.14, -0.08], # Lower pinky wing-finger
	]

	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var wing_root := Node3D.new()
		wing_root.name = "CurseWingL" if side < 0.0 else "CurseWingR"
		wing_root.position = Vector3(side * 0.16, 0.28, -0.18)
		var base_root_rot := Vector3(deg_to_rad(6.0), deg_to_rad(-side * 22.0), deg_to_rad(side * 8.0))
		wing_root.rotation = base_root_rot
		root.add_child(wing_root)

		# Sculpted muscular wing stalk (mirrored along X via scale.x = side)
		MB.add_mesh(wing_root, stalk_mesh, wing_skin, Vector3.ZERO, Vector3.ZERO, Vector3(side, 1.0, 1.0))

		# Articulated giant clawed demon palm at end of stalk
		var palm_piv := Node3D.new()
		palm_piv.name = "CursePalmL" if side < 0.0 else "CursePalmR"
		palm_piv.position = Vector3(side * 0.56, 0.28, -0.12)
		var base_palm_rot := Vector3(deg_to_rad(-6.0), deg_to_rad(-side * 12.0), deg_to_rad(-side * 6.0))
		palm_piv.rotation = base_palm_rot
		wing_root.add_child(palm_piv)

		# Sculpted palm carapace (tapered organic cushion)
		var palm_pts := PackedVector3Array([
			Vector3(0.0, -0.04, 0.0),
			Vector3(side * 0.14, 0.02, -0.02),
			Vector3(side * 0.26, 0.06, -0.04),
		])
		var palm_rads := PackedFloat32Array([0.115, 0.142, 0.118])
		MB.add_mesh(palm_piv, MB.build_lofted_tube(palm_pts, palm_rads, 10, true, true, Vector2(0.76, 1.24)), wing_skin)

		# 5 sculpted curved finger-blades + razor black claws + webbed membranes
		for fi in finger_specs.size():
			var spec: Array = finger_specs[fi]
			var f_len: float = float(spec[0])
			var f_rad: float = float(spec[1])
			var f_zdeg: float = float(spec[2])
			var f_ydeg: float = float(spec[3])
			var f_cx: float = float(spec[4])
			var f_cz: float = float(spec[5])

			var finger_mesh: ArrayMesh = MB.build_curved_horn(f_len, f_rad, 0.012, f_cx, f_cz, 8, 8)
			var f_base_pos := Vector3(side * 0.22, 0.09 - float(fi) * 0.045, -0.02)
			var f_rot := Vector3(0.0, side * f_ydeg, side * f_zdeg)
			MB.add_mesh(palm_piv, finger_mesh, wing_skin, f_base_pos, f_rot, Vector3(side, 1.0, 1.0))

			# Knuckle spur
			MB.add_mesh(
				palm_piv,
				knuckle_ridge,
				wing_web,
				f_base_pos + Vector3(0.0, 0.0, -0.03),
				Vector3(-75.0, side * f_ydeg, side * (f_zdeg * 0.4))
			)

			# Obsidian razor claw continuing seamlessly out of finger tip
			var tip_local := Vector3(side * f_cx * sin(PI * 0.85), f_len * 0.96, f_cz)
			var f_basis := Basis.from_euler(Vector3(0.0, deg_to_rad(side * f_ydeg), deg_to_rad(side * f_zdeg)))
			var tip_pos: Vector3 = f_base_pos + f_basis * tip_local
			MB.add_mesh(
				palm_piv,
				claw_tip_mesh,
				claw_mat,
				tip_pos,
				Vector3(10.0, side * f_ydeg, side * (f_zdeg - 14.0)),
				Vector3(side, 1.0, 1.0)
			)

			# Webbing membrane blade bridging between fingers 1..4
			if fi >= 1 and fi < finger_specs.size() - 1:
				var web_m: ArrayMesh = web_blade_long if fi <= 2 else web_blade_mid
				MB.add_mesh(
					palm_piv,
					web_m,
					wing_web,
					f_base_pos + Vector3(side * 0.05, -0.04, -0.02),
					Vector3(12.0 + float(fi) * 14.0, side * 92.0, side * (16.0 - float(fi) * 18.0))
				)

		wings.append({
			"root": wing_root,
			"palm": palm_piv,
			"base_root_rot": base_root_rot,
			"base_palm_rot": base_palm_rot,
			"side": side,
		})

	# --- B) Crackling Dark Purple & Electric Cyan-White Chidori Lightning Arcs ---
	var lightning_arcs: Array = []
	for li in 8:
		var ang: float = (float(li) / 8.0) * TAU
		var arc_piv := Node3D.new()
		arc_piv.name = "ChidoriArc_%d" % li
		var base_pos := Vector3(cos(ang) * 0.56, 0.24 + sin(ang * 2.0) * 0.34, sin(ang) * 0.36 - 0.10)
		arc_piv.position = base_pos
		root.add_child(arc_piv)

		var bolt_pts := PackedVector3Array()
		var bolt_rads := PackedFloat32Array()
		var sgn: float = 1.0 if (li % 2 == 0) else -1.0
		for bi in 6:
			var bf: float = float(bi) / 5.0
			var jx: float = sin(float(bi) * 2.9 + float(li) * 1.7) * 0.14 * sgn
			var jy: float = (bf - 0.5) * 0.68
			var jz: float = cos(float(bi) * 2.4 + float(li) * 1.3) * 0.12
			bolt_pts.append(Vector3(jx, jy, jz))
			bolt_rads.append(0.026 * (1.0 - absf(bf - 0.5) * 1.4))
		var bolt_mesh: ArrayMesh = MB.build_lofted_tube(bolt_pts, bolt_rads, 6, true, true)
		var bolt_mat: ShaderMaterial = chidori_cyan if (li % 2 == 0) else chidori_dark
		MB.add_mesh(arc_piv, bolt_mesh, bolt_mat)
		lightning_arcs.append({
			"node": arc_piv,
			"base_pos": base_pos,
			"phase": float(li) * 1.37,
		})

	# --- C) Starry Nose Cross Mark + Wild Stage-2 Dark Spiked Hair Plumes ---
	var mark_bar: ArrayMesh = MB.build_faceted_shard(0.078, 0.012, 4, 0.5)
	MB.add_mesh(root, mark_bar, mark_mat, Vector3(0.0, 0.59, 0.206), Vector3(0.0, 0.0, 45.0))
	MB.add_mesh(root, mark_bar, mark_mat, Vector3(0.0, 0.59, 0.206), Vector3(0.0, 0.0, -45.0))

	# Sweeping wild Stage-2 hair spikes curving out behind crown
	var hair_spike: ArrayMesh = MB.build_curved_horn(0.36, 0.068, 0.008, 0.12, -0.14, 7, 8)
	for hi in 5:
		var hf: float = float(hi) - 2.0
		MB.add_mesh(
			root,
			hair_spike,
			dark_hair_mat,
			Vector3(hf * 0.09, 0.72 - absf(hf) * 0.04, -0.14),
			Vector3(-36.0 - absf(hf) * 8.0, -hf * 16.0, -hf * 26.0)
		)

	anim_parts["wings"] = wings
	anim_parts["lightning_arcs"] = lightning_arcs

	return {
		"hide_human_body": false,
		"rig_scale": 1.04,
		"hover_y": 0.04,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(0.42, 0.76, 1.0),
			"skin": Color(0.56, 0.52, 0.62),
			"hair": Color(0.09, 0.10, 0.24),
			"iris": Color(1.0, 0.76, 0.14),
			"iris_emit": Color(0.96, 0.44, 0.08),
		},
		"custom_animate": animate,
	}


# ==============================================================================
# 4. PAIN SIX PATHS RINNEGAN (Concentric Violet Halos + 6 TSO + 6 Black Spears)
# ==============================================================================
static func _build_rinnegan_six(root: Node3D, accent_col: Color) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "rinnegan_six"}

	var violet_core: Color = Color(0.56, 0.22, 0.96).lerp(accent_col, 0.30)
	var violet_rim: Color = Color(0.90, 0.74, 1.0)

	var halo_outer_aura: ShaderMaterial = MB.make_aura_mat(violet_core, violet_rim, 0.78, 2.25, 2.6, 4.2)
	var halo_inner_aura: ShaderMaterial = MB.make_aura_mat(Color(0.76, 0.44, 1.0), Color(0.98, 0.92, 1.0), 0.86, 2.55, -3.2, 5.2)
	var ripple_glow: StandardMaterial3D = MB.make_glow_mat(Color(0.84, 0.58, 1.0), 2.5, 0.85)
	var tso_obsidian: ShaderMaterial = MB.make_toon_mat(
		Color(0.04, 0.04, 0.07),
		Color(0.78, 0.44, 1.0),
		0.92,
		0.015,
		Color(0.01, 0.01, 0.03, 1.0)
	)
	var spear_metal: StandardMaterial3D = MB.make_metal_mat(
		Color(0.07, 0.06, 0.11),
		0.92,
		0.16,
		Color(0.58, 0.24, 0.98),
		0.72,
		0.012
	)

	# --- A) Double Concentric Sacred Rinnegan Chakra Halos Behind Back ---
	var halo_center := Node3D.new()
	halo_center.name = "RinneganHaloCenter"
	halo_center.position = Vector3(0.0, 0.42, -0.34)
	root.add_child(halo_center)

	var outer_piv := Node3D.new()
	outer_piv.name = "RinneHaloOuter"
	halo_center.add_child(outer_piv)
	var outer_ring_mesh: ArrayMesh = MB.build_band_ring(0.76, 0.76, 0.036, 0.038, 32)
	MB.add_mesh(outer_piv, outer_ring_mesh, halo_outer_aura, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))

	# 6 sacred diamond spoke nodes on outer halo
	var spoke_mesh: ArrayMesh = MB.build_faceted_shard(0.22, 0.042, 6, 0.35)
	for si in 6:
		var sang: float = (float(si) / 6.0) * TAU
		var spos := Vector3(cos(sang) * 0.77, sin(sang) * 0.77, 0.0)
		MB.add_mesh(outer_piv, spoke_mesh, halo_inner_aura, spos, Vector3(0.0, 0.0, rad_to_deg(sang) - 90.0))

	var inner_piv := Node3D.new()
	inner_piv.name = "RinneHaloInner"
	halo_center.add_child(inner_piv)
	var mid_ring_mesh: ArrayMesh = MB.build_band_ring(0.50, 0.50, 0.030, 0.030, 28)
	MB.add_mesh(inner_piv, mid_ring_mesh, halo_inner_aura, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	var core_ring_mesh: ArrayMesh = MB.build_band_ring(0.26, 0.26, 0.024, 0.024, 24)
	MB.add_mesh(inner_piv, core_ring_mesh, ripple_glow, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))

	# --- B) 6 Orbiting Glossy Obsidian Truth-Seeking Orbs ---
	var tso_pivot := Node3D.new()
	tso_pivot.name = "RinneganTSOPivot"
	tso_pivot.position = Vector3(0.0, 0.42, -0.28)
	root.add_child(tso_pivot)

	var rinne_orbs: Array = []
	for oi in 6:
		var ang: float = (float(oi) / 6.0) * TAU + PI / 6.0
		var bpos := Vector3(cos(ang) * 0.64, sin(ang) * 0.64, 0.0)
		var orb_n := Node3D.new()
		orb_n.name = "RinneTSO_%d" % oi
		orb_n.position = bpos
		tso_pivot.add_child(orb_n)
		MB.add_sphere(orb_n, 0.084, Vector3.ZERO, tso_obsidian)
		MB.add_torus(orb_n, 0.102, 0.114, Vector3.ZERO, ripple_glow, Vector3(72.0, float(oi) * 35.0, 18.0))
		rinne_orbs.append({"node": orb_n, "angle": ang, "radius": 0.64, "index": oi})

	# --- C) 6 Floating Tapered Black Chakra Receiver Spears Orbiting Shoulders ---
	var spear_blade: ArrayMesh = MB.build_faceted_shard(0.88, 0.036, 6, 0.22)
	var spear_tail: ArrayMesh = MB.build_faceted_shard(0.26, 0.032, 6, 0.35)
	var spear_collar: ArrayMesh = MB.build_band_ring(0.044, 0.044, 0.036, 0.014, 12)
	var spears: Array = []

	for spi in 6:
		var side: float = -1.0 if spi < 3 else 1.0
		var tier: int = spi % 3 # 0 = lower flank, 1 = shoulder, 2 = upper crown flank
		var sx: float = side * (0.58 + float(tier) * 0.12 - (0.08 if tier == 2 else 0.0))
		var sy: float = 0.14 + float(tier) * 0.28
		var sz: float = -0.16 - float(tier) * 0.04
		var base_pos := Vector3(sx, sy, sz)
		var idle_rot := Vector3(
			deg_to_rad(-16.0 + float(tier) * 6.0),
			deg_to_rad(side * (16.0 - float(tier) * 4.0)),
			deg_to_rad(-side * 12.0)
		)

		var sp_piv := Node3D.new()
		sp_piv.name = "ChakraSpear_%d" % spi
		sp_piv.position = base_pos
		sp_piv.rotation = idle_rot
		root.add_child(sp_piv)

		# Point main faceted spear forward along +Z
		MB.add_mesh(sp_piv, spear_blade, spear_metal, Vector3(0.0, 0.0, -0.22), Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(sp_piv, spear_tail, spear_metal, Vector3(0.0, 0.0, -0.22), Vector3(-90.0, 0.0, 0.0))
		MB.add_mesh(sp_piv, spear_collar, ripple_glow, Vector3(0.0, 0.0, -0.18), Vector3(90.0, 0.0, 0.0))

		spears.append({
			"node": sp_piv,
			"base_pos": base_pos,
			"idle_rot": idle_rot,
			"side": side,
			"tier": tier,
			"index": spi,
		})

	# --- D) Levitation Gravitational Wave Ring Beneath Waist ---
	var grav_piv := Node3D.new()
	grav_piv.name = "RinneGravityRing"
	grav_piv.position = Vector3(0.0, -0.62, 0.0)
	grav_piv.set_meta("orbit_spin", 1.6)
	grav_piv.set_meta("hover_y", -0.62)
	root.add_child(grav_piv)
	var grav_ring: ArrayMesh = MB.build_band_ring(0.56, 0.56, 0.022, 0.026, 28)
	MB.add_mesh(grav_piv, grav_ring, halo_outer_aura)
	orbiters.append(grav_piv)

	anim_parts["halo_outer"] = outer_piv
	anim_parts["halo_inner"] = inner_piv
	anim_parts["halo_center"] = halo_center
	anim_parts["tso_pivot"] = tso_pivot
	anim_parts["tso_orbs"] = rinne_orbs
	anim_parts["spears"] = spears

	return {
		"hide_human_body": false,
		"rig_scale": 1.0,
		"hover_y": 0.18,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(0.78, 0.46, 1.0),
			"iris": Color(0.78, 0.58, 1.0),
			"iris_emit": Color(0.74, 0.40, 1.0),
		},
		"custom_animate": animate,
	}


# ==============================================================================
# CUSTOM STATE-AWARE ANIMATION FOR ALL 4 NARUTO AWAKENINGS
# ==============================================================================
static func animate(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var form: String = str(anim_parts.get("form", ""))
	if form == "kurama_9tails":
		_animate_kurama(t, dt, state, attack_phase, anim_parts)
	elif form == "susanoo":
		_animate_susanoo(t, dt, state, attack_phase, attack_id, anim_parts)
	elif form == "curse_mark":
		_animate_curse_mark(t, dt, state, attack_phase, anim_parts)
	elif form == "rinnegan_six":
		_animate_rinnegan(t, dt, state, attack_phase, anim_parts)


static func _animate_kurama(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	anim_parts: Dictionary
) -> void:
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)
	var is_moving: bool = (state == STATE_MOVE)
	var blend: float = clampf(dt * 12.0, 0.0, 1.0)

	var fox_root: Node3D = anim_parts.get("fox_root") as Node3D
	var head: Node3D = anim_parts.get("head") as Node3D
	if is_instance_valid(fox_root):
		var target_pos := Vector3(0.0, sin(t * 3.4) * 0.025, 0.0)
		var target_rot := Vector3(0.0, 0.0, 0.0)
		if is_dashing:
			target_rot.x = 0.16
			target_pos.y = 0.06 + absf(sin(t * 14.0)) * 0.05
		elif is_moving:
			target_rot.x = 0.08
			target_pos.y = absf(sin(t * 10.0)) * 0.04
		elif is_attacking:
			if attack_phase == "windup":
				target_rot.x = -0.16
				target_pos.z = -0.10
			elif attack_phase == "active":
				target_rot.x = 0.22
				target_pos.z = 0.22
		fox_root.position = fox_root.position.lerp(target_pos, blend)
		fox_root.rotation = fox_root.rotation.lerp(target_rot, blend)
	if is_instance_valid(head):
		var head_rot := Vector3(sin(t * 2.8) * 0.05, sin(t * 1.9) * 0.06, 0.0)
		if is_attacking and attack_phase == "active":
			head_rot = Vector3(-0.18, 0.0, 0.0)
		head.rotation = head.rotation.lerp(head_rot, blend)

	# Pulse & bob the 6 matte obsidian Truth-Seeking Orbs
	var orbs: Array = anim_parts.get("tso_orbs", [])
	for item in orbs:
		var d: Dictionary = item as Dictionary
		var orb: Node3D = d.get("node") as Node3D
		if not is_instance_valid(orb):
			continue
		var idx: int = int(d.get("index", 0))
		var bpos: Vector3 = d.get("base_pos", Vector3.ZERO)
		var pulse: float = 1.0 + sin(t * 4.8 + float(idx) * 1.05) * 0.08
		if is_attacking and attack_phase == "active":
			pulse += 0.16
		orb.scale = orb.scale.lerp(Vector3.ONE * pulse, blend)
		var z_surge: float = 0.26 if (is_attacking and attack_phase == "active") else 0.0
		var target_pos := Vector3(
			bpos.x,
			bpos.y + sin(t * 3.8 + float(idx) * 0.9) * 0.045,
			bpos.z + z_surge
		)
		orb.position = orb.position.lerp(target_pos, blend)

	var ears: Array = anim_parts.get("fox_ears", [])
	for e_item in ears:
		var ed: Dictionary = e_item as Dictionary
		var ear: Node3D = ed.get("node") as Node3D
		if not is_instance_valid(ear):
			continue
		var brot: Vector3 = ed.get("base_rot", Vector3.ZERO)
		var side: float = float(ed.get("side", 1.0))
		var twitch: float = sin(t * 7.2 + side * 1.4) * 0.05
		var dash_tilt: float = -0.24 if is_dashing else 0.0
		ear.rotation = ear.rotation.lerp(Vector3(brot.x + dash_tilt, brot.y, brot.z + twitch), blend)


static func _animate_susanoo(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var blend: float = clampf(dt * 12.0, 0.0, 1.0)
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_guarding: bool = (state == STATE_GUARD)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)
	var breath: float = sin(t * 3.2)

	var r_arm: Node3D = anim_parts.get("r_arm") as Node3D
	var r_elbow: Node3D = anim_parts.get("r_elbow") as Node3D
	var l_arm: Node3D = anim_parts.get("l_arm") as Node3D
	var l_elbow: Node3D = anim_parts.get("l_elbow") as Node3D
	var r_base: Vector3 = anim_parts.get("r_arm_base", Vector3.ZERO)
	var r_ebase: Vector3 = anim_parts.get("r_elbow_base", Vector3.ZERO)
	var l_base: Vector3 = anim_parts.get("l_arm_base", Vector3.ZERO)
	var l_ebase: Vector3 = anim_parts.get("l_elbow_base", Vector3.ZERO)

	var r_target: Vector3 = r_base + Vector3(breath * 0.06, 0.0, -breath * 0.04)
	var r_etarget: Vector3 = r_ebase + Vector3(breath * 0.05, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.06, 0.0, breath * 0.04)
	var l_etarget: Vector3 = l_ebase + Vector3(-breath * 0.04, 0.0, 0.0)

	if is_attacking:
		var is_heavy: bool = attack_id.begins_with("x") or attack_id.begins_with("z_") or attack_id.begins_with("a_b_")
		if attack_phase == "windup":
			# Raise colossal Totsuka Blade arm high & draw back!
			r_target = Vector3(deg_to_rad(-92.0), deg_to_rad(-36.0), deg_to_rad(-28.0))
			r_etarget = Vector3(deg_to_rad(-42.0), deg_to_rad(14.0), 0.0)
			l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(32.0), deg_to_rad(18.0))
			l_etarget = Vector3(deg_to_rad(-18.0), deg_to_rad(-26.0), 0.0)
		elif attack_phase == "active":
			# Colossal sweeping slash / thrust forward with Totsuka Blade!
			var slash_yaw: float = 52.0 if is_heavy else 34.0
			r_target = Vector3(deg_to_rad(-44.0), deg_to_rad(slash_yaw), deg_to_rad(12.0))
			r_etarget = Vector3(deg_to_rad(10.0), deg_to_rad(28.0), 0.0)
			# Left arm braces Yata Mirror forward
			l_target = Vector3(deg_to_rad(-52.0), deg_to_rad(-18.0), deg_to_rad(6.0))
			l_etarget = Vector3(deg_to_rad(-8.0), deg_to_rad(-32.0), 0.0)
			blend = clampf(dt * 22.0, 0.0, 1.0)
		else: # recovery
			r_target = Vector3(deg_to_rad(-28.0), deg_to_rad(18.0), deg_to_rad(-4.0))
			r_etarget = Vector3(deg_to_rad(-6.0), deg_to_rad(12.0), 0.0)
	elif is_guarding:
		# Raise Yata Mirror squarely in front of fighter for invincible shield stance!
		l_target = Vector3(deg_to_rad(-56.0), deg_to_rad(-42.0), deg_to_rad(4.0))
		l_etarget = Vector3(deg_to_rad(-12.0), deg_to_rad(-46.0), 0.0)
		r_target = Vector3(deg_to_rad(-42.0), deg_to_rad(-26.0), deg_to_rad(-18.0))
		r_etarget = Vector3(deg_to_rad(-24.0), deg_to_rad(10.0), 0.0)
	elif is_dashing:
		r_target = r_base + Vector3(deg_to_rad(14.0), deg_to_rad(-24.0), deg_to_rad(-12.0))
		l_target = l_base + Vector3(deg_to_rad(-34.0), deg_to_rad(-22.0), 0.0)

	if is_instance_valid(r_arm):
		r_arm.rotation = r_arm.rotation.lerp(r_target, blend)
	if is_instance_valid(r_elbow):
		r_elbow.rotation = r_elbow.rotation.lerp(r_etarget, blend)
	if is_instance_valid(l_arm):
		l_arm.rotation = l_arm.rotation.lerp(l_target, blend)
	if is_instance_valid(l_elbow):
		l_elbow.rotation = l_elbow.rotation.lerp(l_etarget, blend)

	# Subtle fiery hover/breathing of the tengu crown & samurai pauldrons
	var crown: Node3D = anim_parts.get("crown") as Node3D
	if is_instance_valid(crown):
		crown.position.y = 0.94 + breath * 0.025
	var pauldrons: Array = anim_parts.get("pauldrons", [])
	for p_item in pauldrons:
		var pd: Dictionary = p_item as Dictionary
		var p_node: Node3D = pd.get("node") as Node3D
		if is_instance_valid(p_node):
			var pbase: Vector3 = pd.get("base_rot", Vector3.ZERO)
			var side: float = float(pd.get("side", 1.0))
			var flare: float = -side * (0.14 if is_attacking else breath * 0.05)
			p_node.rotation = p_node.rotation.lerp(Vector3(pbase.x, pbase.y, pbase.z + flare), blend)


static func _animate_curse_mark(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	anim_parts: Dictionary
) -> void:
	var blend: float = clampf(dt * 12.0, 0.0, 1.0)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_moving: bool = (state == STATE_MOVE)

	# Massive clawed demon-hand wings: dramatic flap on dash, wide predatory flare on attack
	var wings: Array = anim_parts.get("wings", [])
	for w_item in wings:
		var wd: Dictionary = w_item as Dictionary
		var w_root: Node3D = wd.get("root") as Node3D
		var w_palm: Node3D = wd.get("palm") as Node3D
		var r_base: Vector3 = wd.get("base_root_rot", Vector3.ZERO)
		var p_base: Vector3 = wd.get("base_palm_rot", Vector3.ZERO)
		var side: float = float(wd.get("side", 1.0))

		var r_target: Vector3 = r_base
		var p_target: Vector3 = p_base

		if is_attacking:
			if attack_phase == "windup":
				# Pull wings tight & coiled back
				r_target = Vector3(r_base.x + 0.14, r_base.y - side * 0.34, r_base.z + side * 0.16)
				p_target = Vector3(p_base.x, p_base.y - side * 0.28, p_base.z)
			elif attack_phase == "active":
				# Explosive wide predatory wing flare forward!
				r_target = Vector3(r_base.x - 0.12, r_base.y + side * 0.48, r_base.z - side * 0.20)
				p_target = Vector3(p_base.x + 0.10, p_base.y + side * 0.32, p_base.z - side * 0.14)
				blend = clampf(dt * 20.0, 0.0, 1.0)
			else:
				r_target = Vector3(r_base.x, r_base.y + side * 0.14, r_base.z)
		elif is_dashing:
			# Powerful aerodynamic wingbeat flap!
			var flap: float = sin(t * 13.5)
			r_target = Vector3(r_base.x + 0.18, r_base.y - side * (0.26 - flap * 0.32), r_base.z + side * flap * 0.24)
			p_target = Vector3(p_base.x, p_base.y + side * flap * 0.26, p_base.z + side * flap * 0.16)
		elif is_moving:
			var stride: float = sin(t * 7.2)
			r_target = Vector3(r_base.x + 0.08, r_base.y + side * stride * 0.16, r_base.z + side * stride * 0.08)
			p_target = Vector3(p_base.x, p_base.y + side * stride * 0.12, p_base.z)
		else:
			var sway: float = sin(t * 3.0)
			r_target = Vector3(r_base.x + sway * 0.05, r_base.y + side * sway * 0.12, r_base.z + side * sway * 0.06)
			p_target = Vector3(p_base.x, p_base.y + side * sin(t * 3.0 - 0.6) * 0.10, p_base.z)

		if is_instance_valid(w_root):
			w_root.rotation = w_root.rotation.lerp(r_target, blend)
		if is_instance_valid(w_palm):
			w_palm.rotation = w_palm.rotation.lerp(p_target, blend)

	# High-frequency electric Chidori lightning arc flicker & crackle
	var arcs: Array = anim_parts.get("lightning_arcs", [])
	var boost: float = 1.38 if (is_attacking or is_dashing) else 1.0
	for a_item in arcs:
		var ad: Dictionary = a_item as Dictionary
		var arc: Node3D = ad.get("node") as Node3D
		if not is_instance_valid(arc):
			continue
		var ph: float = float(ad.get("phase", 0.0))
		var bpos: Vector3 = ad.get("base_pos", Vector3.ZERO)
		var flick: float = sin(t * 26.0 + ph * 4.1) * cos(t * 17.0 - ph * 2.3)
		arc.visible = flick > -0.35 or is_attacking
		var scl: float = (0.78 + absf(flick) * 0.55) * boost
		arc.scale = Vector3(scl, scl * 1.12, scl)
		arc.rotation = Vector3(
			sin(t * 19.0 + ph) * 0.5,
			t * 3.4 + ph,
			cos(t * 23.0 + ph) * 0.45
		)
		arc.position = bpos + Vector3(0.0, sin(t * 9.0 + ph) * 0.06, 0.0)


static func _animate_rinnegan(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	anim_parts: Dictionary
) -> void:
	var blend: float = clampf(dt * 12.0, 0.0, 1.0)
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_charging: bool = (state == STATE_CHARGING)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)

	# Counter-rotating double sacred Rinnegan chakra halos
	var halo_outer: Node3D = anim_parts.get("halo_outer") as Node3D
	var halo_inner: Node3D = anim_parts.get("halo_inner") as Node3D
	var halo_center: Node3D = anim_parts.get("halo_center") as Node3D
	var spin_mult: float = 2.6 if (is_attacking or is_charging) else 1.0
	if is_instance_valid(halo_outer):
		halo_outer.rotation.z += dt * 1.15 * spin_mult
	if is_instance_valid(halo_inner):
		halo_inner.rotation.z -= dt * 1.85 * spin_mult
	if is_instance_valid(halo_center):
		var halo_scl: float = 1.18 if (is_attacking and attack_phase == "active") else (1.0 + sin(t * 3.8) * 0.04)
		halo_center.scale = halo_center.scale.lerp(Vector3.ONE * halo_scl, blend)

	# 6 Orbiting Glossy Obsidian Truth-Seeking Orbs
	var tso_pivot: Node3D = anim_parts.get("tso_pivot") as Node3D
	if is_instance_valid(tso_pivot):
		tso_pivot.rotation.z += dt * (2.2 if is_attacking else 0.95)
	var tso_orbs: Array = anim_parts.get("tso_orbs", [])
	for o_item in tso_orbs:
		var od: Dictionary = o_item as Dictionary
		var orb: Node3D = od.get("node") as Node3D
		if not is_instance_valid(orb):
			continue
		var ang: float = float(od.get("angle", 0.0))
		var base_r: float = float(od.get("radius", 0.64))
		var idx: int = int(od.get("index", 0))
		var r_cur: float = base_r + (0.14 if is_attacking else sin(t * 3.4 + float(idx)) * 0.04)
		var z_off: float = 0.28 if (is_attacking and attack_phase == "active") else sin(t * 2.8 + float(idx) * 1.1) * 0.07
		var target_pos := Vector3(cos(ang) * r_cur, sin(ang) * r_cur, z_off)
		orb.position = orb.position.lerp(target_pos, blend)
		var pulse: float = 1.0 + sin(t * 5.2 + float(idx)) * 0.10
		orb.scale = orb.scale.lerp(Vector3.ONE * pulse, blend)

	# 6 Floating Black Chakra Receiver Spears: hover around shoulders, snap & aim dead-forward on attack!
	var spears: Array = anim_parts.get("spears", [])
	for s_item in spears:
		var sd: Dictionary = s_item as Dictionary
		var sp: Node3D = sd.get("node") as Node3D
		if not is_instance_valid(sp):
			continue
		var bpos: Vector3 = sd.get("base_pos", Vector3.ZERO)
		var irot: Vector3 = sd.get("idle_rot", Vector3.ZERO)
		var idx: int = int(sd.get("index", 0))
		var tier: int = int(sd.get("tier", 0))

		var hover_y: float = sin(t * 4.2 + float(idx) * 1.15) * 0.05
		var target_pos: Vector3 = bpos + Vector3(0.0, hover_y, 0.0)
		var target_rot: Vector3 = irot + Vector3(sin(t * 3.0 + float(idx)) * 0.05, 0.0, 0.0)
		var sp_blend: float = blend

		if is_attacking:
			if attack_phase == "windup":
				# Aim dead-forward (+Z) and draw slightly back to coil!
				target_rot = Vector3.ZERO
				target_pos = bpos + Vector3(0.0, hover_y * 0.4, -0.14)
				sp_blend = clampf(dt * 16.0, 0.0, 1.0)
			elif attack_phase == "active":
				# Launch all 6 spears dead-forward (+Z) in staggered barrage!
				target_rot = Vector3.ZERO
				target_pos = bpos + Vector3(0.0, hover_y * 0.2, 0.36 + float(tier) * 0.08)
				sp_blend = clampf(dt * 24.0, 0.0, 1.0)
			else:
				target_rot = irot * 0.4
				target_pos = bpos + Vector3(0.0, hover_y, 0.08)
		elif is_dashing:
			target_rot = Vector3(deg_to_rad(-6.0), 0.0, 0.0)
			target_pos = bpos + Vector3(0.0, hover_y, 0.10)

		sp.position = sp.position.lerp(target_pos, sp_blend)
		sp.rotation = sp.rotation.lerp(target_rot, sp_blend)


# ==============================================================================
# HELPER: Curved Convex Hexagonal Shield Dome for Susanoo's Yata Mirror
# ==============================================================================
static var _hex_mirror_cache: Dictionary = {}

static func _build_hex_mirror_mesh(radius: float = 0.56, depth: float = 0.16) -> ArrayMesh:
	var ckey := "hm:%.4f:%.4f" % [radius, depth]
	if _hex_mirror_cache.has(ckey):
		return _hex_mirror_cache[ckey]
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

		# Front inner dome fan
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_front)
		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		# Front outer curved bevel
		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])

		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		# Back closing plate (so shield is never paper-thin from behind)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_back)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])

	st.generate_normals()
	var res := st.commit()
	_hex_mirror_cache[ckey] = res
	return res
