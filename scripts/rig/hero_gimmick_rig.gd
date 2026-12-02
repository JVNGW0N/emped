extends Node3D
class_name HeroGimmickRig

# Zero-GC pooled 3D Hero Gimmick & Status Visual Rig
# Renders:
# 1) Luffy 3D articulated elastic rubber limbs (right/left/both arms, right leg) + Gear-3 Busoshoku giant fist + Gear-2 steam rings
# 2) Zed Living Shadow 3D world-space ninja clone + dual crimson wrist blades + attack lunge slash arcs
# 3) Law Ope-Ope ROOM world-space translucent cyan hemisphere dome + rotating equatorial/meridian rings
# 4) Lee Sin Resonating Strike (Q2) golden-cyan spinning sonic mark over target
# 5) Lost Saga Kneel Stagger golden stun halo + Downed wakeup invulnerability cyan shimmer shell

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")

const ACCESSORY_RUBBER_FIST: int = 5
const ACCESSORY_OP_LAW: int = 10
const ACCESSORY_LOL_LEESIN: int = 15
const ACCESSORY_LOL_ZED: int = 16

const LUFFY_LIMB_COUNT: int = 2
const LUFFY_SEG_COUNT: int = 4
const GEAR2_RING_COUNT: int = 4
const KNEEL_STAR_COUNT: int = 3

var _built: bool = false
var _local_anchor: Node3D = null

# --- Luffy Elastic Limbs & Gear-3 / Gear-2 ---
var _luffy_root: Node3D = null
var _limb_segs: Array[Array] = []
var _limb_fists: Array[Node3D] = []
var _limb_haki_fists: Array[Node3D] = []
var _limb_feet: Array[Node3D] = []
var _limb_streaks: Array[MeshInstance3D] = []
var _seg_cyl_normal: CylinderMesh = null
var _seg_cyl_gear3: CylinderMesh = null
var _stretch_streak_mat: StandardMaterial3D = null

var _gear2_root: Node3D = null
var _gear2_rings: Array[MeshInstance3D] = []
var _gear2_mats: Array[StandardMaterial3D] = []

# --- Zed Living Shadow (world space) ---
var _zed_root: Node3D = null
var _zed_torso: Node3D = null
var _zed_arm_l: Node3D = null
var _zed_arm_r: Node3D = null
var _zed_leg_l: Node3D = null
var _zed_leg_r: Node3D = null
var _zed_ground_ring: MeshInstance3D = null
var _zed_slash_l: MeshInstance3D = null
var _zed_slash_r: MeshInstance3D = null
var _zed_body_mat: StandardMaterial3D = null
var _zed_eye_mat: StandardMaterial3D = null
var _zed_blade_mat: StandardMaterial3D = null
var _zed_slash_mat: StandardMaterial3D = null
var _zed_ring_mat: StandardMaterial3D = null

# --- Law Cyan ROOM Dome (world space) ---
var _law_root: Node3D = null
var _law_dome: MeshInstance3D = null
var _law_eq_ring: MeshInstance3D = null
var _law_meridian_ring: MeshInstance3D = null
var _law_ring_mat: StandardMaterial3D = null

# --- Lee Sin Sonic Mark (world space) ---
var _leesin_root: Node3D = null
var _leesin_outer_ring: MeshInstance3D = null
var _leesin_inner_ring: MeshInstance3D = null
var _leesin_beam: MeshInstance3D = null
var _leesin_gold_mat: StandardMaterial3D = null
var _leesin_cyan_mat: StandardMaterial3D = null

# --- Lost Saga Kneel Halo & Wakeup Blink Aura ---
var _kneel_halo_root: Node3D = null
var _kneel_stars: Array[MeshInstance3D] = []
var _wakeup_shell: MeshInstance3D = null
var _wakeup_mat: StandardMaterial3D = null


func _ready() -> void:
	ensure_built()


func ensure_built() -> void:
	if _built:
		return
	_built = true
	name = "HeroGimmickRig"

	_local_anchor = Node3D.new()
	_local_anchor.name = "LocalAnchor"
	add_child(_local_anchor)

	_build_luffy_pool()
	_build_gear2_pool()
	_build_zed_shadow_pool()
	_build_law_room_pool()
	_build_leesin_mark_pool()
	_build_status_pool()
	hide_all()


func hide_all() -> void:
	if _luffy_root != null:
		_luffy_root.visible = false
	if _gear2_root != null:
		_gear2_root.visible = false
	if _zed_root != null:
		_zed_root.visible = false
	if _law_root != null:
		_law_root.visible = false
	if _leesin_root != null:
		_leesin_root.visible = false
	if _kneel_halo_root != null:
		_kneel_halo_root.visible = false
	if _wakeup_shell != null:
		_wakeup_shell.visible = false


