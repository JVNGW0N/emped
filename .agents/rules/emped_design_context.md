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

## 2. Authentic Lost Saga Hybrid Elements
- **Original Lost Saga reference**: Arrow keys + `A`(Jump), `S`(Guard), `D`(Attack / Hold `D` = 디꾹 charge), 4 gear skills (`SD` weapon, `ASD` armor, `AD` helm, `AS` cloak) on cooldown gauges, `1~0` real-time mercenary tag-swapping, gear-drop KO.
- **What EMPED adopts as hybrid**:
  - **Hit-Cancel Tag Combo (`F1~F3` / `1~3`)**: Cancel attack hit recovery into another Style with cooldown.
  - **Charge Attack (디꾹)**: Hold Strong (`X`) to charge a Guard-Break strike.
  - **Down Attack (땅긁) & Ukemi (낙법)**: 1 OTG bounce hit on downed targets; press Jump at landing for invincible Ukemi.
  - **Playable 3D HQ / Training Hub (본부)**: Boot into a live interactive 3D hub where the player can immediately move, test combos/accessories on a training dummy, and open Lobby/Room/Loadout menus without leaving the arena feel.

## 3. Lobby, HQ & Waiting Room UX Flow
1. **Full-Screen GetAmped Main Lobby (메인 로비)**: Live 3D rotating character showcase + Room List table (online room code + AI rooms) + Lobby Chat + Quick Start / Create Room + Top tabs (`대전 로비` / `마이룸·장비` / `챌린지` / `3D 연습장`).
2. **Full-Screen Waiting Room (게임 대기방)**:
   - Mode selector: **1:1 듀얼** / **4인 난투 (FFA)** / **2:2 팀전 (Red vs Blue)** / **챌린지 (3-Wave Boss)** / **본부 연습장**.
   - RED TEAM vs BLUE TEAM / 4-slot character cards with host crown, `READY` toggle, AI bot slots, style/accessory preview.
   - Map preview, match rules (`1/3/5` stocks, items ON/OFF), 4-char online Room Code copy/share.
3. **3D My Room / Loadout (마이룸)**: Interactive 360° rotatable 3D character pedestal, 4 Base Styles (`F1~F4`), 10 Anime/Admiral Accessories (`1~0`: Ace, Cyber, Gravity, Chidori, Zoro, Luffy, Rasengan, Akainu, Aokiji, Kizaru), 5-stat bars (`STR/TEC/SPD/JMP/DEF`), and move command guide.

## 4. Multi-Agent Team Workflow
- For multi-file sprints (Lobby UI + Shaders/VFX + Combat + QA), activate the **`emped-agent-team`** skill (`.agents/skills/emped-agent-team/SKILL.md`) and follow its 5-role file ownership matrix and Visual Reference Bible (`references/visual_bible.md`).

