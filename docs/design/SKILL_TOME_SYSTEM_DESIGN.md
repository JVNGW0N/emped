# HeroCraft 기술서(Skill Tome) 장착 & PVE→PVP 파밍 루프 마스터 설계서 (`SKILL_TOME_SYSTEM_DESIGN.md`)

> **스튜디오 / 타이틀:** BioForge 스튜디오 · **HeroCraft** *(내부 코드베이스: `emped`)*  
> **작성 부서:** `#13 기획·인큐베이터` + `#2 PVE 루프` 설계 리드  
> **기준 지시:** `2026-12-03 16:08 KST` 대표단 기획 지시 *(맨몸 Base vs 기술서 Skill Tome & PVE→PVP 파밍 루프)*  
> **상태:** **Wave 28E 마스터 설계 완료 → Wave 29 (`07:30`) 파일럿 구현 인계 대기**  
> **연계 기준 문서:**  
> - [`docs/combat/DEFENDER_AGENCY_AND_SCALING_SPEC.md`](../combat/DEFENDER_AGENCY_AND_SCALING_SPEC.md) *(피격 MP 재생 `+3.5` · `VV` 능동 탈출 `28 MP` · 12단/중력/넉백 보정 · 1콤보 하드캡 `28/35/42`)*  
> - [`docs/combat/COMBO_EXTENSION_DESIGN.md`](../combat/COMBO_EXTENSION_DESIGN.md) *(`MAX_COMBO_EXTENSIONS = 1` · 3체형 연장 절제 원칙)*  
> - [`docs/pve/CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md`](../pve/CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md) *(6박자 챌린지 · 거대 보스 스태거/카운터 브레이크 · 2인 서울 협동)*  
> - [`docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md`](../COMBAT_MOTION_HIT_REACTION_REVIEW.md) *(공격·피격 인과 계약 · 공중 무릎꿇기 금지)*  
> - [`docs/vfx/VFX_ANIME_GRADE.md`](../vfx/VFX_ANIME_GRADE.md) *(애니 A등급 VFX 전용 규칙)*  
> - **연계 코드(읽기 기준):** [`scripts/skill_registry.gd`](../../scripts/skill_registry.gd) · [`scripts/body_morph_data.gd`](../../scripts/body_morph_data.gd) · [`scripts/jungwon_combo_profile.gd`](../../scripts/jungwon_combo_profile.gd) · [`scripts/fighter_base.gd`](../../scripts/fighter_base.gd) · [`scripts/pve_manager.gd`](../../scripts/pve_manager.gd) · [`scripts/progression_manager.gd`](../../scripts/progression_manager.gd) · [`scripts/projectile.gd`](../../scripts/projectile.gd)

---

## 1. 비전공 공동대표용 1페이지 요약 — "왜 PVE를 돌아야 하는가?"

### 1.1 한 줄 핵심 철학 (`HeroCraft by BioForge`)

> **"맨몸 체술은 기름값(`0 MP`) 안 드는 수동 기어 스포츠카, 기술서는 PVE 던전에서 직접 캐 오는 커스텀 튜닝 파츠!"**

지금까지 대전 액션 게임이 망가지는 가장 흔한 두 가지 함정은 **① PVE를 돌 이유가 없어서 혼자 할 때 심심하거나**, **② 반대로 PVE/상점에서 스펙을 돈으로 팔아 PVP가 현질 싸움(P2W)이 되는 것**입니다. **HeroCraft**는 이 두 함정을 단칼에 끊어내는 **완전 분리형 메타 루프**를 채택합니다.

1. **상점(BM)은 100% '승리/도발 비틱 이모션 랜덤박스'만!**
   - 장비 강화 판매 `0%`, 공격력/체력 스탯 과금 `0%`, **기술서·페이지 현질 판매 `0%`**.
   - 돈으로는 오직 *"이겼을 때 상대 약 올리는 꿀잼 승리 세리머니·도발 비틱 이모션"*만 뽑습니다. 실전 성능은 **단 1%도 돈으로 살 수 없습니다.**
2. **실전 '기술서(Skill Tome)'는 오직 PVE 챌린지·보스 레이드 파밍으로만 획득!**
   - PVP에서 싸우다가 느낀 **내 플레이의 약점이나 상대 카운터 욕구**가 그대로 PVE 파밍 동기가 됩니다.
   - 예) *"공중 콤보 넣다가 자꾸 손이 꼬이네 → **바람의 기술서** 캐러 질풍 챌린지 돌자!"*
   - 예) *"상대 뚱이 대시 압박이 너무 무섭네 → **서리의 기술서** 캐서 얼음 장판으로 발목을 묶자!"*
   - 예) *"다 때려놓고 마무리 딜이 살짝 모자라 역전당하네 → **폭풍의 기술서** 캐서 장외 홈런으로 끝내자!"*
3. **기술서는 '무조건 상위호환'이 아니라 'MP를 태우는 전략적 선택지'!**
   - **맨몸(Base):** MP 소모 **`0`** + 선후딜이 `1~4프레임` 더 빠름 → 피지컬 고수는 맨몸으로 MP를 100% 아껴 **위기 탈출(`VV`, `28 MP`)과 가드 반격(`12 MP`)**에 몰빵할 수 있습니다.
   - **기술서(Skill Tome):** 명확한 **`MP(14~32)`** 를 태우는 대신, **자동 추격(콤보 난이도 완화) · 얼음 둔화/MP 연소(접근 차단) · 광역 장외 홈런(킬 결정력)**을 얻습니다.
   - **믹스 매치 자유도:** 3개 슬롯 중 **"기술 1은 맨몸(`0 MP`), 기술 2는 서리, 기술 3은 폭풍"**처럼 내 손과 상대 체형에 맞춰 자유롭게 조합합니다!

### 1.2 HeroCraft PVE ↔ PVP 선순환 메타 루프

```mermaid
flowchart LR
    PVP["PVP 대전 (1:1 / 2:2 / 난투 · 공정 1.0x 실력전)"] -->|"약점/카운터 체감 (콤보 꼬임 · 뚱이 압박 · 막타 부족)"| PVE["PVE 챌린지 · 거대 보스 레이드 (바람 / 빙결 / 폭풍)"]
    PVE -->|"완본 직드롭 (천장 6회) + 페이지 10장 확정 제작"| TOME["기술서 획득 (현질 0% · 바람 / 서리 / 폭풍)"]
    TOME -->|"로비·대기방 3체형 슬롯 스왑 (날렵이 / 평범이 / 뚱이)"| PVP
    PVP -.->|"승리 도파민 & 자랑 욕구"| SHOP["상점: 100% 비틱 이모션 랜덤박스 전용 (전투력 0%)"]
```

### 1.3 30초 만에 보는 3대 슬롯 × 시드 기술서 3종 비교

| 슬롯 | 조작 키 | 맨몸 (Base · `0 MP`) | 시드 기술서 (Skill Tome · `MP` 소모) | 플레이어가 체감하는 파밍 동기 (실전 고민 → 해법) |
| :--- | :---: | :--- | :--- | :--- |
| **기술 1**<br>콤보 시동·연장 | `Z+X`<br>`D+XC` | **오버 훅 / 슬라이딩 어퍼**<br>직접 대시·점프(`V`) 추격 필요 | **`바람의 기술서`** (`18~20 MP`)<br>더 높게 띄움 + **적중 즉시 자동 추격(지상·공중)** | *"손이 꼬여서 콤보를 자꾸 놓쳐요"*<br>→ 자동 추격으로 안정적 콤보 입문! *(연장 1회 상한 엄수)* |
| **기술 2**<br>견제·변수 창출 | `Z+C`<br>`V+XC` | **돌멩이 던지기 / 발구르기**<br>짧은 리치·순수 예측 견제 | **`서리의 기술서`** (`14~16 MP`)<br>**얼음덩어리 투척 + 광역 둔화 장판(`-35%`) + 적 MP `-8` 연소** | *"뚱이 대시 압박이 너무 거세요"*<br>→ 서리 장판으로 진입 차단 + 상대 `VV` 탈출 MP 견제! |
| **기술 3**<br>한 방·뼈대 보강 | `Z+XC` | **근접 필살 난무 체술**<br>짧은 사거리(`1.95m`)·딜캐치 전용 | **`폭풍의 기술서`** (`32 MP`)<br>**2배 광역 타격(`3.85m`) + 압도적 장외 넉백 홈런!** | *"마무리 딜이 모자라 자꾸 역전당해요"*<br>→ 확실한 링아웃(번지) 피니시 결정력 확보! |

