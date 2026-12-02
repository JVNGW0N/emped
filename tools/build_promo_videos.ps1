param(
    [string]$ProjectDir = "C:\dev\emped",
    [string]$OutputDir = "C:\dev\emped_videos",
    [string]$GodotExe = "",
    [switch]$SkipCapture,
    [switch]$KeepRawAvi,
    [switch]$ExtractQaFrames
)

$ErrorActionPreference = "Stop"

function Resolve-GodotExe {
    param([string]$ExplicitPath)
    if ($ExplicitPath -and (Test-Path $ExplicitPath)) {
        return (Resolve-Path $ExplicitPath).Path
    }
    $candidates = @(
        "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
        "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64.exe",
        "C:\Users\wjdgu\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) {
            return $c
        }
    }
    $cmd = Get-Command "Godot_v4.7.2-stable_win64_console.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $cmd2 = Get-Command "godot" -ErrorAction SilentlyContinue
    if ($cmd2) { return $cmd2.Source }
    throw "Godot 4.7.2 console executable not found. Pass -GodotExe explicitly."
}

function Assert-Tool {
    param([string]$Name)
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if (-not $cmd) {
        throw "Required tool '$Name' not found in PATH."
    }
}

Assert-Tool "ffmpeg"
Assert-Tool "ffprobe"
$resolvedGodot = Resolve-GodotExe -ExplicitPath $GodotExe

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

$rawAvi = Join-Path $OutputDir "_raw_capture.avi"
$out16x9 = Join-Path $OutputDir "emped_promo_trailer_16x9.mp4"
$out9x16 = Join-Path $OutputDir "emped_reels_vertical_9x16.mp4"
$tempWork = Join-Path $env:TEMP "emped_video_build"
New-Item -ItemType Directory -Force -Path $tempWork | Out-Null

if (-not $SkipCapture) {
    if (Test-Path $rawAvi) {
        Remove-Item $rawAvi -Force
    }
    Write-Host "[1/4] Recording 60fps Forward+ gameplay via Godot --write-movie..."
    & $resolvedGodot --path $ProjectDir --rendering-method forward_plus --write-movie $rawAvi --fixed-fps 60 --disable-vsync -s tools/capture_gameplay_video.gd
    if ($LASTEXITCODE -ne 0) {
        throw "Godot movie capture failed with exit code $LASTEXITCODE"
    }
}

if (-not (Test-Path $rawAvi)) {
    throw "Raw capture AVI not found at $rawAvi"
}

$rawDurStr = (& ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $rawAvi).Trim()
if ($LASTEXITCODE -ne 0 -or -not $rawDurStr) {
    throw "ffprobe failed to read duration from $rawAvi"
}
$rawDur = [double]::Parse($rawDurStr, [System.Globalization.CultureInfo]::InvariantCulture)
$trimStart = 0.25
$trimmedDur = [Math]::Max(2.0, $rawDur - $trimStart)
$fadeOutStart = [Math]::Max(0.5, $trimmedDur - 0.45)
$fadeOutStartStr = $fadeOutStart.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
$trimStartStr = $trimStart.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
Write-Host ("[2/4] Raw AVI duration={0:F2}s -> trimmed={1:F2}s (fadeOut@{2}s)" -f $rawDur, $trimmedDur, $fadeOutStartStr)

# ------------------------------------------------------------------------------
# OUTPUT 1: 16:9 Promo Trailer (1280x720, 60fps, libx264 CRF 21 yuv420p, AAC 192k)
# ------------------------------------------------------------------------------
Write-Host "[3/4] Encoding 16:9 trailer -> $out16x9"
$vf16 = "scale=1280:720:flags=lanczos,fps=60,fade=t=in:st=0:d=0.22,fade=t=out:st=${fadeOutStartStr}:d=0.45,format=yuv420p"
$af16 = "afade=t=in:st=0:d=0.22,afade=t=out:st=${fadeOutStartStr}:d=0.45"

& ffmpeg -y -v error -ss $trimStartStr -i $rawAvi `
    -vf $vf16 -af $af16 `
    -c:v libx264 -preset medium -crf 21 -maxrate 14M -bufsize 28M -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -r 60 `
    -c:a aac -b:a 192k -ar 48000 `
    -movflags +faststart `
    $out16x9
if ($LASTEXITCODE -ne 0) {
    throw "ffmpeg 16:9 encode failed with exit code $LASTEXITCODE"
}

# ------------------------------------------------------------------------------
# OUTPUT 2: 9:16 Vertical Reels (1080x1920, 60fps, Studio Header/Footer Frame)
# ------------------------------------------------------------------------------
Write-Host "[4/4] Building 9:16 Reels studio frame & encoding -> $out9x16"
$overlayPng = Join-Path $tempWork "_reels_overlay.png"
$fontPath = Join-Path $ProjectDir "assets\fonts\NanumGothic-Regular.ttf"
$hasOverlay = $false

$pyCmd = Get-Command "py" -ErrorAction SilentlyContinue
if ($pyCmd -and (Test-Path $fontPath)) {
    $pyScript = Join-Path $tempWork "_make_reels_overlay.py"
    $fontEsc = $fontPath.Replace("\", "\\")
    $outEsc = $overlayPng.Replace("\", "\\")
    $pyCode = @"
from PIL import Image, ImageDraw, ImageFont

W, H = 1080, 1920
TOP_H = 656
GAME_H = 1144
GAME_Y = TOP_H
BOT_Y = GAME_Y + GAME_H

img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# Top ~34.2% dark obsidian-indigo studio gradient header
for y in range(TOP_H):
    t = y / max(1, TOP_H - 1)
    r = int(10 + 10 * t)
    g = int(13 + 12 * t)
    b = int(24 + 18 * t)
    d.line([(0, y), (W, y)], fill=(r, g, b, 255))

# Bottom footer studio bar
for y in range(BOT_Y, H):
    t = (y - BOT_Y) / max(1, H - BOT_Y - 1)
    r = int(16 - 6 * t)
    g = int(18 - 6 * t)
    b = int(30 - 8 * t)
    d.line([(0, y), (W, y)], fill=(r, g, b, 255))

# Top editorial accent stripe (crimson -> gold -> cyan)
d.rectangle([0, 0, 360, 8], fill=(235, 52, 78, 255))
d.rectangle([360, 0, 720, 8], fill=(255, 196, 46, 255))
d.rectangle([720, 0, W, 8], fill=(42, 222, 255, 255))

# Crisp separator lines around 60fps gameplay viewport
d.rectangle([0, GAME_Y - 5, W, GAME_Y], fill=(42, 222, 255, 255))
d.rectangle([0, BOT_Y, W, BOT_Y + 4], fill=(255, 196, 46, 255))

font_path = "$fontEsc"
f_badge = ImageFont.truetype(font_path, 23)
f_title = ImageFont.truetype(font_path, 66)
f_sub = ImageFont.truetype(font_path, 38)
f_pill = ImageFont.truetype(font_path, 24)
f_guide = ImageFont.truetype(font_path, 20)
f_key = ImageFont.truetype(font_path, 23)
f_url = ImageFont.truetype(font_path, 22)

def draw_bold(xy, text, font, fill, stroke=(6, 8, 14, 255), sw=2):
    d.text(xy, text, font=font, fill=fill, stroke_width=sw, stroke_fill=stroke)

def center_x(text, font):
    bbox = d.textbbox((0, 0), text, font=font, stroke_width=2)
    return (W - (bbox[2] - bbox[0])) // 2

# Studio Pill Badge
badge_txt = "EMPED STUDIO  //  60FPS REAL GAMEPLAY"
bx = center_x(badge_txt, f_badge)
d.rounded_rectangle([bx - 22, 32, W - bx + 22, 74], radius=18, fill=(22, 28, 48, 255), outline=(42, 222, 255, 220), width=2)
draw_bold((bx, 40), badge_txt, f_badge, (118, 238, 255, 255), sw=1)

# Main Title & Korean Subtitle
title_txt = "EMPED"
tx = center_x(title_txt, f_title)
draw_bold((tx, 90), title_txt, f_title, (255, 248, 230, 255), stroke=(235, 52, 78, 255), sw=4)

sub_txt = "\uac9f\uc570\u00d7\ub85c\uc0ac \ub2e8\uc77c \uc6a9\ubcd1 \ub09c\ud22c"
sx = center_x(sub_txt, f_sub)
draw_bold((sx, 170), sub_txt, f_sub, (255, 208, 72, 255), stroke=(12, 14, 24, 255), sw=3)

# 3 Feature Pills
pills = [
    ("4\uc778 \uc6a9\ubcd1 \ub371 \ud0dc\uadf8", (42, 222, 255, 255)),
    ("2.5\u00d7 \uac70\ub300 \ub808\uc774\ub4dc", (255, 112, 54, 255)),
    ("\uc644\uc131\uccb4 \uac01\uc131 \ub09c\ud22c", (245, 76, 134, 255)),
]
pill_w = 286
gap = 24
start_px = (W - (pill_w * 3 + gap * 2)) // 2
for i, (ptxt, pcol) in enumerate(pills):
    px0 = start_px + i * (pill_w + gap)
    py0 = 232
    d.rounded_rectangle([px0, py0, px0 + pill_w, py0 + 46], radius=10, fill=(24, 28, 44, 255), outline=pcol, width=2)
    pb = d.textbbox((0, 0), ptxt, font=f_pill, stroke_width=1)
    ptx = px0 + (pill_w - (pb[2] - pb[0])) // 2
    draw_bold((ptx, py0 + 9), ptxt, f_pill, (242, 246, 255, 255), sw=1)

# Upper ~35% Facecam / Reaction Guide Frame (subtle clean corner brackets)
fx0, fy0, fx1, fy1 = 120, 306, W - 120, 628
d.rounded_rectangle([fx0, fy0, fx1, fy1], radius=16, fill=(14, 18, 32, 220), outline=(56, 72, 108, 170), width=2)
blen = 34
bcol = (42, 222, 255, 210)
for cx, cy, dx, dy in [(fx0, fy0, 1, 1), (fx1, fy0, -1, 1), (fx0, fy1, 1, -1), (fx1, fy1, -1, -1)]:
    d.line([(cx, cy), (cx + dx * blen, cy)], fill=bcol, width=4)
    d.line([(cx, cy), (cx, cy + dy * blen)], fill=bcol, width=4)

g_txt = "FACECAM / TITLE SAFE AREA (TOP 35%)"
gx = center_x(g_txt, f_guide)
d.text((gx, (fy0 + fy1) // 2 - 12), g_txt, font=f_guide, fill=(120, 140, 180, 185))

# Bottom Footer Controls & Play URL
key_txt = "[\ubc29\ud5a5\u00d72] \ub300\uc2dc   [\u0043] \uc57d   [\u0058] \uac15   [\u0058+\u0043] \uac00\ub4dc   [\u005a] \ub85d\uc628   [\u0051] \uac01\uc131"
kx = center_x(key_txt, f_key)
draw_bold((kx, BOT_Y + 22), key_txt, f_key, (235, 242, 255, 255), sw=1)

url_txt = "PLAY FREE IN BROWSER  //  emped-team.github.io/emped"
ux = center_x(url_txt, f_url)
draw_bold((ux, BOT_Y + 66), url_txt, f_url, (42, 222, 255, 255), sw=1)

img.save("$outEsc", "PNG")
"@
    Set-Content -Path $pyScript -Value $pyCode -Encoding ASCII
    & py $pyScript
    if ($LASTEXITCODE -eq 0 -and (Test-Path $overlayPng)) {
        $hasOverlay = $true
    }
}

# Center crop x=356..960 (w=604), y=0..654 (zero clipped side HUDs & zero duplicate bottom key strip!)
if ($hasOverlay) {
    $fc9 = "[0:v]crop=604:654:356:0,scale=1080:1144:flags=lanczos,fps=60,pad=1080:1920:0:656:0x0b0e18[base];[base][1:v]overlay=0:0,fade=t=in:st=0:d=0.22,fade=t=out:st=${fadeOutStartStr}:d=0.45,format=yuv420p[vout]"
    & ffmpeg -y -v error -ss $trimStartStr -i $rawAvi -i $overlayPng `
        -filter_complex $fc9 -map "[vout]" -map "0:a" -af $af16 `
        -c:v libx264 -preset medium -crf 21 -maxrate 14M -bufsize 28M -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -r 60 `
        -c:a aac -b:a 192k -ar 48000 `
        -movflags +faststart `
        $out9x16
} else {
    $vf9 = "crop=604:654:356:0,scale=1080:1144:flags=lanczos,fps=60,pad=1080:1920:0:656:0x0b0e18,fade=t=in:st=0:d=0.22,fade=t=out:st=${fadeOutStartStr}:d=0.45,format=yuv420p"
    & ffmpeg -y -v error -ss $trimStartStr -i $rawAvi `
        -vf $vf9 -af $af16 `
        -c:v libx264 -preset medium -crf 21 -maxrate 14M -bufsize 28M -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -r 60 `
        -c:a aac -b:a 192k -ar 48000 `
        -movflags +faststart `
        $out9x16
}

if ($LASTEXITCODE -ne 0) {
    throw "ffmpeg 9:16 encode failed with exit code $LASTEXITCODE"
}

if ($ExtractQaFrames) {
    $qaDir = Join-Path $env:TEMP "emped_w4_video_qa"
    New-Item -ItemType Directory -Force -Path $qaDir | Out-Null
    foreach ($sec in @(3, 10, 16)) {
        $p16 = Join-Path $qaDir "qa_16x9_${sec}s.png"
        $p9 = Join-Path $qaDir "qa_9x16_${sec}s.png"
        & ffmpeg -y -v error -ss $sec -i $out16x9 -frames:v 1 $p16
        if ($LASTEXITCODE -ne 0) { throw "Failed extracting $p16" }
        & ffmpeg -y -v error -ss $sec -i $out9x16 -frames:v 1 $p9
        if ($LASTEXITCODE -ne 0) { throw "Failed extracting $p9" }
    }
    Write-Host "[QA] Extracted keyframes (3s/10s/16s) to $qaDir"
}

if (-not $KeepRawAvi -and (Test-Path $rawAvi)) {
    Remove-Item $rawAvi -Force
    Write-Host "[CLEANUP] Removed intermediate $rawAvi"
}

Remove-Item $tempWork -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "=== FFPROBE SUMMARY ==="
foreach ($mp4 in @($out16x9, $out9x16)) {
    Write-Host "--- $mp4 ---"
    & ffprobe -v error -show_entries format=filename,duration,size,bit_rate -show_entries stream=codec_type,codec_name,width,height,r_frame_rate,pix_fmt $mp4
    if ($LASTEXITCODE -ne 0) { throw "ffprobe failed on $mp4" }
}

Write-Host "BUILD_PROMO_VIDEOS_OK"
