---
name: archify-diagrams
description: "Editorial architecture, workflow, sequence, data-flow, state-machine, and paper-figure diagramming skill for BioForge × HeroCraft documentation and EDU-1/2/3 textbooks. Combines Archify's 10 verified diagram topologies (Apache-2.0) with editorial deletion-first SVG clarity (MIT) as a pure-Markdown rulebook."
---

# Archify Diagrams — Verified Editorial System & Paper Schematics

> Provenance: Pure-Markdown synthesis of [`tt-a1i/archify`](https://github.com/tt-a1i/archify) (Apache-2.0 License) and editorial diagram discipline from [`cathrynlavery/diagram-design`](https://github.com/cathrynlavery/diagram-design) (MIT License), audited read-only with zero external binary execution.

Use this skill for **EDU-1 (GameDev 6-Step Textbook)**, **EDU-2 (AI Harnessing)**, **EDU-3 (AX Paper Lab Figure overlays)**, and technical architecture specs across BioForge × HeroCraft.

## 1. Deletion-First Clarity Philosophy

**The highest-quality diagram move is usually deletion.**
- **One Distinct Idea per Node:** Two components that always move together belong in one node.
- **Every Arrow Earns Its Ink:** If sequence or hierarchy is already obvious from spatial alignment, delete redundant arrows.
- **Target Density 4 / 10:** Technically accurate yet scannable in 5 seconds without a legend manual. **Above 9 nodes, split into an Overview + Detail diagram.**
- **Vermilion Is Editorial Focus, Not Decoration:** Highlight **only 1–2 focal nodes** in `#E5392D` (the bottleneck, the key fix, or the novel mechanism). Using accent color on 5+ nodes destroys visual signal.
- **Ask First:** *"Does a reader learn more from this diagram than from a 3-column table or a 2-sentence paragraph?"* If no, write the table or prose instead.

## 2. The 10 Native Diagram Topologies (Type Router)

Choose ONE dominant axis per diagram—never blend two conflicting layout grammars:

| Topology | When to Use in BioForge × HeroCraft | Layout Discipline |
|---|---|---|
| **`architecture`** | Modules, Godot scenes, client ↔ Seoul relay ↔ GitHub Pages boundaries | Left-to-right or top-to-bottom main path; group trust/ownership zones in clean dashed hairline boundaries |
| **`workflow`** | 5-Gate Delivery Pipeline, 3-beat attack frame flow, multi-agent sprint handoff | Linear numbered stages (`① → ② → ③`) with explicit gate conditions on branches |
| **`sequence`** | Rollback netcode packet exchange, WebGL2 boot stages, MCP tool request/response | Vertical actor lifelines, time descending cleanly, explicit latency deltas (`8.9ms`) |
| **`dataflow`** | `SkillRegistry` → `FighterBase` → `VFXHelper`, input buffer queue, telemetry pipeline | Show fan-in queues, capacity limits, and concrete artifact outputs at each edge |
| **`lifecycle`** | Fighter state machine (`Idle → Attack → Hitstun → Knockdown → Ukemi`) + Watchdog recovery | Explicit guard triggers on every transition arrow; terminal/recovery states visually anchored |
| **`erd`** | Profile save schema (`user://`), deck/glossary JSON relations | Column-first tables with explicit PK/FK links; group domains into solid rectangular columns |
| **`tree`** | 53-bone rig hierarchy, repository exclusive ownership map, 17-division studio org chart | Single-parent containment, balanced sibling spacing, clean orthogonal connectors |
| **`class`** | Base Fighter vs AI vs Rig/Choreographer interfaces | Show only behavior-relevant fields/methods, never dump entire file listings |
| **`timeline`** | AI paper lineage (`Attention 2017 → CoT/ReAct 2022 → SWE-agent/MetaGPT 2024–2026`), sprint log | Proportional or milestone horizontal axis with clear year anchors |
| **`waterfall`** | Frame budget (`6.8ms / 16.6ms` breakdown), WebGL2 boot latency breakdown | Shared time/ms axis showing exact overlap, critical path, and headroom |

## 3. BioForge Editorial SVG Visual Contract

Every inline or standalone SVG created for `/studio/learning/` or docs MUST bind strictly to BioForge's paper/ink palette:

- **Canvas Background:** Warm Paper `#F5F3EE` (or `#FAF8F4` card ground) — **NO drop shadows, NO neon glow filters, NO 3D bevels, NO generic Mermaid rainbow fills.**
- **Primary Ink & Strokes:** `#14151A` (`1.5px–2px` crisp lines, `rx="2"` or `rx="4"` sharp architectural corners).
- **Secondary / Structural Hairlines:** `#C5BFB2` / `#DDD8CE` for zone containers and subtle guide axes.
- **Single Focal Accent:** Vermilion `#E5392D` (max 1–2 focal nodes, arrows, or numbered callout circles `① ② ③`).
- **Secondary Semantic Accent (Data/Comparison Only):** Blueprint Cobalt `#1D4ED8` for baseline/reference contrast, Emerald `#16A34A` strictly for verified `PASS` states.
- **Typography Inside SVG:** `Pretendard, 'Noto Sans KR', sans-serif` for Korean explanations (`>= 13px` readable at mobile width) and `JetBrains Mono, monospace` for technical tokens/numbers (`tabular-nums`).

## 4. Paper Figure Annotation Protocol (EDU-3 AX Paper Lab)

When explaining an open-access paper (arXiv / ACM / Eurographics):
1. Always cite the exact paper title, authors/year, Figure number, and open-access URL.
2. Overlay **at most 3–4 numbered focal callouts (`① ② ③`)** in Vermilion `#E5392D` with clean non-crossing leader arrows and crisp Korean 1-line captions.
3. For Before/After benchmarks, redraw noisy academic tables into a clean 2-bar or 2-panel visual comparison anchored to real HeroCraft numbers (e.g., `Singapore 180ms → Seoul 8.9ms`), retaining source attribution.

## 5. Pre-Delivery Diagram Checklist

- [ ] Node count `<= 9` (or cleanly split into Overview + Detail).
- [ ] Zero overlapping labels, zero crossing arrows through node text, zero clipped SVG `viewBox` edges.
- [ ] Focal Vermilion `#E5392D` limited to `1–2` hero elements.
- [ ] All text legible at both desktop (`960px`) and mobile (`390px`) without squinting; zero `EMPED` / `임페드` legacy text.
