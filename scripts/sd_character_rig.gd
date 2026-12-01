class_name SDCharacterRig
extends Node3D

# Stylized Anime/GetAmped 3D SD Fighter Rig with Cel-Shading + Ink Outline Shaders!
# Replaces boxy Roblox-style primitives with rounded athletic SD proportions, dynamic step-in combat poses,
# and dedicated head/back/hand attachment sockets for One Piece / Naruto / Admiral accessories.

const TOON_SHADER := preload("res://shaders/toon_character.gdshader")
const OUTLINE_SHADER := preload("res://shaders/toon_outline.gdshader")

var body_pivot: Node3D
var torso_pivot: Node3D
var head_pivot: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_elbow_pivot: Node3D
var right_elbow_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var left_knee_pivot: Node3D
var right_knee_pivot: Node3D
var left_hand_attach: Node3D
var right_hand_attach: Node3D
var accessory_head_attach: Node3D
var accessory_back_attach: Node3D
var style_ornament_root: Node3D
var awakening_rig_root: Node3D

const ATTACK_C3_IDS := ["c4", "c5", "c_chase"]
const ATTACK_UPPER_IDS := ["x1", "x2", "charge_break"]
const ATTACK_KICK_IDS := ["c4", "d_x", "air_c", "air_x", "a_s_yata", "z_dragon_kick", "a_s_leesin_q"]
const ATTACK_KICK_SPECIAL_IDS := ["a_s_yata", "z_dragon_kick"]
const ATTACK_THRUST_IDS := ["a_s_fireball", "a_s_pistol", "a_b_bazooka", "a_s_meigo", "a_b_eruption", "a_b_rasengan", "a_b_chidori", "z_final_spark", "a_b_laser", "a_s_kaido_bolo"]
const SWORD_ARCHETYPES := ["sword", "dual_sword", "heavy"]

var _primary_mat: ShaderMaterial
var _secondary_mat: ShaderMaterial
var _skin_mat: ShaderMaterial
var _hair_mat: ShaderMaterial
var _inner_mat: ShaderMaterial
var _pants_mat: ShaderMaterial
var _glove_mat: ShaderMaterial
var _shoe_mat: ShaderMaterial
var _visor_mat: StandardMaterial3D
var _iris_mat: StandardMaterial3D
var _outline_mat: ShaderMaterial
var _toon_mats: Array[ShaderMaterial] = []

var _anim_time: float = 0.0
var _hit_flash_timer: float = 0.0
var _prev_attack_phase: String = ""
var _prev_state: int = 0
var _awakening_form: String = ""
var _awakening_chains: Array = []
var _awakening_orbiters: Array = []
var _saved_style_id: CharacterStyleData.StyleId = CharacterStyleData.StyleId.BRAWLER
var _saved_style_cfg: Dictionary = {}

func _init() -> void:
	name = "SDCharacterRig"