---

## 2. 3대 기술서 슬롯 & 시드 기술서 3종 상세 스펙표

### 2.1 기존 전투 안전망과의 100% 정합 전제

모든 맨몸 체술 및 기술서 액션은 아래 5대 기존 엔진 계약을 예외 없이 상속합니다.

| 기존 엔진 계약 | 기준 상수 (`scripts/fighter_base.gd`) | 기술서 시스템 적용 규칙 |
| :--- | :--- | :--- |
| **1콤보 연장 1회 상한** | `MAX_COMBO_EXTENSIONS := 1`<br>`_victim_combo_ext_used: bool` | 기술 1 `바람의 기술서`의 **콤보 중반 자동 추격은 단일 연장 예산 `1/1`을 소비**한다. 이미 연장(`V` 재점프·바운드·벽꽝·스크류)을 쓴 상대에게는 자동 추격이 절대 발동하지 않는다. 기술 3 `폭풍의 기술서`는 `causes_bounce = false, can_wall_splat = false`로 2중 연장을 원천 차단한다. |
| **정원 모델 (`jungwon_mp`) 호환** | `JungwonComboProfile`<br>`_victim_jw_bounce_count` | `jungwon_mp` 활성 시에도 `base_unarmed`(`0 MP`)는 평타 완결 축을 지키고, 기술서(`MP` 소비)는 MP 확장 축으로 깔끔히 통합된다. 평범이 2차 바운드(총 2회, 3차 금지)·날렵이 2차 `V` 재점프(총 1회) 상한을 초과하는 중첩 연장은 금지한다. |
| **`VV` 능동 탈출 안전망** | `HIT_TAKEN_MP_GAIN := 3.5`<br>`COMBO_ESCAPE_MP_COST := 28.0`<br>`COMBO_ESCAPE_MIN_HITS := 3`<br>`COMBO_ESCAPE_COOLDOWN := 8.0` | 기술서 피격 시에도 피격자는 스윙당 `+3.5 MP`(다단히트 캐스트당 `5.5 MP` 캡)를 정상 수급한다. `바람` 추격 중 3히트+ 도달 시 `VV` 백덤블링 탈출 가능. **`VV` 탈출 성공 시 `서리` 둔화(`slow_timer`) 즉시 해제!** |
| **12단/중력/넉백 보정 & 데미지 하드캡** | `COMBO_DAMAGE_PRORATION` (12단)<br>`NO_MP: 28.0` / `WITH_MP: 35.0` / `WITH_ULT: 42.0` | 맨몸 3슬롯(`0 MP`)은 **`Tier 1 (28.0)`**, `바람/서리` 포함 시 **`Tier 2 (35.0)`**, `폭풍(Z+XC)` 포함 시 **`Tier 3 (42.0)`** 하드캡을 자동 적용한다. |
| **모션·피격 인과 & 애니 A등급 VFX** | `COMBAT_MOTION_HIT_REACTION_REVIEW.md`<br>`VFX_ANIME_GRADE.md` | 모든 액션에 `hit_zone`, `contact_limb`, `emit_socket`, `ground_reaction`, `air_reaction`을 명시한다. **공중 상대에게 지상 `kneel` 절대 금지**, C등급 뿌연 글로우/바퀴살 링 금지, UI/팝업 텍스트는 **`NanumGothic-Regular.ttf` 순수 한글/ASCII**만 사용한다(한자·이모지 `0`건). |

---

### 2.2 기술 1 (`slot_1` · `Z+X` [`a_b`] / `D+XC` [`d_x`]) — 콤보 시동 및 연장

#### A. 맨몸 (`base_unarmed`) vs `바람의 기술서` (`tome_wind`) 프레임·물리 비교표

> *프레임 표기는 60fps 기준(`1f ≈ 0.0167s`). 실전 타이밍은 `ATTACK_TEMPO_SCALE` 및 체형 `atk_speed_mult` 보정 전 기준 원수치(raw seconds)이다.*

| 항목 | 맨몸 `Z+X` (`a_b`)<br>**오버 훅** | 맨몸 `D+XC` (`d_x`)<br>**슬라이딩 어퍼** | **`바람의 기술서`** `Z+X` (`a_b`)<br>**질풍 승천 어퍼** | **`바람의 기술서`** `D+XC` (`d_x`)<br>**질풍 슬라이딩 돌풍** |
| :--- | :---: | :---: | :---: | :---: |
| **내부 `move_id`** | `tome_base_over_hook` | `tome_base_sliding_upper` | `tome_wind_gale_upper` | `tome_wind_slide_cyclone` |
| **MP 소모 (`mp_cost`)** | **`0.0 MP`** *(쿨 `1.2s`)* | **`0.0 MP`** *(쿨 `1.2s`)* | **`18.0 MP`** | **`20.0 MP`** |
| **데미지 (`damage`)** | `4.4` *(Tier 1: 28 캡)* | `4.0` *(Tier 1: 28 캡)* | `4.8` *(Tier 2: 35 캡)* | `5.0` *(Tier 2: 35 캡)* |
| **선딜 / 지속 / 후딜** | **`0.085s (5f)`** / `0.14s` / **`0.24s (14f)`** | **`0.072s (4f)`** / `0.16s` / **`0.25s (15f)`** | `0.100s (6f)` / `0.18s` / `0.29s (17f)` | `0.088s (5f)` / `0.20s` / `0.30s (18f)` |
| **전진 스텝 (`step_in_impulse`)** | `6.2` | `12.8` | `7.6` | `14.4` |
| **판정 반경 (`radius`)** | `2.05m` | `2.10m` | **`2.35m`** *(+15%)* | **`2.45m`** *(+17%)* |
| **넉백 (`kb_horiz` / `kb_vert`)** | `0.45` / `10.6` *(중각 띄움)* | `0.40` / `11.2` *(중각 띄움)* | `0.35` / **`13.6`** *(+28% 고각!)* | `0.38` / **`13.8`** *(+23% 고각!)* |
| **히트 경직 (`hitstun`)** | `1.08s` | `1.12s` | **`1.32s`** | **`1.34s`** |
| **추격 방식 (`auto_chase_on_hit`)** | **`false`** *(유저 수동 `V`/대시 필수)* | **`false`** *(유저 수동 `V`/대시 필수)* | **`true` (적중 즉시 자동 추격!)** | **`true` (적중 즉시 자동 추격!)** |
| **가드 파쇄 / 슈아** | `false` / `false` | `false` / `false` | `false` / `false` | `false` / `false` |
| **연장기 판정 (`combo_ext_type`)** | `""` *(연장 미소모)* | `""` *(연장 미소모)* | 시동(`h<=2`): `""` / **중반(`h>=3`): `"tome_wind_chase"` (`1/1` 소모!)** | 시동(`h<=2`): `""` / **중반(`h>=3`): `"tome_wind_chase"` (`1/1` 소모!)** |
| **접촉 부위 / 반응 계약** | `right_hand` · `launcher`<br>지상/공중: `launch` | `right_hand` · `launcher`<br>지상/공중: `launch` | `right_hand` · `launcher`<br>지상/공중: `launch` | `right_hand` · `launcher`<br>지상/공중: `launch` |
| **A등급 VFX 구성** | 짧은 백색 스미어 호 + 발밑 흙먼지 | 슬라이딩 흙먼지 + 상향 호 | 에메랄드-시안 나선 바람 호(`spawn_slash_arc_exact`) + 타격 별 + 추격 궤적선 | 지면 회오리 먼지 + 상승 나선 호 + 추격 궤적선 |

