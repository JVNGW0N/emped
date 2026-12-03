# EMPED — PVE 중장기 마스터 기획서 (`PVE_MASTER_DESIGN.md`)

> **문서 소속:** `[2. PVE 사업부 + 3. 보상·강화·BM 사업부]`  
> **구현 엔진:** [`scripts/pve_manager.gd`](../../scripts/pve_manager.gd) (`class_name PveManager`) · [`scripts/progression_manager.gd`](../../scripts/progression_manager.gd) (`class_name ProgressionManager`)  
> **검증 스위트:** [`tests/verify_pve.gd`](../../tests/verify_pve.gd) · [`tests/verify_progression.gd`](../../tests/verify_progression.gd)  
> **관련 코어 스펙:** [`GAME.md`](../../GAME.md) · [`COMBAT_BALANCE_AND_STABILITY_SPEC.md`](../COMBAT_BALANCE_AND_STABILITY_SPEC.md) · [`REWARD_UPGRADE_BM_DESIGN.md`](../economy/REWARD_UPGRADE_BM_DESIGN.md)

---

## 1. 비전 및 게임 구조 전환 전략

### 1.1 왜 PVE 중심 진화인가?
기존 겟앰프드 템플릿(`1v1 듀얼`, `4인 난투`, `2:2 팀전`)은 대전 감각이 뛰어나지만, **초보/라이트 유저가 솔로 플레이하거나 친구와 협동하며 매일 다시 접속할 장기 루프**가 부족합니다.  
EMPED는 대전 문법(14슬롯 기술표, `C/X` 콤보, `Z` 록온, `X+C` 가드 반격, `V` 우케미, `[Q]` 각성 변신, 번지 링아웃)을 훼손하지 않으면서 **게임의 무게중심을 PVE 4대 기둥으로 재편**합니다.

| 구분 | 포지셔닝 | 핵심 목표 | 대표 플레이 경험 |
| :--- | :--- | :--- | :--- |
| **PVP (대전)** | 라이트 · 매니아 대전 | 5분 단위 숏폼 격투 & 파티 예능 | `1:1 듀얼`, `4P FFA`, `2:2 팀전`, 대기방 3D 포디움 |
| **PVE (핵심 기둥)** | **장기 리텐션 & 매일 켜는 본편** | 성장 동기 · 협동 성취 · 빌드 실험 · 랭크 도전 | **스토리 챌린지 · 보스 레이드 · 무한의 탑 · 타임어택** |

### 1.2 핵심 리텐션 루프 (Core Loop)
```text
[1] 스타일/액세서리 선택 (4 스타일 + 19 크로스오버)
       │
       ▼
[2] PVE 출격 (스토리 챕터 / 1~4인 보스 레이드 / 무한의 탑 / 타임어택)
       │
       ├──▶ 웨이브 클리어 → [3택1 로그라이트 버프 카드] 빌드업
       │
       ├──▶ 보스전 → [바닥 장판 회피] + [그로기 브레이크 폭딜] + [HP 50% 각성 페이즈 2]
       │
       ▼
[3] 클리어 랭크 판정 (S / A / B / C) → 보상 배율(2.0x / 1.5x / 1.15x / 1.0x) 획득
       │
       ▼
[4] 기록 갱신 (챕터 S랭크 정복 / 무한의 탑 최고 층수 / 최단 타임어택) → 재도전!
```

---

## 2. PVE 4대 핵심 콘텐츠 상세 설계

### 2.1 콘텐츠 ① 스토리 / 에피소드 챌린지 (4개 챕터 × 4웨이브)
기존 단일 3-Wave `CHALLENGE` 모드를 **크로스오버 세계관별 4대 챕터(총 16웨이브)**로 확장합니다.  
각 챕터는 3웨이브의 단계적 전초전과 **Wave 4 전용 다중 페이즈 보스전**으로 구성되며, 웨이브 사이에 **로그라이트 버프 카드(3택1)**를 선택해 점점 강해지는 적을 돌파합니다.

