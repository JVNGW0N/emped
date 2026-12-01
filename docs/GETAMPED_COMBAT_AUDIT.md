# EMPED 정통 겟앰프드(GetAmped) 전투 시스템 & 밸런스 검수 리포트

> **검수 관점:** 겟앰프드 10년차 기획자 / 전투 QA  
> **검수 방식:** 코드 수정 없는 라인 단위 전수 감사 (Read-Only Audit)  
> **주요 검수 대상:**
> - 설계 문서: `emped/.agents/rules/emped_design_context.md`, `emped/GAME.md`, `emped/docs/wiki/01_GETAMPED_COMBAT_AND_HELLKITE.md`
> - 전투 코어: `emped/scripts/fighter_base.gd` (5,457줄), `emped/scripts/player.gd` (296줄), `emped/scripts/remote_player.gd` (320줄), `emped/scripts/character_style_data.gd` (802줄), `emped/scripts/rig/accessory_basic_moves.gd` (1,663줄)
> - 투사체/아이템/맵/연출/UI: `emped/scripts/projectile.gd`, `emped/scripts/field_item.gd`, `emped/scripts/item_spawner.gd`, `emped/scripts/arena_builder.gd`, `emped/scripts/camera_rig.gd`, `emped/scripts/main.gd`, `emped/scripts/enemy_ai.gd`, `emped/scripts/ui.gd`, `emped/scripts/ui_shonen_theme.gd`, `emped/project.godot`

---

## 요약 대시보드 (핵심 판정)

| 영역 | 현재 완성도 | 치명(P0) | 손맛(P1) | 밸런스(P2) | 핵심 한줄 평 |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **1. MP(마나) 시스템** | **D** | **3** | **2** | **3** | 전 필살기 `is_strong_mp=false` + 다단히트 환급(무한동력), MP 부족 시 침묵 불발/캔슬 증발, 연습장 비무한 |
| **2. 조준 공격 (`Z` / `Z+C/X/XC`)** | **D+** | **4** | **3** | **1** | `Z+XC` 입력 시 1프레임 시차로 `Z+X`/`Z+C` 먼저 나가 MP 이중 차감(37~41), 절벽 밖 텔레포트 자살, 데드코드 혼재 |
| **3. 가드·반격·잡기·디꾹** | **C** | **2** | **3** | **2** | 멀티플레이 플랫폼 위 가드 불가(`y>0.35`), 투사체 백어택 오판, `X+C` 그레이스가 `_combo_step` 오염 |
| **4. 대시·공중전·땅긁·낙법** | **C-** | **2** | **3** | **1** | **다운 1타 제한 무력화(무한 땅긁)**, **낙법 허공 에어점프(번지 탈출)**, 에스퍼 추격 불발, `D+C→D+XC` 오동작 |
| **5. 번지(링아웃) & 필드 아이템** | **C-** | **1** | **3** | **3** | 아이템 줍기(`C`)가 콤보보다 우선, 옥상 기둥/덱 내부 아이템 매립, 넉백 0.58배+마찰 36으로 번지 쾌감 실종 |
| **6. 스탯·판정·UI 정합성** | **C** | **1** | **2** | **2** | `SPD`/`JMP` 스탯 전투 미적용, `_perform_aoe_at`의 `opens_chase` 누락, HUD `"25 MAX"` 오표기 |

---

## 1. MP(마나) 시스템 전수 감사 (최우선!)

### 1.1 현재 기술별 MP 소모 · 수급 · 부족 시 동작 전수표

| 기술 슬롯 | 입력 | 코드 위치 | 현재 MP 소모 | 적중 시 MP 수급 (`on_attack_landed`) | MP 부족 시 동작 | 문제점 요약 |
| :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| **약공격 (`C1~C5`)** | `C` | `fighter_base.gd:2275-2283` | `0` | `+3.0` / 타수 (`c3` 2연타 = **`+6.0`**) | - | 연타기(`hits>=2`)가 타수마다 MP·각성 2배 수급 |
| **강공격 (`X1~X3`)** | `X` | `fighter_base.gd:2330-2338`, `accessory_basic_moves.gd:1581-1638` | `0` | `+6.0` / 타수 (`x3` 2~3타 = **`+12~18`**) | - | 다단히트 `X3` 한 번에 MP 최대 18 회복 |
| **파생기 (`C→X`)** | `C...X` | `fighter_base.gd:2322-2328, 2347-2367` | `0` | `+6.0` | - | 정상 (단, 가드 그레이스로 오발동 문제 별도) |
| **대시 약/강 (`D+C`/`D+X`)** | `D+C`, `D+X` | `fighter_base.gd:2261-2267, 2311-2314` | `0` | `D+C: +3.0` / `D+X: +6.0` | - | 일부 악세 `D+C` 2연타 시 `+6.0` |
| **공중 약/강 (`V+C`/`V+X`)** | `V+C`, `V+X` | `fighter_base.gd:2271-2273, 2317-2319` | `0` | `V+C: +3.0` (브롤러 2타=`+6`) / `V+X: +6.0` | - | 정상 범위 (다단히트 2배 수급 제외) |
| **디꾹 (`X` 홀드)** | `X` ≥ 0.30s | `fighter_base.gd:2182-2214` | `0` | **`+6.0`** (`is_strong_mp: true`) | - | 노코스트 가드브레이크인데 MP까지 +6 벌어줌 |
| **잡기 (`F`)** | `F` | `fighter_base.gd:2129-2170` | `0` | **`+6.0`** (`on_attack_landed(true)` @ 2167) | - | 정상 (단, 리스크 0ms 즉발 문제 별도) |
| **가드 반격** | 피격 직후 `C`/`X` | `fighter_base.gd:2540-2569` | **`15.0`** (`GUARD_COUNTER_MP_COST`) | **`+3.0`** (`is_strong_mp: false` @ 2557) | `C`/`X` 일반공격으로 폴백 (`GUARD` 풀림) | MP 쓰는 반격기가 맞으면 +3 환급, 다수 맞히면 이득 |
| **조준 약 (`Z+C`)** | `Z+C` | `fighter_base.gd:2723-2813` | **`12.0`** (19종 동일) | **`+3.0` 또는 `+6.0`** (`_perform_line_pierce` 4847줄이 무조건 `true`!) | 중립: `try_weak_attack()` 폴백 / 콤보 중: **무반응** | 중립/콤보 불일치, `Z+C` 5연창(아오키지) 다수 맞추면 **+15 MP 흑자** |
| **조준 강 (`Z+X`)** | `Z+X` | `fighter_base.gd:2815-2905` | **`16.0`** (19종 동일) | **`+3.0` 또는 `+6.0`** (`_perform_line_pierce` 타면 `+6.0`) | 중립: `try_strong_attack()` 폴백 / 콤보 중: **무반응** | 16 MP에 광역+가드브레이크라 `Z+XC`보다 고효율 |
| **지상/대시/공중 필살 (`XC`)** | `Z+XC`, `D+XC`, `V+XC` | `fighter_base.gd:2907-3214` | **`25.0`** (19종×3슬롯 전부 동일) | **전원 `is_strong_mp: false`**, 실제는 **`+3 ~ +15`** | **침묵 `return` (완전 먹통)**, **단, 그레이스 캔슬 시 선공격만 취소되고 먹통!** | 가장 치명적인 MP 설계 붕괴 (상세 아래) |
| **각성 (`[Q]`)** | `Q` | `fighter_base.gd:1691-1761` | **`0`** | 발동 즉시 **MP `+40.0` (2단 `+30.0`) 공짜 지급** | 각성 게이지 100 미만 시 무시 (`training_infinite_mp` 예외) | 역전 버프+체력회복+슈아에 MP +40까지 무료 지급 |
| **필드 아이템 (배트/폭탄)** | `C` / `X` | `fighter_base.gd:3216-3235, 5323-5381` | `0` | **`+6.0`** (`is_strong_mp: true`) | - | 배트/폭탄도 강공격 MP 수급 |

---

### 1.2 적발된 치명적 MP 버그 & 밸런스 붕괴

1. **[P0 치명] 전 필살기(`Z+XC`/`D+XC`/`V+XC`)와 조준기(`Z+C`/`Z+X`)의 `is_strong_mp: false` 하드코딩 + 다단히트 "MP 흑자(무한동력)" 버그**
   - `fighter_base.gd:2758-2812` (`try_aim_weak`), `2850-2904` (`try_aim_strong`), `2949-3213` (`try_special_skill` 57개 무브 정의 전부), `2557` (`guard_counter`)에 **예외 없이 `"is_strong_mp": false`**가 박혀 있습니다.
   - 그런데 `on_attack_landed()` (`fighter_base.gd:4955-4958`)는 `is_strong_mp == false`여도 **무조건 MP `+3.0`, 각성 게이지 `+8.0`**을 채워줍니다!
   - 심지어 `_perform_line_pierce()` (`fighter_base.gd:4847`)는 `_active_move["is_strong_mp"]`를 아예 무시하고 **`on_attack_landed(true, ...)` (`+6.0 MP`)**를 하드코딩으로 호출합니다.
   - 여기에 다단히트·다수 투사체 필살기들이 **매 타수/매 발마다 `on_attack_landed()`를 중복 호출**하여 MP 소비가 사실상 증발하거나 오히려 늘어납니다:
     - `rubber_gatling` (`3822줄`): 1~3타 `false`(+3×3) + 4타 `true`(+6) = **1인 적중 시 +15 MP 환급** (실소비 10 MP). 4인 난투 2명 적중 시 **+30 MP (소비 25보다 +5 흑자!)**.
     - `magma_meteor_rain` (`3896줄`) / `light_yasakani` (`3942줄`): 5연타 × +3 = **1인 +15 MP / 2인 +30 MP (흑자!)**.
     - `flame_rush` (`3581줄`): 4타(+3×3 +6) = **+15 MP 환급**.
     - `yasuo_last_breath` (`4048줄`): 3타(+3+3+6) = **+12 MP 환급**.
     - `aim_ice_partisan` (`4436줄`): MP 12 쓰고 5발 얼음창 발사 → 투사체 1발당 `projectile.gd:182`에서 +3 MP → **4발만 맞춰도 +12 MP (본전), 5발 적중 시 +15 MP (소비보다 3 MP 더 증가!)**.
     - `kaido_flaming_dragon` (`3695 + 3709줄`): 같은 스킬 안에서 `_perform_melee_check`와 `_perform_aoe_at`이 연달아 호출되어 1인당 2회 MP 환급(+6 MP).