#### B. `바람의 기술서` 자동 추격 (`auto_chase_on_hit`) 정밀 작동 계약
1. **발동 조건 (6중 검증):**
   - ① 비가드 실타격 적중(`not _last_hit_was_guarded`, **가드 시 절대 미발동** — 상대가 가드 반격할 수 있음!).
   - ② 피해자 생존 및 정상 상태(`not target.is_dead_or_respawning`, `not target.is_invincible()`).
   - ③ **연장 상한 검사:**
     - **시동 모드 (`target._victim_combo_hits <= 2` AND `not target._victim_combo_ext_used`):** 뉴트럴이나 `C1→Z+X` 시동으로 띄운 경우 → 연장 예산(`0/1`)을 소비하지 않고 **1차 공중 추격(수동 `V` 점프 대행)**만 자동 수행!
     - **중반 연장 모드 (`target._victim_combo_hits >= 3`):** 이미 콤보가 진행 중일 때 `바람의 기술서`로 다시 높게 띄워 추격하는 경우 → **`target._victim_combo_ext_used == false`일 때만** 자동 추격을 허용하고 즉시 `target._victim_combo_ext_used = true`, `target._victim_combo_ext_kind = "tome_wind_chase"`로 단일 연장 예산을 소모!
     - **예산 소진 시 (`target._victim_combo_ext_used == true`):** 자동 추격은 **`false`로 차단**되며, 기술 자체는 일반 고각 타격 + `causes_knockdown = true`로 콤보를 깔끔히 마감!
   - ④ **낭떠러지 자살 추격 방지:** 타겟이 스테이지 외곽 심연(`target.global_position.y < -0.5` AND `not target._has_ground_below(3.0)`)이면 자동 추격을 중단하고 공격자를 안전 지대에 유지.
   - ⑤ **추격 궤적 및 도착 후 제어권:** 히트스톱(`0.095s`) 종료 즉시 `State.CHASE_DASH` 진입 → `28.0 m/s` 속도로 적 전방 `1.05m`, 고도 `maxf(target.global_position.y - 0.15, 1.2)` 지점 도달(`<= 0.24s` 타임아웃) → 도달 즉시 공격 강제가 아닌 **`State.IDLE` (공중 체공 쿠션 `vy = 3.2 m/s`)**로 전환해 유저가 자유롭게 공중 `C·C·X` 또는 착지 후속타를 누르게 함!
2. **3체형별 자동 추격 연동 특성:**
   - **날렵이 (`body_agile`):** 시동 자동 추격 후 곧장 `air_c1 → air_c2 → air_x_bridge → air_c3 → V(연장 1/1) → air_c_ext1 → air_c_ext2` 정석 공중 콤보로 부드럽게 진입(단, 중반 연장으로 바람 추격을 썼다면 `V` 재점프는 `1/1` 소진으로 비활성).
   - **평범이 (`body_balanced`):** 시동 자동 추격 후 공중 `air_c` 1타 → 착지 `C1→C2→C3→C4(바운드 1/1)→C1→C2→X`로 직결. `jungwon_mp`에서는 `D+XC` 시동 추격과 2차 바운드가 **총 연장 예산 내에서 충돌 없이** 동작하도록 §3.2 우선순위 규칙을 적용.
   - **뚱이 (`body_heavy`):** 평소 공중 추격이 느린 뚱이도 `바람` 자동 추격으로 공중 `air_x(바디프레스 땅찍)` 또는 `air_c`를 꽂는 **고속 공중 강습 뚱이** 빌드 개방!

---

### 2.3 기술 2 (`slot_2` · `Z+C` [`a_s`] / `V+XC` [`j_x`]) — 견제 및 변수 창출

#### A. 맨몸 (`base_unarmed`) vs `서리의 기술서` (`tome_frost`) 프레임·물리·유틸 비교표

| 항목 | 맨몸 `Z+C` (`a_s`)<br>**돌멩이 던지기** | 맨몸 `V+XC` (`j_x`)<br>**발구르기 급강하** | **`서리의 기술서`** `Z+C` (`a_s`)<br>**얼음덩어리 던지기** | **`서리의 기술서`** `V+XC` (`j_x`)<br>**서리 파편 낙하** |
| :--- | :---: | :---: | :---: | :---: |
| **내부 `move_id`** | `tome_base_stone_toss` | `tome_base_stomp_drop` | `tome_frost_ice_chunk` | `tome_frost_hail_drop` |
| **MP 소모 (`mp_cost`)** | **`0.0 MP`** *(쿨 `1.4s`)* | **`0.0 MP`** *(쿨 `1.4s`)* | **`14.0 MP`** | **`16.0 MP`** |
| **데미지 (`damage`)** | `2.6` *(Tier 1)* | `3.8` *(Tier 1)* | `4.0` *(Tier 2)* | `4.6` *(Tier 2)* |
| **선딜 / 지속 / 후딜** | **`0.095s (6f)`** / `0.14s` / **`0.22s (13f)`** | **`0.090s (5f)`** / `0.38s` / **`0.26s (16f)`** | `0.115s (7f)` / `0.16s` / `0.28s (17f)` | `0.105s (6f)` / `0.22s` / `0.28s (17f)` |
| **투사체 / 판정 스펙** | 포물선 투척 (`14.5 m/s`, `g=12.0`)<br>사거리 **`6.8m`** · 반경 `0.55m` · `homing=0.0` | 수직 착지 발구르기<br>반경 **`2.15m`** | 얼음덩어리 투척 (`13.8 m/s`, `g=6.5`)<br>사거리 **`9.8m`** · 반경 `0.78m` · `homing=0.0` | 공중 `45°` 사선 하방 투척 + 후방 반동 `2.6 m/s`<br>사거리 **`7.2m`** · 착탄 반경 `1.8m` |
| **넉백 (`kb_horiz` / `kb_vert`)** | `2.2` / `0.0` | `4.8` / `1.5` | `3.4` / `0.8` | `4.2` / `1.2` |
| **히트 경직 (`hitstun`)** | `0.36s` | `0.52s` | `0.54s` | `0.58s` |
| **광역 둔화 장판 (`frost_zone`)** | 없음 | 없음 | **착탄점 반경 `2.8m` · 지속 `3.0s`**<br>장판 위 적 **`SLOW -35%` (`mult=0.65`, `2.2s`)** | **착탄점 반경 `2.8m` · 지속 `3.0s`**<br>장판 위 적 **`SLOW -35%` (`mult=0.65`, `2.2s`)** |
| **적 MP 연소 (`mp_burn`)** | `0.0` | `0.0` | **비가드 적중 시 `-8.0 MP` 연소!**<br>*(가드 시 `0`, 1콤보당 최대 1회!)* | **비가드 적중 시 `-8.0 MP` 연소!**<br>*(가드 시 `0`, 1콤보당 최대 1회!)* |
| **완전 빙결 (`freeze`) 여부** | `false` | `false` | **`false` (완전 빙결 없음! 순수 둔화+연소)** | **`false` (완전 빙결 없음! 순수 둔화+연소)** |
| **가드 파쇄 / 다운** | `false` / `false` | `false` / `false` | `false` / `false` | `false` / `false` |
| **접촉 부위 / 반응 계약** | `right_hand` · `head`<br>지상: `light` / 공중: `air_hit` | `right_foot` · `low`<br>지상: `low_stagger` / 공중: `air_hit` | `right_hand` · `body`<br>지상: `body_crumple` / 공중: `air_hit` | `right_hand` · `body`<br>지상: `body_crumple` / 공중: `air_hit` |
| **A등급 VFX 구성** | 소형 회색 암석 투사체 + 흙파편 | 바닥 2단 하드 셀 흙먼지 | 각진 빙결정 덩어리(`ICE_SPEAR` 커스텀 메시) + 빙결 파편 별 + 선명한 육각 서리 바닥 링 | 공중 빙결정 낙하선 + 착탄 빙결 파편 + 서리 장판 |

#### B. `서리의 기술서` 대 뚱이 카운터 & 무한 둔화 방지 규칙
1. **뚱이 대시 압박 카운터 원리:**
   - `body_heavy`(뚱이)는 기본 `speed_mult = 0.85`, `dash_speed = 11.4`로 슈아 태클(`d_x`)과 `X` 홀드 홈런으로 압박합니다.
   - 상대가 뚱이 앞 `4~7m` 지점에 `얼음덩어리`를 던져 **`2.8m` 서리 장판**을 깔면, 장판을 밟은 뚱이의 이동속도가 **`0.85 × 0.65 = 0.55×`** 로 눈에 띄게 둔화되어 대시 진입 각이 무너지고, 직격 시 **`-8.0 MP`** 연소로 뚱이의 `XC` 잡기(`22 MP`)나 `VV` 탈출(`28 MP`) 타이밍까지 한 박자 늦출 수 있습니다!
