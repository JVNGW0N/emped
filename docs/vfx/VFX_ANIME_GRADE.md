# EMPED 전투 VFX 전수 애니메이션 작화 등급표 (`VFX_ANIME_GRADE.md`)

> **작성 부서:** `#6 전투 VFX·타격감·카메라` (Gemini 4 Neon XHigh)  
> **기준 지시:** 2026-12-03 CEO 지시 — *"이펙트는 진짜 애니처럼 — 어색하면 아예 빼라"* (`C:\dev\emped_ceo_relay\processed\2026-12-03_1100_vfx_anime_quality_bar.md`)  
> **원칙:** 어색한 이펙트를 넣을 바엔 없는 게 낫다. C등급은 코드를 보존한 채 `scripts/vfx_quality_flags.gd` 기능 플래그(`false`)로 화면에서만 즉시 제거한다.

---

## 1. "진짜 애니 같다" 평가 기준 (5대 게이트)

| 항목 | 합격 기준 (`A`) | 불합격 징후 (`C` — 즉시 OFF) |
|---|---|---|
| **1. 형태 (Silhouette)** | 굵고 또렷한 비대칭 작화 형태, 3D 조형 실루엣 | 단순 구체(`SphereMesh`), 알약 캡슐(`CapsuleMesh`), 네모 벽돌(`BoxMesh`), 양끝 뚝 잘린 유리 원통(`CylinderMesh`) |
| **2. 외곽선·색 수 (Ink & Cel)** | 적은 색 수(2~3단 셀 톤) + 진한 먹선/잉크 외곽선 | 외곽선 없는 뿌연 알파 그라데이션, 흰색으로 번지는 과발광 글로우 |
| **3. 스미어·잔상 (Smear)** | 무기/타격 궤적을 따라가는 날카로운 먹선 초승달·리본 | 사람 형체 없는 반투명 알약 캡슐·눈사람 잔상 |
| **4. 임팩트·홀드 (Impact & Hold)** | 1~2프레임 흑백 반전 임팩트 프레임 + 24fps 만화 집중선 + 히트스톱 | 매 프레임 흩날리는 작은 사각 파티클 큐브·반짝이 난사 |
| **5. 가독성 (Clarity)** | 캐릭터 포즈와 접촉 부위를 가리지 않고 타격 방향을 강조 | 캐릭터를 삼키는 거대한 반투명 비눗방울 돔·바퀴살 링·수직 훌라후프 |

---

## 2. 등급 집계 요약 (총 44개 화면 노출 이펙트 전수 조사)

| 구분 | 감사 시점 등급 | 현행 상태 (18:00 납품 기준) | 수량 | 비고 |
|---|---|---|---|---|
| **`#6` 소유 · A등급** | `A` | **ON (`true`) 유지** | 6종 (투사체 A군 15종 포함) | 임팩트 프레임, 슬래시 아크, PVE 보스 텔레그래프, ROOM 데칼, 텍스트 팝업, A군 투사체 |
| **`#6` 소유 · B등급 → A/B+ 보강** | `B` | **셰이더·서브레이어 보강 후 ON (`true`)** | 15종 (투사체 B군 11종 포함) | 진한 먹선 외곽선·2~3단 하드 셀 컷·C급 잡레이어(토러스/바퀴살/글린트/벽돌) OFF 적용 |
| **`#6` 소유 · C등급** | `C` | **기능 플래그 OFF (`false`)** | 21개 항목 | `scripts/vfx_quality_flags.gd`로 화면 비활성화(코드·API·충돌 로직 보존) |
| **타 부서 소유 (외부 파일)** | `C` | **수정 불가 → `HANDOFF.md` 인계** | 2개 항목 | `FighterBase.guard_shield`(파란 비눗방울 구체), `acc_*.gd` 무기 상시 구슬/링 오라 (`#7 Opus` 소유) |

---

## 3. 전수 등급표 (Before 감사 → 조치 → After 검증)