| 챕터 ID | 챕터명 | 아레나 | 웨이브 구성 (1 → 2 → 3 → 4 BOSS) | 핵심 기믹 & 공략 포인트 |
| :--- | :--- | :--- | :--- | :--- |
| **`ch1_pirate_raid`** | **Ch.1 해적단 소탕**<br>*(위대한 항로의 관문)* | 천공 콜로세움 (`SKY_ARENA`, `46m×35m`) | **W1:** 해적 견습 2기 (`FLAME_GAUNTLET`, `RUBBER_FIST`)<br>**W2:** 조로 & 로우 (`WIND_KATANA`, `OP_LAW`)<br>**W3:** 해군 3대장 전초 (아카이누 `ADMIRAL_MAGMA` + 아오키지 `ADMIRAL_ICE`)<br>**W4 [BOSS]:** **거인 사황 샹크스 (`OP_SHANKS`, `2.20x`, HP `155`)** + 호위 에이스 | 빙결/용암 교차 장판 견제 후, 거대 보스 샹크스의 **4대 레이드 패턴(`COLOSSAL_CLEAVE` · `LEAP_SLAM` · `TRIPLE_BARRAGE` · `CATACLYSM_SAFEZONE`)**을 파훼하고 그로기 게이지를 깎아 폭딜 |
| **`ch2_kaido_descent`** | **Ch.2 사황 카이도우 강림**<br>*(오니가시마 용의 결전)* | 천공 콜로세움 (`SKY_ARENA`, `46m×35m`) | **W1:** 백수 선봉대 (`GRAVITY_HAMMER`, `FLAME_GAUNTLET`)<br>**W2:** 최악의 세대 연합 (루피 + 로우 + 조로)<br>**W3:** 재앙의 방어선 (아카이누 + 중력 해머 정예)<br>**W4 [BOSS]:** **거대 백수 카이도우 (`OP_KAIDO`, `2.50x → 2.75x`, HP `205`)** + 호위 샹크스 | **거신 2단 변신 보스 레이드**: Phase 1 `2.50x` 강인도 공방 → **HP 50% `kaido_dragon` 거대 청룡 각성(`2.75x`)** + 연쇄 화염구름 포격 + 전장 대재앙 세이프존 |
| **`ch3_akatsuki_susanoo`** | **Ch.3 아카츠키 & 완성체 스사노오**<br>*(붉은 구름의 심판)* | 천공 콜로세움 (`SKY_ARENA`, `46m×35m`) | **W1:** 닌자 정찰조 (사스케 `LIGHTNING_CLAW` + 나루토 `RASENGAN_SCROLL`)<br>**W2:** 뇌전 & 그림자 암습 (사스케 + 제드 `LOL_ZED`)<br>**W3:** **윤회안 육도 페인 (`NARUTO_PAIN`)** 중보스전<br>**W4 [BOSS]:** **거신 이타치 (`NARUTO_ITACHI`, `2.35x → 2.68x`, HP `185`)** + 호위 페인 | W3 페인의 `만상천인(인력) → 신라천정(장외 넉백)` 연계 주의. W4 보스는 HP 50% 시 **완성체 스사노오(`susanoo`) 각성(`2.68x`)** 후 호형 강타 + 광폭화 충격파 발동 |
| **`ch4_lol_rift`** | **Ch.4 롤 전설 스킨 차원 균열**<br>*(룬테라 초월전)* | 네온 타워 옥상 (`ROOFTOP_RING`, `38m×30m`) | **W1:** 아이오니아 & 데마시아 (야스오 + 럭스)<br>**W2:** 그림자단 & 수도승 (제드 + 리 신 — 번지 저격)<br>**W3:** 초월 전설 수호대 (은하계 제드 + 우주 럭스)<br>**W4 [BOSS]:** **거인 어둠의 인도자 야스오 (`LOL_YASUO`, `2.15x → 2.45x`, HP `195`)** + 폭풍용 리 신 (`LOL_LEESIN`) | +40% 넓어진 4면 개방 번지 맵(`ROOFTOP_RING`) 특화! 거대 야스오의 도약 대지 분쇄와 4대 패턴을 피하며 그로기·링아웃 공략 |

---

### 2.2 콘텐츠 ② 보스 레이드 (1인 솔로 / 2~4인 온라인 협동 대응 · 거대 보스 & 4대 레이드 패턴)
기존 `NetManager`(4인 WebSocket 릴레이)와 호환되는 **거대 보스 전용 패턴 상태 머신 & 강인도(Poise) 시스템**을 도입합니다.

#### (0) 거대화 스케일링 · 강인도(Poise) · 밸런스 규격 (워커 2A 전투 계약 정합)
* **거대 보스 체급 (`2.15x ~ 2.55x`, Phase 2 최대 `2.75x`):**
  * 스토리 보스 솔로 HP `155 ~ 205` (`boss_scale: 2.15 ~ 2.50`), 독립 보스 레이드 솔로 HP `210 ~ 275` (`boss_scale: 2.20 ~ 2.55`).
  * Phase 2 광폭화 각성 시 `+12~14%` 추가 팽창(최대 `2.75x` 캡) + 발밑 거대 오라 링 확대 + 와이드 시네마틱 카메라(`boss_scale_hint`).
  * 보스 전용 **강인도(Poise)**: 일반 평타/띄우기에 경직·에어저글되지 않고 묵직하게 버티며, **그로기 브레이크(`STAGGERED`)** 또는 **텔레그래프 카운터 브레이크** 시에만 `4.5초` 대형 그로기 오픈!