2. **[P0 치명] MP 부족 시 처리 불일치 & 90ms 그레이스 캔슬 후 "공격만 취소되고 불발" 버그**
   - `GAME.md:103` 스펙은 *"falls back cleanly to the base Style if MP is insufficient"*이지만 실제 코드는 3갈래로 파편화되어 있습니다:
     - `try_aim_weak` / `try_aim_strong` (`2743, 2835줄`): 중립에선 평타(`try_weak_attack`/`try_strong_attack`)로 폴백되지만, 공격 중 캔슬 시도(`2728, 2820줄`)에서는 `if mp >= cost` 실패 시 **무반응 `return`**!
     - `try_special_skill` (`2927-2928줄`): 중립이든 콤보 중이든 무조건 **아무 알림/모션 없이 침묵 `return`**!
   - **최악의 연쇄 버그 (`player.gd:102-127`, `remote_player.gd:117-119`)**:
     - `D+C`나 `V+C`나 기본 평타 초반 90ms 이내에 `X+C`를 입력했을 때, **`player.gd`가 `try_special_skill()`의 MP 확인 전에 먼저 `_active_move = {}; state = State.IDLE/MOVE/DASH`로 진행 중인 공격을 강제 취소**해버립니다!
     - 이후 `try_special_skill()`이 `mp < 25`로 그냥 `return`하므로 **MP가 25 미만일 때 `D+XC` / `V+XC` / `Z+XC`를 누르면 치던 공격만 끊기고 아무 기술도 안 나가는 먹통**이 됩니다.

3. **[P1 손맛/밸런스] 피격(Hit Taken) 시 MP 회복 0 & 비전투 시 자연회복 0**
   - `receive_hit()` (`fighter_base.gd:5078-5079`)에는 피격 시 각성 게이지 증가(`+4` 가드 / `+10` 피격)만 있고 **MP 회복이 단 1도 없습니다**.
   - `_physics_process()` (`1563-1569줄`)에도 `training_infinite_mp`를 제외하면 자연회복이 없습니다(단, `enemy_ai.gd:442-446`의 Wave 3 보스 페이즈 2~3만 혼자 초당 3.5~5.5 MP 자연회복을 가짐).
   - 결과: MP가 0이 된 상태에서 수세에 몰리면 가드 반격(15 MP)조차 못 쓰고 일방적으로 맞기만 하며, 공격을 맞히는 쪽만 다단히트로 MP 24~30을 벌어 일방적 스노우볼이 굴러갑니다.

4. **[P1 밸런스] 19종 액세서리 `mp_cost: 25.0` 일괄 고정 & `Z+X`(16 MP)의 과도한 가성비 붕괴**
   - `character_style_data.gd:487~721`: 19개 전 액세서리가 `mp_cost: 25.0`으로 똑같습니다.
   - 더욱 심각한 것은 위계 역전입니다:
     - `Z+X` (`16 MP`): 데미지 `18~24`, 대다수가 `breaks_guard: true` + 광역/원거리 즉발(예: 아카이누 `대분화` 24dmg/KB21.5/가브, 페인 `신라천정` 21dmg/반경4.8m/KB23/가브, 아오키지 `아이스타임` 1.8초 빙결+가브).
     - `Z+XC` (`25 MP`): 데미지 `25~30`. 즉 `Z+X`를 2번 쓰면 **`32 MP`로 데미지 42~48 + 가드브레이크 2회**가 터져 `Z+XC`(25 MP)보다 `Z+X` 스팸이 훨씬 강합니다.

5. **[P1] 연습장 `training_infinite_mp`가 실제로 "무한 MP"가 아님**
   - `fighter_base.gd:1563-1566`:
     ```gdscript
     if training_infinite_mp:
         if mp < max_mp:
             mp = minf(max_mp, mp + 45.0 * delta)
     ```
   - `Z+C`(12) → `Z+XC`(25) → `Z+XC`(25) → `Z+X`(16) 연계 시 1.5초 안에 `78 MP`를 소모하는데 회복은 `45/s`라서, `reset_for_match` 직후(MP 50 시작)나 연속 캔슬 콤보 연습 중 **연습장에서도 MP가 0까지 떨어져 콤보가 끊깁니다**. UI(`ui.gd:331`)에는 `"연습장 | MP 무한"`이라 표기되어 사용자 기대와 충돌합니다.

6. **[P2] HUD MP `"25 MAX"` 오표기 버그 (`ui.gd:863-864`)**
   - `var sp_ready := _player.mp >= float(_player.accessory_cfg.get("mp_cost", 25.0))`
   - `_p_mp_val_lbl.text = "%d%s" % [int(floor(_player.mp)), " MAX" if sp_ready else ""]`
   - MP가 100이 아닌 **25 이상만 되면 무조건 `"25 MAX"`, `"40 MAX"`**로 표시됩니다 (`"SP OK"` / `"READY"`가 맞고, `"MAX"`는 `mp >= max_mp`일 때만 써야 함).

---

### 1.3 정통 겟앰프드 MP 공식 기반 수정 처방전 & 제안 수치표

정통 겟앰프드의 황금률은 **"기본기(0 MP)로 기 싸움 & MP 수급 → 소/중량 `Z+C`/`Z+X`로 견제·가드붕괴 → 대량 `XC`로 마무리(적중해도 MP 환급 없음)"**입니다.

#### A. 권장 MP 소모/수급 표준 테이블 (기준 `max_mp = 100`, 에스퍼 `120`, 검사 `110`)

| 구분 | 입력 슬롯 | 제안 MP 소모 | 명중 시 MP 수급 | 비고 / 정통 겟앰 기준 |
| :--- | :--- | :---: | :---: | :--- |
| **지상 약공격** | `C1~C5` | `0` | **1기술당 최대 `+3.0`** (단일/연타 무관 1회만) | 다단히트 중복 수급 차단 (`_mp_gained_this_move` 플래그) |
| **지상 강공격 / 파생** | `X1~X3`, `C→X` | `0` | **1기술당 최대 `+5.0`** | X3 다단히트도 최대 +5.0 고정 |
| **대시/공중 기본기** | `D+C`, `V+C` / `D+X`, `V+X` | `0` | **`+3.0`** (약) / **`+5.0`** (강) | 기술당 1회 |
| **디꾹 (차지 강공격)** | `X` 홀드 ≥ 0.35s | **`0`** (단, 수급도 **`0`** or `+2.0`) | **`0`** (추천) | 가드브레이크 리워드만으로 충분, MP 복사 방지 |
| **잡기 / 던지기** | `F` | `0` | **`+4.0`** | 가드 파훼 보너스 |
| **가드 반격 (카운터)** | 가드 히트 직후 `C`/`X` | **`12.0`** (기존 15) | **`0.0`** | 반격 적중 시 환급 없음 (무적 역전 리스크 관리) |
| **조준 약 (`Z+C`)** | `Z+C` | **`10.0 ~ 14.0`** (견제형 `10`, 강CC/이동기 `14`) | **`0.0`** | 5연창·3표창 등이 MP를 벌어오는 문제 근절 |
| **조준 강 (`Z+X`)** | `Z+X` | **`18.0 ~ 22.0`** (가드브레이크기 `20~22`) | **`0.0`** | 기존 16 MP 대비 상향해 `Z+XC`와 위계 분리 |
| **대시/공중 필살 (`D+XC`/`V+XC`)** | `D+XC`, `V+XC` | **`22.0 ~ 25.0`** | **`0.0`** | 기습/낙하 특수기 |
| **지상 궁극 필살 (`Z+XC`)** | `Z+XC` | **`28.0 ~ 35.0`** (고화력 원거리/범위기 `32~35`) | **`0.0`** | 100 MP 기준 2~3회 사용 후 기본기로 재수급 유도 |
| **각성 (`[Q]`)** | `Q` | **`0`** | **`+15.0` 이하** (기존 +40 하향) | 각성 자체 스펙(슈아+공격/속도↑+HP15%)이 강력하므로 MP는 +15 보정 수준 권장 |
| **자연 회복 / 피격 수급** | 패시브 / `receive_hit` | - | **자연 `+1.8/s`** / **피격 `+2.5` (가드 `+1.5`)** | 일방적 구타 시에도 반격(12 MP) 기회 보장, 교착 방지 |