func build() -> void:
	if body_pivot != null:
		return

	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = OUTLINE_SHADER
	_outline_mat.set_shader_parameter("outline_color", Color(0.03, 0.04, 0.08, 1.0))
	_outline_mat.set_shader_parameter("outline_width", 0.018)

	_primary_mat = _make_toon_mat(Color(0.18, 0.48, 0.96), Color(0.55, 0.85, 1.0))
	_secondary_mat = _make_toon_mat(Color(0.14, 0.16, 0.24), Color(0.45, 0.55, 0.78))
	_skin_mat = _make_toon_mat(Color(0.92, 0.69, 0.54), Color(0.92, 0.62, 0.48))
	_skin_mat.set_shader_parameter("rim_strength", 0.12)
	_hair_mat = _make_toon_mat(Color(0.11, 0.13, 0.20), Color(0.45, 0.58, 0.85))
	_inner_mat = _make_toon_mat(Color(0.94, 0.96, 1.0), Color(0.85, 0.92, 1.0))
	_inner_mat.set_shader_parameter("rim_strength", 0.20)
	_pants_mat = _make_toon_mat(Color(0.15, 0.18, 0.26), Color(0.42, 0.52, 0.72))
	_glove_mat = _make_toon_mat(Color(0.20, 0.22, 0.30), Color(0.55, 0.65, 0.85))
	_shoe_mat = _make_toon_mat(Color(0.20, 0.24, 0.34), Color(0.55, 0.65, 0.85))

	_visor_mat = StandardMaterial3D.new()
	_visor_mat.albedo_color = Color(0.85, 0.96, 1.0)
	_visor_mat.emission_enabled = true
	_visor_mat.emission = Color(0.45, 0.88, 1.0)
	_visor_mat.emission_energy_multiplier = 2.0

	_iris_mat = StandardMaterial3D.new()
	_iris_mat.albedo_color = Color(0.16, 0.58, 0.98)
	_iris_mat.emission_enabled = true
	_iris_mat.emission = Color(0.12, 0.45, 0.88)
	_iris_mat.emission_energy_multiplier = 0.65

	body_pivot = Node3D.new()
	body_pivot.name = "BodyPivot"
	add_child(body_pivot)

	# Layered Heroic Shonen Torso (3.7-head proportion, athletic V-taper)
	torso_pivot = Node3D.new()
	torso_pivot.name = "TorsoPivot"
	torso_pivot.position = Vector3(0.0, 0.78, 0.0)
	body_pivot.add_child(torso_pivot)

	var jacket_core := _add_taper_cyl(torso_pivot, 0.245, 0.165, 0.48, Vector3(0.0, 0.25, 0.0), _primary_mat)
	jacket_core.scale = Vector3(1.06, 1.0, 0.84)
	var shirt_v := _add_taper_cyl(torso_pivot, 0.095, 0.048, 0.40, Vector3(0.0, 0.26, 0.145), _inner_mat)
	shirt_v.scale = Vector3(1.1, 1.0, 0.45)
	for side in [-1.0, 1.0]:
		var lapel := _add_capsule(torso_pivot, 0.032, 0.36, Vector3(side * 0.088, 0.27, 0.175), _secondary_mat)
		lapel.rotation_degrees = Vector3(0.0, 0.0, side * 11.0)
	_add_taper_cyl(torso_pivot, 0.175, 0.205, 0.12, Vector3(0.0, 0.49, -0.015), _secondary_mat)
	_add_taper_cyl(torso_pivot, 0.195, 0.205, 0.10, Vector3(0.0, 0.02, 0.0), _secondary_mat)
	_add_box(torso_pivot, Vector3(0.12, 0.08, 0.05), Vector3(0.0, 0.02, 0.19), _visor_mat)
	_add_taper_cyl(torso_pivot, 0.195, 0.22, 0.13, Vector3(0.0, -0.05, 0.0), _pants_mat)
	for side in [-1.0, 1.0]:
		var hem := _add_capsule(torso_pivot, 0.065, 0.16, Vector3(side * 0.185, 0.01, -0.02), _secondary_mat)
		hem.rotation_degrees = Vector3(0.0, 0.0, -side * 16.0)

	# Sleek Heroic Anime Head (3.7-head proportion + scaled head sockets)
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.51, 0.0)
	torso_pivot.add_child(head_pivot)

	_add_taper_cyl(head_pivot, 0.075, 0.085, 0.11, Vector3(0.0, 0.035, 0.0), _skin_mat)
	var head_sphere := _add_sphere(head_pivot, 0.215, Vector3(0.0, 0.22, 0.0), _skin_mat)
	head_sphere.scale = Vector3(0.94, 1.02, 0.92)
	for side in [-1.0, 1.0]:
		var ear := _add_sphere(head_pivot, 0.036, Vector3(side * 0.20, 0.20, -0.015), _skin_mat)
		ear.scale = Vector3(0.65, 1.05, 0.82)

	# Multi-Layered Swept Anime Hair + Bangs + Sideburns + Spikes
	var hair_cap := _add_sphere(head_pivot, 0.228, Vector3(0.0, 0.275, -0.035), _hair_mat)
	hair_cap.scale = Vector3(1.06, 0.92, 1.08)
	for bang_def in [
		[Vector3(-0.105, 0.345, 0.165), Vector3(122.0, 0.0, -18.0), 0.056, 0.13],
		[Vector3(-0.038, 0.360, 0.174), Vector3(124.0, 0.0, -6.0), 0.062, 0.14],
		[Vector3(0.045, 0.360, 0.174), Vector3(124.0, 0.0, 8.0), 0.060, 0.135],
		[Vector3(0.112, 0.342, 0.160), Vector3(120.0, 0.0, 20.0), 0.054, 0.125],
		[Vector3(0.0, 0.370, 0.158), Vector3(114.0, 0.0, 0.0), 0.070, 0.135],
	]:
		var bang := _add_taper_cyl(head_pivot, 0.006, bang_def[2], bang_def[3], bang_def[0], _hair_mat)
		bang.rotation_degrees = bang_def[1]
	for side in [-1.0, 1.0]:
		var sb := _add_taper_cyl(head_pivot, 0.042, 0.009, 0.145, Vector3(side * 0.180, 0.175, 0.07), _hair_mat)
		sb.rotation_degrees = Vector3(12.0, 0.0, -side * 10.0)
	for sp_def in [
		[Vector3(-0.145, 0.40, 0.045), Vector3(18.0, 0.0, 34.0)],
		[Vector3(0.0, 0.435, 0.03), Vector3(24.0, 0.0, 0.0)],
		[Vector3(0.145, 0.40, 0.045), Vector3(18.0, 0.0, -34.0)],
		[Vector3(0.0, 0.355, -0.20), Vector3(-46.0, 0.0, 0.0)],
	]:
		var tuft := _add_taper_cyl(head_pivot, 0.008, 0.078, 0.185, sp_def[0], _hair_mat)
		tuft.rotation_degrees = sp_def[1]

	# Sharp Shonen Almond Eyes + Determined Lash/Brow + Smirk
	var sclera_mat := StandardMaterial3D.new()
	sclera_mat.albedo_color = Color(0.98, 0.99, 1.0)
	sclera_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.04, 0.05, 0.09)
	pupil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var catch_mat := StandardMaterial3D.new()
	catch_mat.albedo_color = Color.WHITE
	catch_mat.emission_enabled = true
	catch_mat.emission = Color.WHITE
	catch_mat.emission_energy_multiplier = 1.6
	var brow_mat := StandardMaterial3D.new()
	brow_mat.albedo_color = Color(0.07, 0.08, 0.12)
	brow_mat.roughness = 0.8

	for sx in [-0.072, 0.072]:
		var side := signf(sx)
		var sclera := _add_sphere(head_pivot, 0.038, Vector3(sx, 0.205, 0.194), sclera_mat)
		sclera.scale = Vector3(1.18, 0.68, 0.28)
		sclera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var iris := _add_sphere(head_pivot, 0.027, Vector3(sx * 0.96, 0.203, 0.201), _iris_mat)
		iris.scale = Vector3(0.95, 1.00, 0.30)
		iris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pupil := _add_sphere(head_pivot, 0.015, Vector3(sx * 0.96, 0.202, 0.206), pupil_mat)
		pupil.scale = Vector3(0.95, 1.00, 0.32)
		pupil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var catch_dot := _add_sphere(head_pivot, 0.008, Vector3(sx + 0.011, 0.214, 0.210), catch_mat)
		catch_dot.scale = Vector3(1.0, 1.0, 0.5)
		catch_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var brow := _add_capsule(head_pivot, 0.013, 0.092, Vector3(sx, 0.242, 0.198), brow_mat)
		brow.rotation_degrees = Vector3(0.0, 0.0, 90.0 - side * 14.0)
		brow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var smirk := _add_capsule(head_pivot, 0.006, 0.044, Vector3(0.005, 0.125, 0.198), brow_mat)
	smirk.rotation_degrees = Vector3(0.0, 0.0, 84.0)
	smirk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	style_ornament_root = Node3D.new()
	style_ornament_root.name = "StyleOrnaments"
	style_ornament_root.scale = Vector3.ONE * 0.78
	head_pivot.add_child(style_ornament_root)

	accessory_head_attach = Node3D.new()
	accessory_head_attach.name = "AccessoryHeadAttach"
	accessory_head_attach.position = Vector3(0.0, -0.04, 0.0)
	accessory_head_attach.scale = Vector3.ONE * 0.80
	head_pivot.add_child(accessory_head_attach)

	accessory_back_attach = Node3D.new()
	accessory_back_attach.name = "AccessoryBackAttach"
	accessory_back_attach.position = Vector3(0.0, 0.28, -0.19)
	torso_pivot.add_child(accessory_back_attach)

	awakening_rig_root = Node3D.new()
	awakening_rig_root.name = "AwakeningRigRoot"
	awakening_rig_root.position = Vector3(0.0, 0.12, 0.0)
	torso_pivot.add_child(awakening_rig_root)

	# Longer Articulated 2-Bone Martial-Arts Arms (extended reach + bold gloves for clear unarmed visibility)
	left_arm_pivot = Node3D.new()
	left_arm_pivot.name = "LeftArmPivot"
	left_arm_pivot.position = Vector3(-0.31, 0.42, 0.0)
	torso_pivot.add_child(left_arm_pivot)
	_add_sphere(left_arm_pivot, 0.112, Vector3(0.0, 0.02, 0.0), _primary_mat)
	_add_taper_cyl(left_arm_pivot, 0.090, 0.076, 0.20, Vector3(0.0, -0.08, 0.0), _secondary_mat)
	_add_capsule(left_arm_pivot, 0.064, 0.28, Vector3(0.0, -0.14, 0.0), _skin_mat)
	left_elbow_pivot = Node3D.new()
	left_elbow_pivot.name = "LeftElbowPivot"
	left_elbow_pivot.position = Vector3(0.0, -0.27, 0.0)
	left_arm_pivot.add_child(left_elbow_pivot)
	_add_capsule(left_elbow_pivot, 0.060, 0.26, Vector3(0.0, -0.115, 0.0), _skin_mat)
	_add_taper_cyl(left_elbow_pivot, 0.078, 0.068, 0.10, Vector3(0.0, -0.17, 0.0), _secondary_mat)
	var l_glove := _add_sphere(left_elbow_pivot, 0.112, Vector3(0.0, -0.27, 0.02), _glove_mat)
	l_glove.scale = Vector3(1.16, 1.00, 1.24)
	_add_capsule(left_elbow_pivot, 0.030, 0.115, Vector3(0.0, -0.27, 0.09), _inner_mat).rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_add_sphere(left_elbow_pivot, 0.042, Vector3(0.080, -0.25, 0.04), _glove_mat)
	left_hand_attach = Node3D.new()
	left_hand_attach.name = "LeftHandAttach"
	left_hand_attach.position = Vector3(0.0, -0.27, 0.04)
	left_elbow_pivot.add_child(left_hand_attach)

	right_arm_pivot = Node3D.new()
	right_arm_pivot.name = "RightArmPivot"
	right_arm_pivot.position = Vector3(0.31, 0.42, 0.0)
	torso_pivot.add_child(right_arm_pivot)
	_add_sphere(right_arm_pivot, 0.112, Vector3(0.0, 0.02, 0.0), _primary_mat)
	_add_taper_cyl(right_arm_pivot, 0.090, 0.076, 0.20, Vector3(0.0, -0.08, 0.0), _secondary_mat)
	_add_capsule(right_arm_pivot, 0.064, 0.28, Vector3(0.0, -0.14, 0.0), _skin_mat)
	right_elbow_pivot = Node3D.new()
	right_elbow_pivot.name = "RightElbowPivot"
	right_elbow_pivot.position = Vector3(0.0, -0.27, 0.0)
	right_arm_pivot.add_child(right_elbow_pivot)
	_add_capsule(right_elbow_pivot, 0.060, 0.26, Vector3(0.0, -0.115, 0.0), _skin_mat)
	_add_taper_cyl(right_elbow_pivot, 0.078, 0.068, 0.10, Vector3(0.0, -0.17, 0.0), _secondary_mat)
	var r_glove := _add_sphere(right_elbow_pivot, 0.112, Vector3(0.0, -0.27, 0.02), _glove_mat)
	r_glove.scale = Vector3(1.16, 1.00, 1.24)
	_add_capsule(right_elbow_pivot, 0.030, 0.115, Vector3(0.0, -0.27, 0.09), _inner_mat).rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_add_sphere(right_elbow_pivot, 0.042, Vector3(-0.080, -0.25, 0.04), _glove_mat)
	right_hand_attach = Node3D.new()
	right_hand_attach.name = "RightHandAttach"
	right_hand_attach.position = Vector3(0.0, -0.27, 0.04)
	right_elbow_pivot.add_child(right_hand_attach)

	# Longer Articulated 2-Bone Martial-Arts Legs (3.7-head proportion -> ~0.78m hip height)
	left_leg_pivot = Node3D.new()
	left_leg_pivot.name = "LeftLegPivot"
	left_leg_pivot.position = Vector3(-0.13, 0.74, 0.0)
	body_pivot.add_child(left_leg_pivot)
	_add_taper_cyl(left_leg_pivot, 0.115, 0.085, 0.36, Vector3(0.0, -0.17, 0.0), _pants_mat)
	left_knee_pivot = Node3D.new()
	left_knee_pivot.name = "LeftKneePivot"
	left_knee_pivot.position = Vector3(0.0, -0.35, 0.0)
	left_leg_pivot.add_child(left_knee_pivot)
	_add_sphere(left_knee_pivot, 0.056, Vector3(0.0, -0.01, 0.062), _secondary_mat)
	_add_taper_cyl(left_knee_pivot, 0.082, 0.065, 0.33, Vector3(0.0, -0.165, 0.0), _pants_mat)
	_add_taper_cyl(left_knee_pivot, 0.074, 0.074, 0.06, Vector3(0.0, -0.30, 0.0), _inner_mat)
	var lb := _add_capsule(left_knee_pivot, 0.084, 0.25, Vector3(0.0, -0.34, 0.055), _shoe_mat)
	lb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_add_box(left_knee_pivot, Vector3(0.165, 0.040, 0.29), Vector3(0.0, -0.382, 0.055), _inner_mat)
	_add_sphere(left_knee_pivot, 0.066, Vector3(0.0, -0.345, 0.15), _inner_mat).scale = Vector3(1.05, 0.78, 0.75)

	right_leg_pivot = Node3D.new()
	right_leg_pivot.name = "RightLegPivot"
	right_leg_pivot.position = Vector3(0.13, 0.74, 0.0)
	body_pivot.add_child(right_leg_pivot)
	_add_taper_cyl(right_leg_pivot, 0.115, 0.085, 0.36, Vector3(0.0, -0.17, 0.0), _pants_mat)
	right_knee_pivot = Node3D.new()
	right_knee_pivot.name = "RightKneePivot"
	right_knee_pivot.position = Vector3(0.0, -0.35, 0.0)
	right_leg_pivot.add_child(right_knee_pivot)
	_add_sphere(right_knee_pivot, 0.056, Vector3(0.0, -0.01, 0.062), _secondary_mat)
	_add_taper_cyl(right_knee_pivot, 0.082, 0.065, 0.33, Vector3(0.0, -0.165, 0.0), _pants_mat)
	_add_taper_cyl(right_knee_pivot, 0.074, 0.074, 0.06, Vector3(0.0, -0.30, 0.0), _inner_mat)
	var rb := _add_capsule(right_knee_pivot, 0.084, 0.25, Vector3(0.0, -0.34, 0.055), _shoe_mat)
	rb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_add_box(right_knee_pivot, Vector3(0.165, 0.040, 0.29), Vector3(0.0, -0.382, 0.055), _inner_mat)
	_add_sphere(right_knee_pivot, 0.066, Vector3(0.0, -0.345, 0.15), _inner_mat).scale = Vector3(1.05, 0.78, 0.75)

