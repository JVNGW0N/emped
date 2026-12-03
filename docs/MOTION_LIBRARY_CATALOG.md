# BioForge × HeroCraft 3D Motion Library Catalog (`483` Clips · 100% Commercial-Legal)

> **담당:** BioForge 스튜디오 `#4/#7 3D 아바타·모션·리깅팀` (`gemini-4-carbon-high`)  
> **상위 정본 마스터:** [`docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md`](art/ULTRA_SYNC_CHARACTER_PIPELINE.md)  
> **생성 파이프라인:** [`tools/import_mixamo_mocap.py`](../tools/import_mixamo_mocap.py) (Blender 5.3 CLI 274클립) · [`tools/retarget_cc0_motions.py`](../tools/retarget_cc0_motions.py) (CC0/CMU 120클립)  
> **기계식 매니페스트 & 본맵:** [`assets/models/animations/mixamo/mixamo_manifest.json`](../assets/models/animations/mixamo/mixamo_manifest.json) · [`bonemap_def_humanoid.tres`](../assets/models/animations/mixamo/bonemap_def_humanoid.tres) · [`bonemap_jbip_humanoid.tres`](../assets/models/animations/mixamo/bonemap_jbip_humanoid.tres)  
> **런타임 로더 / 조립기:** [`scripts/rig/motion_library_loader.gd`](../scripts/rig/motion_library_loader.gd) · [`scripts/rig/modular_avatar_assembler.gd`](../scripts/rig/modular_avatar_assembler.gd) · [`scripts/rig/combat_motion_choreographer.gd`](../scripts/rig/combat_motion_choreographer.gd)  
> **자동 QA 스위트:** [`tests/verify_motion_library.gd`](../tests/verify_motion_library.gd) · [`tests/verify_modular_avatar.gd`](../tests/verify_modular_avatar.gd)

---

## 1. 상업화 라이선스 감사 및 전체 모션 자산 총괄 (`483`종)

| 라이브러리 네임스페이스 | 소스 / 팩 구성 | 리소스 경로 | 클립 수 | 라이선스 (상업적 이용) | 용량 |
| :--- | :--- | :--- | :---: | :--- | :---: |
| **`mixamo_core_combat/*`** | Mixamo 공식 핵심 격투 단품 15종 | `assets/models/animations/mixamo/mixamo_core_combat.glb` | **15** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `1.19 MB` |
| **`mixamo_capoeira/*`** | Mixamo `Capoeira Pack` (발차기·회전·아크로바틱) | `assets/models/animations/mixamo/mixamo_capoeira.glb` | **39** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `4.24 MB` |
| **`mixamo_pro_melee_axe/*`** | Mixamo `Pro Melee Axe Pack` (맨손·중무기 난투) | `assets/models/animations/mixamo/mixamo_pro_melee_axe.glb` | **47** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `3.86 MB` |
| **`mixamo_action_adventure/*`** | Mixamo `Action Adventure Pack` (기동·낙법·점프) | `assets/models/animations/mixamo/mixamo_action_adventure.glb` | **22** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `1.56 MB` |
| **`mixamo_great_sword/*`** | Mixamo `Great Sword Pack` (대검·양손 베기) | `assets/models/animations/mixamo/mixamo_great_sword.glb` | **51** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `2.97 MB` |
| **`mixamo_pro_sword_shield/*`** | Mixamo `Pro Sword and Shield Pack` (검방·발도) | `assets/models/animations/mixamo/mixamo_pro_sword_shield.glb` | **51** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `2.82 MB` |
| **`mixamo_sword_shield/*`** | Mixamo `Sword and Shield Pack` (표준 한손검) | `assets/models/animations/mixamo/mixamo_sword_shield.glb` | **49** | **Adobe Mixamo Royalty-Free** (상업 게임 배포 허용) | `2.73 MB` |
| **`(base)`** | Quaternius Universal Animation Library (`UAL1`) | `assets/models/base_fighter.glb` | **46** | **CC0-1.0** (Public Domain · 상업 OK) | 내장 |
| **`ual2/*`** | Quaternius Universal Animation Library 2 (`UAL2`) | `assets/models/animations/combat_ual2.glb` | **43** | **CC0-1.0** (Public Domain · 상업 OK) | `7.64 MB` |
| **`kk/*`** | KayKit Character Animations (`sketchpunklabs/kaykit_char`) | `assets/models/animations/emped_kaykit_cc0.tres` | **90** | **CC0-1.0** (Public Domain · 상업 OK) | `2.64 MB` |
| **`cmu/*`** | CMU Graphics Lab Mocap BVH (`una-dinosauria/cmu-mocap`) | `assets/models/animations/emped_cmu_martial.tres` | **30** | **CMU Public Free License** (상업 무제한 허용) | `0.97 MB` |
| **총계** | **메쉬 0% 제거 경량 번들 (`X Bot.fbx` 6건 제외)** | — | **483** | **비상업 소스 / 외부 IP 잔재 `0`건** | — |

