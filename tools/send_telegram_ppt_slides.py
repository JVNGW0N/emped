#!/usr/bin/env python3
"""EMPED CEO 지식 도우미 × [AX Team] 시각 PPT 슬라이드(PNG 앨범 + PDF) 텔레그램 발송기.

- 1280×720 16:9 프레젠테이션 슬라이드 PNG 6장 + 통합 PDF 1부를 자동 렌더링합니다.
- 리포지토리 내 NanumGothic-Regular.ttf 폰트를 사용해 한글 깨짐 0%를 보장합니다.
- 텔레그램 Bot API sendMediaGroup(PNG 슬라이드 앨범) + sendDocument(PDF)로 즉시 발송합니다.
- 자격증명은 환경변수 또는 C:\\Users\\wjdgu\\.emped_telegram.env 에서만 로드합니다.

사용 예:
  py tools/send_telegram_ppt_slides.py --out-dir "%TEMP%\\emped_ceo_ppt" --dry-run
  py tools/send_telegram_ppt_slides.py --out-dir "%TEMP%\\emped_ceo_ppt"
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from typing import Dict, List, Optional, Tuple

from PIL import Image, ImageDraw, ImageFont


REPO_ROOT = Path(__file__).resolve().parent.parent
FONT_PATH = REPO_ROOT / "assets" / "fonts" / "NanumGothic-Regular.ttf"
DEFAULT_ENV_PATHS = [
    Path(r"C:\Users\wjdgu\.emped_telegram.env"),
    Path.home() / ".emped_telegram.env",
]

W, H = 1280, 720

# Editorial Dark-Navy & Warm-Cream PPT Theme (zero neon glare)
BG_DARK = (15, 19, 28)
BG_PANEL = (24, 30, 44)
BG_PANEL_ALT = (30, 38, 54)
BORDER = (56, 68, 92)
TEXT_MAIN = (244, 242, 236)
TEXT_SUB = (176, 186, 204)
TEXT_DIM = (126, 138, 160)
ACCENT_RED = (232, 76, 68)
ACCENT_GOLD = (244, 188, 66)
ACCENT_CYAN = (62, 196, 232)
ACCENT_GREEN = (74, 206, 134)
ACCENT_VIOLET = (164, 124, 246)


def configure_utf8() -> None:
    for s in ("stdout", "stderr"):
        st = getattr(sys, s, None)
        if st is not None and hasattr(st, "reconfigure"):
            try:
                st.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def load_credentials() -> Tuple[str, str]:
    tok = os.environ.get("TELEGRAM_BOT_TOKEN", "").strip()
    cid = os.environ.get("TELEGRAM_CHAT_ID", "").strip()
    for p in DEFAULT_ENV_PATHS:
        if p.is_file():
            for raw in p.read_text(encoding="utf-8-sig").splitlines():
                line = raw.strip()
                if "=" in line and not line.startswith("#"):
                    k, v = line.split("=", 1)
                    k = k.strip()
                    v = v.strip().strip('"').strip("'")
                    if k == "TELEGRAM_BOT_TOKEN" and not tok:
                        tok = v
                    elif k == "TELEGRAM_CHAT_ID" and not cid:
                        cid = v
    if not tok or not cid:
        raise RuntimeError("Missing TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID")
    return tok, cid


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONT_PATH), size)


def draw_bold(d: ImageDraw.ImageDraw, xy: Tuple[int, int], text: str, f: ImageFont.FreeTypeFont, fill: Tuple[int, int, int]) -> None:
    x, y = xy
    d.text((x, y), text, font=f, fill=fill)
    d.text((x + 1, y), text, font=f, fill=fill)


def wrap_text(d: ImageDraw.ImageDraw, text: str, f: ImageFont.FreeTypeFont, max_w: int) -> List[str]:
    lines: List[str] = []
    for para in text.split("\n"):
        if not para.strip():
            lines.append("")
            continue
        cur = ""
        for ch in para:
            test = cur + ch
            if d.textlength(test, font=f) <= max_w:
                cur = test
            else:
                if cur:
                    lines.append(cur)
                cur = ch
        if cur:
            lines.append(cur)
    return lines


def draw_wrapped(
    d: ImageDraw.ImageDraw,
    xy: Tuple[int, int],
    text: str,
    f: ImageFont.FreeTypeFont,
    max_w: int,
    fill: Tuple[int, int, int],
    line_gap: int = 8,
    bold: bool = False,
) -> int:
    x, y = xy
    for ln in wrap_text(d, text, f, max_w):
        if bold:
            draw_bold(d, (x, y), ln, f, fill)
        else:
            d.text((x, y), ln, font=f, fill=fill)
        y += int(f.size + line_gap)
    return y


def base_slide(slide_num: int, total: int, badge: str, title: str, accent: Tuple[int, int, int]) -> Tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGB", (W, H), BG_DARK)
    d = ImageDraw.Draw(img)

    # Top accent bar
    d.rectangle([0, 0, W, 8], fill=accent)

    # Subtle dot grid background
    for gx in range(40, W, 64):
        for gy in range(80, H - 40, 64):
            d.point((gx, gy), fill=(32, 40, 56))

    # Header pill + slide index
    f_badge = font(18)
    bw = int(d.textlength(badge, font=f_badge)) + 30
    d.rounded_rectangle([54, 34, 54 + bw, 68], radius=8, fill=(accent[0] // 5 + 16, accent[1] // 5 + 18, accent[2] // 5 + 24), outline=accent, width=2)
    draw_bold(d, (69, 41), badge, f_badge, accent)

    idx_txt = f"SLIDE {slide_num:02d} / {total:02d}"
    f_idx = font(18)
    iw = int(d.textlength(idx_txt, font=f_idx))
    d.text((W - 54 - iw, 41), idx_txt, font=f_idx, fill=TEXT_DIM)

    # Slide Title
    draw_bold(d, (54, 84), title, font(36), TEXT_MAIN)
    d.line([(54, 138), (W - 54, 138)], fill=BORDER, width=2)

    # Footer bar
    d.line([(54, H - 52), (W - 54, H - 52)], fill=BORDER, width=1)
    d.text((54, H - 38), "CEO 지식 도우미 x [AX Team]  |  비전공 대표 2인을 위한 1분 시각 브리핑", font=font(16), fill=TEXT_DIM)
    r_txt = "Sprint 41  |  2026-12-02"
    rw = int(d.textlength(r_txt, font=font(16)))
    d.text((W - 54 - rw, H - 38), r_txt, font=font(16), fill=TEXT_DIM)
    return img, d


def paste_fit(base: Image.Image, src_path: Path, box: Tuple[int, int, int, int], border_col: Tuple[int, int, int] = BORDER) -> bool:
    if not src_path.is_file():
        return False
    x1, y1, x2, y2 = box
    bw, bh = x2 - x1, y2 - y1
    try:
        src = Image.open(src_path).convert("RGB")
    except Exception:
        return False
    sw, sh = src.size
    scale = min(bw / sw, bh / sh)
    nw, nh = max(1, int(sw * scale)), max(1, int(sh * scale))
    res = src.resize((nw, nh), Image.Resampling.LANCZOS)
    ox = x1 + (bw - nw) // 2
    oy = y1 + (bh - nh) // 2
    d = ImageDraw.Draw(base)
    d.rounded_rectangle([x1, y1, x2, y2], radius=12, fill=(10, 13, 20), outline=border_col, width=2)
    base.paste(res, (ox, oy))
    return True


def build_slides(out_dir: Path) -> List[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    paths: List[Path] = []
    total = 6

    # ------------------------------------------------------------------
    # SLIDE 1: Cover (Today's 1-Min Visual PPT Briefing)
    # ------------------------------------------------------------------
    img, d = base_slide(1, total, "TODAY'S BRIEFING #01", "비전공 대표 2인을 위한 게임개발 · AI 스튜디오 원리", ACCENT_GOLD)
    # Left hero card
    d.rounded_rectangle([54, 162, 748, 636], radius=16, fill=BG_PANEL, outline=BORDER, width=2)
    draw_bold(d, (84, 192), "오늘 딱 6장으로 끝내는 핵심 3가지", font(28), ACCENT_GOLD)
    items = [
        ("01", "캐릭터가 살아 움직이는 원리", "53본 리깅 + 209종 실사/CC0 모션 + 24종 캐릭터 투사체", ACCENT_CYAN),
        ("02", "전투 손맛 & 기계감 탈피 원리", "MP=0 교전·정면 100도·저스트 캔슬 + #16 색감·룩뎁팀", ACCENT_RED),
        ("03", "[AX Team] 1차 효율 감사 & 실전 지시어", "24코어 병렬 QA(3배 단축) + 코드 병목 해소 3줄 지시어", ACCENT_GREEN),
    ]
    yy = 256
    for num, h, sub, col in items:
        d.rounded_rectangle([84, yy, 140, yy + 54], radius=10, fill=(col[0] // 5 + 14, col[1] // 5 + 16, col[2] // 5 + 22), outline=col, width=2)
        draw_bold(d, (96, yy + 13), num, font(24), col)
        draw_bold(d, (158, yy + 2), h, font(23), TEXT_MAIN)
        d.text((158, yy + 32), sub, font=font(17), fill=TEXT_SUB)
        yy += 98

    d.rounded_rectangle([84, 554, 718, 610], radius=10, fill=(38, 34, 22), outline=ACCENT_GOLD, width=2)
    draw_bold(d, (104, 572), "핵심 목표: 원리를 이해하면 AI 17개 부서에 1초 만에 정확히 지시할 수 있습니다!", font(16), ACCENT_GOLD)

    # Right summary stat cards
    stats = [
        ("3D 전투 모션", "209 종", "KayKit CC0 90 + CMU 실사 모캡 30", ACCENT_CYAN),
        ("자동화 QA", "16 / 16 PASS", "AX 24코어 병렬 러너 (~105초)", ACCENT_GREEN),
        ("웹 75Hz~240Hz", "물리 보간 ON", "화질 0% 저하 · 프레임 최대 10.4ms", ACCENT_GOLD),
        ("스튜디오 편성", "17부서 + AX", "#16 색감·룩뎁 / #17 인스타 / AX 자문", ACCENT_VIOLET),
    ]
    sy = 162
    for lbl, val, desc, col in stats:
        d.rounded_rectangle([776, sy, W - 54, sy + 106], radius=14, fill=BG_PANEL_ALT, outline=col, width=2)
        d.text((800, sy + 14), lbl, font=font(17), fill=TEXT_SUB)
        draw_bold(d, (800, sy + 38), val, font(30), col)
        d.text((800, sy + 76), desc, font=font(15), fill=TEXT_DIM)
        sy += 122

    p1 = out_dir / "slide_01_cover.png"
    img.save(p1)
    paths.append(p1)

    # ------------------------------------------------------------------
    # SLIDE 2: 53-Bone Rigging + 209 Real 3D Motions (Visual Diagram + Live Capture)
    # ------------------------------------------------------------------
    img, d = base_slide(2, total, "GAME DEV 01 // 리깅 & 모션", "53개 관절 뼈대(리깅) 하나로 209개 모션을 돌려쓰는 원리", ACCENT_CYAN)

    # Left: Analogy diagram (Marionette / Universal Skeleton)
    d.rounded_rectangle([54, 160, 610, 636], radius=16, fill=BG_PANEL, outline=BORDER, width=2)
    draw_bold(d, (80, 184), "비유: '표준 관절 인형' 1개에 동작 팩 갈아끼우기", font(22), ACCENT_CYAN)

    # Simple clean skeleton diagram box
    d.rounded_rectangle([80, 228, 300, 466], radius=12, fill=(18, 24, 36), outline=ACCENT_CYAN, width=2)
    cx = 190
    d.ellipse([cx - 22, 248, cx + 22, 292], outline=ACCENT_GOLD, width=3)  # head
    d.line([(cx, 292), (cx, 376)], fill=ACCENT_CYAN, width=4)  # spine
    d.line([(cx - 56, 316), (cx + 56, 316)], fill=ACCENT_CYAN, width=4)  # shoulders
    d.line([(cx - 56, 316), (cx - 72, 368)], fill=ACCENT_GOLD, width=3)  # L arm
    d.line([(cx + 56, 316), (cx + 78, 358)], fill=ACCENT_GOLD, width=3)  # R arm
    d.line([(cx, 376), (cx - 34, 424)], fill=ACCENT_GREEN, width=4)  # L leg
    d.line([(cx, 376), (cx + 48, 404)], fill=ACCENT_RED, width=4)  # R kick leg!
    for jx, jy in [(cx, 292), (cx, 336), (cx, 376), (cx - 56, 316), (cx + 56, 316), (cx - 34, 424), (cx + 48, 404)]:
        d.ellipse([jx - 5, jy - 5, jx + 5, jy + 5], fill=TEXT_MAIN)
    d.text((104, 438), "표준 53본 (DEF-*)", font=font(16), fill=ACCENT_CYAN)

    # Arrows -> Motion Packs
    packs = [
        ("Quaternius CC0", "89클립 (기본+검술)", ACCENT_SUB if False else TEXT_SUB),
        ("KayKit CC0", "90클립 (2H해머·쌍검·반격)", ACCENT_GOLD),
        ("CMU 실사 모캡", "30클립 (돌려차기·무술)", ACCENT_RED),
    ]
    py_y = 236
    for nm, ds, col in packs:
        d.line([(304, 345), (336, py_y + 32)], fill=col, width=3)
        d.rounded_rectangle([338, py_y, 586, py_y + 66], radius=10, fill=BG_PANEL_ALT, outline=col, width=2)
        draw_bold(d, (352, py_y + 10), nm, font(19), col)
        d.text((352, py_y + 38), ds, font=font(15), fill=TEXT_SUB)
        py_y += 78

    draw_wrapped(
        d,
        (80, 488),
        "왜 중요한가?\n• 껍데기(외형)와 뼈대(53본)와 동작(209종)이 완전 분리!\n• 앞으로 '당신이 원하는 영웅' 커스텀 캐릭터를 몇백 명 만들어도\n  돌려차기·해머·쌍검·마법 모션 209종을 즉시 공용 사용합니다.",
        font(18),
        504,
        TEXT_MAIN,
        line_gap=9,
    )

    # Right: Real GPU Capture of Wave 12A Motion Showcase
    motion_png = Path(os.environ.get("TEMP", r"C:\Users\wjdgu\AppData\Local\Temp")) / "emped_w12_motion" / "motion_pack_showcase_gl.png"
    if not paste_fit(img, motion_png, (634, 160, W - 54, 582), ACCENT_CYAN):
        d.rounded_rectangle([634, 160, W - 54, 582], radius=12, fill=BG_PANEL_ALT, outline=ACCENT_CYAN, width=2)
        draw_bold(d, (720, 350), "Wave 12A 209종 모션 실사 쇼케이스", font(24), ACCENT_CYAN)
    d.text((640, 594), "실제 게임 엔진 캡처: CMU 실사 돌려차기 · KayKit 2H 해머 · 쌍검 · 마법 · 가드반격", font=font(16), fill=TEXT_SUB)

    p2 = out_dir / "slide_02_rigging_motions.png"
    img.save(p2)
    paths.append(p2)

    # ------------------------------------------------------------------
    # SLIDE 3: Hitbox vs VFX 1:1 & 24 Signature Character Projectiles
    # ------------------------------------------------------------------
    img, d = base_slide(3, total, "GAME DEV 02 // 히트박스 & 투사체", "눈에 보이는 이펙트(VFX) = 실제 판정(히트박스) 1:1 정합", ACCENT_RED)

    # Left: Visual Comparison Box (Bad vs Good)
    d.rounded_rectangle([54, 160, 560, 636], radius=16, fill=BG_PANEL, outline=BORDER, width=2)
    draw_bold(d, (80, 184), "왜 예전엔 '분명 피했는데 맞냐' 억까가 났을까?", font(20), ACCENT_GOLD)

    # Bad diagram
    d.rounded_rectangle([80, 224, 534, 344], radius=12, fill=(44, 22, 26), outline=ACCENT_RED, width=2)
    draw_bold(d, (98, 236), "X  예전: 칼빛(VFX)과 판정(히트박스)이 따로 놈", font(18), ACCENT_RED)
    d.ellipse([120, 272, 240, 328], outline=ACCENT_CYAN, width=3)
    d.text((134, 290), "보이는 빛", font=font(15), fill=ACCENT_CYAN)
    d.rectangle([205, 266, 350, 332], outline=ACCENT_RED, width=3)
    d.text((228, 290), "실제 판정(억까!)", font=font(15), fill=ACCENT_RED)
    d.text((370, 286), "-> 발밑 즉발 락온", font=font(15), fill=TEXT_SUB)

    # Good diagram
    d.rounded_rectangle([80, 362, 534, 484], radius=12, fill=(20, 42, 32), outline=ACCENT_GREEN, width=2)
    draw_bold(d, (98, 374), "O  현재: 발밑 즉발 0건 + 투사체 24종 1:1 일치", font(18), ACCENT_GREEN)
    d.ellipse([130, 408, 290, 468], outline=ACCENT_GOLD, width=3)
    d.ellipse([136, 414, 284, 462], outline=ACCENT_GREEN, width=2)
    d.text((158, 430), "VFX = 히트박스", font=font(16), fill=ACCENT_GREEN)
    d.text((314, 420), "캐릭터별 고유 3D 실루엣\n(화염주먹 / 용암주먹 / 3겹검기)", font=font(15), fill=TEXT_MAIN)

    draw_wrapped(
        d,
        (80, 504),
        "오늘 Wave 11B 개선 핵심:\n• 캐릭터 ID가 투사체에 자동 연결되어 19종(24바리에이션)\n  전원 고유 3D 실루엣 발사 (QA 404/404 PASS!)\n• 부팅 시 셰이더+메쉬 17종 사전 워밍업 -> 첫 발사 렉 0ms",
        font(17),
        456,
        TEXT_MAIN,
        line_gap=8,
    )

    proj_png = Path(os.environ.get("TEMP", r"C:\Users\wjdgu\AppData\Local\Temp")) / "emped_w11_proj" / "hero_projectiles_19_gl.png"
    if not paste_fit(img, proj_png, (584, 160, W - 54, 582), ACCENT_RED):
        d.rounded_rectangle([584, 160, W - 54, 582], radius=12, fill=BG_PANEL_ALT, outline=ACCENT_RED, width=2)
        draw_bold(d, (660, 350), "Wave 11B 24종 캐릭터 시그니처 투사체", font(24), ACCENT_RED)
    d.text((590, 594), "실제 WebGL2 캡처: 화염 주먹 · 마그마 주먹 · 고무 피스톨 · 3겹 검기 · 나선수리검 · 까마귀 호화구", font=font(16), fill=TEXT_SUB)

    p3 = out_dir / "slide_03_hitbox_projectiles.png"
    img.save(p3)
    paths.append(p3)

    # ------------------------------------------------------------------
    # SLIDE 4: Wave 10 Combat Depth (MP=0 / 6s Decay / 100-deg Cone / Just Cancel)
    # ------------------------------------------------------------------
    img, d = base_slide(4, total, "GAME DEV 03 // 전투 깊이 & 프레임", "도망치며 스킬 남발 금지! 정원님 4대 개혁이 만든 격투 손맛", ACCENT_GOLD)

    cards = [
        ("1. 캐릭터 / 기술 100% 분해", "SkillRegistry 도입", "캐릭터 껍데기와 특수기 데이터를 완전 분리.\n어떤 바디에도 원하는 기술을 자유 탈착!", ACCENT_CYAN),
        ("2. MP=0 시작 · 평타 수급 · 6초 감소", "교전 중심 마나 경제", "자연회복 0! 평타 적중 시 틱당 +2.5~3.0 MP.\n6초간 도망만 치면 초당 -6 MP 자동 차감!", ACCENT_RED),
        ("3. 정면 100도(±50도) 평타 락온", "옆으로 피하는 손맛 복원", "기존 130도 자석 보정을 100도로 축소.\n정면 교전은 쾌적, 측면 회피는 확실히 빗나감!", ACCENT_GREEN),
        ("4. 저스트·대시·점프 캔슬 콤보 천장", "연습장에서 파고들 가치", "히트 직후 0.085초 황금 JUST! 캔슬로\n고수 루트가 +4~7 DMG 더 뽑힘 (무한콤보는 차단)", ACCENT_GOLD),
    ]
    positions = [(54, 162), (654, 162), (54, 404), (654, 404)]
    for (title_c, sub_c, body_c, col), (cx1, cy1) in zip(cards, positions):
        d.rounded_rectangle([cx1, cy1, cx1 + 572, cy1 + 220], radius=16, fill=BG_PANEL, outline=col, width=2)
        d.rectangle([cx1, cy1 + 18, cx1 + 8, cy1 + 78], fill=col)
        draw_bold(d, (cx1 + 26, cy1 + 18), title_c, font(23), col)
        draw_bold(d, (cx1 + 26, cy1 + 52), sub_c, font(18), TEXT_MAIN)
        d.line([(cx1 + 26, cy1 + 88), (cx1 + 546, cy1 + 88)], fill=BORDER, width=1)
        draw_wrapped(d, (cx1 + 26, cy1 + 102), body_c, font(18), 520, TEXT_SUB, line_gap=9)

    p4 = out_dir / "slide_04_combat_depth.png"
    img.save(p4)
    paths.append(p4)

    # ------------------------------------------------------------------
    # SLIDE 5: #16 Colorist & Look-Dev Team (Why It Looked Like a Robot -> Fixed!)
    # ------------------------------------------------------------------
    img, d = base_slide(5, total, "GAME DEV 04 // #16 색감·룩뎁팀", "'기계·플라스틱 느낌'을 없앤 애니메이션 셀화 채색 4대 공식", ACCENT_VIOLET)

    # Left: 4-material look-dev breakdown
    d.rounded_rectangle([54, 160, 566, 636], radius=16, fill=BG_PANEL, outline=BORDER, width=2)
    draw_bold(d, (80, 184), "왜 예전엔 플라스틱 장난감처럼 보였을까?", font(21), ACCENT_VIOLET)
    mats = [
        ("천 / 도복", "광택(METALLIC) 완전 0% + 손채색 원단 주름 AO 텍스처", ACCENT_CYAN),
        ("피부 (Skin)", "명암 경계에 따뜻한 코랄 혈색(SSS) 밴드 -> 생기 복원", ACCENT_RED),
        ("머리카락", "곡선형 애니메이션 '엔젤링' 하이라이트 + 깊은 색조 그림자", ACCENT_GOLD),
        ("금속 / 외곽선", "칼날만 금속 광택 + #000000 흑선 -> 세피아/네이비 잉크선", ACCENT_GREEN),
    ]
    my = 236
    for m_nm, m_ds, col in mats:
        d.rounded_rectangle([80, my, 540, my + 82], radius=10, fill=BG_PANEL_ALT, outline=col, width=2)
        draw_bold(d, (98, my + 10), m_nm, font(20), col)
        draw_wrapped(d, (98, my + 40), m_ds, font(16), 428, TEXT_MAIN, line_gap=5)
        my += 96

    look_png = Path(os.environ.get("TEMP", r"C:\Users\wjdgu\AppData\Local\Temp")) / "emped_w12_lookdev" / "lookdev_closeup_fp.png"
    if not paste_fit(img, look_png, (590, 160, W - 54, 582), ACCENT_VIOLET):
        d.rounded_rectangle([590, 160, W - 54, 582], radius=12, fill=BG_PANEL_ALT, outline=ACCENT_VIOLET, width=2)
        draw_bold(d, (660, 350), "Wave 12B #16 색감·룩뎁팀 실사 클로즈업", font(24), ACCENT_VIOLET)
    d.text((596, 594), "실제 엔진 클로즈업: 무광 원단 + 따뜻한 피부 SSS 혈색 + 세피아 잉크선 + 엔젤링", font=font(16), fill=TEXT_SUB)

    p5 = out_dir / "slide_05_color_lookdev.png"
    img.save(p5)
    paths.append(p5)

    # ------------------------------------------------------------------
    # SLIDE 6: [AX Team] External Audit #01 + 3 CEO Directives for Director
    # ------------------------------------------------------------------
    img, d = base_slide(6, total, "AX TEAM x CEO // AI 스튜디오 운영법", "[AX Team] 1차 효율 감사 + 총괄디렉터에게 바로 쓸 지시어 3줄", ACCENT_GREEN)

    # Top row: 3 AX findings with everyday analogies
    ax_cards = [
        ("ROI #1 (적용 완료!)", "24코어 병렬 QA 러너", "계산대 24개 중 1개만 쓰던\n구조 -> 6개 동시 가동!\nQA 시간 270초 -> 105초(2.6배)", ACCENT_GREEN),
        ("ROI #2 (다음 추천)", ".agents 규칙 다이어트", "매 턴 불필요한 규칙 토큰\n(~5,055토큰) 절감 + 충돌 제거\n-> 에이전트 정확도 즉시 상승", ACCENT_CYAN),
        ("ROI #3 (구조 핵심)", "9,000줄 파일 분할", "도마 1개를 요리사 4명이\n같이 쓰는 병목 해소!\n-> 전투/VFX/밸런스 3배 가속", ACCENT_GOLD),
    ]
    ax_x = 54
    for tag, hd, bd, col in ax_cards:
        d.rounded_rectangle([ax_x, 162, ax_x + 374, 412], radius=14, fill=BG_PANEL, outline=col, width=2)
        draw_bold(d, (ax_x + 20, 180), tag, font(17), col)
        draw_bold(d, (ax_x + 20, 210), hd, font(23), TEXT_MAIN)
        d.line([(ax_x + 20, 248), (ax_x + 354, 248)], fill=BORDER, width=1)
        draw_wrapped(d, (ax_x + 20, 264), bd, font(18), 334, TEXT_SUB, line_gap=9)
        ax_x += 398

    # Bottom banner: Exact 3-line CEO commands to tell Director
    d.rounded_rectangle([54, 434, W - 54, 636], radius=16, fill=(22, 34, 28), outline=ACCENT_GREEN, width=2)
    draw_bold(d, (80, 454), "대표님이 총괄디렉터에게 바로 써먹을 실전 지시어 3줄 (복붙용)", font(23), ACCENT_GREEN)
    cmds = [
        "1) \"앞으로 전체 QA는 병렬 러너(run_qa_parallel.ps1)로 빠르게 돌려줘.\"",
        "2) \"기능 3웨이브 끝났으니 AX Team ROI #3대로 fighter_base.gd 분할·데드코드 정리 한 번 하고 가자.\"",
        "3) \"75Hz~144Hz 끊김 잡을 땐 물리 보간(physics_interpolation) 켜졌는지, 색감은 #16 색감팀 검수 거쳤는지 체크해.\"",
    ]
    cy = 498
    for c in cmds:
        d.text((84, cy), c, font=font(19), fill=TEXT_MAIN)
        cy += 42

    p6 = out_dir / "slide_06_ax_directives.png"
    img.save(p6)
    paths.append(p6)

    return paths


def save_pdf(slide_paths: List[Path], pdf_path: Path) -> Path:
    imgs = [Image.open(p).convert("RGB") for p in slide_paths]
    imgs[0].save(pdf_path, "PDF", resolution=144.0, save_all=True, append_images=imgs[1:])
    return pdf_path


def multipart_post(url: str, fields: Dict[str, str], files: List[Tuple[str, str, bytes, str]]) -> dict:
    boundary = "----EMPEDBoundary" + uuid.uuid4().hex
    parts: List[bytes] = []
    for k, v in fields.items():
        parts.append(f"--{boundary}\r\n".encode("utf-8"))
        parts.append(f'Content-Disposition: form-data; name="{k}"\r\n\r\n'.encode("utf-8"))
        parts.append(v.encode("utf-8") + b"\r\n")
    for field_name, filename, content, mime in files:
        parts.append(f"--{boundary}\r\n".encode("utf-8"))
        parts.append(
            f'Content-Disposition: form-data; name="{field_name}"; filename="{filename}"\r\n'
            f"Content-Type: {mime}\r\n\r\n".encode("utf-8")
        )
        parts.append(content + b"\r\n")
    parts.append(f"--{boundary}--\r\n".encode("utf-8"))
    body = b"".join(parts)

    req = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": f"multipart/form-data; boundary={boundary}"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=45) as resp:
        return json.loads(resp.read().decode("utf-8"))


def send_telegram_deck(token: str, chat_id: str, slide_paths: List[Path], pdf_path: Path) -> None:
    # 1) Send 6 PNG slides as swipeable Telegram Media Group album
    media = []
    files = []
    for i, sp in enumerate(slide_paths):
        attach_key = f"slide{i}"
        item = {"type": "photo", "media": f"attach://{attach_key}"}
        if i == 0:
            item["caption"] = (
                "📊 [CEO 지식 도우미 x AX Team] 오늘의 한줌 #01 시각 PPT 덱 (6장)\n"
                "좌우로 넘겨서 1분 만에 확인하세요! (아래에 PDF 통합본도 함께 보내드립니다)"
            )
        media.append(item)
        files.append((attach_key, sp.name, sp.read_bytes(), "image/png"))

    res_album = multipart_post(
        f"https://api.telegram.org/bot{token}/sendMediaGroup",
        {"chat_id": chat_id, "media": json.dumps(media, ensure_ascii=False)},
        files,
    )
    if not res_album.get("ok"):
        raise RuntimeError(f"sendMediaGroup failed: {res_album}")
    print(f"[OK] sendMediaGroup sent {len(slide_paths)} PNG slides (ids={[m['message_id'] for m in res_album['result']]})")

    # 2) Send combined PDF presentation document
    res_doc = multipart_post(
        f"https://api.telegram.org/bot{token}/sendDocument",
        {
            "chat_id": chat_id,
            "caption": "📑 [PDF 발표자료] CEO 지식 도우미 x AX Team 브리핑 #01 (6 Slides)",
        },
        [("document", pdf_path.name, pdf_path.read_bytes(), "application/pdf")],
    )
    if not res_doc.get("ok"):
        raise RuntimeError(f"sendDocument failed: {res_doc}")
    print(f"[OK] sendDocument sent PDF (message_id={res_doc['result']['message_id']})")


def main() -> int:
    configure_utf8()
    ap = argparse.ArgumentParser()
    ap.add_argument("--out-dir", default=str(Path(os.environ.get("TEMP", ".")) / "emped_ceo_ppt"))
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    out_dir = Path(args.out_dir)
    slides = build_slides(out_dir)
    pdf_path = save_pdf(slides, out_dir / "CEO_Hanjum_AX_Briefing_01.pdf")
    print(f"[BUILD] Generated {len(slides)} PNG slides + PDF -> {pdf_path}")
    for s in slides:
        print(f"  - {s} ({s.stat().st_size // 1024} KB)")

    if args.dry_run:
        print("[DRY-RUN] Skipping Telegram upload.")
        return 0

    tok, cid = load_credentials()
    send_telegram_deck(tok, cid, slides, pdf_path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
