# `#17 예시콤보·실전검수` + `#10 전투 밸런스` → 총괄 및 후속 부서 통합 인계서 (`HANDOFF.md`)

> **작성 부서:** `#17 예시콤보·실전검수` + `#10 전투 밸런스` (Gemini 4 Carbon High 통합 설계)  
> **최종 갱신:** 2026-12-03 KST (대표단 추가 지시 `2026-12-03_1323_defender_agency_combo_escape_balance.md` 최상위 통합 완료)  
> **상태:** **전 수치 확정 · 밤샘 구현 즉시 착수 가능 (All Balance Numbers Locked · Ready for Overnight Coding)**  
> **소유권 준수:** 코드·테스트 수정 `0줄`, `docs/combat/**` 독점 소유권 100% 준수 (`git commit`/`push` 미실행)

---

## 1. `docs/combat/` 6종 마스터 문서 체계 요약

| 문서 파일 | 역할 및 확정 상태 |
| :--- | :--- |
| **[DEFENDER_AGENCY_AND_SCALING_SPEC.md](DEFENDER_AGENCY_AND_SCALING_SPEC.md)** *(신설)* | **최상위 방어·밸런스 마스터 명세:** 피격 MP 재생(`+3.5 MP`) · `VV` 능동 탈출 2종(공중 백덤블링 / 바운드 즉시기상) · 모바일 패드 `"v"` 2연타 규격 · 3종 콤보 보정(12단 데미지+상한 `28/35/42` · 중력 · 수평+구석 넉백) 확정 수치표 |
| **[COMBO_EXTENSION_DESIGN.md](COMBO_EXTENSION_DESIGN.md)** *(전면 재정리)* | **최상위 절제 원칙 반영 콤보 연장 설계:** 콤보당 연장기 `<= 1회` · **체형별 대표 연장 수단 단 1종 집중**(날렵이=`V` 공중 재점프 1회, 평범이=`c4` 바운드 1종, 뚱이=`x1` 바운드/`x2` 벽꽝 1종, `screw`=전용 지정 특수기 `morph_agile_air_fin` 1종; 기존 22개 덕지덕지 바운드 일괄 제거!) |
| **[VERIFY_COMBO_EXTENSION_SPEC.md](VERIFY_COMBO_EXTENSION_SPEC.md)** *(확장 통합)* | `tests/verify_combo_extension.gd` (`TC-01`~`TC-14`, 기술 테이블 절제 정적 감사 `TC-03F` + `VV` 탈출/모바일/양면 밸런스 포함) 및 `tests/verify_balance_metrics.gd` (`Pillar 10`) 확장 명세 |
| **[REFERENCE_NOTES_TEKKEN.md](REFERENCE_NOTES_TEKKEN.md)** *(절제 동기화)* | 철권 6 바운드(5장 100f) · 철권 7 스크류(4장 79f) 육안 분석 수치 및 지시 `1323` 대표기 1종 절제 배정 동기화 |
| **[REFERENCE_NOTES_LOSTSAGA.md](REFERENCE_NOTES_LOSTSAGA.md)** *(유지)* | 로스트사가 라그나(`NKwEZ2K8LoM`) · 쿄/이오리(`EfLdNNkjAPk`) 10장 169f 프레임 분석 및 무한 루프 금지 5계명 |
| **[HANDOFF.md](HANDOFF.md)** *(본 문서)* | 밤샘 코딩 워커(`#1`·`#7`) 9대 지뢰 방어 가이드 + `#15` 비교 영상 캡처(`07:30` 납품용) + `#13` 오늘의 한줌 교육 슬라이드 핸드오프 |

---

## 2. `#10 전투 밸런스` 확정 핵심 수치 일람표 (미결 사항 `0건`)