2. **억까 차단 4중 안전장치:**
   - **완전 빙결(`FREEZE`) 0%:** 아오키지식 빙결 정지 대신 오직 이동·대시 속도 `-35%` 둔화(`slow_mult = 0.65`, 하한 `0.62` 절대 준수)만 적용하므로 가드·공격·점프·`VV` 탈출 조작권은 100% 유지됩니다.
   - **둔화 면역 `4.5s` (`_slow_immunity_timer`):** 둔화가 한 번 풀린 대상은 **`4.5초`간 서리 장판 둔화 완전 면역** → 무한 슬로우 늪 원천 차단!
   - **장판 동시 1개 캡:** 플레이어 1명이 맵에 깔 수 있는 서리 장판은 **최대 1개** (새로 던지면 기존 장판 즉시 소멸 → WebGL2 드로우콜 & 시인성 보호).
   - **`VV` 탈출 즉시 정화:** 피격자가 `VV` 능동 탈출을 발동하면 `slow_timer = 0.0`으로 둔화가 즉시 해제됩니다.

---

### 2.4 기술 3 (`slot_3` · `Z+XC` [`a_x`]) — 묵직한 한 방 & 뼈대 보강

#### A. 맨몸 (`base_unarmed`) vs `폭풍의 기술서` (`tome_storm`) 프레임·물리·넉백 비교표

| 항목 | 맨몸 `Z+XC` (`a_x`)<br>**근접 필살 난무 체술** | **`폭풍의 기술서`** `Z+XC` (`a_x`)<br>**폭풍의 대홈런 일격!** |
| :--- | :---: | :---: |
| **내부 `move_id`** | `tome_base_flurry_punish` | `tome_storm_tempest_homerun` |
| **MP 소모 (`mp_cost`)** | **`0.0 MP`** *(쿨 `4.5s`)* | **`32.0 MP`** |
| **데미지 (`damage`)** | `8.4` (`4연타`: `1.6+1.8+2.0+3.0`)<br>*(Tier 1: `28.0` 캡)* | **`13.5`** (`2단`: `3.5` 돌풍 흡인 + `10.0` 홈런 강타!)<br>*(Tier 3: `42.0` 캡 · `is_ultimate_move: true`)* |
| **선딜 / 지속 / 후딜** | **`0.140s (8f)`** / `0.42s (25f)` / `0.40s (24f)` | `0.185s (11f)` *(명확한 텔레그래프!)* / `0.24s (14f)` / **`0.42s (25f)`** *(헛침 대형 빈틈!)* |
| **전진 스텝 (`step_in_impulse`)** | `4.6` | `6.8` |
| **판정 반경 (`radius`)** | **`1.95m`** *(초근접 딜캐치 전용)* | **`3.85m`** *(맨몸 대비 약 **2.0배 광역 폭풍!** · 전방 `210°` + 주변 소용돌이)* |
| **넉백 (`kb_horiz` / `kb_vert`)** | `8.6` / `4.2` *(일반 다운)* | **`23.5`** *(뚱이체형 기본 가중치 적용 시 상한 `25.5` 캡)* / **`7.8`** *(압도적 장외 홈런!)* |
| **히트 경직 (`hitstun`)** | `0.86s` | **`1.14s`** |
| **가드 파쇄 (`breaks_guard`)** | `false` *(가드 시 반격 위험)* | **`true`** *(선딜 `11f` 보고 점프·측면 대시 회피로 파훼!)* |
| **슈퍼아머 (`hyper_armor`)** | `false` | **Active 구간 한정 `true`** *(선딜 `11f` 중엔 카운터로 끊기 가능!)* |
| **연장/바운드/벽꽝 여부** | `causes_knockdown: true`<br>`causes_bounce: false`, `can_wall_splat: false` | **`causes_knockdown: true` (완전 종결 피니시!)**<br>`causes_bounce: false`, `can_wall_splat: false` |
| **접촉 부위 / 반응 계약** | 1~3타 `body_crumple`, 4타 `knockback`<br>공중: `air_hit → knockback` | 1타 흡인 `body_crumple`(`air_hit`), 2타 홈런 `knockback`<br>공중 `kneel` 절대 금지 |
| **A등급 VFX 구성** | 고속 연타 잔상 호 4연속 + 백색 타격 별 | **`trigger_impact_frame(2f)`** + 청록/황금 2중 교차 폭풍 먹선 호 + 지면 돌풍 흙먼지 + 홈런 충격 별 |

#### B. 3체형별 `폭풍의 기술서` 뼈대 보강 밸런싱
| 체형 (`body_morph_id`) | 폭풍의 기술서 미세 체형 보정 (`get_body_tome_modifiers`) | 전략적 의미 |
| :--- | :--- | :--- |
| **날렵이 (`body_agile`)** | `windup × 0.94 (10f)`, `radius: 3.65m`, `kb_horiz: 22.8`, `damage: 13.0` | 날렵이의 유일한 약점이던 **"마무리 킬 결정력 부족"**을 폭풍 홈런 1방으로 메꾸는 암살 피니시 빌드! |
| **평범이 (`body_balanced`)** | `windup × 1.00 (11f)`, `radius: 3.85m`, `kb_horiz: 23.5`, `damage: 13.5` | `C1~C4(바운드) → C1 → C2 → Z+XC(폭풍)` 정석 바운드-홈런 국룰 콤보 완성! |
| **뚱이 (`body_heavy`)** | `windup × 1.08 (12f)`, `radius: 4.10m`, `kb_horiz: 25.5 (하드캡!)`, `damage: 14.2` | 선딜이 1f 느린 대신 최대 광역 장외 파괴력! 단, **하드캡 `25.5`**로 아레나 중앙 정중앙에서의 1방 즉사 번지는 원천 방지! |

---

## 3. 데이터-드리븐 아키텍처 스키마

기존 `SkillRegistry` · `BodyMorphData` · `JungwonComboProfile` · `FighterBase` · `ProgressionManager`의 검증된 구조를 단 1줄도 깨뜨리지 않고 **데이터-드리븐 플러그인 계층**으로 얹는 아키텍처입니다.

### 3.1 신규 모듈: `scripts/skill_tome_catalog.gd` (`class_name SkillTomeCatalog`)

> **설계 원칙:** `RefCounted` 순수 정적 데이터 카탈로그(씬 의존성 `0`, Headless/WebGL2 100% 호환, 모든 UI 라벨은 `NanumGothic-Regular.ttf` 순수 한글/ASCII).

