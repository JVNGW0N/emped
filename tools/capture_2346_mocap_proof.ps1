param(
    [string]$OutDir = "$env:TEMP\herocraft_2346_proof",
    [string]$ArchiveDir = "C:\dev\emped_videos",
    [string]$ProjectPath = "C:\dev\emped",
    [string]$GodotExe = "",
    [switch]$SkipVideo,
    [switch]$SkipCompare
)

# ==============================================================================
# BioForge x HeroCraft — Gate 3: 2346 P0 Mixamo Mocap Proof Capture Pipeline
# Produces:
#   1) Archive 30fps MP4:  <ArchiveDir>\herocraft_2346_balanced_ccc_xx_30fps.mp4
#   2) Web MP4 (<= 4 MB):  <OutDir>\herocraft_2346_balanced_ccc_xx_30fps_web.mp4
#   3) Host vs Guest PNG:  <OutDir>\host_vs_guest_motion_compare.png (RGBA8 Forward+)
# All temporary .gd scripts and raw .avi files live strictly inside $env:TEMP
# and are guaranteed cleaned up in try/finally (ZERO temp files left in repo!).
# ==============================================================================

$ErrorActionPreference = "Stop"

function Resolve-GodotExe {
    param([string]$ExplicitPath)
    if ($ExplicitPath -and (Test-Path $ExplicitPath)) {
        return (Resolve-Path $ExplicitPath).Path
    }
    $candidates = @(
        "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
        "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) {
            return $c
        }
    }
    foreach ($cmdName in @("Godot_v4.7.2-stable_win64_console.exe", "godot4", "godot")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    throw "Godot 4.7.2 console executable not found. Pass -GodotExe explicitly."
}

