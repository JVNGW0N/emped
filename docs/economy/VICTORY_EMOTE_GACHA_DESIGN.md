# HeroCraft (by BioForge) PVP 승리 · 도발 '비틱질' 이모션 랜덤박스 기획서

> **스튜디오 / 타이틀:** `BioForge` — **`HeroCraft`**  
> **작성 부서:** `#3 보상·상점·BM팀`  
> **관련 지시:** `2026-12-03_1600_shop_victory_emote_gacha_no_upgrade.md` · `2026-12-03_1603_emote_meme_synergy_insta_team_pipeline.md`  
> **구현 엔진:**  
> - `res://scripts/emote_gacha_catalog.gd` (`class_name EmoteGachaCatalog`)  
> - `res://scripts/progression_manager.gd` (`class_name ProgressionManager`, `ENABLE_GEAR_ENHANCEMENT_UI = false`)  
> - `res://scripts/rig/emote_animator.gd` (`class_name EmoteAnimator`)  
> **자동 검증:** `res://tests/verify_emote_gacha.gd` · `res://tests/verify_progression.gd`

---

## 1. 전략적 전환 요약 (Zero P2W · 비틱질 도파민 올인)

1. **장비 강화 상점 노출 중지 (`ENABLE_GEAR_ENHANCEMENT_UI = false`):**
   - PVP 공정성을 복잡하게 만들거나 진입 장벽이 되는 장비 스탯 강화 상점은 피처 플래그(`ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI = false`)로 UI에서 숨깁니다.
   - 기존 세이브 및 PVE 회귀 안전성을 위해 `ProgressionManager`의 강화 백엔드(`gold`, `enhance_stones`, `try_enhance_accessory()`, `get_match_stat_bonus()`)는 **100% 비파괴 하위 호환**으로 보존합니다.
2. **상점 100% 집중 대상 = PVP 승리 · 도발 '비틱질' 이모션 랜덤박스:**
   - 모든 이모션은 **`p2w: false` · `stat_bonus: 0`** (전투 능력치 영향 0%).
   - PVP 승리 시 패배한 상대 앞에서 카메라 클로즈업과 함께 자동 시전되거나, 전투 중 여유 타이밍에 수동 도발 키(`G`/`T`, 입력·피격 시 즉시 캔슬)로 시전하여 **승리의 도파민과 숏폼 바이럴 훅**을 극대화합니다.
3. **크로스팀 바이럴 플라이휠 (`#12/#17 인스타·밈팀` → `#3 상점·BM` → `#7 리깅` → `#10 음향`):**
   - 인스타 릴스·쇼츠·커뮤니티 최신 밈을 100% 저작권 안전한 오리지널 패러디 이모션으로 상시 공급합니다.
   - 1차 13종 라인업에 대표님 시드 2종(**`L을 가져가 스텝`**, **`크림치즈허니 스웨이`**)을 즉시 탑재합니다.

---

## 2. 재화 순환 구조 (Faucet & Sink)

```mermaid
flowchart LR
    subgraph FAUCET["이모션 코인 수급처"]
        INIT["신규/기존 계정 무료 지급 (+1,500)"]
        PVPW["PVP 승리 (+300)"]
        PVPP["PVP 참가/패배 (+180)"]
        PVEC["PVE 클리어 (+250) / 패배 (+120)"]
    end

    subgraph WALLET["전용 지갑 (emote_gacha)"]
        COIN["이모션 코인 (emote_coins)"]
        TOKEN["중복 마일리지 토큰 (emote_tokens)"]
    end

    subgraph SINK["소모 및 확정 획득"]
        PULL1["1회 랜덤박스 (150 코인)"]
        PULL5["5연차 랜덤박스 (700 코인 · 레어+ 1종 보장)"]
        PITY["15회 에픽+ / 30회 전설 미보유 확정 천장"]
        EXCH["토큰 확정 교환 (레어 120 / 에픽 200 / 전설 300)"]
    end

    INIT & PVPW & PVPP & PVEC --> COIN
    COIN --> PULL1 & PULL5
    PULL1 & PULL5 -->|중복 환급| TOKEN
    PULL1 & PULL5 -->|중복 코인 페이백| COIN
    PULL1 & PULL5 --> PITY
    TOKEN --> EXCH
```

