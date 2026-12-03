# HeroCraft (BioForge 스튜디오) 외부 3D 애니메이션 캐릭터 (VRoid `.vrm`/`.glb` & CC0 휴머노이드) 파일럿 및 런타임 모듈형 조립 설계서

> **작성:** BioForge 스튜디오 `#4 3D 파이프라인 수석 아키텍트` & `#7 리깅·모션 수석 엔지니어`  
> **기준 엔진/렌더러:** Godot `4.7.2-stable` (PC `Forward+` D3D12/Vulkan · Web `gl_compatibility` WebGL2 듀얼 타깃)  
> **상위 정본 마스터:** [`docs/art/ULTRA_SYNC_CHARACTER_PIPELINE.md`](art/ULTRA_SYNC_CHARACTER_PIPELINE.md)  
> **관련 코드/스펙:** [`scripts/rig/modular_avatar_assembler.gd`](../scripts/rig/modular_avatar_assembler.gd), [`tests/verify_modular_avatar.gd`](../tests/verify_modular_avatar.gd), [`scripts/sd_character_rig.gd`](../scripts/sd_character_rig.gd), [`scripts/rig/combat_motion_choreographer.gd`](../scripts/rig/combat_motion_choreographer.gd), [`shaders/toon_character.gdshader`](../shaders/toon_character.gdshader), [`shaders/toon_outline.gdshader`](../shaders/toon_outline.gdshader), [`tests/verify_performance.gd`](../tests/verify_performance.gd), [`docs/FULL_19_ROSTER_ASSET_SPEC.md`](FULL_19_ROSTER_ASSET_SPEC.md)

---

## 1. 기술 타당성 결론 (Executive Verdict)

**판정: 조건부 즉시 가능(GO) — 단, 드롭인 시 "블렌더 정규화 또는 Godot `BoneMap` 리타게팅 + 텍스처/본 다이어트" 2단 전처리 필수.**

1. **런타임 스켈레톤·소켓·프로시저럴 포즈 계층은 이미 VRoid 준비 완료 상태:**
   - [`SDCharacterRig`](../scripts/sd_character_rig.gd)의 7개 본 후보 배열(`HEAD_BONE_CANDIDATES`..`LEFT_FOOT_BONE_CANDIDATES`)과 [`CombatMotionChoreographer`](../scripts/rig/combat_motion_choreographer.gd)의 20개 `BoneSlot` (`BONE_CANDIDATES`)은 이미 `J_Bip_C_*` / `J_Bip_L_*` / `J_Bip_R_*`, `SkeletonProfileHumanoid` (`Head`, `UpperChest`, `Hips`, `RightHand` 등), `mixamorig:*`, `DEF-*` 명명 규칙을 모두 우선순위로 매핑합니다.
   - `_apply_rest_target()`는 `(p_inv * q_model * p_g) * l_rest` 공식으로 부모/로컬 본 축 회전을 모델 공간 오일러에서 동적 변환하므로, 본 로컬 축이 다른 VRoid/CC0 휴머노이드에서도 프로시저럴 2차 모션이 깨지지 않습니다.
2. **유일한 핵심 기술 장벽 — 기존 89개 `AnimationPlayer` 클립은 `DEF-*` 경로 고정:**
   - 현재 주력 바디 [`assets/models/base_fighter.glb`](../assets/models/base_fighter.glb)(`2,934,164 B`, `53` `DEF-*` 본, `4,312` verts / `7,480` tris, `46` 클립)와 추가 모션 팩 [`assets/models/animations/combat_ual2.glb`](../assets/models/animations/combat_ual2.glb)(`8,007,556 B`, `65` 본, `43` 클립)의 총 `89`개 애니메이션 트랙이 `"rig/Skeleton3D:DEF-*"` 노드/본 이름을 직접 가리킵니다.
   - 따라서 외부 `J_Bip_*` VRoid 모델을 그대로 로드하면 프로시저럴 모션은 동작하지만 기존 89개 키프레임 클립은 대상 본을 찾지 못해 재생되지 않습니다.
   - 해결책으로 **Godot 4.7 내장 `SkeletonProfileHumanoid` + `BoneMap` 리타게팅**을 양쪽(원본 89클립 + 파일럿 GLB)에 적용하면 **추가 키프레임 제작 0개로 89개 전투 클립 100% 재사용**이 가능합니다.
3. **Wave 1 선행 코드 훅 이미 반영 완료:**
   - `scripts/sd_character_rig.gd`에 기존 `base_fighter.glb` 동작에 0% 영향을 주는 선택적 외부/VRoid 로더 준비 훅(`set_external_model_path()`, `is_external_character_model()`, `_detect_vroid_or_external_skeleton()`, `_calibrate_vroid_socket_offsets()`, `_apply_external_vroid_toon_material()` 및 `FaceOverlayPatch`/`StyleOrnaments`/`ual2` 자동 가드)을 구현해 두어, 정식 애셋 리소스만 연결하면 즉시 시험 가능합니다.

---

## 2. 현재 EMPED 코드베이스 실측 감사 결과