---

## 2. Mixamo 실모캡 Blender 5.3 리타게팅 규격 (`tools/import_mixamo_mocap.py`)

### 2.1 핵심 정규화 및 본 매핑 검증 결과 (`Godot 4.7.2-stable` 274/274 `PASS`)
1. **표준 `30 fps` & WebGL2 메쉬 완전 제거 (`Armature + Animation Only`):**
   - 각 `.zip` 팩 내부의 캐릭터 메쉬 파일(`X Bot.fbx` 6건, 각 `1.7 MB`)과 모든 폴리곤/머티리얼을 자동 제거하고 `36 B` 스킨 앵커만 남겨, **274개 실모캡 전량을 `19.38 MB` (핵심 전투 15종 `mixamo_core_combat.glb` 단 `1.19 MB`)** 로 압축했습니다.
   - 30개 손가락 본은 주먹/편 손 컬 포즈를 보존한 채 `0.008 rad` 구면선형보간(Slerp) 키 축약을 적용하고, 22개 핵심 전투/사지 본은 `0.0012 rad` 초정밀 `30 fps` 커브를 유지합니다.
2. **In-Place 수평 미끄러짐 `0.0000m` 제거 + 수직 `Y` 궤적 & 접지 정합:**
   - 원본 Mixamo `mixamorig:Hips`의 수평 드리프트(예: `Flying_Kick` `2.20m`, `Knocked_Down` `1.86m`, `au_to_role` `5.07m`)를 전 프레임 `0.0000m`(`max_xz_drift == 0.00000m` 실측 검증)로 고정했습니다.
   - 반면 수직 `Y` 높이 변화(점프 체공 `Flying_Kick` `hips_y = 1.375m`, 다운 착지 `Knocked_Down` `hips_y = 0.140m`, 기상 `Getting_Up` `0.140m → 0.804m`)는 다리 길이 비율 보정 및 접지 프레임 발바닥 높이(`Y = 0.015m`) 보정을 거쳐 100% 보존했습니다.
3. **3중 스켈레톤 100% 호환 (`base_fighter.glb` · `SkeletonProfileHumanoid` · `ModularAvatarAssembler`):**
   - 모든 `.glb` 트랙 경로는 `"Rig/Skeleton3D:DEF-*"` (`52`개 가동 본 + `30`개 5손가락 관절 완비)로 직결되어 현행 `SDCharacterRig`(`base_fighter.glb`)의 `AnimationPlayer`에 `add_animation_library()` 한 줄로 즉시 마운트됩니다.
   - Godot `SkeletonProfileHumanoid` 표준 52본 1:1 매핑 리소스([`bonemap_def_humanoid.tres`](../assets/models/animations/mixamo/bonemap_def_humanoid.tres), [`bonemap_jbip_humanoid.tres`](../assets/models/animations/mixamo/bonemap_jbip_humanoid.tres))가 동봉되어 있으며, 모듈형 남/여 마네킹(`J_Bip_*`)에서는 `ModularAvatarAssembler.mount_mixamo_animation_library()`가 런타임 글로벌 델타 쿼터니언 사영으로 15개 핵심 전투 모캡을 왜곡 0%로 구동합니다.

### 2.2 Wave 2 (`#1 전투·프레임` + `#7 리깅·모션`) 즉시 연동 가이드
- **라이브러리 마운트 방법 (`SDCharacterRig` / `MotionLibraryLoader` 동일 패턴):**
  `res://assets/models/animations/mixamo/mixamo_core_combat.glb` (필요 시 `mixamo_capoeira.glb`, `mixamo_pro_melee_axe.glb` 추가)를 `PackedScene`으로 인스턴스화한 뒤 내부 `AnimationPlayer`의 클립들을 `ap.add_animation_library("mixamo", lib)`로 등록하면 `"mixamo/Lead_Jab"` 등 아래 표의 정확한 클립명으로 즉시 재생됩니다.