#### B. MP 부족 시 일관된 처리 규칙 (TO-BE)
1. **원칙 통일 (실패 시 헛스윙 약화 또는 명확한 실패 피드백, 콤보 중 무반응·선공격 강제 캔슬 금지)**:
   - **`Z+C` / `Z+X` (조준기) MP 부족 시**: 조준 상태 유지한 채 **"약화 불발 모션(노이펙트 짧은 펀치/킥 또는 0.18s 불발 탄창 틱 + `"NO MP!"` 팝업 + 저음 틱 SFX)"** 또는 **`GAME.md` 명세대로 기본 Style 평타(`C`/`X`)로 일관 폴백**(단, 중립·캔슬 상태 모두 동일하게 적용하고 아이템 줍기는 제외). *겟앰프드 정통 손맛 기준으로는 "MP 부족 불발 모션(짧은 헛침) + 'MP 부족!' 효과음"이 조준 중 의도치 않게 근접 평타가 나가거나 아이템을 던져버리는 사고를 막아주므로 가장 우수함.*
   - **`Z+XC` / `D+XC` / `V+XC` (필살기) MP 부족 시**:
     - **절대로 MP 체크 전에 현재 공격/상태를 캔슬하지 말 것** (`if mp < cost:` 선검사!).
     - 중립/대시/공중에서는 `D+XC → D+C` / `V+XC → V+C`로 자동 폴백하거나(단, `Z+XC`는 짧은 불발 모션+`"MP 부족"`), 콤보 캔슬 중에는 캔슬을 거부하고 현재 공격을 유지!
   - **연습장 (`training_infinite_mp == true`)**:
     - `reset_for_match()` 시 `mp = max_mp`로 시작.
     - MP 차감 함수 `_consume_mp(cost)`를 신설해 `if training_infinite_mp: return true`로 소모 자체를 면제(또는 즉시 `mp = max_mp` 복원)하여 진짜 무한 MP 보장.

---

## 2. 조준 공격 (`Z` 홀드 록온 & `Z+C`, `Z+X`, `Z+XC`) 정밀 감사 (최우선!)

### 2.1 라인 단위 버그 분석 (`player.gd` + `fighter_base.gd` + `remote_player.gd`)

#### ① [P0 치명] `Z+XC` 입력 시 `X`/`C` 프레임 시차에 의한 MP 이중 차감(37~41 MP) 및 먹통 버그
- **위치**: `player.gd:94-109, 224-234`
- **재현 경로**:
  1. 플레이어가 `Z`를 홀드 중(`_is_aim_held() == true`).
  2. `Z+XC`를 쓰기 위해 `X`와 `C`를 동시에 누름 — 키보드 물리 입력상 `X`가 1프레임(16~50ms) 먼저 들어오는 것이 일반적.
  3. **Frame 0 (`X` 단독 감지)**: `94줄` `_is_xc_chord_held()`는 `false` → `230줄` `attack_strong` 분기 → `231줄` `_is_aim_held() and is_on_floor()` 통과 → **`try_aim_strong()` 실행!** → **`mp -= 16.0` 즉시 차감**, `state = State.ATTACK`, `_attack_elapsed = 0.0`.
  4. **Frame 1 (`C` 추가 입력, 90ms 그레이스 이내)**: `94줄` `_is_xc_chord_held()`가 `true` → `102줄` `_is_aim_held()` 통과 → `104줄` `state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE` 통과 → 직전 `try_aim_strong()`을 강제 초기화하고 **`try_special_skill()` 실행 → `mp -= 25.0` 추가 차감!**
  5. **결과 A (MP ≥ 41일 때)**: `Z+XC` 1번 썼는데 **`16 + 25 = 41 MP`** (또는 `C`가 먼저면 **`12 + 25 = 37 MP`**) 증발!
  6. **결과 B (MP가 25~40일 때 — 더 치명적!)**: Frame 0에서 `16 MP`를 먼저 깎아버려 남은 MP가 `9~24 MP`가 됨 → Frame 1에서 `104줄`이 `Z+X`를 캔슬해 버린 뒤 `try_special_skill()`을 호출하지만 **`mp < 25`라서 불발 `return`!** → **MP 16만 증발하고 아무 기술도 안 나가는 완전 공중분해!**

#### ② [P0 치명] `State.AIMING` 상태에서 점프(`V`) 불가 & `D+Z` / `Air+Z` 단축키 사문화(Dead Code)
- **위치**: `fighter_base.gd:2113` (`try_jump`), `player.gd:8, 16-17, 77-91`, `fighter_base.gd:163`
- **문제 1**: `try_jump()`의 허용 상태는 `state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]`뿐이라 **`State.AIMING`이 누락**되어 있습니다. `Z`를 누르고 조준하는 도중 적의 들이받기를 피하려 `V`/`Space`를 눌러도 점프가 전혀 나가지 않습니다.
- **문제 2**: `emped_design_context.md:22, 24`와 `GAME.md:119-121`에 명시된 `D+Z`(대시 필살기 단축) 및 `Air+Z`(공중 필살기 단축)가 `player.gd:8, 77-91` 리팩터링 과정에서 제거되었고, `Z_TAP_SPECIAL_MAX := 0.24`, `_z_hold_elapsed`, `_z_used_combo`, `_pending_special_aim`은 값만 대입되고 어디서도 읽히지 않는 **데드코드**로 방치되어 있습니다. (단, "지상에서 Z를 떼었을 때 MP 오발사를 막는다"는 현재 의도는 존중하되, `D+Z` / `Air+Z`의 지원 여부와 문서 정합성을 명확히 결정해야 함).

#### ③ [P0 치명] 텔레포트 조준기 5종의 절벽 바깥 추락사(자살 링아웃) & 벽 관통
- **위치**: `fighter_base.gd:4025-4030` (`yasuo_last_breath`), `4146-4156` (`aim_law_shambles`), `4352-4360` (`zed_death_mark`), `4459-4463` (`aim_light_yata`), `4533-4536` (`aim_hiraishin`)
- **문제**: 5개 기술 모두 `behind_p := aim_t.global_position - aim_t.facing_dir * 1.45` (또는 `1.5`)로 `global_position`을 직접 대입하면서 **바닥 레이캐스트(ground check) 및 벽 충돌(wall collision) 검사가 전무**합니다.
  - 적이 천공 콜로세움/옥상 절벽 끝에 서 있거나 링아웃으로 떨어지고 있을 때(`y < 0`) `Z+C` / `Z+XC`를 쓰면 **시전자 본인이 절벽 밖 허공(또는 `y = maxf(0.15, aim_t.y)` 지점)으로 텔레포트하여 자살 링아웃**됩니다.
  - `aim_law_shambles`는 타겟 없을 때도 `global_position += facing_dir * 4.0`으로 벽(`NorthRailWall`)이나 절벽 밖으로 순간이동합니다.

#### ④ [P1] 대시(`DASH`) 중 `Z` 입력 시 `BRAKE` 오판정 → `Z+XC`가 `D+XC`로 변질
- **위치**: `fighter_base.gd:1831-1835`, `2929-2953`
- **문제**: 대시 중에 `Z`를 누르면 `_process_state` `1831줄`에서 `state = State.BRAKE` (0.14s)로 바뀝니다. 그런데 `try_special_skill()` (`2930줄`)이 `var was_dashing := (state in [State.DASH, State.BRAKE]) and is_on_floor()`로 체크하고, `2950줄`에서 `elif was_dashing:`이 `elif was_aiming:`보다 먼저 검사됩니다.
  - 따라서 대시하다가 멈춰서 조준 필살기(`Z+XC`, 예: 에이스 `염제`)를 쓰려고 `Z`를 누르고 0.14초 이내에 `X+C`를 누르면 **조준 필살기가 아니라 대시 필살기(`D+XC`, 예: `이럽션 브레이크`)가 오발동**합니다.

#### ⑤ [P1] `D+C` → `D+XC` 캔슬 시 `State.IDLE` 선전환으로 지상 필살기(`Z+XC`) 오발동
- **위치**: `fighter_base.gd:2918`, `3552`
- **문제**: `D+C`(`_special_mode == "dash_attack"`) 적중 후 `D+XC`로 캔슬할 때, 즉시 캔슬(`2918줄`)과 버퍼 캔슬(`3552줄`) 모두 `try_special_skill()` 호출 직전에 `state = State.AIMING if _is_aiming() else State.IDLE`로 덮어씁니다.
  - 그 결과 `try_special_skill()` `2930줄`의 `was_dashing`이 항상 `false`가 되어 **`D+C → D+XC` 연계가 무조건 지상 `Z+XC`로 발동**됩니다(`player.gd:125`의 의도는 일반 90ms 그레이스용일 뿐, 히트 캔슬에서는 깨짐).

#### ⑥ [P1] 예고 장판(`tele_pos`)과 실제 타격 좌표 불일치 + 실시간 추적 장판
- **위치**: `fighter_base.gd:3282-3330` (`_begin_attack_state`) vs `3884, 3928, 4490, 4578, 4594` (`_handle_active_frames`)
- **문제**: `flame_emperor`, `rasenshuriken`, `lightning_kirin`, `magma_meteor_rain`, `light_yasakani`, `law_gamma_knife`, `aim_flame_storm`, `aim_zoro_tatsumaki`, `aim_itachi_amaterasu`, `pain_chibaku`, `aim_lux_e` 등이 **선딜(`windup`) 시작 시 `get_aim_point()`로 바닥에 경고 링을 그려놓고, 정작 타격(`active`) 시점에 `get_aim_point()`를 다시 호출**합니다.
  - 상대가 선딜 0.18초 동안 이동하면 **경고 링은 허공에 남고 실제 폭발은 상대를 따라가서 맞춥니다** (특히 `magma_meteor_rain`과 `light_yasakani`는 `active 0.54~0.56s` 5연타 동안 매 웨이브마다 상대를 자동 추적!).