func _make_unshaded_alpha_mat(col: Color, emission_col: Color = Color.BLACK, emission_energy: float = 0.0, cull_disabled: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	if col.a < 0.995:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if cull_disabled:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission_energy > 0.001:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _make_mesh_inst(parent: Node, mesh_res: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _build_luffy_pool() -> void:
	_luffy_root = Node3D.new()
	_luffy_root.name = "LuffyRubberPool"
	_luffy_root.visible = false
	_local_anchor.add_child(_luffy_root)

	# Cel-shaded warm Luffy rubber skin material + sculpted Busoshoku Haki obsidian/crimson material
	var skin_lit := Color(0.90, 0.64, 0.46)
	var skin_shd := Color(0.62, 0.36, 0.24)
	var skin_rim := Color(1.00, 0.80, 0.64)
	var skin_ink := Color(0.28, 0.13, 0.08, 1.0)
	var rubber_skin_mat: ShaderMaterial = MB.make_cel_mat(skin_lit, skin_shd, skin_rim, 0.16, 0.014, skin_ink, 0.06)

	var haki_lit := Color(0.14, 0.11, 0.19)
	var haki_shd := Color(0.04, 0.03, 0.07)
	var haki_rim := Color(0.96, 0.16, 0.24)
	var haki_ink := Color(0.08, 0.01, 0.04, 1.0)
	var haki_mat: ShaderMaterial = MB.make_cel_mat(haki_lit, haki_shd, haki_rim, 0.78, 0.014, haki_ink, 0.08)
	var haki_ring_mat: ShaderMaterial = MB.make_cel_mat(Color(0.28, 0.06, 0.10), Color(0.10, 0.02, 0.04), haki_rim, 0.68, 0.010, haki_ink, 0.12)

	var sandal_mat: ShaderMaterial = MB.make_cel_mat(Color(0.55, 0.36, 0.20), Color(0.32, 0.19, 0.10), skin_rim, 0.18, 0.012, skin_ink, 0.08)
	_stretch_streak_mat = _make_unshaded_alpha_mat(Color(1.0, 0.90, 0.80, 0.11), Color(1.0, 0.82, 0.68), 0.75, true)

	# Seamless frustum cylinder segments:
	# Normal whip: top/bottom = 0.46/0.50 (pow(0.92, si))
	# Gear-3 inflation: top/bottom = 0.50/0.40 (pow(1.25, si)) -> continuous zero-step taper!
	_seg_cyl_normal = CylinderMesh.new()
	_seg_cyl_normal.height = 1.0
	_seg_cyl_normal.top_radius = 0.46
	_seg_cyl_normal.bottom_radius = 0.50
	_seg_cyl_normal.radial_segments = 14
	_seg_cyl_normal.rings = 1

	_seg_cyl_gear3 = CylinderMesh.new()
	_seg_cyl_gear3.height = 1.0
	_seg_cyl_gear3.top_radius = 0.50
	_seg_cyl_gear3.bottom_radius = 0.40
	_seg_cyl_gear3.radial_segments = 14
	_seg_cyl_gear3.rings = 1

	var streak_cyl := CylinderMesh.new()
	streak_cyl.height = 1.0
	streak_cyl.top_radius = 0.16
	streak_cyl.bottom_radius = 0.42
	streak_cyl.radial_segments = 12
	streak_cyl.rings = 1

	var palm_sph := SphereMesh.new()
	palm_sph.radius = 0.135
	palm_sph.height = 0.27
	palm_sph.radial_segments = 14
	palm_sph.rings = 10

	var finger_cap := CapsuleMesh.new()
	finger_cap.radius = 0.036
	finger_cap.height = 0.145
	finger_cap.radial_segments = 8
	finger_cap.rings = 3

	var thumb_sph := SphereMesh.new()
	thumb_sph.radius = 0.062
	thumb_sph.height = 0.124
	thumb_sph.radial_segments = 10
	thumb_sph.rings = 6

	var cuff_torus := TorusMesh.new()
	cuff_torus.inner_radius = 0.082
	cuff_torus.outer_radius = 0.105
	cuff_torus.rings = 18
	cuff_torus.ring_segments = 6

	var foot_box := BoxMesh.new()
	foot_box.size = Vector3(0.18, 0.12, 0.30)

	var strap_cyl := CylinderMesh.new()
	strap_cyl.height = 0.04
	strap_cyl.top_radius = 0.115
	strap_cyl.bottom_radius = 0.115
	strap_cyl.radial_segments = 10

	_limb_segs.clear()
	_limb_fists.clear()
	_limb_haki_fists.clear()
	_limb_feet.clear()
	_limb_streaks.clear()

	for li in LUFFY_LIMB_COUNT:
		var seg_arr: Array = []
		for _si in LUFFY_SEG_COUNT:
			var seg_mi := _make_mesh_inst(_luffy_root, _seg_cyl_normal, rubber_skin_mat)
			seg_mi.visible = false
			seg_arr.append(seg_mi)
		_limb_segs.append(seg_arr)

		# Subtle speed whip streak cone near wrist during active punch
		var streak_mi := _make_mesh_inst(_luffy_root, streak_cyl, _stretch_streak_mat)
		streak_mi.visible = false
		_limb_streaks.append(streak_mi)

		# Normal sculpted Haki-coated skin rubber fist (+Z forward)
		var fist := Node3D.new()
		fist.name = "RubberFist_%d" % li
		fist.visible = false
		_luffy_root.add_child(fist)
		_make_mesh_inst(fist, palm_sph, haki_mat, Vector3(0.0, 0.0, 0.05), Vector3.ZERO, Vector3(1.06, 0.94, 1.12))
		for fi in 4:
			var fx: float = (float(fi) - 1.5) * 0.054
			_make_mesh_inst(fist, finger_cap, haki_mat, Vector3(fx, 0.015, 0.145), Vector3(88.0, 0.0, 0.0))
		_make_mesh_inst(fist, thumb_sph, rubber_skin_mat, Vector3(-0.095 if li == 0 else 0.095, 0.045, 0.02), Vector3(0.0, 0.0, 22.0 if li == 0 else -22.0))
		_make_mesh_inst(fist, cuff_torus, rubber_skin_mat, Vector3(0.0, 0.0, -0.05), Vector3(90.0, 0.0, 0.0), Vector3(0.84, 0.84, 0.84))
		_limb_fists.append(fist)

		# Gear-3 Giant Inflated Busoshoku Haki Fist (rounded sculpted anime knuckles + sleek wrist sleeve)
		var haki_fist := Node3D.new()
		haki_fist.name = "Gear3HakiFist_%d" % li
		haki_fist.visible = false
		_luffy_root.add_child(haki_fist)
		_make_mesh_inst(haki_fist, palm_sph, haki_mat, Vector3(0.0, 0.0, 0.04), Vector3.ZERO, Vector3(1.16, 1.04, 1.18))
		for fi in 4:
			var fx3: float = (float(fi) - 1.5) * 0.062
			_make_mesh_inst(haki_fist, finger_cap, haki_mat, Vector3(fx3, 0.015, 0.155), Vector3(86.0, 0.0, 0.0), Vector3(1.18, 1.08, 1.18))
		_make_mesh_inst(haki_fist, thumb_sph, haki_mat, Vector3(-0.115 if li == 0 else 0.115, 0.055, 0.02), Vector3(0.0, 0.0, 22.0 if li == 0 else -22.0), Vector3(1.18, 1.15, 1.18))
		_make_mesh_inst(haki_fist, cuff_torus, haki_ring_mat, Vector3(0.0, 0.0, -0.06), Vector3(90.0, 0.0, 0.0), Vector3(0.88, 0.88, 0.92))
		_limb_haki_fists.append(haki_fist)

		# Rubber sandal foot for leg-whip / Battle Axe / Stamp
		var foot := Node3D.new()
		foot.name = "RubberFoot_%d" % li
		foot.visible = false
		_luffy_root.add_child(foot)
		_make_mesh_inst(foot, foot_box, sandal_mat, Vector3(0.0, -0.02, 0.06))
		_make_mesh_inst(foot, palm_sph, haki_mat, Vector3(0.0, 0.01, 0.14), Vector3.ZERO, Vector3(0.85, 0.65, 1.10))
		_make_mesh_inst(foot, strap_cyl, rubber_skin_mat, Vector3(0.0, 0.02, 0.02), Vector3.ZERO, Vector3(0.82, 1.4, 0.90))
		_limb_feet.append(foot)


func _build_gear2_pool() -> void:
	_gear2_root = Node3D.new()
	_gear2_root.name = "Gear2SteamPool"
	_gear2_root.visible = false
	_local_anchor.add_child(_gear2_root)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.36
	ring_mesh.outer_radius = 0.45
	ring_mesh.rings = 18
	ring_mesh.ring_segments = 6

	_gear2_rings.clear()
	_gear2_mats.clear()
	for _i in GEAR2_RING_COUNT:
		var m := _make_unshaded_alpha_mat(Color(0.95, 0.98, 1.0, 0.42), Color(1.0, 0.96, 0.96), 0.65, true)
		var mi := _make_mesh_inst(_gear2_root, ring_mesh, m)
		_gear2_rings.append(mi)
		_gear2_mats.append(m)


func _build_zed_shadow_pool() -> void:
	_zed_root = Node3D.new()
	_zed_root.name = "ZedLivingShadowPool"
	_zed_root.visible = false
	add_child(_zed_root)

	_zed_body_mat = _make_unshaded_alpha_mat(Color(0.05, 0.03, 0.08, 0.84), Color(0.22, 0.02, 0.07), 0.55, false)
	_zed_eye_mat = _make_unshaded_alpha_mat(Color(1.0, 0.14, 0.28, 0.96), Color(1.0, 0.16, 0.30), 2.6, false)
	_zed_blade_mat = _make_unshaded_alpha_mat(Color(0.75, 0.08, 0.18, 0.88), Color(0.95, 0.14, 0.26), 2.1, true)
	_zed_slash_mat = _make_unshaded_alpha_mat(Color(1.0, 0.18, 0.32, 0.56), Color(1.0, 0.20, 0.36), 2.6, true)
	_zed_ring_mat = _make_unshaded_alpha_mat(Color(0.88, 0.08, 0.22, 0.65), Color(0.85, 0.08, 0.24), 1.9, true)

	# Ground shadow ink ring
	var ground_ring := TorusMesh.new()
	ground_ring.inner_radius = 0.52
	ground_ring.outer_radius = 0.68
	ground_ring.rings = 24
	ground_ring.ring_segments = 4
	_zed_ground_ring = _make_mesh_inst(_zed_root, ground_ring, _zed_ring_mat, Vector3(0.0, 0.04, 0.0))

	# Legs (wide ninja crouch)
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.095
	leg_mesh.height = 0.54
	leg_mesh.radial_segments = 8
	_zed_leg_l = Node3D.new()
	_zed_leg_l.position = Vector3(0.16, 0.44, 0.04)
	_zed_root.add_child(_zed_leg_l)
	_make_mesh_inst(_zed_leg_l, leg_mesh, _zed_body_mat, Vector3(0.0, -0.20, 0.0), Vector3(12.0, 0.0, 12.0))

	_zed_leg_r = Node3D.new()
	_zed_leg_r.position = Vector3(-0.16, 0.44, -0.06)
	_zed_root.add_child(_zed_leg_r)
	_make_mesh_inst(_zed_leg_r, leg_mesh, _zed_body_mat, Vector3(0.0, -0.20, 0.0), Vector3(-16.0, 0.0, -12.0))

	# Torso + Zed ninja helm + glowing red slit eyes
	_zed_torso = Node3D.new()
	_zed_torso.position = Vector3(0.0, 0.58, 0.0)
	_zed_root.add_child(_zed_torso)

	var chest_mesh := BoxMesh.new()
	chest_mesh.size = Vector3(0.42, 0.52, 0.24)
	_make_mesh_inst(_zed_torso, chest_mesh, _zed_body_mat, Vector3(0.0, 0.28, 0.0))

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.20
	head_mesh.height = 0.40
	head_mesh.radial_segments = 12
	head_mesh.rings = 8
	_make_mesh_inst(_zed_torso, head_mesh, _zed_body_mat, Vector3(0.0, 0.72, 0.02))

	# Zed swept mask brow-horns & glowing crimson slit eyes
	var crest_mesh := MB.build_curved_horn(0.28, 0.042, 0.008, 0.04, -0.04, 5, 6)
	_make_mesh_inst(_zed_torso, crest_mesh, _zed_body_mat, Vector3(0.12, 0.80, 0.04), Vector3(-62.0, 0.0, -34.0))
	_make_mesh_inst(_zed_torso, crest_mesh, _zed_body_mat, Vector3(-0.12, 0.80, 0.04), Vector3(-62.0, 0.0, 34.0))

	var eye_mesh := BoxMesh.new()
	eye_mesh.size = Vector3(0.075, 0.024, 0.04)
	_make_mesh_inst(_zed_torso, eye_mesh, _zed_eye_mat, Vector3(0.072, 0.72, 0.19), Vector3(0.0, 0.0, 14.0))
	_make_mesh_inst(_zed_torso, eye_mesh, _zed_eye_mat, Vector3(-0.072, 0.72, 0.19), Vector3(0.0, 0.0, -14.0))

	# Arms + Dual Crimson Shadow Wrist-Blades
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.078
	arm_mesh.height = 0.44
	arm_mesh.radial_segments = 8
	var blade_mesh := MB.build_blade_mesh(0.56, 0.072, 0.018, 0.06, 6, false)

	_zed_arm_l = Node3D.new()
	_zed_arm_l.position = Vector3(0.27, 0.48, 0.04)
	_zed_torso.add_child(_zed_arm_l)
	_make_mesh_inst(_zed_arm_l, arm_mesh, _zed_body_mat, Vector3(0.08, -0.10, 0.14), Vector3(72.0, 0.0, 18.0))
	_make_mesh_inst(_zed_arm_l, blade_mesh, _zed_blade_mat, Vector3(0.12, -0.14, 0.34), Vector3(92.0, 8.0, 0.0))

	_zed_arm_r = Node3D.new()
	_zed_arm_r.position = Vector3(-0.27, 0.48, 0.04)
	_zed_torso.add_child(_zed_arm_r)
	_make_mesh_inst(_zed_arm_r, arm_mesh, _zed_body_mat, Vector3(-0.08, -0.10, 0.14), Vector3(72.0, 0.0, -18.0))
	_make_mesh_inst(_zed_arm_r, blade_mesh, _zed_blade_mat, Vector3(-0.12, -0.14, 0.34), Vector3(92.0, -8.0, 0.0))

	# Smooth curved anime crescent slash arcs shown while shadow mimics attack
	var slash_pts := PackedVector3Array([
		Vector3(-0.72, -0.06, 0.20),
		Vector3(-0.48, 0.02, 0.56),
		Vector3(-0.18, 0.06, 0.82),
		Vector3(0.18, 0.06, 0.84),
		Vector3(0.50, 0.02, 0.58),
		Vector3(0.74, -0.06, 0.22),
	])
	var slash_wids := PackedFloat32Array([0.02, 0.11, 0.20, 0.20, 0.11, 0.02])
	var slash_mesh: ArrayMesh = MB.build_ribbon_strip(slash_pts, slash_wids, true, true)
	_zed_slash_l = _make_mesh_inst(_zed_root, slash_mesh, _zed_slash_mat, Vector3(0.0, 0.96, 0.08), Vector3(8.0, 0.0, 16.0))
	_zed_slash_l.visible = false
	_zed_slash_r = _make_mesh_inst(_zed_root, slash_mesh, _zed_slash_mat, Vector3(0.0, 0.88, 0.10), Vector3(-8.0, 0.0, -18.0))
	_zed_slash_r.visible = false


func _build_law_room_pool() -> void:
	_law_root = Node3D.new()
	_law_root.name = "LawRoomDomePool"
	_law_root.visible = false
	add_child(_law_root)

	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 1.0
	dome_mesh.height = 1.0
	dome_mesh.is_hemisphere = true
	dome_mesh.radial_segments = 32
	dome_mesh.rings = 14

	var dome_mat: ShaderMaterial = MB.make_dome_shield_mat(
		Color(0.08, 0.72, 1.0, 0.14),
		Color(0.55, 0.97, 1.0, 0.92),
		2.1,
		1.65,
		2.8
	)
	_law_dome = _make_mesh_inst(_law_root, dome_mesh, dome_mat)

	var eq_mesh := TorusMesh.new()
	eq_mesh.inner_radius = 0.975
	eq_mesh.outer_radius = 1.010
	eq_mesh.rings = 48
	eq_mesh.ring_segments = 6

	_law_ring_mat = _make_unshaded_alpha_mat(Color(0.35, 0.94, 1.0, 0.72), Color(0.28, 0.92, 1.0), 2.0, true)
	_law_eq_ring = _make_mesh_inst(_law_root, eq_mesh, _law_ring_mat, Vector3(0.0, 0.05, 0.0))
	_law_meridian_ring = _make_mesh_inst(_law_root, eq_mesh, _law_ring_mat, Vector3(0.0, 0.08, 0.0), Vector3(24.0, 0.0, 12.0), Vector3(0.985, 0.985, 0.985))


func _build_leesin_mark_pool() -> void:
	_leesin_root = Node3D.new()
	_leesin_root.name = "LeeSinSonicMarkPool"
	_leesin_root.visible = false
	add_child(_leesin_root)

	_leesin_gold_mat = _make_unshaded_alpha_mat(Color(1.0, 0.86, 0.25, 0.92), Color(1.0, 0.82, 0.18), 2.4, true)
	_leesin_cyan_mat = _make_unshaded_alpha_mat(Color(0.24, 0.95, 1.0, 0.88), Color(0.20, 0.94, 1.0), 2.6, true)

	var outer_t := TorusMesh.new()
	outer_t.inner_radius = 0.42
	outer_t.outer_radius = 0.50
	outer_t.rings = 24
	outer_t.ring_segments = 6
	_leesin_outer_ring = _make_mesh_inst(_leesin_root, outer_t, _leesin_gold_mat)

	# Four cardinal martial chevron ticks on outer ring
	var tick_box := BoxMesh.new()
	tick_box.size = Vector3(0.08, 0.04, 0.20)
	for ai in 4:
		var ang: float = float(ai) * (PI * 0.5)
		var pos := Vector3(sin(ang) * 0.54, 0.0, cos(ang) * 0.54)
		_make_mesh_inst(_leesin_outer_ring, tick_box, _leesin_cyan_mat, pos, Vector3(0.0, rad_to_deg(ang), 0.0))

	var inner_t := TorusMesh.new()
	inner_t.inner_radius = 0.25
	inner_t.outer_radius = 0.31
	inner_t.rings = 20
	inner_t.ring_segments = 6
	_leesin_inner_ring = _make_mesh_inst(_leesin_root, inner_t, _leesin_cyan_mat)

	var beam_cyl := CylinderMesh.new()
	beam_cyl.height = 1.35
	beam_cyl.top_radius = 0.035
	beam_cyl.bottom_radius = 0.11
	beam_cyl.radial_segments = 10
	_leesin_beam = _make_mesh_inst(_leesin_root, beam_cyl, _make_unshaded_alpha_mat(Color(0.32, 0.94, 1.0, 0.32), Color(0.25, 0.92, 1.0), 1.8, true), Vector3(0.0, -0.68, 0.0))


func _build_status_pool() -> void:
	# Lost Saga Kneel Stagger golden halo
	_kneel_halo_root = Node3D.new()
	_kneel_halo_root.name = "KneelStunHalo"
	_kneel_halo_root.visible = false
	_kneel_halo_root.position = Vector3(0.0, 1.32, 0.22)
	_local_anchor.add_child(_kneel_halo_root)

	var stun_gold := _make_unshaded_alpha_mat(Color(1.0, 0.90, 0.20, 0.95), Color(1.0, 0.85, 0.12), 2.5, true)
	var halo_ring := TorusMesh.new()
	halo_ring.inner_radius = 0.26
	halo_ring.outer_radius = 0.285
	halo_ring.rings = 20
	halo_ring.ring_segments = 5
	_make_mesh_inst(_kneel_halo_root, halo_ring, _make_unshaded_alpha_mat(Color(1.0, 0.88, 0.25, 0.55), Color(1.0, 0.82, 0.15), 1.8, true))

	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.055
	star_mesh.height = 0.11
	star_mesh.radial_segments = 4
	star_mesh.rings = 3
	_kneel_stars.clear()
	for si in KNEEL_STAR_COUNT:
		var ang: float = float(si) * (TAU / float(KNEEL_STAR_COUNT))
		var star := _make_mesh_inst(_kneel_halo_root, star_mesh, stun_gold, Vector3(cos(ang) * 0.275, 0.0, sin(ang) * 0.275), Vector3(0.0, 0.0, 45.0), Vector3(1.15, 0.65, 1.15))
		_kneel_stars.append(star)

	# Wakeup Invulnerability Cyan Translucent Shimmer Shell
	var shell_mesh := CapsuleMesh.new()
	shell_mesh.radius = 0.44
	shell_mesh.height = 1.44
	shell_mesh.radial_segments = 14
	shell_mesh.rings = 4
	_wakeup_mat = _make_unshaded_alpha_mat(Color(0.28, 0.94, 1.0, 0.24), Color(0.20, 0.90, 1.0), 2.1, true)
	_wakeup_shell = _make_mesh_inst(_local_anchor, shell_mesh, _wakeup_mat, Vector3(0.0, 0.86, 0.0))
	_wakeup_shell.visible = false


func _aim_unit_segment(mi: MeshInstance3D, p0: Vector3, p1: Vector3, radius: float) -> void:
	var diff: Vector3 = p1 - p0
	var seg_len: float = diff.length()
	if seg_len <= 0.001:
		mi.visible = false
		return
	var y_axis: Vector3 = diff / seg_len
	var ref: Vector3 = Vector3.RIGHT if absf(y_axis.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_axis: Vector3 = y_axis.cross(ref).normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	var d_dia: float = radius * 2.0
	mi.basis = Basis(x_axis * d_dia, y_axis * (seg_len * 1.10), z_axis * d_dia)
	mi.position = (p0 + p1) * 0.5
	mi.visible = true


func _aim_tip_node(node: Node3D, tip_pos: Vector3, dir: Vector3, scl: float) -> void:
	var fwd: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var ref: Vector3 = Vector3.RIGHT if absf(fwd.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var right: Vector3 = ref.cross(fwd).normalized()
	var up: Vector3 = fwd.cross(right).normalized()
	node.basis = Basis(right * scl, up * scl, fwd * scl)
	node.position = tip_pos
	node.visible = true


func update_gimmicks(
	delta: float,
	anim_time: float,
	body_transform: Transform3D,
	state: int,
	acc_id: int,
	stance_profile: String,
	attack_phase: String,
	phase_progress: float,
	attack_id: String,
	motion_style: String,
	active_hit_kind: String,
	awakening_form: String,
	awakening_scale: float,
	is_wakeup_invul: bool,
	shoulder_r_local: Vector3,
	shoulder_l_local: Vector3,
	hip_r_local: Vector3,
	head_local: Vector3,
	telemetry: Dictionary
) -> void:
	ensure_built()
	if _local_anchor != null:
		_local_anchor.transform = body_transform

	var in_tree: bool = is_inside_tree()

	# 1. Luffy Elastic Rubber Limbs + Gear-3 Fist + Gear-2 Steam
	_update_luffy_and_gears(
		anim_time,
		state,
		acc_id,
		stance_profile,
		attack_phase,
		phase_progress,
		attack_id,
		motion_style,
		awakening_form,
		awakening_scale,
		shoulder_r_local,
		shoulder_l_local,
		hip_r_local,
		telemetry
	)

	# 2. Zed Living Shadow Clone (world space)
	var zed_timer: float = float(telemetry.get("active_zed_shadow_timer", 0.0))
	if _zed_root != null:
		if zed_timer > 0.0:
			_zed_root.top_level = in_tree
			_zed_root.visible = true
			var zed_pos: Vector3 = telemetry.get("active_zed_shadow_pos", Vector3.ZERO) as Vector3
			var zed_face: Vector3 = telemetry.get("active_zed_shadow_facing", Vector3(0.0, 0.0, 1.0)) as Vector3
			var atk_t: float = float(telemetry.get("active_zed_shadow_attack_timer", 0.0))
			var zed_target_pos: Vector3 = zed_pos + Vector3(0.0, sin(anim_time * 7.5) * 0.03, 0.0)
			var zed_yaw: float = atan2(zed_face.x, zed_face.z) if Vector2(zed_face.x, zed_face.z).length_squared() > 0.0001 else 0.0
			if in_tree:
				_zed_root.global_position = zed_target_pos
				_zed_root.global_rotation = Vector3(0.0, zed_yaw, 0.0)
			else:
				_zed_root.position = zed_target_pos
				_zed_root.rotation = Vector3(0.0, zed_yaw, 0.0)
			var fade_a: float = clampf(zed_timer / 0.32, 0.18, 1.0)
			_zed_body_mat.albedo_color.a = 0.84 * fade_a
			_zed_eye_mat.albedo_color.a = 0.96 * fade_a
			_zed_blade_mat.albedo_color.a = 0.88 * fade_a
			_zed_ring_mat.albedo_color.a = 0.65 * fade_a
			if _zed_ground_ring != null:
				_zed_ground_ring.rotation.y = anim_time * 3.8
			if atk_t > 0.0:
				var slash_p: float = sin(clampf(atk_t * 14.0, 0.0, PI))
				_zed_torso.rotation = Vector3(0.36 * slash_p + 0.18, sin(anim_time * 28.0) * 0.42, 0.0)
				_zed_torso.position.z = 0.18 * slash_p
				_zed_arm_l.rotation = Vector3(-0.55, 0.42, 0.25)
				_zed_arm_r.rotation = Vector3(-0.55, -0.42, -0.25)
				_zed_slash_l.visible = true
				_zed_slash_r.visible = true
				_zed_slash_mat.albedo_color.a = 0.65 * fade_a
			else:
				_zed_torso.rotation = Vector3(0.10, sin(anim_time * 4.0) * 0.08, 0.0)
				_zed_torso.position.z = 0.0
				_zed_arm_l.rotation = Vector3(sin(anim_time * 4.2) * 0.10, 0.0, 0.0)
				_zed_arm_r.rotation = Vector3(-sin(anim_time * 4.2) * 0.10, 0.0, 0.0)
				_zed_slash_l.visible = false
				_zed_slash_r.visible = false
		else:
			_zed_root.visible = false

	# 3. Law Cyan ROOM Dome (world space)
	var room_timer: float = float(telemetry.get("active_law_room_timer", 0.0))
	if _law_root != null:
		if room_timer > 0.0:
			_law_root.top_level = in_tree
			_law_root.visible = true
			var r_pos: Vector3 = telemetry.get("active_law_room_pos", Vector3.ZERO) as Vector3
			var r_rad: float = maxf(float(telemetry.get("active_law_room_radius", 5.2)), 1.0)
			var pop_s: float = clampf(room_timer / 0.24, 0.25, 1.0)
			if in_tree:
				_law_root.global_position = r_pos
				_law_root.global_rotation = Vector3.ZERO
			else:
				_law_root.position = r_pos
				_law_root.rotation = Vector3.ZERO
			_law_root.scale = Vector3.ONE * (r_rad * (0.94 + 0.06 * pop_s))
			_law_ring_mat.albedo_color.a = clampf(room_timer * 3.0, 0.15, 0.78)
			if _law_eq_ring != null:
				_law_eq_ring.rotation.y = anim_time * 1.4
			if _law_meridian_ring != null:
				_law_meridian_ring.rotation.y = -anim_time * 1.9
		else:
			_law_root.visible = false

	# 4. Lee Sin Resonating Strike Sonic Mark (world space)
	var mark_timer: float = float(telemetry.get("active_leesin_mark_timer", 0.0))
	if _leesin_root != null:
		if mark_timer > 0.0:
			_leesin_root.top_level = in_tree
			_leesin_root.visible = true
			var m_pos: Vector3 = telemetry.get("active_leesin_mark_target_pos", Vector3.ZERO) as Vector3
			var bob_y: float = sin(anim_time * 7.2) * 0.08
			var pulse: float = 1.0 + sin(anim_time * 10.0) * 0.08
			var mark_target_pos: Vector3 = m_pos + Vector3(0.0, 2.05 + bob_y, 0.0)
			if in_tree:
				_leesin_root.global_position = mark_target_pos
				_leesin_root.global_rotation = Vector3.ZERO
			else:
				_leesin_root.position = mark_target_pos
				_leesin_root.rotation = Vector3.ZERO
			_leesin_root.scale = Vector3.ONE * pulse
			if _leesin_outer_ring != null:
				_leesin_outer_ring.rotation.y = anim_time * 4.4
			if _leesin_inner_ring != null:
				_leesin_inner_ring.rotation.y = -anim_time * 6.2
				_leesin_inner_ring.rotation.x = sin(anim_time * 3.5) * 0.25
		else:
			_leesin_root.visible = false

	# 5. Lost Saga Kneel Stagger Golden Halo + Wakeup Invulnerability Cyan Shimmer
	var is_kneel: bool = (active_hit_kind == "kneel" or state == 9)
	if _kneel_halo_root != null:
		_kneel_halo_root.visible = is_kneel
		if is_kneel:
			_kneel_halo_root.position = Vector3(head_local.x, clampf(head_local.y + 0.34, 0.96, 1.85), head_local.z)
			_kneel_halo_root.rotation.y = anim_time * 3.8
			for si in _kneel_stars.size():
				var st := _kneel_stars[si]
				st.rotation.y = anim_time * 6.0 + float(si)
				st.position.y = sin(anim_time * 8.0 + float(si) * 2.1) * 0.03

	if _wakeup_shell != null:
		_wakeup_shell.visible = is_wakeup_invul
		if is_wakeup_invul and _wakeup_mat != null:
			var blink_wave: float = 0.5 + 0.5 * sin(anim_time * 24.0)
			_wakeup_mat.albedo_color.a = lerpf(0.08, 0.38, blink_wave)


func _update_luffy_and_gears(
	anim_time: float,
	state: int,
	acc_id: int,
	stance_profile: String,
	attack_phase: String,
	phase_progress: float,
	attack_id: String,
	motion_style: String,
	awakening_form: String,
	awakening_scale: float,
	shoulder_r_local: Vector3,
	shoulder_l_local: Vector3,
	hip_r_local: Vector3,
	telemetry: Dictionary
) -> void:
	var is_luffy: bool = (acc_id == ACCESSORY_RUBBER_FIST or stance_profile == "op_luffy" or awakening_form == "gear5_nika")
	var raw_len: float = float(telemetry.get("active_rubber_stretch_len", 0.0))
	var raw_limb: String = str(telemetry.get("active_rubber_limb", "right_arm"))
	var raw_gear3: bool = bool(telemetry.get("active_gear3_inflate", false))
	var raw_gear2: bool = bool(telemetry.get("active_gear2_steam", false))

	# Fallback drive for standalone showcase / moves when Wave 15A telemetry is 0.0
	var aid: String = attack_id.to_lower()
	var msty: String = motion_style.to_lower()
	if raw_len <= 0.01 and is_luffy and state == 4:
		var is_rubber_move: bool = (
			aid.contains("rubber")
			or aid.contains("gomu")
			or aid.contains("gatling")
			or aid.contains("bazooka")
			or aid.contains("bajrang")
			or aid.contains("gigant")
			or aid.contains("pistol")
			or aid.contains("rifle")
			or aid.contains("whip")
			or msty.contains("rubber")
			or msty.contains("flurry")
			or aid in ["c1", "c2", "c3", "c4", "c5", "x1", "x2", "x3", "d_c", "d_x", "z_c", "z_x", "z_xc", "a_s", "a_b", "a_x", "d_z", "j_z", "charge_break"]
		)
		if is_rubber_move:
			if aid in ["x2", "x3", "charge_break", "z_x", "a_b"] or aid.contains("bajrang") or aid.contains("gigant") or aid.contains("elephant"):
				raw_len = 4.4
				raw_gear3 = true
				raw_limb = "right_arm"
			elif aid in ["c4"] or aid.contains("whip") or aid.contains("axe") or aid.contains("stamp"):
				raw_len = 3.6
				raw_limb = "right_leg"
			elif aid in ["c3", "x1", "z_xc", "a_x"] or aid.contains("gatling") or aid.contains("bazooka") or msty.contains("flurry"):
				raw_len = 3.5
				raw_limb = "both_arms"
			elif aid == "c2":
				raw_len = 3.0
				raw_limb = "left_arm"
			else:
				raw_len = 3.4
				raw_limb = "right_arm"

	# Gear-2 Steam Rings
	var show_steam: bool = raw_gear2 or (is_luffy and (state in [2, 5] or awakening_form == "gear5_nika"))
	if _gear2_root != null:
		_gear2_root.visible = show_steam
		if show_steam:
			for ri in GEAR2_RING_COUNT:
				var ring_mi := _gear2_rings[ri]
				var r_mat := _gear2_mats[ri]
				var phase_t: float = fmod(anim_time * 1.45 + float(ri) * (1.0 / float(GEAR2_RING_COUNT)), 1.0)
				ring_mi.position = Vector3(sin(phase_t * TAU) * 0.04, lerpf(0.24, 1.42, phase_t), cos(phase_t * TAU) * 0.04)
				var r_scl: float = lerpf(0.88, 1.38, phase_t)
				ring_mi.scale = Vector3(r_scl, 1.0, r_scl)
				r_mat.albedo_color.a = clampf(sin(phase_t * PI) * 0.34, 0.0, 0.34)

	# Elastic Stretching Limbs
	if _luffy_root == null:
		return
	if raw_len <= 0.01:
		_luffy_root.visible = false
		return

	_luffy_root.visible = true
	var ph: String = attack_phase.to_lower()
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	var ext_ratio: float = 1.0
	var sag_amp: float = 0.04
	var is_windup: bool = (ph == "windup" or ph == "startup")
	if is_windup:
		# Snap coil pull-back behind shoulder before missile launch!
		ext_ratio = -lerpf(0.14, 0.24, pp)
		sag_amp = 0.02
	elif ph == "recovery":
		# Elastic rubber spring snap-back oscillation into body
		var dec: float = clampf(1.0 - pp * 1.15, 0.0, 1.0)
		var osc: float = exp(-pp * 4.8) * sin(pp * PI * 4.5) * 0.24
		ext_ratio = clampf(dec + osc, -0.10, 1.08)
		sag_amp = 0.14 * dec
	else:
		# Active snap extension with crisp initial overshoot + mid-curve rubber whip sag
		var snap_u: float = clampf(pp / 0.28, 0.0, 1.0)
		var overshoot: float = 1.0 + sin(snap_u * PI) * 0.10
		ext_ratio = lerpf(0.28, 1.0, snap_u) * overshoot
		sag_amp = 0.08 * sin(pp * PI)

	var eff_len: float = raw_len * ext_ratio
	var is_both: bool = (raw_limb == "both_arms")
	var is_leg: bool = (raw_limb == "right_leg")
	var is_left_only: bool = (raw_limb == "left_arm")
	var is_gatling: bool = (aid.contains("gatling") or msty.contains("flurry"))

	var limb_count_active: int = 2 if is_both else 1
	var scl_adj: float = maxf(awakening_scale, 1.0) if awakening_form == "gear5_nika" else 1.0
	var fist_scl: float = (3.00 if raw_gear3 else 1.38) * scl_adj
	var shaft_rad: float = (0.125 if raw_gear3 else (0.088 if is_leg else 0.072)) * scl_adj

	for li in LUFFY_LIMB_COUNT:
		var segs: Array = _limb_segs[li]
		var fist_node := _limb_fists[li]
		var haki_node := _limb_haki_fists[li]
		var foot_node := _limb_feet[li]
		var streak_mi := _limb_streaks[li]

		if li >= limb_count_active:
			for si in LUFFY_SEG_COUNT:
				(segs[si] as MeshInstance3D).visible = false
			fist_node.visible = false
			haki_node.visible = false
			foot_node.visible = false
			streak_mi.visible = false
			continue

		var anchor: Vector3 = shoulder_r_local
		var target_dir := Vector3(0.0, 0.02, 1.0)
		var local_len: float = eff_len
		if is_leg:
			anchor = hip_r_local + Vector3(0.0, 0.0, -0.05)
			target_dir = Vector3(0.04 * sin(anim_time * 8.0), 0.14, 1.0).normalized()
		elif is_left_only or (is_both and li == 1):
			anchor = shoulder_l_local + Vector3(0.0, 0.0, -0.06)
			target_dir = Vector3(-0.08 if is_both else 0.0, 0.02, 1.0).normalized()
		elif is_both and li == 0:
			anchor = shoulder_r_local + Vector3(0.0, 0.0, -0.06)
			target_dir = Vector3(0.08, 0.02, 1.0).normalized()
		else:
			anchor = shoulder_r_local + Vector3(0.0, 0.0, -0.06)

		if is_gatling and not is_windup:
			var punch_osc: float = sin(anim_time * 42.0 + float(li) * PI)
			local_len = eff_len * (0.72 + 0.30 * punch_osc)
			anchor.x += sin(anim_time * 24.0 + float(li) * 1.9) * 0.14
			anchor.y += cos(anim_time * 29.0 + float(li) * 2.3) * 0.12

		var tip_pos: Vector3 = anchor + target_dir * local_len
		# Draw 4 articulated frustum segments with elastic rubber sag & zero telescope steps!
		var prev_p: Vector3 = anchor
		var base_rad: float = shaft_rad * (0.98 if raw_gear3 else 1.10)
		var seg_mesh_res: Mesh = _seg_cyl_gear3 if raw_gear3 else _seg_cyl_normal
		var rad_ratio: float = 1.25 if raw_gear3 else 0.92
		var seg_step_scl: float = 1.0
		for si in LUFFY_SEG_COUNT:
			var u1: float = float(si + 1) / float(LUFFY_SEG_COUNT)
			var mid_arc: float = sin(u1 * PI)
			var next_p: Vector3 = anchor.lerp(tip_pos, u1)
			next_p.y -= sag_amp * mid_arc
			if is_windup:
				next_p.y -= 0.04 * mid_arc
			var seg_mi := segs[si] as MeshInstance3D
			if seg_mi.mesh != seg_mesh_res:
				seg_mi.mesh = seg_mesh_res
			_aim_unit_segment(seg_mi, prev_p, next_p, base_rad * seg_step_scl)
			seg_step_scl *= rad_ratio
			prev_p = next_p

		var end_dir: Vector3 = (target_dir if local_len >= 0.0 else -target_dir).normalized()
		if is_leg:
			fist_node.visible = false
			haki_node.visible = false
			_aim_tip_node(foot_node, tip_pos, end_dir, 1.45 * scl_adj)
		elif raw_gear3:
			fist_node.visible = false
			foot_node.visible = false
			_aim_tip_node(haki_node, tip_pos, end_dir, fist_scl)
		else:
			haki_node.visible = false
			foot_node.visible = false
			_aim_tip_node(fist_node, tip_pos, end_dir, fist_scl)

		# Crisp speed whip accent cone only on fast normal Gomu Pistol
		if not is_windup and not raw_gear3 and ph != "recovery" and local_len > 1.2:
			var cone_p0: Vector3 = anchor.lerp(tip_pos, 0.45)
			var cone_p1: Vector3 = anchor.lerp(tip_pos, 0.90)
			_aim_unit_segment(streak_mi, cone_p0, cone_p1, shaft_rad * 1.25)
		else:
			streak_mi.visible = false
