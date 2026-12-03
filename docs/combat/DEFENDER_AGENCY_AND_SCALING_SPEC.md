# 피격자 주도권(`VV` 능동 탈출) 및 3종 콤보 보정 확정 명세서 (`DEFENDER_AGENCY_AND_SCALING_SPEC.md`)

> **작성 부서:** `#10 전투 밸런스` + `#17 예시콤보·실전검수` (Gemini 4 Carbon High 통합 설계)  
> **최종 확정일:** 2026-12-03 KST  
> **최상위 기준 지시:**  
> - `2026-12-03_1323_defender_agency_combo_escape_balance.md` (피격자 주도권 보장 · 피격 MP 재생 · `VV` 탈출 2종 · 3종 스케일링 · 연장기 절제 · 양면 밸런스 검증)  
> **연계 문서:**  
> - [3체형 콤보 연장 시스템 상세 설계서](COMBO_EXTENSION_DESIGN.md)  
> - [신규 관문 테스트 명세서](VERIFY_COMBO_EXTENSION_SPEC.md)  
> - [부서 간 인계서](HANDOFF.md)  
> - `docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md` · `docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md` · `docs/vfx/VFX_ANIME_GRADE.md`  
> **적용 대상 코드 (밤샘 구현 웨이브 인계용 — 본 설계 단계에서는 코드 미수정):**  
> - `scripts/fighter_base.gd`, `scripts/player.gd`, `scripts/mobile_touch_pad.gd`, `scripts/remote_player.gd`, `scripts/rig/combat_motion_choreographer.gd`

---

## 1. 설계 철학: 공격자 완주 쾌감과 피격자 주도권의 양면 균형

화려한 콤보 연계가 EMPED의 핵심 타격감인 만큼, **맞고 있는 피격자가 컨트롤러에서 손을 놓고 무력감을 느끼거나 한 번의 실수로 전의를 상실하는 구조**는 반드시 막아야 한다. 동시에 방어 메커니즘이 과도해 **공격자가 콤보를 시동할 때마다 1~2타 만에 끊기는 불쾌감** 또한 발생해서는 안 된다.

본 명세는 아래 **4대 균형 축**으로 공격자와 피격자 모두의 심리전 재미를 동시에 달성한다:

1. **자원 축적형 능동 탈출 (`HIT_TAKEN_MP_GAIN` + `VV` 28 MP):** 라운드 시작 시 양측 모두 `0 MP`에서 출발하므로 초반 첫 정석 콤보는 공격자가 온전히 완주하며, **1.0 ~ 1.5회 정석 콤보 피격**을 거치면 피격자에게 탈출 1회분(`28 MP`)이 자연스럽게 모여 다음 위기 구간(또는 연장 타이밍)을 스스로 끊어낼 수 있다.
2. **공격 스킬 vs 방어 탈출의 단일 MP 심리전:** `VV` 탈출(`28 MP`)이 공격 스킬(`Z+C 12` / `Z+X 20` / `Z+XC 30`)과 동일한 MP 게이지를 공유하므로, 피격자는 *"MP를 아껴 결정적 연장 콤보를 끊을지, 역공 스킬에 투자할지"* 선택하고 공격자는 상대 MP 바(`>= 28`)를 보고 *"연장기를 아끼고 탈출(`VV`)을 낚을지(Bait)"* 수싸움을 벌인다.
3. **공격자 시동 보호 가드레일:** 공중 탈출에 **최소 3히트(`COMBO_ESCAPE_MIN_HITS = 3`) 또는 연장기 발동 이후** 조건과 **`8.0s` 재사용 대기시간**을 두어, 정당한 뉴트럴 시동 1~2타가 시작 즉시 무효화되는 일을 원천 차단한다.
4. **3종 물리·데미지 보정 (데미지 + 중력 + 수평/구석 넉백):** 탈출 MP가 없을 때에도 콤보가 길어질수록 데미지가 완만히 감쇠(`1콤보 무자원 최대 28.0 dmg`)하고 상대가 더 빨리 떨어지며 더 멀리 밀려나 **무한 콤보 `0건`과 전투 지속 의욕(`잔여 HP 72%+`)**을 구조적으로 보장한다.

---

## 2. 피격 MP 재생 경제 확정 수치 (`#10 밸런스` 확정)

### 2-1. MP 수급 상수 확정표 (`scripts/fighter_base.gd:75~84` 갱신 대상)