```gdscript
class_name SkillTomeCatalog
extends RefCounted

const TOME_SLOT_1 := "slot_1" # Z+X (a_b) + D+XC (d_x) : 콤보 시동·연장
const TOME_SLOT_2 := "slot_2" # Z+C (a_s) + V+XC (j_x) : 견제·변수 창출
const TOME_SLOT_3 := "slot_3" # Z+XC (a_x)             : 한 방·뼈대 보강

const TOME_SLOTS: Array[String] = [TOME_SLOT_1, TOME_SLOT_2, TOME_SLOT_3]

const ACTION_KEY_TO_TOME_SLOT := {
	"a_b": TOME_SLOT_1, # Z+X
	"d_x": TOME_SLOT_1, # D+XC
	"a_s": TOME_SLOT_2, # Z+C
	"j_x": TOME_SLOT_2, # V+XC
	"a_x": TOME_SLOT_3, # Z+XC
}

const TOME_NONE := "base_unarmed"
const TOME_WIND := "tome_wind"
const TOME_FROST := "tome_frost"
const TOME_STORM := "tome_storm"

# Net snapshot compact 1-char code ("000" .. "wfs", +5 bytes in to_net_snapshot()["tm"])
const TOME_TO_NET_CODE := {
	TOME_NONE: "0",
	TOME_WIND: "w",
	TOME_FROST: "f",
	TOME_STORM: "s",
}

const NET_CODE_TO_TOME := {
	"0": TOME_NONE,
	"w": TOME_WIND,
	"f": TOME_FROST,
	"s": TOME_STORM,
}

# Zero-P2W invariant metadata per Skill Tome
# Every real tome has "pve_only": true, "shop_purchasable": false, "craft_pages_required": 10
const TOME_CATALOG := {
	TOME_NONE: {
		"id": TOME_NONE, "slot": "any", "name": "맨몸 체술 (기본)",
		"short": "맨몸", "mp_tier": "0 MP", "pve_only": false,
		"shop_purchasable": false, "craft_pages_required": 0,
		"source_tag": "starter", "theme_color": Color(0.92, 0.84, 0.62),
		"summary": "MP 소모 0! 빠른 선후딜과 순수 피지컬(수동 추격·예측·딜캐치)로 승부",
	},
	TOME_WIND: {
		"id": TOME_WIND, "slot": TOME_SLOT_1, "name": "바람의 기술서",
		"short": "바람", "mp_tier": "18~20 MP", "pve_only": true,
		"shop_purchasable": false, "craft_pages_required": 10, "pity_hard_runs": 6,
		"source_campaigns": ["ninja_war"], "source_raids": ["raid_susanoo_itachi", "raid_runeterra_duo"],
		"source_tag": "pve_wind_challenge", "theme_color": Color(0.24, 0.94, 0.78),
		"summary": "고각 띄우기 + 적중 즉시 지상·공중 자동 추격! (연장 1회 상한 엄수)",
	},
	TOME_FROST: {
		"id": TOME_FROST, "slot": TOME_SLOT_2, "name": "서리의 기술서",
		"short": "서리", "mp_tier": "14~16 MP", "pve_only": true,
		"shop_purchasable": false, "craft_pages_required": 10, "pity_hard_runs": 6,
		"source_campaigns": ["grand_line", "marineford"], "source_raids": ["raid_shanks_marine"],
		"source_tag": "pve_frost_challenge", "theme_color": Color(0.46, 0.90, 1.0),
		"summary": "얼음덩어리 투척 + 2.8m 서리 둔화(-35%) 장판 + 비가드 적중 시 MP -8 연소!",
	},
	TOME_STORM: {
		"id": TOME_STORM, "slot": TOME_SLOT_3, "name": "폭풍의 기술서",
		"short": "폭풍", "mp_tier": "32 MP", "pve_only": true,
		"shop_purchasable": false, "craft_pages_required": 10, "pity_hard_runs": 6,
		"source_campaigns": ["grand_line", "marineford"], "source_raids": ["raid_kaido_dragon", "raid_whitebeard"],
		"source_tag": "pve_storm_boss", "theme_color": Color(1.0, 0.72, 0.22),
		"summary": "3.85m 광역 폭풍 타격 + 가드파괴 + 압도적 장외 넉백 홈런 피니시!",
	},
}
```

#### 신규 Move Dictionary 확장 키 규격 (`resolve_slot_move(...)` 반환값)
기존 `BodyMorphData._make_move()` / `SkillRegistry._make_special()` 딕셔너리 포맷을 100% 그대로 쓰되, 기술서 전용 동작을 위한 **데이터-드리븐 확장 필드 9개**만 추가합니다:

| 필드명 | 타입 | 기본값 | 역할 |
| :--- | :---: | :---: | :--- |
| `tome_id` | `String` | `""` | 발동 기술서 ID (`"base_unarmed"`, `"tome_wind"`, `"tome_frost"`, `"tome_storm"`) |
| `tome_slot` | `String` | `""` | 슬롯 ID (`"slot_1"`, `"slot_2"`, `"slot_3"`) |
| `base_cooldown_sec` | `float` | `0.0` | 맨몸(`0 MP`) 체술의 스팸 방지 내부 쿨다운 (`1.2s / 1.4s / 4.5s`) |
| `auto_chase_on_hit` | `bool` | `false` | `바람의 기술서` 비가드 적중 시 자동 추격 발동 여부 |
| `auto_chase_speed` | `float` | `28.0` | 자동 추격 속도 (`m/s`) |
| `auto_chase_consumes_ext_after_hits` | `int` | `3` | 피해자 `_victim_combo_hits >= 3`일 때 자동 추격 시 연장 1회(`_victim_combo_ext_used`) 소비 |
| `mp_burn` | `float` | `0.0` | `서리의 기술서` 비가드 적중 시 상대 MP 차감량 (`8.0`, 1콤보당 최대 1회) |
| `spawns_frost_zone` | `bool` | `false` | `서리의 기술서` 착탄/적중 시 `2.8m / 3.0s` 둔화 장판 생성 여부 |
| `frost_zone_params` | `Dictionary` | `{}` | `{"radius": 2.8, "duration": 3.0, "slow_duration": 2.2, "slow_mult": 0.65, "immunity_sec": 4.5}` |

---

### 3.2 `FighterBase` 액션 오버라이드 훅 설계 (`scripts/fighter_base.gd`)

#### A. 비파괴 오버라이드 우선순위 체인 (기존 18종 QA 100% 무손상 보장!)

`FighterBase`에 단일 조회 헬퍼 `_resolve_body_action_move(action_key: String) -> Dictionary`를 추가하고, 기존 6개 진입점(`_get_aim_weak_cost`, `_get_aim_strong_cost`, `_get_special_cost`, `try_aim_weak`, `try_aim_strong`, `try_special_skill`)이 이를 거치도록 연결합니다.

```text
[입력: Z+C(a_s) / Z+X(a_b) / D+XC(d_x) / V+XC(j_x) / Z+XC(a_x)]
   │
   ├─ 1) custom_lab_active == true         ──▶ CUSTOM_LAB (기존 유지)
   ├─ 2) body_morph_id != ""
   │      AND skill_tome_mode_enabled      ──▶ SkillTomeCatalog.resolve_slot_move(
   │                                             body_morph_id, body_weapon_id,
   │                                             action_key, equipped_tome_id, combat_profile)
   ├─ 3) body_morph_id != "" (파일럿 OFF)   ──▶ style_cfg["specials"][action_key] (기존 3체형/정원 모델 100% 보존!)
   └─ 4) body_morph_id == "" (19용병 모드)  ──▶ decoupled_skill_slots / SkillRegistry (기존 19용병 100% 보존!)
```

#### B. `jungwon_mp` 프로파일과의 공존 규칙
- `skill_tome_mode_enabled == true` + `combat_profile == "jungwon_mp"` 동시 활성 시:
  - **기술 1에 `tome_wind` 장착 시:** `Z+X` / `D+XC`가 `바람의 기술서`로 오버라이드되되, `jw_mp_second_bounce` 플래그는 **`false`**로 두고 단일 연장 예산(`MAX_COMBO_EXTENSIONS = 1`)을 공유합니다(바람 추격 + 2차 바운드 동시 중첩 금지!).
  - **기술 1이 `base_unarmed`일 때:** 평범이는 `0 MP` 오버 훅 / 슬라이딩 어퍼로 순수 수동 대시·점프 추격을 쓰거나, `jungwon_mp` 전용 `2차 바운드` 실험 모드에서는 `verify_jungwon_combo_profile.gd` 기존 동작(`skill_tome_mode_enabled = false`)을 100% 유지합니다.
  - **기술 2에 `tome_frost` 장착 시:** 날렵이 `V+XC`는 `서리 파편 낙하`(`16 MP`)로 오버라이드되며, `tome_none`이면 `발구르기 급강하`(`0 MP`)로 동작합니다.

#### C. `FighterBase` 핵심 런타임 훅 4지점 (정확한 기존 코드 위치 기준)
1. **비용·쿨다운 검사 (`fighter_base.gd:609~648`):**
   - `tome_id == "base_unarmed"`일 때 `mp_cost = 0.0` 반환 + `_base_slot_cooldowns[tome_slot] > 0.0`이면 발동 차단(짧은 HUD 쿨다운 표시).
   - `tome_wind` / `tome_frost` / `tome_storm`일 때 해당 `mp_cost * pve_mp_cost_mult` 반환.
2. **자동 추격 훅 (`on_attack_landed` → `_process_chase_dash` `fighter_base.gd:6517`):**
   - `_active_move.get("auto_chase_on_hit", false) == true` & 비가드 실타격 적중 시:
     - `var consumes_ext := (target._victim_combo_hits >= 3)`
     - `if consumes_ext and target._victim_combo_ext_used:` → 자동 추격 스킵 + `target._pending_knockdown = true` (연장 1회 상한 엄수!).
     - 통과 시 `_tome_auto_chase_pending_target = target`, `_tome_auto_chase_consumes_ext = consumes_ext` 예약 → 히트스톱 종료 프레임에 `State.CHASE_DASH` 진입!
     - `_process_chase_dash()`에서 `_chase_kind == "tome_wind"` 분기를 추가해 도착 즉시 강제 타격 대신 **`state = State.IDLE`, `velocity = Vector3(0.0, 3.2 if not is_on_floor() else 0.0, 0.0)`**로 유저에게 공중/지상 조작권을 즉시 반환!