func apply_style_visuals(style_id: CharacterStyleData.StyleId, style_cfg: Dictionary) -> void:
	build()
	_saved_style_id = style_id
	_saved_style_cfg = style_cfg.duplicate()
	var main_col: Color = style_cfg.get("color", Color(0.2, 0.48, 0.96))
	var visor_col: Color = style_cfg.get("visor_color", Color(0.85, 0.94, 1.0))

	_primary_mat.set_shader_parameter("albedo_color", main_col)
	_primary_mat.set_shader_parameter("rim_color", visor_col)
	_secondary_mat.set_shader_parameter("albedo_color", main_col.darkened(0.50))
	_inner_mat.set_shader_parameter("albedo_color", Color(0.95, 0.97, 1.0))
	_visor_mat.albedo_color = visor_col
	_visor_mat.emission = visor_col
	_iris_mat.albedo_color = visor_col
	_iris_mat.emission = visor_col * 0.75

	for c in style_ornament_root.get_children():
		c.queue_free()

	match style_id:
		CharacterStyleData.StyleId.BRAWLER:
			_hair_mat.set_shader_parameter("albedo_color", Color(0.10, 0.12, 0.19))
			_pants_mat.set_shader_parameter("albedo_color", Color(0.14, 0.18, 0.28))
			_glove_mat.set_shader_parameter("albedo_color", Color(0.90, 0.22, 0.20))
			_shoe_mat.set_shader_parameter("albedo_color", Color(0.86, 0.20, 0.22))
			var band_mat := _make_ephemeral_toon(Color(0.95, 0.22, 0.20))
			var band := _add_taper_cyl(style_ornament_root, 0.295, 0.295, 0.075, Vector3(0.0, 0.39, 0.0), band_mat)
			band.scale = Vector3(1.02, 1.0, 1.02)
			for side in [-1.0, 1.0]:
				var tail := _add_taper_cyl(style_ornament_root, 0.045, 0.015, 0.34, Vector3(side * 0.09, 0.29, -0.34), band_mat)
				tail.rotation_degrees = Vector3(-52.0, side * 14.0, side * 18.0)
		CharacterStyleData.StyleId.SPY:
			_hair_mat.set_shader_parameter("albedo_color", Color(0.62, 0.72, 0.88))
			_pants_mat.set_shader_parameter("albedo_color", Color(0.10, 0.12, 0.17))
			_glove_mat.set_shader_parameter("albedo_color", Color(0.16, 0.18, 0.24))
			_shoe_mat.set_shader_parameter("albedo_color", Color(0.75, 0.16, 0.26))
			var scarf_mat := _make_ephemeral_toon(Color(0.92, 0.16, 0.30))
			_add_taper_cyl(style_ornament_root, 0.22, 0.25, 0.10, Vector3(0.0, 0.03, 0.0), scarf_mat)
			var s_tail := _add_taper_cyl(style_ornament_root, 0.07, 0.025, 0.44, Vector3(0.06, -0.06, -0.28), scarf_mat)
			s_tail.rotation_degrees = Vector3(-58.0, 0.0, -12.0)
			var goggle := _add_capsule(style_ornament_root, 0.028, 0.22, Vector3(0.08, 0.255, 0.278), _visor_mat)
			goggle.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		CharacterStyleData.StyleId.ESPER:
			_hair_mat.set_shader_parameter("albedo_color", Color(0.78, 0.68, 0.98))
			_pants_mat.set_shader_parameter("albedo_color", Color(0.16, 0.14, 0.28))
			_glove_mat.set_shader_parameter("albedo_color", Color(0.28, 0.20, 0.48))
			_shoe_mat.set_shader_parameter("albedo_color", Color(0.45, 0.24, 0.82))
			var halo := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.22
			torus.outer_radius = 0.27
			halo.mesh = torus
			halo.position = Vector3(0.0, 0.72, 0.0)
			var hmat := StandardMaterial3D.new()
			hmat.albedo_color = Color(0.88, 0.55, 1.0)
			hmat.emission_enabled = true
			hmat.emission = Color(0.75, 0.32, 1.0)
			hmat.emission_energy_multiplier = 2.4
			halo.material_override = hmat
			style_ornament_root.add_child(halo)
			for side in [-1.0, 1.0]:
				var crys := _add_taper_cyl(style_ornament_root, 0.005, 0.045, 0.18, Vector3(side * 0.36, 0.42, -0.06), hmat)
				crys.rotation_degrees = Vector3(0.0, 0.0, -side * 16.0)
		CharacterStyleData.StyleId.WIND_SAMURAI:
			_hair_mat.set_shader_parameter("albedo_color", Color(0.10, 0.14, 0.22))
			_pants_mat.set_shader_parameter("albedo_color", Color(0.10, 0.16, 0.22))
			_glove_mat.set_shader_parameter("albedo_color", Color(0.14, 0.28, 0.36))
			_shoe_mat.set_shader_parameter("albedo_color", Color(0.16, 0.48, 0.60))
			var hair_mat := _make_ephemeral_toon(Color(0.12, 0.16, 0.24))
			var pony := _add_taper_cyl(style_ornament_root, 0.015, 0.072, 0.34, Vector3(0.0, 0.30, -0.34), hair_mat)
			pony.rotation_degrees = Vector3(-118.0, 0.0, 0.0)
			var obi_mat := _make_ephemeral_toon(Color(0.95, 0.78, 0.22))
			_add_taper_cyl(style_ornament_root, 0.23, 0.23, 0.06, Vector3(0.0, 0.39, 0.0), obi_mat)
		_:
			_hair_mat.set_shader_parameter("albedo_color", Color(0.16, 0.08, 0.12))
			_pants_mat.set_shader_parameter("albedo_color", Color(0.16, 0.12, 0.16))
			_glove_mat.set_shader_parameter("albedo_color", Color(0.75, 0.18, 0.20))
			_shoe_mat.set_shader_parameter("albedo_color", Color(0.82, 0.22, 0.22))
			var crest_mat := _make_ephemeral_toon(Color(1.0, 0.80, 0.20))
			_add_taper_cyl(style_ornament_root, 0.295, 0.295, 0.07, Vector3(0.0, 0.39, 0.0), crest_mat)
	_disable_shadows_recursive(style_ornament_root)

func trigger_hit_flash(duration: float = 0.09) -> void:
	_hit_flash_timer = duration
	_apply_flash_state(true)

func set_frozen(active: bool) -> void:
	for m in _toon_mats:
		m.set_shader_parameter("freeze_amount", 1.0 if active else 0.0)

func set_invincible_alpha(alpha: float) -> void:
	for m in _toon_mats:
		m.set_shader_parameter("alpha_val", alpha)