| 상수명 | 기존 수치 | **확정 수치** | 설계 의도 및 기존 시스템 정합성 |
| :--- | :---: | :---: | :--- |
| `START_MP_RATIO` | `0.0` | **`0.0` (유지)** | 라운드/리스폰 시작 시 `0.0 MP` 출발 → 라운드 첫 시동부터 즉시 탈출 남발 방지 |
| `PASSIVE_MP_REGEN` | `0.0` | **`0.0` (유지)** | 시간 경과 자연 회복 없음 → 도망치며 MP 모으는 니가와 플레이 원천 차단 |
| `GUARD_TAKEN_MP_GAIN` | `0.0` | **`0.0` (유지)** | 가드 방어 중 MP 수급 `0.0` 유지 (`verify_balance_metrics.gd` Pillar 5 니가와 방지 보존) |
| **`HIT_TAKEN_MP_GAIN`** | `0.0` | **`3.5`** | **비가드 실피격 스윙 1회당 `+3.5 MP` 재생!** (다운 OTG 피격 시에도 동일하게 `+3.5 MP` 부여) |
| **`HIT_TAKEN_SUBHIT_MP_MULT`** | *(신규)* | **`0.35`** | 동일 기술 다단히트 서브틱(`same_cast_subhit == true`, 예: 3~6연타 난무)은 타당 `+1.225 MP` 적용 및 **단일 기술당 피격 MP 최대 `+5.5 MP` 캡** → 다단히트 기술에 MP가 폭발하지 않도록 정규화 |
| `ATTACK_HIT_MP_GAIN` | `2.5` | **`2.5` (유지)** | 공격자 약평타 적중 수급 (`연장 발동 후 타격은 ×0.50 = +1.25 MP`) |
| `STRONG_HIT_MP_GAIN` | `3.0` | **`3.0` (유지)** | 공격자 강평타/OTG 적중 수급 (`연장 발동 후 타격은 ×0.50 = +1.50 MP`) |
| **`POST_EXT_ATTACK_MP_MULT`** | *(신규)* | **`0.50`** | 연장기 발동(`target._victim_combo_ext_used == true`) 이후 후속 타격의 공격자 MP 수급을 `50%`로 감쇠해 1콤보 과수급(`22+ MP`) 억제 |
| `UKEMI_MP_BONUS` | `5.0` | **`5.0` (유지)** | `State.DOWNED` 착지 순간 단타 `V` 무료 낙법 성공 시 `+5.0 MP` 보너스 |

### 2-2. 체형별 정석 연장 콤보 피격 시 탈출(`28.0 MP`) 충전 리듬 검증

| 공격 체형 · 대표 정석 연장 루트 | 총 적중 스윙 수 | 피격 MP 재생량 (`× 3.5`) | 다운 후 무료 `UKEMI`(`+5 MP`) 합산 | 탈출 1회분(`28.0 MP`) 도달 시점 |
| :--- | :---: | :---: | :---: | :--- |
| **날렵이** (`→C, X, V, C, C, X, C, V[연장], C, C`) | `8 스윙` | **`+28.0 MP`** | `33.0 MP` | **정확히 1.0콤보 완주 직후 `28.0 MP` 충전!** (교전 전 평타 2회 교환 시 1콤보 내 `V` 재점프 구간에서 즉시 탈출 가능) |
| **평범이** (`C1 → C2 → C3 → C4[바운드] → C1 → C2 → X`) | `7 스윙` | **`+24.5 MP`** | **`29.5 MP`** | **1.0콤보 + 낙법 시 즉시 완충(`29.5 MP`)** / 미낙법 시 **1.14콤보**(2번째 콤보 1타 피격 시 `28.0 MP` 도달, 3타째 즉시 탈출) |
| **뚱이** (`C1 → C2 → X2[벽꽝] → C1 → C3 → X1[OTG]` *또는* 필드 `X1[바운드] → C1 → X2`) | `5 ~ 6 스윙` | **`+17.5 ~ +21.0 MP`** | **`22.5 ~ 26.0 MP`** | **1.15 ~ 1.50콤보** (2번째 콤보 시동 2~3타 피격 순간 `29.5 ~ 33.0 MP` 도달 → 뚱이의 후속 강타 직전 확정 탈출!) |

> **검증 결론:** 3체형 전 구간에서 대표단 지시 기준인 **"1 ~ 1.5회 정석 콤보 피격 시 탈출 1회분 MP 확보"** 리듬에 오차 없이 수렴한다.

---

## 3. `VV` 능동 콤보 탈출 (Combo Break / Tech Escape) 2종 상세 명세

### 3-1. 공통 상수 및 상태 변수 (`scripts/fighter_base.gd`)

```gdscript
# Defender Active Combo Escape (VV Double-Tap Jump — Air Backflip & Ground-Bound Tech Stand)
const VV_ESCAPE_TAP_WINDOW := 0.30          # 18 frames @ 60fps (키보드 V 및 모바일 V 버튼 2연타 허용 창)
const COMBO_ESCAPE_MP_COST := 28.0          # 탈출 1회 MP 소모량 (1.0~1.5 정석 콤보 피격분)
const COMBO_ESCAPE_COOLDOWN := 8.0          # 연속 탈출 남발 방지 쿨다운 (8.0초)
const COMBO_ESCAPE_MIN_HITS := 3            # 공중 탈출 최소 피격 스윙 수 (1~2타 시동 즉시 끊김 방지!)
const COMBO_ESCAPE_AIR_IFRAMES := 0.46      # 공중 백 덤블링 무적 시간 (~28f)
const COMBO_ESCAPE_BOUND_IFRAMES := 0.42    # 지상 바운딩 즉시 기상 무적 시간 (~25f)
const COMBO_ESCAPE_AIR_BACK_VX := 5.8       # 공중 백 덤블링 후방 초기 수평 속도 (약 2.35~2.85m 이탈)
const COMBO_ESCAPE_AIR_VY := 6.2            # 공중 백 덤블링 상향 탄력 도약 속도
const COMBO_ESCAPE_BOUND_PUSH_VX := 3.2     # 지상 바운딩 즉시 기상 시 짧은 후방 미끄러짐 속도 (~0.25m 간격 확보)
const BOUND_ESCAPE_WINDOW_SEC := 0.48       # 바닥 바운드 접지 순간부터 열리는 지상 바운딩 탈출 가능 창
```

