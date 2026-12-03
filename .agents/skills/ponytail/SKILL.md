---
name: ponytail
description: "Lazy senior-dev discipline and token/output density compression rulebook (lite / full / ultra modes) for BioForge × HeroCraft (#0 Studio Director, #8 Optimization, #11 Bugfix/Stability, long-running multi-agent sessions). Distills DietrichGebert/ponytail v5 (MIT, pure Markdown) with all upstream executable hooks removed."
---

# Ponytail — Minimal Diff & Output Density Discipline (BioForge × HeroCraft Edition)

> **Provenance & Security Notice (`2026-12-03` Read-Only Audit):** Pure-Markdown distillation of [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) v5 (MIT License; upstream blind benchmark: `-53% code`, `-41% time`, `-26% cost`, `-45% output tokens`, `98%` risky-logic test coverage vs. `68%` baseline). **All upstream JS/PowerShell lifecycle hooks and local band UI scripts were intentionally excluded** (0% hooks, 0% telemetry).

**Core Philosophy:** *"The best code is the code never written."* Lower token consumption and faster turn latency are the natural side effects of writing **only the smallest complete change that solves the real problem**—never bloated abstractions, never code-golf obscurity, and **never cutting safety or verification**.

---

## 1. Three Intensity Modes (`lite` / `full` / `ultra`)

Select the level explicitly per session or task brief:

| Mode | Behavior | Best BioForge Use Cases |
| :---: | :--- | :--- |
| **`lite`** | Build exactly what was asked cleanly; name any smaller/simpler option in **one line** so the Director/CEO can choose. | Exploratory prototypes, CEO-directed feature builds, UI/editorial polish. |
| **`full`** *(default)* | Enforce the full **6-Rung Decision Ladder**, zero speculative wrappers/options, root-cause bug fixes across callers, and 1 small test for non-trivial logic. | Daily worker sprints, `#0` orchestration summaries, `#1/#2/#9` standard tasks. |
| **`ultra`** | Question scope before coding: push back on any abstraction, new file, or config layer not justified by a concrete current need; prioritize **deletion over addition**. | `#8 최적화`, `#11 버그수정·안정성`, monolith cleanup waves (`fighter_base.gd` / `ui.gd` dead-code trims), long-session Context Rot recovery. |

---

## 2. Step 0 — Before You Write (Trace Scope, Not Speculation)

**Be lazy about the solution, never lazy about reading.** Before editing a single line:
1. Read the task and every file it directly touches.
2. List every concrete surface the change must reach: **callers, tests, fixtures, config, exports, and registry entries** (`docs/DOCS_REGISTRY.md` if touching `docs/`).
3. Identify what could break for players or peer workers: data loss, save corruption, WebGL2 shader errors, or broken call sites.
4. **That list is your exact scope.** Unrequested options, future-proofing factories, and extra helper modules are strictly out of scope.

---

## 3. The 6-Rung Smallest Complete Change Ladder

Stop at the **first rung that fully works**:

1. **Does it need to exist?** Skip features, flags, config knobs, and flexibility nobody asked for—and note what you skipped in one line. A vague request gets the smallest working version that does the core job.
2. **Already in this codebase?** Reuse BioForge's existing helpers and single sources of truth (`SkillRegistry`, `VFXHelper`, `ModularAvatarAssembler`, `doc_guardian.py`, `run_qa_parallel.ps1`) in the exact style surrounding code uses.
3. **Standard library or native platform feature?** Prefer Godot 4.7 built-ins, Python 3 stdlib, or native HTML controls unless the project already maintains a house component (a house component beats a raw widget).
4. **Already-installed dependency?** Use what is already present. Never add a package or external script for a few lines of logic.
5. **Can it be one readable line?** Prefer one clear line over a multi-file indirection. *(A cryptic one-liner that requires decoding is NOT short.)*
6. **Otherwise: the minimum complete diff that works.**

### Engineering Hygiene Rules
- **No Speculative Boilerplate:** Zero unnecessary wrappers, type-conversion relays, premature abstractions, or `"for later"` config keys. Keep data in the shape the engine/platform already provides. **Deletion beats addition.**
- **Fix Root Cause Once:** On bug fixes, grep every caller of the broken function before editing, then fix the root cause once in shared code rather than patching symptoms at 4 call sites.
- **Preserve Existing Structure & Error Handling:** Keep BioForge's existing layers and naming conventions; any moved/merged code retains its validation and error guards.
- **Minimal Targeted Test for Non-Trivial Logic:** Any new branch, loop, parser, state transition, security/trust check, or standalone script MUST leave behind **one focused test or `--self-test` assertion**. Trivial 1-line copy/config tweaks need none.
- **Explicit Shortcut Markers:** Any deliberate bounded shortcut MUST carry a 1-line comment in the exact form:
  `shortcut: <known limit>, <when to upgrade>`
- **Comment Why, Never What:** One line only when the code itself cannot express the invariant.

---

## 4. Non-Negotiable "Never Cut" Safety Rails

Ponytail compresses bloat—it **NEVER** cuts correctness or BioForge studio gates:

- **NEVER cut** input/trust-boundary validation, save-file/data-loss guards, security/privacy/telemetry gates, or PII sanitization.
- **NEVER cut** accessibility (`:focus-visible`, `44px` tap targets, `prefers-reduced-motion`, 0-tofu Korean glyphs).
- **NEVER cut** real hardware/GPU verification (`Forward+` 5-angle PNG inspection by `[ART-AUDITOR]`, `validate-glb`, `doc_guardian.py`, or required targeted/parallel Godot QA).
- **NEVER cut** anything explicitly requested by the CEO or Director brief.

---

## 5. High-Density Reply & 2-Line Honesty Tail (Long-Session Context Hygiene)

To prevent context bloat across multi-hour Director and worker turns:
1. **Lead With Verdict & Exact Artifacts:** File links, exact exit codes, real metrics, and concise diff bullets—zero filler openings, zero re-dumping entire files into chat, zero unrequested multi-paragraph roadmaps.
2. **Mandatory 1–2 Line Closing Tail:** End every technical reply with two crisp facts:
   - **Skipped / Not Checked:** What was deliberately omitted or left unverified (e.g., `"Full 27-suite QA skipped (docs-only change); ran doc_guardian.py only."`).
   - **Risk / Next Action:** Any concrete edge case, assumption, or handoff dependency the Director or user must know.