func update_pose(
	delta: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String = "fist",
	phase_progress: float = 0.0
) -> void:
	if body_pivot == null:
		return
	_anim_time += delta

	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			_apply_flash_state(false)

	var target_body_pos := Vector3.ZERO
	var target_body_rot := Vector3.ZERO
	var target_body_scale := Vector3.ONE
	var target_torso_rot := Vector3.ZERO
	var target_head_rot := Vector3.ZERO
	var l_arm := Vector3(-0.35, 0.0, 0.14)
	var r_arm := Vector3(-0.35, 0.0, -0.14)
	var l_elbow := Vector3(-1.35, 0.0, 0.0)
	var r_elbow := Vector3(-1.35, 0.0, 0.0)
	var l_leg := Vector3.ZERO
	var r_leg := Vector3.ZERO
	var l_knee := Vector3(0.28, 0.0, 0.0)
	var r_knee := Vector3(0.28, 0.0, 0.0)
	var l_hand_rot := Vector3.ZERO
	var r_hand_rot := Vector3.ZERO
	var l_arm_scale := Vector3.ONE
	var r_arm_scale := Vector3.ONE
	var blend_spd := 24.0
	var instant_snap := false

	match state:
		0: # IDLE (athletic lowered stance + real guard/weapon pose!)
			var bob := sin(_anim_time * 5.6)
			target_body_pos.y = -0.05 + bob * 0.025
			l_leg = Vector3(-0.24, 0.0, 0.12)
			r_leg = Vector3(0.22, 0.0, -0.12)
			l_knee = Vector3(0.34, 0.0, 0.0)
			r_knee = Vector3(0.34, 0.0, 0.0)
			if weapon_archetype == "sword":
				target_torso_rot.y = 0.34
				r_arm = Vector3(-0.65, -0.18, -0.18)
				r_elbow = Vector3(-0.95, 0.0, 0.0)
				r_hand_rot = Vector3(1.18, 0.0, 0.0)
				l_arm = Vector3(-0.55, 0.45, 0.22)
				l_elbow = Vector3(-1.35, 0.0, 0.0)
			elif weapon_archetype == "dual_sword":
				target_torso_rot.y = 0.18
				l_arm = Vector3(-0.45, 0.25, 0.34)
				r_arm = Vector3(-0.55, -0.25, -0.34)
				l_elbow = Vector3(-0.85, 0.0, 0.0)
				r_elbow = Vector3(-0.85, 0.0, 0.0)
				l_hand_rot = Vector3(1.05, 0.0, 0.0)
				r_hand_rot = Vector3(1.05, 0.0, 0.0)
			elif weapon_archetype == "heavy":
				target_torso_rot.y = 0.24
				r_arm = Vector3(-0.45, -0.25, -0.35)
				r_elbow = Vector3(-0.95, 0.0, 0.0)
				r_hand_rot = Vector3(1.05, 0.0, 0.0)
				l_arm = Vector3(-0.85, 0.45, 0.25)
				l_elbow = Vector3(-1.45, 0.0, 0.0)
			else:
				target_torso_rot.y = 0.36 + sin(_anim_time * 2.8) * 0.05
				l_arm = Vector3(-0.78 + bob * 0.05, 0.32, 0.18)
				l_elbow = Vector3(-1.58, 0.0, 0.0)
				r_arm = Vector3(-0.68 - bob * 0.05, -0.28, -0.16)
				r_elbow = Vector3(-1.72, 0.0, 0.0)
		1: # MOVE
			if not is_on_floor:
				target_body_rot.x = 0.14
				l_arm = Vector3(-1.05, 0.0, 0.42)
				r_arm = Vector3(-1.05, 0.0, -0.42)
				l_elbow = Vector3(-1.25, 0.0, 0.0)
				r_elbow = Vector3(-1.25, 0.0, 0.0)
				l_leg = Vector3(-0.68, 0.0, 0.08)
				r_leg = Vector3(0.25, 0.0, -0.08)
				l_knee = Vector3(1.25, 0.0, 0.0)
				r_knee = Vector3(0.65, 0.0, 0.0)
			else:
				var s := sin(_anim_time * 13.5) * clampf(move_speed_ratio, 0.45, 1.25)
				target_body_pos.y = -0.05 + absf(s) * 0.06
				target_body_rot.x = 0.22
				target_torso_rot.y = -s * 0.18
				l_elbow = Vector3(-1.45, 0.0, 0.0)
				r_elbow = Vector3(-1.45, 0.0, 0.0)
				l_arm = Vector3(-0.25 - s * 0.58, 0.0, 0.12)
				r_arm = Vector3(-0.25 + s * 0.58, 0.0, -0.12)
				if weapon_archetype in ["sword", "heavy"]:
					r_arm = Vector3(0.35, -0.15, -0.25)
					r_elbow = Vector3(-0.55, 0.0, 0.0)
					r_hand_rot = Vector3(-1.55, 0.0, 0.0)
				elif weapon_archetype == "dual_sword":
					l_arm = Vector3(0.25, 0.15, 0.28)
					r_arm = Vector3(0.25, -0.15, -0.28)
					l_elbow = Vector3(-0.55, 0.0, 0.0)
					r_elbow = Vector3(-0.55, 0.0, 0.0)
					l_hand_rot = Vector3(-1.55, 0.0, 0.0)
					r_hand_rot = Vector3(-1.55, 0.0, 0.0)
				l_leg = Vector3(s * 0.90, 0.0, 0.0)
				r_leg = Vector3(-s * 0.90, 0.0, 0.0)
				l_knee = Vector3(clampf(0.35 + maxf(0.0, s) * 1.15, 0.20, 1.45), 0.0, 0.0)
				r_knee = Vector3(clampf(0.35 + maxf(0.0, -s) * 1.15, 0.20, 1.45), 0.0, 0.0)
		2, 5: # DASH or CHASE_DASH (Anime Naruto sprint lean!)
			var ds := sin(_anim_time * 24.0)
			target_body_pos.y = 0.03 + absf(ds) * 0.07
			target_body_rot.x = 0.52
			target_head_rot.x = -0.40
			l_arm = Vector3(1.10, 0.0, 0.24)
			r_arm = Vector3(1.10, 0.0, -0.24)
			l_elbow = Vector3(-0.35, 0.0, 0.0)
			r_elbow = Vector3(-0.35, 0.0, 0.0)
			r_hand_rot = Vector3(-1.45, 0.0, 0.0)
			l_hand_rot = Vector3(-1.45, 0.0, 0.0)
			l_leg = Vector3(ds * 1.05, 0.0, 0.0)
			r_leg = Vector3(-ds * 1.05, 0.0, 0.0)
			l_knee = Vector3(clampf(0.35 + maxf(0.0, ds) * 1.15, 0.25, 1.45), 0.0, 0.0)
			r_knee = Vector3(clampf(0.35 + maxf(0.0, -ds) * 1.15, 0.25, 1.45), 0.0, 0.0)
		3: # BRAKE
			target_body_pos.y = -0.10
			target_body_rot.x = -0.32
			l_arm = Vector3(-0.9, 0.0, 0.45)
			r_arm = Vector3(-0.9, 0.0, -0.45)
			l_elbow = Vector3(-1.3, 0.0, 0.0)
			r_elbow = Vector3(-1.3, 0.0, 0.0)
			l_leg = Vector3(-0.65, 0.0, 0.0)
			r_leg = Vector3(0.45, 0.0, 0.0)
			l_knee = Vector3(0.65, 0.0, 0.0)
			r_knee = Vector3(0.45, 0.0, 0.0)
		8: # GUARD (crossed-forearm tight X-block)
			target_body_pos.y = -0.12
			target_body_rot.x = -0.08
			l_arm = Vector3(-1.10, 0.65, 0.18)
			r_arm = Vector3(-1.10, -0.65, -0.18)
			l_elbow = Vector3(-1.55, 0.0, 0.0)
			r_elbow = Vector3(-1.55, 0.0, 0.0)
			l_leg = Vector3(-0.28, 0.0, 0.12)
			r_leg = Vector3(0.28, 0.0, -0.12)
			l_knee = Vector3(0.55, 0.0, 0.0)
			r_knee = Vector3(0.55, 0.0, 0.0)
		9: # STUNNED
			var shake := sin(_anim_time * 36.0) * 0.14
			target_body_rot = Vector3(-0.46, 0.0, shake)
			target_head_rot.x = -0.35
			l_arm = Vector3(-0.4, 0.0, 0.72)
			r_arm = Vector3(-0.4, 0.0, -0.72)
			l_elbow = Vector3(-0.75, 0.0, 0.0)
			r_elbow = Vector3(-0.75, 0.0, 0.0)
			l_leg = Vector3(-0.35, 0.0, 0.15)
			r_leg = Vector3(0.25, 0.0, -0.15)
			l_knee = Vector3(0.45, 0.0, 0.0)
			r_knee = Vector3(0.35, 0.0, 0.0)
		10: # DOWNED
			target_body_pos = Vector3(0.0, -0.48, 0.0)
			target_body_rot = Vector3(-1.48, 0.0, 0.0)
			l_arm = Vector3(-0.2, 0.0, 0.65)
			r_arm = Vector3(-0.2, 0.0, -0.65)
			l_elbow = Vector3(-0.3, 0.0, 0.0)
			r_elbow = Vector3(-0.3, 0.0, 0.0)
			l_knee = Vector3(0.15, 0.0, 0.0)
			r_knee = Vector3(0.15, 0.0, 0.0)
		11: # CHARGING
			var vib := sin(_anim_time * 42.0) * 0.05
			target_body_pos = Vector3(vib, -0.18, 0.0)
			target_body_rot.x = 0.25
			target_body_scale = Vector3(1.10, 0.88, 1.10)
			target_torso_rot.y = -0.75
			r_arm = Vector3(0.25, -0.25, -0.25)
			r_elbow = Vector3(-1.60, 0.0, 0.0)
			l_arm = Vector3(-0.95, 0.45, 0.25)
			l_elbow = Vector3(-1.45, 0.0, 0.0)
			l_knee = Vector3(0.85, 0.0, 0.0)
			r_knee = Vector3(0.85, 0.0, 0.0)
		12: # GRAB_HOLD
			target_body_pos.y = -0.05
			l_arm = Vector3(-2.55, 0.0, 0.22)
			r_arm = Vector3(-2.55, 0.0, -0.22)
			l_elbow = Vector3(-0.45, 0.0, 0.0)
			r_elbow = Vector3(-0.45, 0.0, 0.0)
		6: # THROW_WINDUP
			target_torso_rot.y = -0.8
			r_arm = Vector3(-2.2, -0.2, -0.3)
			l_arm = Vector3(-0.9, 0.4, 0.2)
			r_elbow = Vector3(-0.9, 0.0, 0.0)
			l_elbow = Vector3(-1.4, 0.0, 0.0)
		7: # THROW_RECOVERY
			target_torso_rot.y = 0.72
			target_body_rot.x = 0.26
			r_arm = Vector3(-1.1, 0.4, -0.1)
			r_elbow = Vector3(-0.2, 0.0, 0.0)
		14: # WAKEUP_ROLL
			target_body_pos.y = -0.24
			target_body_rot.x = 1.25
			target_body_scale = Vector3(1.08, 0.82, 1.08)
			l_arm = Vector3(-1.15, 0.3, 0.3)
			r_arm = Vector3(-1.15, -0.3, -0.3)
			l_elbow = Vector3(-1.55, 0.0, 0.0)
			r_elbow = Vector3(-1.55, 0.0, 0.0)
			l_leg = Vector3(-0.9, 0.0, 0.0)
			r_leg = Vector3(-0.9, 0.0, 0.0)
			l_knee = Vector3(1.45, 0.0, 0.0)
			r_knee = Vector3(1.45, 0.0, 0.0)
		15: # AIMING
			var breathe := sin(_anim_time * 9.0) * 0.025
			target_body_pos.y = -0.11 + breathe
			target_body_rot.x = 0.14
			target_torso_rot.y = 0.38
			target_head_rot.y = -0.32
			r_arm = Vector3(-1.35, 0.08, -0.05)
			r_elbow = Vector3(-0.35, 0.0, 0.0)
			r_hand_rot = Vector3(-0.30, 0.0, 0.0)
			l_arm = Vector3(-0.95, 0.55, 0.20)
			l_elbow = Vector3(-1.55, 0.0, 0.0)
			l_leg = Vector3(-0.32, 0.0, 0.14)
			r_leg = Vector3(0.32, 0.0, -0.14)
			l_knee = Vector3(0.52, 0.0, 0.0)
			r_knee = Vector3(0.52, 0.0, 0.0)
		4: # ATTACK — Real Fighting-Game Anticipation -> 1-Frame Ballistic Snap -> Apex Pose Hold -> Crisp Recovery!
			blend_spd = 42.0
			var is_c1 := (attack_id == "c1" or attack_id == "d_c")
			var is_c2 := (attack_id == "c2" or attack_id.ends_with("2"))
			var is_flurry := (attack_id == "c3")
			var is_c3 := (attack_id in ATTACK_C3_IDS)
			var is_upper := (attack_id in ATTACK_UPPER_IDS)
			var is_kick := (weapon_archetype == "fist" and (attack_id in ATTACK_KICK_IDS)) or attack_id in ATTACK_KICK_SPECIAL_IDS
			var is_thrust := attack_id in ATTACK_THRUST_IDS
			var is_sword_move := (weapon_archetype in SWORD_ARCHETYPES) and not is_kick and not is_thrust
			var is_counter := attack_id == "guard_counter"

			if attack_phase == "windup":
				# Tight Coiled Martial-Arts Anticipation (NO bird wings!)
				target_body_pos.y = -0.14
				target_body_scale = Vector3(1.08, 0.90, 1.06)
				l_knee = Vector3(0.58, 0.0, 0.0)
				r_knee = Vector3(0.58, 0.0, 0.0)
				l_leg = Vector3(-0.35, 0.0, 0.10)
				r_leg = Vector3(0.35, 0.0, -0.10)
				if is_upper:
					target_body_pos.y = -0.22
					l_knee = Vector3(0.92, 0.0, 0.0)
					r_knee = Vector3(0.92, 0.0, 0.0)
					target_torso_rot.y = -0.75
					r_arm = Vector3(0.25, -0.15, -0.22)
					r_elbow = Vector3(-1.55, 0.0, 0.0)
					l_arm = Vector3(-0.90, 0.35, 0.18)
					l_elbow = Vector3(-1.45, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(1.15, 0.0, 0.0)
				elif is_sword_move:
					if is_c2:
						target_torso_rot.y = 0.85
						r_arm = Vector3(-1.15, 1.05, 0.0)
						r_elbow = Vector3(-0.55, 0.0, 0.0)
					else:
						target_torso_rot.y = -0.85
						r_arm = Vector3(-1.15, -1.05, 0.0)
						r_elbow = Vector3(-0.45, 0.0, 0.0)
					r_hand_rot = Vector3(1.25, 0.0, 0.0)
					if weapon_archetype == "dual_sword":
						l_arm = Vector3(-1.15, 1.05, 0.0)
						l_elbow = Vector3(-0.55, 0.0, 0.0)
						l_hand_rot = Vector3(1.25, 0.0, 0.0)
					else:
						l_arm = Vector3(-0.65, 0.45, 0.22)
						l_elbow = Vector3(-1.45, 0.0, 0.0)
				elif is_kick:
					target_torso_rot.y = -0.65
					r_leg = Vector3(-0.95, 0.0, -0.25)
					r_knee = Vector3(1.55, 0.0, 0.0)
					l_knee = Vector3(0.55, 0.0, 0.0)
					l_arm = Vector3(-0.85, 0.42, 0.22)
					r_arm = Vector3(-0.65, -0.35, -0.20)
					l_elbow = Vector3(-1.65, 0.0, 0.0)
					r_elbow = Vector3(-1.65, 0.0, 0.0)
				elif is_c2 or is_thrust:
					target_torso_rot.y = -0.72
					r_arm = Vector3(-0.30, -0.20, -0.18)
					r_elbow = Vector3(-1.78, 0.0, 0.0)
					l_arm = Vector3(-0.95, 0.30, 0.12)
					l_elbow = Vector3(-1.35, 0.0, 0.0)
				else: # c1 left jab prep
					target_torso_rot.y = 0.58
					l_arm = Vector3(-0.35, 0.22, 0.16)
					l_elbow = Vector3(-1.78, 0.0, 0.0)
					r_arm = Vector3(-0.85, -0.28, -0.14)
					r_elbow = Vector3(-1.68, 0.0, 0.0)
			elif attack_phase == "active":
				# 1-Frame Ballistic Snap + Locked Apex Impact Pose Hold!
				if _prev_attack_phase != "active" or phase_progress < 0.22:
					instant_snap = true
				blend_spd = 30.0
				if is_counter:
					target_body_scale = Vector3(1.16, 0.92, 1.16)
					l_arm = Vector3(-1.55, 0.0, 1.15)
					r_arm = Vector3(-1.55, 0.0, -1.15)
					l_elbow = Vector3(-0.15, 0.0, 0.0)
					r_elbow = Vector3(-0.15, 0.0, 0.0)
					l_knee = Vector3(0.45, 0.0, 0.0)
					r_knee = Vector3(0.45, 0.0, 0.0)
				elif is_upper:
					target_body_pos.y = 0.26
					target_body_rot.x = -0.20
					target_torso_rot.y = 0.72
					target_body_scale = Vector3(0.92, 1.14, 0.94)
					r_arm = Vector3(-2.78, 0.12, -0.10)
					r_elbow = Vector3(-0.12, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(1.05, 0.0, 0.0)
					if phase_progress < 0.35:
						r_arm_scale = Vector3(0.92, 1.22, 0.92)
					l_arm = Vector3(0.35, 0.20, 0.25)
					l_elbow = Vector3(-1.45, 0.0, 0.0)
					r_leg = Vector3(-1.15, 0.0, -0.06)
					r_knee = Vector3(1.38, 0.0, 0.0)
					l_leg = Vector3(0.35, 0.0, 0.08)
					l_knee = Vector3(0.18, 0.0, 0.0)
				elif is_kick:
					target_body_pos.y = 0.08
					target_body_rot = Vector3(-0.18 if attack_id != "air_x" else 0.52, 0.0, 0.36)
					target_torso_rot.y = 1.05
					target_body_scale = Vector3(1.04, 0.96, 1.10)
					r_leg = Vector3(-1.58, 0.0, -0.52)
					r_knee = Vector3(0.06, 0.0, 0.0)
					l_leg = Vector3(0.18, 0.0, 0.10)
					l_knee = Vector3(0.32, 0.0, 0.0)
					l_arm = Vector3(-0.85, 0.45, 0.22)
					l_elbow = Vector3(-1.65, 0.0, 0.0)
					r_arm = Vector3(-0.45, -0.35, -0.25)
					r_elbow = Vector3(-1.60, 0.0, 0.0)
				elif is_sword_move:
					# Real Horizontal / Reverse Blade Cleave IN FRONT OF CHARACTER!
					target_body_pos = Vector3(0.0, -0.06, 0.18)
					target_body_rot.x = 0.22
					l_leg = Vector3(-0.45, 0.0, 0.08)
					l_knee = Vector3(0.48, 0.0, 0.0)
					r_leg = Vector3(0.42, 0.0, -0.08)
					r_knee = Vector3(0.38, 0.0, 0.0)
					r_hand_rot = Vector3(1.32, 0.0, 0.0)
					r_elbow = Vector3(-0.12, 0.0, 0.0)
					if is_c2:
						target_torso_rot.y = -0.62
						r_arm = Vector3(-1.45, -0.45, 0.0)
					else:
						target_torso_rot.y = 0.58
						r_arm = Vector3(-1.45, 0.45, 0.0)
					if phase_progress < 0.35:
						r_arm_scale = Vector3(0.92, 1.20, 0.92)
					if weapon_archetype == "dual_sword":
						l_arm = Vector3(-1.45, -0.72, 0.0)
						l_elbow = Vector3(-0.12, 0.0, 0.0)
						l_hand_rot = Vector3(1.32, 0.0, 0.0)
					else:
						l_arm = Vector3(0.35, 0.35, 0.25)
						l_elbow = Vector3(-1.45, 0.0, 0.0)
				elif is_thrust:
					target_body_pos = Vector3(0.0, -0.06, 0.22)
					target_body_rot.x = 0.24
					target_torso_rot.y = -0.82
					r_arm = Vector3(-1.58, 0.14, -0.02)
					r_elbow = Vector3(-0.05, 0.0, 0.0)
					l_arm = Vector3(0.35, 0.25, 0.20)
					l_elbow = Vector3(-1.55, 0.0, 0.0)
					if attack_id in ["a_b_bazooka", "z_final_spark", "a_s_kaido_bolo"]:
						target_torso_rot.y = 0.0
						l_arm = Vector3(-1.58, -0.12, 0.02)
						l_elbow = Vector3(-0.05, 0.0, 0.0)
					l_leg = Vector3(-0.48, 0.0, 0.08)
					l_knee = Vector3(0.48, 0.0, 0.0)
					r_leg = Vector3(0.45, 0.0, -0.08)
					r_knee = Vector3(0.25, 0.0, 0.0)
				elif is_flurry and not is_sword_move:
					# High-speed alternating dual-fist flurry pose!
					var fl := sin(_anim_time * 52.0)
					target_body_pos = Vector3(0.0, -0.04, 0.24)
					target_body_rot.x = 0.28
					target_torso_rot.y = fl * 0.65
					l_arm = Vector3(-1.62 + fl * 0.25, -0.12, 0.06)
					r_arm = Vector3(-1.62 - fl * 0.25, 0.12, -0.06)
					l_elbow = Vector3(lerpf(-1.55, -0.06, maxf(0.0, fl)), 0.0, 0.0)
					r_elbow = Vector3(lerpf(-1.55, -0.06, maxf(0.0, -fl)), 0.0, 0.0)
					l_arm_scale = Vector3(0.95, 1.44 if fl > 0.0 else 1.0, 0.95)
					r_arm_scale = Vector3(0.95, 1.44 if fl <= 0.0 else 1.0, 0.95)
				elif is_c2:
					# Snapped Right Cross / Finisher Blow!
					target_body_pos = Vector3(0.0, -0.06, 0.24)
					target_body_rot.x = 0.28
					target_torso_rot.y = -0.92
					target_body_scale = Vector3(0.95, 1.02, 1.12)
					r_arm = Vector3(-1.62, 0.16, -0.04)
					r_elbow = Vector3(-0.04, 0.0, 0.0)
					if phase_progress < 0.55:
						r_arm_scale = Vector3(0.96, 1.52, 0.96)
					l_arm = Vector3(-0.78, 0.42, 0.18)
					l_elbow = Vector3(-1.72, 0.0, 0.0)
					l_leg = Vector3(-0.48, 0.0, 0.08)
					l_knee = Vector3(0.48, 0.0, 0.0)
					r_leg = Vector3(0.45, 0.0, -0.08)
					r_knee = Vector3(0.25, 0.0, 0.0)
				else:
					# Snapped Left Jab / Haymaker Punch (c1 / c5 / default fist)!
					target_body_pos = Vector3(0.0, -0.05, 0.22)
					target_body_rot.x = 0.26
					target_torso_rot.y = 0.86
					target_body_scale = Vector3(0.95, 1.02, 1.10)
					l_arm = Vector3(-1.62, -0.16, 0.04)
					l_elbow = Vector3(-0.04, 0.0, 0.0)
					if phase_progress < 0.55:
						l_arm_scale = Vector3(0.96, 1.52, 0.96)
					r_arm = Vector3(-0.78, -0.42, -0.18)
					r_elbow = Vector3(-1.72, 0.0, 0.0)
					if is_c3:
						target_torso_rot.y = -0.96
						r_arm = Vector3(-1.62, 0.14, -0.04)
						r_elbow = Vector3(-0.04, 0.0, 0.0)
						r_arm_scale = Vector3(0.98, 1.58, 0.98)
						l_arm = Vector3(-0.65, 0.42, 0.20)
						l_arm_scale = Vector3.ONE
					l_leg = Vector3(-0.45, 0.0, 0.08)
					l_knee = Vector3(0.46, 0.0, 0.0)
					r_leg = Vector3(0.42, 0.0, -0.08)
					r_knee = Vector3(0.25, 0.0, 0.0)
					if attack_id in ["z_flame", "z_gatling"]:
						var flurry := sin(_anim_time * 48.0)
						target_torso_rot.y = flurry * 0.45
						l_arm = Vector3(-1.55 + flurry * 0.22, 0.0, 0.08)
						r_arm = Vector3(-1.55 - flurry * 0.22, 0.0, -0.08)
						l_elbow = Vector3(lerpf(-1.55, -0.08, maxf(0.0, flurry)), 0.0, 0.0)
						r_elbow = Vector3(lerpf(-1.55, -0.08, maxf(0.0, -flurry)), 0.0, 0.0)
			else: # recovery
				blend_spd = 18.0
				var rec := clampf(phase_progress if phase_progress > 0.0 else attack_progress, 0.0, 1.0)
				target_torso_rot.y = lerpf(0.42, 0.28, rec)
				target_body_pos.y = lerpf(-0.08, -0.05, rec)
				l_arm = Vector3(-0.82, 0.32, 0.18)
				r_arm = Vector3(-0.72, -0.28, -0.16)
				l_elbow = Vector3(-1.52, 0.0, 0.0)
				r_elbow = Vector3(-1.60, 0.0, 0.0)
				l_knee = Vector3(0.36, 0.0, 0.0)
				r_knee = Vector3(0.36, 0.0, 0.0)
				if weapon_archetype in ["sword", "dual_sword", "heavy"]:
					r_elbow = Vector3(-1.35, 0.0, 0.0)
					r_hand_rot = Vector3(lerpf(1.45, 1.18, rec), 0.0, 0.0)
					if weapon_archetype == "dual_sword":
						l_elbow = Vector3(-1.35, 0.0, 0.0)
						l_hand_rot = Vector3(lerpf(1.45, 1.05, rec), 0.0, 0.0)

	if _awakening_form == "kaido_dragon":
		# Hell Kite / Azure Dragon continuous Homuragumo flame-cloud hover & aggressive dragon head lunge!
		target_body_pos.y += 0.42 + sin(_anim_time * 3.4) * 0.08
		if state == 4:
			target_body_rot.x += 0.18

	var blend := 0.88 if instant_snap else clampf(delta * blend_spd, 0.0, 1.0)
	body_pivot.position = body_pivot.position.lerp(target_body_pos, blend)
	body_pivot.rotation = body_pivot.rotation.lerp(target_body_rot, blend)
	body_pivot.scale = body_pivot.scale.lerp(target_body_scale, blend)
	torso_pivot.rotation = torso_pivot.rotation.lerp(target_torso_rot, blend)
	head_pivot.rotation = head_pivot.rotation.lerp(target_head_rot, blend)
	left_arm_pivot.rotation = left_arm_pivot.rotation.lerp(l_arm, blend)
	right_arm_pivot.rotation = right_arm_pivot.rotation.lerp(r_arm, blend)
	left_arm_pivot.scale = left_arm_pivot.scale.lerp(l_arm_scale, blend)
	right_arm_pivot.scale = right_arm_pivot.scale.lerp(r_arm_scale, blend)
	if left_elbow_pivot:
		left_elbow_pivot.rotation = left_elbow_pivot.rotation.lerp(l_elbow, blend)
	if right_elbow_pivot:
		right_elbow_pivot.rotation = right_elbow_pivot.rotation.lerp(r_elbow, blend)
	left_leg_pivot.rotation = left_leg_pivot.rotation.lerp(l_leg, blend)
	right_leg_pivot.rotation = right_leg_pivot.rotation.lerp(r_leg, blend)
	if left_knee_pivot:
		left_knee_pivot.rotation = left_knee_pivot.rotation.lerp(l_knee, blend)
	if right_knee_pivot:
		right_knee_pivot.rotation = right_knee_pivot.rotation.lerp(r_knee, blend)
	if left_hand_attach:
		left_hand_attach.rotation = left_hand_attach.rotation.lerp(l_hand_rot, blend)
	if right_hand_attach:
		right_hand_attach.rotation = right_hand_attach.rotation.lerp(r_hand_rot, blend)

	_prev_attack_phase = attack_phase
	_prev_state = state

	# Animate articulated Awakening transformation limbs/chains & orbiting aura parts
	for ch in _awakening_chains:
		var nodes: Array = ch["nodes"]
		var base_rots: Array = ch["base_rots"]
		var ph: float = float(ch["phase"])
		var amp: float = float(ch["amp"])
		var spd: float = float(ch["speed"])
		for si in nodes.size():
			var seg := nodes[si] as Node3D
			if is_instance_valid(seg):
				var br: Vector3 = base_rots[si]
				var sway := sin(_anim_time * spd + ph - float(si) * 0.85) * amp
				seg.rotation = Vector3(br.x + sway * 0.45, br.y + sway, br.z + sway * 0.25)
	for orb_idx in _awakening_orbiters.size():
		var orb := _awakening_orbiters[orb_idx] as Node3D
		if is_instance_valid(orb):
			if orb.has_meta("orbit_spin"):
				orb.rotation.z += delta * float(orb.get_meta("orbit_spin"))
			if orb.has_meta("hover_y"):
				var by := float(orb.get_meta("hover_y"))
				orb.position.y = by + sin(_anim_time * 4.2 + float(orb_idx) * 1.1) * 0.045

func _make_emissive_awakening_mat(col: Color, alpha: float = 0.88, energy: float = 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func set_awakening_form(form_id: String, accent_col: Color = Color(1.0, 0.55, 0.1)) -> void:
	build()
	_awakening_form = form_id
	_awakening_chains.clear()
	_awakening_orbiters.clear()
	if awakening_rig_root:
		for c in awakening_rig_root.get_children():
			c.queue_free()

	if form_id == "":
		if not _saved_style_cfg.is_empty():
			apply_style_visuals(_saved_style_id, _saved_style_cfg)
		return

	if form_id == "kurama_9tails":
		var k_gold := Color(1.0, 0.58, 0.10)
		var k_rim := Color(1.0, 0.90, 0.28)
		_primary_mat.set_shader_parameter("albedo_color", k_gold)
		_primary_mat.set_shader_parameter("rim_color", k_rim)
		_hair_mat.set_shader_parameter("albedo_color", Color(1.0, 0.72, 0.18))
		_iris_mat.albedo_color = Color(1.0, 0.18, 0.12)
		_iris_mat.emission = Color(1.0, 0.28, 0.12)

		var tail_mat := _make_emissive_awakening_mat(Color(1.0, 0.56, 0.08), 0.76, 2.7)
		var tip_mat := _make_emissive_awakening_mat(Color(1.0, 0.92, 0.42), 0.82, 3.2)
		for ti in 9:
			var t_norm := (float(ti) / 8.0) * 2.0 - 1.0 # -1.0 .. +1.0
			var root_p := Node3D.new()
			root_p.position = Vector3(t_norm * 0.18, -0.04, -0.14)
			var base_r0 := Vector3(deg_to_rad(-28.0 - absf(t_norm) * 18.0), deg_to_rad(-t_norm * 68.0), 0.0)
			root_p.rotation = base_r0
			awakening_rig_root.add_child(root_p)

			var seg0 := _add_taper_cyl(root_p, 0.065, 0.048, 0.34, Vector3(0.0, 0.0, -0.17), tail_mat)
			seg0.rotation_degrees = Vector3(90.0, 0.0, 0.0)

			var p1 := Node3D.new()
			p1.position = Vector3(0.0, 0.0, -0.32)
			var base_r1 := Vector3(deg_to_rad(14.0), deg_to_rad(-t_norm * 12.0), 0.0)
			p1.rotation = base_r1
			root_p.add_child(p1)
			var seg1 := _add_taper_cyl(p1, 0.056, 0.065, 0.34, Vector3(0.0, 0.0, -0.17), tail_mat)
			seg1.rotation_degrees = Vector3(90.0, 0.0, 0.0)

			var p2 := Node3D.new()
			p2.position = Vector3(0.0, 0.0, -0.32)
			var base_r2 := Vector3(deg_to_rad(18.0), 0.0, 0.0)
			p2.rotation = base_r2
			p1.add_child(p2)
			var seg2 := _add_taper_cyl(p2, 0.012, 0.056, 0.34, Vector3(0.0, 0.0, -0.17), tip_mat)
			seg2.rotation_degrees = Vector3(90.0, 0.0, 0.0)

			_awakening_chains.append({
				"nodes": [root_p, p1, p2],
				"base_rots": [base_r0, base_r1, base_r2],
				"phase": float(ti) * 0.72,
				"amp": 0.22,
				"speed": 5.4,
			})

		for ri in 2:
			var ring := _add_taper_cyl(awakening_rig_root, 0.55 + float(ri) * 0.14, 0.55 + float(ri) * 0.14, 0.03, Vector3(0.0, 0.10 + float(ri) * 0.18, 0.0), _make_emissive_awakening_mat(k_rim, 0.72, 2.8))
			ring.set_meta("orbit_spin", 2.2 if ri == 0 else -2.6)
			ring.set_meta("hover_y", ring.position.y)
			_awakening_orbiters.append(ring)

	elif form_id == "kaido_dragon":
		# GetAmped Hell Kite homage: Full Hovering Azure Dragon Form (Dragon Head + Antlers + Twin Claws + 7-Segment Serpentine Tail + 8 Flame Clouds!)
		var scale_teal := Color(0.08, 0.62, 0.82)
		var dragon_belly := Color(0.95, 0.76, 0.24)
		var haki_purp := Color(0.75, 0.24, 1.0)
		_primary_mat.set_shader_parameter("albedo_color", scale_teal)
		_primary_mat.set_shader_parameter("rim_color", Color(0.32, 0.96, 1.0))
		_secondary_mat.set_shader_parameter("albedo_color", Color(0.10, 0.24, 0.40))
		_iris_mat.albedo_color = Color(1.0, 0.84, 0.16)
		_iris_mat.emission = Color(1.0, 0.78, 0.12)

		var body_mat := _make_emissive_awakening_mat(scale_teal, 1.0, 0.22)
		var belly_mat := _make_emissive_awakening_mat(dragon_belly, 1.0, 0.18)
		var fin_mat := _make_emissive_awakening_mat(Color(0.18, 0.86, 0.98), 0.96, 1.15)
		var mane_mat := _make_emissive_awakening_mat(Color(1.0, 0.32, 0.06), 0.94, 1.35)
		var eye_mat := _make_emissive_awakening_mat(Color(1.0, 0.86, 0.18), 1.0, 2.2)

		# 1) Sculpted Azure Dragon Head towering forward (+Z = front in body space)
		var d_head := Node3D.new()
		d_head.name = "DragonHead"
		d_head.position = Vector3(0.0, 0.58, 0.42)
		awakening_rig_root.add_child(d_head)
		_add_box(d_head, Vector3(0.42, 0.34, 0.56), Vector3(0.0, 0.04, 0.16), body_mat) # Cranium
		_add_box(d_head, Vector3(0.32, 0.20, 0.48), Vector3(0.0, 0.02, 0.54), body_mat) # Upper Snout
		var jaw := _add_box(d_head, Vector3(0.28, 0.12, 0.44), Vector3(0.0, -0.14, 0.46), belly_mat) # Lower Jaw
		jaw.rotation_degrees = Vector3(14.0, 0.0, 0.0)
		for side in [-1.0, 1.0]:
			_add_sphere(d_head, 0.068, Vector3(side * 0.19, 0.09, 0.32), eye_mat) # Golden eyes
			var antler := _add_taper_cyl(d_head, 0.016, 0.068, 0.72, Vector3(side * 0.20, 0.38, -0.12), fin_mat)
			antler.rotation_degrees = Vector3(-42.0, 0.0, -side * 26.0)
			var sub_branch := _add_taper_cyl(d_head, 0.010, 0.036, 0.32, Vector3(side * 0.28, 0.48, -0.22), fin_mat)
			sub_branch.rotation_degrees = Vector3(-24.0, 0.0, -side * 48.0)
			var whisker := _add_taper_cyl(d_head, 0.008, 0.030, 0.52, Vector3(side * 0.22, -0.02, 0.62), mane_mat)
			whisker.rotation_degrees = Vector3(-35.0, side * 32.0, -side * 55.0)
		for mi in 5:
			var mf := float(mi) - 2.0
			var mane := _add_taper_cyl(d_head, 0.015, 0.075, 0.36, Vector3(mf * 0.11, 0.18, -0.12), mane_mat)
			mane.rotation_degrees = Vector3(-55.0, 0.0, mf * 16.0)
		d_head.set_meta("hover_y", 0.58)
		_awakening_orbiters.append(d_head)

		# 2) Wing-like Dragon Forelimbs & Giant Glowing Dragon Claws!
		for side in [-1.0, 1.0]:
			var wing_arm := Node3D.new()
			wing_arm.position = Vector3(side * 0.54, 0.26, 0.16)
			wing_arm.rotation = Vector3(deg_to_rad(-18.0), deg_to_rad(-side * 16.0), deg_to_rad(-side * 12.0))
			awakening_rig_root.add_child(wing_arm)
			var shoulder_f := _add_taper_cyl(wing_arm, 0.095, 0.125, 0.42, Vector3(side * 0.12, -0.05, 0.12), body_mat)
			shoulder_f.rotation_degrees = Vector3(65.0, 0.0, -side * 24.0)
			for ci in 3:
				var clw := _add_taper_cyl(wing_arm, 0.008, 0.040, 0.34, Vector3(side * 0.24 + (float(ci) - 1.0) * 0.09, -0.16, 0.46), fin_mat)
				clw.rotation_degrees = Vector3(95.0, (float(ci) - 1.0) * 14.0, 0.0)
			_awakening_chains.append({"nodes": [wing_arm], "base_rots": [wing_arm.rotation], "phase": side * 0.9, "amp": 0.16, "speed": 4.2})

		# 3) 7-Segment Articulated Serpentine Azure Dragon Body & Tail!
		var t_nodes: Array = []
		var t_rots: Array = []
		var parent_node: Node3D = awakening_rig_root
		for si in 7:
			var jp := Node3D.new()
			jp.position = Vector3(0.0, -0.02, -0.22) if si == 0 else Vector3(0.0, 0.0, -0.34)
			var br := Vector3(deg_to_rad(-8.0 + sin(float(si) * 0.9) * 14.0), deg_to_rad(cos(float(si)) * 10.0), 0.0)
			jp.rotation = br
			parent_node.add_child(jp)
			var r_b := maxf(0.055, 0.24 - float(si) * 0.026)
			var seg := _add_taper_cyl(jp, r_b - 0.018, r_b, 0.38, Vector3(0.0, 0.0, -0.18), body_mat)
			seg.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			_add_box(jp, Vector3(r_b * 1.15, r_b * 0.45, 0.34), Vector3(0.0, -r_b * 0.72, -0.18), belly_mat)
			_add_taper_cyl(jp, 0.008, 0.052, 0.22, Vector3(0.0, r_b + 0.08, -0.18), fin_mat)
			t_nodes.append(jp)
			t_rots.append(br)
			parent_node = jp
		_awakening_chains.append({"nodes": t_nodes, "base_rots": t_rots, "phase": 0.0, "amp": 0.34, "speed": 5.2})

		# 4) 8 Orbiting Flame Clouds (염운 / Homuragumo) + Conqueror's Haki Halo
		var cloud_mat := _make_emissive_awakening_mat(Color(1.0, 0.38, 0.12), 0.88, 2.5)
		for ci in 8:
			var ang := float(ci) * TAU / 8.0
			var cpos := Vector3(cos(ang) * 0.78, -0.08 + sin(ang * 2.0) * 0.14, sin(ang) * 0.65 - 0.35)
			var cl := _add_sphere(awakening_rig_root, 0.18, cpos, cloud_mat)
			cl.scale = Vector3(1.35, 0.82, 1.15)
			cl.set_meta("hover_y", cpos.y)
			_awakening_orbiters.append(cl)
		var haki_tor := MeshInstance3D.new()
		var htm := TorusMesh.new()
		htm.inner_radius = 0.84
		htm.outer_radius = 0.90
		haki_tor.mesh = htm
		haki_tor.position = Vector3(0.0, 0.14, 0.0)
		haki_tor.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		haki_tor.material_override = _make_emissive_awakening_mat(haki_purp, 0.76, 2.8)
		haki_tor.set_meta("orbit_spin", 2.2)
		haki_tor.set_meta("hover_y", 0.14)
		awakening_rig_root.add_child(haki_tor)
		_awakening_orbiters.append(haki_tor)

	elif form_id == "gear5_nika":
		var nika_white := Color(0.98, 0.99, 1.0)
		_hair_mat.set_shader_parameter("albedo_color", nika_white)
		_primary_mat.set_shader_parameter("albedo_color", nika_white)
		_primary_mat.set_shader_parameter("rim_color", Color(1.0, 0.78, 0.25))
		_secondary_mat.set_shader_parameter("albedo_color", Color(0.82, 0.86, 0.96))
		_pants_mat.set_shader_parameter("albedo_color", nika_white)
		_iris_mat.albedo_color = Color(1.0, 0.22, 0.28)
		_iris_mat.emission = Color(1.0, 0.32, 0.35)

		var cloud_mat := _make_emissive_awakening_mat(Color(0.98, 0.98, 1.0), 0.90, 1.9)
		for ci in 10:
			var u := (float(ci) / 9.0) * PI
			var cpos := Vector3(cos(u) * 0.56, 0.22 + sin(u) * 0.42, -0.22)
			var cl := _add_sphere(awakening_rig_root, 0.135, cpos, cloud_mat)
			cl.set_meta("hover_y", cpos.y)
			_awakening_orbiters.append(cl)

	elif form_id == "susanoo":
		var rib_mat := _make_emissive_awakening_mat(Color(1.0, 0.34, 0.06), 0.48, 2.8)
		var spine := _add_taper_cyl(awakening_rig_root, 0.09, 0.09, 1.05, Vector3(0.0, 0.20, -0.45), rib_mat)
		_awakening_orbiters.append(spine)
		for ri in 3:
			var y_r := 0.02 + float(ri) * 0.24
			for side in [-1.0, 1.0]:
				var rib := _add_capsule(awakening_rig_root, 0.055, 0.72, Vector3(side * 0.48, y_r, -0.06), rib_mat)
				rib.rotation_degrees = Vector3(88.0, -side * 28.0, 0.0)
				_awakening_orbiters.append(rib)
		for side in [-1.0, 1.0]:
			var s_arm := _add_taper_cyl(awakening_rig_root, 0.12, 0.09, 0.62, Vector3(side * 0.78, 0.25, 0.14), rib_mat)
			s_arm.rotation_degrees = Vector3(68.0, 0.0, -side * 16.0)
			s_arm.set_meta("hover_y", 0.25)
			_awakening_orbiters.append(s_arm)
			var s_fist := _add_sphere(awakening_rig_root, 0.20, Vector3(side * 0.84, 0.16, 0.46), rib_mat)
			s_fist.set_meta("hover_y", 0.16)
			_awakening_orbiters.append(s_fist)

	elif form_id == "admiral_logia":
		var e_mat := _make_emissive_awakening_mat(accent_col, 0.78, 2.8)
		for wi in 6:
			var ang := float(wi) * TAU / 6.0
			var shard := _add_taper_cyl(awakening_rig_root, 0.01, 0.075, 0.44, Vector3(cos(ang) * 0.56, 0.24, sin(ang) * 0.36 - 0.12), e_mat)
			shard.rotation_degrees = Vector3(0.0, 0.0, -rad_to_deg(ang) * 0.35)
			shard.set_meta("hover_y", 0.24)
			_awakening_orbiters.append(shard)

	else: # "lol_ascended" / "haki_emperor"
		var a_mat := _make_emissive_awakening_mat(accent_col, 0.78, 2.8)
		_primary_mat.set_shader_parameter("rim_color", accent_col.lightened(0.35))
		for side in [-1.0, 1.0]:
			var c0 := Node3D.new()
			c0.position = Vector3(side * 0.22, 0.32, -0.18)
			var r0 := Vector3(deg_to_rad(-18.0), deg_to_rad(-side * 28.0), 0.0)
			c0.rotation = r0
			awakening_rig_root.add_child(c0)
			_add_box(c0, Vector3(0.14, 0.025, 0.38), Vector3(0.0, 0.0, -0.19), a_mat)

			var c1 := Node3D.new()
			c1.position = Vector3(0.0, 0.0, -0.36)
			var r1 := Vector3(deg_to_rad(12.0), 0.0, 0.0)
			c1.rotation = r1
			c0.add_child(c1)
			_add_box(c1, Vector3(0.11, 0.02, 0.38), Vector3(0.0, 0.0, -0.19), a_mat)

			var c2 := Node3D.new()
			c2.position = Vector3(0.0, 0.0, -0.36)
			var r2 := Vector3(deg_to_rad(14.0), 0.0, 0.0)
			c2.rotation = r2
			c1.add_child(c2)
			_add_box(c2, Vector3(0.06, 0.018, 0.34), Vector3(0.0, 0.0, -0.17), a_mat)

			_awakening_chains.append({"nodes": [c0, c1, c2], "base_rots": [r0, r1, r2], "phase": side * 1.4, "amp": 0.25, "speed": 5.8})

		var h_ring := MeshInstance3D.new()
		var htor := TorusMesh.new()
		htor.inner_radius = 0.56
		htor.outer_radius = 0.62
		h_ring.mesh = htor
		h_ring.position = Vector3(0.0, 0.16, 0.0)
		h_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		h_ring.material_override = a_mat
		h_ring.set_meta("orbit_spin", 2.4)
		h_ring.set_meta("hover_y", 0.16)
		awakening_rig_root.add_child(h_ring)
		_awakening_orbiters.append(h_ring)

	_disable_shadows_recursive(awakening_rig_root)

func _disable_shadows_recursive(root_node: Node) -> void:
	if root_node == null:
		return
	if root_node is GeometryInstance3D:
		(root_node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in root_node.get_children():
		_disable_shadows_recursive(ch)

func _apply_flash_state(active: bool) -> void:
	for m in _toon_mats:
		m.set_shader_parameter("flash_amount", 1.0 if active else 0.0)

func _make_toon_mat(col: Color, rim_col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("rim_color", rim_col)
	m.next_pass = _outline_mat
	_toon_mats.append(m)
	return m

func _make_ephemeral_toon(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("rim_color", col.lightened(0.4))
	m.next_pass = _outline_mat
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, rad: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_capsule(parent: Node3D, rad: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 4
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_taper_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = 10
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi
