# EMPED `#6 전투 VFX` → 타 부서 HANDOFF 제안서

> **작성일:** 2026-12-03  
> **작성:** `#6 전투 VFX·타격감·카메라` (Gemini 4 Neon XHigh)  
> **참고:** `#6` 독점 소유 파일 외 타 파일은 일체 수정하지 않았으며, 시각 감사 과정에서 발견된 타 부서 소관 항목 및 후속 협업 안건을 아래에 정리합니다.

---

## 1. `#7 Opus` (리깅·모션·`scripts/fighter_base.gd` 소유) 인계 안건

### (1) `FighterBase.guard_shield` C등급 비눗방울 구체 OFF 또는 애니 실드 교체 [우선순위: HIGH]
- **위치:** `scripts/fighter_base.gd:688-707`, `2490`, `3798`, `4321`
- **근거 캡처:** `C:\dev\emped_videos\vfx_grade\before\06_guard_and_break.png` (좌측)
- **현상:** 가드 시 `SphereMesh(radius=1.05)` + `StandardMaterial3D` 반투명 하늘색 발광 구체가 캐릭터 전체를 감싸며 전형적인 C등급 뿌연 비눗방울 글로우로 보임.
- **제안:**
  1. **즉시 조치(권장):** `VfxQualityFlags`에 `ENABLE_GUARD_BUBBLE_SPHERE = false`를 참조해 가드 구체 상시 표시를 끄고, 캐릭터의 가드 포즈(`Sword_Block`/`Idle_Shield`) + 기존 `sd_rig` 가드 표정(`_cur_face_expr == "guard"`)만으로 깔끔하게 표현.
  2. **후속 업그레이드:** 가드 피격 성공 시점에만 `VfxHelper.spawn_hit_sparks` 기반의 1~2프레임 진한 먹선·청백 육각/십자 가드 임팩트 플래시를 발동.

### (2) 무기/각성 파츠 내 상시 발광 구체·토러스 오라 점검 [우선순위: MEDIUM]
- **위치:** `scripts/fighter_base.gd:1322, 1616, 1679`, `scripts/rig/acc_*.gd`, `scripts/rig/awakening_*.gd`
- **제안:** `#7` 모션/리그 정비 시 외곽선 없는 단순 발광 구체·토러스 링이 캐릭터 주위를 가리는 파츠가 있다면 `VfxQualityFlags` 연동으로 비활성화하거나 진한 먹선 툰 셰이더(`toon_character.gdshader` + `toon_outline.gdshader`)로 통일 권장.

---

## 2. `#2 Neon` (PVE · 챌린지 모드) 인계 안건

### (1) 보스 광폭화 예고 (`spawn_boss_enrage_windup`) 시각 변경 공유 [완료/자동 적용]
- **내용:** `VfxQualityFlags.ENABLE_BOSS_ENRAGE_GLASS_CYLINDER = false` 적용으로 `spawn_boss_enrage_windup`에서 보스 몸체를 가리던 거대한 반투명 빨간 유리 원통(`pillar_cyl`), 넓은 나선 벽(`spiral_piv`), 상단 노란 링(`halo_ring`)을 화면에서 비활성화하고 **선명한 바닥 광폭화 텔레그래프(`shape_mode=4`)만 유지**했습니다.
- **API 호환:** 반환 `Dictionary` 키 및 `update_boss_enrage_windup()` / `recycle_boss_enrage_windup()` 동작은 100% 동일하므로 `pve_manager.gd` 수정 불필요.
- **챌린지 보스 신규 이펙트 요청:** 지시 10:45 챌린지 모드 보스 스킬에 신규 VFX가 필요할 경우, C등급 함수(`spawn_flame_pillar`, `spawn_energy_beam`, `spawn_energy_dome`, `spawn_double_shell_orb`, `spawn_burst`) 대신 A등급 승격 함수(`spawn_slash_arc_exact`, `spawn_haki_lightning`, `spawn_black_flames`, `spawn_ice_spikes`, `spawn_dragon_twister`, `spawn_ground_slam_impact`, `create_pve_telegraph_visual`, `CameraRig.trigger_impact_frame`)를 호출해 주세요.

---

## 3. `#17 Opus` (설계 — `docs/combat/REFERENCE_NOTES_LOSTSAGA.md`) 참고

- 본 작업 시점(12:15 KST)에 `docs/combat/REFERENCE_NOTES_LOSTSAGA.md` 파일이 아직 생성되지 않아 직접 대조하지 못했습니다.
- `#17`에서 로스트사가 이펙트 레퍼런스 절이 작성되면, 차기 스프린트에서 본 등급표의 C등급 OFF 항목(예: 화염 기둥, 빔, 고무팔, 잔상)을 로스트사가·애니 작화식으로 재설계할 때 1:1 반영하겠습니다.

---

## 4. `#0 총괄디렉터` / `Opus 감사관` 납품 관문 참고

- **납품 보고서 첨부용 미디어 경로:** `C:\dev\emped_videos\vfx_grade\`
  - 비교 보드: `vfx_before_after_board.png`
  - 60fps Forward+ 루프 MP4 3편 (전부 1.0~1.4 MB, ≤3MB 규격 충족):
    - `loop_01_anime_slashes_and_hits.mp4`
    - `loop_02_signature_elements_and_boss.mp4`
    - `loop_03_cel_projectiles_flight.mp4`
- **차기 B/C 리메이크 우선순위 추천(18:00 이후 스프린트):**
  1. **화염 기둥(`spawn_flame_pillar`) 애니 작화 리메이크:** 원통/십자 스프라이트 대신 3D 꺾인 2~3단 셀 화염 혀 메쉬 + 진한 먹선 외곽 + 바닥 흑탄 데칼.
  2. **에너지 빔(`spawn_energy_beam` / `spawn_final_spark_beam`) 애니 작화 리메이크:** 양끝이 잘린 유리 파이프 대신 카메하메하/파이널스파크형 뾰족 테이퍼드 헤드 + 고속 먹선 스트릭 리본 + 1~2프레임 흑백 임팩트 프레임 연동.
  3. **대시 잔상(`spawn_dash_ghost`) 스미어 리메이크:** 캡슐+구체 대신 실제 파이터 실루엣 스냅샷 또는 지면 2~3줄 날카로운 먹선 스피드 스미어 스트로크.
