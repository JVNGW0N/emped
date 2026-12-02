# EMPED Wave 2 — 전투 밸런스 · 안정성(키난타 수정) · 락온 · 각성 명세서

작성: Wave 2 통합 리드 (10.전투밸런스팀 + 11.버그수정·안정성팀)  
적용 범위: `scripts/fighter_base.gd`, `scripts/player.gd`, `scripts/projectile.gd`, `scripts/rig/accessory_basic_moves.gd`, `scripts/vfx_blade_trail.gd`, `scripts/character_style_data.gd`

---

## 1. [P0] 키난타 시 멈춤(프리즈) 근본 원인 및 수정 내역

### 규명된 근본 원인
1. **빈 `_active_move` 딕셔너리 상태에서 `State.ATTACK` 진입 및 매 프레임 예외 루프**
   - `EnemyAIFighter`(`StyleId.AI_ENEMY`)의 `"c_chase": {}` 또는 고속 연타/재진입 입력(`C`/`X`/`X+C` 동시코드 캔슬) 중 `_active_move`가 비워진 상태로 `State.ATTACK`이 유지되면, `_process_attack()`과 `_get_attack_timings()`가 매 물리 프레임 키 누락/0프레임 타이밍 상태로 갇혀 캐릭터가 굳는 현상 유발(배경은 정상 동작, 전투 루프만 정지).
   - **수정**: `fighter_base.gd`의 `_process_attack()` 초입에 `_active_move.is_empty()` 및 `(windup + active + recovery) <= 0.01` 가드를 추가해 즉시 `_force_recover_to_idle()`로 복구하며, `_process_chase_dash()`에서도 `c_chase.is_empty()`와 `x_chases` 인덱스 범위 검사 후 전이하도록 수정.
2. **히트스톱 / 타임스케일 고정 위험**
   - 연타 중 다단 히트스톱 중첩 시 정지 프레임 누적 위험.
   - **수정**: `HITSTOP_MAX_CAP = 0.24`초 상한 도입 (`apply_hitstop()` 및 `_physics_process()`에서 클램프), `_physics_process()` 초입에 `Engine.time_scale < 0.05` 또는 비유한 값(`not is_finite`) 감지 시 즉시 `1.0` 복구.
3. **고속 연타 입력 버퍼·코어 배열/벡터 손상 및 워치독(Watchdog) 부재**
   - **상태머신 워치독 (`fighter_base.gd` `_process_state()` 직전 실행 · 히트스톱 포함 실경과 시간 추적)**:
     - `State.ATTACK`: `_active_move.is_empty()` 또는 `_state_stuck_timer > 2.4s` → `_force_recover_to_idle("watchdog_attack")`
     - `State.CHARGING`: `> 3.0s` → `_force_recover_to_idle("watchdog_charge")`
     - `State.CHASE_DASH`: `> 1.4s` → `_force_recover_to_idle("watchdog_chase")`
     - `State.GRAB_HOLD`: `> 2.2s` → `_force_recover_to_idle("watchdog_grab")`
     - `State.STUNNED`: `_hitstun_timer <= 0.0` 상태가 `_state_stuck_timer > 0.35s` 지속(낙하 넉다운 대기 제외) 또는 총 `> 2.2s` → `_begin_wakeup()`(강제 다운 대기 중) 또는 `_force_recover_to_idle("watchdog_stun")`; 추가로 IPS 강제 다운 발동(`_victim_ips_kd_forced == true`) 상태에서 떨어지는 동안은 추가 공중 히트 면역으로 무한 체공/재경직 차단
     - 일시 전이 상태(`THROW_WINDUP`, `THROW_RECOVERY`, `WAKEUP_ROLL`, `BRAKE`): `> 1.5s` → `_force_recover_to_idle("watchdog_transient")`
     - `State.DOWNED`: `> 3.0s` → `_begin_wakeup()`
   - **NaN / Inf 방어**: `global_position`, `velocity`, `knockback_vel`, `facing_dir` 매 프레임 유한성 정규화.
   - **`player.gd` 입력 큐·코드 디바운스 보호**: `_clear_combat_timers()`에서 `_xc_pending_*` 및 `_net_queued_acts` 전부 초기화, `_net_queued_acts` 상한 `< 16`, 연타 중 `_xc_pending_key` 재진입 플러시, `_trigger_xc_chord()` 캔슬 시 `_active_move`/`_special_mode`/`_combo_*` 잔존 제거, `_get_desired_move_vector()` 축 유한성 검사.
   - **`projectile.gd` 스냅샷·이중히트 차단**: `_done` 플래그, `tree.get_nodes_in_group("fighters").duplicate()` 스냅샷 순회, `get_world_3d()` / `get_tree()` / `is_finite()` 널·수치 가드.
   - **`vfx_blade_trail.gd` 링버퍼 보호**: `posmod()` / `clampi()` 인덱스 클램프 (`_head`, `_count`, `_ring_idx()`), Catmull-Rom 정점 유한성 검사, `_imm`/`_mat` 널 가드 및 `emitted_verts < 4` 안전 클리어.
4. **추가 수정 — IPS 강제 넉다운 중 공중 조기 기상 버그 (`fighter_base.gd`)**
   - `verify_combat.gd` Test 57 검증 중, `ips_forced_kd` 발동 시 `ips_stun_scale = 0.45`로 경직이 `~0.225s`로 줄어 공중 넉백 체공(`vy >= 5.2`, `~0.47s`) 도중 착지 전에 `State.IDLE`로 풀려 `DOWNED`와 기상 무적을 건너뛰는 현상 발견.
   - **수정**: `ips_forced_kd` 시 `raw_stun = clampf(raw_stun, 0.78, 1.05)` 보장 및 `State.STUNNED` 복귀 조건에 `(is_on_floor() or not _pending_knockdown)` 추가.

---

## 2. 전투 밸런스 수치표 (HP 100 유지 + 공방 호흡 정규화)

### 기본 HP 및 대역 목표
| 항목 | 목표/적용 수치 | 적용 위치 |
| :--- | :--- | :--- |
| **최대 HP** | `BRAWLER` / `AI_ENEMY`: `100.0`, `WIND_SAMURAI`: `92.0`, `SPY` / `ESPER`: `85.0` | `character_style_data.gd`, `fighter_base.gd` |
| **약공격 (`C1~C4`, `d_c`, `air_c`)** | 타당 **`1.5 ~ 3.0`** (다단히트 틱 `1.5 ~ 2.2`, `C5` 피니시 **`2.5 ~ 3.5`**) | `character_style_data.gd`, `accessory_basic_moves.gd` (`customize_move`) |
| **강타·추격·특수기 (`X`, `d_x`, `air_x`, `cx_branch`, `charge_break`, `guard_counter`, `bat_swing`, `grab_throw`, `Z+C`, `Z+X`, `D+XC`, `V+XC`, 투사체)** | **`4.0 ~ 6.5`** (다단히트 X3 총합 기본 `5.6` / 각성 `6.4`, 투사체 기본 `5.0`, 배트 투척 `5.8`, 폭탄 투척 `6.4`) | `accessory_basic_moves.gd`, `fighter_base.gd`, `projectile.gd` |
| **필살기 · 각성 궁극기 (`Z+XC`, 각성 초필살)** | **`10.5 ~ 14.0`** (중심 약 `12.0`) | `fighter_base.gd` |

---

## 3. 템포 조절 (이동 · 대시 · 선후딜 · 투사체)

| 파라미터 | 기존 | Wave 2 적용 | 비고 |
| :--- | :---: | :---: | :--- |
| `BASE_SPEED` | `7.2` | **`5.5`** | 기본 이동속도 약 `-23.6%` 완화 |
| `DASH_SPEED_MULT` | `1.62` | **`1.46`** | 기본 1.0× 기준 대시 약 `8.03 m/s` |
| `ATTACK_TEMPO_SCALE` | `1.0` | **`1.14`** | 선딜(`windup`)·후딜(`recovery`) +14% 여유 |
| `PROJ_SPEED_SCALE` | `1.0` | **`0.80`** | 투사체 비행 속도 `-20%` (보고 가드 가능) |
| `step_in_impulse` | `1.0×` | **`0.72×`** | `accessory_basic_moves.gd` 과도한 돌진 완화 |
| 스타일 배율 (`SPY` / `WIND_SAMURAI`) | 과속 | `SPY`: `1.22 / 1.15`, `WIND`: `1.12 / 1.10` | 스타일 개성 유지 + 템포 정돈 |

---

## 4. 무한콤보 완전 차단 (Anti-Infinite IPS)

| 규칙 | 수치 · 구현 |
| :--- | :--- |
| **연타 데미지 보정 (`IPS_DAMAGE_PRORATION`)** | `[1.0, 0.88, 0.76, 0.65, 0.55, 0.45]` (6타 이상 하한 `0.45×`) |
| **경직 감쇄 (`ips_stun_scale`)** | `clampf(1.0 - float(_victim_combo_hits) * 0.12, 0.45, 1.0)` |
| **강제 다운 임계 (`IPS_MAX_HITS` / `IPS_MAX_STUN_ACCUM`)** | 연속 피격 **`>= 5`히트** 또는 누적 경직 **`> 2.1s`** 도달 시 다음 타격이 `ips_forced_kd = true` 발동 (`kb_horiz >= 14.0`, `kb_vert >= 5.2`, `DOWNED` 강제 추락) |
| **기상 무적 (`WAKEUP_INVINCIBLE_DURATION`)** | **`0.75s`** 이상 보장 (`_begin_wakeup()` 및 STUNNED 해제 시 부여) |
| **땅긁(OTG) 엄격 1회 제한** | `State.DOWNED` 중 1회 바운스 후 `_down_otg_used` & `_down_hit_recovery`로 기상 완료까지 추가 피격 면역; IPS 강제 다운 시 OTG 불가(`_down_otg_used = _victim_ips_kd_forced`) |
| **리셋 조건 (태그 캔슬 악용 차단)** | 피격자 `_victim_combo_hits` & `_victim_stun_accum`은 오직 지상 뉴트럴(`IDLE, MOVE, GUARD, DASH, BRAKE, AIMING` & `is_on_floor()` & `_hitstun_timer <= 0` & `not _pending_knockdown`) 또는 `_begin_wakeup()`에서만 초기화 (`try_tag_style()`로는 절대 초기화 불가) |

---

## 5. 오토에임 전면 제거 + `Z` 락온 3D 레티클

1. **오토에임 제거**:
   - 일반 약공/강타/대시/공중공격·배트 스윙의 `_soft_lock_on()` 회전 스냅 전면 제거.
   - `Z` 키 미입력 상태에서의 `_find_nearest_enemy()` 스냅 및 투사체 자동 유도 제거 (`CombatProjectile`는 오직 `Z` 조준 `locked_target`이 명시된 경우에만 유도).
2. **`Z` 홀드 전용 3D 락온 레티클 (`fighter_base.gd`, `OmniLight3D` 0개, 파이터당 1회 생성 재사용)**:
   - `AimCursorRoot` (`aim_ring`): 록온 대상 발밑 펄싱 시안-골드 2중 링 + 4코너 골드 브래킷 + 4방위 틱.
   - `AimLockMarker` (`aim_crosshair`): 록온 대상 머리 위(`+2.45m` + 상하 바운스) 회전하는 시안 다이아몬드 링 + 골드 포인팅 콘.
   - `AimLockLine` (`_aim_line`): 발사체-대상 간 얇은 시안 레이저 라인(`BoxMesh` 1개 스케일 재사용).
   - `Z` 해제(`set_aim_visual(false)`), 사망, 타이머 초기화 시 즉시 3종 모두 숨김 및 `_aim_locked_target = null` 초기화.

---

## 6. 각성 조건 개편 (피격 충전 + 라운드당 1회)

- **공격 적중 시 충전 제거**: `on_attack_landed()`에서 `awakening_gauge` 증가 로직 삭제.
- **피격 / 가드 시에만 충전 (`receive_hit`)**:
  - 비가드 피격: `damage * 1.55 * pve_awk_gain_mult`
  - 가드 방어: `damage * 0.65 * pve_awk_gain_mult`
  - 약 HP `65` 손실 시 `100%` 도달해 역전 각성 가능.
