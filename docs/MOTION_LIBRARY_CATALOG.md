# EMPED 3D Motion Library Catalog (`209` Clips · 100% Commercial-Legal)

> **담당:** Wave 12A — [4. 3D 모션 리타겟·확장 리드]  
> **생성 파이프라인:** `tools/retarget_cc0_motions.py`  
> **런타임 로더:** `scripts/rig/motion_library_loader.gd` (`MotionLibraryLoader` — 프로세스당 1회 정적 캐시 로드)  
> **전투 라우터:** `scripts/rig/combat_motion_choreographer.gd` (`CombatMotionChoreographer`)  
> **QA 스위트:** `tests/verify_motion_library.gd` (#16)

---

## 1. 상업화 라이선스 감사 및 총량 요약

| 라이브러리 네임스페이스 | 소스 / 저장소 | 리소스 파일 | 클립 수 | 라이선스 (상업적 이용) | 용량 |
| :--- | :--- | :--- | :---: | :--- | :---: |
| **`(base)`** | Quaternius Universal Animation Library (`Godot Standard`) | `assets/models/base_fighter.glb` | **46** | **CC0-1.0** (Public Domain · 상업 OK) | 내장 |
| **`ual2/*`** | Quaternius Universal Animation Library 2 | `assets/models/animations/combat_ual2.glb` | **43** | **CC0-1.0** (Public Domain · 상업 OK) | `7.64 MB` |
| **`kk/*`** | KayKit Character Animations (`sketchpunklabs/kaykit_char`) | `assets/models/animations/emped_kaykit_cc0.tres` | **90** | **CC0-1.0** (Public Domain · 상업 OK) | `2.64 MB` |
| **`cmu/*`** | CMU Graphics Lab Mocap BVH (`una-dinosauria/cmu-mocap`) | `assets/models/animations/emped_cmu_martial.tres` | **30** | **CMU Public Free License** (상업/연구 무제한 허용, `READMEFIRST.txt` 확인 완료) | `0.97 MB` |
| **합계** | — | — | **209** | **비상업 소스(Bandai Namco · SFU · LAFAN1 등) 0건** | — |

---

## 2. 정밀 쿼터니언 리타겟팅 파이프라인 (`tools/retarget_cc0_motions.py`)

### 2.1 글로벌 델타 회전 사영 (왜곡·축 뒤틀림 0%)
`base_fighter.glb`의 53본 스켈레톤은 `root` 본이 `-90° X` 회전(`lq=(-0.7071, 0, 0, 0.7071)`)되어 있으며, 팔 본(`DEF-upper_arm.L/R`)과 KayKit(`upperarm.l/r`)·CMU BVH(`LeftArm/RightArm`)의 로컬 본 롤 축이 서로 다릅니다.
따라서 로컬 오일러를 단순 복사하지 않고 **글로벌 Rest Pose 대비 회전 델타**를 목표 본 로컬 공간으로 정확히 사영합니다:

1. 소스 본의 T-Pose 글로벌 회전 $G_{\text{src}}^{\text{rest}}(b)$ 및 프레임 $t$ 글로벌 회전 $G_{\text{src}}(b, t)$ 계산  
   - KayKit: 각 GLB 내 `Rig_Medium|T-Pose` 0프레임 기준, `Rig_Medium -> root -> hips -> ...` 전체 계층 누적(360° 스핀이 포함된 `root` 회전 자동 반영).
   - CMU BVH: 2010 MotionBuilder 호환 `Frame 0` T-Pose 기준 + 하이라이트 구간(`[t_peak - pre, t_peak + post]`, 1.25~1.55초) 자동 추출 및 발차기/타격 방향 `+Z` Yaw 정규화.
2. 글로벌 델타 회전:  
   $$\Delta G_{\text{world}}(b, t) = G_{\text{src}}(b, t) \cdot \left(G_{\text{src}}^{\text{rest}}(b)\right)^{-1}$$
3. 타겟 `DEF-*` 본의 위상 정렬(부모→자식) 로컬 회전 복원:  
   $$G_{\text{tgt}}(b, t) = \Delta G_{\text{world}}(b, t) \cdot G_{\text{tgt}}^{\text{rest}}(b), \quad L_{\text{tgt}}(b, t) = \left(G_{\text{tgt}}(\text{parent}(b), t)\right)^{-1} \cdot G_{\text{tgt}}(b, t)$$
4. 연속 키프레임 반구 정렬(`dot(q_prev, q_cur) >= 0`)로 Slerp 반전 방지, `20 fps` 다운샘플링 및 무변동 트랙 키 축약.
5. `DEF-hips` 루트 위치 트랙: 물리 캡슐 이탈 방지를 위해 수평 `(X, Z)`는 `[-0.12, +0.12]` 제자리(in-place) 클램프, 수직 `Y`는 `[-0.35, +0.65]` 안전 범위 유지 후 `root` 로컬 공간으로 역변환.

### 2.2 22개 핵심 `DEF-*` 본 매핑 테이블
| `base_fighter.glb` 타겟 본 | KayKit (`Rig_Medium`) 소스 | CMU BVH 소스 | 비고 |
| :--- | :--- | :--- | :--- |
| `DEF-hips` | `hips` (계층상 `root` 스핀 포함) | `Hips` | `position_3d` + `rotation_3d` |
| `DEF-spine.001` | `slerp(hips, spine, 0.45)` | `slerp(Hips, LowerBack, 0.55)` | 허리 자연 보간 |
| `DEF-spine.002` | `spine` | `Spine` | 요추/중간 척추 |
| `DEF-spine.003` | `chest` | `Spine1` | 흉곽 |
| `DEF-neck` / `DEF-head` | `slerp(chest, head, 0.40)` / `head` | `Neck1` / `Head` | 시선·고개 꺾임 |
| `DEF-shoulder.L/R` | `slerp(chest, upperarm.l/r, 0.16)` | `slerp(Spine1, Left/RightArm, 0.16)` | 견갑 16% 연동 |
| `DEF-upper_arm.L/R` | `upperarm.l/r` | `LeftArm` / `RightArm` | 상완 |
| `DEF-forearm.L/R` | `lowerarm.l/r` | `LeftForeArm` / `RightForeArm` | 전완 |
| `DEF-hand.L/R` | `hand.l/r` (`wrist.l/r` 누적) | `LeftHand` / `RightHand` | 손목·장비 소켓 |
| `DEF-thigh.L/R` | `upperleg.l/r` | `LeftUpLeg` / `RightUpLeg` | 대퇴 |
| `DEF-shin.L/R` | `lowerleg.l/r` | `LeftLeg` / `RightLeg` | 하퇴 |
| `DEF-foot.L/R` / `DEF-toe.L/R` | `foot.l/r` / `toes.l/r` | `LeftFoot` / `LeftToeBase` (R 동일) | 접지·발차기 궤적 |

---

## 3. 전투 스타일별 신규 클립 라우팅 (`CombatMotionChoreographer`)

- **발차기 (`roundhouse_kick`, `air_dive_kick` — 리신·키자루·상디류 체술):**  
  `cmu/karate_roundhouse_kick`, `cmu/karate_side_kick`, `cmu/karate_front_kick`, `kk/Melee_Unarmed_Attack_Kick`
- **2H 중무기/대해머 (`heavy` — 카이도우·사황 중력해머):**  
  `kk/Melee_2H_Attack_Chop`, `kk/Melee_2H_Attack_Spin`, `kk/Melee_2H_Attack_Spinning`, `kk/Melee_2H_Attack_Slice`, `kk/Melee_2H_Attack_Stab`
- **쌍검/삼도류 (`dual_sword` — 조로·사이버 블레이드):**  
  `kk/Melee_Dualwield_Attack_Slice`, `kk/Melee_Dualwield_Attack_Chop`, `kk/Melee_Dualwield_Attack_Stab`, `kk/Melee_2H_Attack_Spinning`
- **한손검/발도술 (`sword` — 야스오·샹크스·로우):**  
  `kk/Melee_1H_Attack_Slice_Diagonal`, `kk/Melee_1H_Attack_Slice_Horizontal`, `kk/Melee_1H_Attack_Jump_Chop`, `kk/Melee_1H_Attack_Stab`, `cmu/swordplay_slash_a/b/c`, `ual2/Sword_*`
- **맨손 복싱/연타 (`jab_left`, `cross_right`, `uppercut_launch`, `rapid_flurry`, `overhead_slam`):**  
  `cmu/boxing_jab_cross`, `cmu/martial_punch_strike`, `cmu/boxing_hook_upper`, `cmu/punch_heavy_combo`, `cmu/karate_lunge_punch`, `kk/Melee_Unarmed_Attack_Punch_A`
- **마법/빔/차지/각성 도발 (`beam_cast`, `rasengan_charge`, `awakening`):**  
  `kk/Ranged_Magic_Shoot`, `kk/Ranged_Magic_Spellcasting`, `kk/Ranged_Magic_Summon`, `kk/Skeletons_Taunt`, `kk/Skeletons_Awaken_Standing`
- **가드/가드반격/회피/피격 (`guard_counter`, `dodge`, `hit_kind`):**  
  `kk/Melee_Block_Attack`, `cmu/karate_knifehand_strike`, `kk/Dodge_Forward/Backward/Left/Right`, `cmu/acro_dive_roll`, `kk/Hit_A`, `kk/Hit_B`

---

## 4. 전체 신규 클립 인덱스 (`120`종)

### 4.1 `kk/*` — KayKit CC0 (`90`종 · `emped_kaykit_cc0.tres`)
- **근접 전투 (`Med_CombatMelee`, 21종):**  
  `Melee_1H_Attack_Chop` (`1.100s`), `Melee_1H_Attack_Jump_Chop` (`1.367s`), `Melee_1H_Attack_Slice_Diagonal` (`1.033s`), `Melee_1H_Attack_Slice_Horizontal` (`1.400s`), `Melee_1H_Attack_Stab` (`1.633s`), `Melee_2H_Attack_Chop` (`1.667s`), `Melee_2H_Attack_Slice` (`1.133s`), `Melee_2H_Attack_Spin` (`2.433s`), `Melee_2H_Attack_Spinning` (`0.700s`), `Melee_2H_Attack_Stab` (`1.633s`), `Melee_2H_Idle` (`1.100s`, LOOP), `Melee_Block` (`1.100s`), `Melee_Block_Attack` (`1.100s`), `Melee_Block_Hit` (`1.100s`), `Melee_Blocking` (`1.100s`, LOOP), `Melee_Dualwield_Attack_Chop` (`1.300s`), `Melee_Dualwield_Attack_Slice` (`1.200s`), `Melee_Dualwield_Attack_Stab` (`1.633s`), `Melee_Unarmed_Attack_Kick` (`0.967s`), `Melee_Unarmed_Attack_Punch_A` (`1.200s`), `Melee_Unarmed_Idle` (`1.100s`, LOOP)
- **마법·원거리 (`Med_CombatRanged`, 19종):**  
  `Ranged_1H_Aiming` (`1.100s`, LOOP), `Ranged_1H_Reload` (`1.200s`), `Ranged_1H_Shoot` (`1.100s`), `Ranged_1H_Shooting` (`1.633s`), `Ranged_2H_Aiming` (`1.633s`, LOOP), `Ranged_2H_Reload` (`1.633s`), `Ranged_2H_Shoot` (`1.100s`), `Ranged_2H_Shooting` (`1.100s`), `Ranged_Bow_Aiming_Idle` (`1.867s`, LOOP), `Ranged_Bow_Draw` (`1.367s`), `Ranged_Bow_Draw_Up` (`1.367s`), `Ranged_Bow_Idle` (`1.600s`, LOOP), `Ranged_Bow_Release` (`1.367s`), `Ranged_Bow_Release_Up` (`1.400s`), `Ranged_Magic_Raise` (`2.133s`), `Ranged_Magic_Shoot` (`0.967s`), `Ranged_Magic_Spellcasting` (`0.700s`), `Ranged_Magic_Spellcasting_Long` (`2.567s`), `Ranged_Magic_Summon` (`4.333s`)
- **회피·기동 (`Med_MovementAdvanced`, 12종):**  
  `Crawling` (`1.100s`, LOOP), `Crouching` (`1.100s`, LOOP), `Dodge_Backward` (`0.433s`), `Dodge_Forward` (`0.433s`), `Dodge_Left` (`0.433s`), `Dodge_Right` (`0.433s`), `Running_HoldingBow` (`0.833s`, LOOP), `Running_HoldingRifle` (`0.833s`, LOOP), `Running_Strafe_Left` (`0.833s`, LOOP), `Running_Strafe_Right` (`0.833s`, LOOP), `Sneaking` (`2.167s`, LOOP), `Walking_Backwards` (`1.100s`, LOOP)
- **기본 이동·점프 (`Med_MovementBasic`, 10종):**  
  `Jump_Full_Long` (`2.367s`), `Jump_Full_Short` (`1.200s`), `Jump_Idle` (`1.100s`, LOOP), `Jump_Land` (`0.700s`), `Jump_Start` (`0.633s`), `Running_A` (`0.833s`, LOOP), `Running_B` (`0.833s`, LOOP), `Walking_A` (`1.100s`, LOOP), `Walking_B` (`1.100s`, LOOP), `Walking_C` (`1.633s`, LOOP)
- **피격·다운·소셜 (`Med_General`, 14종):**  
  `Death_A` (`0.833s`), `Death_A_Pose` (`0.080s`), `Death_B` (`2.667s`), `Death_B_Pose` (`0.080s`), `Hit_A` (`0.700s`), `Hit_B` (`0.900s`), `Idle_A` (`1.100s`, LOOP), `Idle_B` (`2.167s`, LOOP), `Interact` (`1.333s`), `PickUp` (`1.333s`), `Spawn_Air` (`1.333s`), `Spawn_Ground` (`1.333s`), `Throw` (`1.400s`), `Use_Item` (`1.633s`)
- **도발·각성·스페셜 (`Med_Special`, 14종):**  
  `EXPERIMENTAL_Medium_Transform` (`1.033s`), `Skeletons_Awaken_Floor` (`2.333s`), `Skeletons_Awaken_Floor_Long` (`3.867s`), `Skeletons_Awaken_Standing` (`1.033s`), `Skeletons_Death` (`2.033s`), `Skeletons_Death_Pose` (`0.080s`), `Skeletons_Death_Resurrect` (`2.733s`), `Skeletons_Idle` (`4.300s`, LOOP), `Skeletons_Inactive_Floor_Pose` (`0.080s`), `Skeletons_Inactive_Standing_Pose` (`0.080s`), `Skeletons_Spawn_Ground` (`3.600s`), `Skeletons_Taunt` (`1.067s`), `Skeletons_Taunt_Longer` (`3.033s`), `Skeletons_Walking` (`1.633s`, LOOP)

### 4.2 `cmu/*` — CMU 상업허용 실사 무술·복싱·검술·아크로바틱 (`30`종 · `emped_cmu_martial.tres`)
| 클립명 (`cmu/*`) | 원본 BVH | 길이 | 분류 | 용도 |
| :--- | :--- | :---: | :--- | :--- |
| `karate_front_kick` | `135/135_04.bvh` | `1.250s` | 발차기 | 앞차기(마에게리) |
| `karate_roundhouse_kick` | `135/135_07.bvh` | `1.300s` | 발차기 | 돌려차기(마와시게리) |
| `karate_side_kick` | `135/135_11.bvh` | `1.300s` | 발차기 | 옆차기(요코게리) / 다이브 킥 |
| `kick_front_right` | `144/144_05.bvh` | `1.250s` | 발차기 | 오른발 하이 킥 |
| `kick_front_left` | `144/144_09.bvh` | `1.250s` | 발차기 | 왼발 하이 킥 |
| `brawler_heavy_kick` | `143/143_24.bvh` | `1.250s` | 발차기 | 실전 난투 강킥 |
| `combo_punch_and_kick` | `141/141_14.bvh` | `1.400s` | 연계 | 펀치→발차기 콤보 |
| `karate_lunge_punch` | `135/135_09.bvh` | `1.350s` | 공수 | 오이츠키 정권 돌진 |
| `karate_knifehand_strike` | `135/135_10.bvh` | `1.350s` | 공수 | 수도치기 (이아이도/카운터) |
| `karate_low_block` | `135/135_05.bvh` | `1.350s` | 방어 | 게단바라이 하단 막기 |
| `karate_elbow_combo` | `135/135_02.bvh` | `1.450s` | 공수 | 엠피 팔꿈치·어퍼 연계 |
| `karate_kata_finisher` | `135/135_01.bvh` | `1.500s` | 공수 | 바사이 카타 피니셔 |
| `karate_heian_combo` | `135/135_06.bvh` | `1.450s` | 공수 | 평안초단 공방 연계 |
| `martial_punch_strike` | `002/02_05.bvh` | `1.250s` | 복싱/격투 | 정면 크로스 강타 |
| `boxing_combo_a` | `013/13_17.bvh` | `1.400s` | 복싱 | 잽-크로스 콤보 A |
| `boxing_combo_b` | `013/13_18.bvh` | `1.400s` | 복싱 | 훅-스트레이트 콤보 B |
| `boxing_sparring_a` | `014/14_01.bvh` | `1.450s` | 복싱 | 스파링 콤비네이션 A |
| `boxing_sparring_b` | `014/14_02.bvh` | `1.450s` | 복싱 | 스파링 위빙·반격 B |
| `boxing_sparring_c` | `014/14_03.bvh` | `1.450s` | 복싱 | 스파링 연속 연타 C |
| `boxing_jab_cross` | `015/15_13.bvh` | `1.400s` | 복싱 | 원투 빠른 잽-크로스 |
| `boxing_hook_upper` | `017/17_10.bvh` | `1.400s` | 복싱 | 어퍼컷·강훅 |
| `punch_left_combo` | `144/144_13.bvh` | `1.350s` | 복싱 | 왼손 연속 잽 |
| `punch_heavy_combo` | `144/144_20.bvh` | `1.350s` | 복싱 | 러시 난타 연타 |
| `brawler_punching` | `143/143_23.bvh` | `1.350s` | 복싱 | 브롤러 좌우 펀치 |
| `swordplay_slash_a` | `002/02_07.bvh` | `1.400s` | 검술 | 실사 한손검 베기 A |
| `swordplay_slash_b` | `002/02_08.bvh` | `1.400s` | 검술 | 실사 한손검 베기 B |
| `swordplay_slash_c` | `002/02_09.bvh` | `1.400s` | 검술 | 실사 발도/찌르기 C |
| `acro_cartwheel` | `144/144_01.bvh` | `1.550s` | 아크로바틱 | 측전 회피·기습 |
| `acro_pirouette_spin` | `005/05_06.bvh` | `1.550s` | 아크로바틱 | 360° 회전 스핀 |
| `acro_dive_roll` | `127/127_23.bvh` | `1.500s` | 아크로바틱 | 다이빙 구르기 회피 |
