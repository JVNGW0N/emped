---
name: jakub-ui-craft
description: "Precision UI engineering craft covering exact values for surfaces, optical alignment, concentric radii, image outlines, typography metrics, tabular numerals, hover gating, and frequency-aware micro-motion. Distilled from jakubkrehel/skills (MIT, pure Markdown) for BioForge × HeroCraft."
---

# Jakub UI Craft — Precision Surfaces, Typography & Motion

> Provenance: Pure-Markdown synthesis of [`jakubkrehel/skills`](https://github.com/jakubkrehel/skills) (`better-interface`, `better-ui`, `better-typography`, `better-motion`; MIT License, 0 executable scripts upstream).

Apply this skill during UI polish, CSS refactoring, and code review after core layout and accessibility are sound. Follow the **Cheaper Fix Ladder** first: **1. Delete unnecessary chrome → 2. Use native platform controls → 3. Reuse existing tokens → 4. Correct exact values → 5. Add new elements only if essential.**

## 1. Surface & Icon Precision (`better-ui`)

- **Concentric Border Radii:** When nested containers share an even inset (`<= 24px`), calculate `outer-radius = inner-radius + padding` so corners stay optically parallel. On BioForge's sharp editorial system (`2px–4px`), keep outer `4px` and inner `2px` consistently.
- **Borders for Structure, Subtle Shadows for Elevation:** Use crisp `1px` borders (`--hairline` / `--hairline-strong`) for architectural grids, tables, ledgers, dividers, and form inputs (`>= 3:1` boundary contrast). Replace loud brutalist solid-block drop shadows (`6px 6px 0`) with refined subtle ambient elevation (`0 1px 2px rgba(20, 21, 26, 0.05), 0 10px 28px rgba(20, 21, 26, 0.06)`).
- **Pure Neutral Image Outlines:** Give photographic/screenshot media containers a crisp `1px` inset outline using pure neutral alpha (`outline: 1px solid oklch(0 0 0 / 0.1); outline-offset: -1px` on light surfaces; `oklch(1 0 0 / 0.1)` on dark Obsidian plates). Never tint image edges with muddy neutrals.
- **Gate Hover to Hover-Capable Pointers:** Wrap hover-only lift/color effects in `@media (hover: hover)` so touch taps on mobile never leave stuck hover states. Add `-webkit-tap-highlight-color: transparent` on custom-styled interactive controls.
- **Contain Scroll Inside Overlays:** Always apply `overscroll-behavior: contain` to lightboxes, term bottom-sheets, mobile drawers, and scrollable list panels so scrolling past the end never drags the page behind.
- **One SVG, `currentColor`:** Inline UI icons inherit `currentColor` with `1.5px–2px` stroke matching adjacent text weight, driven by CSS state instead of emojis or multi-file icon swaps.

## 2. Typography Precision (`better-typography`)

- **Unitless Line-Height by Role:**
  - Display / Hero H1: `1.12–1.18`
  - Section Headings (H2/H3): `1.22–1.30`
  - Body Copy & Multi-Line Descriptions (`>= 3` lines): `1.55–1.65` (never `< 1.4` on wrapping descriptions)
- **Letter-Spacing in `em`:** Display headings `>= 24px` use `-0.02em` to `-0.03em`; uppercase technical labels `<= 12px` use `0.06em–0.08em`; Korean body stays at `0` or `-0.005em`.
- **Deliberate Wrapping:**
  - `text-wrap: balance` on headings and short callouts.
  - `text-wrap: pretty` on body paragraphs to prevent lonely orphan words.
  - `word-break: keep-all; overflow-wrap: break-word` for Korean prose + long URLs/identifiers.
  - `white-space: nowrap` on nav links, badges, and status chips so they never snap awkwardly mid-label.
- **Tabular Numerals Everywhere Numbers Change:** Set `font-variant-numeric: tabular-nums` on timers, download MB/s, percentages, QA ratios, calendar dates, slide counters (`01 / 06`), and KPI strips.
- **Readable Measure & Size Floors:** Cap long-form prose at `60–75ch`. Keep body text `>= 15.5px–16px`, and keep `<input>` / `<textarea>` at `16px` on mobile viewports (`<= 640px`) to prevent iOS Safari forced page zoom.
- **Font Smoothing on Root Only:** Set `-webkit-font-smoothing: antialiased; -moz-osx-font-smoothing: grayscale` once on `html`/`body`, never repeated on leaf components.
- **Keep Text Selectable:** Only set `user-select: none` on gesture/canvas surfaces (such as the WebGL2 game canvas), never on readable docs, cards, or copyable prompts.

## 3. Frequency-Aware Motion (`better-motion`)

- **Frequency Dictates Motion:** High-frequency controls (nav links, filters, tabs, form typing) change immediately or within `120ms–150ms` on color/opacity only. Reserve richer entrances (`250ms–350ms`) for infrequent moments (hero load, modal open, slide transition).
- **Duration Scales with Element Size:**
  - Small controls / chips / tooltips: `140ms–150ms`
  - Dropdowns / drawers / popovers: `220ms–250ms` (exit faster: `150ms`)
  - Modals / bottom sheets: `280ms–350ms`
- **Easing & Press Feedback:**
  - Interactive transitions use `cubic-bezier(0.2, 0, 0, 1)` or `ease-out`; continuous progress/loaders use `linear`.
  - Pressed buttons scale gently (`:not(:disabled):active { transform: scale(0.97); }`, `140ms ease-out`).
  - Never use `transition: all`. Always name exact animated properties.
- **Static Cue Guarantee:** Motion is never the sole indicator of state—pair every transition with a persistent color, border, icon, or label change.
- **Reduced Motion Fallback:** Under `@media (prefers-reduced-motion: reduce)`, disable travel/scale/loop animations and keep clean instant or opacity-only state changes.

## 4. High-Severity Review Escalation Triggers

Flag immediately as `HIGH` if any of these occur:
1. Interactive control lacking accessible name or visible `:focus-visible` indicator.
2. Content or button clipped/overlapping at `390px` / `320px` width or wrapping nav at `1280px`.
3. Contrast failing WCAG AA (`4.5:1` body / `3:1` large text & UI borders).
4. Motion ignoring `prefers-reduced-motion`.
5. Scrollable modal/drawer missing `overscroll-behavior: contain`.
