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
1. **Main Hub / HQ (본부 · 연습장 겸용)**: Live 3D training ground with dummy bot + floating overlay buttons (`방 만들기 / 대전 시작`, `마이룸 · 장비/스타일 세팅`, `연습 모드 설정`, `키 설정`).
2. **Waiting Room (대기실)**:
   - Mode selector: **개인 난투 (FFA 2~4인)** / **팀전 (Red vs Blue)** / **1:1 듀얼** / **연습장**.
   - Player/AI slots (team toggle, add/remove AI bots, style/accessory preview).
   - Map selector & match rules (Stocks `1~5`, Ring-Out ON/OFF, Item spawn rate).
   - Ready / Start flow + match result screen with Rematch / Return to Waiting Room / Return to HQ.
3. **My Room / Loadout (마이룸)**: Pick Style, Accessory, check 5 stats (`STR/TEC/SPD/JMP/DEF`), preview 14-slot move list, and customize colors/parts.

