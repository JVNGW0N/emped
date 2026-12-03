# 챌린지 모드 비주얼·리깅·색감·VFX 핸드오프 (`CHALLENGE_VISUAL_HANDOFF.md`)

> **작성 부서:** `#2 PVE 사업부` (Gemini 4 Neon XHigh)  
> **수신 부서:** `#4 3D 모델` · `#7 리깅·모션` · `#16 캐릭터 색감·룩뎁` · `#6 전투 VFX·카메라` · `#17 예시콤보·실전검수`  
> **기준 문서:** `C:\dev\emped_ceo_relay\processed\2026-12-03_1045_challenge_mode.md` · [`PVE_MASTER_DESIGN.md`](PVE_MASTER_DESIGN.md)  
> **구현된 게임플레이 골격:** `scripts/challenge/challenge_campaign_data.gd` · `challenge_boss_patterns.gd` · `challenge_skill_sanitizer.gd` · `challenge_lab_gate.gd`

---

## 0. 이번 워커(#2 PVE) 완료 범위 vs 후속 비주얼 핸드오프 경계

- **완료(게임플레이 골격):**
  - 3개 테마 캠페인 × 6스테이지(총 18스테이지, 기존 19종 `AccessoryId` 0..18 전원 재활용 + 신규 거대 보스 **흰수염**).
  - 사기 스킬 0개 강제 필터/오버라이드(`ChallengeSkillSanitizer` + `EnemyAIFighter` 런타임 클램프).
  - 모든 거대 보스 스케일 `BOSS_SCALE_CAP (2.75x)` 준수, 모든 강공격 예고(`>=1.10s`) → 가드/회피 가능 → 반격 틈(`>=0.75s`) 강제.
  - 웹 빌드 `?lab=1` IP 비공개 프로토타입 진입 게이트(`ChallengeLabGate` + 로비 버튼 숨김/노출).
- **후속 비주얼 목표 (대표님 지시 4번):**
  - *"챌린지에서만이라도 진짜 원피스·나루토 캐릭터처럼 보이게 실루엣·체형·대표 색·상징 아이템(카이도우 용·곤봉, 흰수염 콧수염·나기나타 등)이 한눈에 읽히게 정리하라."*
  - **IP 안전 원칙 (필수):** 아래 비주얼 폴리싱은 **`?lab=1` 비공개 프로토타입 전용**이며, 공개 홍보·릴스·트레일러에 사용 금지. 정식 출시 전 오리지널 IP 교체 대상 자산 목록에 포함.

---

## 1. 신규 거대 보스 최우선 과제 — 흰수염 (`op_whitebeard`, 정상전쟁 Stage 6)

현재 게임플레이 골격에서는 `AccessoryId.GRAVITY_HAMMER` 기본 리그 위에 `challenge_character_id = "op_whitebeard"`, `boss_kit_id = "whitebeard_quake"`, 거대 스케일 **`2.45x` → Phase 2 `2.70x`** 로 동작합니다.  
아래 4개 부서가 `challenge_character_id == "op_whitebeard"` 훅(또는 전용 `acc_onepiece_whitebeard.gd` 분기)을 연결하면 **정상전쟁 피날레 시그니처 보스**가 완성됩니다.