- **라운드당 1회 제한 (`awakening_used_this_round`)**:
  - 1회 발동 시 `awakening_used_this_round = true`로 잠금(카이도우 1차 → 2차 각성 연쇄 변신은 동일 1회 발동 내 허용).
  - `reset_for_match()` / `respawn_at_center()`(새 라운드/스톡 리스폰) 시에만 `false`로 초기화 (`training_infinite_mp` 본부 연습모드만 무제한 예외).

---

## 7. [Wave 5B · V2 실전 밸런스 대개혁] 8대 개혁 수치표 (`1.전투프레임 + 10.전투밸런스`)

적용 범위: `scripts/fighter_base.gd`, `scripts/character_style_data.gd`, `scripts/rig/accessory_basic_moves.gd`, `scripts/projectile.gd`, `scripts/enemy_ai.gd`, `scripts/ui.gd`, `tests/verify_combat.gd`, `tests/verify_balance_metrics.gd`

### 7-1. 미끄덩 관성 제거 · 3~4타 콤보 복원 · 초근접 미세 락온 보정
| 항목 | 기존 | V2 개혁 적용 | 기대 효과 / 검증 |
| :--- | :---: | :---: | :--- |
| **지상 정지/전환 (`GROUND_STOP_DECEL` / `GROUND_TURN_ACCEL`)** | `24~64` | **`180.0` / `540.0`** | 키 릴리즈 시 ≤3프레임 정지, 방향 전환 즉각 반응 (넉백/슬라이드는 기존 유지) |
| **대시 릴리즈/브레이크 (`DASH_RELEASE_GRACE` / `BRAKE_DURATION`)** | `0.11s` / `0.14s` | **`0.055s` / `0.055s`** | 얼음판 미끄러짐 제거 + 브레이크 중 역방향 입력 즉시 탈출 |
| **정석 3~4타 콤보 + IPS 시퀀스 분리** | 다단히트가 5타 IPS 조기 유발 | **스윙 1시퀀스(`_attack_cast_seq`)당 IPS 1카운트** | `C→C→C→X`, `D+C→C→X`, `F1→F2` 태그 연계 안정 연결; 6타 이상 IPS 강제 다운/무적 유지 |
| **초근접 미세 락온 보정 (`Micro Soft Lock-On`)** | 근거리/통과 후 헛질 빈발 | **`≤ 2.2m` & 전방 `±65°`** 자동 각도 보정 / 통과기 직후 **`0.45s` · `≤ 2.8m`** 보정 | 중·원거리 수동 조작 & `Z` 홀드 락온 원칙 사수 + 초근접/통과 후 허공 헛질 원천 차단 |

### 7-2. 낙법(Ukemi) · 공방 리워드(니가와 타파) · 빙결 CC 상한 & 면역
| 시스템 | V2 수치 규격 | 비고 |
| :--- | :--- | :--- |
| **낙법 (`try_jump` on `DOWNED`)** | **완전 무적 `0.65s` (`≥ 0.60s`)** · **`WAKEUP_ROLL` `~3.2m` 고속 구르기 (`11.5 × 0.28s`)** · **성공 보너스 `+5 MP`** | 입력 방향(중립 시 적 반대 + 낭떠러지 회피 클램프), 구르기 말미/종료 즉시 가드·반격 가능 |
| **공격자 MP·가드 압박 우대** | 적중 **`+3.5 MP`** / **가드 압박 `+2.2 MP`** (방어자 `+0.5 MP`) · **가드 게이지 삭감 `1.45×`** · **`GRAB_RADIUS` `2.15m`** | 니가와 가드 굳히기 대비 공격자 **4.4×** MP 이득 + 잡기 신뢰성 대폭 상향 |
| **능동형 듀얼 AI (`enemy_ai.gd`)** | 중립 교착 **`> 1.2s`**(`_ai_neutral_stall_timer`) 시 즉시 대시 기습 / 차지 가드브레이크 / 잡기 / 중거리 견제 개시 | `FIGHT` 모드에서 소극적 눈치싸움·공전 제거 |
| **빙결(아오키지) CC 상한 & 파쇄** | 최대 지속 **`1.15s`** · **강공격/스킬 또는 3타 피격 시 즉시 `ICE SHATTER` 강제 다운** · 해동 후 **`4.0s` 빙결 면역** · 연타 시 **`-0.16s`/회 해동 가속** | 1회 빙결 후 무한 연속 빙결 및 일방적 구타 구조 차단 |