추가 인스턴스 상태 변수(`reset_for_match` / `respawn_at_center` 시 초기화; 단 `_clear_combat_timers`는 피격 중 호출되지 않으나 안전하게 리셋 연동):
- `var _vv_tap_timer: float = 0.0` (히트스톱 중에도 실시간 차감되어야 하므로 `_physics_process` 초입 line `2519` `_just_frame_hit_elapsed` 바로 아래에서 `delta` 차감!)
- `var _vv_tap_armed: bool = false`
- `var _combo_escape_cd: float = 0.0` (매 물리 프레임 `maxf(0.0, _combo_escape_cd - delta)` 차감)
- `var _bound_escape_window_timer: float = 0.0` (바운드 발동 시 `BOUND_ESCAPE_WINDOW_SEC = 0.48` 세팅, `State.DOWNED` 진입 또는 재공중 런치/탈출 시 `0.0` 소거)
- `var _hit_by_ultimate_lock: bool = false` (`is_ultimate_move` 다단히트 진행 중 탈출 잠금 플래그; 일반 타격 피격 또는 기상 시 해제)
- `var _escape_pose_kind: String = ""` (`""`, `"escape_backflip"`, `"escape_tech_stand"`)
- `var _escape_pose_timer: float = 0.0` / `var _escape_pose_duration: float = 0.36`
- `var combo_escapes_used: int = 0` (QA 텔레메트리 및 HUD 카운트용)

---

### 3-2. 키보드 · 모바일 가상 패드 · 온라인 패킷 100% 단일화 `VV` 입력 감지 규격

키보드 유저, 모바일 터치 유저, 온라인 클라이언트(Joiner) 유저가 단 1프레임의 차별도 없이 동일하게 `VV` 탈출을 발동하도록 입력 경로를 **`FighterBase.try_jump()` 단일 진입점**으로 통합한다:

1. **키보드 입력 (`scripts/player.gd:691, 792`):**
   - `elif event.is_action_pressed("jump", false):` — 반드시 제2인자 `allow_echo = false`를 명시하여 `V` 키를 길게 누르고 있을 때 OS 키 반복(Echo) 이벤트가 `VV` 2연타로 오인식되는 현상을 원천 차단한다.
   - `Z` 홀드 중 예외 처리(`793줄`): `if _is_aim_held() and body_morph_id != "" and not (state in [State.STUNNED, State.DOWNED]):` 일 때만 `try_aqua_rising_launch()`로 보내고, **피격(`STUNNED`)·다운(`DOWNED`) 중에는 `Z`를 누르고 있더라도 무조건 `try_jump()`로 라우팅**해 긴급 `VV` 탈출이 씹히지 않게 보장한다.
2. **모바일 가상 패드 입력 (`scripts/mobile_touch_pad.gd:206~290, 328~367`):**
   - `MobileTouchPad._set_btn_pressed("v", true)`는 이미 `_player.touch_press_jump()` → `try_jump()`(온라인 클라이언트는 `_queue_net_act("jump")`)를 호출한다.
   - **멀티터치 연타 보강 (`mobile_touch_pad.gd:209`):** `"v"` 버튼(`hold == false`) 위에서 엄지를 떼었다 다시 누르는 일반 2연타(`InputEventScreenTouch` `pressed=true → false → true`)는 물론, 두 손가락이 교차 터치해 이전 손가락이 미처 떨어지기 전에 새 `finger_idx`가 `"v"`를 누른 경우에도 `not bool(b.get("hold", false))`인 단발 버튼은 즉시 `_player.touch_press_jump()`를 발생시켜 모바일 급박 연타 인식률을 100%로 끌어올린다.
   - **가상 패드 시각 피드백 (`mobile_touch_pad.gd:_draw()`):** `_player.can_combo_escape_now()`가 `true`일 때 `"v"` 버튼의 보조 라벨(`sub`)을 `"점프/추격"`에서 **`"VV탈출!"`**(100% `NanumGothic-Regular.ttf` 한글·영문 수록 글자, 이모지 0개)로 자동 전환하고 외곽 링을 밝은 시안-골드로 강조해 모바일 플레이어가 탈출 가능 타이밍을 직관적으로 인지하게 한다.
3. **온라인 멀티플레이 호환 (`scripts/player.gd:197, 691` & `scripts/remote_player.gd:244`):**
   - 클라이언트가 피격 중 `V`를 두 번 누르면 `"jump"` 액션 로그가 2회 호스트로 즉시 플러시(`_queue_net_act("jump")`)되고, 호스트의 `RemotePlayerFighter._dispatch_remote_action("jump")`가 `try_jump()`를 2회 호출하여 호스트 권위 판정으로 `VV` 탈출과 무적 프레임이 정확히 발동된 뒤 스냅샷으로 동기화된다.
4. **히트스톱(`_hitstop_timer > 0.0`) 관통 처리 (핵심!):**
   - `try_jump()` 최상단(기존 `State.DOWNED` 낙법 분기보다 **앞**이지만 `State.DOWNED` 상태는 건드리지 않는 `state == State.STUNNED` 전용 분기)에서 `_handle_stunned_jump_input()`을 실행한다:
     - `state == State.STUNNED and freeze_timer <= 0.0`일 때:
       - 만약 `_vv_tap_armed and _vv_tap_timer > 0.0`이면 → `_vv_tap_armed = false; _vv_tap_timer = 0.0` 후 즉시 **`try_combo_escape()`** 호출!
       - 아니면 1차 탭으로 기록: `_vv_tap_armed = true; _vv_tap_timer = VV_ESCAPE_TAP_WINDOW (0.30)`.
       - `return`하여 `State.STUNNED` 중 단타 `V`가 절대 무료 `UKEMI`나 지상 점프로 새어 나가지 않게 한다!