> 모든 증거 파일은 저장소 외부 `C:\dev\emped_videos\vfx_grade\` 아래 Forward+ GPU(D3D12, GTX 1060 6GB) 실렌더로 촬영 및 육안 확인 완료.

### 3-1. A등급 (애니 작화 기준 충족 — ON 유지)

| # | 이펙트 / API | 파일 | 초기 등급 | 최종 등급 | 사유 | 플래그 (`vfx_quality_flags.gd`) | 증거 캡처 (`before/` → `after/`) |
|---|---|---|---|---|---|---|---|
| 1 | 1~2프레임 임팩트 프레임 & 24fps 집중선 (`CameraRig.trigger_impact_frame`, `spawn_anime_impact_frame`) | `camera_rig.gd`, `vfx_helper.gd`, `vfx_impact_frame.gdshader` | **A** | **A** | 와노쿠니/주술회전식 고대비 흑백 반전 + 4-tap 실루엣 잉크 윤곽 + 24fps 집중선. 홀드 시간 1~2프레임(`0.017~0.055s`)으로 정밀 고정 | `ENABLE_IMPACT_FRAME_AND_SPEEDLINES = true` | `before/16_impact_frame_mode1_neg.png`, `before/17_impact_frame_mode0_ink.png` |
| 2 | 슬래시 검기 아크 (`spawn_slash_arc`, `spawn_slash_arc_exact`) | `vfx_helper.gd`, `vfx_slash.gdshader` | **A-** | **A** | 굵은 초승달 먹선 아크 + 갈필 꼬리 분리. 끝단 Kenney 별 글린트를 `ENABLE_CLUTTER_SUBLAYERS=false`로 제거하고 먹선·3단 셀 강화 | `ENABLE_ANIME_SLASH_ARCS = true` | `before/08_slash_arc_exact.png` → `after/08_slash_arc_exact.png` |
| 3 | PVE 보스 텔레그래프 4종 (`circle`, `ring`, `cone`, `line`) & `spawn_ground_telegraph` | `vfx_helper.gd`, `vfx_pve_telegraph.gdshader` | **A** | **A** | 진한 검은 외곽 잉크 링 + 선명한 영역 충전선. 보스전 회피 시인성 필수 | `ENABLE_PVE_TELEGRAPHS = true` | `before/29_pve_telegraphs_and_enrage.png` → `after/29_pve_telegraphs_and_enrage.png` |
| 4 | 바닥 데칼 — ROOM 좌표 그리드 (`spawn_floor_decal(..., "room")`) | `vfx_helper.gd`, `vfx_ground_decal.gdshader` | **A** | **A** | 로우 ROOM 특유의 선명한 시안 좌표 그리드·각도 눈금 | `ENABLE_ANIME_GROUND_DECALS = true` | `before/28_floor_decals_5way.png` → `after/28_floor_decals_5way.png` |
| 5 | 시그니처 3D 투사체 A군 15종 (`shanks_haki_slash`, `zoro_triple_slash`, `cyber_plasma_slash`, `gravity_singularity`, `naruto_rasenshuriken`, `naruto_bijuu`, `law_room_slash`, `itachi_yasaka`, `itachi_amaterasu`, `pain_gravity`, `yasuo_tornado`, `zed_shuriken`, `kaido_gust`, `bat_thrown`, `bomb_thrown`) | `projectile.gd`, `vfx_projectile_core.gdshader` | **A** | **A** | 3D 조형 실루엣·적은 색 수·강한 잉크 대비. 셰이더 프레넬 잉크 외곽 추가 & 비행 스파크 난사 OFF | `ENABLE_ANIME_PROJECTILES = true` | `before/30~32_projectiles_batch*.png` → `after/30~32_projectiles_batch*.png` |
| 6 | 데미지·상태 텍스트 팝업 (`spawn_damage_popup`, `spawn_floating_text`) | `vfx_helper.gd` | **A** | **A** | 두꺼운 검은 외곽선의 선명한 전투 피드백 폰트 | `ENABLE_COMBAT_TEXT_POPUPS = true` | `before/33_text_popups.png` → `after/33_text_popups.png` |

---

### 3-2. B등급 → 18:00 전 애니 작화 톤 보강 완료 (`B → A / B+`, ON 유지)

| # | 이펙트 / API | 파일 | 초기 등급 | 최종 등급 | Before 문제점 | 보강 내용 (18:00 전 적용) | 플래그 | 증거 캡처 (`before/` → `after/`) |
|---|---|---|---|---|---|---|---|---|
| 7 | 3D 실시간 검기 리본 (`BladeTrail3D`) | `vfx_blade_trail.gd`, `vfx_slash.gdshader` | **B** | **A** | 가장자리가 반투명하고 먹선 외곽이 약해 뿌옇게 보임 | `vfx_slash.gdshader`에 3단 하드 셀 밴딩 + 진한 외곽/내곽 먹선(`0.94`) + 하드 알파 컷아웃 적용 | `ENABLE_ANIME_SLASH_ARCS = true` | `before/07_blade_trail_3d.png` → `after/07_blade_trail_3d.png` |
| 8 | 기본 타격 스파크 (`spawn_hit_sparks`, `spawn_directional_impact`) | `vfx_helper.gd`, `vfx_starburst.gdshader` | **B** | **A** | Kenney `star_08`/`spark_02` 부드러운 원형 빛번짐 + 이중 반짝이 | 절차적 만화 타격 별(굵은 비대칭 십자 + 8방향 톱니 스파이크 + **진한 검은 잉크 외곽선** + 3색 하드 셀 컷) 전환, `star2` OFF | `ENABLE_ANIME_HIT_STARBURST = true` | `before/01_hit_sparks.png` → `after/01_hit_sparks.png` |
| 9 | 6속성 피격 버스트 (`spawn_elemental_hit_burst`) | `vfx_helper.gd`, `vfx_starburst.gdshader` | **B-** | **A** | 공중 수직 훌라후프 토러스(`ring`) + 흐릿한 Kenney 2D 스프라이트(`star_b`) + 무외곽선 흰 덩어리(`shards`) | `ENABLE_CLUTTER_SUBLAYERS=false`로 토러스·중복 스프라이트·무외곽선 파편 제거, 6속성별 먹선 하드 셀 타격 별 + 셀 연기만 출력 | `ENABLE_ANIME_HIT_STARBURST = true` | `before/05_elem_hit_6way.png` → `after/05_elem_hit_6way.png` |
| 10 | 6속성 근접 공격 (`spawn_elemental_attack_vfx`) | `vfx_helper.gd`, `vfx_slash.gdshader` | **B-** | **A** | 검기 자체는 좋으나 바닥 바퀴살(`circle_plane`), 토러스(`ring`), 뿌연 원뿔(`core_cone`), 종이 오리기 카드(`elem_card`), 무외곽선 파편(`debris`)이 겹쳐 혼잡 | `ENABLE_CLUTTER_SUBLAYERS=false`로 잡레이어 5종 전부 OFF, 2중 먹선 초승달 검기(`arc_a`, `arc_b`) + 콤팩트 셀 연기만 정제 | `ENABLE_ANIME_SLASH_ARCS = true` | `before/09~10_elem_atk_*.png` → `after/09~10_elem_atk_*.png` |
| 11 | 근접 스미어 (`spawn_melee_smear`) | `vfx_helper.gd` | **B** | **A** | 드래곤클로/어퍼 슬래시 아크는 우수하나 내부에서 C급 `spawn_punch_thrust`·`spawn_shockwave_ring` 동시 호출 | C급 플래그 연동으로 확성기 원뿔·바퀴살 링 자동 제거, 순수 먹선 3중 스미어 아크만 남음 | `ENABLE_ANIME_SLASH_ARCS = true` | `before/11_punch_thrust_and_smear.png` → `after/11_punch_thrust_and_smear.png` |
| 12 | 카운터 브레이크 버스트 (`spawn_counter_break_burst`) | `vfx_helper.gd` | **B-** | **A** | 거대한 노란 과발광 구름(`spawn_burst`) + 이중 바퀴살 링 | 과발광 덩어리 제거 후 금색·먹선 X자 패기 슬래시 아크 2중 교차 + 먹선 임팩트 별 + 텍스트로 교체 | `ENABLE_ANIME_SLASH_ARCS = true` | `before/06_guard_and_break.png` → `after/06_guard_and_break.png` |
| 13 | 흙먼지 / 발먼지 (`spawn_dust`, `spawn_foot_dust`) | `vfx_helper.gd`, `vfx_cel_smoke.gdshader` | **B** | **A** | 반투명하고 외곽선이 연해 흐릿함 | 2단 하드 셀 명암 + 굵은 잉크 외곽 림(`0.82`) + 불투명도(`0.88`) 강화로 지브리/드래곤볼식 셀 구름 완성 | `ENABLE_ANIME_CEL_DUST = true` | `before/13_dust_and_foot_dust.png` → `after/13_dust_and_foot_dust.png` |
| 14 | 지면 강타 (`spawn_ground_slam_impact`) | `vfx_helper.gd`, `vfx_ground_decal.gdshader` | **B** | **A** | 수직 검기와 크레이터는 훌륭하나 튀어오르는 7개 `BoxMesh` 사각 벽돌 + 이중 토러스 링 + `spawn_burst`가 어색 | 사각 벽돌·버스트·토러스 OFF, 수직 화염 먹선 검기 + 용암 균열 크레이터 + 셀 흙먼지 5구로 정제 | `ENABLE_ANIME_GROUND_DECALS = true` | `before/15_ground_slam_and_bounce.png` → `after/15_ground_slam_and_bounce.png` |
| 15 | 패왕색 패기 번개 & 낙뢰 (`spawn_haki_lightning`, `spawn_lightning_bolt`) | `vfx_helper.gd`, `vfx_haki_lightning.gdshader` | **B+** | **A** | 번개 줄기는 우수하나 하단 핑크 바퀴살 링 + 흐릿한 `spark_card`·`core_star` 글로우가 촌스러움 | 잡레이어(`spark_card`, `core_star`, 링) OFF, `vfx_haki_lightning.gdshader` 하드 컷 + 외곽 잉크 헤어라인 강화, 낙뢰 착탄점에 먹선 타격 별 배치 | `ENABLE_ANIME_HAKI_AND_LIGHTNING = true` | `before/24_haki_and_lightning_bolt.png` → `after/24_haki_and_lightning_bolt.png` |
| 16 | 아마테라스 흑염 (`spawn_black_flames`, `spawn_amaterasu_flames`) | `vfx_helper.gd`, `vfx_ground_decal.gdshader`, `vfx_starburst.gdshader` | **B+** | **A** | 칠흑 불꽃은 우수하나 바닥 테두리가 뿌연 분홍 블러 + 보라 GPU 큐브 산란 | GPU 큐브 OFF, 바닥 데칼 `mode 3`을 뿌연 글로우 없는 2단 하드 셀(칠흑 + 진홍 톱니 테두리)로 선명화 | `ENABLE_ANIME_BLACK_FLAMES = true` | `before/25_room_dome_and_black_flames.png` → `after/25_room_dome_and_black_flames.png` |
| 17 | 빙결 가시·감옥·빙하 (`spawn_ice_spikes`, `spawn_ice_prison`, `spawn_glacier_spikes`) | `vfx_helper.gd`, `vfx_element.gdshader` | **B** | **A** | 3D 결정 형태는 우수하나 미세 텍스처 노이즈·Kenney 별 글린트·GPU 큐브·링이 산만함 | 글린트·카드·안개·큐브·링 OFF, `vfx_element.gdshader` `pattern_mode=4`를 큰 평면 셀 셰이딩 + 진한 남색 잉크 윤곽선으로 정제 | `ENABLE_ANIME_ICE_CRYSTALS = true` | `before/22_ice_prison_and_ice_spikes.png` → `after/22_ice_prison_and_ice_spikes.png` |
| 18 | 질풍 / 용권 토네이도 (`spawn_tornado_vortex`, `spawn_dragon_twister`) | `vfx_helper.gd`, `vfx_slash.gdshader` | **B** | **A** | 나선 검기는 역동적이나 바닥 납작 민트 떡 구름 3개·흐릿한 원뿔·GPU 큐브가 조악 | 납작 구름·흐릿한 funnel·바닥 스월·GPU 큐브 OFF, 순수 먹선 나선 바람 검기 리본만 고속 회전 | `ENABLE_ANIME_WIND_BLADES = true` | `before/26_tornado_and_dragon_twister.png` → `after/26_tornado_and_dragon_twister.png` |
| 19 | 로우 ROOM 돔 (`spawn_room_dome`) | `vfx_helper.gd`, `vfx_element.gdshader` | **B** | **A** | 구체 내부 텍스처 노이즈가 탁하고 중앙 평면 마법진 원반이 어색 | 내부 노이즈 제거(맑은 프레넬 외곽 림 전용) + 중앙 평면 원반/링 OFF → 순수 투명 시안 돔 + 선명한 바닥 ROOM 그리드 | `ENABLE_ANIME_ROOM_DOME = true` | `before/25_room_dome_and_black_flames.png` → `after/25_room_dome_and_black_flames.png` |
| 20 | 바닥 데칼 (`magma`, `ice`, `amaterasu`, `light`) | `vfx_ground_decal.gdshader` | **B** | **A** | `magma` 중앙이 밝은 노란 웅덩이로 번지고 `amaterasu` 외곽이 뿌옇음 | `magma` 중앙 깨진 현무암 암반 섬 + 먹선 균열 립 추가, `ice` 진남색 대비 강화, `amaterasu` 하드 컷 적용 | `ENABLE_ANIME_GROUND_DECALS = true` | `before/28_floor_decals_5way.png` → `after/28_floor_decals_5way.png` |
| 21 | 시그니처 3D 투사체 B군 11종 (`ace_fire_fist`, `akainu_magma_fist`, `luffy_rubber_fist`, `sasuke_chidori`, `naruto_rasengan`, `aokiji_ice_partisan`, `kizaru_yasakani`, `itachi_crow_fire`, `leesin_sonic`, `lux_starlight`, `kaido_boro_breath`) | `projectile.gd`, `vfx_projectile_core.gdshader` | **B** | **B+/A-** | 일부 투사체가 과발광·유리구슬처럼 보이고 외곽선 대비가 약함 | `vfx_projectile_core.gdshader` 전 모드에 셀 밴드 양자화 + `ink_color` 프레넬 외곽선 추가, `ALBEDO <= 1.26` 캡, 비행 중 스파크 난사 OFF | `ENABLE_ANIME_PROJECTILES = true` | `before/30~32_projectiles_batch*.png` → `after/30~32_projectiles_batch*.png` |

---

### 3-3. C등급 (어색함·뿌연 글로우·원시도형 — 기능 플래그 OFF 완료)

> 모든 C등급은 `scripts/vfx_quality_flags.gd` 상수 **`false`** 로 화면에서만 제거되며, 함수 시그니처·풀·충돌 로직은 100% 보존되어 4대 QA 테스트 전원 PASS를 유지한다.

| # | 이펙트 / API | 파일 | 등급 | C등급 판정 사유 (실사 확인) | 비활성화 플래그 (`false`) | 증거 캡처 (`before/` → `after/`) |
|---|---|---|---|---|---|---|
| 22 | GPU 박스 파티클 (`spawn_gpu_particles`) | `vfx_helper.gd` | **C** | 작은 주황/보라 정육면체 큐브(`BoxMesh`)가 둥둥 떠다님 — 전형적 일반 파티클 반짝이 | `ENABLE_GPU_CUBE_PARTICLES` | `before/04_gpu_and_web_sparks.png` (좌) → `after/04` (OFF) |
| 23 | 웹 스파크 막대 (`spawn_web_sparks`) | `vfx_helper.gd` | **C** | 외곽선 없는 반투명 원기둥 막대 6개 방사 | `ENABLE_WEB_SPARK_STICKS` | `before/04_gpu_and_web_sparks.png` (우) → `after/04` (OFF) |
| 24 | 일반 버스트 구체 (`spawn_burst`) | `vfx_helper.gd` | **C** | 중앙 반투명 공(`SphereMesh`) + 토성 고리(`circle_03`) + 뿌연 Kenney 스프라이트 | `ENABLE_GENERIC_BURST_ORB` | `before/02_spawn_burst.png` → `after/02_spawn_burst.png` (OFF) |
| 25 | 충격파 바퀴 링 (`spawn_shockwave_ring`, `_exact`, `spawn_bounce_ring`) | `vfx_helper.gd` | **C** | 자전거 바퀴살 텍스처(`TEX_SHOCK_STAR`) + 외곽선 없는 반투명 토러스 훌라후프 | `ENABLE_SHOCKWAVE_WHEEL_RING` | `before/03_shockwave_ring.png`, `15` (우) → `after/03`, `15` (OFF) |
| 26 | 캡슐 잔상 (`spawn_afterimage`) | `vfx_helper.gd` | **C** | 사람 형체 없는 반투명 파란 알약 캡슐(`CapsuleMesh`) 1개 | `ENABLE_CAPSULE_AFTERIMAGE` | `before/12_afterimage_and_dash_ghost.png` (좌) → `after/12` (OFF) |
| 27 | 원시도형 대시 잔상 (`spawn_dash_ghost`) | `vfx_helper.gd` | **C** | 물결 노이즈 캡슐 + 둥근 공 머리 + 등 뒤 납작 `BoxMesh` 판자 | `ENABLE_PRIMITIVE_DASH_GHOST` | `before/12_afterimage_and_dash_ghost.png` (우) → `after/12` (OFF) |
| 28 | 펀치 스러스트 원뿔 (`spawn_punch_thrust`, `_exact`) | `vfx_helper.gd` | **C** | 반투명 주황 아이스크림 콘/확성기 원뿔 + 수직 훌라후프 2개 | `ENABLE_PUNCH_THRUST_CONE` | `before/11_punch_thrust_and_smear.png` (좌) → `after/11` (OFF) |
| 29 | 상승 런치 광선 (`spawn_rising_launch_vortex`) | `vfx_helper.gd` | **C** | 하늘로 솟는 반투명 청록 UFO 빔 원뿔 + 평면 토러스 3개 | `ENABLE_RISING_LAUNCH_BEAM` | `before/14_rising_launch_vortex.png` → `after/14` (OFF) |
| 30 | 원시도형 고무팔 (`spawn_rubber_arm`) | `vfx_helper.gd` | **C** | 살색 원기둥 막대 끝에 빨간 공(`SphereMesh`) — 조악한 원시도형 | `ENABLE_PRIMITIVE_RUBBER_ARM` | `before/18_rubber_arm_and_gatling.png` (좌) → `after/18` (OFF) |
| 31 | 개틀링 비눗방울 주먹 (`spawn_gatling_fists`) | `vfx_helper.gd` | **C** | 반투명 빨강/살색 비눗방울 구슬(`SphereMesh`) 다수 산란 | `ENABLE_GATLING_BUBBLE_FISTS` | `before/18_rubber_arm_and_gatling.png` (우) → `after/18` (OFF) |
| 32 | 눈사람 그림자 분신 (`spawn_shadow_clone_rush`, `spawn_shadow_clone_strike`) | `vfx_helper.gd` | **C** | 형광 하늘색 볼링핀/눈사람(캡슐+구체)이 미끄러짐 | `ENABLE_SNOWMAN_SHADOW_CLONE` | `before/19_shadow_clone_and_crows.png` (좌) → `after/19` (OFF) |
| 33 | 박스 까마귀 떼 (`spawn_crow_swarm`) | `vfx_helper.gd` | **C** | 빨간 납작 `BoxMesh` 2개를 V자로 붙인 부메랑 조각들 | `ENABLE_BOX_CROW_SWARM` | `before/19_shadow_clone_and_crows.png` (우) → `after/19` (OFF) |
| 34 | 뿌연 화염 기둥 (`spawn_flame_pillar`) | `vfx_helper.gd` | **C** | 반투명 복숭아색 유리 갓 원뿔 + 뿌연 2D 십자 화염 스프라이트 | `ENABLE_BLURRY_FLAME_PILLAR` | `before/20_flame_pillar_and_magma_fist.png` (좌) → `after/20` (OFF) |
| 35 | 네모 마그마 주먹 (`spawn_magma_fist`) | `vfx_helper.gd` | **C** | 뾰족한 주황 삼각 뿔 끝에 네모 상자(`BoxMesh`) 손바닥 | `ENABLE_BLOCKY_MAGMA_FIST` | `before/20_flame_pillar_and_magma_fist.png` (우) → `after/20` (OFF) |
| 36 | 원시 마그마 메테오 (`spawn_magma_meteor`) | `vfx_helper.gd` | **C** | 거꾸로 뒤집힌 얼음결정 + 뿌연 십자 스프라이트 + `spawn_burst` 의존 | `ENABLE_PRIMITIVE_MAGMA_METEOR` | `before/21_magma_meteor_and_energy_dome.png` (좌) → `after/21` (OFF) |
| 37 | 노이즈 에너지 돔 (`spawn_energy_dome`) | `vfx_helper.gd` | **C** | 물결 노이즈 반투명 유리구슬 + 내부 자전거 바퀴살 2장 | `ENABLE_NOISY_ENERGY_DOME` | `before/21_magma_meteor_and_energy_dome.png` (우) → `after/21` (OFF) |
| 38 | 유리 원통 빔 3종 (`spawn_energy_beam`, `spawn_light_beam`, `spawn_final_spark_beam`) | `vfx_helper.gd` | **C** | 양끝이 뚝 잘린 반투명 빨간 소시지/형광등 유리 파이프 + 큐브 반짝이 | `ENABLE_CYLINDER_BEAMS` | `before/23_beams_light_energy_final.png` → `after/23` (OFF) |
| 39 | 뿌연 대형 에너지 구체 (`spawn_double_shell_orb`, `spawn_rasengan_vortex`) | `vfx_helper.gd` | **C** | 캐릭터를 삼키는 뿌연 글로우 회전 스프라이트 + 유리구슬 껍질 + 사각 큐브 | `ENABLE_BLURRY_ENERGY_ORBS` | `before/27_rasengan_and_double_orb.png` → `after/27` (OFF) |
| 40 | 보스 광폭화 유리 원통·헬릭스·링 (`spawn_boss_enrage_windup` 상부 서브레이어) | `vfx_helper.gd` | **C** | 바닥 광폭화 텔레그래프(`shape_mode=4`)는 **A등급**이나, 위로 솟은 거대한 반투명 빨간 원통 벽이 보스 모션을 완전히 가림 (챌린지 보스 기준 동일 적용!) | `ENABLE_BOSS_ENRAGE_GLASS_CYLINDER` | `before/29_pve_telegraphs_and_enrage.png` → `after/29` (바닥 링만 깔끔히 유지!) |
| 41 | A/B 이펙트 내부 잡레이어 (`elem_card`, `circle_plane`, `core_cone`, 수직 `ring`, `glint`, `spark_card`, `BoxMesh` 벽돌, 바닥 납작 구름 등) | `vfx_helper.gd` | **C** | A/B 본체의 애니 작화 실루엣을 망치는 바퀴살·훌라후프·종이 오리기 스프라이트·사각 벽돌 | `ENABLE_CLUTTER_SUBLAYERS` | `before/05,08,09,10,15,22,24,25,26` → `after/` (전부 깔끔하게 제거) |
| 42 | 투사체 비행 중 스파크 난사 (`CombatProjectile._emit_flight_trail`) | `projectile.gd` | **C** | 0.085초마다 뿌연 `spawn_hit_sparks` 반짝이 연타 | `ENABLE_PROJECTILE_SPARKLE_TRAIL` | `loop_03_cel_projectiles_flight.mp4` |

---

### 3-4. 타 부서 소유 이펙트 (수정 금지 범위 → `docs/vfx/HANDOFF.md` 인계)

| # | 이펙트 / 위치 | 소유 부서 | 등급 | 판정 사유 | 제안 조치 | 증거 캡처 |
|---|---|---|---|---|---|---|
| 43 | 가드 쉴드 구체 (`FighterBase.guard_shield`, `scripts/fighter_base.gd:688-707`) | `#7 Opus` | **C** | 거대한 반투명 하늘색 비눗방울 구체(`SphereMesh`, `StandardMaterial3D`)가 캐릭터 전체를 감싸 시인성을 망침 | 기능 플래그 OFF 또는 가드 피격 순간 1~2프레임만 뜨는 먹선 팔각 실드 임팩트로 교체 | `before/06_guard_and_break.png` (좌) |
| 44 | 무기/각성 부착 상시 구슬·토러스 오라 (`scripts/fighter_base.gd:1322,1616,1679`, `scripts/rig/acc_*.gd`) | `#7 Opus` | **B-/C** | 상시 회전하는 단순 발광 토러스/구슬이 있는 파츠는 동일 애니 기준 점검 필요 | `#7` 모션/리그 패스 시 먹선·셀 외곽 없는 단순 발광 구체/토러스 오라 비활성화 검토 | `docs/vfx/HANDOFF.md` |