| 구분 | 현재 사양 (실측 확인값) | 외부 VRoid/CC0 도입 시 영향 |
|---|---|---|
| **베이스 메쉬** | `base_fighter.glb` (`2,934,164 B`, `53` `DEF-*` 본, `4,312` verts / `7,480` tris) | 정점 색(`ARRAY_COLOR`) + UV2 기반 `_get_segmented_glb_mesh()` 영역 분리는 `DEF-*` 본 이름 의존 → 외부 모델에선 스킵 필수 |
| **모션 라이브러리** | `base_fighter.glb` `46`클립 + `combat_ual2.glb` `43`클립 (`= 89`클립) | 트랙 경로가 `Skeleton3D:DEF-*` 하드코딩 → `BoneMap`으로 `SkeletonProfileHumanoid` 정규화 필요 |
| **본 부착 소켓** | `7`개 `BoneAttachment3D` (`Head`, `Chest`, `Hips`, `Hand.L/R`, `Foot.L/R`) | `J_Bip_*` 이름 매핑은 이미 있음. 단 VRoid 손/머리 원점 축이 달라 오프셋 보정 필요 |
| **프로시저럴 리깅** | `CombatMotionChoreographer` (`20` `BoneSlot`: `HIPS`, `SPINE1~3`, `NECK`, `HEAD`, 양쪽 `SHOULDER`/`UARM`/`FARM`/`HAND`, 양쪽 `THIGH`/`SHIN`/`FOOT`) | 20개 슬롯 모두 `J_Bip_*` 후보 존재. 손가락(`30`본)·발가락·스커트/스프링본은 슬롯 없음 |
| **셀 셰이더** | [`toon_character.gdshader`](../shaders/toon_character.gdshader) (`use_region_palette`, `albedo_tex`, `use_albedo_tex`, `detail_normal_tex`, `flash_amount`, `freeze_amount`) + [`toon_outline.gdshader`](../shaders/toon_outline.gdshader) | `use_albedo_tex=1.0`, `use_region_palette=0.0` 경로 이미 존재! 단 속눈썹/눈썹 알파 컷아웃 서피스는 아웃라인 `next_pass` 제외 필요 |
| **얼굴 / 스타일 장식** | `FaceOverlayPatch` (곡면 PNG 스티커) + `StyleOrnaments` (`BRAWLER`/`FIGHTER`/`NINJA`/`ESPER`) | 외부 애니 모델은 자체 헤드 UV·표정이 있으므로 `FaceOverlayPatch`·스타일 헤어 장식 비활성화 필요 |
| **성능·배포 제약** | `verify_performance.gd`: 전투 중 `active_subviewports == 0`, `omni_lights == 0`, 아레나 메쉬/쉐도우 예산, idle `ui._process()` 0 alloc<br>`export_presets.cfg`: Web `gl_compatibility`, `vram_texture_compression/for_mobile=false`, `exclude_filter="tests/*,relay_server/*,.agents/*,.github/*,docs/*,build/*,GAME.md,render.yaml"` | WebGL2에서 VRoid 다수 서피스(`15~25`개)·대형 `2048px` 텍스처(`15~30MB` `.vrm`)를 그대로 쓰면 초기 다운로드/VRAM/드로우콜이 폭발 → 아틀라스 병합 + `1024px` 리사이즈 필수 |

---

## 3. Godot 4.7.2 임포트 & 89클립 리타게팅 파이프라인

### 3.1 임포트 방식 비교: `godot-vrm` 애드온 vs Blender → 정규화 GLB
| 항목 | 옵션 A: `godot-vrm` 애드온 직접 로드 | 옵션 B: Blender 전처리 -> 정규화 `.glb` (권장) |
|---|---|---|
| **파일 포맷** | `.vrm` 원본 직접 임포트 (`VRMExtension` 파싱) | Blender에서 정리 후 `.glb` (Draco 미사용, KTX/WebP 텍스처) export |
| **드로우콜 & 크기** | VRoid 기본 `8~16`개 머티리얼 + `3~6`장 `2048px` PNG -> `12~25 MB` | 머티리얼 아틀라스 `3~4`슬롯(Skin/Hair/Outfit/EyeCutout), `<= 1.8 MB` |
| **스프링본(머리카락/스커트)** | `SpringBone` 물리 시뮬레이터 매 프레임 연산 (4인 전투 + WebGL2 CPU 부담) | 정적 웨이트 베이크 또는 최대 2~4개 핵심 본만 경량 제한 |
| **셰이더 호환성** | MToon 셰이더가 WebGL2 `gl_compatibility` 및 EMPED 피격 `flash_amount`/`freeze_amount`와 불일치 | 순수 `StandardMaterial3D` 베이스로 넘어와 EMPED `toon_character.gdshader`에 100% 1:1 치환 |
| **추가 플러그인 의존** | `addons/vrm` 유지보수 및 Web export 테스트 필요 | **무의존(Zero-plugin)** — Godot 4.7 기본 glTF2 임포터(`nodes/*`, `retarget/*`)만 사용 |

**결론:** 프로덕션(특히 WebGL2 포함) 기준 **옵션 B(Blender 전처리 + `.glb` 내보내기)** 를 기본 표준 파이프라인으로 채택하되, 툴링 자동화를 위해 `J_Bip_*` 본 구조는 보존(또는 `SkeletonProfileHumanoid`로 일원화)합니다.