| 담당 부서 | 구체 작업 항목 | 기존 레퍼런스·연결 파일 |
| :---: | :--- | :--- |
| **`#4 3D 모델`** | ① **무라쿠모기리(치도·나기나타) 장병기 GLB** (`assets/models/weapons/naginata_murakumogiri.glb`): 긴 흑금 자루 + 곡선 대도날 + 붉은 매듭 술.<br>② **초승달 흰 콧수염 파츠** + 두건(검정 반다나) + 상반신 근육 볼륨·흉터 데칼.<br>③ 어깨에 걸친 **흰 선장 코트**(등판 흰수염 해적단 마크는 오리지널 해골/십자 문양 변형 가능, 빈 소매 2개). | `assets/models/weapons/kanabo_hassaikai.glb`<br>`scripts/rig/acc_onepiece_emperor.gd` (`_add_marine_justice_coat` 빈 소매 로프트 구조 재활용!) |
| **`#7 리깅·모션`** | ① `sd_character_rig.gd` / `rig_dispatcher.gd`: `challenge_character_id == "op_whitebeard"` 감지 시 흰수염 전용 부착물·어깨 코트·나기나타 소켓 장착.<br>② **4대 지진 패턴 전용 포즈 연동:**<br>• `QUAKE_PUNCH_CRACK`: 양손으로 허공을 움켜쥐고 찢는(대기 균열) 윈드업 → 강펀치 → 0.95s 헐떡임/후딜 포즈.<br>• `NAGINATA_QUAKE_CLEAVE`: 치도를 양손으로 치켜든 도약 → 바닥 내려찍기 → 1.0s 무기 뽑기 후딜.<br>• `TREMOR_AFTERSHOCK_TRIO`: 지면 3연속 내려치기/발구르기 리듬.<br>• `SEAQUAKE_TSUNAMI_RING`: 양팔을 좌우로 벌려 대기를 기울이는 시그니처 포즈 → 발밑 안전지대 링 폭발 → 1.1s 반격 틈.<br>③ 상체 볼륨 보강(넓은 흉곽·두꺼운 승모근) 유지하되 `2.45x~2.70x` 캡 안에서 클리핑·발 뜸 0. | `scripts/rig/combat_motion_choreographer.gd`<br>`scripts/rig/rig_dispatcher.gd`<br>`scripts/enemy_ai.gd` (`_boss_active_pattern` 연동 완료) |
| **`#16 색감·룩뎁`** | `HeroColorScript` 60-30-10 팔레트 추가 (`"op_whitebeard"`):<br>• **60% 주조:** 웜 오프화이트 선장 코트 (`#E8E4DA`, 순백 금지 `<=0.92`) + 그을린 구릿빛 상반신 (`#D9A484`, 코랄 SSS).<br>• **30% 보조:** 딥 차콜 바지·부츠·검정 두건 (`#222430`) + 금빛 코트 장식 (`#D4AF3C`, Metal 표면 `3.0`).<br>• **10% 강조:** 순백에 가까운 쿨 화이트 초승달 콧수염 + 진동 발동 시 아이스 화이트-시안 림 (`#C2F0FF`). | `scripts/rig/hero_color_script.gd`<br>`shaders/toon_character.gdshader` |
| **`#6 VFX·카메라`** | **흔들흔들(지진·진동) 전용 VFX 레퍼런스 (`quake_fx == true` 훅 이미 전달됨):**<br>① **주먹 진동 구체(Quake Bubble):** 반투명 화이트-시안 굴절/프레넬 구체가 주먹·치도 끝에 감기는 윈드업 예고.<br>② **대기 균열(Air Crack) 데칼/메시:** `QUAKE_PUNCH_CRACK` / `SEAQUAKE_TSUNAMI_RING` 폭발 순간 허공에 유리 깨지듯 방사형 흰 균열선 + 짧은 2프레임 임팩트.<br>③ **해진 링 안전지대 구분선:** `SEAQUAKE_TSUNAMI_RING` 내측 안전지대(`0.34x`, 반경 `4.28~4.62m`)를 선명한 시안/화이트 안전 링으로 강조해 "보스 발밑으로 들어가라"가 직관적으로 읽히게 구성. | `scripts/vfx_helper.gd` (`create_pve_telegraph_visual`)<br>`shaders/vfx_pve_telegraph.gdshader`<br>`scripts/camera_rig.gd` (짧은 수직 지진 카메라 펀치) |

---

## 2. 캠페인별 핵심 보스 & 19종 재활용 적 비주얼 폴리싱 우선순위

### Tier 1 — 3대 캠페인 피날레 거대 보스 (납품 영상 핵심 노출 대상)