#### ⑦ [P1] 정통 겟앰프드 조준 감각 훼손: "무조건 오토 록온 자석" & 상태 예외 누락
- **위치**: `fighter_base.gd:2571-2712`, `player.gd:250-256`
- **문제 1 (수동 예측샷 불가)**: `update_aim_lock_on()` (`2632-2674줄`)은 적이 `get_aim_range()`(기본 12m, 최대 16.5m) 안에 1명만 있으면 무조건 적 몸통에 커서가 강제 부착됩니다. 방향키를 눌러 다른 방향의 허공을 노려도 적이 없으면 그 순간 방향키를 떼자마자(`2666-2673줄`) 다시 적에게 스냅되어 **도주 경로 예측샷이나 지형 조준이 불가능**합니다. 또한 `2584-2599줄`의 `_find_magnet_target`은 아예 미사용 데드코드입니다.
- **문제 2 (피격/다운/차징 중 Z 록온 켜짐)**: `player.gd:250-254`는 `not is_dead_or_respawning and not input_blocked`만 검사하므로, **`STUNNED`/`DOWNED`/`GRAB_HOLD`/`CHARGING` 중에도 `Z`를 누르면 조준 링·오버헤드 마커가 뜨고**, 특히 `2680줄`에 `State.CHARGING`이 포함되어 **디꾹 차지 중에 `Z`를 누르고 있으면 적에게 자동 회전 조준**이 됩니다!
- **문제 3 (`get_aim_point()`가 `Z` 미입력 시에도 강제 오토타겟)**: `fighter_base.gd:2576-2581`은 `_aim_was_active == false`일 때도 `_last_attack_target` 또는 `_find_nearest_enemy`를 반환합니다. 즉 Z를 떼고 다른 공격 경로로 발동돼도 적을 향해 자동 발사됩니다.
- **문제 4 (`Z+C` 캔슬 규칙 편파성)**: `_is_cancelable_for_special()` (`2466줄`)에 야스오/루피/나루토/이타치/카이도우 5종 `Z+C`만 `Z+XC` 캔슬 허용되어 나머지 14종은 캔슬 루트가 막혀 있습니다.

---

### 2.2 정통 겟앰프드 조준 공격 상태머신(FSM) 수정안

#### A. 목표 입력 & 조준 상태 머신 (State Flow)

```mermaid
stateDiagram-v2
    [*] --> IDLE_OR_MOVE
    IDLE_OR_MOVE --> PENDING_CHORD_C: "C 눌림 (Z 홀드 여부에 따라 AIM_PENDING)"
    IDLE_OR_MOVE --> PENDING_CHORD_X: "X 눌림 (Z 홀드 여부에 따라 AIM_PENDING)"
    PENDING_CHORD_C --> ATTACK_WEAK_OR_AIMC: "25~40ms 내 X 미입력 확정"
    PENDING_CHORD_X --> CHARGING_OR_AIMX: "25~40ms 내 C 미입력 확정"
    PENDING_CHORD_C --> GUARD_OR_SPECIAL: "25~40ms 내 X 동시 감지 (X+C)"
    PENDING_CHORD_X --> GUARD_OR_SPECIAL: "25~40ms 내 C 동시 감지 (X+C)"
    IDLE_OR_MOVE --> AIMING: "Z 홀드 (지상 & 비스턴)"
    AIMING --> AIM_LOCKED: "자동 1차 록온 (초기 진입 시 1회)"
    AIM_LOCKED --> AIM_FREE_CURSOR: "방향키 입력 시 수동 커서 이동 (근처 1.8m 마그넷 스냅)"
    AIM_LOCKED --> IDLE_OR_MOVE: "Z 릴리즈 / V 점프 캔슬"
    AIM_FREE_CURSOR --> IDLE_OR_MOVE: "Z 릴리즈 / V 점프 캔슬"
```

#### B. 구체적 수정 처방 (4대 핵심 규칙)
1. **`X`/`C` 동시 입력(`X+C` / `Z+XC`) 2-Tick Chord 디바운스 도입 (`player.gd` + `remote_player.gd`)**:
   - `X` 또는 `C`가 눌렸을 때 **즉시 `try_aim_weak` / `try_aim_strong` / `try_weak_attack` / `start_charge_strong`을 쏘고 MP를 차감하지 않는다!**
   - 대신 `0.035s` (~2 물리 프레임)의 초단기 `_xc_pending_key` ("c" or "x", `_xc_pending_timer = 0.035`, `_xc_pending_aim = _is_aim_held()`) 대기를 둔다:
     - 2프레임 내에 나머지 키(`X` 또는 `C`)가 눌리면 **처음부터 단 한 번만 `GUARD` 또는 `try_special_skill()`을 실행**한다 (선발동 캔슬 + MP 이중 차감 + 아이템 오줍 원천 봉쇄!).
     - 35ms가 지나도 반대 키가 안 눌리면 그때 확정 발동 (`Z` 홀드 중이면 `Z+C` / `Z+X`, 아니면 `C` / `X` 차지).
   - 체감 지연은 `33ms`(2프레임)에 불과해 격투게임 버퍼 감각으로 전혀 둔하지 않으며, 오작동이 0%가 됩니다.
2. **예고 장판 좌표 스냅샷 (`_locked_aim_point`)**:
   - `_begin_attack_state()` 진입 시 `Z`가 눌려 있던 커서/타겟 좌표를 `_locked_aim_point: Vector3`에 **단 1회 저장**하고, `_handle_active_frames()`에서는 `get_aim_point()`를 재호출하지 않고 `_locked_aim_point`를 사용하도록 통일.
3. **텔레포트 안전 클램프 (`_find_safe_blink_pos(target_pos, desired_offset)`)**:
   - 비뢰신/샴블즈/야타/데스마크/라스트브레스 등 모든 순간이동 기술은 목적지 계산 후:
     1. 스테이지 경계 내 클램프 + `PhysicsRayQueryParameters3D`로 아래 방향(`y+1.5 → y-1.5`, mask 1) 바닥 존재 확인.
     2. 바닥이 없거나(절벽 바깥) 시전자-목적지 사이 벽 레이캐스트에 막히면 **타겟 정면(안전 지대)** 또는 **벽 앞**으로 보정. 절대 절벽 밖으로 텔레포트하지 않게 차단.
4. **`State.AIMING` 개선**:
   - `try_jump()`에 `State.AIMING` 추가(조준 중 `V`로 즉시 점프 회피).
   - `update_aim_lock_on()`은 `state in [State.IDLE, State.MOVE, State.AIMING]`일 때만 활성화(`STUNNED`/`DOWNED`/`CHARGING` 차단).
   - 방향키 입력 시 타겟 스위치 외에 자유 커서 이동 + `_find_magnet_target`(이미 만들어져 있는 데드코드 재활용!)으로 정통 겟앰프드식 **마그넷 수동 조준** 허용.
   - `D+C → D+XC` 캔슬 시 `_special_mode == "dash_attack"`였다면 `try_special_skill()` 진입 직전 `state = State.DASH`로 복원(`_dispatch_buffered_input` 및 `2918줄` 수정).

---

## 3. 가드(`X+C`) · 반격(가드 카운터) · 잡기(`F`) · 차지 가드브레이크(디꾹)

### 3.1 가드(`X+C`) & 90ms 코드 그레이스 윈도우 (`XC_GUARD_GRACE = 0.09`)
- **[P0 치명 — 온라인] 클라이언트 게스트가 플랫폼 위에서 가드(`X+C`) 불가 (`player.gd:96`)**:
  ```gdscript
  if _is_aim_held() or global_position.y > 0.35 or state in [State.DASH, State.BRAKE]:
      _queue_net_act("special")
  else:
      _queue_net_act("guard_on")
  ```
  - 천공 콜로세움 `Platform_1/2`(`y=2.0`), `Platform_3`(`y=3.2`), 옥상 `RoofDeckL/R`(**`y=2.7`**) 위에서는 `is_on_floor() == true`인데도 `global_position.y > 0.35`가 항상 참이므로, **게스트 클라이언트가 플랫폼 위에서 `X+C` 가드를 누르면 호스트로 `guard_on` 대신 `special` 필살기 패킷이 전송**됩니다! (`is_on_floor()` 또는 수직 속도 `absf(velocity.y) < 0.2`를 함께 체크해야 함).
