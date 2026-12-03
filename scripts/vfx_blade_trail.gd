class_name BladeTrail3D
extends MeshInstance3D

## Real-time 3D world-space weapon & limb ribbon trail with Catmull-Rom smoothing,
## sharp tail tapering, sumi-e brush shader styling, and zero-allocation ring buffer.

const SLASH_SHADER := preload("res://shaders/vfx_slash.gdshader")
const TRAIL_TEX_PATH := "res://assets/textures/vfx/slash_ribbon_trail.png"

const MAX_SAMPLES := 24
const SUBDIV_PER_SEG := 4

static var _trail_tex_checked: bool = false
static var _trail_tex_cache: Texture2D = null

var _imm: ImmediateMesh
var _mat: ShaderMaterial

var _bases: PackedVector3Array
var _tips: PackedVector3Array
var _ages: PackedFloat32Array
var _head: int = 0
var _count: int = 0

var _emitting: bool = false
var _primary_color: Color = Color(0.25, 0.88, 1.0)
var _edge_color: Color = Color(0.06, 0.04, 0.08)
var _width_scale: float = 1.0
var _max_life: float = 0.22

var _last_manual_tick_frame: int = -1
var _manual_tick_grace: float = 0.0

func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	visible = false

	_bases = PackedVector3Array()
	_bases.resize(MAX_SAMPLES)
	_tips = PackedVector3Array()
	_tips.resize(MAX_SAMPLES)
	_ages = PackedFloat32Array()
	_ages.resize(MAX_SAMPLES)

	_imm = ImmediateMesh.new()
	mesh = _imm

	_mat = ShaderMaterial.new()
	_mat.shader = SLASH_SHADER
	_mat.set_shader_parameter("trail_mode", 1.0)
	_mat.set_shader_parameter("intensity", 1.62)
	_mat.set_shader_parameter("scroll_speed", 7.5)
	_mat.set_shader_parameter("progress", 0.0)
	_bind_optional_trail_texture()
	material_override = _mat

func _enter_tree() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY

func _bind_optional_trail_texture() -> void:
	if not _trail_tex_checked:
		_trail_tex_checked = true
		if ResourceLoader.exists(TRAIL_TEX_PATH):
			var res := ResourceLoader.load(TRAIL_TEX_PATH)
			if res is Texture2D:
				_trail_tex_cache = res as Texture2D
		elif FileAccess.file_exists(TRAIL_TEX_PATH):
			var img := Image.load_from_file(TRAIL_TEX_PATH)
			if img != null:
				if not img.has_mipmaps():
					img.generate_mipmaps()
				_trail_tex_cache = ImageTexture.create_from_image(img)
	if _trail_tex_cache != null:
		_mat.set_shader_parameter("vfx_tex", _trail_tex_cache)
		_mat.set_shader_parameter("use_vfx_tex", 1.0)
	else:
		_mat.set_shader_parameter("use_vfx_tex", 0.0)

const ELEMENT_TRAIL_STYLE := {
	"flame": {"pat": 1.0, "sec": Color(1.0, 0.24, 0.04), "core": Color(1.0, 0.92, 0.55), "speed": 9.5, "intensity": 1.56, "width_mul": 1.12},
	"lightning_haki": {"pat": 2.0, "sec": Color(0.95, 0.14, 0.24), "core": Color(1.0, 0.96, 0.68), "speed": 11.5, "intensity": 1.60, "width_mul": 1.10},
	"wind_blade": {"pat": 3.0, "sec": Color(0.12, 0.55, 0.44), "core": Color(0.88, 1.0, 0.96), "speed": 10.5, "intensity": 1.52, "width_mul": 1.14},
	"ice_prism": {"pat": 4.0, "sec": Color(0.55, 0.35, 1.0), "core": Color(0.90, 0.98, 1.0), "speed": 7.2, "intensity": 1.54, "width_mul": 1.06},
	"shadow_cyber": {"pat": 5.0, "sec": Color(0.76, 0.12, 0.46), "core": Color(0.82, 0.96, 1.0), "speed": 8.8, "intensity": 1.55, "width_mul": 1.08},
	"martial_impact": {"pat": 0.0, "sec": Color(1.0, 0.72, 0.28), "core": Color(1.0, 0.97, 0.88), "speed": 6.8, "intensity": 1.56, "width_mul": 1.00},
}

