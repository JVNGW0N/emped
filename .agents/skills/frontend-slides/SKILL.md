---
name: frontend-slides
description: "Zero-dependency HTML presentation craft for BioForge × HeroCraft 3× daily delivery reports, CEO 3-minute visual learning decks, and studio pitch slides. Enforces visual-first slides, calibrated content density, editorial Paper/Obsidian alternating cadence, smooth keyboard/swipe navigation, and zero AI-slop templates. Distilled from zarazhangrui/frontend-slides (MIT) as pure Markdown."
---

# Frontend Slides — Editorial Web Presentation Craft

> Provenance: Pure-Markdown distillation of [`zarazhangrui/frontend-slides`](https://github.com/zarazhangrui/frontend-slides) (MIT License, audited read-only with zero external shell/Python scripts executed).

Use this skill whenever designing or upgrading **BioForge × HeroCraft 3× daily delivery slide reports** (`tools/build_delivery_report.py`), **`/studio/learning/` 3-minute visual textbooks**, or studio pitch/showcase decks.

## 1. Core Presentation Principles

1. **Zero Dependencies:** Author self-contained HTML + CSS + vanilla JS decks that open instantly on mobile and desktop with zero build steps or external framework runtimes.
2. **Visual-First ("Picture Is Lead, Text Is Support"):** Every slide leads with one focal visual artifact—a 60fps Before/After video clip, an annotated arXiv Figure, an editorial SVG schematic, or a real HeroCraft screenshot—paired with 1–2 concise sentences. **Never produce a wall-of-text slide.**
3. **Distinctive Editorial Character:** Commit to BioForge's signature **Paper (`#F5F3EE`) ↔ Obsidian (`#121318`) alternating plate rhythm**, razor-sharp `1px` architectural borders, single-accent Vermilion (`#E5392D`), and expressive display typography (`Space Grotesk` + `Pretendard Variable` + `JetBrains Mono`). Never use generic purple gradients, random pastel rainbows, or bloated bullet lists.
4. **Authentic Slide Chrome Only:** Display only real deck chrome (delivery ID, date/slot, commit SHA, slide counter `01 / 06`, navigation back link). Never leak internal workflow text (`template`, `Option A`, `generated from`, `preview`).
5. **Reduced Motion & Responsive Integrity:** Support arrow keys, PageUp/PageDown, touch swipe, and clickable progress dots; honor `@media (prefers-reduced-motion: reduce)` on every slide entrance; never negate CSS functions directly (`-clamp()` fails—use `calc(-1 * clamp(...))`).

## 2. Two Calibrated Density Modes

Choose the mode deliberately before building a deck:

| Mode | BioForge Use Case | Slide Architecture |
|---|---|---|
| **Low Density / Visual-First** | `/studio/learning/` 3-minute CEO textbooks, AX Paper briefings, pitch covers | 1 core idea per slide, 1 focal figure/illustration (`max-height: 44svh`), 1–2 crisp Korean sentences, 1 bottom one-liner takeaway box. Split into 5–7 slides rather than cramming. |
| **High Density / Reading-First** | 3× daily Delivery Reports (`07:30 · 12:30 · 19:30 KST`), 5-Gate & Auditor review handouts | Structured comparison grids (3 Before/After video cards, 5-gate status ledger, keyboard matrix, next-slot preview). Tight yet intentional hairline spacing—still zero panel overlap or cramped overflow. |

## 3. Slide Composition & Rhythm Grammar

- **Cover Slide (Slide 01):** Architectural editorial title plate with high-contrast left vermilion rule (`4px`), clear verdict badge (`PASS` / `HOLD` / `PLANNED`), bold headline (`clamp(26px, 5vw, 44px)`), one-paragraph executive summary, and a monospaced telemetry footer bar (`COMMIT · SLOT · BUILT`).
- **Evidence Slides (Slides 02–03):** Lead with 16:9 media panes with clean `1px` inset outlines (`oklch(0 0 0 / 0.1)` / `oklch(1 0 0 / 0.1)`) and minimal top-left `BEFORE` / `AFTER` tags.
- **Verification / Matrix Slides (Slide 04):** Structured hairline rows with clear pass/fail symbols (`✓` / `✗` / `—`) paired with text—never color alone—followed by the independent Auditor verdict callout.
- **Action / Closing Slides (Slides 05–06):** Concrete next steps (3-minute playtest keys or remaining backlog) + clear primary Vermilion CTA (`HeroCraft 바로 플레이 ↗`) and secondary return action (`납품 캘린더로`).
- **Staggered Entrance Discipline:** On non-reduced-motion viewports, apply a clean, subtle upward reveal (`translateY(10px) → 0`, `opacity 0 → 1`, `260ms cubic-bezier(0.2, 0, 0, 1)`, `60ms` stagger across header/visual/body)—never flashy bounce or spin animations.

## 4. Modification & QA Gate

Whenever updating an existing deck or report generator:
- [ ] Count content blocks before adding elements; split into an extra slide instead of shrinking body text below `14px`.
- [ ] Verify slide counter (`01 / 06`), dots, prev/next buttons, and keyboard arrows stay synchronized.
- [ ] Verify every video/image path is relative and exists on disk; include clean fallback states.
- [ ] Verify zero PII (emails, local home directory paths, secret tokens) and zero legacy brand strings in rendered HTML.
