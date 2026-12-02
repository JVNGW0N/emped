extends RefCounted

# ==============================================================================
# EMPED SHONEN FIGHTING ARCADE UI THEME (Naruto Storm x Japanese Arcade)
# Procedural chamfered 9-slice StyleBoxTextures, bold ink-outlined typography,
# tactile 3D beveled arcade buttons, and WebGL2-safe manga screentone backdrops.
# Zero external asset files required; 100% compatible with Godot 4.7 Desktop & WebGL2.
# ==============================================================================

# --- Core Shonen Ink & Flame Palette (Warm Obsidian / Lacquer / Vermilion / Gold / Ivory) ---
const COL_INK_PURE     := Color(0.035, 0.028, 0.042, 1.0)  # Deep sumi-ink outline (#09070B)
const COL_BG_CANVAS    := Color(0.075, 0.058, 0.072, 1.0)  # Warm sumi obsidian screen backdrop
const COL_BG_LACQUER   := Color(0.118, 0.095, 0.112, 0.98) # Raised dark lacquer panel body
const COL_BG_PANEL_HI  := Color(0.165, 0.135, 0.155, 0.98) # Secondary card surface
const COL_BG_WELL      := Color(0.058, 0.046, 0.058, 0.96) # Deep recessed ink well (lists/chat/inputs)
const COL_IRON_IDLE    := Color(0.155, 0.130, 0.148, 0.98) # Uniform iron-ink unselected button
const COL_IRON_BORDER  := Color(0.34, 0.29, 0.31, 0.92)    # Subtle steel-ink inner rim
const COL_WARM_RIM     := Color(0.54, 0.45, 0.36, 0.85)    # Aged bronze/parchment edge

const COL_VERMILION    := Color(0.92, 0.29, 0.10, 1.0)     # Storm primary flame orange-red
const COL_CRIMSON      := Color(0.86, 0.15, 0.23, 1.0)     # Shonen impact crimson / RED team
const COL_GOLD         := Color(0.98, 0.74, 0.14, 1.0)     # Arcade title gold / active highlight
const COL_GOLD_PALE    := Color(1.00, 0.90, 0.54, 1.0)     # Specular top-edge highlight
const COL_COBALT       := Color(0.14, 0.48, 0.92, 1.0)     # Rival cobalt / BLUE team
const COL_SKY_ACCENT   := Color(0.24, 0.78, 0.96, 1.0)     # Chakra cyan (used sparingly for MP/focus)
const COL_EMERALD      := Color(0.18, 0.78, 0.44, 1.0)     # Ready / HP vivid green
const COL_VIOLET       := Color(0.62, 0.32, 0.92, 1.0)     # Awakening / Boss accent

const COL_IVORY        := Color(0.97, 0.94, 0.87, 1.0)     # Warm manga paper white text
const COL_SUBTEXT      := Color(0.76, 0.71, 0.66, 1.0)     # Muted warm parchment secondary text

const NANUM_FONT_PATH := "res://assets/fonts/NanumGothic-Regular.ttf"

# --- Static caches so procedural 9-slice textures and fonts are generated once ---
static var _tex_cache: Dictionary = {}
static var _font_base: Font = null
static var _font_regular: Font = null
static var _font_display: Font = null
static var _font_ui: Font = null
static var _backdrop_shader: Shader = null
static var _cutin_shader: Shader = null
static var _ko_burst_shader: Shader = null

# ==============================================================================
# TYPOGRAPHY (Embedded NanumGothic FontVariations + Crisp Readable Ink Outlines)
# ==============================================================================

static func _get_base_font() -> Font:
	if _font_base == null:
		var loaded := load(NANUM_FONT_PATH) as Font
		if loaded != null:
			_font_base = loaded
		else:
			_font_base = ThemeDB.fallback_font
	return _font_base

static func get_regular_font() -> Font:
	if _font_regular == null:
		var fv := FontVariation.new()
		fv.base_font = _get_base_font()
		fv.variation_embolden = 0.0
		_font_regular = fv
	return _font_regular

static func get_display_font() -> Font:
	if _font_display == null:
		var fv := FontVariation.new()
		fv.base_font = _get_base_font()
		fv.variation_embolden = 0.45
		_font_display = fv
	return _font_display

static func get_ui_font() -> Font:
	if _font_ui == null:
		var fv := FontVariation.new()
		fv.base_font = _get_base_font()
		fv.variation_embolden = 0.25
		_font_ui = fv
	return _font_ui

static func clamp_small_outline(size_px: int, outline_px: int) -> int:
	if outline_px <= 0:
		return 0
	if size_px <= 16:
		return mini(outline_px, 1)
	if size_px <= 22:
		return mini(outline_px, 2)
	return outline_px

static func style_regular_label(lbl: Label, size_px: int = 14, text_col: Color = COL_IVORY) -> void:
	lbl.add_theme_font_override("font", get_regular_font())
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_constant_override("outline_size", 0)

