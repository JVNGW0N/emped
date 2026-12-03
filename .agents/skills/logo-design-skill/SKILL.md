---
name: logo-design-skill
description: "Geometric SVG brand-mark, studio logo, Skill Tome icon, and Emote Rarity emblem design rulebook for BioForge × HeroCraft (#14 Brand, #9 UI). Distills kaankiziltug/logo-design-skill (MIT) as pure Markdown covering discovery briefs, black-first geometric SVG construction, optical corrections, 16px-to-512px scale testing, and production SVG hygiene with zero external scripts."
---

# Logo & Emblem Design — Pure Geometric SVG Craft (BioForge × HeroCraft Edition)

> **Provenance & Security Notice (`2026-12-03` Read-Only Audit):** Pure-Markdown distillation of [`kaankiziltug/logo-design-skill`](https://github.com/kaankiziltug/logo-design-skill) (MIT License). **Upstream Python helper scripts and 1,400+ third-party trademarked SVG reference files were intentionally excluded** to keep the repository 100% pure-Markdown, script-free, and trademark-clean.

Use this skill for **BioForge** studio identity marks, **HeroCraft** wordmarks/lockups/favicons, **Skill Tome (`기술서`)** school icons, and **Victory Emote Rarity (`COMMON / RARE / EPIC / LEGENDARY`)** UI emblems.

---

## 1. Core Identity Philosophy (12 Principles)

A mark is an **identifier, not an explanation**: one simple, unmistakable geometric idea that survives at **`16 px` favicon**, **`32 px` in-game HUD slot**, and **`512 px+` hero banner**, in **one flat color**, for years.

1. **Who, What, Why First:** Anchor to BioForge (forging original 3D combat heroes) and HeroCraft (kinetic arena brawler).
2. **Identify, Don't Explain:** One sharp visual hook—never cram a sword, shield, gamepad, globe, and flame into one mark.
3. **Simple, Not Plain:** Strip every non-essential detail, then make **one geometric twist** uniquely ownable.
4. **Relevant, Not Literal:** Evoke kinetic forge/clash energy rather than drawing clip-art stock swords or generic shields.
5. **Distinct & Anti-Cliché:** Explicitly list gaming-studio clichés (generic neon dragon, stock esports shield, unmodified geometric-sans initials) and depart from them.
6. **One-Sentence Concept:** If a mark needs a paragraph to explain, it fails at glance speed.
7. **Small & Large Resilience:** Must read crisply at `16 px` AND hold smooth precision at `1024 px`.
8. **Color-Independent Value Separation:** Works in 1-color black on white, 1-color white on black, and greyscale before any color is applied.
9. **Timeless Over Trendy:** Build on proportion and negative space—never lean on glows, drop-shadows, or multi-stop rainbow gradients to rescue a weak silhouette.
10. **System Foundation:** The same geometric grid should scale cleanly across favicons, Skill Tome slots, Emote Rarity badges, and web headers.
11. **Invisible Optical Craft:** Overshoots, horizontal thinning, centroid nudging, and clean junctions separate pro marks from AI-generated shapes.
12. **Honesty & Trademark Disclaimer:** Never trace or mimic existing trademarks; always recommend trademark & reverse-image checks before commercial lock-in.

---

## 2. Structured 7-Phase Design Process (With Mandatory Concept Checkpoint)

| Phase | Action | Deliverable / Gate |
| :---: | :--- | :--- |
| **1. Brief** | Lock exact name (`BioForge` / `HeroCraft` / Tome or Rarity tier), audience, 3–5 adjectives (e.g., *forged, kinetic, razor-sharp, architectural, playful*), size contexts (`16px`–`512px`), and constraints. | 1-paragraph Design Brief |
| **2. Research & Word Map** | List category clichés as off-limits. Map name + adjectives → concrete visual metaphors & geometric intersections. Choose >= 2 candidate mark types (monogram, abstract symbol, emblem, combination lockup). | Cliché Blacklist + 2–3 Mark Types |
| **3. Concepts** | Draft **8–12 one-sentence concepts** across mark types; score on clarity, distinction, simplicity, and `16 px` legibility. Select the **top 3 most distinct** concepts. | 3 Distinct Concept Statements |
| **4. Black-First SVG** | Describe exact geometric construction in words (grid unit, primitives, radii, exact angles) **before** writing SVG. Build all 3 in solid `#14151A` on white (`viewBox="0 0 256 256"`). | `concept-a/b/c-v1.svg` (monochrome) |
| **5. Test & Refine (>= 2 Loops)** | Render PNGs, inspect via `read_file` at `16px`, `32px`, `64px`, and `512px`, apply optical refinements, fix junctions/near-miss angles, and iterate (`-v2.svg`). | Verified Monochrome Concepts |
| **6. Concept Checkpoint** | **STOP and present the 3 concepts in greyscale** with 1-line idea, fit bullets, and 1 recommendation. Do NOT build the full color/variant kit until direction is approved (unless told to deliver all in one pass). | Co-Founder / Director Direction Pick |
| **7. Final Kit & Export** | Apply approved palette, lockups (`symbol`, `horizontal`, `stacked`), thinned reversed white variant, simplified `16px` favicon cut if needed, and compact clear-space/minimum-size usage rules. | Production SVG Master Set |

---

## 3. Clean Geometric SVG Construction Standard

```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"
     role="img" aria-labelledby="mark-title">
  <title id="mark-title">BioForge studio mark</title>
  <path fill="#14151A" fill-rule="evenodd" d="...Z"/>
</svg>
```

1. **Integer Canvas & Grid Discipline:**
   - Symbols / UI emblems / Skill Tome icons: `viewBox="0 0 256 256"`, uniform padding (`4–8%`, e.g., `16px` safe margin).
   - Horizontal lockups: keep height `256` and scale width proportionally (`0 0 960 256`).
   - Snap dimensions to a shared grid unit (`8` or `16` units on a `256` canvas) and keep coordinates to integers or `1–2` decimals (never `127.999984`).
2. **Exact Geometry & Minimal Anchors:**
   - Use SVG circular arcs (`A r r 0 largeArc sweep x y`) for round segments; place cubic Bézier (`C`) anchors strictly at extrema (top/bottom/left/right) with horizontal/vertical handles (quarter-circle handle ≈ `0.5523 × r`).
   - Compute exact diagonal angles (`0° / 15° / 30° / 45° / 60° / 90°`; `sin 30° = 0.5`, `cos 30° = 0.866`). **Zero accidental `44°` or `88°` near-miss angles.**
   - **Anti-Bone-Effect Corners:** For soft architectural corners of size `s`, start the curve ~`1.3 × s` before the corner with handles ~`0.6 × s` instead of harsh circular fillets.
   - Always close every filled path with `Z`.
3. **Negative Space & Boolean Discipline:**
   - Design hidden negative-space shapes **first**, then construct positive contours around them.
   - Put outer contours and inner cutouts inside **one compound `<path fill-rule="evenodd">`** (or opposite winding under `nonzero`). Merge touching same-color shapes into one path to eliminate anti-aliased hairline seams.
4. **Master SVG Red-Flag Blacklist (Must Be `0` in Final Masters):**
   - **No live `<text>`:** Never rely on system fonts in master logos—construct monogram/wordmark letterforms as explicit `<path>` outlines.
   - **No `<image>` embedded rasters**, **no `<filter>` (blur/glow/drop-shadow)**, and **no fragile `<mask>`/`<clipPath>`** in final masters.
   - **No micro-details `< 1/48` of canvas** (`< 5.3 units` on a `256` canvas) and no hairline strokes (`monoline >= 8%` of mark width to survive `24 px`).
   - **Color Cap:** Max `<= 3` flat brand colors directly on elements (`fill="#..."`, or `currentColor` for UI monochrome icons).
   - **BioForge Brand Compliance:** Every public SVG `<title>`, `aria-label`, and XML markup MUST pass `py tools/doc_guardian.py` (valid XML, zero retired brand strings).

---

## 4. Optical Corrections & HeroCraft Emblem Guidelines

### 4.1 Mandatory Optical Refinements
- **Overshoot (`1–3%`):** Extend round tops/bottoms and sharp pointed vertices slightly (`~3–6 units` on `256`) past cap/baseline so they read equal in height to flat edges.
- **Horizontal Stroke Thinning:** Make horizontal bars `~8–12%` thinner than vertical stems so they appear optically equal.
- **Optical Centroid Alignment:** Triangles and asymmetric marks sit low mathematically—nudge visual mass slightly upward inside square/circular containers.
- **Irradiation Compensation (Reversed Variant):** White marks on dark Obsidian (`#121318`) bloom visually—thin geometry by `~2–4%` in `-white.svg` masters.

### 4.2 HeroCraft Game-UI Emblem Hierarchy (Skill Tomes & Emote Rarity)
When crafting HeroCraft in-game badges (`#9 UI` + `#14 Brand`), **shape silhouette + value contrast MUST differentiate tiers before color**:
- **`COMMON`:** Single clean architectural frame (open square/chevron), low internal density, neutral ink/stone tone.
- **`RARE`:** Distinct chamfered diamond/shield silhouette, crisp inner negative-space cut, cool steel-blue contrast.
- **`EPIC`:** Pointed hexagonal or split-crest silhouette with dynamic `45°`/`60°` diagonal energy, high value contrast.
- **`LEGENDARY`:** Crowned/forged star-crest silhouette with unmistakable silhouette outline at `24 px`, Vermilion (`#E5392D`) + warm Forge Gold accent—still razor-clear in 1-color greyscale.

---

## 5. Mandatory Visual & Technical Testing Checklist

Render every candidate SVG to PNG and inspect visually via `read_file` before presenting (drawing raw SVG without inspecting pixels is drawing blind):

- [ ] **Scale Ladder (`16 px` / `24–32 px` / `64 px` / `512 px`):** Core silhouette survives `16 px` without closing gaps; curves stay smooth at `512 px`.
- [ ] **Monochrome & Reversed:** Passes 1-color black on `#F5F3EE`, 1-color white on `#121318`, and greyscale luminance separation.
- [ ] **Squint, Mirror & Rotation (`90°` / `180°`):** Distinct silhouette when blurred; balanced when mirrored; zero unintended/awkward symbols when rotated.
- [ ] **Letter & Junction Audit:** Every custom letter reads instantly without ambiguity; zoom every stroke junction for zero accidental notches, slivers, lumps, or ink traps.
- [ ] **XML & Brand Gate:** Well-formed SVG XML, `<title>` present, zero `<text>`/`<filter>`/`<image>`, zero retired brand strings (`doc_guardian.py` `EXIT=0`).
- [ ] **Context & Legal Honesty:** Previewed in real BioForge contexts (favicon, `/studio/` header, HUD emblem slot); trademark clearance disclaimer noted for final public brand locks.
