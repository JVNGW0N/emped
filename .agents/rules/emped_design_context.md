---
trigger: always_on
---

# EMPED Core Design Knowledge: GetAmped & Lost Saga Reference

This workspace (`emped`) is a Godot 4.7 3D quarter-view brawler inspired by **GetAmped (겟앰프드)** as its primary combat foundation, blended with **Lost Saga (로스트사가)** hybrid systems (tag combos, charge attacks, down-hits, playable HQ/training lobby). Always respect these authentic muscle-memory controls and UX conventions.

## 1. Authentic GetAmped Controls (왼손 Z·X·C·V + 오른손 방향키, 마우스 0%)
- **Move / Dash**: Arrow keys (`←→↑↓`) — double-tap same direction = **Dash (`D`)** (optional `Shift` assist).
- **`C`**: Weak Attack (`C→C→C`) / Pick up nearby field item.
- **`X`**: Strong Attack (`X→X`) / Throw held item (Hold `X` = Lost Saga hybrid Guard-Break charge).
- **`X + C` (Standing chord)**: **Guard** (front 180° block; 90ms chord grace window so slightly staggered X/C presses convert cleanly into Guard).
- **Guard Counter**: Tap `C` or `X` right after blocking a hit (`0.26~0.30s` window).
- **`V`**: **Jump** (classic GetAmped thumb key; `Space` also bound as secondary jump).
- **`Z` (Hold)**: **Aim / Lock-on** toward nearest enemy.
  - `Z + C` (`A_s`): Aim Light / Accessory projectile or quirk.
  - `Z + X` (`A_b`): Aim Heavy / Beam / AoE.
  - `Z + X + C` (`A_x`): **Ground Special** (MP cost).
- **Context Specials (`XC` in Dash/Air, or dedicated `Z` shortcut)**:
  - `D + C` / `D + X`: Dash Weak / Dash Strong.
  - `D + XC` (or `D + Z`): **Dash Special** (`D_x`).
  - `V + C` / `V + X`: Air Weak / Air Strong.
  - `V + XC` (or `Air + Z`): **Air Special** (`J_x`).

## 2. Authentic Lost Saga Hybrid Elements & Pure Mercenary System
- **Pure Mercenary Roster (단일 용병 체제 — Legacy Base Styles Removed)**:
  - Do NOT expose legacy GetAmped base styles (`격투가 / 스파이 / 에스퍼 / 검사`) to the player. Every character in EMPED is a standalone **Mercenary (`용병`)** with native stats, native weapon, native moveset, and native Awakening.
  - **Hit-Cancel Mercenary Squad Tag Combo (`F1~F4` / `1~4`)**: Equip a 4-Mercenary Squad (`용병 덱`) and cancel attack hit recovery into another Mercenary in your squad with cooldown (IPS anti-infinite counter is preserved across tags!).
  - **Charge Attack (디꾹)**: Hold Strong (`X`) to charge a Guard-Break strike.
  - **Down Attack (땅긁) & Ukemi (낙법)**: Strictly 1 OTG bounce hit on downed targets; press Jump at landing for invincible Ukemi.
  - **No Passive Auto-Aim + Explicit `Z` Lock-On**: Normal/Dash/Air attacks follow manual facing; ONLY holding `Z` locks on and displays the 3D cyan-gold Lock-On Reticle.
  - **Comeback Awakening (피격 충전 · 라운드 1회)**: Awakening gauge charges from taking/blocking damage and is capped at max 1 activation per round (training mode unlimited).
  - **Playable 3D HQ / Training Hub (본부)**: Boot into a live interactive 3D hub where the player can immediately move, test combos/mercenaries on a training dummy, and open Lobby/Room/Loadout menus without leaving the arena feel.

## 3. Lobby, HQ & Waiting Room UX Flow
1. **Full-Screen GetAmped Main Lobby (메인 로비)**: Live 3D rotating mercenary showcase + 4-Slot Mercenary Squad (`F1~F4` 용병 덱) + 19-Mercenary Roster + Room List table (online room code + AI rooms) + Lobby Chat + Quick Start / Create Room + Top tabs (`일반 게임` / `챌린지·연습장` / `게임 대기방`).
2. **Full-Screen Waiting Room (게임 대기방)**:
   - Mode selector: **1:1 듀얼** / **4인 난투 (FFA)** / **2:2 팀전 (Red vs Blue)** / **챌린지 (거대 보스 레이드)** / **본부 연습장**.
   - RED TEAM vs BLUE TEAM / 4-slot mercenary cards with host crown, `READY` toggle, AI bot slots, mercenary preview.
   - Map preview (+40% widened Sky Colosseum & Neon Rooftop), match rules (`1/3/5` stocks, items ON/OFF), 4-char online Room Code copy/share.
3. **3D Mercenary Loadout (내 정보 / 용병 덱)**: Interactive 360° rotatable 3D mercenary pedestal, 4-Slot Mercenary Squad (`F1~F4`), 19 Mercenaries, 5-stat bars (`STR/TEC/SPD/JMP/DEF`), PVE `+0→+10` Enhancement UI (PVP 1.0× Fair Play neutralized), and move command guide.

## 4. Multi-Agent Team Workflow
- Follow [emped_studio_director.md](emped_studio_director.md) (14-division Studio Roster, strict disjoint file ownership, real GPU visual eye-inspection, 9-suite headless QA, and 3-target WebGL2 + `/studio/` deploy). Visual Reference Bible lives in `.agents/skills/emped-agent-team/references/visual_bible.md`.