static func style_title_label(lbl: Label, size_px: int, text_col: Color = COL_IVORY, outline_px: int = 4, outline_col: Color = COL_INK_PURE) -> void:
	var eff_outline := clamp_small_outline(size_px, outline_px)
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("outline_size", eff_outline)
	if size_px >= 20:
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.80))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.add_theme_constant_override("shadow_outline_size", 1 if size_px < 28 else 2)
	else:
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 0)
		lbl.add_theme_constant_override("shadow_outline_size", 0)

static func style_bold_label(lbl: Label, size_px: int, text_col: Color = COL_IVORY, outline_px: int = 1) -> void:
	var eff_outline := clamp_small_outline(size_px, outline_px)
	lbl.add_theme_font_override("font", get_ui_font())
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", text_col)
	if eff_outline > 0:
		lbl.add_theme_color_override("font_outline_color", COL_INK_PURE)
		lbl.add_theme_constant_override("outline_size", eff_outline)
	else:
		lbl.add_theme_constant_override("outline_size", 0)

static func style_button_font(btn: Button, size_px: int, display: bool = false, outline_px: int = 1) -> void:
	var eff_outline := clamp_small_outline(size_px, outline_px)
	btn.add_theme_font_override("font", get_display_font() if display else get_ui_font())
	btn.add_theme_font_size_override("font_size", size_px)
	if eff_outline > 0:
		btn.add_theme_color_override("font_outline_color", COL_INK_PURE)
		btn.add_theme_constant_override("outline_size", eff_outline)
	else:
		btn.add_theme_constant_override("outline_size", 0)

## Auto-fits a Label's font_size between min_px and max_px so its text fits inside max_width.
static func autofit_label_font(lbl: Label, max_px: int, min_px: int, max_width: float) -> void:
	if lbl == null or max_width <= 8.0:
		return
	var txt := lbl.text
	if txt == "":
		lbl.add_theme_font_size_override("font_size", max_px)
		return
	var fnt: Font = lbl.get_theme_font("font")
	if fnt == null:
		fnt = get_ui_font()
	var outline_pad := float(lbl.get_theme_constant("outline_size")) * 1.5
	var avail := maxf(8.0, max_width - outline_pad - 2.0)
	var chosen := min_px
	for fs in range(max_px, min_px - 1, -1):
		var sz := fnt.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		if sz.x <= avail:
			chosen = fs
			break
	lbl.add_theme_font_size_override("font_size", chosen)

# ==============================================================================
# WEBGL2-SAFE MANGA HALFTONE + DIAGONAL SLASH BACKDROP SHADER
# ==============================================================================

static func _get_backdrop_shader() -> Shader:
	if _backdrop_shader == null:
		_backdrop_shader = Shader.new()
		_backdrop_shader.code = """
shader_type canvas_item;

uniform vec4 col_center : source_color = vec4(0.175, 0.112, 0.125, 1.0);
uniform vec4 col_edge   : source_color = vec4(0.052, 0.036, 0.050, 1.0);
uniform vec4 col_slash  : source_color = vec4(0.90, 0.26, 0.10, 1.0);
uniform vec4 col_gold   : source_color = vec4(1.00, 0.76, 0.18, 1.0);
uniform float slash_strength = 0.26;

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - vec2(0.5, 0.45);
	float dist = length(centered * vec2(1.18, 1.0));

	// Warm sumi-lacquer radial dojo gradient
	vec3 col = mix(col_center.rgb, col_edge.rgb, smoothstep(0.06, 0.92, dist));

	// Crisp manga screentone halftone dots stronger toward outer vignette
	vec2 px = uv * vec2(1280.0, 720.0);
	float ang = 0.5236; // 30 deg manga screen angle
	mat2 rot = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang)));
	vec2 cell = fract((rot * px) / 9.0) - 0.5;
	float dot_d = length(cell);
	float dot_r = mix(0.11, 0.34, smoothstep(0.16, 0.92, dist));
	float halftone = 1.0 - smoothstep(dot_r - 0.05, dot_r + 0.03, dot_d);
	col = mix(col, vec3(0.02, 0.014, 0.022), halftone * 0.54);

	// Dramatic diagonal shonen battle slash ribbons across the canvas
	float diag = uv.x * 0.76 + uv.y * 0.48;
	float band1 = smoothstep(0.028, 0.0, abs(diag - 0.32)) * slash_strength;
	float band2 = smoothstep(0.010, 0.0, abs(diag - 0.36)) * (slash_strength * 1.25);
	float band3 = smoothstep(0.050, 0.0, abs(diag - 0.86)) * (slash_strength * 0.75);
	col += col_slash.rgb * (band1 + band3);
	col += col_gold.rgb * band2;

	// Subtle outer radial ink speedlines (concentrated in corners)
	float angle = atan(centered.y, centered.x);
	float rays = pow(abs(sin(angle * 38.0 + 0.4)), 14.0);
	float corner_mask = smoothstep(0.46, 0.92, dist);
	col = mix(col, col * 0.62, rays * corner_mask * 0.55);

	// Crisp top warm spotlight wash
	float top_glow = smoothstep(0.55, 0.0, uv.y) * smoothstep(0.62, 0.0, abs(uv.x - 0.5));
	col += vec3(0.11, 0.055, 0.032) * top_glow;

	COLOR = vec4(col, 1.0);
}
"""
	return _backdrop_shader