3. **서리 둔화 장판 & MP 연소 훅 (`fighter_base.gd:2340` `apply_slow` & `receive_hit` & `projectile.gd:181`):**
   - `apply_slow(duration, mult, immunity_sec = 4.5)`: `_slow_immunity_timer > 0.0`이면 무시하고 `"둔화 면역!"` 짧은 텍스트만 표시. `slow_timer`가 `0.0`으로 만료되는 순간(`fighter_base.gd:2824`) `_slow_immunity_timer = 4.5` 자동 부여!
   - `try_combo_escape()` (`VV` 탈출 성공 시): `slow_timer = 0.0`, `slow_mult = 1.0` 즉시 정화!
   - `receive_hit()` 내 비가드 실피격 시 `mp_burn > 0.0`이고 `not _victim_mp_burn_used_this_combo`이면 `mp = maxf(0.0, mp - mp_burn)`, `_victim_mp_burn_used_this_combo = true`, 팝업 `"MP -8!"` 표시(뉴트럴 복귀/기상/`VV` 탈출 시 `false` 초기화).
   - `CombatProjectile.setup()`에 `spawns_frost_zone`, `frost_zone_params`, `mp_burn` 필드 추가 → 지면 착탄 또는 적 적중 시 `VfxHelper` / `Arena` 하위에 `FrostSlowZone` 경량 노드 생성(오너당 1개 상한, `0.12s` 틱 반경 체크, A등급 육각 서리 바닥 링 VFX).
4. **네트워크 스냅샷 동기화 (`fighter_base.gd:2364` `to_net_snapshot`):**
   - `"tm": SKILL_TOME_CATALOG.encode_loadout_net_code(skill_tome_loadout)` (`"000"` ~ `"wfs"`, 3바이트 문자열) 1개 필드만 추가하여 서울 실서버(`8.90ms`) 델타 패킷 부하 `+0.5%` 미만으로 실시간 동기화!

---

### 3.3 3체형별 슬롯 스왑 Loadout JSON 스키마 (`user://emped_profile.json`)

`ProgressionManager` (`PROFILE_VERSION: 2 → 3`, 100% 하위 호환 마이그레이션) 저장 파일에 추가되는 영구 스키마입니다. 오리지널 맨손 3체형(`body_agile`, `body_balanced`, `body_heavy`)이 **각자 독립된 3대 기술서 슬롯**을 가지며, 로비·연습장·대기방에서 원클릭으로 자유 스왑합니다.

```json
{
  "profile_version": 3,
  "shop_policy": "cosmetic_emote_box_only",
  "skill_tome_inventory": {
    "unlocked_tomes": [
      "base_unarmed",
      "tome_wind",
      "tome_frost"
    ],
    "tome_pages": {
      "tome_wind": 10,
      "tome_frost": 10,
      "tome_storm": 6
    },
    "blank_parchments": 3,
    "drop_pity_counters": {
      "tome_wind": 0,
      "tome_frost": 0,
      "tome_storm": 4
    },
    "pve_drop_history_count": {
      "tome_wind": 1,
      "tome_frost": 1,
      "tome_storm": 0
    }
  },
  "body_tome_loadouts": {
    "body_agile": {
      "slot_1": "tome_wind",
      "slot_2": "tome_frost",
      "slot_3": "base_unarmed"
    },
    "body_balanced": {
      "slot_1": "base_unarmed",
      "slot_2": "tome_frost",
      "slot_3": "tome_storm"
    },
    "body_heavy": {
      "slot_1": "tome_wind",
      "slot_2": "base_unarmed",
      "slot_3": "tome_storm"
    }
  },
  "tome_loadout_presets": [
    {
      "preset_id": 0,
      "name": "공중 입문 (바람+폭풍)",
      "body_id": "body_agile",
      "slots": {
        "slot_1": "tome_wind",
        "slot_2": "base_unarmed",
        "slot_3": "tome_storm"
      }
    },
    {
      "preset_id": 1,
      "name": "대뚱이 카운터 (서리+폭풍)",
      "body_id": "body_balanced",
      "slots": {
        "slot_1": "base_unarmed",
        "slot_2": "tome_frost",
        "slot_3": "tome_storm"
      }
    }
  ]
}
```

#### 유효성 검증 불변식 (`SkillTomeCatalog.validate_loadout`)
1. `slot_1`에는 `slot == "slot_1"` 또는 `"base_unarmed"`만 장착 가능(교차 슬롯 장착 불가 — 예: `tome_storm`을 `slot_1`에 끼우는 조작 차단).
2. `unlocked_tomes`에 없는 미보유 기술서 ID가 들어오면 자동으로 `"base_unarmed"`로 안전 폴백(세이브 변조·온라인 위변조 차단).
3. 연습장(`HQ_TRAINING`)에서는 **"기술서 미리 체험 토글"** 옵션을 제공해, 파밍 전에 3종 기술서를 훈련용 더미에 직접 써 보고 *"와 바람의 기술서 손맛 미쳤다, 당장 캐러 가자!"* 파밍 동기를 극대화한다(단, 실전 PVP/PVE 출격 시에는 `unlocked_tomes` 보유분만 강제 적용!).

---

## 4. PVE 챌린지·보스전 드롭 테이블 & 천장 파밍 곡선

### 4.1 수익·파밍 절대 분리 정책 (Zero P2W 계약)

| 획득 항목 | 상점(현질/크리스탈) | PVE 챌린지·보스 레이드 | PVP 공정 대전 |
| :--- | :---: | :---: | :---: |
| **기술서 완본 (`바람`/`서리`/`폭풍`)** | **판매 `0%` (영구 금지!)** | **100% 전용 파밍 (직드롭 + 6회 천장)** | 미드롭 (사용·검증 무대) |
| **기술서 페이지 & 공백 양피지** | **판매 `0%` (영구 금지!)** | **100% 매 판 확정 지급 (10장 제작)** | 일일 미션 보조 `1장/일` *(선택)* |
| **승리/도발 비틱 이모션 랜덤박스** | **상점 100% 주력 상품!** *(전투 스탯 0%)* | 특별 도전 배지 명예 이모션 일부 | 랭크 시즌 기념 이모션 |
| **장비 강화 (+0→+10)** | **상점 판매 제외 (대표님 지시)** | 기존 레거시 테스트 호환 유지, HeroCraft PVP `1.0x` 불변 | **`1.0x Fair Play` 완전 중립** |

---

### 4.2 3대 테마 PVE 드롭 테이블 (기존 챌린지·보스 레이드 자산 100% 연동)

기존 [`CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md`](../pve/CHALLENGE_BENCHMARK_AND_FUN_DESIGN.md)의 3캠페인·보스 레이드·무한의 탑과 HeroCraft 오리지널 챌린지 테마를 1:1로 매핑합니다.