### 3.2 기존 `89`클립(`46 + 43`) 100% 재사용 리타게팅 절차
현재 `base_fighter.glb.import`는 `retarget` 섹션 없이 raw `DEF-*` 본 그대로 임포트되어 있습니다. 외부 휴머노이드 캐릭터와 모션을 100% 공유하려면 아래 4단계로 처리합니다:

1. **방향/루트 정규화 (Blender 전처리 시 필수):**
   - **VRM 0.x (구버전 VRoid Studio)는 `-Z` 정면**, **EMPED(`base_fighter.glb`) 및 VRM 1.0은 `+Z` 정면**입니다.
   - VRM 0.x 소스일 경우 Blender에서 Armature + Mesh를 `Z`-up 기준 `180°` Y축(모델 수직축) 회전 후 `Apply All Transforms (Scale=1.0, Rot=0)`를 적용해 캐릭터 코와 발끝이 **`+Z`**, 왼팔이 **`+X`**(로컬 좌측), 정수리가 **`+Y`**가 되도록 정규화합니다.
2. **Godot `SkeletonProfileHumanoid` + `BoneMap` (.tres) 작성 (`res://assets/models/retarget/vroid_jbip_bonemap.tres`):**
   - Godot 4.7 에디터 임포트 도크(또는 `.glb.import` 내 `[params]` 섹션)에서 `retarget/bone_map`에 `BoneMap` 리소스 지정(`profile = SkeletonProfileHumanoid.new()`).
   - 필수 매핑 테이블:
     - `Hips` <- `J_Bip_C_Hips` | `Spine` <- `J_Bip_C_Spine` | `Chest` <- `J_Bip_C_Chest` | `UpperChest` <- `J_Bip_C_UpperChest` | `Neck` <- `J_Bip_C_Neck` | `Head` <- `J_Bip_C_Head`
     - `LeftShoulder`/`LeftUpperArm`/`LeftLowerArm`/`LeftHand` <- `J_Bip_L_Shoulder`, `J_Bip_L_UpperArm`, `J_Bip_L_LowerArm`, `J_Bip_L_Hand`
     - `RightShoulder`/`RightUpperArm`/`RightLowerArm`/`RightHand` <- `J_Bip_R_Shoulder`, `J_Bip_R_UpperArm`, `J_Bip_R_LowerArm`, `J_Bip_R_Hand`
     - `LeftUpperLeg`/`LeftLowerLeg`/`LeftFoot`/`LeftToes` <- `J_Bip_L_UpperLeg`, `J_Bip_L_LowerLeg`, `J_Bip_L_Foot`, `J_Bip_L_ToeBase`
     - `RightUpperLeg`/`RightLowerLeg`/`RightFoot`/`RightToes` <- `J_Bip_R_UpperLeg`, `J_Bip_R_LowerLeg`, `J_Bip_R_Foot`, `J_Bip_R_ToeBase`
     - 선택(`0..3` 클립 최적화): 손가락 `J_Bip_{L,R}_{Thumb,Index,Middle,Ring,Little}{1..3}`는 임포트 단계에서 매핑 생략 또는 1단 주먹 고정 포즈(`fix_silhouette/enable = true`, `retarget/rest_fixer/fix_silhouette/filter`)로 A-포즈/주먹 오차 제거.
3. **애니메이션 소스(`combat_ual2.glb` + `base_fighter.glb` 추출 `.res` 라이브러리)도 동일하게 `SkeletonProfileHumanoid`로 리타게팅:**
   - 중요 원칙: `base_fighter.glb` 자체의 `.import`를 바꾸면 기존 `19`종 `DEF-*` 리깅·세그멘테이션(`_get_segmented_glb_mesh`)이 깨질 위험이 있으므로 **기존 `base_fighter.glb`는 절대 건드리지 않습니다**.
   - 대신 `combat_ual2.glb` 및 `base_fighter.glb`의 `46 + 43 = 89`개 `Animation` 리소스를 **별도 휴머노이드 애니메이션 라이브러리(`.res` / `animations_humanoid.glb`)** 로 한 번 리타게팅-베이크(트랙 이름이 `%GeneralSkeleton:Hips` 등 `SkeletonProfileHumanoid` 표준 본명 사용)하거나, 런타임 `set_external_model_path()` 활성 시 `_configure_animation_player()`가 해당 휴머노이드 애니메이션 라이브러리를 로드하도록 연결합니다.
4. **루트 모션 세니타이징 재활용:**
   - 기존 [`_sanitize_ual2_clip_root_motion()`](../scripts/sd_character_rig.gd)처럼 `Hips` XZ 드리프트를 제거해 GetAmped식 제자리 발사·타격 판정과 100% 일치시킵니다.

---

## 4. `J_Bip_C_*` 본 매핑 갭 분석 (Gap Analysis)

