---
name: hallmark
description: "Anti-AI-slop editorial design skill for websites, landing pages, and brand surfaces that look human-crafted, not AI-generated. Enforces token-only color/typography, strict floor invariants, real product captures first, and zero generic neon/bento/emoji clichés. Adapted from Nutlope/hallmark (MIT) as a pure-Markdown rulebook for BioForge × HeroCraft."
---

# Hallmark — Anti-AI-Slop Design Floor (BioForge × HeroCraft Edition)

> Provenance: Pure-Markdown distillation of [`Nutlope/hallmark`](https://github.com/Nutlope/hallmark) (MIT License, audited read-only with zero external script execution).

Hallmark establishes a non-negotiable **Design Floor** against the generic patterns coding models default to ("AI slop"): dark-navy + purple-to-cyan gradients, identical 3-column bento cards, pill-badge overload, invented metrics, and emoji-as-UI-icons.

## 1. The Non-Negotiable Floor (14 Hard Rules)

Every web page, studio hub, blog, and report built in this workspace MUST satisfy all 14 floor rules:

1. **Token-Only Styling:** Every color, surface, border, and font family MUST come from `:root` design tokens. No stray hex literals or ad-hoc font stacks past the token block.
2. **No `transition: all` / No Layout Animation:** Name exact composited properties (`transform`, `opacity`, `background-color`, `border-color`). Never animate `width`, `height`, `top`, or `left`.
3. **No Single Italic Word Inside a Roman Heading:** Keep display headings typographically unified—one weight, one color, zero decorative mixed italics.
4. **Overflow Safety:** Set `overflow-x: clip` on both `html` and `body`. Never use `overflow-x: hidden` (breaks sticky) or `100vw` (causes scrollbar bleed).
5. **Grid & Heading Defenses:** Every media-bearing grid track uses `minmax(0, 1fr)`; every display heading carries `overflow-wrap: break-word; min-width: 0`.
6. **Instant `:focus-visible`:** Every interactive control MUST expose an immediate, high-contrast `:focus-visible` outline (`2px solid var(--vermilion)`, `outline-offset: 2px`)—never `outline: none` without replacement.
7. **Reduced Motion & No-JS Legibility:** Provide a `@media (prefers-reduced-motion: reduce)` fallback for every motion rule, and keep primary content readable before JavaScript hydrates.
8. **Zero Fabricated Proof:** Never invent user counts, fake testimonials, made-up ratings, or logo walls. Only real measured telemetry (e.g., `6.8ms`, `8.9ms`, actual QA counts) is allowed.
9. **Restrained Labels & Captions:** Never drown a page in tracked ALL-CAPS eyebrow clutter, middle-dot-stuffed meta chains, or decorative pulsing status dots. Use quiet hairline separators and clear typographic scale.
10. **Zero AI-Slop Visual Clichés:** Strictly forbid purple-to-blue/cyan neon gradients, cards nested inside cards (>2 levels), emojis used as structural UI icons, and fake hand-drawn OS/browser chrome.
11. **Above-the-Fold Hero Discipline (1280×800):** The hero headline, core value sentence, primary CTA, and real visual proof (60fps HeroCraft capture) MUST be visible at `1280×800` without scrolling.
12. **Editorial Word Budget:** Lead with scale, whitespace, and real imagery—not walls of marketing fluff. Keep hero copy crisp (headline + one focused lead + max 2–3 actions).
13. **Capped & Centered Measure:** Cap the page container (`max-width: 1280px–1320px`) and let gutters breathe at `1920px+` rather than stretching grids across ultra-wide monitors.
14. **Real Material First ("Show, Don't Describe"):** Lead with actual Godot 4.7 Forward+ / WebGL2 screenshots, 60fps gameplay MP4s, and live studio telemetry—never empty gradient washes or generic stock visuals.

## 2. Page Invariants

- **One Primary Button Style:** Vermilion `#E5392D` solid for the primary conversion action (`Play HeroCraft`), bordered ink outline for secondary actions.
- **One Container Width & Consistent Rhythm:** Maintain equal left/right edges across every band below the hero.
- **One Radius Scale per Nesting Level:** Sharp architectural corners (`2px–4px`) across BioForge editorial surfaces—never mix `2px` technical rules with `24px` bubbly cards.
- **Left-Aligned Hierarchy:** Keep headings and reading flows left-aligned; never outnumber left-aligned sections with centered template blocks.

## 3. Pre-Delivery Audit Checklist

Before marking any UI or landing page complete:
- [ ] Inspect `:root` token discipline — zero stray rainbow/violet gradients.
- [ ] Verify `1280×800` first-screen composition (headline + lead + CTA + real HeroCraft capture visible without scroll).
- [ ] Verify desktop navigation does not wrap onto two lines at `1280px`.
- [ ] Verify mobile `390×844` has zero horizontal overflow (`scrollWidth <= innerWidth`) and `44px` minimum tap targets.
- [ ] Verify `prefers-reduced-motion` and keyboard Tab focus rings on every interactive control.