static func apply_shonen_backdrop(overlay: ColorRect, accent: Color = COL_VERMILION) -> void:
	overlay.color = COL_BG_CANVAS
	if DisplayServer.get_name() == "headless":
		return
	var mat := ShaderMaterial.new()
	mat.shader = _get_backdrop_shader()
	mat.set_shader_parameter("col_slash", accent)
	overlay.material = mat

# ==============================================================================
# WEBGL2-SAFE IN-GAME SHONEN CUT-IN SLASH & KO STARBURST SHADERS
# ==============================================================================

static func _get_cutin_shader() -> Shader:
	if _cutin_shader == null:
		_cutin_shader = Shader.new()
		_cutin_shader.code = """
shader_type canvas_item;

uniform vec4 accent_col : source_color = vec4(1.0, 0.56, 0.10, 1.0);
uniform float cutin_time = 0.0;
uniform float band_open = 1.0;
uniform float flash_amt = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = UV;
	// Diagonal shonen slash shear across full viewport width
	float center_y = 0.5 + (uv.x - 0.5) * -0.18;
	float half_h = 0.34 * max(band_open, 0.01);
	float dy = abs(uv.y - center_y);

	// Crisp pure-black ink border edges flanking the energy slash band
	float outer_mask = 1.0 - smoothstep(half_h + 0.045, half_h + 0.055, dy);
	float inner_mask = 1.0 - smoothstep(half_h - 0.012, half_h + 0.002, dy);

	if (outer_mask <= 0.001) {
		discard;
	}

	// Base dark-lacquer + glowing accent gradient inside the diagonal band
	float edge_t = clamp(dy / max(half_h, 0.01), 0.0, 1.0);
	vec3 dark_core = vec3(0.055, 0.038, 0.058);
	vec3 band_col = mix(dark_core, accent_col.rgb * 0.82, pow(edge_t, 1.7));

	// High-speed horizontal manga speedlines streaming along the slash
	float row_id = floor((uv.y - center_y) * 95.0);
	float speed_x = uv.x * 3.8 - cutin_time * 9.5 + hash11(row_id) * 6.0;
	float streak = pow(max(0.0, sin(speed_x * 6.2831)), 6.0);
	float row_pick = step(0.55, hash11(row_id + 17.3));
	band_col += mix(accent_col.rgb, vec3(1.0, 0.96, 0.86), 0.45) * streak * row_pick * 0.65;

	// Razor-sharp jagged shonen lightning arcs crackling near upper/lower band edges
	float z1 = abs(fract(uv.x * 9.0 + cutin_time * 3.8) - 0.5) * 2.0 - 0.5;
	float z2 = abs(fract(uv.x * 23.0 - cutin_time * 6.4) - 0.5) * 2.0 - 0.5;
	float bolt_wave = z1 * 0.075 + z2 * 0.032;
	float bolt_d1 = abs((uv.y - center_y) - (half_h * 0.72 + bolt_wave));
	float bolt_d2 = abs((uv.y - center_y) + (half_h * 0.72 - bolt_wave));
	float bolt = smoothstep(0.018, 0.002, min(bolt_d1, bolt_d2));
	band_col = mix(band_col, vec3(1.0, 0.98, 0.90), bolt * 0.95);

	// Subtle manga halftone dots near left/right corners of the slash
	vec2 px = uv * vec2(1280.0, 240.0);
	vec2 cell = fract(px / 7.5) - 0.5;
	float ht = 1.0 - smoothstep(0.18, 0.25, length(cell));
	float side_w = smoothstep(0.22, 0.50, abs(uv.x - 0.5));
	band_col = mix(band_col, vec3(0.02, 0.015, 0.025), ht * side_w * 0.45);

	// Crisp white-gold inner rim line right inside the black ink edge
	float rim = smoothstep(0.028, 0.0, abs(dy - (half_h - 0.018)));
	band_col = mix(band_col, mix(accent_col.rgb, vec3(1.0), 0.55), rim * 0.95);

	// Impact flash on frame 1-4
	band_col = mix(band_col, vec3(1.0, 0.98, 0.92), clamp(flash_amt, 0.0, 0.85));

	// Combine pure black ink border with glowing interior
	vec3 final_rgb = mix(vec3(0.025, 0.018, 0.030), band_col, inner_mask);
	COLOR = vec4(final_rgb, outer_mask * 0.95);
}
"""
	return _cutin_shader

static func create_cutin_material(accent: Color) -> ShaderMaterial:
	if DisplayServer.get_name() == "headless":
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _get_cutin_shader()
	mat.set_shader_parameter("accent_col", accent)
	mat.set_shader_parameter("cutin_time", 0.0)
	mat.set_shader_parameter("band_open", 1.0)
	mat.set_shader_parameter("flash_amt", 0.0)
	return mat