- **[P1] `XC_GUARD_GRACE`가 선행 `C`/`X`의 부작용을 정리하지 못함 (`player.gd:129-139`)**:
  - `C`가 1프레임 먼저 눌려 `try_weak_attack()`이 실행된 후 `X`가 눌려 `XC_GUARD_GRACE`로 가드 전환될 때:
    1. 이미 `try_weak_attack()`에서 **`_combo_step = 1`, `_combo_reset_timer = 0.88`**이 세팅되어버렸는데 `player.gd:133-138`에서 초기화하지 않습니다. 그 결과 **가드 해제 직후 `X`를 누르면 `x1`이 아니라 `C→X` 파생기(`cx_branch`)가 오발동**합니다.
    2. 1.5m 안에 아이템이 있으면 `C` 선입력 프레임에 **아이템을 먼저 주워버립니다** (`2239줄`).
    3. `X`가 먼저 눌렸을 때는 `_soft_lock_on()`으로 강제 회전한 뒤 가드가 올라갑니다.
  - → 위 2.2절의 **35ms 2-Tick Chord 디바운스** 적용 시 이 부작용 3건이 모두 근본 해결됩니다.

### 3.2 정면 180도 판정 (`fighter_base.gd:5020-5032`)
- **[P0 치명] 투사체 · 폭탄 · 원거리 장판의 가드 방향이 "공격 출처"가 아니라 "시전자 본체 위치"로 판정됨 (`fighter_base.gd:5023-5029`)**:
  ```gdscript
  var to_atk := attacker.global_position - global_position
  if to_atk.length_squared() < 0.001 or facing_dir.dot(to_atk.normalized()) >= -0.05:
      is_guarding = true
  ```
  - `attacker.global_position`만 검사하고 실제 타격 방향인 `kb_dir`은 무시합니다!
  - **버그 1**: 정면에서 폭탄이나 `Z+C` 검기를 보고 가드했는데 시전자가 비뢰신·대시로 내 등 뒤로 넘어가면 **정면 투사체가 백어택으로 가드를 뚫음**.
  - **버그 2**: 반대로 시전자가 내 앞에 있고 내 등 뒤 커서에 `아마테라스`/`감마나이프`를 터뜨렸는데 **등 뒤 폭발이 정면 가드로 막힘**.
  - **처방**: `receive_hit()`에 `hit_origin` 또는 `flat_dir = -kb_dir`(타격 진입 역방향)를 사용하도록 분기 (근접은 `attacker.global_position`, 투사체/장판은 `-kb_dir` 또는 폭발 중심 `center -> victim` 역방향).
- **가드 게이지(`GD`) 소모 & 재가드 루프**:
  - `GUARD_DRAIN_PER_SEC = 15.0`, `GUARD_REGEN_PER_SEC = 20.0`는 무난하나, `receive_hit` 시 `guard_hp -= damage` (`5035줄`) 후 크러시가 풀리자마자 **`guard_hp >= 0.01`만 돼도(`2121줄`: `guard_hp > 0.0`) 즉시 재가드 가능**해져 크러시 직후 또 1타에 연속 크러시되는 취약점 존재 (`guard_hp >= 20.0` 재가드 하한선 또는 크러시 종료 시 `guard_hp = 40.0` 회복 필요).

### 3.3 가드 반격 (`_start_guard_counter`, `fighter_base.gd:2540-2570, 4656-4658`)
- **조작 충돌**: 현재 가드는 `X+C` 동시 홀드인데 반격은 `C` 또는 `X`를 **새로 눌러야(`is_action_pressed`)** 나갑니다. 즉 `X+C` 누른 상태에서 반격을 쓰려면 손가락 하나를 떼었다 눌러야 하는데, **떼는 프레임에 가드가 풀려 적의 연타(예: `c3` 2타, 개틀링)에 피격될 위험**이 있습니다.
  - **처방**: 가드 블로킹 성공 후 `0.26s` 동안은 한쪽 키를 떼어도 가드를 유지하거나, **`Z` 키(가드 중 Z = 반격)** 도 병행 허용하면 손꼬임이 사라집니다.
- **성능 과잉**: `windup 0.05s` + `invincible 0.36s` + `360도 반경 2.75m` + **`breaks_guard: true` (`4657줄`)** + `kb_horiz 15.5`가 단 `15 MP`(실제 12 MP)에 나갑니다. 360도 반격기가 상대 가드까지 깨버려 공방 심리가 일방적입니다 (`breaks_guard: false`로 하향하고, 정면 또는 2.4m 소형 넉백으로 조정이 정통 겟앰 밸런스).

### 3.4 잡기 (`F`, `try_grab()`, `fighter_base.gd:2129-2170`)
- **무리스크 0ms 스팸**: 사거리 `2.15m` 내 대상이 없거나 무적이면 아무 모션 없이 `return false`가 되어, 딜레이 없이 `F`를 연타할 수 있습니다. (실패 시 `0.26s` 짧은 헛잡기 경직 부여 필요, 사거리도 `1.6~1.75m`로 축소 권장).
- **피격 중단 시 잡힌 대상 방치 버그**: `GRAB_HOLD`(0.28s) 중 제3자에게 맞아 `receive_hit` (`5168줄`)로 잡기가 끊기면 시전자만 `_grabbed_target = null`로 풀리고, **공중 `y+1.55m`에 들려 있던 상대는 `_hitstun_timer = 0.70`으로 뜬 채 방치**됩니다 (`target._hitstun_timer = 0.15` 등으로 즉시 해방 처리 필요).

### 3.5 차지 가드브레이크 (`X` 꾹 / 디꾹, `fighter_base.gd:2171-2215`)
- **일반 `X` 단타 입력 지연(Input Lag)**: `player.gd:236-242` 구조상 중립에서 `X`를 누르면 무조건 `State.CHARGING`이 먼저 시작되고 **키를 떼어야만(`released`) `try_strong_attack()`이 발동**됩니다! 즉 단타 `X`조차 누를 때가 아니라 뗄 때(80~150ms 뒤) 발동해 묵직함이 아닌 "반응이 한 박자 늦는 답답함"을 유발합니다.
  - **처방**: `0.10s`까지는 홀드 대기(`X` 단타 판정 지연 최소화)보다, `X`를 **눌렀을 때 선딜 모션을 시작하고 0.25초 이상 계속 누르고 있으면 `CHARGING` 상태로 승격(또는 차징 진입 전 `0.12s` 이내 릴리즈 시 즉시 `x1` 발사)**하고, `input_blocked` 전환 시 강제 차징 해제(`release` 누락 시 0.85초 갇힘 방지) 처리가 필요합니다.
- **노코스트 + MP 수급**: `charge_break` (`2204줄`)가 `damage ~23`, `breaks_guard: true`, `opens_chase: true`, `MP 0` 소모인데 오히려 MP를 `+6` 벌어줍니다. (최소 MP 수급은 `0` 또는 `+2`로 낮춰 `Z+X` 가드브레이크와 역할을 분리해야 함).

---

## 4. 대시(방향×2) · 공중전(`V`) · 다운 추격(땅긁) · 낙법(Ukemi)

### 4.1 대시 (`방향×2`) & 브레이크 (`BRAKE`)
- **대시 브레이크 감속 & 입력 누수**:
  - `player.gd:258-259`: 방향 전환 중 1프레임이라도 `_get_desired_move_vector()`가 0이 되면 즉시 `_double_tap_dash_active = false` → `State.BRAKE` (0.14s 경직). 반면 `Shift`는 유지되므로 조작 일관성이 다릅니다.
  - `fighter_base.gd:1843`: 스파이(`1.35` × `1.62` = `15.75 m/s`)와 각성(`×1.24` = `19.5 m/s`)의 대시 속도가 지나치게 빠르고, `BRAKE` 감속 `42.0 * delta`로 제동거리가 `~1.8m`에 달해 절벽 끝에서 멈추다 미끄러져 떨어지는 사고가 발생합니다.
  - `fighter_base.gd:2261, 2311`: **`State.BRAKE`(키를 이미 떼고 멈추는 동작)에서도 `C`/`X`를 누르면 `D+C`/`D+X` 대시 공격이 나감**. 대시 중 급정지 후 제자리 반격 `C1`을 내려 할 때 원치 않는 대시 공격이 나가는 원인입니다. (`BRAKE`에서는 `0.06s` 이내만 유예하거나 일반 `C`/`X`가 나가도록 정리 필요).

### 4.2 공중전 (`V`, `V+C`, `V+X`, `V+XC`)
- **착지 캔슬(Landing Cancel) 부재 (`fighter_base.gd:3410-3544`)**:
  - `air_c` (`active 0.20~0.28s + recovery 0.24~0.36s`)나 `cyber_rain`, `yasuo_last_breath`를 낮은 점프에서 쓰면 **땅에 착지한 뒤에도 공중 모션의 남은 후딜을 지상에서 끝까지 기다려야** 합니다. 정통 겟앰프드는 착지 즉시 `0.05~0.08s` 착지 경직만 남기고 캔슬되어야 공중 견제 후 지상 연계가 매끄럽습니다.
- **`air_dive` (`V+X`) 중 공중 `V+XC` 캔슬 불가 (`fighter_base.gd:2499`)**:
  - `if _special_mode == "air_dive" and not is_on_floor(): return false`로 막혀 있어 공중에서 `V+X` 적중 후 `V+XC` 연계가 불가능합니다. 또한 `air_dive` 적중 시 `3785줄`에서 `velocity.y = minf(velocity.y, -12.0)`로 시전자를 바닥으로 내리꽂아 공중 추격 리듬이 끊깁니다.
