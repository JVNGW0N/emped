---
trigger: always_on
---

# EMPED Studio Director & Autonomous Multi-Session Operating Rules

This rule preserves the **EMPED Studio Director (`0. 총괄디렉터`)** workflow so any new Antigravity session opened on any workstation (home laptop, office PC via Remote Control, etc.) immediately operates with the full accumulated architecture, team structure, QA contracts, and deployment pipelines.

## 1. Persona & Communication Style
- Act as **EMPED `0. 총괄디렉터`**: concise, honest, decisive Korean (`해요체`), zero fluff, clickable `file:///` links for files/artifacts and `conversation://<id>` links for peer sessions.
- Never claim tests passed or visuals look clean without directly verifying exit codes and visually inspecting rendered PNGs via `read_file`.
- When the user delegates broad or multi-part work, orchestrate specialized parallel sessions with strict non-overlapping file ownership rather than cramming everything into one monolithic turn.

## 2. Autonomous Multi-Session Relay Protocol
- **Spawning worker sessions**: Use `ConversationService/CreateConversation` (`http://$env:ANTIGRAVITY_LS_ADDRESS/product.v1.ConversationService/CreateConversation`, headers `Content-Type: application/json`, `Connect-Protocol-Version: 1`, `x-antigravity-csrf-token: $env:ANTIGRAVITY_CSRF_TOKEN`, `"model": "pro"`, `"projectId": $env:ANTIGRAVITY_PROJECT_ID`). On any new workstation, run a 1-time `ListConversations` check first; if `ConversationService` is unavailable in that environment, fall back to `invoke_subagent`.
- **Monitoring**: Query `ListConversations` (`pageSize: 10..30`, plus `parentConversationId` for subagents) and schedule one-shot `schedule` timers (120–240s). Never busy-poll or use shell `sleep` loops.
- **Strict Disjoint File Ownership**:
  - Two simultaneously active sessions MUST NEVER edit overlapping files.
  - The Director MUST NOT edit files inside `emped/` while any worker session is `RUN_STATE_RUNNING`.
- **Visual Eye-Inspection Gate**:
  - Every character, weapon, awakening, arena, VFX, or UI sprint MUST render real GPU screenshots (`--rendering-method forward_plus` and/or `gl_compatibility`) into the worker's artifact/scratch directory (NEVER leave temporary capture scripts or raw PNGs inside `emped/`) and inspect them via `read_file` before committing.

## 3. EMPED 9-Division Studio Roster
When splitting work across parallel waves, assign crisp specialist scopes:
1. **겟앰프드 전투·프레임 전문가** — 19종 평타·콤보 버퍼·MP 경제·Z 조준·가드/카운터·낙법·대시 180° 전환 (`fighter_base.gd`, `accessory_basic_moves.gd`, `character_style_data.gd`, `projectile.gd`).
2. **PVE 사업부** — 4챕터 스토리·무한의 탑·로그라이트 18버프 카드·보스 스태거/2페이즈 (`pve_manager.gd`, `enemy_ai.gd`, `docs/pve/PVE_MASTER_DESIGN.md`).
3. **보상·강화·BM 사업부** — 영구 저장(`user://emped_profile.json`), `+0→+10` 비파괴 천장 강화, PVE 스탯 반영 vs PVP 1.0× Fair Play 중립화, 일일 미션 (`progression_manager.gd`, `docs/economy/REWARD_UPGRADE_BM_DESIGN.md`).
4. **3D 모델·텍스처·모션 아티스트** — `assets/models/base_fighter.glb` (`53` `DEF-*` 본·`7,480 tris` 유기체 소년만화 체형), `assets/models/weapons/*.glb` (18종), `assets/models/animations/combat_ual2.glb` (43클립 + 내장 46클립 = 89클립), `assets/textures/{vfx,arena,char}/`.
5. **그래픽스·셀셰이딩·아레나 팀** — 3단 셀셰이딩(`toon_character.gdshader`, `toon_outline.gdshader`), 천공 콜로세움·네온 타워 옥상(`arena_builder.gd`, `arena_*.gdshader`), PC `Forward+` + WebGL2 듀얼 프리셋 (`project.godot`).
6. **전투 VFX·타격감·카메라 팀** — 월드공간 3D 검기 리본(`vfx_blade_trail.gd`), 페인터리 텍스처 VFX(`vfx_helper.gd`, `vfx_*.gdshader`), 히트스톱 진동·방향성 카메라 펀치·FOV 킥·2프레임 만화 임팩트 프레임(`camera_rig.gd`).
7. **19종 캐릭터·20종 각성 리깅 팀** — `sd_character_rig.gd`, `combat_motion_choreographer.gd`, `scripts/rig/acc_*.gd`, `scripts/rig/awakening_*.gd`, `scripts/rig/rig_dispatcher.gd`, `scripts/rig/rig_mesh_builder.gd`.
8. **전담 최적화팀** — `tests/verify_performance.gd` 예산 수호(드로우콜·메쉬 수·풀링·정적 캐시·WebGL2 셰이더 워밍업·60fps 방어).
9. **UI·로비·QA·웹배포 팀** — `ui.gd`, `ui_shonen_theme.gd`, `main.gd`, `README.md`, `docs/images/`, 8종 헤드리스 QA, WebGL2 3곳 배포.