---

## 4. 증거 파일 목록 (`C:\dev\emped_videos\vfx_grade\`)

- **Before/After 한눈에 비교 보드 (PNG):**
  - `C:\dev\emped_videos\vfx_grade\vfx_before_after_board.png` (8대 핵심 항목 좌/우 실사 비교)
- **전수 33장 Before / After Forward+ GPU 캡처:**
  - Before: `C:\dev\emped_videos\vfx_grade\before\01_*.png` ~ `33_text_popups.png`
  - After: `C:\dev\emped_videos\vfx_grade\after\01_*.png` ~ `33_text_popups.png`
- **대표 장면 60fps Forward+ 짧은 루프 MP4 (개당 ≤ 3MB, `720p`, `yuv420p`):**
  1. `C:\dev\emped_videos\vfx_grade\loop_01_anime_slashes_and_hits.mp4` (~1.09 MB) — `BladeTrail3D`, 6속성 먹선 검기, 잉크 타격 별, 1~2프레임 흑백 임팩트 프레임 & 집중선, 지면 강타 크레이터
  2. `C:\dev\emped_videos\vfx_grade\loop_02_signature_elements_and_boss.mp4` (~1.35 MB) — 패왕색 번개, 낙뢰, 아마테라스 흑염, 셀 얼음 가시, 질풍 토네이도, 로우 ROOM 돔, 보스 광폭화 바닥 예고(유리 원통 OFF), 카운터 브레이크
  3. `C:\dev\emped_videos\vfx_grade\loop_03_cel_projectiles_flight.mp4` (~1.07 MB) — 샹크스/조로/나루토/이타치/페인/야스오/제드/에이스/카이도우 셀 투사체 비행(반짝이 스파크 트레일 OFF) 및 타격

---

## 5. 신규 이펙트 관문 체크리스트 (향후 모든 VFX / 챌린지 보스 이펙트 공통)

1. **레퍼런스 대조:** 원작 애니메이션 장면의 연출 특징(형태·색 수·외곽선 두께·프레임 홀드)과 나란히 비교한 Forward+ 캡처 및 짧은 MP4를 남긴다.
2. **C등급 패턴 원천 차단:** `SphereMesh`/`CapsuleMesh`/`BoxMesh` 단독 발광, `StandardMaterial3D` `BLEND_MODE_ADD` 뿌연 글로우, 외곽선 없는 토러스·바퀴살 링, 사각 `GPUParticles3D` 큐브 반짝이는 즉시 불합격(`C`).
3. **기능 플래그 우선 등록:** 신규 이펙트는 `scripts/vfx_quality_flags.gd`에 전용 플래그를 등록하고, Opus 감사관 "애니 같다" 판정 통과 전까지 기본값 `false`로 격리한다.
4. **듀얼 렌더러 & QA 호환:** `gl_compatibility`(WebGL2) 셰이더 컴파일 `EXIT=0` + `verify_projectiles` + `verify_rig_and_basics` + `verify_performance` 전원 PASS 필수.