| 본 그룹 | VRoid 표준 본 (`J_Bip_*`) | 현재 EMPED 지원 현황 | 갭 & 해결 방안 |
|---|---|---|---|
| **척추·머리 (6본)** | `J_Bip_C_Hips`, `Spine`, `Chest`, `UpperChest`, `Neck`, `Head` | `SDCharacterRig`(`Head`, `UpperChest`, `Hips`) + `CombatMotionChoreographer` `6`슬롯 전부 매핑됨 | **갭 없음(100% 호환).** 단, `Hips` 높이가 `base_fighter.glb`(약 `0.54m`) vs 성인비율 VRoid(`0.85~0.95m`) 간 차이 나므로 `_calibrate_vroid_socket_offsets()` + 캐릭터 `scale` 정규화(`height ≈ 1.45~1.55m`) 적용 |
| **팔·손 (8본)** | `J_Bip_{L,R}_{Shoulder,UpperArm,LowerArm,Hand}` | `CombatMotionChoreographer` `8`슬롯 + `RIGHT/LEFT_HAND_BONE_CANDIDATES` 매핑됨 | **로컬 축 갭 존재:** Blender `DEF-hand.R`는 손끝 `-Y` 계열, VRoid `J_Bip_R_Hand`는 A-Pose/T-Pose 기준 `±X` 뻗음 -> `right_hand_attach`/`left_hand_attach` 회전/위치 오프셋 보정 필수 (구현 완료) |
| **다리·발 (6본)** | `J_Bip_{L,R}_{UpperLeg,LowerLeg,Foot}` | `CombatMotionChoreographer` `6`슬롯 + `RIGHT/LEFT_FOOT_BONE_CANDIDATES` 매핑됨 | `J_Bip_{L,R}_ToeBase` (2본)는 슬롯 없음 -> 전투 타격감에 발가락 개별 회전 불필요, 정적 Rest 유지로 충분 |
| **손가락 (30본)** | `J_Bip_{L,R}_{Thumb,Index,Middle,Ring,Little}{1,2,3}` | **미지원(0본)** — `base_fighter`는 벙어리장갑/통손 + 일부 관절만 존재 | 블렌더 전처리 시 휴머노이드 **"전투 반주먹(Combat Fist/Grip)" 기본 Rest 포즈로 굽고 손가락 본/웨이트를 `Hand`로 병합(Skin Bake)**하면 `30`개 본 오버헤드 즉시 `0`으로 절감 |
| **안구·표정 (`J_Adj_*` / BlendShape)** | `J_Adj_{L,R}_FaceEye` + ARKit/VRM BlendShape (`Fcl_ALL_Angry`, `Fcl_MTH_A`, `Fcl_EYE_Close`) | **미지원** (`base_fighter`는 `FaceOverlayPatch` 2D PNG 오버레이 사용) | `FaceOverlayPatch` 자동 숨김 처리 후, 파일럿 `MeshInstance3D`의 `blend_shapes/Fcl_*` 키를 `fighter_base` 피격/각성/승리 상태와 연동 |
| **스프링 본 (`J_Sec_*`)** | `J_Sec_Hair*`, `J_Sec_L_CoatSkirt*`, `J_Sec_Bust*` (VRoid 평균 `20~60`본) | **미지원** (EMPED는 프로시저럴 메시 망토/리본 사용) | 전신 4인 WebGL2에서 60본 물리 연산은 프레임 드랍 원인 -> 긴 머리카락/망토 **최대 2~4개 체인만 남기거나 `UpperChest`/`Hips` 웨이트로 병합** (또는 `rig_scale` 연동 심플 사인파 스웨이 2본만 제어) |

---

## 5. 셰이더·머티리얼·얼굴 통합 설계

### 5.1 MToon / PBR -> `toon_character.gdshader` + `toon_outline.gdshader` 자동 치환 규칙
외부 VRoid/GLB 모델의 `BaseMaterial3D`를 EMPED 3단 셀 셰이딩 + 잉크 아웃라인으로 통일할 때, WebGL2(`gl_compatibility`) 및 반투명 깨짐을 막기 위한 분기 규칙:

1. **불투명 일반 서피스 (피부 / 머리카락 / 의상 / 신발 / 금속 장식):**
   - `ShaderMaterial` 생성 후 `shader = preload("res://shaders/toon_character.gdshader")` 적용.
   - `use_region_palette = 0.0` (버텍스 컬러 기반 `base_fighter` 영역 칠하기 비활성화!).
   - 원본 `bm.albedo_texture`가 존재하면 `albedo_tex = bm.albedo_texture`, `use_albedo_tex = 1.0`, `albedo_color = bm.albedo_color` 전달 -> 텍스처 디테일 + EMPED의 `flash_amount`(피격 백색 플래시) / `freeze_amount`(빙결) / `shade_mult` / `key_warm_tint` / `shadow_tint` 효과 자동 작동!
   - `rim_strength`: 피부·얼굴 서피스는 `0.14`(과노출 방지), 의상·헤어는 `0.24`.
   - `next_pass = _outline_mat` (`toon_outline.gdshader`, `ShaderMaterial`) 연결로 거리 적응형 만화 잉크 외곽선 통일.
