---
name: ui-ux-pro-max
description: "Structured UI/UX design intelligence for web, mobile, and studio interfaces covering 10 priority domains (accessibility, touch ergonomics, CLS performance, style consistency, responsive grids, typography/color tokens, motion timing, form UX, navigation hierarchy, and data visualization). Adapted from nextlevelbuilder/ui-ux-pro-max-skill (MIT) as pure Markdown."
---

# UI/UX Pro Max — 10-Domain Design Intelligence

> Provenance: Pure-Markdown distillation of [`nextlevelbuilder/ui-ux-pro-max-skill`](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) (MIT License, audited read-only with zero external Python/Node execution).

Apply this skill whenever designing, refactoring, or auditing web pages, studio dashboards, learning portals, blog layouts, or game loader shells.

## 1. Priority Rule Matrix (Execute 1 → 10 in Order)

| Priority | Domain | Impact | Non-Negotiable Checks | Anti-Patterns to Eliminate |
|---|---|---|---|---|
| 1 | **Accessibility** | CRITICAL | Text contrast `>= 4.5:1` (large `>= 3:1`), descriptive `alt`, full keyboard nav, explicit `aria-label` on icon-only buttons | Removing focus rings, unlabeled icon buttons, color-only status encoding |
| 2 | **Touch & Interaction** | CRITICAL | Min `44×44px` tap targets on mobile, `>= 8px` gap between adjacent targets, visible loading/pressed feedback | Hover-only disclosure, dead `0ms` state snaps, latched mobile `:hover` |
| 3 | **Performance & Stability** | HIGH | WebP/JPG compressed media, `loading="lazy"` below fold, explicit `width`/`height` or `aspect-ratio` (`CLS < 0.1`) | Layout thrashing, unreserved media boxes, animating `width`/`height` |
| 4 | **Style Consistency** | HIGH | Match BioForge editorial paper/obsidian architecture, crisp inline SVG or typographic marks | Mixing flat editorial grids with glossy glassmorphism; emojis as UI chrome |
| 5 | **Layout & Responsive** | HIGH | Mobile-first grids (`minmax(0, 1fr)`), clean viewport meta, zero horizontal scroll down to `320px–390px` | Fixed pixel widths breaking narrow screens, disabling pinch-zoom |
| 6 | **Typography & Color** | MEDIUM | `>= 16px` body base, `1.5–1.65` body line-height, semantic CSS tokens (`--paper`, `--ink`, `--vermilion`) | Body text `< 14px`, low-contrast gray-on-gray, raw hardcoded hex outside `:root` |
| 7 | **Motion & Timing** | MEDIUM | Purposeful easing (`ease-out` / `cubic-bezier(0.2, 0, 0, 1)`), exit faster than enter, `prefers-reduced-motion` guard | Identical sluggish durations everywhere, continuous distracting blink/bounce |
| 8 | **Forms & Feedback** | MEDIUM | Visible `<label>` per field, inline helper & validation near input, immediate submit feedback | Placeholder-only inputs, silent submission failures, hidden validation rules |
| 9 | **Navigation Patterns** | HIGH | Single-row desktop nav (`<= 7` crisp items, no wrap at `1280px`), predictable back paths, working deep links | Overloaded wrapping nav bars, dead anchor hashes, inconsistent section order |
| 10 | **Charts & Telemetry** | LOW | Clear units, tabular numerals (`tabular-nums`), explicit legends & labels beyond color | Unlabeled sparklines, color-only pass/fail indicators |

## 2. Design Dials for BioForge × HeroCraft Surfaces

Calibrate three visual dials deliberately per surface instead of using one generic default:

| Surface | Variance (1–10) | Motion (1–10) | Density (1–10) | Aesthetic Mandate |
|---|---|---|---|---|
| **Studio Homepage (`/studio/`)** | `6` (Editorial asymmetric hero + hairline ledger) | `3` (Quiet micro-interactions, scroll bar) | `5` (Balanced whitespace + live media) | Paper `#F5F3EE` + Ink `#14151A` + Vermilion `#E5392D` |
| **Learning Hub (`/studio/learning/`)** | `4` (Structured textbook roadmap + clean cards) | `3` (Smooth snap deck + instant glossary sheet) | `5` (Scannable 3-min cards, generous breathing room) | Warm Paper textbook + high-legibility Korean body |
| **Delivery Report Slides** | `5` (Alternating Paper & Obsidian plates) | `4` (Subtle staggered slide reveal) | `6` (Reading-first evidence cards + 5-gate matrix) | Zero-dependency self-contained editorial slides |
| **WebGL2 Game Loader (`custom_shell.html`)** | `3` (Focused precision instrument) | `2` (Smooth progress fill only) | `4` (3 stages + 3 live metrics + controls strip) | Lab specimen precision—zero rainbow neon bars |

## 3. Master + Page Override Workflow

1. Always treat `docs/design/ANTI_AI_SLOP_DESIGN_SYSTEM.md` as the **Global Master** source of truth.
2. When modifying a specific surface (`styles.css`, `learning.css`, `custom_shell.html`, `build_delivery_report.py`), inherit Master `:root` tokens first and only add surface-scoped layout overrides.
3. For Korean typography (`Pretendard Variable` + `Space Grotesk` + `JetBrains Mono`), always apply `word-break: keep-all` and `overflow-wrap: break-word` so Korean words never split mid-syllable awkwardly.

## 4. Pre-Delivery UX Gate

- [ ] Contrast verified on both Paper (`#F5F3EE`) and Obsidian (`#121318`) surfaces.
- [ ] Every form input has an explicit `<label>` and `>= 16px` font size on mobile (prevents iOS Safari auto-zoom).
- [ ] Every interactive chip, tab, and button has visible hover (hover-capable pointers only), active press, and keyboard `:focus-visible` states.
- [ ] Zero broken links, zero missing images, and zero console errors on load.