* **4대 전용 레이드 패턴 로테이션 (`start_boss_raid_pattern`, 피격 데미지 `10~18` 대역):**
  1. **`COLOSSAL_CLEAVE` (거대 전방 호형 강타):** 전방 대형 부채꼴(`cone`, 반경 `8.2~10.6m`) 예고 후 거대 횡베기 충격파(Phase 2 시 직선 열파 연쇄).
  2. **`LEAP_SLAM` (도약 대지 분쇄):** 보스가 `6.4m` 높이로 도약해 플레이어 위치를 겨냥한 대형 원형 장판(`6.4~7.4m`)에 착지 대폭발(Phase 2 시 외곽 여진 링 추가).
  3. **`TRIPLE_BARRAGE` (3연속 연쇄 포격):** `0.45초`(Phase 2 `0.36초`) 간격으로 플레이어의 실시간 이동 동선을 추적하며 3발의 원형 장판을 연쇄 폭격.
  4. **`CATACLYSM_SAFEZONE` (전장 대재앙 — 세이프존 링):** 전장 대부분을 덮는 초대형 도넛 링(`12.6~14.2m`) 예고 → 내측 `0.32x` 안전지대(`4.0~4.5m`)로 돌입하거나 카운터 브레이크로 저지!

#### (1) 바닥 장판 텔레그래프 (Ground Telegraph System)
* **시각 규격:** WebGL2 호환 전용 셰이더(`shaders/vfx_pve_telegraph.gdshader`) + 풀링 3D 데칼(`VfxHelper.create_pve_telegraph_visual`) 기반 원형(`circle`) · 링(`ring`) · 직선 빔(`line`) · 부채꼴(`cone`) 예고 장판.
* **진행 흐름:** `예고 생성 (0.0 → 1.0 중심-외곽 채움 진행도, 1.0~2.2초)` → `발동 판정 (Active + 폭발 충격파/SFX)` → `후딜레이 공략 창(Punish Window)`.
* **전술적 상호작용 (`COUNTER BREAK!! · 1.35×`):** 보스가 장판을 충전(`Telegraphing`)하는 동안 **강공격(`X`) / 차지 가드브레이크 / `Z+XC` 필살기(`16~20` 데미지 + 하이퍼아머)**를 적중시키면 **`telegraph_counter_hit`** 이 발동해 **피해 `1.35×` · 그로기 피해 `1.35×` · `+12.0 MP` 회복 · 쿨감 `0.6s`** 이 즉시 부여됩니다. 충전 중 그로기 게이지가 가득 차면 **장판 시전이 즉시 캔슬(`boss_telegraph_interrupted` / `COUNTER BREAK!!`)** 되며 챕터 보스별 **`counter_bonus_mp` (`+26~32 MP`) + 쿨감 `2.2~2.8s` (`-25% CDR`)** 와 결산 **`stagger_reward_mult = 1.35×`** 이 확정 적용됩니다!

#### (2) 그로기(브레이크 / Stagger) 게이지 & 3연속 스태거 공명
* **누적 공식:**  
  `실제 그로기 누적 = 기본 Stagger 피해 × (1 + 버프_stagger_bonus) × (장판 충전 중이면 1.35) × (강타/스페셜이면 1.15)`
* **그로기 상태 (`BossState.STAGGERED`, 기본 4.5초):**
  * 보스의 상시 슈퍼아머 및 진행 중이던 장판 즉시 해제.
  * 보스가 무방비 경직에 빠지며 **받는 모든 피해 `1.65× ~ 1.75×` (폭딜 타임!)** + 일반 브레이크 시 `+20 MP / -1.8s CDR` 부여.
  * **3연속 스태거 공명 (`triple_stagger_achieved`):** 동일 보스전 내 노데스로 스태거 3회 이상 달성 시 추가 **`+12 MP` · `-1.0s CDR` · 랭크 기술점수 `+20점` · 추가 보스 코어 `+1` · 영구 등 장식 파츠(`back_stagger_halo`) 해금**!
* **연속 브레이크 보정:** 그로기 복구 후 다음 최대 Stagger 게이지는 `+15%`씩 상승(최대 `2.0x` 상한)해 무한 경직을 방지합니다.