| 항목 | 수치 | 비고 |
|---|---:|---|
| 초기 무료 테스트 코인 (`INITIAL_EMOTE_COINS`) | **1,500** | 신규 프로필 및 기존 세이브 마이그레이션 시 자동 지급 (즉시 5연차 2회+ 체험 가능) |
| 1회 뽑기 비용 (`EMOTE_PULL_1_COST`) | **150 코인** | 즉시 단발 체험 |
| 5연차 뽑기 비용 (`EMOTE_PULL_5_COST`) | **700 코인** | 50 코인 할인 + **최소 1종 이상 `레어+` 확정 보장** |
| PVP 승리 보상 (`EMOTE_REWARD_PVP_WIN`) | **+300 코인** | 1승당 2회 뽑기 가능 |
| PVP 참가/패배 보상 (`EMOTE_REWARD_PVP_PLAY`) | **+180 코인** | 패배해도 즉시 1회 뽑기 가능 |
| PVE 클리어 보상 (`EMOTE_REWARD_PVE_CLEAR`) | **+250 코인** | 챌린지·탑·레이드 공통 (`hq_training`은 0원 어뷰징 방지) |

---

## 3. 4티어 투명 확률 · 중복 보호 · 천장 · 토큰 교환

| 등급 (`tier`) | 표기명 | 컬러 (`HEX`) | 기본 확률 (`TIER_WEIGHTS`) | 보유 종수 | 종당 확률 | 중복 환급 (토큰 / 코인) | 토큰 정가 교환 (`exchange_emote_with_tokens`) |
|---|---|---|---:|---:|---:|---:|---:|
| `common` | **일반** | `#94A3B8` | **50.0%** | 2종 | 25.00% | `+35 토큰` / `+30 코인` | 60 토큰 *(기본 지급)* |
| `rare` | **레어** | `#38BDF8` | **30.0%** | 3종 | 10.00% | `+75 토큰` / `+60 코인` | **120 토큰** |
| `epic` | **에픽** | `#A855F7` | **15.0%** | 4종 | 3.75% | `+140 토큰` / `+100 코인` | **200 토큰** |
| `legendary` | **전설** | `#F59E0B` | **5.0%** | 4종 | 1.25% | `+280 토큰` / `+180 코인` | **300 토큰** |
| **합계** | — | — | **100.0%** | **13종** | **100.00%** | — | — |

### 천장(Pity) 규칙
1. **5연차 보장:** 5연차(`pull_emote_5x`) 중 앞 4회가 모두 `일반`이면 5회차는 무조건 **`레어` 이상**으로 승격됩니다.
2. **에픽+ 천장 (`emote_pity_epic >= 15`):** 누적 15회 동안 `에픽` 이상 미획득 시, **미보유 `에픽+` 이모션 1종 확정 지급** 후 `emote_pity_epic = 0` 초기화.
3. **전설 천장 (`emote_pity_legendary >= 30`):** 누적 30회 동안 `전설` 미획득 시, **미보유 `전설` 이모션 1종 확정 지급** 후 `emote_pity_legendary = 0` 및 `emote_pity_epic = 0` 초기화.
4. **중복 보호:** 이미 보유한 이모션이 나오면 등급별 **`emote_tokens` + `emote_coins` 페이백**을 즉시 지급하여 꽝 체감을 제거합니다.

---

## 4. 1차 오리지널 3체형 공용 비틱 이모션 13종 라인업

> **공통 보증:** 전 13종 **IP 안전 100% 오리지널**, **`p2w: false` / `stat_bonus: 0`**, **3체형(`body_agile` / `body_balanced` / `body_heavy`) + 19종 용병 공통 리깅 호환**.

