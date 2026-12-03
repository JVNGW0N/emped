---
name: frontend-design
description: "Intentional frontend visual design, 2-pass plan-and-critique workflow, AI-cluster calibration, CSS specificity hygiene, and end-user UX microcopy for BioForge × HeroCraft web portals, studio dashboards, devlog blogs, and learning hubs. Adapted from anthropics/skills (frontend-design, Apache-2.0) as a pure-Markdown rulebook."
---

# Frontend Design — Intentional Direction & Critique (BioForge × HeroCraft Edition)

> **Provenance & Security Notice (`2026-12-03` Read-Only Audit):** Pure-Markdown adaptation of [`anthropics/skills`](https://github.com/anthropics/skills) (`skills/frontend-design/SKILL.md`, Apache-2.0 License, zero executable scripts/hooks/telemetry).

Approach every web page, dashboard, blog layout, and learning hub as a studio design lead crafting an unmistakable visual identity for **BioForge × HeroCraft**—never settling for generic AI templates.

> **How This Skill Works With BioForge's Installed Design Stack:**
> - **`frontend-design` (Upstream Direction & Copy):** Creative brief grounding, 2-pass Plan → Review → Build → Critique, AI-cluster calibration, restraint, and UI microcopy.
> - **`hallmark` (Hard Floor):** 14 non-negotiable technical/anti-slop invariants.
> - **`taste-skill` (Editorial Media Craft):** Real 60fps HeroCraft capture leading, equal grid edges, zero violet/neon clichés.
> - **`jakub-ui-craft` (Micro-Precision):** Concentric radii, exact line-heights, `tabular-nums`, `@media (hover: hover)`.

---

## 1. Ground Every Choice in the Subject Matter

Before writing HTML or CSS, anchor three concrete facts from the brief:
1. **Subject:** `BioForge` (independent game studio) shipping `HeroCraft` (60fps 3D anime quarter-view arena brawler).
2. **Audience:** Korean & global action-brawler players, fellow indie game devs, and non-technical co-founders reviewing daily delivery reports and 3-minute visual learning textbooks.
3. **Primary Job of the Surface:**
   - `/studio/` Homepage: get visitors to play `HeroCraft` or inspect real studio progress within 5 seconds.
   - `/studio/blog/` (`BioForge Lab Dispatch`): authentic Korean devlog reading experience with real screenshots/GIFs and zero marketing fluff.
   - `/studio/learning/`: visual-first 3-minute CEO textbooks with effortless slide navigation and inline glossary lookup.

Never apply a financial-SaaS dashboard aesthetic to a combat-action game portal, and never drown a reading surface in arcade noise.

---

## 2. Two-Pass Workflow: Plan → Review → Build → Critique

Never jump straight into coding layout markup. Run two explicit passes:

### Pass 1 — Compact Design Plan & Anti-Default Self-Review
Draft a concise plan covering four axes:
1. **Color Palette (4–6 Named Hex Tokens):** Honor BioForge's locked brand tokens (`--paper: #F5F3EE`, `--surface: #FAF8F4`, `--ink: #14151A`, `--obsidian: #121318`, `--vermilion: #E5392D`, `--hairline: #DDD8CE`) where the brief specifies the BioForge house system.
2. **Typography & Roles:** Limit to **1–2 clearly distinct families** (`Space Grotesk` + `Pretendard Variable` + `JetBrains Mono` for telemetry). Set a clear typographic scale (`The Elements of Typographic Style` discipline) and cap body reading measure under `60–75` characters (never `> 80ch`).
3. **Layout Concept & ASCII Wireframe:** Write a 1-sentence spatial concept plus a compact ASCII wireframe defining alignment (left-aligned editorial flow vs. focused full-bleed media plate).
4. **One Unique Anchor:** Name the **single bold design moment** on the page so everything around it stays quiet and disciplined.

**Mandatory Review Gate Before Coding:** Ask: *"Would I have generated this exact plan for any generic software landing page?"* If yes, revise the generic sections and record what changed and why before writing a single line of CSS.

### Pass 2 — Clean Build, Specificity Hygiene & Visual Self-Critique
- **CSS Selector Specificity Hygiene:** Avoid conflicting class vs. element rules (e.g., `.section` vs. `.cta` padding/margin collisions). Use predictable semantic component classes and CSS custom properties (`:root`) without `!important` wars.
- **Chanel Rule of Restraint:** Before declaring done, inspect a real rendered screenshot (desktop `1280×800` + mobile `390×844`) and **remove one unnecessary decorative element** (redundant divider, orphan badge, extra shadow, or repeated eyebrow).

---

## 3. Calibration Against the 5 AI-Generated Design Clusters

Coding models reflexively cluster around five recognizable defaults. **Where BioForge's house brief locks an axis (e.g., warm Paper + Obsidian plates + Vermilion accent), follow the brief faithfully—never drift into generic SaaS slop on the remaining free axes:**

| AI Default Trap | How to Avoid It on BioForge × HeroCraft |
| :--- | :--- |
| **1. Generic SaaS Card-Kit** | Never slice every section into identical rounded cards with identical `rgba(0,0,0,.1)` shadows and decorative gradient washes. Vary section grammar (full-bleed hero frame, hairline telemetry ledger, split media-prose band, calendar table). |
| **2. Template Micro-Chrome Spam** | Do NOT slap tracked ALL-CAPS eyebrow labels above every heading, middle-dot-stuffed meta chains (`A · B · C · D`), spaced em-dash filler (`WORD — fragment`), or `→` arrows on every button/link. |
| **3. Decorative Numbered Markers** | Use `01 / 02 / 03` **only** when the content is genuinely sequential (a 6-step curriculum, 5-gate delivery pipeline, or timeline). Never number unordered feature lists. |
| **4. Typographic AI Tells** | Never accent a single word inside a headline with random italics or color change. Keep headlines unified and structurally expressive. |
| **5. Scattered Scroll-Fade Cliché** | Avoid uniform fade-and-slide-up animations on every card and section. Use **at most one deliberate orchestrated entrance** (or immediate static clarity) plus crisp, responsive motion directly answering user actions (open, expand, confirm). |

---

## 4. End-User UX Microcopy & Interface Writing

Words in a UI are functional signposts, not filler decoration:
1. **Write From the User's World, Not Internal Architecture:** Say `"알림 설정"` instead of `"웹훅 컨피그"`, `"바로 플레이"` instead of `"WebGL2 인스턴스 마운트"`. Never expose retired internal code names or local file paths on public pages.
2. **Active Voice & Exact Action-to-Feedback Pairing:**
   - Name the exact outcome on every CTA (`"변경사항 저장"`, `"HeroCraft 바로 플레이"`, `"최신 보고서 열기"` — never vague `"제출"` or `"확인"`).
   - Keep vocabulary consistent across the flow: a button labeled `"복사"` produces a toast saying `"복사됨"`.
3. **Actionable Empty & Error States:**
   - Errors never apologize melodramatically and never stay vague (`"오류가 발생했습니다"`). State **what happened** and **how to recover** in one calm sentence.
   - Empty states are invitations to act (`"등록된 방이 아직 없습니다. 새 방을 만들어 친구를 초대해 보세요."`).
4. **One Job per Text Element:** Keep headings crisp, descriptions under 2 lines where scannable, and tone grounded in BioForge's honest indie-studio voice.

---

## 5. Pre-Delivery Verification Checklist (`#14` · `#12` · `EDU-4`)

- [ ] **Plan Reviewed Before Code:** Confirmed palette tokens, 1–2 font families, ASCII layout, and one bold focal moment against the brief.
- [ ] **Zero Generic Defaults:** Checked for SaaS card-kit repetition, fake sequential `01/02/03` numbering, all-caps eyebrow clutter, and single-word headline italics.
- [ ] **Responsive & Accessible Floor (Silent Standard):** Clean desktop `1280×800` first-screen hierarchy + mobile `390×844` zero horizontal overflow + visible `:focus-visible` + `prefers-reduced-motion` support.
- [ ] **Real Copy & Clean Brand:** Active-voice Korean/English UI copy, actionable errors/empty states, `BioForge × HeroCraft` naming unified, zero PII/personal paths.
- [ ] **Visual Critique Completed:** Rendered and inspected actual viewport captures, then cut at least one unneeded decorative element.