#### (3) HP 50% 페이즈 2 광폭화 예고 & 패턴 전환 메타데이터 (`BossState.PHASE_TRANSITION → PHASE_2`)
* **발동 조건:** 보스 HP가 `50%` 이하로 내려가는 순간 자동 발동 (`1회성`).
* **광폭화 예고 텔레그래프 & 전환 연출 (`1.4~1.8초` 윈도우, 기본 `1.4초`, `enrage_telegraph_ratio: 0.0 → 1.0`):**
  1. **전조 개시 & 메타데이터 전달:** 순간 무적(`PHASE_TRANSITION`) + 1페이즈 장판 초기화 + `apply_boss_hit()` / `tick_boss()` / `start_boss_raid_pattern()` 에서 **`phase2_callout`**, **`counter_bonus_mp`**, **`archetype_tip`**, **`pattern_tip`** 메타데이터를 즉시 제공.
  2. **광폭화 대폭발 (`boss_enrage_completed`):** 전환 완료 순간 화염 기둥·충격파·2프레임 임팩트 프레임 폭발 + `5.4m` 넉백 판정(가드/낙법 `0.65s` 무적 회피 시 `EVADE!!` + `+5 MP`) + 원작 전용 `[Q]` 각성 폼 변신.
  3. **Phase 2 변화 & 챕터별 난이도 곡선 (`recommended_power: 100 → 180 → 230 → 280`):**
     * **Ch.1 (`샹크스`, 155 HP, `2.20×`):** Phase 2 ATK `1.15×`, 카운터 `+26 MP` / `-2.2s CDR`, `SKY_ARENA` 2층 석조 발코니 활용 입문
     * **Ch.2 (`카이도우`, 205 HP, `2.50×`):** Phase 2 ATK `1.16×`, 카운터 `+30 MP` / `-2.5s CDR`, `1.70×` 스태거 폭딜 & 세이프존 공방
     * **Ch.3 (`이타치 스사노오`, 185 HP, `2.35×`):** Phase 2 ATK `1.18×`, 카운터 `+28 MP` / `-2.5s CDR`, 페인 호위 & 3연속 포격 캔슬
     * **Ch.4 (`어둠의 인도자 야스오`, 195 HP, `2.15×`):** Phase 2 ATK `1.20×`, 카운터 `+32 MP` / `-2.8s CDR`, `ROOFTOP_RING` 2층 헬리데크(`2.70m`) 4면 링아웃 결전

#### (4) Wave 5 역할군(`근/중/원`) · 2층 아레나 · 낙법 연동 가이드 (`get_archetype_raid_advice`)
| 역할군 | 기본 HP | Wave 5 전투 특성 | PVE 보스 레이드 & 2층(`2.70m`) 공략 포인트 |
| :--- | :---: | :--- | :--- |
| **근거리 (`close`)** | **`108`** | 빠른 근접 선딜(`0.88×`) · 높은 근접 화력 | 가드 반격 + 강타로 스태거 전담 브레이커 수행, `Z+XC` 하이퍼아머로 장판 맞딜 카운터 |
| **중거리 (`mid`)** | **`100`** | 돌진·연계·견제 균형형 | `0.65s` 낙법 무적(`+5 MP`) 직후 `D+X`/`Z+X`로 1·2층 오가며 3연속 스태거 연계 |
| **원거리 (`ranged`)** | **`90~94`** | 광역/원거리 특화 · **MP 소모 `+35%`** | 2층 발코니(`2.68~2.75m`) 선점 후 `Z+X` 단축 선딜 카운터로 **`+26~32 MP` 환급** 순환 유지 |

#### (4) 1인 / 2~4인 파티 스케일링 규칙
| 파티 인원 (`party_size`) | 보스 HP 배율 | 보스 Stagger 게이지 배율 | 적 공격력 보정 | 협동 규칙 |
| :---: | :---: | :---: | :---: | :--- |
| **1인 (솔로)** | `1.00x` | `1.00x` | `1.00x` | 기본 스톡 3회, 솔로 클리어 칭호/보너스 |
| **2인 (듀오)** | `1.65x` | `1.45x` | `1.05x` | 쓰러진 아군 옆 2.0초 근접 구조(Revive) 가능 |
| **3인 (트리오)** | `2.30x` | `1.90x` | `1.10x` | 다중 타겟 분산 장판(가장 먼/어그로 유저 동시 조준) |
| **4인 (풀파티)** | `2.95x` | `2.35x` | `1.15x` | 4인 협동 브레이크 시 `UNIVERSE BURST` 보너스 기회 |

---

### 2.3 콘텐츠 ③ 무한의 탑 (Endless Tower — 로그라이트 엔드게임)
**매 층 클리어마다 3택1 로그라이트 버프 카드를 고르며 최고 층수에 도전**하는 EMPED의 핵심 리플레이 콘텐츠입니다.

