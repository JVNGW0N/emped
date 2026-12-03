---
name: taste-skill
description: "Art direction, visual composition, authentic copy, and anti-template craft rules for game studios, software products, and editorial portals. Enforces real media leading, equal container edges, restrained motion, zero violet/neon clichés, and clean responsive verification. Distilled from Leonxlnx/taste-skill (MIT) as pure Markdown with all executable hooks removed."
---

# Taste Skill — Art Direction & Anti-Template Craft

> Provenance: Pure-Markdown distillation of [`Leonxlnx/taste-skill`](https://github.com/Leonxlnx/taste-skill) (MIT License). Security note: upstream executable `hooks` and shell scripts (`install.sh`, `gate.mjs`) are deliberately excluded; only verified design and art-direction rules are retained.

Build sites that feel authored by a real creative director for **BioForge × HeroCraft**—plain copy in a confident studio voice, real 60fps gameplay visuals, one coherent design system, and zero templated AI filler.

## 1. The 9 House Rules

1. **Let Real Visuals Speak:** Avoid apologetic filler captions ("placeholder", "sample screenshot"). Credit technical capture metadata concisely in crisp monospaced chrome (`FORWARD+ · 60FPS`) and keep real game frames clean.
2. **Zero Empty Grounds:** Every visual slot MUST render real, verified imagery or crisp SVG schematics across `1440`, `1024`, `768`, and `390` viewports—never empty gray boxes or broken image icons.
3. **Clear Section Cadence:** Give each major section a single clear purpose and generous vertical breathing room so two competing headlines never collide in the same viewport frame.
4. **Equal Left & Right Edges:** Align every section container, rule line, media plate, and ledger strictly to the shared `.container` grid edges—nothing sticking awkwardly off-grid.
5. **Quiet, Intentional Hover Micro-Animations:** Linked cards step smoothly (`translateY(-2px)`), buttons respond on hover and press (`scale(0.97)`), and underlines draw cleanly. **Never** use 3D card tilt, auto-advancing carousels, timed tabs, parallax text, or scroll-jacking.
6. **Gaming & Software Subject Discipline:** For a game studio (`BioForge`) launching an original 3D action arena (`HeroCraft`), the game itself—real combat screenshots, 60fps trailer, character rigs, and live studio telemetry—MUST lead at generous scale. Never hide the game behind abstract glowing blobs.
7. **Zero Violet / Neon-Cyber Cliché:** Never introduce purple, violet, lavender, or cyan-magenta neon gradients into BioForge's design palette. Keep the palette strictly anchored to warm Studio Paper (`#F5F3EE`), Sumi Ink (`#14151A`), Obsidian Plate (`#121318`), and single-accent Vermilion (`#E5392D`).
8. **Authentic Copy & Verb+Object CTAs:**
   - Headlines name concrete things (`HeroCraft`, `BioForge`, `60fps 실플레이`, `서울 8.9ms`).
   - Primary buttons state a clear verb + object (`HeroCraft 바로 플레이`, `개발 블로그 읽기`, `최신 보고서 보기`).
   - Zero AI buzzword filler ("혁신적인 차세대 솔루션", "압도적인 시너지"). State real engineering facts.
9. **Privacy & Hygiene:** Never expose personal email addresses, private local user home paths, API tokens, or internal test chat/phone IDs on any public web surface.

## 2. One System Discipline

- **One Button Pair:** Primary solid Vermilion (`#E5392D`) + Secondary crisp Ink outline (`1px solid var(--ink)`).
- **One Card Family:** Flat architectural paper surface (`#FAF8F4`) framed by precise `1px` hairline borders (`#DDD8CE` / `#C5BFB2`) and subtle top-accent rule—maximum **two boxes deep** (never cards nested inside cards inside cards).
- **One Heading Scale:** Clear typographic jump from H1 display (`clamp(30px, 3.6vw, 48px)`) → H2 section (`clamp(24px, 2.8vw, 34px)`) → H3 card (`17px–19px`) → Body (`15.5px–16px`).
- **Mobile 390px / 320px Fidelity:** Stack splits cleanly text-first, make primary actions full-width on narrow screens, guarantee `44px` tap height with `>= 8px` separation, and ensure zero horizontal overflow.

## 3. Forbidden Anti-Patterns ("Never" List)

- Never fade in every single card or row on scroll (content must be immediately readable).
- Never use fake stock photos to represent `HeroCraft` gameplay or `BioForge` studio assets.
- Never repeat the exact same 3-column icon-card template section after section—vary rhythm between asymmetric hero, tabular calendar, visual roadmap, architectural floorplan, wide 16:9 trailer showcase, and two-column editorial ledger.
- Never ship unverified broken asset URLs or leftover legacy brand names (`EMPED` / `임페드`) in user-facing UI.