static func _get_ko_burst_shader() -> Shader:
	if _ko_burst_shader == null:
		_ko_burst_shader = Shader.new()
		_ko_burst_shader.code = """
shader_type canvas_item;

uniform vec4 accent_col : source_color = vec4(0.92, 0.16, 0.22, 1.0);
uniform vec4 gold_col   : source_color = vec4(1.00, 0.78, 0.16, 1.0);
uniform float burst_time = 0.0;
uniform float burst_scale = 1.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(2.45, 1.38) / max(burst_scale, 0.15);
	float r = length(p);
	float ang = atan(p.y, p.x);

	// 16-spike sharp Japanese arcade manga starburst (stays comfortably inside rect without clipping)
	float spikes = 0.34 + 0.15 * cos(ang * 16.0 + burst_time * 1.4) + 0.05 * sin(ang * 32.0 - burst_time * 2.2);
	float outer_ink = 1.0 - smoothstep(spikes + 0.028, spikes + 0.045, r);
	float inner_fill = 1.0 - smoothstep(spikes - 0.012, spikes + 0.004, r);
	float core_gold = 1.0 - smoothstep(spikes * 0.62, spikes * 0.66, r);

	// High-contrast outer radial speedlines fading cleanly before rect borders
	float rays = pow(abs(sin(ang * 28.0 + burst_time * 3.0)), 10.0);
	float edge_fade = smoothstep(0.50, 0.40, abs(UV.y - 0.5)) * smoothstep(0.50, 0.38, abs(UV.x - 0.5));
	float ray_alpha = rays * smoothstep(0.76, 0.34, r) * smoothstep(0.22, 0.40, r) * edge_fade * 0.50;

	float total_a = max(outer_ink * 0.94, ray_alpha);
	if (total_a <= 0.01) {
		discard;
	}

	vec3 fill_c = mix(accent_col.rgb, gold_col.rgb, core_gold * 0.65);
	// Hard dark-sumi inner shadow core so giant K.O.!! text pops cleanly
	float text_back = 1.0 - smoothstep(0.26, 0.34, r);
	fill_c = mix(fill_c, vec3(0.07, 0.04, 0.06), text_back * 0.72);

	vec3 rgb = mix(vec3(0.025, 0.015, 0.028), fill_c, inner_fill);
	if (outer_ink < 0.1) {
		rgb = mix(gold_col.rgb, vec3(1.0, 0.95, 0.84), 0.45);
	}
	COLOR = vec4(rgb, total_a);
}
"""
	return _ko_burst_shader

static func create_ko_burst_material(accent: Color) -> ShaderMaterial:
	if DisplayServer.get_name() == "headless":
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _get_ko_burst_shader()
	mat.set_shader_parameter("accent_col", accent)
	mat.set_shader_parameter("gold_col", COL_GOLD)
	mat.set_shader_parameter("burst_time", 0.0)
	mat.set_shader_parameter("burst_scale", 1.0)
	return mat

static func make_keycap_style(accent: Color = COL_GOLD) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.30 + 0.06, accent.g * 0.24 + 0.05, accent.b * 0.20 + 0.05, 0.98)
	st.border_color = COL_INK_PURE
	st.border_width_left = 2
	st.border_width_top = 1
	st.border_width_right = 2
	st.border_width_bottom = 3
	st.set_corner_radius_all(2)
	st.skew = Vector2(-0.14, 0.0)
	st.content_margin_left = 5
	st.content_margin_right = 5
	st.content_margin_top = 1
	st.content_margin_bottom = 1
	return st