| 카테고리 | 상수 / 메커니즘 | **확정 수치** | 핵심 설계 근거 |
| :--- | :--- | :---: | :--- |
| **피격 MP 재생** | `HIT_TAKEN_MP_GAIN`<br>`HIT_TAKEN_SUBHIT_MP_MULT`<br>`GUARD_TAKEN_MP_GAIN` | **`3.5 MP` / 스윙**<br>`0.35×` (기술당 `≤5.5` 캡)<br>`0.0 MP` (유지) | 3체형 정석 연장 콤보 **1.0 ~ 1.5회 피격(+낙법 `+5 MP`) 시 탈출 1회분(`28.0 MP`) 정확히 충전**; 가드 굳히기 니가와 차단 유지 |
| **`VV` 능동 탈출 비용·제한** | `VV_ESCAPE_TAP_WINDOW`<br>`COMBO_ESCAPE_MP_COST`<br>`COMBO_ESCAPE_COOLDOWN`<br>`COMBO_ESCAPE_MIN_HITS` | **`0.30s` (`18f`)**<br>**`28.0 MP`**<br>**`8.0s`**<br>**`3 스윙`** *(또는 연장 후)* | 공격자의 뉴트럴 시동 **1~2타가 시작 즉시 끊기는 불쾌감 원천 차단**; 연속 탈출 남발 방지; 공격 스킬과 단일 MP 자원 심리전 형성 |
| **공중 `VV` 탈출**<br>(`"air_escape"`) | `COMBO_ESCAPE_AIR_BACK_VX`<br>`COMBO_ESCAPE_AIR_VY`<br>`COMBO_ESCAPE_AIR_IFRAMES` | **`5.8 m/s`** *(낭떠러지 클램프)*<br>**`6.2 m/s`**<br>**`0.46s` (`~28f`)** | 후방 **`2.35 ~ 2.85m`** `360°` 백 덤블링(`"escape_backflip"`) 이탈 → 공격자 연타는 헛치고 착지 후 대시 역습이 가능한 최적 거리 |
| **바운딩 `VV` 탈출**<br>(`"bound_escape"`) | `BOUND_ESCAPE_WINDOW_SEC`<br>`COMBO_ESCAPE_BOUND_PUSH_VX`<br>`COMBO_ESCAPE_BOUND_IFRAMES` | **`0.48s`**<br>**`3.2 m/s`** (`~0.25m`)<br>**`0.42s` (`~25f`)** | 바운드 접지 직후 유료(`-28 MP`) 바닥 스냅 즉시 기상(`State.IDLE`) + 무적 역습 (`State.DOWNED` 무료 `UKEMI +5 MP`와 완전 분리!) |
| **보정 ① 데미지** | `COMBO_DAMAGE_PRORATION`<br>`COMBO_MAX_DAMAGE_NO_MP`<br>`COMBO_MAX_DAMAGE_WITH_MP`<br>`COMBO_MAX_DAMAGE_WITH_ULT` | **`[1.00, 0.88, 0.76, 0.65, 0.55, 0.46, 0.38, 0.32, 0.27, 0.23, 0.20, 0.18]`**<br>**`28.0` / `35.0` / `42.0`** | 1~4타 기존 QA 호환 유지; 무자원 풀연장 완주 시 `18~28 dmg` 쾌감 보장 + 피격자 최소 `HP 72%` 생존(4~5콤보 TTK 전투 지속 의욕 수호) |
| **보정 ② 중력** | `_get_juggle_gravity_mult()`<br>상향 부양 `lift_mult` | 연장 전 `1.00× → 2.30×`<br>연장 후 **`1.05× → 1.28× → 1.62× → 2.05×~2.50×`** | 연장 직후 픽업 1타(`p=0`)는 안정 보장하되 2~3타 이후 급격히 지면으로 끌어내려 공중 무한 체공 차단 |
| **보정 ③ 넉백** | `_get_combo_pushback_params()`<br>**구석 공격자 역반동** | 연장 후 `1.00× → 1.18×(+0.22) → 1.45×(+1.15) → 1.85×+(+2.40+)`<br>벽 밀착 `h>=5` / `p>=2` 시 공격자 후방 밀림 | 필드에서는 피해자를 사거리 밖으로 밀어내고, **벽 구석에서는 반작용으로 공격자를 뒤로 밀어내어** 코너 무한 루프까지 물리적으로 박멸 |
| **시간 상한 & 공격 MP** | `COMBO_MAX_DURATION_SEC`<br>`POST_EXT_ATTACK_MP_MULT` | **`4.60s`** (워치독 백스톱 `5.20s`)<br>**`0.50×`** | 다인 협공 최장 구속 4.6초 이내 강제 다운 보장; 연장 후 타격 MP 과수급 방지 |