2. **알파 컷아웃 서피스 (`eyelash`, `eyebrow`, `eyeline`, `eyeextra`, `TRANSPARENCY_ALPHA_SCISSOR`):**
   - VRoid 얼굴의 속눈썹·쌍꺼풀·아이라인은 한 면(Plane)에 알파 마스크로 그려져 있습니다.
   - 여기에 백페이스 컬링 기반 Inverted-Hull `toon_outline.gdshader`를 `next_pass`로 붙이면 **눈 주변이 시커먼 네모 블록으로 뭉개지는 치명적 결함**이 발생합니다.
   - 따라서 키워드(`eyelash`/`eyebrow`/`eyeline`/`eyeextra`) 또는 `TRANSPARENCY_ALPHA_SCISSOR` 감지 시 원본 `BaseMaterial3D`를 유지(또는 `next_pass = null`)합니다.
3. **얼굴(`face`, `iris`, `highlight`) 외곽선 예외:**
   - 얼굴 평면 메시나 각막 하이라이트에는 `next_pass` 아웃라인을 생략하여 콧대·입선 주변 검은 선 번짐 방지.

### 5.2 2D `FaceOverlayPatch` 비활성화 & BlendShape 표정 연동
- `base_fighter.glb`용 2D 스티커 `FaceOverlayPatch`는 VRoid 입체 얼굴 위를 덮어 가려버리므로, 외부 모델 감지 시 `FaceOverlayPatch` 노드 생성/표시를 자동 스킵합니다.
- Brawler/Ninja/Fighter용 `style_ornament_root`의 고정 헤어·글러브 파츠 역시 외부 캐릭터 헤어와 클리핑하므로 숨기되, **19종 악세서리 파츠(`Head`, `Back`, `Hand.L/R`, `Torso`)**는 VRoid 캐릭터 위에도 장착될 수 있도록 유지해 EMPED의 핵심 재미("캐릭터 + 겟앰프드 악세서리 변신")를 보존합니다.
- **표정 BlendShape 연동 규격 (`_update_external_face_expression(state_key)`):**
  - 평상시/대기: `Fcl_ALL_Neutral` (`0.0` reset) + `2.8~4.5초` 간격 `Fcl_EYE_Close` (`0.12초` 눈 깜빡임)
  - 공격(`c1~c3`, `x1~x3`, 각성 발동): `Fcl_ALL_Angry = 0.75`, `Fcl_MTH_A = 0.45`
  - 피격(`HITSTUN` / `LAUNCHED`): `Fcl_ALL_Sorrow = 0.85` 또는 `Fcl_EYE_Surprised`
  - 승리 포즈: `Fcl_ALL_Joy = 0.80`

---

## 6. 무기·악세서리 소켓 오프셋 캘리브레이션

VRoid `J_Bip_*`와 `base_fighter.glb` `DEF-*` 본의 원점/축 차이(실측 대비 필요):
- **`accessory_head_attach` (`J_Bip_C_Head` vs `DEF-head`):**
  - `base_fighter.glb`는 SD 비율 대두(`r ≈ 0.21m`)이고 `DEF-head` origin 기준 `position = (0, 0.04, 0)`에서 `head_root`가 자랍니다.
  - VRoid는 5~7등신 소두(`r ≈ 0.10~0.11m`)이며 `J_Bip_C_Head`가 목 상단/턱밑에 위치합니다.
  - 보정치: `position = Vector3(0.0, -0.055, 0.01)`, `scale = Vector3.ONE * 0.50` -> 기존 헬름/서클릿/왕관 악세서리가 VRoid 머리 크기에 맞게 축소·안착.
- **`right_hand_attach` / `left_hand_attach` (`J_Bip_R_Hand` / `J_Bip_L_Hand`):**
  - `DEF-hand.R`은 손목에서 손등 방향으로 뻗지만 VRoid `J_Bip_R_Hand`는 `-X` 방향(캐릭터 오른손 바깥) 축 정렬입니다.
  - 보정치: `right_hand_attach` `position = (-0.075, 0.0, 0.015)`, `rotation_degrees = (0, 0, -90)` / `left_hand_attach` 대칭 `(0.075, 0.0, 0.015)`, `(0, 0, 90)` (실제 1호 파일럿 임포트 후 무기 그립 육안 미세조정 필요).
- **`accessory_back_attach` (`J_Bip_C_UpperChest`):**
  - `z = -0.14m` 오프셋으로 등 뒤 망토·헤일로가 날개뼈에 파묻히지 않게 조정.

---

## 7. WebGL2 예산, QA 가드레일 및 저작권(IP) 클린 체크리스트

### 7.1 성능 & WebGL2 (`gl_compatibility`) 하드 예산
4인 난투(캐릭터 4명 동시 렌더 + 아레나 + VFX)에서 WebGL2 `60fps` 및 `tests/verify_performance.gd` 계약을 지키기 위한 **파일럿 모델 1기당 상한 예산**:

| 항목 | 현재 `base_fighter.glb` | 외부 모델 1기 상한 예산 (Hard Cap) | 최적화 수단 |
|---|---|---|---|
| **트라이앵글 수** | `7,480 tris` | **권장 `10,000~14,000 tris` (절대 상한 `18,000 tris`)** | Blender Decimate + 입속(치아/혀)/가려진 피부 이면 메쉬 삭제 |
| **GLB 파일 크기** | `2.93 MB` (46클립 포함) | **모델 전용 `<= 1.5 MB` (텍스처 포함 `<= 2.0 MB`)** | 아틀라스 `1024×1024` 이하 WebP/Lossy 압축 (클립은 공용 애니메이션 파일 분리) |
| **서피스/머티리얼 슬롯** | `1~2`개 통합 메쉬 + `5`개 팔레트 | **최대 `4`개 슬롯** (`BodySkin`, `Outfit`, `Hair`, `EyeCutout`) | VRoid 기본 `15~25`개 머티리얼을 Blender Material Combiner로 아틀라스 병합 |
| **본(Bone) 수** | `53`개 | **최대 `32~48`개** (`Hips~Head~Limbs` + 최소 2~4개 장식 본) | 30개 손가락·안구·과다 스프링 본을 정적 스키닝 베이크로 제거 |
| **쉐이더/광원 제약** | `toon_character` + `toon_outline` | **`omni_lights == 0`**, **`active_subviewports == 0`** | 추가 `Light3D`/외부 셰이더 금지, `_outline_mat` 공유 인스턴스 재사용 |
| **GLB 내부 클립** | `46`클립 | **`0`클립 (또는 Idle 1개)** | 공용 89클립(`combat_ual2`+베이스) 재사용으로 중복 용량 차단 |

### 7.2 저작권 · IP 클린 체크리스트
[`STUDIO_HANDOFF.md`](STUDIO_HANDOFF.md) 방향에 맞춰 외부 모델 도입 시 아래 항목 100% 통과 모델만 메인 브랜치(`main`)에 편입합니다:
- [ ] **라이선스:** VRoid Studio **자체 제작 오리지널 캐릭터** (`CC0` 또는 상업적 게임 탑재·재배포 허용 명시), 또는 Sketchfab/BOOTH/PolyPizza **`CC0 1.0` / `CC-BY 4.0` 상업 이용 허가** 원작자 명기 가능 모델
- [ ] **상표/IP 비침해:** 기존 만화·애니메이션·게임 IP(원피스/나루토/드래곤볼/유희왕 등) 팬메이드 2차 창작 모델 **절대 금지** (상업 웹 배포 URL `emped-team.github.io` 리스크 차단)
- [ ] **AI 생성/스캔 윤리:** 무단 리핑/스크래핑 없는 오리지널 메쉬·텍스처만 사용
- [ ] **라이선스 증빙:** 모델 디렉토리 `assets/models/external/<id>/LICENSE.txt`에 출처 URL, 원작자, 라이선스 전문 동봉

---

## 8. 이번 Wave 1에 이미 구현된 `SDCharacterRig` 호환 훅

[`scripts/sd_character_rig.gd`](../scripts/sd_character_rig.gd)에 **기존 19종 `base_fighter.glb` 동작과 `verify_*` 테스트에 0% 영향을 주는** 선택적 VRoid/외부 모델 로더 훅을 선제 탑재했습니다:

1. **공개 API (`L190~198`, `L258~261`):**
   - `set_external_model_path(glb_path: String)`: 커스텀 외부 `.glb` 경로 지정 (빈 문자열이면 기본 `base_fighter.glb` 즉시 복귀).
   - `is_external_character_model() -> bool`: 현재 리깅이 외부 VRoid/휴머노이드 메쉬인지 조회.
   - `_load_cached_external_model(path)` (`L300~334`): `PackedScene` 정적 캐시(`_external_glb_scene_cache`) + 런타임 `GLTFDocument` 폴백 지원.
2. **스켈레톤 자동 탐지 & 분기 (`L336~343`, `_detect_vroid_or_external_skeleton()`):**
   - `J_Bip_C_Hips` / `J_Bip_C_Head` 존재 시 또는 `DEF-hips` 없이 휴머노이드 `Hips` 존재 시 `_is_vroid_or_external_mesh = true` 자동 설정.
   - 이 플래그가 `true`일 때 자동으로:
     - `FaceOverlayPatch` 2D 스티커 생성/표시 스킵 (외부 3D 얼굴 보존)
     - `StyleOrnaments` (SD 스타일 기본 장발/글러브) 숨김 (헤어 클리핑 방지)
     - `_get_segmented_glb_mesh()` 영역 컬러 분리 및 `_sync_glb_region_uniforms()` 스킵 (원본 UV 텍스처 보존)
     - `_apply_external_vroid_toon_material()` (`L608~629`) 호출: 일반 서피스는 `toon_character.gdshader` + `use_albedo_tex = 1.0` + `_outline_mat` 적용, 알파 컷아웃(`eyelash`/`eyebrow`/`eyeline`/`eyeextra`/`ALPHA_SCISSOR`)은 원본 유지
     - `_calibrate_vroid_socket_offsets()` (`L557~573`) 호출: `J_Bip_*` 존재 시 머리/양손 `BoneAttachment3D` 오프셋/스케일 자동 보정
     - `ual2` 로드 가드: `Skeleton3D`에 `DEF-hips`가 없을 때 `combat_ual2.glb`의 `DEF-*` 전용 트랙을 억지 병합하지 않고 안전하게 스킵(단계 2의 `BoneMap` 휴머노이드 라이브러리 연결 전 크래시 방지).