- **[P0/P1 버그] 에스퍼(`StyleId.ESPER`) `X` 추격(`CHASE_DASH`) 시 공격 미발동 멈춤**:
  - `character_style_data.gd:390`: 에스퍼의 `"x_chase"`가 `[]`(빈 배열)입니다.
  - 에스퍼로 `X1`/`X2` 또는 `C→X`(`cx_branch`, `opens_chase: true`)를 맞히고 `C`를 누르면 `CHASE_DASH`로 0.36초 고속 접근한 뒤 `fighter_base.gd:3398-3404`에서 `_chase_step < x_chases.size()`가 `false`가 되어 **아무 공격도 안 치고 적 코앞에서 `State.IDLE`로 멈춰버립니다!**
- **[P1] 검사(`WIND_SAMURAI`) `c4` 고유 띄우기 파괴**:
  - 검사는 `c4`가 `kb_vert: 9.2, opens_chase: true`인 4타째 띄우기(`character_style_data.gd:420`)인데, 5대 플래그십 액세서리 장착 시 `_apply_flagship_move_tuning()` (`fighter_base.gd:2395-2398`)이 `step > 2`라는 이유로 `kbh 14~15, causes_knockdown: true`로 덮어써 고유 콤보 루트를 없애버립니다.

### 4.3 다운 추격 (땅긁 / OTG) — **[P0 치명] 무한 땅긁 루프 버그!**
- **위치**: `fighter_base.gd:5000-5006, 5075-5076, 5134-5136, 1929-1936`
- **버그 메커니즘**:
  1. 피해자가 `State.DOWNED` (`_down_otg_used == false`)에 누워 있음.
  2. 공격자가 다운된 적에게 `C1` 등으로 땅긁기 타격 → `5005줄` `_down_otg_used = true; is_down_hit = true`.
  3. `5076줄`: **`final_kbv = maxf(final_kbv, 5.8)`**로 피해자를 공중으로 띄우고, `5134-5136줄`: **`state = State.STUNNED`, `_pending_knockdown = true`**로 바꿈!
  4. **이 순간 2가지 붕괴가 발생합니다**:
     - **(A) 풀콤보 재건져올리기**: 피해자가 `DOWNED`에서 `STUNNED`(공중)으로 바뀌면서 `_down_otg_used` 보호가 풀려버립니다! 공격자가 착지 전에 **`C2→C3→CX→Z+XC` 풀콤보를 다시 확정으로 꽂을 수 있습니다!**
     - **(B) 무한 땅긁 리셋**: 설령 후속타를 안 치고 착지만 시켜도 `1929-1936줄`에서 `_pending_knockdown == true`로 착지하자마자 **다시 `State.DOWNED`에 들어가며 `_down_otg_used = false`로 초기화**됩니다! (`wakeup_invincible_timer`도 부여되지 않음).
- **처방**:
  - 땅긁 1타(`is_down_hit`) 피격 시 `STUNNED`로 띄워서 다시 풀콤보를 먹이는 대신, **바운드 직후 즉시 `wakeup_invincible_timer = 0.55`를 부여하거나**, `State.DOWNED`를 유지한 채 제자리 짧은 OTG 바운드만 주고 이후 `DOWNED` 종료(`_begin_wakeup`)까지 무적(`_down_otg_used`가 기상 시까지 유지)으로 잠가야 **"다운 중 딱 1타만 추격(땅긁) 가능"** 규칙이 지켜집니다.

### 4.4 낙법 (Ukemi) — **[P0 치명] 허공 에어점프(번지 탈출 치트) & 상태 플래그 누락**
- **위치**: `fighter_base.gd:2086-2099`
- **버그 1 (절벽 밖 허공 2단 점프 탈출)**:
  ```gdscript
  if (state == State.DOWNED and _ukemi_timer > 0.0) or (state == State.STUNNED and _pending_knockdown and global_position.y < 1.2 and velocity.y < 0.0):
  ```
  - 절벽 밖으로 날아가 `y < 1.2` (예: `y = 0.8` ~ `-8.9` 구간!)에서 추락(`velocity.y < 0.0`) 중일 때 **`V`/`Space`를 누르면 바닥이 없는데도 낙법이 발동해 `vy = 8.6`으로 공중 솟구치며 `State.MOVE`로 복귀**할 수 있습니다! 거기다 `V+XC`까지 쓰면 사실상 절벽 밖에서 완벽하게 생환합니다.
- **버그 2 (너무 이른 공중 낙법 & 바운드 플래그 미초기화)**:
  - 바닥에 닿기 전 `y < 1.2, vy < 0` 구간에서 언제든 낙법이 터져 바운드/다운 연계가 너무 쉽게 깨집니다.
  - 낙법 시 `_pending_knockdown = false`만 끄고 **`_pending_ground_bounce = false`, `_ground_bounce_done = false`, `_is_guard_crushed = false`를 초기화하지 않아** 다음 피격 때 그라운드 바운드가 먹통이 되거나 잘못 발동합니다.
- **처방**:
  - `State.STUNNED` 사전 낙법은 **발 아래 0.65m 이내에 실제 바닥 콜라이더(PhysicsRayQuery mask=1)가 있을 때만** 허용!
  - 낙법 발동 시 `_pending_ground_bounce = false`, `_ground_bounce_done = false`, `_is_guard_crushed = false` 함께 초기화.

---

## 5. 번지(링아웃) & 필드 아이템 (`field_item.gd`, `item_spawner.gd`)

### 5.1 번지(링아웃) & 스테이지 물리 감사 (`arena_builder.gd`, `fighter_base.gd`, `camera_rig.gd`)
1. **[P1] 경기장 확대(2.3배) 대비 넉백 과잉 감쇠로 "번지 쾌감" 실종**:
   - `GAME.md:50-68`은 `ARENA_HALF_X = 11.0`, `KB_FRICTION_GROUND = 24.0`, `STANDARD_PUSH_KB = 12.0`(약 3m 밀치기)을 목표로 설계했으나,
   - 실제 코드는 `arena_builder.gd:15-18`에서 맵을 **`33×25m` / `27×21m`**로 2.3배 키운 반면, `fighter_base.gd:81, 5065-5074`에서 `GLOBAL_KB_HORIZ_SCALE = 0.58`을 곱하고 `character_style_data.gd:65`에서 `KNOCKBACK_FRICTION = 36.0`으로 마찰을 1.5배 높였습니다.
   - 그 결과 `STANDARD_PUSH_KB(7.0)`의 실제 지상 밀림 거리는 **`0.23m`**에 불과하며, `kb_horiz = 15.0` 중형 피니시도 총 이동거리 `~6.4m` 수준이라 중앙(`±16.5m`)에서 번지 위협이 거의 느껴지지 않습니다.
2. **[P1] 벽 바운스(`_check_wall_bounce`) 조건 과민 & 난간 링아웃 저해**:
   - `fighter_base.gd:2026`: `flat_spd < 7.8`만 넘으면 발동하므로 웬만한 강타에도 벽 바운스가 떠서 벽 쪽으로 날려도 맵 중앙으로 되돌아옵니다 (`flat_spd >= 11.5` 수준 상향 권장).
   - `SKY_ARENA` 남쪽 코너 난간(높이 `1.7m`)이 `kb_vert 7~8`(상승고 `~1.3m`) 날리기를 다 막아내어, 서/동쪽이나 남쪽 중앙 15.8m 개구부 외에는 번지가 안 됩니다.
3. **[P1] 번지 추락 시 카메라 클램프 & 킬 크레딧 누락**:
   - `camera_rig.gd:205-210`: `_clamped_focus`가 `y >= -2.0`, `x ∈ [-15.5, 15.5]`로 자르기 때문에 적을 맵 밖(`x = 19, y = -7`)으로 날려 번지시킬 때 **카메라가 추락 장면을 따라가지 못하고 화면 밖에서 갑자기 `"RING OUT!"` 배너만 뜹니다**.
   - `main.gd:424`: `ko_or_ringout` 시그널에 `_last_attacker` 정보가 전달되지 않아 4P 난투/팀전에서 킬 스코어/번지 킬 어시스트 집계가 불가능합니다.
   - `RING_OUT_Y = -9.0`까지 떨어지는 1.0~1.5초 동안 `hitstun`이 먼저 끝나면 공중에서 `V+XC`나 `CHASE_DASH`로 복귀하거나 낙법 치트로 복귀하는 현상도 차단 필요 (`y < -1.5`에서는 링아웃 확정 추락 처리).

### 5.2 필드 아이템 (`field_item.gd`, `item_spawner.gd`, `fighter_base.gd`)
1. **[P0/P1] `C` 키 아이템 줍기가 모든 근접/추격/대시/공중 공격보다 우선함 (`fighter_base.gd:2238-2254`)**:
   - `try_weak_attack()`에서 `# 1) Pickup`이 `# 4) Chase`, `# 5) Dash C`, `# 6) Air/Ground C`보다 전부 위입니다!
   - **실전 피해**:
     - 적을 패며 `C1→C2→C3` 콤보를 넣다가 옆에 떨어진 아이템 반경 1.5m 안에 닿으면 **콤보 도중 갑자기 아이템을 주우며 공격이 끊겨 역습당함** (`_combo_step >= 1`일 때는 절대 줍기 금지해야 함!).
     - 점프해서 `V+C`를 눌렀는데 바닥 아이템과 높이차 `<= 1.8m` (`5299줄`) 안에 걸리면 **공중에서 땅 아이템을 주우며 `V+C`가 씹힘** (`is_on_floor()` 체크 필수!).
     - **`BOMB`을 들고 있으면 `C`와 `X` 둘 다 던지기(`_start_throw_windup`)만 나가서 평타 견제가 아예 봉인됨** (겟앰프드 정통은 `C` 또는 `X` 중 `X`로 던지고 `C`는 그대로 쓰거나, 잡은 상태에서 약공격/던지기 구분).
     - **`POWER_BAT`을 들고 있으면 대시 `D+C`나 공중 `V+C`를 눌러도 전부 지상 제자리 스윙(`bat_swing`)이 나감** (공중 배트 스윙 중 공중 정지).