---

## 3. 밤샘 구현 워커 (`#1 전투` · `#7 리깅` · `#17 검수`) 필독 9대 지뢰 방어 체크리스트

1. **[지뢰 1] `fighter_base.gd:4273` `State.STUNNED` 조기 무료 낙법 누수 제거 필수:**
   - 현행 코드의 `or (state == State.STUNNED and _pending_knockdown and velocity.y < 0.0 and _has_ground_below(1.25))`를 그대로 두면, 지상 바운드 직후(`_pending_knockdown == true`) 단타 `V`만 눌러도 무료 `UKEMI (+5 MP)`가 터져 유료 바운드 `VV` 탈출(`-28 MP`)과 충돌한다.
   - 반드시 무료 `UKEMI`를 **`state == State.DOWNED and _ukemi_timer > 0.0 and _has_ground_below(0.85)` 전용**으로 격리하고, `state == State.STUNNED`일 때는 `try_jump()` 최상단에서 `_handle_stunned_jump_input()`(`VV` 2연타 감지 → `try_combo_escape()`)만 실행할 것!
2. **[지뢰 2] `fighter_base.gd:3648` 공중 `State.IDLE` 수평 속도 덮어쓰기 규칙 주의:**
   - `State.IDLE` 공중 프레임은 매 틱 `velocity.x = knockback_vel.x`, `velocity.z = knockback_vel.z`로 대입한다. 따라서 공중 `VV` 백 덤블링 탈출 시 `velocity`만 주면 1프레임 만에 수평 속도가 `0`이 된다. 반드시 **`knockback_vel = away_dir * COMBO_ESCAPE_AIR_BACK_VX (5.8)`** 와 `velocity.y = COMBO_ESCAPE_AIR_VY (6.2)`를 함께 세팅할 것!
3. **[지뢰 3] `fighter_base.gd:2519` 히트스톱(`_hitstop_timer > 0.0`) 중 `VV` 입력 즉시 관통:**
   - `_vv_tap_timer`와 `_combo_escape_cd`는 `_hitstop_timer > 0.0` 조기 `return`(`2543줄`) **직전**에서 차감하고, `try_combo_escape()` 성공 즉시 `_hitstop_timer = 0.0; _hitstop_shake_amp = 0.0; visual_root.position = Vector3.ZERO`로 프리즈를 깨고 즉각 튀어 나가게 구현할 것.
4. **[지뢰 4] `tests/verify_wave10_combat_depth.gd:193~196, 269` 기존 어설션 동기화:**
   - 기존 Wave 10 테스트 `196줄`은 구 수치(`HIT_TAKEN_MP_GAIN == 0.0`) 기준으로 `is_equal_approx(enemy.mp, 20.0)`을 검사한다. 대표단 지시 `1323`에 따라 `HIT_TAKEN_MP_GAIN = 3.5`로 변경할 때 해당 라인도 `is_equal_approx(enemy.mp, 20.0 + FighterBase.HIT_TAKEN_MP_GAIN)`(`23.5`)로 함께 갱신할 것(`no_passive_ok` 및 `no_guard_mp_ok`는 `20.0` 그대로 유지!).