function Resolve-ToolExe {
    param([string]$ToolName)
    $cmd = Get-Command $ToolName -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $exeName = if ($ToolName.EndsWith(".exe")) { $ToolName } else { "$ToolName.exe" }
    $directCandidates = @(
        "$env:LOCALAPPDATA\Microsoft\WinGet\Links\$exeName",
        "$env:USERPROFILE\scoop\shims\$exeName",
        "$env:USERPROFILE\scoop\apps\ffmpeg\current\bin\$exeName",
        "C:\ProgramData\chocolatey\bin\$exeName",
        "C:\ffmpeg\bin\$exeName"
    )
    foreach ($c in $directCandidates) {
        if ($c -and (Test-Path $c)) {
            return $c
        }
    }

    $wingetPkgs = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages"
    if (Test-Path $wingetPkgs) {
        $found = Get-ChildItem -Path $wingetPkgs -Filter $exeName -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    throw "Required tool '$ToolName' not found in PATH or standard WinGet/Scoop locations."
}

$resolvedGodot = Resolve-GodotExe -ExplicitPath $GodotExe
$resolvedFfmpeg = Resolve-ToolExe -ToolName "ffmpeg"
$resolvedFfprobe = Resolve-ToolExe -ToolName "ffprobe"

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path $ArchiveDir | Out-Null

$tempWork = Join-Path $env:TEMP ("herocraft_2346_proof_tmp_" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempWork | Out-Null

$prevCaptureEnv = $env:HEROCRAFT_CAPTURE_DIR
$archiveMp4 = Join-Path $ArchiveDir "herocraft_2346_balanced_ccc_xx_30fps.mp4"
$webMp4 = Join-Path $OutDir "herocraft_2346_balanced_ccc_xx_30fps_web.mp4"
$comparePng = Join-Path $OutDir "host_vs_guest_motion_compare.png"

try {
    # ==========================================================================
    # (a) Forward+ GPU 30fps Capture: Balanced C-C-C + X-X + C-C-X Demo
    # ==========================================================================
    if (-not $SkipVideo) {
        $rawAvi = Join-Path $tempWork "_raw_2346_balanced_30fps.avi"
        $capScript = Join-Path $tempWork "capture_2346_balanced_demo.gd"

        $gdSource = @'
extends SceneTree

# Temporary external capture director (runs in %TEMP%, never stored in C:\dev\emped)
# Records BioForge x HeroCraft Balanced (평범이) C-C-C, X-X, and C-C-X @ 30fps Forward+

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const FONT_PATH := "res://assets/fonts/NanumGothic-Regular.ttf"
const TOTAL_FRAMES := 330 # 11.00s @ 30fps

var _frame: int = 0
var _main: MainGame = null
var _held_keys: Dictionary = {}
var _pending_releases: Array[Dictionary] = []
var _banner_lbl: Label = null
var _meta_lbl: Label = null
var _phase_label: String = "준비"

func _initialize() -> void:
	var packed := load("res://main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	call_deferred("_setup_overlay")

func _setup_overlay() -> void:
	if _main == null or not is_instance_valid(_main):
		return
	if is_instance_valid(_main.hud):
		_main.hud.close_all_modals()
		_main.hud.set_command_sheet_open(false)
	if _main.tutorial != null and _main.tutorial.active:
		_main.tutorial.stop_tutorial(false)

	var cl := CanvasLayer.new()
	cl.layer = 120
	_main.add_child(cl)

	var box := ColorRect.new()
	box.color = Color(0.05, 0.07, 0.13, 0.86)
	box.position = Vector2(20.0, 592.0)
	box.size = Vector2(710.0, 62.0)
	cl.add_child(box)

	var bar := ColorRect.new()
	bar.color = Color(0.22, 0.90, 1.0, 1.0)
	bar.position = Vector2(20.0, 592.0)
	bar.size = Vector2(710.0, 4.0)
	cl.add_child(bar)

	var ui_font: Font = load(FONT_PATH) as Font if FileAccess.file_exists(FONT_PATH) else null

	_banner_lbl = Label.new()
	_banner_lbl.text = "BioForge × HeroCraft  |  평범이 실모캡 검수 (30fps Forward+)"
	_banner_lbl.position = Vector2(34.0, 600.0)
	_banner_lbl.size = Vector2(682.0, 24.0)
	_banner_lbl.add_theme_color_override("font_color", Color(0.32, 0.94, 1.0))
	_banner_lbl.add_theme_font_size_override("font_size", 17)
	if ui_font != null:
		_banner_lbl.add_theme_font_override("font", ui_font)
	cl.add_child(_banner_lbl)

	_meta_lbl = Label.new()
	_meta_lbl.text = "초기화 중..."
	_meta_lbl.position = Vector2(34.0, 626.0)
	_meta_lbl.size = Vector2(682.0, 22.0)
	_meta_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	_meta_lbl.add_theme_font_size_override("font_size", 14)
	if ui_font != null:
		_meta_lbl.add_theme_font_override("font", ui_font)
	cl.add_child(_meta_lbl)

func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	if pressed:
		_held_keys[code] = true
	else:
		_held_keys.erase(code)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _tap_key(code: Key, hold_render_frames: int = 1) -> void:
	_key(code, true)
	_pending_releases.append({"frame": _frame + hold_render_frames, "code": code})

func _release_all() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	_pending_releases.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _tick_releases() -> void:
	var keep: Array[Dictionary] = []
	for item in _pending_releases:
		if _frame >= int(item["frame"]):
			_key(item["code"] as Key, false)
		else:
			keep.append(item)
	_pending_releases = keep

func _reset_duel_pose(dist: float, phase_txt: String) -> void:
	_release_all()
	_phase_label = phase_txt
	if _main == null or not is_instance_valid(_main):
		return
	var p: PlayerFighter = _main.player
	var e: EnemyAIFighter = _main.enemy_ai
	if not is_instance_valid(p) or not is_instance_valid(e):
		return
	p.touch_release_all()
	p.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	p.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	e.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	e.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	p.training_infinite_mp = true
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	p.max_hp = 500.0
	p.hp = 500.0
	e.max_hp = 500.0
	e.hp = 500.0
	p.mp = 50.0
	if is_instance_valid(_main.camera_rig):
		_main.camera_rig.base_offset = Vector3(0.0, 4.8, 7.6)
		_main.camera_rig._active_base_offset = Vector3(0.0, 4.8, 7.6)
		_main.camera_rig.pitch_degrees = -26.5
		if _main.camera_rig.camera != null:
			_main.camera_rig.camera.rotation_degrees = Vector3(-26.5, 0.0, 0.0)
		_main.camera_rig.set_targets(p, e)
		_main.camera_rig.position = Vector3(0.0, 4.8, 7.6)

func _current_clip(f: FighterBase) -> String:
	if f == null or f.sd_rig == null:
		return ""
	if f.sd_rig._anim_player != null and is_instance_valid(f.sd_rig._anim_player):
		var c := str(f.sd_rig._anim_player.current_animation)
		if c != "":
			return c
	return str(f.sd_rig._current_anim)

func _process(_delta: float) -> bool:
	_tick_releases()

	if _main == null or not is_instance_valid(_main):
		_frame += 1
		return false

	if _frame == 4:
		if is_instance_valid(_main.hud):
			_main.hud.close_all_modals()
			_main.hud.set_command_sheet_open(false)
		if _main.tutorial != null and _main.tutorial.active:
			_main.tutorial.stop_tutorial(false)
		_main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
		_main.match_stocks = 3
		_main.items_enabled = false
		_main.start_mode(MainGame.GameMode.DUEL_1V1)
	elif _frame == 12:
		if is_instance_valid(_main.hud):
			_main.hud.close_all_modals()
			_main.hud.set_command_sheet_open(false)
			_main.hud.reset_banners()
		_reset_duel_pose(1.55, "Scene 1: C → C → C (잽 → 크로스 → 훅)")
	# Scene 1: C -> C -> C (3-hit chain + full recovery)
	elif _frame == 24:
		_tap_key(KEY_C, 1) # C1
	elif _frame == 34:
		_tap_key(KEY_C, 1) # C2
	elif _frame == 45:
		_tap_key(KEY_C, 1) # C3

	# Scene 2: X -> X (strong kick -> bounce kick + full recovery)
	elif _frame == 114:
		_reset_duel_pose(1.60, "Scene 2: X → X (강발차기 → 바운드 발차기)")
	elif _frame == 130:
		_tap_key(KEY_X, 1) # X1
	elif _frame == 145:
		_tap_key(KEY_X, 1) # X2

	# Scene 3: C -> C -> X (Balanced signature bounce branch)
	elif _frame == 216:
		_reset_duel_pose(1.55, "Scene 3: C → C → X (평범이 지정 바운딩 분기)")
	elif _frame == 232:
		_tap_key(KEY_C, 1) # C1
	elif _frame == 242:
		_tap_key(KEY_C, 1) # C2
	elif _frame == 253:
		_tap_key(KEY_X, 1) # CX bounce branch

	if _meta_lbl != null and is_instance_valid(_main.player):
		var p := _main.player
		var mv_id := str(p._active_move.get("id", "idle")) if p.state == FighterBase.State.ATTACK else "idle"
		var ph := p._attack_phase if p.state == FighterBase.State.ATTACK else "-"
		_meta_lbl.text = "%s  |  Move: %s (%s)  |  Clip: %s  |  F#%03d" % [
			_phase_label, mv_id, ph, _current_clip(p), _frame
		]

	if _frame >= TOTAL_FRAMES:
		_release_all()
		print("[CAPTURE_2346] Finished %d frames (%.2fs @ 30fps)" % [_frame, float(_frame) / 30.0])
		if is_instance_valid(_main):
			_main.queue_free()
		quit(0)
		return true

	_frame += 1
	return false
'@
        Set-Content -Path $capScript -Value $gdSource -Encoding UTF8

        Write-Host "[1/3] Recording 30fps Forward+ Balanced C-C-C / X-X / C-C-X via Godot --write-movie..."
        & $resolvedGodot --path $ProjectPath --rendering-method forward_plus --resolution 1280x720 --write-movie $rawAvi --fixed-fps 30 --disable-vsync -s $capScript
        if ($LASTEXITCODE -ne 0) {
            throw "Godot Forward+ movie capture failed with exit code $LASTEXITCODE"
        }
        if (-not (Test-Path $rawAvi)) {
            throw "Raw AVI not created at $rawAvi"
        }

        $hasAudioRaw = (& $resolvedFfprobe -v error -select_streams a -show_entries stream=codec_type -of default=noprint_wrappers=1:nokey=1 $rawAvi | Out-String).Trim()
        $hasAudio = ($hasAudioRaw -match "audio")

        Write-Host "[2/3] Encoding Archive MP4 -> $archiveMp4"
        $archArgs = @(
            "-y", "-v", "error", "-ss", "0.30", "-i", $rawAvi,
            "-vf", "scale=1280:720:flags=lanczos:in_range=full:out_range=tv,fps=30,format=yuv420p",
            "-c:v", "libx264", "-preset", "medium", "-crf", "20",
            "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
            "-r", "30", "-movflags", "+faststart"
        )
        if ($hasAudio) {
            $archArgs += @("-c:a", "aac", "-b:a", "128k", "-ar", "48000")
        } else {
            $archArgs += @("-an")
        }
        $archArgs += @($archiveMp4)
        & $resolvedFfmpeg @archArgs
        if ($LASTEXITCODE -ne 0) {
            throw "ffmpeg archive MP4 encode failed with exit code $LASTEXITCODE"
        }

        Write-Host "[2/3] Encoding Web-lightweight MP4 (<= 4 MB) -> $webMp4"
        $webArgs = @(
            "-y", "-v", "error", "-ss", "0.30", "-i", $rawAvi,
            "-vf", "scale=1280:720:flags=lanczos:in_range=full:out_range=tv,fps=30,format=yuv420p",
            "-c:v", "libx264", "-preset", "slow", "-crf", "26",
            "-maxrate", "2200k", "-bufsize", "4400k",
            "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
            "-r", "30", "-movflags", "+faststart"
        )
        if ($hasAudio) {
            $webArgs += @("-c:a", "aac", "-b:a", "96k", "-ar", "44100")
        } else {
            $webArgs += @("-an")
        }
        $webArgs += @($webMp4)
        & $resolvedFfmpeg @webArgs
        if ($LASTEXITCODE -ne 0) {
            throw "ffmpeg web MP4 encode failed with exit code $LASTEXITCODE"
        }

        # Enforce strict <= 4 MB web cap automatically
        $maxWebBytes = 4 * 1024 * 1024
        $webSize = (Get-Item $webMp4).Length
        if ($webSize -gt $maxWebBytes) {
            Write-Host ("  Web MP4 ({0:F2} MB) > 4.00 MB — re-encoding at 960x540 CRF 29..." -f ($webSize / 1MB))
            $webRetryArgs = @(
                "-y", "-v", "error", "-ss", "0.30", "-i", $rawAvi,
                "-vf", "scale=960:540:flags=lanczos:in_range=full:out_range=tv,fps=30,format=yuv420p",
                "-c:v", "libx264", "-preset", "slow", "-crf", "29",
                "-maxrate", "1500k", "-bufsize", "3000k",
                "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
                "-r", "30", "-movflags", "+faststart", "-an",
                $webMp4
            )
            & $resolvedFfmpeg @webRetryArgs
            if ($LASTEXITCODE -ne 0) {
                throw "ffmpeg web MP4 retry encode failed with exit code $LASTEXITCODE"
            }
            $webSize = (Get-Item $webMp4).Length
            if ($webSize -gt $maxWebBytes) {
                throw ("Web MP4 still exceeds 4 MB limit: {0} bytes" -f $webSize)
            }
        }
    }

    # ==========================================================================
    # (b) Forward+ GPU Side-by-Side Host vs Guest Compare PNG (Gate 2 Visual)
    # ==========================================================================
    if (-not $SkipCompare) {
        Write-Host "[3/3] Capturing Host vs Guest Side-by-Side Forward+ PNG -> $comparePng"
        $env:HEROCRAFT_CAPTURE_DIR = $OutDir
        & $resolvedGodot --path $ProjectPath --rendering-method forward_plus --resolution 1280x500 -s tests/verify_host_guest_visual_motion.gd
        if ($LASTEXITCODE -ne 0) {
            throw "verify_host_guest_visual_motion.gd (Forward+ GPU) failed with exit code $LASTEXITCODE"
        }
        if (-not (Test-Path $comparePng)) {
            throw "Expected side-by-side PNG not found at $comparePng"
        }
    }

    # ==========================================================================
    # Verification Summary
    # ==========================================================================
    Write-Host "=== CAPTURE_2346_MOCAP_PROOF SUMMARY ==="
    if (-not $SkipVideo) {
        foreach ($mp4 in @($archiveMp4, $webMp4)) {
            $szMb = (Get-Item $mp4).Length / 1MB
            Write-Host ("MP4: {0} ({1:F2} MB)" -f $mp4, $szMb)
            & $resolvedFfprobe -v error -show_entries format=duration,size,bit_rate -show_entries stream=codec_type,codec_name,width,height,r_frame_rate,pix_fmt $mp4
        }
    }
    if (-not $SkipCompare) {
        $pngBytes = (Get-Item $comparePng).Length
        Write-Host ("PNG: {0} ({1} bytes)" -f $comparePng, $pngBytes)
    }
    Write-Host "CAPTURE_2346_MOCAP_PROOF_PASS"
}
finally {
    if ($null -eq $prevCaptureEnv -or $prevCaptureEnv -eq "") {
        Remove-Item Env:HEROCRAFT_CAPTURE_DIR -ErrorAction SilentlyContinue
    } else {
        $env:HEROCRAFT_CAPTURE_DIR = $prevCaptureEnv
    }
    if (Test-Path $tempWork) {
        Remove-Item $tempWork -Recurse -Force -ErrorAction SilentlyContinue
    }
}