### 7-3. `Z+X` 선딜 개선 & `Z+XC` 지상 궁극기 리턴 · 19종 원/중/근 역할군 분류표
- **`Z+X` (`try_aim_strong`)**: 전 19종 선딜 약 `-28%` 단축(`0.055 ~ 0.115s`), 나루토/롤 용병 판정·후속 연계 상향, 에이스(`aim_flame_storm`)·아오키지(`aim_ice_time`) 과도한 판정/화력 억제(`반경 2.9m`, `4.5~5.1 dmg`).
- **`Z+XC` 지상 궁극기 (`z_*`)**: 전 19종 **`16.0 ~ 19.6` 데미지 (`16~20` 대역)** + **`hyper_armor: true`(발동 중 약공격 경직/넉백 무시, `0.7×` 칩 데미지)** + **`breaks_guard: true`** + **`kb_horiz >= 18.0`** (리 신 `27.0` 링아웃 보존).
- **19종 용병 원/중/근 역할군 (`Close` 7 · `Mid` 7 · `Ranged` 5)**:
  - **근거리 (`close`, `근거리`, `HP 108`)**: 빠른 근접 선딜(`×0.88`), 강한 근접 타격(`closeDPS = 13.7`), 원거리 견제 약함
    → `루피(RUBBER_FIST)`, `사황 해머(GRAVITY_HAMMER)`, `카이도우(OP_KAIDO)`, `아카이누(ADMIRAL_MAGMA)`, `조로(WIND_KATANA)`, `리 신(LOL_LEESIN)`, `야스오(LOL_YASUO)`
  - **중거리 (`mid`, `중거리`, `HP 100`)**: 돌진·연계·견제 균형형
    → `사이버 블레이드(CYBER_BLADE)`, `사스케(LIGHTNING_CLAW)`, `나루토(RASENGAN_SCROLL)`, `샹크스(OP_SHANKS)`, `로우(OP_LAW)`, `키자루(ADMIRAL_LIGHT)`, `제드(LOL_ZED)`
  - **원거리 (`ranged`, `원거리`, `HP 90~94`)**: 장거리·광역 제압형, 근접 평타 느리고 약함(`rangedDPS = 8.2`), 광역·원거리 특수기 **MP 소모 `+35%` (`평균 67.6 vs 비원거리 50.1`)**
    → `에이스(FLAME_GAUNTLET, 94 HP)`, `아오키지(ADMIRAL_ICE, 92 HP)`, `이타치(NARUTO_ITACHI, 92 HP)`, `페인(NARUTO_PAIN, 94 HP)`, `럭스(LOL_LUX, 90 HP)`
- **3대 IP 밸런스 자동 수렴 (`tests/verify_balance_metrics.gd` 실측)**:
  - **원피스 `26.2`** · **나루토 `25.8`** · **롤(LoL) `26.5`** → **전체 평균 대비 최대 편차 `1.3%` (`±12%` 기준 충족)**.

### 7-4. 자동 검증 스위트 연계
- 신규 10번째 스위트 `tests/verify_balance_metrics.gd` (`--rendering-method gl_compatibility`)로 8대 개혁(무관성 · 3~4타 콤보+IPS · 미세 락온+통과 보정 · 낙법 무적/구르기/MP · 공격자 MP/가드 삭감/AI 교착 타파 · 빙결 1.15s/파쇄/4s 면역 · 19종 원중근/MP 가중/3대 IP ±12% 수렴 · Z+X/Z+XC+하이퍼아머)을 매 빌드 자동 검증합니다.