5. **[지뢰 5] `tests/verify_3body_real_input_qa.gd:648` 연속 체공 상한(`max_air <= 105f`) 준수:**
   - 날렵이 공중 `V` 재점프 상승 속도를 과도하게 주면(`> 11.5 m/s`) 200프레임 난전 퍼즈에서 비피격 연속 체공 프레임이 `105f`를 넘을 수 있다. 반드시 `vy = clampf(..., 7.8, 9.6)` 및 `air_c_ext2` 하방 슬램 강하(`self_lift_vy = -5.5`)를 적용해 총 체공 시간을 `<= 96f` 이내로 유지할 것.
6. **[지뢰 6] `fighter_base.gd:2807` `State.STUNNED` 워치독 `2.25s` 백스톱 상향 (`5.20s`):**
   - `_state_stuck_timer > 2.35`는 유지하되 `_total_stun_elapsed` 워치독은 `COMBO_MAX_DURATION_SEC + 0.60`(`5.20s`)으로 상향하고, `4.60s` 도달 시 강제 다운(`_victim_ips_kd_forced = true`)으로 유도할 것.
7. **[지뢰 7] `fighter_base.gd:8314` 지상 캡슐 상하 한계(`dy <= 1.48m`) & 바운드 저공 정합:**
   - 평범이 `c4`(`bounce_vy = 6.0`), 뚱이 `x1`(`bounce_vy = 6.5`) 및 바운드 수평 속도 `<= 0.60 m/s` 클램프를 적용해 루트 정점 `y <= 1.42m`, 발앞 거리 `<= 1.60m`를 지킬 것.
8. **[지뢰 8] `combat_motion_choreographer.gd` 발 접지 IK 강제 해제 (`out_leg_ik_w = 0.0`):**
   - `"ground_bounce"`, `"screw_spin"`, `"screw_slide"`, **`"escape_backflip"`** 4개 포즈 분기 모두 반드시 `out_leg_ik_l = LEG_NONE`, `out_leg_ik_r = LEG_NONE`, `out_leg_ik_w = 0.0`을 명시할 것!
9. **[지뢰 9] `body_morph_data.gd` 중복 바운드 플래그 전수 제거 (`TC-03F` 통과 필수):**
   - 날렵이 기본기 바운드/스크류 `0개`, 평범이 바운드 오직 `c4` `1개`(나머지 11개 `false`), 뚱이 바운드 오직 `x1` `1개`(나머지 7개 `false`, `c3`는 `Trial 5` 보존용 일반 다운+OTG), 벽꽝 지정 오직 `x2` `1개`, `screw` 지정 오직 `morph_agile_air_fin`(`V+XC`) `1개`로 깔끔히 정리할 것!

---

## 4. 보고 · 영상 캡처 · CEO 지식 도우미 부서별 필수 인계 사항

### 4-1. `#15 플레이 영상 녹화` + `#17 실전검수` — `07:30` 납품 보고서용 비교 영상 캡처 필수!
대표단 지시(`2026-12-03_1323_defender_agency_combo_escape_balance.md` §5-1)에 따라, 콤보 연장 첫 납품(`07:30` 메인 납품 보고서)에 아래 비교 영상을 **최우선 필수 첨부**한다:

- **필수 생성 파일:** `C:\dev\emped_videos\combo_extension\compare_attacker_combo_vs_defender_vv_counter.mp4` *(절대 Git 저장소 내 커밋 금지!)*
- **인코딩 규격:** Forward+ GPU 실렌더 `60fps` `--write-movie` 촬영 → `ffmpeg` 좌/우 분할(`hstack`) 또는 연속 2막 구성, `1280x720`, `H.264 yuv420p`, 용량 **`≤ 3.0 MB`**, 길이 **`8 ~ 12초`**.
- **수록 장면 구성 (2막 대비):**
  1. **Scene A — 공격자 정석 연장 콤보 완주 (`MP < 28` 상태):**
     - 날렵이 `→C, X, V, C, C, X, C, V[재점프 연장], C, C` (또는 평범이 `C1~C4 발앞 바운드 → C1, C2, X`)가 시원하게 전 타 적중하며 피격자의 MP 게이지가 차오르고 적정 체력(`HP ~78/100`)이 남아 일어나는 장면.
  2. **Scene B — 피격자 `VV` 능동 탈출 & 즉시 반격 (`MP >= 28` 상태):**
     - 다음 교전에서 공중 연타 도중 피격자가 **`VV` 백 덤블링 탈출**(`1~2f` 시안 임팩트 프레임 + 2중 먹선 스미어 아크 + `"공중 탈출! -28 MP"` — 뿌연 글로우 0%!)로 공격자의 추격타를 무적으로 흘린 뒤 착지 대시 역습을 꽂아 넣는 장면 + 지상 바운드 순간 **`VV` 즉시 기상(`"즉시 기상! -28 MP"`)** 후 곧바로 반격하는 장면!

---

### 4-2. `#13 CEO 지식 도우미` — `06:30` `"콤보 연장 시스템"` 오늘의 한줌 편 필수 슬라이드 구성!
대표단 지시(`2026-12-03_1323_defender_agency_combo_escape_balance.md` §5-2) 및 `.agents/rules/emped_studio_director.md` §5 교육 자료 스타일 가이드에 따라, `#13 CEO 지식 도우미` 워커는 `"콤보 연장 시스템"` 편(`CEO_GAMEDEV_HANJUM_SERIES.md` + `site/learning/` 슬라이드 덱 5~7장) 제작 시 **공격자 연장(바운드·스크류·`V` 재점프 1회 절제)** 과 함께 아래 **"피격자 주도권 & 3종 보정"** 슬라이드를 반드시 포함해야 한다:

1. **슬라이드 구성 가이드 (비전공자 3분 컷 · 글만 있는 슬라이드 금지!):**
   - **일상 비유 그림 → EMPED 실전 연결:**
     - *비유 예시:* 일방적으로 맞기만 하는 샌드백이 아니라, 맞을수록 **'비상 탈출 스프링 게이지(마나 MP)'**가 차올라 결정적인 순간에 **`VV` 두 번 딸깍으로 공중제비를 돌며 빠져나오는 액션 영화 주인공** 그림 → 실제 EMPED `VV` 백 덤블링 & 바운드 즉시 기상 스크린샷 연결!
     - *3종 보정 비유 그림:* 콤보가 길어질수록 ① **솜방망이 효과**(`데미지 스케일링`: 여러 대 때릴수록 한 대당 아픔이 줄어드는 규칙) ② **무거운 추 효과**(`중력 스케일링`: 공중에서 오래 맞을수록 바닥으로 더 빨리 떨어지는 규칙) ③ **자석 밀어내기 효과**(`넉백 스케일링`: 맞을수록 더 멀리 밀려나 손이 안 닿게 되는 규칙) 3가지 안전장치가 동시에 켜져 **'무한 콤보'가 절대 나올 수 없음**을 한눈에 보여주는 도식!
   - **필수 준수 체크리스트:**
     - 전문 용어 첫 등장 즉시 괄호 풀이 필수 (예: `무적 프레임(공격이 스쳐도 맞지 않는 짧은 보호 시간)`, `바운드(바닥에 튕겨 살짝 다시 뜨는 상태)`).
     - 매 슬라이드 하단 **"한 줄 요약" 말풍선 1개** + 마지막 장 **미니 용어 사전 카드(`≤ 3개`)** 수록.
     - `/studio/` 에디토리얼 컬러 톤(`paper #F5F3EE`, `ink #14151A`, `vermilion #E5392D`) 준수 및 공개 보안 가드(`<meta name="robots" content="noindex" />`, 개인정보/로컬 경로 `0건`) 엄수.