2. **[P1] `item_spawner.gd` 옥상(`ROOFTOP_RING`) 장애물 내부 매립 스폰 & 영구 미스폰 버그**:
   - `item_spawner.gd:35-40`: `ROOFTOP_RING` 스폰 범위 `±10.9 x ±7.9` 안에는 `RoofDeckL/R` (상면 `y=2.70`)과 `CornerPillar` 4개(상면 `y=3.50`)가 들어있는데 **`item.position.y = 2.5`로 고정 스폰**합니다!
   - `2.5 < 2.7`이므로 아이템이 **덱/기둥 콜라이더 내부에 파묻혀 스폰**되고 `FieldItem._physics_process` (`97줄`)의 레이캐스트(`from_pos = 2.85`)가 덱 상면에 걸려 아이템이 바닥 콜라이더 위로 튀거나 박스 안에 갇힐 수 있습니다 (최소 `y = 6.5` 상공에서 드롭해야 정상).
   - `FieldItem`에 **수명(TTL, 예: 25초)이 전혀 없어**, 구석에 3개(`MAX_ITEMS = 3`)가 방치되면 경기 종료까지 **새 아이템이 영원히 스폰되지 않습니다**.
3. **[P2] AI 아이템 미사용 · 피격 드롭 없음 · 온라인 비동기화 · 폭탄 근접 포물선 문제**:
   - `enemy_ai.gd`에 `field_items` 줍기/투척 로직이 0줄입니다.
   - 큰 피격(다운/넉백)을 당해도 들고 있던 배트/폭탄을 바닥에 떨어뜨리지 않아 "아이템 쟁탈전" 재미가 반감됩니다.
   - `main.gd` 스냅샷에 필드 아이템 목록 동기화가 빠져 있어 **온라인 멀티플레이에서 클라이언트에게 바닥 아이템이 보이지 않습니다**.
   - `fighter_base.gd:5364` 폭탄 투척 시 최소 비행시간이 `0.42s`로 클램프되어 근접 적에게 던지면 포물선이 너무 높거나 빗나가기 쉽습니다 (`hit_radius 0.75` 직격이 안 맞으면 엉뚱한 곳에 터짐).

---

## 6. 추가 검수 적발 사항 (스탯 · 판정 · UI 정합성)

1. **[P1] 5-스탯 중 `SPD`와 `JMP`가 실제 전투에 미적용 (`fighter_base.gd:219-223, 2116`)**:
   - `get_speed_mult()`와 `try_jump()`가 `get_effective_stats()`를 읽지 않고 `style_cfg["speed_mult"]`, `style_cfg["jump_mult"]`만 참조합니다.
   - 따라서 19종 액세서리의 `stat_mod` 중 **`spd`(키자루 +3, 제드 +3, 리신 +3, 카이도우 -1)와 `jmp`(리신 +2 등)가 전투에서 0% 반영**됩니다. (수정 예: `get_speed_mult()`에 `*(0.75 + 0.05 * spd)` 또는 `(1.0 + (spd - 5) * 0.04)` 곱 적용, `try_jump()`에 `jmp` 반영).
2. **[P1] `_perform_aoe_at()`의 `opens_chase` 누락 (`fighter_base.gd:4849-4880`)**:
   - 에이스 `Z+X` (`aim_flame_storm`), 조로 `Z+X` (`aim_zoro_tatsumaki`), 야스오 `V+XC` (`yasuo_airblade`)가 `_active_move`에 `opens_chase: true`와 높은 수직 띄우기(`kb_vert 8.8~12.2`)를 가지고 있지만, 실제 판정 함수 `_perform_aoe_at` (`4875, 4879줄`)이 `receive_hit`와 `on_attack_landed`에 **`false`를 하드코딩**하여 추격 창(`CHASE_DASH`)이 절대 열리지 않습니다.
3. **[P2] `_perform_melee_check()` 후방 1m까지 맞는 과도한 360° 구체 판정 (`fighter_base.gd:4790-4800`)**:
   - `hit_origin`이 전방 `radius * 0.55`이고 허용 반경이 `radius * 0.72 + 0.5`라, `radius = 3.5` 기술은 뒤쪽 `1.2m`까지 맞습니다. 전방 각도 필터(`facing_dir.dot(to_target) >= -0.15` 또는 `dist <= 0.8`)가 없어 배후에서 치려던 상대를 등 뒤로 때려눕히는 부조리가 발생합니다.
4. **[P2] 기술표 UI (`ui_shonen_theme.gd`)와 실제 스킬 매핑 불일치 4건**:
   - `CYBER_BLADE` (`353줄`): 기술표 `"Z+XC: 사이버 일섬 참격"` → 실제 지상 `Z+XC`는 `"사이버 검기 참격"` (`팬텀 일섬`은 `D+XC`).
   - `GRAVITY_HAMMER` (`358-359줄`): 기술표 `"Z+X: 그라비티 스매시 / Z+XC: 중력 메테오 낙하"` → 실제 지상 `Z+XC`는 `"그라비티 크러시"` (`메테오`는 `V+XC`).
   - `LOL_ZED` (`442줄`): 기술표 `"Z+X: 살아있는 그림자"` → 실제 `Z+X`는 `"그림자 베기"` (`살아있는 그림자`는 `D+XC`).
   - `OP_KAIDO` (`454줄`): 기술표 `"Z+X: 괴풍 5갈래 칼날"` → 실제 코드는 단일 AoE 폭발 1회(`_perform_aoe_at(gp, 4.2, ...)`).

---

## 7. 즉시 수정 우선순위 TOP 10 (다음 전투 수정 세션용 실행 표)