- **`평범이 (Balanced)` 필수 전투 시퀀스 1:1 권장 매핑 (`CEO P0 §4` 기준):**
  - **`C1` (약 1타 잽):** `mixamo/Lead_Jab` — **왼주먹(`DEF-hand.L`)**, 타격 피크 **Frame `15` (`0.500s`)**, 전방 도달 `+0.826m`
  - **`C2` (약 2타 크로스):** `mixamo/Cross_Punch` — **오른주먹(`DEF-hand.R`)**, 타격 피크 **Frame `34` (`1.133s`)**, 전방 도달 `+0.839m`
  - **`C3` (약 3타 훅 피니시):** `mixamo/Hook_Punch` — **오른주먹(`DEF-hand.R`)**, 타격 피크 **Frame `34` (`1.133s`)**, 전방 도달 `+0.754m`
  - **`X1` (강 1타 발차기):** `mixamo/Roundhouse_Kick` (피크 **Frame `32` / `1.067s`**, 높이 `1.296m`) 또는 빠른 중단킥 `mixamo/Mma_Kick` (피크 **Frame `20` / `0.667s`**, 도달 `+0.896m`)
  - **`X2` / `C-C-X` (강 2타 / 바운드 발차기):** `mixamo/Chapa_Giratoria_2` — **오른발(`DEF-foot.R`)**, 회전 임팩트 피크 **Frame `54` (`1.800s`)**, 전방 도달 `+0.827m` *(또는 `mixamo_capoeira/chapa_2` Frame `20` / `0.667s`, `mixamo_capoeira/martelo_2` Frame `14` / `0.467s`)*
  - **어퍼컷 / 공중 돌진 / 헤비 스매시 (`뚱이` 호환):** `mixamo/Uppercut` (피크 **Frame `14` / `0.467s`**) · `mixamo/Flying_Kick` (피크 **Frame `11` / `0.367s`**, 체공 `hips_y = 1.375m`) · `mixamo/Mutant_Swiping` (피크 **Frame `39` / `1.300s`**)
  - **가드 / 부위별 피격 / 다운·기상:** `mixamo/Center_Block` · `mixamo/Head_Hit` · `mixamo/Hit_To_Body` · `mixamo/Stomach_Hit` · `mixamo/Knocked_Down` · `mixamo/Getting_Up`

---

## 3. 핵심 15종 개별 전투 모캡 정밀 프레임 명세 (`mixamo_core_combat.glb`)

> 전 클립 `30 fps` · `52/52` 본 매핑(`53` 트랙: `DEF-hips` 위치 1 + 전신·5손가락 회전 52) · Godot 4.7.2 헤드리스 재생 및 `XZ` 드리프트 `0.0000m` 검증 완료.