static func parse_accessory_command_rows(acc_id: CharacterStyleData.AccessoryId, style_cfg: Dictionary, acc_cfg: Dictionary) -> Array[Dictionary]:
	# Crisp 6-row cheat-sheet data (C / X / Z+C / Z+X / Z+XC / Q 각성) for all 19 accessories!
	var c_moves: Array = style_cfg.get("c_combo", [])
	var x_moves: Array = style_cfg.get("x_combo", [])
	var c_txt := str(c_moves[0].get("label", "약연타")) if c_moves.size() > 0 else "약연타"
	var x_txt := str(x_moves[0].get("label", "강타/띄우기")) if x_moves.size() > 0 else "강타/띄우기"

	var zc := "견제 필살기"
	var zx := "강력 브레이크"
	var zxc := "초필살기"
	match acc_id:
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
			c_txt = "화권 연타"
			x_txt = "화염 어퍼컷"
			zc = "화권(火拳) 관통포"
			zx = "염계 화염기둥"
			zxc = "대염제 (大炎帝)"
		CharacterStyleData.AccessoryId.CYBER_BLADE:
			c_txt = "광선검 연타"
			x_txt = "사이버 런지"
			zc = "2연발 검기"
			zx = "가드무시 레이저"
			zxc = "사이버 일섬 참격"
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
			c_txt = "중력 해머 연타"
			x_txt = "중력 올려치기"
			zc = "중력장 끌어당기기"
			zx = "그라비티 스매시"
			zxc = "중력 메테오 낙하"
		CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
			c_txt = "뇌전 수갑 연타"
			x_txt = "카미라 어퍼"
			zc = "비뢰신 배후 이동"
			zx = "치도리 번개 관통"
			zxc = "기린(麒麟) 낙뢰"
		CharacterStyleData.AccessoryId.WIND_KATANA:
			c_txt = "삼도류 참격 3연"
			x_txt = "용권 올려베기"
			zc = "108번뇌봉 검기"
			zx = "조준 용권 회오리"
			zxc = "오의 · 삼천세계"
		CharacterStyleData.AccessoryId.RUBBER_FIST:
			c_txt = "신축 고무 펀치"
			x_txt = "고무 도끼 올려치기"
			zc = "8m 고무 피스톨"
			zx = "쌍팔 고무 바주카"
			zxc = "기어2 제트 개틀링"
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			c_txt = "분신 체술 / 구미발톱"
			x_txt = "분신 올려차기"
			zc = "그림자 분신 협공"
			zx = "대옥 나선환 돌진"
			zxc = "풍둔 나선수리검"
		CharacterStyleData.AccessoryId.ADMIRAL_MAGMA:
			c_txt = "마그마 펀치"
			x_txt = "용암 분출 어퍼"
			zc = "명구(冥狗) 돌진"
			zx = "대분화 (가드브레이크)"
			zxc = "유성화산 5연발"
		CharacterStyleData.AccessoryId.ADMIRAL_ICE:
			c_txt = "빙결 펀치"
			x_txt = "아이스 사벨"
			zc = "파르티잔 5연창"
			zx = "아이스 타임 (빙결)"
			zxc = "아이스 에이지"
		CharacterStyleData.AccessoryId.ADMIRAL_LIGHT:
			c_txt = "광속 킥 · 천총운검"
			x_txt = "광속 올려차기"
			zc = "야타의 거울 순보"
			zx = "천총운검 3연베기"
			zxc = "야사카니의 곡옥"
		CharacterStyleData.AccessoryId.OP_LAW:
			c_txt = "키코쿠 절단"
			x_txt = "메스 올려베기"
			zc = "ROOM 샴블즈 배후"
			zx = "라디오 나이프"
			zxc = "ROOM 감마 나이프"
		CharacterStyleData.AccessoryId.OP_SHANKS:
			c_txt = "그리폰 패기 참격"
			x_txt = "패왕 올려베기"
			zc = "패기 섬광참"
			zx = "패왕색 위압 (흑적)"
			zxc = "신피(神避 · 카무사리)"
		CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			c_txt = "까마귀 분신 연격"
			x_txt = "환술 배후 베기"
			zc = "호화구(豪火球) 폭격"
			zx = "아마테라스 (흑염)"
			zxc = "스사노오 토츠카의 검"
		CharacterStyleData.AccessoryId.NARUTO_PAIN:
			c_txt = "흑봉 찌르기"
			x_txt = "척력 올려치기"
			zc = "만상천인 (끌어당김)"
			zx = "신라천정 (전방위)"
			zxc = "지폭천성 (행성압축)"
		CharacterStyleData.AccessoryId.LOL_YASUO:
			c_txt = "강철 검기 3연참"
			x_txt = "질풍 역베기 띄우기"
			zc = "강철 폭풍 회오리"
			zx = "질풍검(E) 쇄도"
			zxc = "최후의 숨결 (R)"
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			c_txt = "용권 일격 연타"
			x_txt = "선풍각 띄우기"
			zc = "음파 · 공명의 일격"
			zx = "폭풍 강타 (E)"
			zxc = "용의 분노 (R 링아웃)"
		CharacterStyleData.AccessoryId.LOL_ZED:
			c_txt = "쌍표창 그림자 베기"
			x_txt = "그림자 올려베기"
			zc = "예리한 표창 3연발"
			zx = "살아있는 그림자"
			zxc = "죽음의 표식 (R)"
		CharacterStyleData.AccessoryId.LOL_LUX:
			c_txt = "별빛 광탄 연사"
			x_txt = "프리즘 올려치기"
			zc = "빛의 속박 (Q 고정)"
			zx = "광휘의 특이점 (E)"
			zxc = "최후의 섬광 (R 빔)"
		CharacterStyleData.AccessoryId.OP_KAIDO:
			c_txt = "뇌명 팔재계 연타"
			x_txt = "대위덕 올려치기"
			zc = "열식 보로 브레스"
			zx = "괴풍 5갈래 칼날"
			zxc = "화룡대거 · 승룡화염"

	var awk := CharacterStyleData.get_awakening_info(acc_id)
	var awk_title := str(awk.get("title", "각성 변신")).replace("!!", "")
	var acc_col: Color = acc_cfg.get("color", COL_GOLD)

	return [
		{"key": "C", "move": c_txt, "col": COL_SUBTEXT},
		{"key": "X", "move": x_txt, "col": COL_SUBTEXT},
		{"key": "Z+C", "move": zc, "col": COL_SKY_ACCENT},
		{"key": "Z+X", "move": zx, "col": COL_VERMILION},
		{"key": "Z+XC", "move": zxc, "col": COL_GOLD},
		{"key": "Q", "move": awk_title, "col": acc_col.lightened(0.22)},
	]

# ==============================================================================
# PROCEDURAL 9-SLICE CHAMFERED SHONEN FRAME & 3D ARCADE BUTTON TEXTURES
# ==============================================================================