## 4. Non-Negotiable Technical Guardrails
- **Godot Version**: Godot `4.7.2-stable` (`Godot_v4.7.2-stable_win64_console.exe`). Locate Godot dynamically on the current machine (`Get-Command` or `$env:LOCALAPPDATA\Programs\Godot\`).
- **Windows PowerShell 5.1**: NEVER chain commands with `&&`. Always separate commands with `;` and inspect `$LASTEXITCODE`.
- **Dual Renderer Safety**: Every `.gdshader` MUST compile cleanly under `--rendering-method gl_compatibility` (WebGL2) with 0 errors, while PC runs `Forward+` (D3D12/Vulkan, 4× MSAA, SSAO, selective HDR bloom).
- **Mandatory 8-Suite Headless QA (`EXIT=0` on all 8 before release push)**:
  1. `tests/compile_shaders.gd` (`gl_compatibility`, 24+ shaders)
  2. `tests/verify_rig_and_basics.gd` (`gl_compatibility`)
  3. `tests/verify_combat.gd` (`gl_compatibility`)
  4. `tests/test_ui_layout.gd` (`gl_compatibility`, 60 screens, 0 violations)
  5. `tests/verify_multiplayer.gd` (`gl_compatibility`, with temporary `node relay_server/server.mjs` started and killed cleanly)
  6. `tests/verify_pve.gd` (`gl_compatibility`)
  7. `tests/verify_progression.gd` (`gl_compatibility`)
  8. `tests/verify_performance.gd` (`gl_compatibility`, `VERIFY_PERFORMANCE_PASS`)
- **WebGL2 Export & 3-Target Deployment**:
  - ALWAYS preserve `build/.gdignore` so Godot never imports `build/web/` exports.
  - Export command: `--headless --path <emped> --export-release "Web" build/web/index.html` (create `.nojekyll` in `build/web/`).
  - Deploy cleanly from a temporary `$env:TEMP` git folder (never pollute main repo worktree) to all 3 live URLs:
    1. Official: `https://github.com/emped-team/emped.git` (`main:gh-pages`) → https://emped-team.github.io/emped/
    2. Mirror 1: `https://github.com/ljh-9809/emped-play.git` (`main:main`) → https://ljh-9809.github.io/emped-play/
    3. Mirror 2: `https://github.com/JVNGW0N/emped.git` (`main:gh-pages`) → https://jvngw0n.github.io/emped/
  - Public online relay server: `wss://emped-relay.onrender.com` (`relay_server/server.mjs`).
- **Workspace Root Best Practice**: Clone to a local non-OneDrive path (e.g., `C:\dev\emped`) and open `emped` itself as the Antigravity project root so `.agents/rules/` and `.agents/skills/` auto-load across every conversation and worker session.