* **동적 층 생성 규칙 (`build_endless_floor(floor_num)`):**
  * **일반 층 (1, 2, 4, 7, 8...):** 해당 층 구간 풀에서 2~3기 적 스폰.
  * **엘리트 층 (`floor % 3 == 0`, 단 5의 배수 제외 — 3, 6, 9, 12...):** 정예 스탯 + 변칙 전장 룰(`Mutator`) 적용, 상위 등급(Rare/Epic) 버프 카드 출현율 대폭 상승.
  * **보스 층 (`floor % 5 == 0` — 5, 10, 15, 20...):** 4대 크로스오버 보스 로테이션 + 호위 1기 + **그로기/페이즈2 레이드 규칙 동일 적용**.
* **층수 스케일링 공식 (`1층 → 20층+`):**
  * 적 HP 계수: `hp_scale = 1.0 + (floor - 1) * 0.14` *(1층 `1.00x` → 10층 `2.26x` → 20층 `3.66x`)*
  * 적 ATK 계수: `atk_scale = 1.0 + (floor - 1) * 0.06` *(1층 `1.00x` → 10층 `1.54x` → 20층 `2.14x`)*
  * AI 반응속도 계수: `reaction_scale = clamp(0.75 + (floor - 1) * 0.055, 0.75, 1.95)`
  * 변칙 전장 기믹 (`Mutator`): 4층 이상 / 엘리트 / 보스 층에 `저중력 공중전`, `과충전 차크라`, `번지 지옥(넉백+25%)`, `작열 화염 대지` 등 동적 변수 부여.

#### 18종 로그라이트 웨이브 버프 카드 풀 (`BUFF_POOL`)
| # | ID | 카드명 | 분류 | 희귀도 | 최대 중첩 | 핵심 효과 (1스택 기준) |
| :-: | :--- | :--- | :---: | :---: | :---: | :--- |
| 1 | `berserker_blood` | **광전사의 피** | 화력 | Rare | 3 | 공격력 `+28% ATK` |
| 2 | `infinite_chakra` | **무한 차크라** | 차크라 | Epic | 2 | 초당 MP 회복 `2.0x` (`+1.0x` 가산) |
| 3 | `hyper_awakening` | **초각성 지속** | 각성 | Rare | 3 | `[Q]` 각성 지속시간 `+6.0초` |
| 4 | `vampiric_fists` | **흡혈의 투기** | 생존 | Rare | 3 | 적중 피해의 `14%` HP 흡혈 |
| 5 | `combo_critical` | **콤보 크리티컬** | 화력 | Rare | 3 | 치명타 확률 `+22%`, 치명타 배율 `+35%` |
| 6 | `bungee_knockback` | **번지 넉백 강화** | 유틸 | Common | 3 | 수평 넉백 `+28%` (링아웃 특화) |
| 7 | `aegis_shield` | **에이지스 실드** | 생존 | Common | 3 | 웨이브/층 시작 시 보호막 `+35` 부여 |
| 8 | `tactical_haste` | **전술 쿨다운 가속** | 차크라 | Rare | 3 | 스킬 쿨다운 `-18%`, MP 소모 `-15%` |
| 9 | `stagger_breaker` | **브레이크 파괴자** | 화력 | Rare | 3 | 보스 그로기(Stagger) 피해 `+40%` |
| 10 | `iron_bastion` | **강철 수호** | 생존 | Common | 3 | 받는 피해 `-16%`, 최대 HP `+25` |
| 11 | `gale_step` | **질풍 스텝** | 유틸 | Common | 3 | 이동/대시 속도 `+18%`, 점프력 `+10%` |
| 12 | `awakening_surge` | **각성 폭주 충전** | 각성 | Common | 3 | 각성 게이지 획득량 `+45%` |
| 13 | `guard_counter_master` | **간파의 달인** | 유틸 | Common | 3 | 최대 가드 HP `+40`, 가드 반격 피해 `+45%` |
| 14 | `executioner_edge` | **처형자의 일격** | 화력 | Epic | 2 | HP 40% 이하 적에게 추가 피해 `+30%` |
| 15 | `chakra_overflow` | **차크라 과부하** | 차크라 | Common | 3 | 최대 MP `+40`, 적중 MP 회복 `+50%` |
| 16 | `air_juggle_master` | **공중 지배자** | 유틸 | Common | 3 | 공중기·추격(`Chase`) 피해 `+32%` |
| 17 | `revitalizing_meat` | **해적의 고기 만찬** | 생존 | Common | 3 | 웨이브 클리어 시 최대 HP의 `25%` 회복, 최대 HP `+15` |
| 18 | `ultimate_overdrive` | **궁극 오의 증폭** | 각성 | Epic | 2 | `Z+XC` 궁극기 및 각성 중 기술 피해 `+25%` |

---