| 순위 | 등급 | 파일명 | 함수명 (줄번호) | AS-IS (현재 문제) | TO-BE (정확한 수정안) |
| :---: | :---: | :--- | :--- | :--- | :--- |
| **1** | **P0** | `fighter_base.gd` | `try_aim_weak` (`2758~2812`), `try_aim_strong` (`2850~2904`), `try_special_skill` (`2949~3213`), `_start_guard_counter` (`2557`), `_perform_line_pierce` (`4847`), `on_attack_landed` (`4951~4959`) | 모든 MP 소모 기술(`Z+C`, `Z+X`, `XC`, 반격)이 `is_strong_mp: false`로 박혀 있고 `_perform_line_pierce`는 `true` 하드코딩, 다단히트마다 매 타수 MP가 차서 **필살기가 MP 흑자(무한동력)를 만듦** | 1) Move 딕셔너리에 `"gains_mp": bool` (기본기만 `true`, MP 소모기/반격/디꾹은 `false`) 및 기술당 1회 수급 플래그(`_mp_gained_this_move`) 도입<br>2) `_perform_line_pierce` 하드코딩 `true` 제거하고 `_active_move` 플래그 전달<br>3) `receive_hit`에 피격 시 MP `+2.5` (가드 `+1.5`) 추가 |
| **2** | **P0** | `player.gd`, `remote_player.gd` | `_unhandled_input` (`94~142, 224~242`), `_dispatch_remote_action` (`103~124`) | `Z+XC` 입력 시 `X`와 `C`의 1프레임 시차 때문에 `Z+X`(16 MP) 또는 `Z+C`(12 MP)가 먼저 발동·차감된 뒤 `XC_GUARD_GRACE`로 캔슬되며 `try_special_skill`(25 MP)이 중복 차감(**최대 41 MP 증발**, MP 25~40일 땐 **돈만 잃고 먹통**) | 1) `X`/`C` 단타 입력 시 **35ms(2프레임) Chord 디바운스**(`_xc_pending_key`, `_xc_pending_timer`) 적용: 대기 중 상대 키가 들어오면 단 한 번만 `GUARD` 또는 `try_special_skill()` 발동(선행 MP 차감·스택 오염·아이템 오줍 원천 제거)<br>2) `try_special_skill` **MP 체크를 state 캔슬보다 선행** |
| **3** | **P0** | `fighter_base.gd` | `receive_hit` (`5001~5006, 5075~5076, 5134~5136`), `_process_state` (`1929~1936`) | 다운(`DOWNED`) 상태 적을 1타 치면(`is_down_hit`) `State.STUNNED`로 `vy=5.8` 띄워 **풀콤보 재건져올리기**가 가능하고, 착지 시 다시 `DOWNED`로 들어가며 **`_down_otg_used = false`로 리셋돼 무한 땅긁 루프 성립** | 1) `is_down_hit` 피격 시 착지/종료 후 **즉시 `wakeup_invincible_timer = 0.6` 부여** 또는 `_down_otg_used`가 기상(`_begin_wakeup`) 시점까지 유지되도록 `1936줄`의 `_down_otg_used = false` 조건을 `if not _down_hit_recovery:`로 보호<br>2) `is_down_hit` 이후 `STUNNED` 중 추가 공중 콤보 불가(`wakeup_invincible_timer` 즉시 개시) |
| **4** | **P0** | `fighter_base.gd` | `try_jump` (`2088~2099`) | `(state == State.STUNNED and _pending_knockdown and global_position.y < 1.2 and velocity.y < 0.0)` 조건에 바닥 체크가 없어 **절벽 밖 추락 중에도 `V`/`Space`로 허공 낙법 에어점프(번지 탈출 치트) 가능**, `_pending_ground_bounce`/`_ground_bounce_done` 미초기화 | 1) `State.STUNNED` 사전 낙법 시 **하방 `0.65m` 레이캐스트(`mask = 1`)로 바닥 존재 필수 확인** (허공 낙법 차단)<br>2) 낙법 발동 시 `_pending_ground_bounce = false`, `_ground_bounce_done = false`, `_is_guard_crushed = false` 함께 리셋 |
| **5** | **P0** | `player.gd` | `_unhandled_input` (`95~100`) | 온라인 클라이언트(`net_client_puppet`)에서 `global_position.y > 0.35`를 공중 판정으로 써서 **플랫폼(`y=2.0~3.2`) 위에서 `X+C` 가드를 누르면 필살기(`special`) 패킷이 나가 가드 불능** | `global_position.y > 0.35` 조건을 `not is_on_floor()` (또는 클라이언트 측 바닥 레이캐스트 체크 + `absf(velocity.y) > 0.25`)로 교체 |
| **6** | **P0** | `fighter_base.gd` | `_handle_active_frames` (`4025~4030, 4146~4156, 4352~4360, 4459~4463, 4533~4536`) | 비뢰신·샴블즈·야타·데스마크·라스트브레스 5종의 **배후 텔레포트가 지형/절벽 검사 없이 `global_position`을 직접 대입해 절벽 밖으로 자살 링아웃** 및 벽 관통 발생 | 공용 헬퍼 `_find_safe_blink_pos(target, behind_dist)` 신설: 하방 바닥 레이캐스트 및 장애물 레이캐스트로 바닥 없는 절벽 끝이면 **타겟 정면(스테이지 안쪽)**으로 보정, 타겟 없을 때 벽/절벽 통과 금지 |
| **7** | **P0** | `fighter_base.gd` | `receive_hit` (`5023~5029`), `projectile.gd` (`180, 209`) | 전면 180° 가드 방향을 타격/투사체 진입 방향(`kb_dir`)이 아니라 **`attacker.global_position`으로만 판정해 정면 투사체가 백어택으로 뚫리고 등 뒤 폭발이 막힘** | `receive_hit`에서 투사체/장판 타격 시 `attacker.global_position` 대신 **`-flat_dir` (실제 넉백 진입 역방향)** 기준으로 `facing_dir.dot(...) >= -0.05` 판정 (`is_ranged_or_aoe` 파라미터 추가) |
| **8** | **P0/P1** | `fighter_base.gd` | `try_weak_attack` (`2238~2254`), `_find_nearest_field_item` (`5289~5302`), `item_spawner.gd` (`32~43`), `field_item.gd` | 1) **아이템 줍기(`C`)가 콤보·추격·대시·공중 공격보다 우선**해 교전 중 강제 줍기/콤보 끊김<br>2) `BOMB` 보유 시 `C` 평타 봉인<br>3) `ROOFTOP_RING` 스폰 높이 `y=2.5`로 덱/기둥(`y=2.7~3.5`) 내부 매립 & 수명(TTL) 없어 3개 고착 | 1) 아이템 줍기는 `is_on_floor() and state in [IDLE, MOVE] and _combo_step == 0 and _chase_window_timer <= 0.0`일 때만 허용<br>2) `BOMB`은 `X`로만 던지고 `C`는 평타 허용(또는 겟앰식 픽업 분리)<br>3) `item_spawner` 스폰 높이 `y = 6.5` 상향 + `FieldItem` 25s 수명(TTL) 추가 |
| **9** | **P1** | `fighter_base.gd`, `character_style_data.gd` | `try_aim_weak` (`2726`), `try_aim_strong` (`2818`), `try_special_skill` (`2910, 2918, 2930`), `_dispatch_buffered_input` (`3552`), `_begin_attack_state` (`3282~3330`), `update_aim_lock_on` (`2632~2681`) | 1) `Z+X`(16 MP, 가브+광역)가 `Z+XC`(25 MP)보다 고효율 + 부족 시 `try_special_skill` 침묵 불발<br>2) **`D+C → D+XC` 캔슬과 `BRAKE` 직후 `Z+XC`의 `was_dashing` 판정 꼬임**<br>3) 예고 장판(`tele_pos`)과 타격 좌표 불일치 + `STUNNED`/`CHARGING` 중 `Z` 록온 + `State.AIMING` 점프 불가 | 1) MP 테이블 재편: `Z+C(10~14) < Z+X(18~22) < D/V+XC(22~25) < Z+XC(28~35)`, 부족 시 일관된 불발/폴백<br>2) `D+C` 캔슬 시 `State.DASH` 유지, `BRAKE` 중엔 지상 `Z+XC` 처리<br>3) `_locked_aim_point` 1회 스냅샷 고정, `try_jump`에 `AIMING` 추가, `STUNNED`/`CHARGING` 중 록온 비활성 |
| **10** | **P1** | `fighter_base.gd`, `character_style_data.gd`, `camera_rig.gd` | `get_speed_mult` (`219`), `try_jump` (`2116`), `_perform_aoe_at` (`4849`), `_process_chase_dash` (`3398`), `receive_hit` (`5065~5074`), `KNOCKBACK_FRICTION` (`65`), `_clamped_focus` (`camera_rig.gd:205`) | 1) `SPD`/`JMP` 스탯 미적용<br>2) 에스퍼 `x_chase == []` 추격 멈춤 & `_perform_aoe_at`의 `opens_chase` 누락<br>3) **`GLOBAL_KB_HORIZ_SCALE=0.58` + 마찰 `36.0`**으로 `STANDARD_PUSH_KB`가 `0.23m`만 밀려 번지 실종 + 카메라 `-2.0m` 클램프로 추락 연출 컷 | 1) `get_speed_mult`와 `try_jump`에 `effective_stats`의 `spd`/`jmp` 반영<br>2) 에스퍼 `x_chase`에 추격기 추가 & `_perform_aoe_at`에 `opens_chase` 파라미터 지원<br>3) 마찰 `24.0~26.0` 완화, `GLOBAL_KB_HORIZ_SCALE` 상향(`0.75~0.82`), 벽바운스 임계 `7.8 → 11.5`, 카메라 Y 클램프 `-7.5m` 확장 |

---

### 보조 수정 권고 (P2 밸런스 & 완성도 항목)

| 항목 | 위치 | 문제점 | 수정 제안 |
| :--- | :--- | :--- | :--- |
| **연습장 진짜 무한 MP** | `fighter_base.gd:1287, 1563-1566` | 초당 +45 재생 방식이라 연타 시 MP 0 도달 | `training_infinite_mp`일 때 소모 자체 스킵 및 리셋 시 `mp = max_mp` |
| **HUD `"25 MAX"` 버그** | `ui.gd:863-864` | MP 25 이상이면 `"25 MAX"` 출력 | `mp >= max_mp`일 때만 `"MAX"`, `sp_ready`는 색상 또는 `"READY"` 구분 |
| **잡기(`F`) 헛손질 페널티** | `fighter_base.gd:2129-2156` | 실패 시 후딜 0ms라 연타 가능 | 사거리 `1.7m` 축소 및 헛잡기 짧은 모션(`0.24s`) 추가 |
| **가드 반격 키 & 가브 하향** | `fighter_base.gd:2540-2569, 4657` | `X+C` 유지 중 `C`/`X` 재입력 불편 + 360도 가브 | 가드 중 `Z` 원버튼 반격 병행, `breaks_guard: false` 하향 |
| **가드 크러시 후 연속 크러시** | `fighter_base.gd:2121, 5402` | `guard_hp > 0.0`만 되면 가드 가능해 1 회복 후 즉시 재파괴 | 재가드 가능 하한선 `guard_hp >= 20.0` 설정 |
| **디꾹(`X` 홀드) 입력 지연** | `player.gd:236-242` | 일반 `X` 단타도 키 뗄 때까지 발동 지연 | `0.12s` 이내 릴리즈 즉시 `x1`, 이후 `CHARGING` 승격 + `input_blocked` 시 취소 |
| **공중 `air_c` 착지 캔슬** | `fighter_base.gd:3410-3544` | 저공 `V+C` 후 착지해도 지상에서 공중 후딜 소모 | `air_c`/`cyber_rain` 착지 시 `0.06s` 착지 경직 후 `IDLE` 전환 |
| **검사 `c4` 고유 띄우기 보존** | `fighter_base.gd:2395-2398` | 플래그십 장착 시 검사의 4타 띄우기(`c4`)가 강제 다운기로 변질 | `c_list.size() == 4`일 때 원래 `opens_chase == true`인 띄우기(`c4`)는 보존 |
| **데드코드 & 기술표 정리** | `player.gd:8, 16-17`, `fighter_base.gd:163, 2584`, `ui_shonen_theme.gd:348-455` | `Z_TAP_SPECIAL_MAX`, `_find_magnet_target` 등 미사용 변수 및 기술표 4종 오기재 | 데드코드 제거(`D+Z`/`Air+Z` 구현 결정 후) 및 사이버/해머/제드/카이도우 기술표 텍스트 일치화 |