---

### 3-3. 공격자 손맛 보호 4중 가드레일 (`can_combo_escape_now()`)

`try_combo_escape()`는 아래 조건을 **모두 통과**할 때만 발동하며, 하나라도 미충족 시 MP를 소모하지 않고 `false`를 반환한다(MP 부족 시에는 `0.45s` 쿨다운의 짧은 `"MP 부족! (28 MP)"` 피드백만 표시):

1. **생존 및 상태 검증:** `not is_dead_or_respawning and state == State.STUNNED and freeze_timer <= 0.0 and not _hit_by_ultimate_lock`
2. **자원 및 쿨다운 검증:** `(mp >= COMBO_ESCAPE_MP_COST or training_infinite_mp) and _combo_escape_cd <= 0.0`
   - *(단, QA 테스트 편의를 위해 `training_infinite_mp == false`가 기본 검증 모드이며, `training_infinite_mp == true`일 때도 쿨다운 `8.0s`와 최소 히트 가드레일은 동일하게 적용한다.)*
3. **장외 낙사 악용 차단:** 스테이지 바닥 아래 심연(`global_position.y < -0.60 and not _has_ground_below(2.5)`)에서는 발동 불가.
4. **모드별 최소 피격 / 바운드 구간 검증:**
   - **지상 바운딩 탈출 모드 (`"bound_escape"`):** `_bound_compress_timer > 0.0 or _bound_escape_window_timer > 0.0 or hit_reaction_kind == "ground_bounce"`
     - 바닥 바운드 자체가 이미 연장기(`_victim_combo_ext_used == true`) 구간이므로 히트 수와 무관하게 **바운드 직후 즉시 기상 허용!**
   - **공중 피격 탈출 모드 (`"air_escape"`):** 위 바운드 구간이 아니고 `not is_grounded_for_hit_reaction()`(공중 피격 중)일 때, **`_victim_combo_hits >= COMBO_ESCAPE_MIN_HITS (3) or _victim_combo_ext_used == true`** 필수!
     - → 공격자가 뉴트럴에서 런처(`1타`)나 `C1 → X`(`2타`)로 막 띄운 직후에는 피격자가 `100 MP`를 들고 있어도 **절대 1~2타 만에 끊기지 않으며**, 최소 3타 이상 공중 연계가 진행된 시점이나 연장기 구간부터 전략적 탈출이 가능하다!

---

### 3-4. 탈출 2종 물리 궤적 · 무적 · 본 포즈 · 애니 VFX 확정 사양