static func _get_chamfer_panel_tex(
	fill_top: Color,
	fill_bot: Color,
	rim_col: Color,
	ink_col: Color,
	cut: int,
	shadow_px: int,
	hatch: bool,
	left_accent_w: int = 0,
	left_accent_col: Color = Color.TRANSPARENT
) -> ImageTexture:
	var key := "p:%s:%s:%s:%s:%d:%d:%s:%d:%s" % [
		fill_top.to_html(true), fill_bot.to_html(true), rim_col.to_html(true),
		ink_col.to_html(true), cut, shadow_px, str(hatch), left_accent_w, left_accent_col.to_html(true)
	]
	if _tex_cache.has(key):
		return _tex_cache[key]

	var w := 64
	var h := 64
	var bx := w - shadow_px
	var by := h - shadow_px
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)

	for py in h:
		for px in w:
			var out_c := Color(0.0, 0.0, 0.0, 0.0)
			# Signed distance to 45-degree chamfered rectangle (top-left & bottom-right cut!)
			var in_body := _inside_chamfer(px, py, bx, by, cut, 0)
			if in_body:
				var in_ink := not _inside_chamfer(px, py, bx, by, cut, 2)
				var in_rim := (not in_ink) and (not _inside_chamfer(px, py, bx, by, cut, 4))
				if in_ink:
					out_c = ink_col
				elif in_rim:
					# Brighter top/left specular rim, darker bottom/right rim for crisp arcade depth
					var top_left := (py < 6 or px < 6 or (px + py) < (cut + 6))
					out_c = rim_col if top_left else rim_col.darkened(0.45)
				else:
					var t := clampf(float(py) / float(maxi(by - 1, 1)), 0.0, 1.0)
					var c := fill_top.lerp(fill_bot, t)
					# Optional diagonal manga hatching grain
					if hatch and (((px + py) % 6) == 0):
						c = c.darkened(0.11)
					# Optional bold left slash accent bar
					if left_accent_w > 0 and px < (4 + left_accent_w):
						c = left_accent_col.lerp(left_accent_col.darkened(0.18), t)
					out_c = c
			elif shadow_px > 0:
				# Hard solid manga drop shadow offset by (+shadow_px, +shadow_px)
				var sx := px - shadow_px
				var sy := py - shadow_px
				if sx >= 0 and sy >= 0 and _inside_chamfer(sx, sy, bx, by, cut, 0):
					out_c = Color(0.02, 0.015, 0.025, 0.88)

			var off := (py * w + px) * 4
			bytes[off]     = clampi(int(round(out_c.r * 255.0)), 0, 255)
			bytes[off + 1] = clampi(int(round(out_c.g * 255.0)), 0, 255)
			bytes[off + 2] = clampi(int(round(out_c.b * 255.0)), 0, 255)
			bytes[off + 3] = clampi(int(round(out_c.a * 255.0)), 0, 255)

	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func _get_arcade_btn_tex(
	top_col: Color,
	bot_col: Color,
	lip_col: Color,
	rim_col: Color,
	cut: int,
	lip_h: int,
	pressed: bool
) -> ImageTexture:
	var key := "b:%s:%s:%s:%s:%d:%d:%s" % [
		top_col.to_html(true), bot_col.to_html(true), lip_col.to_html(true),
		rim_col.to_html(true), cut, lip_h, str(pressed)
	]
	if _tex_cache.has(key):
		return _tex_cache[key]

	var w := 72
	var h := 48
	var y_shift := 2 if pressed else 0
	var active_lip := maxi(1, lip_h - 2) if pressed else lip_h
	var face_h := h - active_lip - y_shift
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)

	for py in h:
		for px in w:
			var out_c := Color(0.0, 0.0, 0.0, 0.0)
			var fy := py - y_shift
			var in_total := (fy >= 0 and _inside_chamfer(px, fy, w, h - y_shift, cut, 0))
			if in_total:
				var in_outer_ink := not _inside_chamfer(px, fy, w, h - y_shift, cut, 2)
				if in_outer_ink:
					out_c = COL_INK_PURE
				elif fy >= face_h:
					# 3D bottom arcade push-lip bevel
					out_c = lip_col
				else:
					var in_face_rim := (fy < 4 or px < 4 or px >= w - 4 or fy >= face_h - 2 or (px + fy) < (cut + 4))
					if in_face_rim:
						out_c = rim_col if fy < 6 else lip_col.lightened(0.16)
					else:
						var t := clampf(float(fy) / float(maxi(face_h - 1, 1)), 0.0, 1.0)
						var c := top_col.lerp(bot_col, t)
						# Glossy arcade upper-third highlight band
						if t < 0.36:
							c = c.lightened(0.15 * (1.0 - t / 0.36))
						# Crisp manga diagonal sheen accent
						if ((px + fy * 2) % 28) < 3 and t < 0.65:
							c = c.lightened(0.09)
						out_c = c

			var off := (py * w + px) * 4
			bytes[off]     = clampi(int(round(out_c.r * 255.0)), 0, 255)
			bytes[off + 1] = clampi(int(round(out_c.g * 255.0)), 0, 255)
			bytes[off + 2] = clampi(int(round(out_c.b * 255.0)), 0, 255)
			bytes[off + 3] = clampi(int(round(out_c.a * 255.0)), 0, 255)

	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func _inside_chamfer(px: int, py: int, bw: int, bh: int, cut: int, inset: int) -> bool:
	if px < inset or py < inset or px >= bw - inset or py >= bh - inset:
		return false
	# 45-degree chamfer on top-left and bottom-right corners (classic shonen arcade cut)
	if (px - inset) + (py - inset) < cut:
		return false
	if ((bw - 1 - inset) - px) + ((bh - 1 - inset) - py) < cut:
		return false
	return true

