---
name: emped-fast-dev
description: Fast, parallelized development workflow for EMPED (Godot 4.7). Use when adding styles, accessories, VFX, stages, or multiplayer features to keep turns fast and tests green.
---

# EMPED Fast Agent Development Skill

## Speed & Parallelism Rules
1. **Never read whole large files if you only need one section**: Check the File Map below and read only the targeted line ranges (`StartLine`/`EndLine`).
2. **Parallelize independent work**:
   - Use `research` subagent for broad codebase surveys.
   - Edit independent files (`character_style_data.gd`, `sd_character_rig.gd`, `vfx_helper.gd`, `ui.gd`) in parallel tool calls.
   - For multi-feature sprints (e.g. new character + new stage + VFX + AI), suggest `/teamwork` so separate workers own separate modules without blocking each other.
3. **Always verify headlessly in <5s before launching GUI**:
   ```powershell
   & "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "c:\Users\wjdgu\OneDrive\Desktop\jungwon\emped" --script res://tests/verify_combat.gd
   ```
4. **Launch visible desktop window on Windows** (never use hidden background daemon):
   ```powershell
   explorer.exe "c:\Users\wjdgu\OneDrive\Desktop\jungwon\실행_EMPED.bat"
   ```

## Fast File Map (`emped/scripts/`)
- `character_style_data.gd` — Style/Accessory configs, categories (`닌자/챔피언/해적/클래식`), 5 stats (`STR/TEC/SPD/JMP/DEF`), move tables (`c_combo`, `x_combo`, `d_c`, `d_x`, `air_c`, `air_x`).
- `sd_character_rig.gd` — Articulated SD 3D rig, style ornaments, procedural poses, hit flash.
- `fighter_base.gd` — Core FSM, dash/brake, guard/counter, grab/throw, charge guard-break, downed/ukemi, wall bounce, Z-aim reticle & specials, net puppet snapshot sync.
- `player.gd` — Local input (`V` jump, `X+C` guard/context-special, `Z` aim, `F` grab, `F1~F4` tag, `1~6` accessories).
- `remote_player.gd` — Host-side authoritative fighter driven by remote client inputs.
- `enemy_ai.gd` — Multi-fighter FFA / 2v2 Team / HQ Training Dummy AI.
- `arena_builder.gd` — Procedural stages (`SKY_ARENA`, `ROOFTOP_RING`).
- `vfx_helper.gd` — `GPUParticles3D`, additive bursts, crescent slashes, shockwaves, sparks, popups.
- `sfx_helper.gd` — Synthesized zero-asset retro arcade SFX (`AudioStreamWAV`).
- `camera_rig.gd` — N-fighter framing camera, trauma shake, FOV punch, KO slow-mo.
- `main.gd` — HQ / 1v1 / 4P FFA / 2v2 Teams + Online Host/Client match orchestrator.
- `net_manager.gd` + `relay_server/server.mjs` — Zero-VPN 4-char Room Code WebSocket multiplayer.
- `ui.gd` — HUD, Combo Counter, Waiting Room (online room-code panel), My Room (categorized loadout & 5-stat bars).