| 목표 기술서 | HeroCraft 테마 챌린지명 *(내부 연계 ID)* | 주요 드롭 스테이지 / 보스 | 랭크별 완본 직드롭 확률 (`C / B / A / S`) | 클리어 시 확정 페이지 지급 (`C / B / A / S`) | 보너스 조건 추가 보상 |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **`바람의 기술서`**<br>(`tome_wind`, Slot 1) | **질풍의 계곡 챌린지**<br>*(연계: `ninja_war` 캠페인 · `raid_susanoo_itachi` · `raid_runeterra_duo`)* | • 중반(`S3` 안개 숲 현수교 번지전 / `S5` 결계 탑)<br>• 최종(`S6` 거대 보스 / 질풍 보스 레이드)<br>• 무한의 탑 `5·15·25층` | 중반: `0%` *(페이지 전용)*<br>최종/레이드:<br>**`4% / 8% / 14% / 22%`** | 중반(`S3~S5`): `1~2장`<br>최종/레이드:<br>**`2 / 3 / 4 / 5장`** | • 카운터 브레이크 1회+: 직드롭 **`+3%`**<br>• 3연속 스태거 / `S3` 번지 2회+: **`+1페이지`**<br>• 중도 실패 시(S2+ 도달): 위로 **`1페이지`** |
| **`서리의 기술서`**<br>(`tome_frost`, Slot 2) | **서리 빙벽 수비전**<br>*(연계: `grand_line` S4 빙광 해역 · `marineford` S3 빙하 해협 · `raid_shanks_marine`)* | • 중반(`S3` 빙하 해협 번지전 / `S4` 빙광 2:1 정예)<br>• 최종(`S6` 수비 보스 / 빙결·수비 레이드)<br>• 무한의 탑 `10·20·30층` | 중반(`S4` 정예): `5%`<br>최종/레이드:<br>**`4% / 8% / 14% / 22%`** | 중반(`S3~S4`): `2장`<br>최종/레이드:<br>**`2 / 3 / 4 / 5장`** | • 노히트 스테이지 1개+: 직드롭 **`+4%`**<br>• 2인 서울 협동(`DUO BREAK!!`): **`+1페이지`**<br>• 중도 실패 시(S2+ 도달): 위로 **`1페이지`** |
| **`폭풍의 기술서`**<br>(`tome_storm`, Slot 3) | **폭풍의 거신 레이드**<br>*(연계: `grand_line` S6 거대 카이도우 · `marineford` S6 거대 흰수염 · `raid_kaido_dragon`)* | • 중반(`S5` 무번지 `CLOSED_ARENA` 벽꽝 중보스)<br>• 최종(`S6` 거대 보스 카이도우/흰수염 레이드)<br>• 무한의 탑 `5n층` 대보스 | 중반(`S5`): `4%`<br>최종/레이드:<br>**`5% / 9% / 15% / 24%`** | 중반(`S5`): `2장`<br>최종/레이드:<br>**`2 / 3 / 4 / 5장`** | • 보스 스태거 3회(`chal_triple_stagger`): 직드롭 **`+5%`** + **`+1페이지`**<br>• 중도 실패 시(보스 HP 50% 이하): 위로 **`1페이지`** |

---

### 4.3 2중 천장(Pity) & 중복 보호 파밍 곡선 ("절대 억까 없는 30~60분 완성!")

1. **천장 ① — 페이지 10장 확정 제작 (100% 결정론적 상한):**
   - 운이 아무리 나빠 완본 직드롭이 0번 터져도, 테마별 **`기술서 페이지 10장`**을 모으면 로비/연구실의 `[기술서 제본]` 버튼으로 즉시 100% 확정 제작!
2. **천장 ② — 완본 하드 피티 (6회차 확정 직드롭):**
   - 동일 테마 최종 보스/레이드를 클리어할 때마다 완본이 안 나오면 `drop_pity_counters[tome_id] += 1`.
   - **`drop_pity_counters >= 5` 상태에서 6회차 클리어 시 직드롭 확률 `100%`** (획득 시 카운터 `0` 초기화).
3. **중복 완본 보호 — `공백 양피지(blank_parchment)` 자동 변환:**
   - 이미 보유한 기술서의 완본이 또 드롭되면 **`공백 양피지 3장`**으로 자동 변환됩니다. (이미 보유한 테마의 초과 페이지도 `2장 → 공백 양피지 1장` 변환 가능.)
   - **`공백 양피지 2장 = 원하는 아무 테마의 기술서 페이지 1장`**으로 교환 가능 → *"내가 제일 재밌어하는 보스전만 돌아도 결국 다른 기술서까지 다 맞출 수 있는"* 스트레스 제로 구조!

#### 유저 실력대별 기술서 1종 완성 소요 시간 시뮬레이션

| 유저 유형 | 평균 클리어 랭크 | 1판 소요 시간 | 판당 평균 페이지 | 완본 직드롭 또는 10장 제작 도달 | 체감 경험 |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **숙련·협동 유저** *(S랭크 + 스태거 보너스)* | **S** | `~9분` | `5~6장` | **2판 (`~18분`) 확정!** *(1판차 22~27% 잭팟 가능)* | *"오늘 저녁 1시간이면 3종 기술서 전부 맞춘다!"* |
| **일반 유저** *(A~B랭크)* | **A ~ B** | `~11분` | `3~4장` | **3판 (`~33분`) 확정!** | *"딱 3판 돌고 PVP 가서 바로 써봐야지!"* |
| **입문·초보 유저** *(C랭크 + 중도 실패 포함)* | **C ~ 실패** | `~10분` | `1~2장` | **5~6판 (`~55분`) 100% 보장!** *(6회 천장 동시 도달)* | *"죽어도 페이지가 쌓여서 헛고생이 없네!"* |

---

## 5. 밸런스 6대 가드레일 (정량 검증 불변식)

| # | 가드레일 명칭 | 지켜야 할 핵심 수치·불변식 | 깨졌을 때의 위험 및 자동 QA 검증 방식 |
| :-: | :--- | :--- | :--- |
| **G1** | **맨몸 고수의 MP 절약 & 프레임 우위 수호** | • 맨몸(`base_unarmed`) 전 슬롯 **`mp_cost == 0.0`**<br>• 맨몸 선딜은 기술서 대비 **`-1f ~ -3f` 빠름**, 헛침 후딜 **`-2f ~ -4f` 짧음**<br>• 기술서 풀장착(`18+14+32 = 64 MP`) 유저는 평타 교환 없이 난사 시 `VV` 탈출(`28 MP`) 자원이 즉시 고갈됨 | 기술서가 무조건 상위호환이 되면 신규 유저와 고수의 공정성이 무너짐 → QA에서 `base.windup < tome.windup` 및 `base.mp_cost == 0.0 < tome.mp_cost` 단언 |
| **G2** | **1콤보 연장 1회 상한 (`MAX_COMBO_EXTENSIONS = 1`) & `jungwon_mp` 무충돌** | • `바람` 중반 자동 추격(`hits >= 3`)은 `_victim_combo_ext_used = true` 소비<br>• 이미 `_victim_combo_ext_used == true`인 대상에게는 `바람` 자동 추격 **`false`** 강제<br>• `폭풍`은 `causes_bounce = false, can_wall_splat = false` (순수 피니시)<br>• `jungwon_mp`에서도 3차 바운드/2중 재점프 원천 차단 | 바람 자동 추격 → 바운드 → 바람 재추격 무한 저글 차단 → QA에서 연장 완료 대상에게 `tome_wind` 적중 시 `state != State.CHASE_DASH` 검증 |
| **G3** | **`VV` 능동 탈출 & 3종 보정(12단/중력/넉백)·하드캡 연동** | • 기술서 피격도 `+3.5 MP` 재생(다단 5.5 캡)<br>• `바람` 추격 중 `hits >= 3` 시 `VV` 백덤블링 탈출 허용<br>• `VV` 탈출 시 `slow_timer = 0.0` 즉시 해제<br>• 1콤보 데미지 하드캡 **`28.0 / 35.0 / 42.0`** 예외 없이 적용 | 기술서로 원콤 삭제(ToD)나 탈출 불가 억까 방지 → QA에서 `바람` 연계 중 `VV` 탈출 성공률 100% 및 `폭풍` 포함 콤보 `dmg <= 42.0` 단언 |
| **G4** | **무한 둔화·무한 MP 연소 차단 (`서리의 기술서`)** | • 완전 빙결(`freeze_timer`) 부여 금지(`0.0s`)<br>• `slow_mult >= 0.62` (기본 `0.65`, `-35%`)<br>• 둔화 종료 후 **`4.5s` 둔화 면역(`_slow_immunity_timer`)**<br>• 플레이어당 서리 장판 맵 동시 **`1개` 상한**<br>• `mp_burn = 8.0`은 비가드 실타격 & **1콤보당 최대 1회** | 상대 발을 영구히 묶거나 MP를 0으로 말려 `VV` 탈출 자체를 봉쇄하는 니가와 차단 → QA에서 연속 2회 서리 피격 시 2회차 면역/MP 연소 차단 검증 |
| **G5** | **장외 홈런 억까 차단 (`폭풍의 기술서`)** | • `windup >= 0.175s (10.5f+)` 명확한 전조<br>• `recovery >= 0.40s (24f+)` 가드/회피 시 확정 반격 허용<br>• `hyper_armor`는 Active 구간 한정(선딜 중 카운터 차단 가능)<br>• `kb_horiz <= 25.5` 하드캡(맵 정중앙 1타 즉사 번지 금지) | 보고도 못 피하는 즉발 장외 즉사기 방지 → QA에서 `windup >= 0.175`, `recovery >= 0.40`, `kb_horiz <= 25.5`, 중앙 원점 피격 시 비링아웃 검증 |
| **G6** | **Zero P2W · 인과 모션 · A등급 VFX · WebGL2 안전성** | • `TOME_CATALOG` 전 기술서 `shop_purchasable == false`, `pve_only == true`<br>• 공중 적중 시 `kneel` 0건, 실제 접촉 소켓/반응 계약 일치<br>• C등급 이펙트 0건, `NanumGothic` 미지원 한자/이모지 0건<br>• `verify_performance.gd` 60fps/드로우콜 예산 통과 | P2W 오해·시각 회귀·웹 글꼴 두부(`□`) 깨짐 원천 차단 → QA에서 카탈로그 P2W 플래그 + 글리프 + 성능 예산 자동 검증 |