| # | `id` | 등급 | 이름 | 비틱 대사 (`tagline`) | 길이 | SFX 키 | 카메라 줌 | 3D VFX 스타일 (`vfx_style`) | 핵심 모션 & 연출 |
|---:|---|---|---|---|---:|---|:---:|---|---|
| 1 | `emote_dust_shoulder` | 일반 *(기본)* | **어깨 먼지 툭툭** | `"땀도 안 났네~"` | 2.2s | `emote_taunt_spark` | - | `none` | 힙팝 자세로 좌우 어깨 먼지 번갈아 툭툭 털기 |
| 2 | `emote_yawn_stretch` | 일반 *(기본)* | **하품 & 기지개** | `"벌써 끝났어?"` | 2.4s | `emote_taunt_spark` | - | `none` | 손으로 입 가리고 크게 하품 후 양팔 하늘로 기지개 |
| 3 | `emote_slow_clap` | 레어 | **조롱 박수 짝짝짝** | `"어이구~ 잘 싸웠다~"` | 2.5s | `emote_taunt_spark` | - | `none` | 느긋한 3박자 조롱 박수 + 비웃는 고개 끄덕임 |
| 4 | `emote_come_on_finger` | 레어 | **손가락 까딱 도발** | `"더 덤벼봐~"` | 2.0s | `emote_taunt_spark` | - | `none` | 허리 손 + 오른팔 앞으로 뻗어 손끝 까딱 도발 |
| 5 | `emote_arms_crossed_no` | 레어 | **팔짱 끼고 고개 젓기** | `"아직 10년은 일러"` | 2.4s | `emote_taunt_spark` | - | `none` | 단단한 팔짱(뚱이 체형 클리핑 보정 포함) + 천천히 고개 젓기 |
| 6 | `emote_backflip_pose` | 에픽 | **백플립 히어로 착지** | `"가볍네, 가벼워!"` | 2.6s | `gacha_open_epic` | - | `none` | 웅크림 → 공중 360° 백플립 → 3점 히어로 착지 → 주먹 불끈 |
| 7 | `emote_shadow_boxing` | 에픽 | **쉐도우 복싱 원투 지목** | `"다음 타자는 너다!"` | 2.6s | `gacha_open_epic` | - | `none` | 잽·크로스·훅·어퍼컷 4연타 후 카메라 정면 지목 |
| 8 | `emote_air_guitar_star` | 에픽 | **무릎 슬라이딩 에어기타** | `"무대 찢었다!!"` | 2.8s | `gacha_open_epic` | - | `single_spotlight` | 단독 보라빛 스포트라이트 + 무릎 슬라이딩 헤드뱅잉 연주 |
| 9 | **`emote_take_the_l`** *(시드 #1)* | **에픽** | **L을 가져가 스텝** | `"L 챙겨가세요~"` | 3.2s | `emote_take_the_l` | **ON** | **`neon_l_hologram`** | 오른손 이마 `L` 고정 + 좌우 발 교차 깡충 스텝 + 머리 위 회전·점멸 3D 네온 시안/라임 `L` 홀로그램 |
| 10 | **`emote_cream_cheese_honey`** *(시드 #2)* | **전설** | **크림치즈허니 스웨이** | `"달달하게 발렸죠?~"` | 3.4s | `emote_cream_cheese_honey` | **ON** | **`sparkle_hearts`** | 더블타임 상체 바운스 + 8자 골반 스웨이 + 천진난만 손짓 + 솟구치는 3D 핑크·골드 하트 & 다이아 스파클 |
| 11 | `emote_golden_crown_throne` | **전설** | **황금 왕관 강림 & 패자 군림** | `"왕관의 무게를 견뎌라!"` | 3.4s | `emote_legendary_crown` | **ON** | **`golden_crown`** | 5첨탑 보석 3D 황금 왕관 강림·회전 + 이중 황금 오라 링 + 컨페티 폭죽 + 군주 제스처 |
| 12 | `emote_thunder_overlord` | **전설** | **천뢰 강림 패왕 포즈** | `"하늘도 내 편이다!!"` | 3.4s | `emote_legendary_thunder` | **ON** | **`thunder_overlord`** | 웅크림 기합 → 오른주먹 하늘 소환 + 먹선 3D 지그재그 번개 3줄기 + 8방향 바닥 균열 |
| 13 | `emote_spotlight_dance_party` | **전설** | **승리의 스포트라이트 댄스 파티** | `"오늘의 주인공은 나야!"` | 3.6s | `emote_legendary_dance` | **ON** | **`spotlight_dance`** | 디스코 스카이 포인트 → 360° 스핀 → V-스타 점프 피날레 + 3색 프리즘 스포트라이트 & 디스코 크리스탈 & 컨페티 |

---

## 5. 3체형 공용 리깅 & A등급 3D VFX 기술 규격 (`EmoteAnimator`)

- **3체형 적응 보정 (`body_agile` / `body_balanced` / `body_heavy`):**
  - `body_heavy` (`1.44×` 체형 + 배 메쉬): 가슴 앞 교차 동작(`arms_crossed_no`, `dust_shoulder`, `slow_clap`, `cream_cheese_honey`) 시 팔 각도 클리어런스(`arm_pad = +0.24`) 자동 확장으로 몸통 관통 0건.
  - `body_agile` (`0.66×` 민첩 체형): 점프·바운스 진폭 `1.14×`로 경쾌한 탄성 강화.
  - 머리 위 프롭 높이(`head_y`)를 체형별 키(`1.92 ~ 2.02m`)에 자동 정렬.
- **WebGL2 (`gl_compatibility`) 100% 무에러 & C급 뿌연 구체 원천 금지:**
  - 모든 3D VFX 프롭은 `SurfaceTool` 기반 커스텀 다면체(3D 하트, 4각 별 다이아몬드, 먹선 지그재그 로프트 번개, 5첨탑 왕관, 베벨 블록 `L`, 무캡 스포트라이트 원뿔)와 `RigMeshBuilder` 툰/메탈/발광 머티리얼로 제작하며 `cast_shadow = OFF`로 60fps 예산을 보호합니다.

---

## 6. 세이브 스키마 & Wave 28F UI/전투/멀티플레이 연동 계약

### 6.1 JSON 영구 저장 블록 (`user://emped_profile.json`)
```json
"emote_gacha": {
  "emote_coins": 1500,
  "emote_tokens": 0,
  "owned_emotes": ["emote_dust_shoulder", "emote_yawn_stretch"],
  "equipped_victory_emote": "emote_dust_shoulder",
  "equipped_taunt_emotes": ["emote_dust_shoulder", "emote_yawn_stretch"],
  "emote_pity_epic": 0,
  "emote_pity_legendary": 0,
  "emote_total_pulls": 0,
  "emote_pull_history": []
}
```
- 기존 세이브 파일에 `emote_gacha` 키가 없으면 로드 시 자동으로 `emote_coins = 1500` + 기본 2종을 부여합니다.

### 6.2 Wave 28F 호출 계약 (UI · 전투 · 멀티플레이)
- **상점 UI 숨김 분기:** `if ProgressionManager.ENABLE_GEAR_ENHANCEMENT_UI:` 로 기존 강화 탭 숨김.
- **뽑기 & 교환:** `pm.pull_emote_1x()` / `pm.pull_emote_5x()` / `pm.exchange_emote_with_tokens(emote_id)` / `pm.get_emote_state()`.
- **보관함 장착:** `pm.equip_victory_emote(emote_id)` / `pm.equip_taunt_emote(0 or 1, emote_id)`.
- **3D 미리보기 & 승리/도발 재생:**
  ```gdscript
  var vfx := EmoteAnimator.spawn_emote_vfx(fighter.sd_rig, emote_id)
  # 매 프레임:
  EmoteAnimator.apply_emote_pose(fighter.sd_rig, emote_id, elapsed, delta)
  EmoteAnimator.update_emote_vfx(vfx, elapsed, delta)
  # 종료/캔슬 시:
  EmoteAnimator.clear_emote_vfx(fighter.sd_rig)
  EmoteAnimator.reset_emote_pose(fighter.sd_rig)
  ```
- **멀티플레이 경량 동기화:** `EmoteGachaCatalog.get_net_emote_index(emote_id)` (`0..12` 정수 1바이트) ↔ `EmoteGachaCatalog.get_emote_id_by_net_index(idx)`로 상대 화면에서 동일한 이모션·VFX·사운드를 즉시 동기 재생합니다.