### 2.4 콘텐츠 ④ 타임어택 / 랭크 챌린지 & 전용 보스 보상 결산 (`S / A / B / C`)
모든 PVE 런(스토리 챕터 · 보스 레이드 · 무한의 탑 세션 · 타임어택)은 종료 시 **5대 전투 지표**를 기반으로 즉시 등급을 산출하고, **보스 격파 피니시 비트(슬로모 · KO 버스트 · 팡파레)** 후 **애니메이션 랭크 스탬프 + 보상 루트 카드 모달**을 표시합니다.

#### 평가 지표 & 점수 산식 (총 1000+ 점 기준, 목표 시간 `par_time_sec` 기본 `120.0초`)
1. **클리어 타임 (`elapsed_sec`, 최대 `400점`):** 목표 시간 `0.75배` 이하 만점 `400점`, 초과 시 선형 감소 (최저 `60점`).
2. **피격 관리 (`damage_taken`, 최대 `300점`):** `max(0, 300 - damage_taken × 1.1)` — 노데미지/패링 플레이 보상.
3. **콤보 테크닉 (`max_combo`, 최대 `200점`):** `min(200, max_combo × 10)` — 겟앰프드 스타일 콤보/추격 장려.
4. **격파 기여 (`ko_count`, 최대 `140점`):** `min(140, ko_count × 16)` — 웨이브/호위 적 신속 제압 보상.
5. **보스 공략 테크닉 (`boss_stagger_count`, `telegraph_interrupt_count`, 최대 `160점`):** `min(160, boss_stagger × 20 + telegraph_interrupt × 35)` — 보스 스태거 & `COUNTER BREAK!!` 장판 인터럽트 보상.

#### 랭크 등급표 & 보상 배율
| 랭크 | 달성 점수 기준 | 보상 배율 (`reward_mult`) | 골드 배율 (`gold_mult`) | 경험치 배율 (`exp_mult`) | 평가 타이틀 |
| :---: | :---: | :---: | :---: | :---: | :--- |
| **S** | `820점 이상` | **`2.00x`** | `2.00x` | `1.75x` | `압도적 제패!!` |
| **A** | `640 ~ 819점` | **`1.50x`** | `1.50x` | `1.35x` | `전설의 사냥꾼!` |
| **B** | `440 ~ 639점` | **`1.15x`** | `1.15x` | `1.10x` | `안정적 돌파` |
| **C** | `439점 이하` | **`1.00x`** | `1.00x` | `1.00x` | `임무 완수` |

---

## 3. 시스템 아키텍처 & 타 사업부 연계 규격

### 3.1 `PveManager` 독립 엔진 설계 원칙
* **Pure Data & State Machine (`RefCounted`):** SceneTree/렌더러 의존성 없이 헤드리스 환경(`verify_pve.gd`)과 실제 인게임(`main.gd`) 양쪽에서 동일하게 동작.
* **읽기 전용 레퍼런스:** `scripts/character_style_data.gd`의 `StyleId`, `AccessoryId`만 `preload`하여 참조하며 기존 전투/경제/UI 스크립트를 침범하지 않음.

### 3.2 타 사업부 연동 포인트 (15 · 16 · 연출 리드 연동 규격)
1. **경제/성장 사업부 연동:** `evaluate_run_rank(...)`가 반환하는 `reward_mult`, `gold_mult`, `exp_mult`, `breakdown`(`time_score`, `survival_score`, `combo_score`, `ko_score`, `technique_score`, `triple_stagger_bonus`), `inputs`(`boss_stagger_count`, `telegraph_interrupt_count`, `triple_stagger_achieved`, `boss_defeated`) 및 `finish_run()` 의 `stagger_reward_mult(1.35×)` 를 [`ProgressionManager.grant_pve_run_reward()`](../../scripts/progression_manager.gd) 로 연결합니다.
2. **전투/VFX/UI 통합 연동 (`main.gd` / `ui.gd` / `vfx_helper.gd` / `camera_rig.gd` / `sfx_helper.gd`):**
   * **웨이브/층 스폰:** `start_story_chapter()` 또는 `build_endless_floor(n)`의 `enemies` 배열을 순회하며 `EnemyAIFighter` 생성·배치.
   * **전투 스탯 보정:** `get_aggregated_modifiers()`의 `atk_mult`, `def_mult`, `mp_regen_mult`, `lifesteal_pct`, `knockback_mult`, `stagger_damage_mult`, `awakening_duration_bonus`, `wave_shield`를 플레이어 스탯/피격/타격 훅에 연결.
   * **보스 레이드 HUD & 3D 텔레그래프:** `get_boss_state()`의 `hp`, `max_hp`, `stagger`, `max_stagger`, `phase`, `state`, `is_enrage_telegraph`, `enrage_telegraph_ratio`, `phase2_callout`, `counter_bonus_mp`, `archetype_tip`, `telegraphs`를 상단 보스 바 + **광폭화 경보 스트립(`_boss_enrage_strip`)** 및 **WebGL2 호환 풀링 텔레그래프** 에 바인딩.
   * **웨이브 버프 & 전용 보상 결산 모달:** 웨이브/층 클리어 시 `roll_buff_choices(3)` 결과를 3장 카드로 표시하고, 런 종료 시 `finish_run()` (`active_buffs` 딕셔너리 배열 + 5대 점수 브레이크다운 포함) 결과를 **랭크 스탬프 슬램 + 6카드 보상 루트 팝업(`show_pve_result_modal`)** 으로 표시.