## Starts a new sword/limb ribbon trail with attribute-synced pattern, secondary rim gradient, and sumi-e ink edge.
func begin_trail(
	primary_color: Color,
	edge_color: Color = Color(0.04, 0.02, 0.07),
	width_scale: float = 1.0,
	max_life: float = 0.22,
	element_id: String = "martial_impact"
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_SLASH_ARCS", VfxQualityFlags.ENABLE_ANIME_SLASH_ARCS):
		clear_trail()
		return
	if _mat == null or _imm == null:
		return
	var style: Dictionary = ELEMENT_TRAIL_STYLE.get(element_id, ELEMENT_TRAIL_STYLE["martial_impact"])
	var w_mul: float = float(style.get("width_mul", 1.0))
	_head = 0
	_count = 0
	_emitting = true
	_manual_tick_grace = 0.0
	_primary_color = primary_color
	_edge_color = edge_color
	_width_scale = maxf(0.10, width_scale * w_mul)
	_max_life = maxf(0.04, max_life)

	var pat := float(style.get("pat", 0.0))
	var sec_col: Color = style.get("sec", primary_color)
	if element_id == "lightning_haki" and primary_color.b > primary_color.r + 0.15:
		sec_col = Color(0.24, 0.62, 1.0)
	var core_ref: Color = style.get("core", Color(1.0, 0.98, 0.92))
	var core_tint := primary_color.lerp(core_ref, 0.42 if pat > 0.5 else 0.54)
	_mat.set_shader_parameter("core_color", core_tint)
	_mat.set_shader_parameter("edge_color", primary_color)
	_mat.set_shader_parameter("secondary_color", sec_col)
	_mat.set_shader_parameter("use_secondary", 1.0 if pat > 0.5 else 0.0)
	_mat.set_shader_parameter("pattern_mode", pat)
	_mat.set_shader_parameter("scroll_speed", float(style.get("speed", 6.5)))
	_mat.set_shader_parameter("ink_color", edge_color)
	_mat.set_shader_parameter("trail_mode", 1.0)
	_mat.set_shader_parameter("progress", 0.0)
	_mat.set_shader_parameter("intensity", minf(float(style.get("intensity", 1.56)) * 0.80, 1.28))

	_imm.clear_surfaces()
	visible = false

## Appends a world-space (base, tip) sample along the swinging blade or limb.
func push_sample(base_world: Vector3, tip_world: Vector3) -> void:
	if not _emitting or _imm == null or _mat == null:
		return
	if not (base_world.is_finite() and tip_world.is_finite()):
		return
	_head = posmod(_head, MAX_SAMPLES)
	_count = clampi(_count, 0, MAX_SAMPLES)

	if _count > 0:
		var last_idx := (_head + _count - 1) % MAX_SAMPLES
		if base_world.distance_squared_to(_bases[last_idx]) < 0.00004 and tip_world.distance_squared_to(_tips[last_idx]) < 0.00004:
			# Freeze trail curvature cleanly during hitstop instead of stacking zero-area slices
			_ages[last_idx] = 0.0
			return

	var write_idx: int
	if _count < MAX_SAMPLES:
		write_idx = (_head + _count) % MAX_SAMPLES
		_count += 1
	else:
		write_idx = _head
		_head = (_head + 1) % MAX_SAMPLES

	_bases[write_idx] = base_world
	_tips[write_idx] = tip_world
	_ages[write_idx] = 0.0

	if _count >= 2:
		_rebuild_mesh()

## Stops emitting new samples while letting existing segments taper and fade out naturally.
func end_trail() -> void:
	_emitting = false

## Immediately clears all trail geometry and stops emission.
func clear_trail() -> void:
	_emitting = false
	_head = 0
	_count = 0
	if _imm != null:
		_imm.clear_surfaces()
	visible = false

## Advances sample lifetimes, prunes expired segments, and rebuilds the smoothed ribbon mesh.
func tick(dt: float) -> void:
	if not is_finite(dt) or dt < 0.0:
		return
	_last_manual_tick_frame = int(Engine.get_process_frames())
	_manual_tick_grace = 0.08
	_step_trail(dt)

## Returns true while emitting or while any trail geometry remains alive.
func is_active() -> bool:
	return _emitting or _count > 0

func _process(delta: float) -> void:
	if not is_active():
		return
	var cur_frame := int(Engine.get_process_frames())
	if _manual_tick_grace > 0.0:
		if cur_frame == _last_manual_tick_frame:
			return
		_manual_tick_grace = maxf(0.0, _manual_tick_grace - delta)
		return
	_step_trail(delta)

func _step_trail(dt: float) -> void:
	if _imm == null or _mat == null:
		return
	_head = posmod(_head, MAX_SAMPLES)
	_count = clampi(_count, 0, MAX_SAMPLES)
	if _count <= 0:
		visible = false
		return

	if is_finite(dt) and dt > 0.0:
		for i in _count:
			var idx := (_head + i) % MAX_SAMPLES
			_ages[idx] += dt

		while _count > 0 and _ages[_head] >= _max_life:
			_head = (_head + 1) % MAX_SAMPLES
			_count -= 1

	if _count < 2:
		_imm.clear_surfaces()
		visible = false
		return

	if not _emitting:
		var newest_idx := (_head + _count - 1) % MAX_SAMPLES
		var fade_frac := clampf(_ages[newest_idx] / maxf(_max_life, 0.001), 0.0, 1.0)
		_mat.set_shader_parameter("progress", fade_frac * 0.85)
	else:
		_mat.set_shader_parameter("progress", 0.0)

	_rebuild_mesh()

func _ring_idx(offset: int) -> int:
	if _count <= 0:
		return 0
	return (posmod(_head, MAX_SAMPLES) + clampi(offset, 0, _count - 1)) % MAX_SAMPLES

static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

func _rebuild_mesh() -> void:
	if _imm == null or _mat == null:
		return
	_imm.clear_surfaces()
	_count = clampi(_count, 0, MAX_SAMPLES)
	if _count < 2:
		visible = false
		return

	if is_inside_tree():
		global_transform = Transform3D.IDENTITY

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
	var seg_count := _count - 1
	var inv_segs := 1.0 / float(maxi(seg_count, 1))
	var safe_max_life := maxf(_max_life, 0.001)
	var emitted_verts := 0

	for i in seg_count:
		var i1 := _ring_idx(i)
		var i2 := _ring_idx(i + 1)
		var b1 := _bases[i1]
		var b2 := _bases[i2]
		var t1 := _tips[i1]
		var t2 := _tips[i2]
		if not (b1.is_finite() and b2.is_finite() and t1.is_finite() and t2.is_finite()):
			continue
		var a1 := _ages[i1]
		var a2 := _ages[i2]

		var b0 := (b1 * 2.0 - b2) if i == 0 else _bases[_ring_idx(i - 1)]
		var t0 := (t1 * 2.0 - t2) if i == 0 else _tips[_ring_idx(i - 1)]
		var b3 := (b2 * 2.0 - b1) if i == seg_count - 1 else _bases[_ring_idx(i + 2)]
		var t3 := (t2 * 2.0 - t1) if i == seg_count - 1 else _tips[_ring_idx(i + 2)]
		if not (b0.is_finite() and t0.is_finite() and b3.is_finite() and t3.is_finite()):
			b0 = b1
			t0 = t1
			b3 = b2
			t3 = t2

		var large_jump := t1.distance_squared_to(t2) > 25.0 or b1.distance_squared_to(b2) > 25.0
		var end_step := SUBDIV_PER_SEG if i == seg_count - 1 else SUBDIV_PER_SEG - 1

		for s in range(0, end_step + 1):
			var sub_t := float(s) / float(SUBDIV_PER_SEG)
			var u := clampf((float(i) + sub_t) * inv_segs, 0.0, 1.0)

			var b_pt: Vector3
			var t_pt: Vector3
			if large_jump:
				b_pt = b1.lerp(b2, sub_t)
				t_pt = t1.lerp(t2, sub_t)
			else:
				b_pt = _catmull_rom(b0, b1, b2, b3, sub_t)
				t_pt = _catmull_rom(t0, t1, t2, t3, sub_t)

			var age_here := lerpf(a1, a2, sub_t)
			var life_ratio := clampf(age_here / safe_max_life, 0.0, 1.0)
			var u_taper := pow(u, 0.90)
			var life_taper := 1.0 - pow(life_ratio, 2.0) * 0.65
			var eff_width := clampf(u_taper * life_taper, 0.04, 1.0) * _width_scale

			var span := t_pt - b_pt
			if span.length_squared() < 0.0001:
				span = Vector3(0.0, 0.14, 0.0)
			var final_tip := t_pt
			var final_base := t_pt - span * eff_width
			if not (final_base.is_finite() and final_tip.is_finite()):
				continue

			_imm.surface_set_uv(Vector2(u, 0.0))
			_imm.surface_add_vertex(final_base)
			_imm.surface_set_uv(Vector2(u, 1.0))
			_imm.surface_add_vertex(final_tip)
			emitted_verts += 2

	_imm.surface_end()
	if emitted_verts < 4:
		_imm.clear_surfaces()
		visible = false
	else:
		visible = true