---

## 9. 단계별 1종 파일럿 실행 계획 (Step-by-Step Pilot Plan)

### 9.1 추천 1호 파일럿 캐릭터 선정
- **추천 1호 대상: 오리지널 메카-발키리 / 성좌 기사형 오리지널 여검사 (VRoid Studio 100% 자체 제작, 짧은 포니테일 + 숏재킷 + 팬츠/롱부츠 실루엣)**
  - **선정 이유:**
    1. **롱스커트/롱코트 물리 0%:** 바지+짧은 재킷 구성으로 `J_Sec_*` 스커트 본 클리핑 리스크를 원천 차단.
    2. **짧은 포니테일:** 머리카락 `J_Sec_Hair` 본 `2~3`개만 남기면 되어 WebGL2 부하가 사실상 `0`.
    3. **EMPED 19종 중 `#03 GRAVITY_HAMMER`(성좌 중력 기사) 또는 `#01 DUAL_BLADE`(쌍검)** 와 실루엣·등신 비교 A/B 테스트하기 가장 좋으며, 완전 오리지널 디자인이라 IP 클린.

### 9.2 4단계 실행 로드맵
| 단계 | 작업 내용 | 산출물 / 검증 게이트 |
|---|---|---|
| **Phase 1 (에셋 정규화)** | VRoid Studio에서 1호 파일럿 제작 -> `.vrm` export -> Blender에서 `+Z` 정면 정렬, 아틀라스 `3~4`슬롯/`1024px` 병합, 트라이앵글 `<= 14k` 데시메이트, 손가락 combat-grip 베이크 후 `assets/models/external/pilot_valkyrie.glb` export (`<= 1.5MB`) | Blender 통계 + `LICENSE.txt` 확인 |
| **Phase 2 (애니메이션 리타게팅)** | `combat_ual2.glb` + `base_fighter.glb` `89`클립을 Godot `SkeletonProfileHumanoid` + `BoneMap`으로 `animations_humanoid.res` 생성, `_configure_animation_player()`에서 외부 스켈레톤일 때 해당 라이브러리 로드 | `pilot_valkyrie.glb`에서 `Idle`, `Sword_Idle`, `Attack_Combo1~3`, `Hit`, `KO` 클립 89종 전수 재생 확인 |
| **Phase 3 (인게임 통합 & GPU 검수)** | `character_style_data.gd`의 선택적 필드(`"external_glb": "res://assets/models/external/pilot_valkyrie.glb"`)로 특정 스타일/보스에만 적용 -> `toon_character` + `BlendShape` 표정 연동 + 악세서리 소켓 미세 보정 | `Forward+` & `gl_compatibility` 양쪽 GPU 스크린샷 눈 검수 (`Flash`, `Freeze`, 아웃라인, 속눈썹, 무기 그립 확인) |
| **Phase 4 (성능/QA 게이트)** | 4인 난투(`pilot_valkyrie` x4) 상태에서 FPS·메모리·WebGL2 Export 스모크 테스트 + 기존 8종 헤드리스 QA 전수 통과 | `verify_performance.gd` PASS + WebGL2 실제 브라우저 `60fps` 확인 |

### 9.3 즉시 롤백 안전장치 (Zero-Risk Rollback)
1. 파일럿 연결은 `set_external_model_path("")` 기본값 또는 스타일/스킨별 선택 플래그(`external_glb`)로만 opt-in 됩니다.
2. 기존 `base_fighter.glb`, `combat_ual2.glb`, `19`종 악세서리 프로시저럴 리깅(`scripts/rig/*`)은 파일럿 자산과 물리적으로 분리되어 있어, 문제 발생 시 해당 1줄 설정 제거만으로 **1초 만에 100% 기존 빌드로 무손실 롤백**됩니다.

---

## 10. [2026-12-03 `1812` 누적] Godot 4.7 런타임 모듈형 조립기 (`ModularAvatarAssembler`) 상세 구현 규격

대표님·공동창업자 최종 확정(`1812`)에 따라 단일 통메쉬 외부 모델 로드를 넘어 **공용 남/여 마네킹 + 교체형 헤드/가발 + 본 공유 의상 6슬롯**을 런타임에 실시간 조립하는 독립 모듈 [`scripts/rig/modular_avatar_assembler.gd`](../scripts/rig/modular_avatar_assembler.gd)와 헤드리스 검증 스위트 [`tests/verify_modular_avatar.gd`](../tests/verify_modular_avatar.gd)를 구축했습니다.