| 캠페인 | 최종 거대 보스 | 스케일 (P1 → P2) | 현재 상태 (기존 자산) | `#4/#7/#16/#6` 추가 폴리싱 목록 |
| :--- | :--- | :---: | :--- | :--- |
| **위대한 항로 (S6)** | **백수 카이도우** (`OP_KAIDO` / `op_kaido`) | `2.48x → 2.73x` | `kanabo_hassaikai.glb`, `acc_onepiece_emperor.gd`, `awakening_kaido_dragon.gd` 보유 | ① 팔재계 곤봉 스파이크 실루엣·흑적 패왕색 번개 상시 림 강화.<br>② 거대 곡선 뿔 + 보라 깃털 망토 + 붉은 용 비늘 왼팔 문신 가독성 개선.<br>③ Phase 2 청룡 각성 시 `2.73x` 체급에서 지면 클리핑/호버 높이(`hover_offset`) 정합 및 `BOLO_BREATH_VOLLEY` 화염구름 3연쇄 예고 VFX 연결. |
| **정상전쟁 (S6)** | **흰수염 에드워드 뉴게이트** (`op_whitebeard`) | `2.45x → 2.70x` | `GRAVITY_HAMMER` 임시 리그 + `whitebeard_quake` 전용 패턴 4종 완료 | **위 1절 전체 적용 (최우선!)** — 초승달 콧수염 · 무라쿠모기리 나기나타 · 흰 선장 코트 · 흔들흔들 대기 균열 VFX. |
| **닌자대전 (S6)** | **만화경 이타치 · 완성체 스사노오** (`NARUTO_ITACHI` / `nr_itachi_susanoo`) | `2.38x → 2.69x` | `acc_naruto.gd`, `awakening_susanoo.gd`, `emped_susanoo_chakra.gdshader` 보유 | ① Phase 1: 아카츠키 흑적 구름 망토 + 붉은 사륜안 눈빛 + 까마귀 깃털 파티클.<br>② Phase 2: 주홍 완성체 스사노오 흉갑·텐구 투구·우측 **토츠카의 영검(화염 호리병검)**·좌측 **야타의 거울** 실루엣 명확화.<br>③ `AMATERASU_TRIO` 흑염 바닥 예고(보라-검정 불꽃 테두리) 가시성 보강. |

### Tier 2 — 구간 중보스 6인 (Stage 4~5 실루엣 직관성 강화)

| 캠페인·스테이지 | 중보스 | 매핑 `AccessoryId` | 핵심 원작 실루엣 포인트 (`#4/#7/#16`) |
| :--- | :--- | :--- | :--- |
| 위대한 항로 S4 / 정상전쟁 S3 | **아오키지 대장** | `ADMIRAL_ICE` | 흰 해군 정의 코트(파란 안감) + 이마 위 초록 수면안대 + 얼음 서리 팔 |
| 정상전쟁 S4 | **아카이누 대장** | `ADMIRAL_MAGMA` | 흰 해군 정의 코트(붉은 안감) + 흰 해군 모자 + 가슴 붉은 장미/하와이 셔츠 + 용암 주먹 글로우 |
| 위대한 항로 S4 / 정상전쟁 S3 | **키자루 대장** | `ADMIRAL_LIGHT` | 흰 해군 정의 코트(황금 안감) + 노란 줄무늬 수트 + 주황 틴트 선글라스 + 빛의 검 |
| 위대한 항로 S5 / 정상전쟁 S5 | **사황 샹크스** | `OP_SHANKS` | 붉은 머리카락 + 왼눈 3줄 흉터 + 검은 롱 망토 + `sword_gryphon_saber.glb` + 흑적 패기 오라 |
| 닌자대전 S4 | **선인 나루토 & 주인 사스케** | `RASENGAN_SCROLL`, `LIGHTNING_CLAW` | 나루토: 붉은 선인 망토 + 두루마리 + 눈가 주황 아이섀도 / 사스케: 흰 상의 + 보라 시메나와 허리띠 + `sword_kusanagi.glb` |
| 닌자대전 S5 | **윤회안 페인 천도** | `NARUTO_PAIN` | 주황 뾰족 머리 + 코 피어싱 + 동심원 윤회안 + 아카츠키 망토 + `rod_pain_chakra.glb` |