---

## 6. Wave 29 (`07:30`) 파일럿 구현 체크리스트 (배타적 파일 소유권)

Wave 29 (`07:30`)에서 5개 부서가 충돌 `0%`로 병렬 착수하여 **"바람 자동 추격 + 서리 얼음덩어리/둔화 장판/MP 연소 + 폭풍 장외 홈런 + PVE 드롭/페이지 제본 + 3체형 슬롯 스왑 UI"** 파일럿을 한 번에 개통합니다.

| 담당 부서 (권장 모델) | 배타적 파일 소유권 | Wave 29 파일럿 핵심 구현 항목 | 완료 검증 게이트 (`EXIT=0`) |
| :--- | :--- | :--- | :--- |
| **`#1 전투·프레임`**<br>(`gemini-4-carbon-high`) | • `scripts/skill_tome_catalog.gd` *(신설)*<br>• `scripts/fighter_base.gd`<br>• `scripts/projectile.gd` | ① `SkillTomeCatalog` 3슬롯(맨몸 5액션 + 시드 기술서 3종 5액션) & 3체형 보정/넷코드 구현<br>② `FighterBase` `_resolve_body_action_move()` 비파괴 오버라이드 훅 + 맨몸 내부 쿨다운<br>③ `바람` 자동 추격(`auto_chase_on_hit` + `MAX_COMBO_EXTENSIONS=1` 가드 + 낭떠러지 클램프)<br>④ `서리` 얼음덩어리 투사체 + `2.8m/3.0s` 둔화 장판(1개 캡) + `4.5s` 둔화 면역 + `mp_burn -8` + `VV` 둔화 정화<br>⑤ `폭풍` `3.85m` 광역 가브 홈런(`23.5~25.5` 넉백, Active 슈아, `Tier 3 42.0` 캡) | `verify_combat.gd`<br>`verify_wave10_combat_depth.gd`<br>`verify_3body_real_input_qa.gd`<br>`verify_jungwon_combo_profile.gd`<br>`verify_projectiles.gd` |
| **`#2 PVE` + `#3 진행/보상`**<br>(`gemini-4-neon-xhigh`) | • `scripts/pve_manager.gd`<br>• `scripts/progression_manager.gd` | ① `PveManager.finish_run()` 요약에 `tome_drop_theme` (`"tome_wind"`/`"tome_frost"`/`"tome_storm"`) 메타 태깅<br>② `ProgressionManager` `PROFILE_VERSION: 3` 하위 호환 마이그레이션 (`skill_tome_inventory`, `body_tome_loadouts`, `tome_loadout_presets`, `shop_policy`)<br>③ `roll_pve_skill_tome_reward()` (랭크별 직드롭 + 6회 하드 피티 + 페이지 확정 지급 + 중복 공백 양피지 변환)<br>④ `craft_skill_tome()` (`10페이지` 확정 제작) & `equip_body_skill_tome(body_id, slot, tome_id)` 구현 | `verify_pve.gd`<br>`verify_progression.gd`<br>`verify_challenge_mode.gd` |
| **`#6 VFX` + `#7 리깅`**<br>(`gemini-4-neon-xhigh` / `carbon-high`) | • `scripts/vfx_helper.gd`<br>• `scripts/rig/combat_motion_choreographer.gd` | ① **애니 A등급 전용 VFX:** 바람 나선 호(`wind_cyan`), 서리 육각 바닥 장판 링 + 빙결정 파편, 폭풍 2중 교차 임팩트 프레임 & 홈런 충격파<br>② 맨몸(`오버 훅`·`슬라이딩 어퍼`·`돌멩이 투척`·`난무`) 및 기술서 3종 접촉 소켓·피격 반응(`launch`/`body_crumple`/`knockback`) 정합 확인 | `compile_shaders.gd`<br>`verify_motion_library.gd`<br>`verify_performance.gd` |
| **`#9 UI·로비·배포`**<br>(`gemini-4-neon-xhigh`) | • `scripts/ui.gd`<br>• `scripts/main.gd` *(로드아웃/전투 연동)* | ① 로비/연습장/대기방 3체형 카드 하단에 **`[기술 1 / 기술 2 / 기술 3]` 슬롯 스왑 바** 추가 (`맨몸` ↔ `바람/서리/폭풍` 원클릭 전환 + 보유 페이지 `6/10` 제본 버튼)<br>② 연습장 전용 **`기술서 미리 체험`** 토글 & PVE 결과 화면에 획득한 기술서/페이지 배지 표시<br>③ 상점 탭 안내 문구를 **`승리/도발 비틱 이모션 랜덤박스 전용 (전투력 0%)`**으로 명확화 (`NanumGothic` 순수 한글/ASCII, 두부 `□` 0건!) | `test_ui_layout.gd`<br>`verify_tutorial_and_ux.gd` |
| **`#10 밸런스` + `#17 실전검수`**<br>(`gemini-4-carbon-high`) | • `tests/verify_skill_tome_pilot.gd` *(신설 — 22번째 QA 관문 편입!)* | ① **6대 가드레일(`G1~G6`) 자동 어서트:** 맨몸 0 MP·프레임 우위, 바람 자동추격 1회 연장 상한 & 2중 연장 차단, 서리 둔화 `-35%` + `4.5s` 면역 + `mp_burn` 1회 캡 + `VV` 정화, 폭풍 `23.5+` 홈런 & 중앙 비즉사 & `42.0` 캡, 상점 P2W `0%` 불변식<br>② **Forward+ GPU 연속 프레임 육안 검수:** ① 바람 자동추격 시동→공중연계, ② 서리 장판 위 뚱이 대시 둔화, ③ 폭풍 광역 넉백 장외 홈런 실제 PNG 확인 후 종료! | `verify_skill_tome_pilot.gd` (`EXIT=0`)<br>+ 전체 기존 QA 스위트 `EXIT=0`<br>+ GPU 필름스트립 육안 PASS |

---

## 7. 체크리스트: Wave 28E 설계 종료 확인

- [x] 비전공 공동대표용 1페이지 요약 (`HeroCraft by BioForge`, 상점=100% 비틱 이모션 랜덤박스 vs 실전 기술서=100% PVE 파밍)
- [x] 3대 슬롯(`Z+X`/`D+XC`, `Z+C`/`V+XC`, `Z+XC`) × 맨몸 vs 시드 기술서 3종(`바람`·`서리`·`폭풍`) 프레임·MP·판정·넉백·유틸·인과 계약 상세 수치표 완성
- [x] `scripts/skill_tome_catalog.gd` + `FighterBase` 비파괴 액션 오버라이드 훅 + 3체형 슬롯 스왑 Loadout JSON 스키마(`PROFILE_VERSION: 3`) 완성
- [x] PVE 챌린지·보스전 3대 테마 드롭 테이블 & 2중 천장(6회 직드롭 피티 + 10페이지 확정 제작 + 중복 공백 양피지) 곡선 완성
- [x] 밸런스 6대 가드레일(`G1~G6`) + Wave 29 (`07:30`) 부서별 배타적 파일 소유권 구현 체크리스트 완성
- [x] 개인정보(PII) `0건` 검증 대상 확인