| 애니메이션 이름 (`clip_name`) | 원본 FBX | 프레임 (`@30fps`) | 길이 (`초`) | 주 타격/동작 부위 | 피크 프레임 (`0-idx`) | 피크 시각 (`초`) | 전방 도달 `+Z` (`m`) | 타격 높이 `Y` (`m`) | `Hips Y` 범위 (`m`) | 제거된 드리프트 | 검증 |
| :--- | :--- | :---: | :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Lead_Jab`** | `Lead Jab.fbx` | `55f` | **`1.800s`** | `left_hand` (`DEF-hand.L`) | **Frame `15`** | **`0.500s`** | `0.826m` | `0.873m` | `0.658 ~ 0.833` | `0.500m → 0` | `PASS` |
| **`Cross_Punch`** | `Cross Punch.fbx` | `61f` | **`2.000s`** | `right_hand` (`DEF-hand.R`) | **Frame `34`** | **`1.133s`** | `0.839m` | `1.384m` | `0.754 ~ 0.859` | `0.142m → 0` | `PASS` |
| **`Hook_Punch`** | `Hook Punch.fbx` | `66f` | **`2.167s`** | `right_hand` (`DEF-hand.R`) | **Frame `34`** | **`1.133s`** | `0.754m` | `1.290m` | `0.729 ~ 0.870` | `0.188m → 0` | `PASS` |
| **`Uppercut`** | `Uppercut.fbx` | `41f` | **`1.333s`** | `left_hand` (`DEF-hand.L`) | **Frame `14`** | **`0.467s`** | `0.637m` | `1.247m` | `0.733 ~ 0.894` | `0.102m → 0` | `PASS` |
| **`Roundhouse_Kick`** | `Roundhouse Kick.fbx` | `76f` | **`2.500s`** | `right_foot` (`DEF-foot.R`) | **Frame `32`** | **`1.067s`** | `0.841m` | `1.296m` | `0.773 ~ 1.003` | `0.645m → 0` | `PASS` |
| **`Mma_Kick`** | `Mma Kick.fbx` | `49f` | **`1.600s`** | `right_foot` (`DEF-foot.R`) | **Frame `20`** | **`0.667s`** | `0.896m` | `1.119m` | `0.811 ~ 0.982` | `0.426m → 0` | `PASS` |
| **`Flying_Kick`** | `Flying Kick.fbx` | `46f` | **`1.500s`** | `left_foot` (`DEF-foot.L`) | **Frame `11`** | **`0.367s`** | `0.896m` | `1.429m` | `0.700 ~ 1.375` | `2.197m → 0` | `PASS` |
| **`Chapa_Giratoria_2`** | `Chapa Giratoria 2.fbx` | `72f` | **`2.367s`** | `right_foot` (`DEF-foot.R`) | **Frame `54`** | **`1.800s`** | `0.827m` | `1.185m` | `0.673 ~ 0.960` | `1.486m → 0` | `PASS` |
| **`Mutant_Swiping`** | `Mutant Swiping.fbx` | `81f` | **`2.667s`** | `left_hand` (`DEF-hand.L`) | **Frame `39`** | **`1.300s`** | `0.794m` | `1.209m` | `0.627 ~ 0.852` | `0.727m → 0` | `PASS` |
| **`Center_Block`** | `Center Block.fbx` | `49f` | **`1.600s`** | 양팔 전면 가드 (`L/R Forearm`) | **Frame `35`** | **`1.167s`** | `0.561m` | `1.211m` | `0.755 ~ 0.822` | `0.105m → 0` | `PASS` |
| **`Hit_To_Body`** | `Hit To Body.fbx` | `41f` | **`1.333s`** | 몸통 피격 경직 | **Frame `15`** | **`0.500s`** | `0.612m` | `0.852m` | `0.743 ~ 0.866` | `0.183m → 0` | `PASS` |
| **`Head_Hit`** | `Head Hit.fbx` | `44f` | **`1.433s`** | 안면/상단 피격 젖혀짐 | **Frame `22`** | **`0.733s`** | `0.499m` | `1.118m` | `0.746 ~ 0.850` | `0.133m → 0` | `PASS` |
| **`Stomach_Hit`** | `Stomach Hit.fbx` | `37f` | **`1.200s`** | 복부 가격 숙여짐 경직 | **Frame `5`** | **`0.167s`** | `0.498m` | `1.160m` | `0.765 ~ 0.805` | `0.112m → 0` | `PASS` |
| **`Knocked_Down`** | `Knocked Down.fbx` | `85f` | **`2.800s`** | 후방 피격 다운 착지 | **Frame `31`** | **`1.033s`** | `0.804m` | `0.469m` | `0.140 ~ 0.882` | `1.857m → 0` | `PASS` |
| **`Getting_Up`** | `Getting Up.fbx` | `251f` | **`8.333s`** | 바닥 기상 복귀 | **Frame `158`** | **`5.267s`** | `0.802m` | `0.182m` | `0.140 ~ 0.804` | `0.752m → 0` | `PASS` |

---

## 4. `Capoeira Pack` 39종 격투·발차기·회피 전수 명세 (`mixamo_capoeira.glb`)

| 애니메이션 이름 (`clip_name`) | 프레임 | 길이 (`초`) | 루프 | 피크 프레임 (`시각`) | 도달 `+Z` / 높이 `Y` | 분류 및 추천 전투 용도 |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`armada`** | `50f` | `1.633s` | `NONE` | `f19` (`0.633s`) | `0.790m` / `1.353m` | 스탠딩 회전 뒤돌려차기 (`X1` / `X2` 발차기) |
| **`armada_to_esquiva`** | `123f` | `4.067s` | `NONE` | `f118` (`3.933s`) | `0.865m` / `1.181m` | 회전 발차기 후 낮은 회피 자세 연계 |
| **`bencao`** | `42f` | `1.367s` | `NONE` | `f8` (`0.267s`) | `0.851m` / `1.385m` | 빠른 정면 밀어차기 프론트 킥 (`0.27s` 고속 발동) |
| **`chapa_2`** | `38f` | `1.233s` | `NONE` | `f20` (`0.667s`) | `0.827m` / `1.293m` | 묵직한 옆차기/발바닥 찍어차기 (`X2` 바운드 후보) |
| **`chapa_giratoria`** | `91f` | `3.000s` | `NONE` | `f9` (`0.300s`) | `0.795m` / `0.901m` | 롱 스핀 백킥 변형 |
| **`chapa_giratoria_2`** | `72f` | `2.367s` | `NONE` | `f54` (`1.800s`) | `0.827m` / `1.185m` | 회전 옆차기 스매시 (`Core` 동명 클립과 동일 규격) |
| **`chapaeu_de_couro`** | `104f` | `3.433s` | `NONE` | `f4` (`0.133s`) | `0.924m` / `1.017m` | 땅 짚고 크게 휘두르는 아크로바틱 내려차기 (`BOUNCE!` 특화) |
| **`martelo_2`** | `40f` | `1.300s` | `NONE` | `f14` (`0.467s`) | `0.748m` / `1.508m` | `1.51m` 상단 고속 돌려차기 (날렵이·평범이 주력 하이킥) |
| **`martelo_3`** | `60f` | `1.967s` | `NONE` | `f6` (`0.200s`) | `0.953m` / `0.984m` | 스텝인 중단 돌려차기 |
| **`martelo_do_chau`** | `92f` | `3.033s` | `NONE` | `f7` (`0.233s`) | `1.001m` / `1.089m` | 바닥 짚고 솟구치는 그라운드 돌려차기 (기상 반격/다운기) |
| **`martelo_do_chau_sem_mao`** | `93f` | `3.067s` | `NONE` | `f21` (`0.700s`) | `0.947m` / `1.014m` | 노핸드 로우-하이 스핀 킥 |
| **`meia_lua_de_frente`** | `75f` | `2.467s` | `NONE` | `f5` (`0.167s`) | `1.031m` / `0.990m` | 정면 반달차기 (초승달 궤적 가드 압박) |
| **`meia_lua_de_compasso`** | `52f` | `1.700s` | `NONE` | `f45` (`1.500s`) | `0.969m` / `0.737m` | 양손 짚고 360° 컴퍼스 회전 발차기 (`1.70s` 실전 압축형) |
| **`meia_lua_de_compasso_back`** | `67f` | `2.200s` | `NONE` | `f16` (`0.533s`) | `1.016m` / `0.846m` | 후방 스텝 컴퍼스 회전차기 |
| **`pontera`** | `40f` | `1.300s` | `NONE` | `f5` (`0.167s`) | `0.960m` / `1.284m` | 앞발 끝 스냅 찌르기 킥 (`1.30s` 견제기) |
| **`queshada_1`** / **`queshada_2`** | `78f` / `61f` | `2.567s` / `2.000s` | `NONE` | `f18` / `f13` | `0.831m` / `0.834m` | 바깥쪽 대각선 초승달 스핀 킥 1·2 |
| **`rasteira_1`** / **`rasteira_2`** | `55f` / `75f` | `1.800s` / `2.467s` | `NONE` | `f51` / `f60` | `0.777m` / `0.871m` | 하단 다리 걸기 스윕 (`OTG` 땅긁기 / 하단 털기) |
| **`au`** / **`au_to_role`** | `88f` / `121f` | `2.900s` / `4.000s` | `NONE` | `f73` / `f26` | `0.953m` / `0.890m` | 측전 카트휠 회피 및 구르기 연계 |
| **`macaco_side`** / **`troca_1`** | `100f` / `156f` | `3.300s` / `5.167s` | `NONE` | `f84` / `f46` | `1.040m` / `0.989m` | 측면 백핸드스프링 곡예 기동 / 스탠스 전환 |
| **`esquiva_1` ~ `esquiva_5`** | `66~139f` | `2.167~4.600s` | `NONE` | `f5~f48` | `0.837~0.929m` | 상단 공격 흘리기 더킹·회피 5종 (`hips_y` `0.26~0.47m`) |
| **`ginga_forward` / `backward` / `sideways_1..2` / `variation_1..3`** | `35~115f` | `1.133~3.800s` | `LOOP` | — | — | 리듬 스텝 대기·전후좌우 풋워크 루프 7종 (+ `ginga_sideways_to_au`) |
| **`capoeira` / `capoeira_2` / `capoeira_3`** | `104~532f` | `3.433~17.700s` | `NONE` | `f7~f97` | `0.801~0.900m` | 승리 이모션·로비 쇼케이스용 연속 카포에라 시범 3종 |

---

## 5. 나머지 5대 Mixamo 장르별 팩 클립 인덱스 (`220`종)

> 각 클립의 개별 프레임·피크 시각·리치 상세 수치는 [`assets/models/animations/mixamo/mixamo_manifest.json`](../assets/models/animations/mixamo/mixamo_manifest.json)에 전수 수록되어 있습니다.

### 5.1 `mixamo_pro_melee_axe.glb` — 맨손·중무기 브롤러 난투 (`47`종 · `3.86 MB`)
- **강공격·회전·콤보 (10종):** `standing_melee_attack_downward`, `standing_melee_attack_horizontal`, `standing_melee_attack_backhand`, `standing_melee_attack_360_high`, `standing_melee_attack_360_low`, `standing_melee_attack_kick_ver_1`, `standing_melee_attack_kick_ver_2`, `standing_melee_combo_attack_ver_1`, `standing_melee_combo_attack_ver_2`, `standing_melee_combo_attack_ver_3`
- **방어·대형 피격·무장해제·도발 (12종):** `standing_block_idle` (`LOOP`), `standing_block_react_large`, `standing_react_large_from_front`, `standing_react_large_from_back`, `standing_react_large_from_left`, `standing_react_large_from_right`, `standing_react_large_gut`, `standing_react_death_backward`, `standing_react_death_forward`, `standing_disarm_over_shoulder`, `standing_disarm_underarm`, `standing_taunt_battlecry`, `standing_taunt_chest_thump`
- **맨손·무장 기동/점프/장착 (24종):** `standing_idle` (`LOOP`), `standing_idle_looking_ver_1..2`, `standing_walk_forward/back/left/right` (`LOOP`), `standing_run_forward/back/left/right` (`LOOP`), `standing_jump`, `standing_turn_left/right_90`, `crouch_idle` (`LOOP`), `crouch_to_standing_idle`, `unarmed_idle` (`LOOP`), `unarmed_idle_looking_ver_1..2`, `unarmed_walk_forward/back` (`LOOP`), `unarmed_run_forward/back` (`LOOP`), `unarmed_jump`, `unarmed_jump_running`, `unarmed_turn_left/right_90`, `unarmed_equip_over_shoulder`, `unarmed_equip_underarm`

### 5.2 `mixamo_action_adventure.glb` — 아크로바틱 낙법·점프·기동 (`22`종 · `1.56 MB`)
- `jumping_up`, `falling_idle` (`LOOP`), `falling_to_roll` (낙법 구르기), `hard_landing`, `running` (`LOOP`), `run_to_stop`, `walking` (`LOOP`), `left_turn`, `right_turn`, `idle` / `idle_2..5` (`LOOP`), `crouched_sneaking_left/right` (`LOOP`), `stand_to_cover` / `stand_to_cover_2`, `cover_to_stand` / `cover_to_stand_2`, `left_cover_sneak` / `right_cover_sneak` (`LOOP`)

### 5.3 `mixamo_great_sword.glb` — 양손 대검·중병기 (`51`종 · `2.97 MB`)
- `great_sword_attack`, `great_sword_slash` / `great_sword_slash_2..5`, `great_sword_high_spin_attack`, `great_sword_jump_attack`, `great_sword_slide_attack`, `great_sword_kick` / `great_sword_kick_2`, `great_sword_blocking` / `great_sword_blocking_2..3`, `great_sword_impact` / `great_sword_impact_2..5`, `great_sword_casting`, `great_sword_power_up`, `draw_a_great_sword_1..2`, `two_handed_sword_death` / `two_handed_sword_death_2`, `spell_cast`, `great_sword_idle` / `2..5` (`LOOP`), `great_sword_walk` / `2` (`LOOP`), `great_sword_run` / `2` (`LOOP`), `great_sword_strafe` / `2..4` (`LOOP`), `great_sword_crouching` / `2..6` (`LOOP`), `great_sword_jump` / `2`, `great_sword_turn` / `2`, `great_sword_180_turn` / `2`

### 5.4 `mixamo_pro_sword_shield.glb` (`51`종 · `2.82 MB`) & `mixamo_sword_shield.glb` (`49`종 · `2.73 MB`)
- `draw_sword_1..2` (`Pro` 전용), `sheath_sword_1..2`, `sword_and_shield_attack` / `2..4`, `sword_and_shield_slash` / `2..5`, `sword_and_shield_kick`, `sword_and_shield_block` / `2`, `sword_and_shield_block_idle` (`LOOP`), `sword_and_shield_crouch_block` / `2`, `sword_and_shield_crouch_block_idle` (`LOOP`), `sword_and_shield_impact` / `2..3`, `sword_and_shield_casting` / `2`, `sword_and_shield_power_up`, `sword_and_shield_death` / `2`, `sword_and_shield_idle` / `2..4` (`LOOP`), `sword_and_shield_walk` / `2` (`LOOP`), `sword_and_shield_run` / `2` (`LOOP`), `sword_and_shield_strafe` / `2..4` (`LOOP`), `sword_and_shield_crouch`, `sword_and_shield_crouch_idle` (`LOOP`), `sword_and_shield_crouching` / `2..3` (`LOOP`), `sword_and_shield_jump` / `2`, `sword_and_shield_turn` / `2`, `sword_and_shield_180_turn` / `2`

---

## 6. 기존 CC0 (`kk/*` 90종) & CMU 상업허용 무술 (`cmu/*` 30종) 인덱스 보존

### 6.1 `kk/*` — KayKit CC0 (`90`종 · `assets/models/animations/emped_kaykit_cc0.tres`)
- **근접 전투 (21종):** `Melee_1H_Attack_Chop`, `Melee_1H_Attack_Jump_Chop`, `Melee_1H_Attack_Slice_Diagonal`, `Melee_1H_Attack_Slice_Horizontal`, `Melee_1H_Attack_Stab`, `Melee_2H_Attack_Chop`, `Melee_2H_Attack_Slice`, `Melee_2H_Attack_Spin`, `Melee_2H_Attack_Spinning`, `Melee_2H_Attack_Stab`, `Melee_2H_Idle`, `Melee_Block`, `Melee_Block_Attack`, `Melee_Block_Hit`, `Melee_Blocking`, `Melee_Dualwield_Attack_Chop`, `Melee_Dualwield_Attack_Slice`, `Melee_Dualwield_Attack_Stab`, `Melee_Unarmed_Attack_Kick`, `Melee_Unarmed_Attack_Punch_A`, `Melee_Unarmed_Idle`
- **마법·원거리 (19종):** `Ranged_1H_Aiming/Reload/Shoot/Shooting`, `Ranged_2H_Aiming/Reload/Shoot/Shooting`, `Ranged_Bow_Aiming_Idle/Draw/Draw_Up/Idle/Release/Release_Up`, `Ranged_Magic_Raise/Shoot/Spellcasting/Spellcasting_Long/Summon`
- **기동·회피·소셜·각성 (50종):** `Dodge_Forward/Backward/Left/Right`, `Jump_Start/Idle/Land/Full_Short/Full_Long`, `Running_A/B/Strafe_Left/Strafe_Right`, `Walking_A/B/C/Backwards`, `Hit_A/B`, `Death_A/B`, `Throw`, `PickUp`, `Use_Item`, `Skeletons_Awaken_Standing/Floor`, `Skeletons_Taunt/Taunt_Longer` 등

### 6.2 `cmu/*` — CMU 상업허용 실사 무술·복싱·검술·아크로바틱 (`30`종 · `assets/models/animations/emped_cmu_martial.tres`)
- **발차기·공수 (13종):** `karate_front_kick`, `karate_roundhouse_kick`, `karate_side_kick`, `kick_front_right`, `kick_front_left`, `brawler_heavy_kick`, `combo_punch_and_kick`, `karate_lunge_punch`, `karate_knifehand_strike`, `karate_low_block`, `karate_elbow_combo`, `karate_kata_finisher`, `karate_heian_combo`
- **복싱·검술·곡예 (17종):** `martial_punch_strike`, `boxing_combo_a/b`, `boxing_sparring_a/b/c`, `boxing_jab_cross`, `boxing_hook_upper`, `punch_left_combo`, `punch_heavy_combo`, `brawler_punching`, `swordplay_slash_a/b/c`, `acro_cartwheel`, `acro_pirouette_spin`, `acro_dive_roll`