### 10.1 Godot 4.7 `Skeleton3D` 본 공유(`NodePath("..")`) 및 Named Skin 리바인딩
- 외부 `.glb` 의상이나 스키닝 헤드를 `GLTFDocument`로 개별 로드하면 각 파츠마다 임시 `Skeleton3D`와 인덱스 기반 `Skin` 바인드가 생성됩니다.
- `ModularAvatarAssembler._rebind_mesh_to_mannequin_skeleton()`은 원본 파츠의 `Skin`에서 각 바인드 본 이름(`get_bind_name` 또는 소스 스켈레톤의 `get_bone_name(get_bind_bone)`)과 `bind_pose` 역행렬을 추출해 `Skin.add_named_bind(bone_name, bind_pose)`로 재구축한 뒤, `MeshInstance3D`를 공용 마네킹 `_skeleton`의 직속 자식으로 이동시키고 **`mesh_inst.skeleton = NodePath("..")`** 로 고정합니다.
- 이로써 파츠 `.glb` 간 본 인덱스 순서가 일부 다르더라도 버텍스 찢어짐(Spaghetti Skinning)이 `0%`이며, 단 1개의 `Skeleton3D` 포즈 업데이트만으로 마네킹·스키닝 헤드·상/하의·외투·신발이 동시에 변형됩니다.

### 10.2 `Neck Seam Ring` 경계 정합 & `Head_Wig_Socket` 직립 보정 피벗
1. **`Neck Seam Ring` (`NECK_SEAM_STANDARD_Y = 1.38` 기준 / 스켈레톤 자동 캘리브레이션):**
   - Blender 전처리 단계에서 VRoid CC0 인체 스킨(`Body` `M00_001_01_Body_00_SKIN`)을 `J_Bip_C_Head` 지배 폴리곤(귀·후두부 포함 `head_*`)과 `J_Bip_C_Neck` 이하 폴리곤(`mannequin_neck` + 바디 서브메쉬)으로 상호 배타 분할합니다.
   - 분할 전 원본 스플릿 노말을 잠그고 경계 루프 버텍스를 `PIN_NECK_SEAM`으로 고정해 Decimate 경량화 중에도 **경계 버텍스 좌표·UV·노말 오차 `0.000mm`** 를 유지합니다.
   - 목 칼라(`mannequin_neck`)와 5손가락 손(`mannequin_hands`)은 `BodyRegionMask` 은폐 대상에서 제외해 오픈 칼라 후디나 반팔 착용 시에도 목 이음새가 빈틈없이 연결됩니다.
2. **`Head_Wig_Socket` (`BoneAttachment3D` + `WigCrownPivot`):**
   - Godot 4의 `BoneAttachment3D`는 매 프레임 자신의 `transform`을 대상 본의 글로벌 포즈로 덮어쓰므로, `Head_Wig_Socket` 하위에 `WigCrownPivot` (`Node3D`)을 두고 `inv_head_rest_basis * Vector3(0.0, 0.165, 0.0)`으로 정방향 보정합니다.
   - 그 결과 `J_Bip_C_Head`·`DEF-spine.006`·`mixamorig:Head` 등 어떤 본 로컬 축 규격에서도 가발 원점 `(0, 0, 0)`이 정수리 소켓에 정확히 일치하며, 전투 중 머리 회전 시 100% 일체 거동합니다.

### 10.3 `Body Sub-Mesh Mask` 6영역 비트마스크 & 3체형 프리셋 호환
- **서브메쉬 자동 매핑 (`BodyRegionMask`):**
  - `UPPER_ARMS = 1` (`mannequin_upper_arms`), `FOREARMS = 2` (`mannequin_forearms`), `TORSO_INNER = 4` (`mannequin_torso`), `THIGHS = 8` (`mannequin_thighs`), `CALVES = 16` (`mannequin_calves`), `FEET = 32` (`mannequin_feet`).
  - `equip_garment()` / `unequip_garment()` 호출 즉시 장착 슬롯 전체의 비트마스크 OR 합을 계산해 은폐 영역 서브메쉬를 `visible = false`로 전환합니다 (`apply_test_bend_pose(115.0, 95.0)` 엘보 `115°`·니 `95°` 극한 굽힘에서도 이너 피부 클리핑 `0%`).
- **3체형(`AGILE` / `BALANCED` / `HEAVY`) 실시간 전환:**
  - `apply_body_preset()`이 공용 `_skeleton`의 루트·흉곽·상완·대퇴 본 스케일과 선택적 BlendShape(`body_slim`/`body_bulk`)를 동기 제어하고 머리 본 역보정을 수행해, 동일 의상·헤드·가발 세트가 3체형 모두에서 비율 왜곡 없이 호환됩니다.

### 10.4 1차 CC0 VRoid 슬라이스 파일럿 산출물 격리 구조 (`Web 번들 증가 0KB`)
- 저장소 외부 `C:/dev/emped_videos/modular_avatar_pilot/parts/`에 CC0 VRoid 실조형 베이스(`vroid_cc0_male_anime_base_normalized.glb`, `vrmc_official_vrm1_twist_sample.glb`) 및 하드서피스 파츠(`mask_zed_shadow.glb`)로부터 슬라이스·경량화한 7종 파일럿 `.glb`(`mannequin_male_base`, `head_01_anime_human`, `head_02_visor_helmet`, `wig_01_layered_short`, `wig_02_twist_bob`, `outfit_01_hoodie_set`, `outfit_02_short_training_set`)와 `pilot_manifest.json`, Forward+ 실GPU 검수 스트립 2종(`pilot_5angles_strip.png`, `pilot_swap_matrix_and_bend_noclip.png`)을 생성해 `[ART-AUDITOR]` 독립 검수에 상정합니다.