# ==============================================================================
# STYLEBOX BUILDERS
# ==============================================================================

static func make_panel_box(
	accent: Color = COL_WARM_RIM,
	cut: int = 10,
	pad_x: int = 10,
	pad_y: int = 9,
	fill_top: Color = Color(0.145, 0.115, 0.135, 0.98),
	fill_bot: Color = Color(0.095, 0.075, 0.092, 0.98),
	shadow_px: int = 3
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _get_chamfer_panel_tex(fill_top, fill_bot, accent, COL_INK_PURE, cut, shadow_px, true)
	var m := float(cut + 5)
	sb.texture_margin_left = m
	sb.texture_margin_top = m
	sb.texture_margin_right = m + float(shadow_px)
	sb.texture_margin_bottom = m + float(shadow_px)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x + shadow_px)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y + shadow_px)
	return sb

static func make_sub_panel_box(accent: Color = COL_IRON_BORDER, pad_x: int = 9, pad_y: int = 6) -> StyleBoxTexture:
	return make_panel_box(
		accent,
		6,
		pad_x,
		pad_y,
		Color(0.088, 0.070, 0.085, 0.97),
		Color(0.058, 0.046, 0.058, 0.98),
		2
	)

static func make_header_bar_box(accent: Color = COL_VERMILION) -> StyleBoxTexture:
	return make_panel_box(
		accent,
		11,
		14,
		7,
		Color(0.165, 0.118, 0.132, 0.99),
		Color(0.082, 0.062, 0.078, 0.99),
		3
	)

static func make_header_strip_box(accent: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	var top_c := Color(accent.r * 0.34 + 0.09, accent.g * 0.28 + 0.07, accent.b * 0.26 + 0.08, 0.99)
	var bot_c := Color(accent.r * 0.18 + 0.05, accent.g * 0.15 + 0.04, accent.b * 0.15 + 0.05, 0.99)
	sb.texture = _get_chamfer_panel_tex(top_c, bot_c, accent.lightened(0.20), COL_INK_PURE, 8, 2, true, 6, accent)
	var m := 13.0
	sb.texture_margin_left = m + 4.0
	sb.texture_margin_top = m
	sb.texture_margin_right = m + 2.0
	sb.texture_margin_bottom = m + 2.0
	sb.content_margin_left = 14.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 6.0
	return sb

static func make_arcade_btn_box(
	base_col: Color,
	state: String = "normal",
	cut: int = 9,
	pad_x: int = 14,
	pad_y: int = 7,
	lip_h: int = 4
) -> StyleBoxTexture:
	var top_c := base_col.lightened(0.14)
	var bot_c := base_col.darkened(0.16)
	var lip_c := base_col.darkened(0.46)
	var rim_c := base_col.lightened(0.42)
	var is_pressed := (state == "pressed")
	if state == "hover":
		top_c = base_col.lightened(0.24)
		bot_c = base_col.darkened(0.04)
		rim_c = COL_GOLD_PALE
	elif is_pressed:
		top_c = base_col.darkened(0.08)
		bot_c = base_col.darkened(0.26)
	elif state == "focus":
		rim_c = COL_GOLD_PALE

	var sb := StyleBoxTexture.new()
	sb.texture = _get_arcade_btn_tex(top_c, bot_c, lip_c, rim_c, cut, lip_h, is_pressed)
	var m := float(cut + 4)
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m + float(lip_h)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y + (2 if is_pressed else 0))
	sb.content_margin_bottom = float(pad_y + lip_h - (2 if is_pressed else 0))
	return sb

static func make_well_box(border_col: Color = COL_IRON_BORDER, pad_x: int = 8, pad_y: int = 5) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = COL_BG_WELL
	st.border_color = border_col
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.set_corner_radius_all(2)
	st.content_margin_left = float(pad_x)
	st.content_margin_right = float(pad_x)
	st.content_margin_top = float(pad_y)
	st.content_margin_bottom = float(pad_y)
	return st