---

## 4. Wave 5~6 커스텀 코스메틱 · 일일/주간 도전 · PVP Fair Play 순환 루프

### 4.1 모듈형 커스텀 코스튬 / 스킬 VFX 파츠 해금 훅 (`Zero P2W`)
* **영구 프로필 필드 (`PROFILE_VERSION = 2`, v1 세이브 자동 하위호환 마이그레이션):**
  * `unlocked_custom_parts`: 5부위(`head`, `body`, `weapon_skin`, `vfx_pack`, `back_accessory`) 모듈 파츠 해금 배열 (`CUSTOM_PART_CATALOG`, 모든 파츠 `p2w = false`).
  * `equipped_custom_parts`: 현재 장착 중인 모듈 파츠 슬롯 딕셔너리.
  * `saved_custom_presets`: `preset_slot_count`(`3~10`) 내 사용자 커스텀 조합 프리셋 (`slot`, `name`, `base_mercenary_id`, `parts`, `updated_at`) 저장·불러오기 (`save_custom_preset`, `apply_custom_preset`).
* **PVE 보스 클리어 & 전술 업적 마일스톤 드랍:**
  * **Ch.1~4 보스 클리어 / S랭크 정복:** 각 챕터 상징 헤드·아머·무기 외형·스킬 VFX 파츠 자동 해금 (`head_shanks_straw`, `head_kaido_horns`, `back_dragon_wings`, `body_akatsuki_cloak`, `back_susanoo_ribs`, `head_yasuo_mask`, `body_nightbringer_armor` 등).
  * **무한의 탑 10층+ / 전술 위업:** 탑 10층 도달 시 `head_tower_crown`, 보스 카운터 브레이크 성공 시 `skill_vfx_counter_gold`, 3연속 스태거 공명 시 `back_stagger_halo` 자동 해금.
* **PVP 1.0× Fair Play 절대 사수:** `+0→+10` 비파괴 천장 강화, 모듈 커스텀 파츠, 저장 프리셋 모두 PVE 보람·꾸미기 전용이며, 일반 PVP(`duel_1v1`, `ffa_4p`, `team_2v2`) 진입 시 `get_match_stat_bonus()` 는 항상 `1.00×` 평준화를 유지합니다.

### 4.2 일일 전술 도전 & 주간 미션 풍부화 (`ProgressionManager`)
* **기본 일일 미션 4종 유지 (`get_daily_missions()`):** 기존 `daily_pve_clear`, `daily_pvp_match`, `daily_boss_or_tower`, `daily_enhance_gear` 4종 계약 100% 보존.
* **일일 전술 보너스 2종 (`get_daily_bonus_missions()`):**
  * `daily_boss_counter_break`: 보스 텔레그래프 카운터 브레이크 2회 (`GM 320 / 강화석 6 / 코어 1 / 크리스탈 15`)
  * `daily_triple_stagger`: 단일 PVE 런 3연속 스태거 달성 1회 (`GM 380 / 강화석 8 / 코어 1 / 크리스탈 20`)
* **주간 챌린지 4종 (`get_weekly_missions()`, 매주 자동 리셋) + 영구 업적 3종 추가:**
  * `weekly_counter_break_master` (카운터 브레이크 6회), `weekly_triple_stagger_3x` (3스태거 런 3회), `weekly_raid_conqueror` (레이드/보스 5회), `weekly_allround_fighter` (PVE/PVP 8승).
  * 신규 영구 업적: `ach_boss_counter_break` (5회), `ach_triple_stagger_master` (3회), `ach_custom_parts_collector` (파츠 8종).

---

## 5. 챌린지 모드 3테마 캠페인 (`?lab=1` 프로토타입 · 19종 재활용 · 사기 스킬 0개)