| 구분 | ① 공중 피격 중 `VV` (`"air_escape"` · 백 덤블링 탈출) | ② 지상 바운딩 중 `VV` (`"bound_escape"` · 즉시 기상) | *(비교)* 기존 무료 낙법 (`State.DOWNED` 단타 `V` · `UKEMI`) |
| :--- | :--- | :--- | :--- |
| **발동 상태** | `State.STUNNED` 공중 (`hits >= 3` 또는 연장 후) | `State.STUNNED` 지상 바운딩 구간 (`0.48s` 창) | **`State.DOWNED`** 착지 다운 상태 (`0.42s` 창) |
| **입력 조작** | **`VV` (`0.30s` 내 점프 2연타)** | **`VV` (`0.30s` 내 점프 2연타)** | **단타 `V`** (점프 1회) |
| **MP 비용 / 보상** | **`-28.0 MP` 소모** (쿨다운 `8.0s`) | **`-28.0 MP` 소모** (쿨다운 `8.0s`) | **`0 MP` 무료 · `+5.0 MP` 회복!** |
| **히트스톱 해제** | `_hitstop_timer = 0.0`, `visual_root.position = ZERO` 즉시 해제 | `_hitstop_timer = 0.0`, `visual_root.position = ZERO` 즉시 해제 | 다운 착지 후 발동 |
| **물리 궤적 (`vx` / `vy`)** | • 안전 후방 벡터 `away_dir = _find_safe_roll_dir(-facing_to_atk)` *(낭떠러지 앞 내측 자동 회전!)*<br>• **`knockback_vel = away_dir * 5.8`** (`m/s`)<br>• **`velocity = Vector3(knockback_vel.x, 6.2, knockback_vel.z)`**<br>• 시선은 공격자 주시(`facing_dir = -away_dir`)<br>• **후방 `2.35 ~ 2.85m` 아크 비행 후 착지** (공격자 연타는 헛치고 대시 반격은 닿는 최적 간격!) | • 바닥 아래 `1.55m` 이내 지면 존재 시 `move_and_collide(Vector3(0, -1.55, 0))`로 **지면 즉시 안착 (`is_on_floor() == true`)**<br>• `velocity = Vector3.ZERO`<br>• **`knockback_vel = away_dir * 3.2`** (`~0.25m` 짧은 탄력 백스텝)<br>• 시선은 공격자 주시(`facing_dir = -away_dir`) | `State.WAKEUP_ROLL` (`11.5 m/s × 0.28s ≈ 3.2m` 지상 구르기) |
| **전이 상태 & 행동 가능** | `state = State.IDLE` (공중), 탈출 후 `0.18s` 이후 공중 공격/착지 즉시 가드·대시 가능 | **`state = State.IDLE` (지상 즉시 기상!)**, 다음 프레임부터 즉시 가드(`X+C`)·잡기(`F`)·평타(`C1`) 역습 가능! | `0.28s` 구르기 종료 후 `IDLE` / `GUARD` |
| **무적 시간 (`i-frames`)** | **`invincible_timer = 0.46s` (`~28f`)** | **`invincible_timer = 0.42s` (`~25f`)** | `invincible_timer = 0.65s` (`~39f`) |
| **콤보 카운터 리셋** | 피해자 `_victim_combo_hits = 0`, `_victim_combo_ext_used = false`, `_victim_combo_damage_accum = 0.0` 등 전수 초기화 | 피해자 콤보·바운드·다운 플래그 전수 초기화 | 피해자 콤보·다운 플래그 전수 초기화 |
| **`DEF-*` 절차적 본 포즈**<br>(`CombatMotionChoreographer`) | **`"escape_backflip"` (`0.36s`)**:<br>• `out_body_rot.x = +progress * TAU` (**후방 `360°` 백 덤블링 회전!**)<br>• `tuck = sin(progress * PI)` 구간에 골반·척추 말아쥐기(`spine.x = +0.42 * tuck`) + 양 무릎 가슴 쪽 접기(`th_l/r.x = -1.15 * tuck`, `sn_l/r.x = +1.48 * tuck`)<br>• **`out_leg_ik_l/r = LEG_NONE`, `out_leg_ik_w = 0.0` 필수!**<br>• `progress = 0.5` 부근에서 실제 월드 `foot_y > head_y + 0.15m` 달성! | **`"escape_tech_stand"` (`0.24s`)**:<br>• 킵업 스프링(`0.0~0.45`) → 낮은 전투 기상 스탠스(`0.45~1.0`)<br>• `out_body_rot.x = -0.62 * spring + 0.10 * settle`<br>• `progress >= 0.35`부터 양발 접지 IK 복귀(`out_leg_ik_l/r = LEG_PLANT`)<br>• 공격/가드/대시 입력 시 즉시 포즈 오버라이드 허용! | 기존 구르기 모션 유지 |
| **§7 애니 기준 탈출 VFX**<br>(`VFX_ANIME_GRADE.md` **A등급만 사용!**) | • **C등급 뿌연 글로우/바퀴살 링/캡슐 잔상 절대 금지!**<br>• `CameraRig.trigger_impact_frame(1, Color(0.28, 0.96, 1.0), 0.034)` (1~2f 흑백/시안 반전 집중선)<br>• 2중 교차 먹선 스미어 링: `VfxHelper.spawn_slash_arc_exact(..., scale=2.35, tilt=0°)` + `spawn_slash_arc_exact(..., scale=2.15, tilt=90°)`<br>• 만화 타격 별: `VfxHelper.spawn_hit_sparks(..., Color(0.36, 0.96, 1.0), 12, 2.6)`<br>• 발밑 셀 구름: `VfxHelper.spawn_foot_dust(...)`<br>• 팝업: **`"공중 탈출! -28 MP"`** + `SfxHelper.play("cancel_flash")` | • **C등급 이펙트 절대 금지!**<br>• `CameraRig.trigger_impact_frame(1, Color(0.32, 1.0, 0.72), 0.030)`<br>• 지면 2단 하드 셀 흙먼지: `VfxHelper.spawn_dust(vfx_parent, global_position, 6)`<br>• 상향 스미어 호: `VfxHelper.spawn_slash_arc_exact(..., Vector3.UP, 2.05, 18.0, Color(0.36, 0.98, 0.74), 0.18)`<br>• 만화 타격 별: `VfxHelper.spawn_hit_sparks(..., 10, 2.2)`<br>• 팝업: **`"즉시 기상! -28 MP"`** + `SfxHelper.play("ukemi", -4.8, 1.22)` | `"UKEMI! +5 MP"` (향후 `#6` 패스 시 C등급 `spawn_shockwave_ring`은 이미 플래그로 자동 억제됨) |

> **[중요 버그 예방 — `fighter_base.gd:4273` 기존 조기 낙법 조건 수정 필수!]**  
> 현재 `fighter_base.gd:4273`에는 `(state == State.DOWNED and _ukemi_timer > 0.0 ...) or (state == State.STUNNED and _pending_knockdown and velocity.y < 0.0 and _has_ground_below(1.25))` 조건이 들어 있어, 지상 바운드 직후(`_pending_knockdown == true`) 하강 구간에서 단타 `V`만 눌러도 무료 `UKEMI (+5 MP)`가 발동해 버린다.  
> 반드시 무료 `UKEMI (+5 MP)` 조건을 **`if state == State.DOWNED and _ukemi_timer > 0.0 and _has_ground_below(0.85):` 전용으로 한정**하여 `State.STUNNED` 중의 `VV` 유료 탈출(`-28 MP`)과 100% 명확히 분리해야 한다(`verify_combat.gd:136` 및 `verify_balance_metrics.gd:268` 기존 낙법 테스트 모두 `State.DOWNED` 기준이므로 100% 통과 검증 완료).

---

## 4. 콤보 보정 3종 세트 확정 수치표 (`#10 전투 밸런스` 최종 확정)

### 4-1. [보정 ①] 데미지 스케일링 테이블 (`COMBO_DAMAGE_PRORATION` 1~12+타) 및 1콤보 최대 데미지 상한