static func make_shonen_card_style(
	active: bool,
	accent: Color,
	show_left_swatch: bool = false,
	hovered: bool = false
) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	if active:
		# High-contrast Shonen Active Plate: warm fiery tint + bold gold/accent trim + hard ink bottom edge
		st.bg_color = Color(accent.r * 0.44 + 0.14, accent.g * 0.36 + 0.08, accent.b * 0.28 + 0.06, 0.98)
		st.border_color = COL_GOLD if accent.get_luminance() < 0.35 else accent.lightened(0.28)
		st.border_width_left = 5
		st.border_width_top = 2
		st.border_width_right = 2
		st.border_width_bottom = 3
		st.shadow_color = Color(0.02, 0.01, 0.02, 0.78)
		st.shadow_size = 2
		st.shadow_offset = Vector2(2, 2)
	else:
		# Uniform dark iron-ink slot (solid ink border all around — ZERO rainbow 1px outline noise!)
		st.bg_color = COL_IRON_IDLE.lightened(0.08) if hovered else COL_IRON_IDLE
		st.border_color = COL_WARM_RIM if hovered else COL_INK_PURE
		st.border_width_left = 2
		st.border_width_top = 1
		st.border_width_right = 2
		st.border_width_bottom = 3
		st.shadow_color = Color(0.02, 0.01, 0.02, 0.55)
		st.shadow_size = 1
		st.shadow_offset = Vector2(1, 2)
	if hovered and active:
		st.bg_color = st.bg_color.lightened(0.10)
	# Crisp angular fighting-game corners (never puffy rounded pills)
	st.corner_radius_top_left = 2
	st.corner_radius_top_right = 4
	st.corner_radius_bottom_right = 2
	st.corner_radius_bottom_left = 4
	st.content_margin_left = 12 if show_left_swatch else 8
	st.content_margin_right = 8
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	return st

static func make_shonen_tab_style(active: bool, accent: Color, hovered: bool = false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.skew = Vector2(-0.18, 0.0)
	if active:
		st.bg_color = accent.darkened(0.06) if not hovered else accent.lightened(0.08)
		st.border_color = COL_INK_PURE
		st.border_width_left = 2
		st.border_width_top = 2
		st.border_width_right = 2
		st.border_width_bottom = 4
		st.shadow_color = Color(0.02, 0.01, 0.02, 0.85)
		st.shadow_size = 2
		st.shadow_offset = Vector2(3, 3)
	else:
		st.bg_color = Color(0.16, 0.13, 0.15, 0.96) if not hovered else Color(0.24, 0.19, 0.21, 0.98)
		st.border_color = COL_INK_PURE
		st.border_width_left = 2
		st.border_width_top = 2
		st.border_width_right = 2
		st.border_width_bottom = 3
	st.set_corner_radius_all(2)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	return st

static func make_enrage_warning_style(border_col: Color = COL_CRIMSON) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.22, 0.04, 0.06, 0.96)
	st.border_color = border_col
	st.border_width_left = 5
	st.border_width_top = 2
	st.border_width_right = 5
	st.border_width_bottom = 3
	st.set_corner_radius_all(2)
	st.skew = Vector2(-0.10, 0.0)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	st.shadow_size = 3
	st.shadow_offset = Vector2(2, 2)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
	return st

static func make_reward_card_style(accent: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.14 + 0.075, accent.g * 0.12 + 0.062, accent.b * 0.14 + 0.078, 0.98)
	st.border_color = accent
	st.border_width_left = 4
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 3
	st.set_corner_radius_all(3)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	st.shadow_size = 2
	st.shadow_offset = Vector2(2, 2)
	st.shadow_color = Color(0.02, 0.01, 0.03, 0.72)
	return st

static func make_rank_stage_style(rank_col: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(rank_col.r * 0.16 + 0.06, rank_col.g * 0.14 + 0.05, rank_col.b * 0.14 + 0.06, 0.98)
	st.border_color = rank_col
	st.border_width_left = 3
	st.border_width_top = 3
	st.border_width_right = 3
	st.border_width_bottom = 5
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	st.shadow_size = 3
	st.shadow_offset = Vector2(2, 3)
	st.shadow_color = Color(0.02, 0.01, 0.02, 0.85)
	return st

static func build_shonen_theme() -> Theme:
	var t := Theme.new()
	t.default_font = get_regular_font()
	t.default_font_size = 14

	# Sunken ink-well LineEdit
	var le_norm := make_well_box(COL_IRON_BORDER, 8, 5)
	var le_foc := make_well_box(COL_GOLD, 8, 5)
	le_foc.set_border_width_all(2)
	t.set_stylebox("normal", "LineEdit", le_norm)
	t.set_stylebox("focus", "LineEdit", le_foc)
	t.set_font("font", "LineEdit", get_ui_font())
	t.set_font_size("font_size", "LineEdit", 14)
	t.set_color("font_color", "LineEdit", COL_IVORY)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.56, 0.50, 0.48))
	t.set_color("caret_color", "LineEdit", COL_GOLD)

	# Slim Shonen ScrollBar (warm amber/iron instead of default Godot gray)
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.05, 0.04, 0.05, 0.85)
	sb_track.content_margin_left = 3
	sb_track.content_margin_right = 3
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.48, 0.36, 0.28, 0.92)
	sb_grab.border_color = COL_INK_PURE
	sb_grab.set_border_width_all(1)
	sb_grab.set_corner_radius_all(1)
	var sb_grab_hi := sb_grab.duplicate()
	sb_grab_hi.bg_color = COL_GOLD
	t.set_stylebox("scroll", "VScrollBar", sb_track)
	t.set_stylebox("grabber", "VScrollBar", sb_grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb_grab_hi)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb_grab_hi)
	return t