### Tier 3 — 19종 일반 스테이지 재활용 적 (Stage 1~3 실루엣 점검 목록)

| `AccessoryId` | 챌린지 등장 역할 | 기존 무기/파츠 GLB | 점검 포인트 |
| :---: | :--- | :--- | :--- |
| `FLAME_GAUNTLET` (0) | 화권 에이스 / 백수 간부 | `hat_ace_cowboy.glb` | 주황 카우보이 모자 + 붉은 구슬 목걸이 + 화염 주먹 |
| `RUBBER_FIST` (5) | 밀짚모자 루피 | `straw_hat_hero.glb` | 붉은 조끼 + 밀짚모자 + 고무 탄성 타격 잔상 |
| `WIND_KATANA` (4) | 삼도류 조로 | `katana_enma/kitetsu/wado.glb` | 초록 머리 + 허리 3검 + 입에 문 화도일문자(선택) |
| `OP_LAW` (10) | 트라팔가 로우 | `sword_kikoku_nodachi.glb` | 흰 점박이 털모자 + 노랑-검정 후드 + 장검 키코쿠 |
| `CYBER_BLADE` (1) | 파시피스타 경비병 PX-1 | `blade_cyber_plasma.glb` | 거대 상체 비율(`1.08~1.12x`) + 가슴/손바닥 광선 에미터 |
| `GRAVITY_HAMMER` (2) | 해군 거인 중장 / 백수 중갑병 | `hammer_gravity_core.glb` | `1.22~1.32x` 중갑 실루엣(흰수염과 색감 명확히 분리: 해군 네이비/강철) |
| `LOL_YASUO` (14) | 와노쿠니 낭인 / 풍둔 검객 | `katana_yasuo_wind.glb`, `pauldron_yasuo.glb` | 상투 머리 + 어깨 갑옷 + 청록 바람 검기 |
| `LOL_LEESIN` (15) | 체술 마스터 닌자 | 맨손/붕대 | 붉은 안대 + 손목 붕대 + 주황 체술 이펙트 |
| `LOL_ZED` (16) | 암부 그림자 / 아카츠키 척후 | `mask_zed_shadow.glb`, `claw_zed_shadow.glb` | 암부 가면 실루엣 + 암적색 그림자 표창 |
| `LOL_LUX` (17) | 해군 광선 포격병 / 광둔 술사 | `staff_lux_demacia.glb` | 황금 빛 지팡이 + 직선 광선(비유도 2발 캡) |

---

## 3. `#17 예시콤보·실전검수팀` & `#0 총괄` 납품 관문 검수 체크리스트

1. **연속 프레임 육안 검수 (공격→접촉→피격→복귀):**
   - `marineford` Stage 6 흰수염 `QUAKE_PUNCH_CRACK` / `NAGINATA_QUAKE_CLEAVE` / `SEAQUAKE_TSUNAMI_RING` 3패턴의 **예고 장판 → 발동 순간 → 후딜 반격 틈(0.9~1.1s)** 연속 프레임 확인.
   - `grand_line` Stage 6 카이도우 & `ninja_war` Stage 6 스사노오 이타치 Phase 1 → Phase 2 각성 전환(`<= 2.75x`) 지면 클리핑 0 확인.
2. **공개 URL IP 노출 차단 확인:**
   - 배포 후 `https://emped-team.github.io/emped/` 기본 접속 시 로비 상단에 `챌린지 캠페인` 버튼이 **완전 비노출**인지 확인.
   - `https://emped-team.github.io/emped/?lab=1` 접속 시에만 버튼이 노출되고 3캠페인 진입이 정상 동작하는지 확인.
3. **자동 검증 스위트 등록 (`tools/run_qa_parallel.ps1`):**
   - 총괄이 납품 관문 QA 목록에 `tests/verify_challenge_mode.gd` 추가 권장 (현재 `EXIT=0`, 14/14 PASS).