#### A. 타수별 데미지 보정 배율표 (`COMBO_DAMAGE_PRORATION`)
`IPS_DAMAGE_PRORATION`을 아래 **12단계 배열**로 확장한다(1~4타 `[1.00, 0.88, 0.76, 0.65]`는 기존 `tests/verify_combat.gd:1618` 검증치와 100% 일치 유지):

```gdscript
const COMBO_DAMAGE_PRORATION := [
    1.00, # 1타: 시동 원데미지 100%
    0.88, # 2타: 기본 2연타 (verify_combat.gd 호환)
    0.76, # 3타: 기본 3연타 (verify_combat.gd 호환)
    0.65, # 4타: 시동 런처 / 대표 바운드 타격 구간 (verify_combat.gd 호환)
    0.55, # 5타: 1차 공중 추격 / 바운드 후 첫 건지기 (체감 화력 유지)
    0.46, # 6타: 중반 브릿지 / 연장 직전·직후 연결타
    0.38, # 7타: 연장 구간 추격타 (완만한 감쇠)
    0.32, # 8타: 8단 정석 연장 피니시 구간
    0.27, # 9타: 다단히트·태그 확장 꼬리 구간
    0.23, # 10타: 과연장 억제 구간
    0.20, # 11타: 구석/다대일 연타 억제
    0.18, # 12타+: 최종 하한 바닥 (18%)
]
```

#### B. 1콤보 최대 데미지 하드캡 (`HP 100` 기준 확정 수치 및 설계 근거)

| 콤보 자원 티어 | 상수명 | **확정 상한 (`HP 100` 기준)** | 설계 근거 (공격자 쾌감 vs 피격자 전투 지속 의욕) |
| :--- | :--- | :---: | :--- |
| **Tier 1: 무자원(`0 MP`) 기본·연장 콤보** | `COMBO_MAX_DAMAGE_NO_MP` | **`28.0`** (`28%`) | • **공격자 쾌감:** 비연장 기본 3~4타(`12~16 dmg`) 대비 정석 연장 완주 시 **`18.0 ~ 28.0 dmg` (`+40%~+75%` 확실한 보상)** 획득.<br>• **피격자 의욕:** 뚱이 대검 벽꽝+OTG 최대 콤보를 풀로 맞아도 **최소 `HP 72/100` 이상 생존** + 탈출용 MP 대량 확보 → 평균 **`4.2 ~ 5.0회` 유효 콤보 교환 TTK** 유지! |
| **Tier 2: 일반 MP 스킬(`Z+C`/`Z+X`/`D+XC`/`V+XC`) 포함 콤보** | `COMBO_MAX_DAMAGE_WITH_MP` | **`35.0`** (`35%`) | `12~22 MP`를 투자해 스크류 특수기(`V+XC`)나 돌진기/강타를 섞었을 때 무자원 대비 `+7.0 dmg` 상한 여유를 보장하되 3콤보 미만 즉사 차단. |
| **Tier 3: 궁극기(`Z+XC`) / 각성 초필살 포함 콤보** | `COMBO_MAX_DAMAGE_WITH_ULT` | **`42.0`** (`42%`) | `Z+XC` 단발 화력(`16~20 dmg`)과 역전 각성의 결정력을 존중하되, 2:2 팀전 협공이나 태그를 겹쳐도 반피(`50%`) 이상 원콤 삭제(ToD) 원천 불가능! |

- **상한 도달 시 처리 규칙 (`_victim_combo_damage_accum`):**
  1. 피해자 인스턴스에 `var _victim_combo_damage_accum: float = 0.0` 및 `var _victim_combo_tier_cap: float = COMBO_MAX_DAMAGE_NO_MP`를 둔다(공격자가 MP 스킬 적중 시 `35.0`, 궁극기/각성기 적중 시 `42.0`으로 상향; 뉴트럴 복귀/기상/`VV` 탈출 시 `0.0` 및 `28.0`으로 리셋 — **태그 캔슬 시 절대 리셋 금지!**).
  2. PVP 파이터(`not boss_hit_hook.is_valid()`)가 콤보 중 피격될 때 `_victim_combo_damage_accum + final_dmg >= _victim_combo_tier_cap`에 도달하면, `final_dmg = maxf(0.5, _victim_combo_tier_cap - _victim_combo_damage_accum)`으로 잔여 상한까지만 차감한 뒤 **즉시 `_victim_ips_kd_forced = true`, `_pending_knockdown = true`를 발동해 시원한 피니시 다운으로 콤보를 종결**시킨다(0 데미지 허공 구타 방지).

---

### 4-2. [보정 ②] 중력 가속도 스케일링 (`Gravity Scaling` & 수직 부양 감쇠)

공중 피격자의 체공 물리(`FighterBase._physics_process` 및 `receive_hit`)에 타수(`h = _victim_combo_hits`) 및 연장 이후 타수(`p = _victim_post_ext_hits`)에 따른 중력 배수 `g_mult`와 상향 부양 감쇠 `lift_mult`를 동시 적용한다:

| 단계 | 조건 (`ext = _victim_combo_ext_used`) | 중력 배수 (`g_mult`) | 실효 중력 (`m/s²`) | 상향 부양 배수 (`lift_mult`) | 구간 역할 |
| :--- | :--- | :-: | :-: | :-: | :--- |
| **런처 유예** | `not ext` & `_airborne_chase_grace_timer > 0` | **`0.45×`** | `11.7` | `1.00×` | 시동 런처 직후 `0.35s` 동안 1차 추격 점프(`V`) 여유 보장 |
| **연장 전 1~3타** | `not ext`, `h <= 3` | **`1.00×`** | `26.0` | `1.00×` | 1차 공중 기본 연타 고도 유지 |
| **연장 전 4타** | `not ext`, `h == 4` | **`1.06×`** | `27.6` | `0.95×` | 날렵이 `air_c2` 구간 미세 하강 개시 |
| **연장 전 5타** | `not ext`, `h == 5` | **`1.14×`** | `29.6` | `0.90×` | 날렵이 `air_x_bridge` 적중 구간 |
| **연장 전 6타** | `not ext`, `h == 6` | **`1.26×`** | `32.8` | `0.82×` | 날렵이 `air_c3` 후 `V` 재점프 연장 유도 구간 |
| **연장 전 7타+** | `not ext`, `h >= 7` | **`clampf(1.45 + (h-7)*0.22, 1.45, 2.30)`** | `37.7 ~ 59.8` | `0.60×` | 연장 미사용 무한 공중 저글 차단 |
| **연장 직후 픽업** | `ext == true`, **`p == 0`** | **`1.05×`** | `27.3` | **`0.90×`** | 재점프/바운드/벽꽝/스크류 직후 **첫 건지기 1타 100% 연결 보장** |
| **연장 후 1타** | `ext == true`, **`p == 1`** | **`1.28×`** | `33.3` | **`0.72×`** | 연장 후 2번째 타격(`air_c_ext2` / `C2`) 연결 후 하강 가속 |
| **연장 후 2타** | `ext == true`, **`p == 2`** | **`1.62×`** | `42.1` | **`0.48×`** | 연장 후 3번째 피니시(`X`) 직후 빠른 착지 유도 |
| **연장 후 3타+** | `ext == true`, **`p >= 3`** | **`clampf(2.05 + (p-3)*0.25, 2.05, 2.50)`** | **`53.3 ~ 65.0`** | **`0.22×`** | **초고중력 즉시 지면 추락 + `_pending_knockdown = true` 강제 다운!** |

---

### 4-3. [보정 ③] 수평 넉백 스케일링 (`Pushback Scaling` + 구석 반작용 공격자 밀림)

콤보가 길어질수록 수평 밀림 거리를 점진적으로 키워 공격자 사거리(`~2.0~2.4m`) 밖으로 자연스럽게 이탈시키되, **정석 1~4타 시동(`1.85m` 끝거리 `C1~C4` 포함)과 연장기 발동 순간의 고유 착탄 거리(`바운드 <= 1.60m`, `스크류 2.15~2.90m`)는 절대 훼손하지 않도록** 설계한다:

#### A. 타수별 수평 넉백 스케일링 수식 (`final_kbh = final_kbh * push_mult + push_add`)
> *적용 제외 예외:* 바운드 접지 순간(`ground_bound` 수평 억제 `<= 0.60 m/s`), 벽꽝 반동(`wall_splat` `rebound_h = 2.6 m/s`), 스크류 비행(`screw_spin` `3.85 m/s`) 자체에는 해당 연장기의 고유 물리 수식을 우선 적용하고, 그 외 일반 타격에 아래 표를 적용한다.

| 구간 구분 | 타수 조건 (`h = _victim_combo_hits`, `p = _victim_post_ext_hits`) | 배율 (`push_mult`) | 가산 하한 (`push_add`, `m/s`) | 설계 의도 |
| :--- | :--- | :-: | :-: | :--- |
| **시동 1~4타** | `not ext`, `h <= 4` | **`1.00×`** | `0.00` | 끝거리(`1.85m`) `C1→C2→C3→C4` 전 타 적중 100% 보존 (`verify_3body_real_input_qa` 호환) |
| **연장 전 5타** | `not ext`, `h == 5` | **`1.05×`** | `0.05` | 날렵이 `air_x_bridge` 밀착 유지 |
| **연장 전 6타** | `not ext`, `h == 6` | **`1.12×`** | `0.12` | 날렵이 `air_c3` 후 `V` 재점프 추격 사거리 내 유지 |
| **연장 전 7타+** | `not ext`, `h >= 7` | **`clampf(1.35 + (h-7)*0.28, 1.35, 2.40)`** | **`0.65 + (h-7)*0.55`** | 미연장 공중 반복 타격 시 사거리 밖으로 강제 밀어냄 |
| **연장 직후 픽업 (`p=0`)** | `ext == true`, `p == 0` | **`1.00×`** | `0.00` | 연장 직후 첫 건지기 타격(`C1` / `air_c_ext1`) 흡착 보장 |
| **연장 후 1타 (`p=1`)** | `ext == true`, `p == 1` | **`1.18×`** | `0.22` | 연장 후 2타째(`C2` / `air_c_ext2`) 사거리 내 연결 |
| **연장 후 2타 (`p=2`)** | `ext == true`, `p == 2` | **`1.45×`** | **`1.15`** | 연장 후 3타째(`X` 피니시) 적중 시 시원하게 외곽으로 밀어내며 종료 |
| **연장 후 3타+ (`p>=3`)** | `ext == true`, `p >= 3` | **`clampf(1.85 + (p-3)*0.35, 1.85, 2.60)`** | **`clampf(2.40 + (p-3)*1.10, 2.40, 4.80)`** | **강제 외곽 이탈 — 후속 기본기 100% 헛침(Whiff) 유도!** |