> **구현 모듈:** [`scripts/challenge/challenge_campaign_data.gd`](../../scripts/challenge/challenge_campaign_data.gd) · [`scripts/challenge/challenge_boss_patterns.gd`](../../scripts/challenge/challenge_boss_patterns.gd) · [`scripts/challenge/challenge_skill_sanitizer.gd`](../../scripts/challenge/challenge_skill_sanitizer.gd) · [`scripts/challenge/challenge_lab_gate.gd`](../../scripts/challenge/challenge_lab_gate.gd)  
> **검증 스위트:** [`tests/verify_challenge_mode.gd`](../../tests/verify_challenge_mode.gd) · **비주얼 핸드오프:** [`CHALLENGE_VISUAL_HANDOFF.md`](CHALLENGE_VISUAL_HANDOFF.md)

### 5.1 3개 테마 캠페인 구성 (각 6스테이지 · 스테이지당 1~3분 페이싱 · 19종 전원 재활용)
| 캠페인 ID | 캠페인명 | 세계관 | 스테이지 루트 (S1 → S6) | 최종 거대 보스 (`<= BOSS_SCALE_CAP 2.75x`) |
| :--- | :--- | :---: | :--- | :--- |
| **`grand_line`** | **위대한 항로** | 원피스 | 알라바스타 → 샤본디 → 펑크 하자드 → 신세계 해군(아오키지·키자루) → 와노쿠니(샹크스) → 오니가시마 | **백수 카이도우** (`2.48x → 2.73x`, `kaido_emperor` 4패턴) |
| **`marineford`** | **정상전쟁** | 원피스 | 마린포드 외곽 만 → 오리스 광장(에이스·루피) → 빙하 해협(아오키지·키자루) → 붉은 개(아카이누) → 전쟁 종결(샹크스·로우) → 마린포드 중앙 광장 | **신규 거대 보스 흰수염** (`2.45x → 2.70x`, `whitebeard_quake` 지진·진동 4패턴) |
| **`ninja_war`** | **닌자대전** | 나루토 | 나뭇잎 전초 → 안개 숲 암부 → 풍둔 협곡 → 붉은 구름 선봉(선인 나루토·주인 사스케) → 비 마을(윤회안 페인) → 종말의 계곡 | **완성체 스사노오 이타치** (`2.38x → 2.69x`, `susanoo_itachi` 4패턴) |

### 5.2 사기 스킬 0개 강제 규칙 (`ChallengeSkillSanitizer` + `EnemyAIFighter` 이중 보증)
공용 PvP 데이터(`character_style_data.gd`, `skill_registry.gd`, `awakening_moves_*.gd`)를 수정하지 않고 챌린지 전용 필터/런타임 클램프로 아래 7대 규칙을 코드로 강제합니다.
1. **즉사 금지:** 일반 적 `<= 10.5`, 중보스 `<= 13.5`, 보스 직접기 `<= 15.0`, 보스 예고 패턴 `<= 18.0` (플레이어 HP 90~108 기준).
2. **2초 초과 행동불능 금지:** 경직 `<= 1.15s`, 빙결 `<= 0.90s`, 합산 행동불능 `<= 1.45s` (`< 2.0s` 엄격 상한).
3. **가드 불가 + 광역/화면 전체 판정 금지:** 반경 `> 3.6m` 또는 광역/직선/투사체 공격은 `breaks_guard = false`, 보스 예고 장판 전원 `breaks_guard = false` + 도넛 링 안전지대(`>= 3.5m`) 확보.
4. **무한 콤보 금지:** AI 콤보 체인 최대 3타, 다단/고경직 기술은 강제 다운으로 낙법·기상 무적 보장.
5. **예고 없는 원거리 연사 금지:** 투사체 1시전 최대 2발, 탄속 `<= 24.0`, 선딜 `>= 0.26s`, 원거리 재시전 쿨타임 `1.80s`.
6. **회피 불가 추적/즉시 배후 텔레포트 금지:** 적 투사체 `homing = 0.0` 강제, 비뢰신·샴블즈·야타의 거울 등 즉시 텔레포트 모드를 정면 예고 기술로 치환.
7. **보스 예고 → 회피/가드 → 반격 틈 강제:** 모든 보스 강공격 장판 `charge_sec >= 1.10s`, 종료 후 `punish_recovery_sec >= 0.75s` (흰수염 `0.85~1.10s`).

### 5.3 비공개 프로토타입 IP 노출 정책 (`ChallengeLabGate`, `?lab=1`)
* 공개 웹 빌드(`OS.has_feature("web")`) 기본 로비에서는 `챌린지 캠페인` 진입 버튼이 **자동 숨김** 처리되며, 직접 호출(`open_challenge_campaigns` / `start_challenge_campaign`)도 차단됩니다.
* URL 쿼리에 `?lab=1`(또는 `lab=true`)이 포함된 경우에만 진입 UI와 캠페인이 활성화됩니다. PC·에디터·헤드리스 QA에서는 기본 허용됩니다.