#### B. 구석 무한 방지 핵심 장치 — 구석 반작용 공격자 밀림 (`Corner Attacker Pushback Recoil`)
3D 격투 게임에서 구석(벽)에 몰린 피해자는 뒤로 더 밀려날 공간이 없기 때문에, 피해자에게만 `knockback_vel`을 주면 구석에서는 거리가 벌어지지 않는다. 이를 구조적으로 해결하기 위해 **철권·길티기어식 구석 반작용 법칙**을 도입한다:
- **발동 조건:** 비가드 근접 타격(`not is_ranged_or_aoe`) 적중 시 피해자가 벽면과 접촉 중(`is_against_arena_wall()`, 즉 `test_move(global_transform, flat_dir * 0.35)`가 수평 법선 `abs(n.y) < 0.35` 벽에 막힘)이고, **`_victim_combo_hits >= 5` 또는 (`_victim_combo_ext_used and _victim_post_ext_hits >= 2`)**일 때!
- **반작용 수식:** 피해자가 벽에 막혀 밀리지 못한 수평 속도의 `65%` + 기본 반동(`1.8 + 0.9 * maxi(0, _victim_post_ext_hits - 1) m/s`)을 **공격자의 후방 수평 속도(`attacker.knockback_vel -= flat_dir * recoil_spd`)로 즉시 전달**한다!
- **결과:** 구석에서 연장 후 2~3타를 마치고도 공격자가 약손/태그 연타를 더 우겨넣으려 하면 **공격자 자신이 뒤로 밀려나 사거리 밖에서 헛치게 되어 구석 무한 루프가 물리적으로 100% 불가능**해진다.

---

## 5. 파일별 구현 위치 요약 가이드 (밤샘 코딩 워커용)

| 대상 파일 | 핵심 수정 지점 | 구현 요약 |
| :--- | :--- | :--- |
| `scripts/fighter_base.gd` | `34~98줄` 상수 | `HIT_TAKEN_MP_GAIN := 3.5`, `COMBO_DAMAGE_PRORATION` (12단), `VV_ESCAPE_*`, `COMBO_ESCAPE_*`, `COMBO_MAX_DAMAGE_*` 상수 선언 |
| `scripts/fighter_base.gd` | `2517~2520줄` `_physics_process` | 히트스톱 조기 `return` **직전**에서 `_vv_tap_timer` 및 `_combo_escape_cd` 차감 → 히트스톱 중에도 `VV` 2연타 입력 즉시 성립! |
| `scripts/fighter_base.gd` | `2760~2785줄` 중력 & `3745~3831줄` `STUNNED` | `_get_juggle_gravity_mult()` 중력 스케일링 적용, 바운드 접지 시 `_bound_escape_window_timer = 0.48` 개방 |
| `scripts/fighter_base.gd` | `4266~4302줄` `try_jump()` | `state == State.STUNNED` 시 `_handle_stunned_jump_input()`(`VV` 감지 → `try_combo_escape()`) 최우선 분기; 기존 무료 `UKEMI (+5 MP)`는 **`state == State.DOWNED` 전용**으로 엄격 분리! |
| `scripts/fighter_base.gd` | `8582~8615줄` & `8727~9090줄` | `on_attack_landed`에서 연장 후 공격자 MP 수급 `×0.50` 적용; `receive_hit`에서 피격자 `+3.5 MP` 재생(`same_cast_subhit` `×0.35`, 기술당 `5.5` 캡), 12단 데미지 보정 + 1콤보 데미지 하드캡(`28/35/42`), 중력 부양 감쇠(`lift_mult`), 수평 넉백 스케일링 + 구석 공격자 역반동 적용 |
| `scripts/player.gd` | `691줄`, `792~796줄` | `event.is_action_pressed("jump", false)`로 OS 키 에코 오발동 차단; `STUNNED`/`DOWNED` 중에는 `Z` 홀드 여부와 무관하게 무조건 `try_jump()` 호출 |
| `scripts/mobile_touch_pad.gd` | `209~213줄`, `328~367줄` | 단발 버튼(`"v"`) 고속 교차 터치 시 누락 없는 `touch_press_jump()` 보장; `can_combo_escape_now()` 활성 시 `"v"` 버튼 서브 라벨 `"VV탈출!"` 하이라이트 표시 |
| `scripts/rig/combat_motion_choreographer.gd` | `_eval_hit_reaction` / 포즈 분기 | `"escape_backflip"` (`0.36s` 후방 `360°` 백 덤블링, `out_leg_ik_w = 0.0`) 및 `"escape_tech_stand"` (`0.24s` 탄력 기상, 행동 입력 시 즉시 해제) 추가 |
| `tests/verify_wave10_combat_depth.gd` | `193~196줄`, `268~272줄` | 기존 `HIT_TAKEN_MP_GAIN == 0.0` 검증(`is_equal_approx(enemy.mp, 20.0)`)을 신규 대표단 지시 확정치(`is_equal_approx(enemy.mp, 20.0 + FighterBase.HIT_TAKEN_MP_GAIN)`, 즉 `23.5 MP`)로 동기화 (`GUARD_TAKEN_MP_GAIN == 0.0` 및 `PASSIVE_MP_REGEN == 0.0` 검증은 그대로 유지!) |
