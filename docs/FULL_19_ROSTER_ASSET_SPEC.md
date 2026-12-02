# EMPED 전체 19종 크로스오버 스튜디오 에셋 & 탈-마네킹 리스컬핑 명세서 (`FULL_19_ROSTER_ASSET_SPEC.md`)

> **작성:** 34번 스튜디오 3D 캐릭터·무기 아티스트 세션 (Wave 1)  
> **수신:** Wave 2 (37번 외형·소켓·셰이더 연동 세션)  
> **대상 경로:** `res://assets/models/base_fighter.glb`, `res://assets/textures/char/face_*.png` (전체 19종 + 공용 1종), `res://assets/models/weapons/*.glb` (총 18종)  
> **검증 상태:** Godot `4.7.2-stable` `--headless --rendering-method gl_compatibility` `--import` (`IMPORT_EXIT=0`), `tests/verify_rig_and_basics.gd` (`VERIFY_EXIT=0`), 전수 리소스/본/애니메이션/무기 로드 검증 (`WAVE1_VERIFY_EXIT=0`) **에러 0건 통과**

---

## 1. `base_fighter.glb` "탈-마네킹" 스무스 소년만화 인체 리스컬핑 명세

### 1.1 계약 보존 체크리스트 (100% 하위 호환)

| 검증 항목 | 원본 Quaternius 마네킹 | 리스컬핑 v4 (`base_fighter.glb`) | 상태 |
| :--- | :---: | :---: | :---: |
| **스켈레톤 본 수 / 명칭** | `53`본 (`DEF-*` + `root`) | **`53`본 100% 동일** (`Rig/Skeleton3D`) | 보존 완료 |
| **Rest Pose & IBM (`inverseBindMatrices`)** | `Max \|W * IBM - I\| ≤ 5e-7` | **원본 `nodes` / `skins` 바이트 100% 보존** | 보존 완료 |
| **내장 + UAL2 애니메이션 호환** | `46` 내장 + `43` UAL2 (`53/53`) | **`46` 내장 + `43` UAL2 (`53/53` 본 일치)** | 검증 완료 (`EXIT=0`) |
| **서피스 구조 (`Mannequin`)** | `0: M_Main`, `1: M_Joints` | **`0: M_Main` (`6,664 tris`) / `1: M_Joints` (`416 tris`)** | 보존 완료 |
| **총 버텍스 / 삼각형 / 파일 크기** | `8,547 verts` / `13,743 tris` / `3,232,220 B` | **`4,312 verts` / `7,480 tris` / `2,934,164 B`** *(무게 경량화)* | 최적화 완료 |
| **실제 AABB (`m`)** | `(-0.972, 0.000, -0.164)` → `(0.972, 1.829, 0.205)` | **`(-0.957, 0.000, -0.152)` → `(0.957, 1.820, 0.206)`** *(신장 `1.820 m`, 정면 `+Z`, 발바닥 `y=0.0`)* | 정합 완료 |
| **`TEXCOORD_0` (직조 노말맵 UV)** | 상수 `(0, 1)` 퇴화 UV | **전신 연속 래핑 UV `[0..1, 0..1]`** (`fabric_weave_normal.png`·탄젠트 정상 작동) | 신규 개선 |

### 1.2 조각(Sculpt) 레벨 탈-마네킹 개선 내역

1. **84개 분리 로봇 껍질 & 28개 손가락 관절 구체 완전 제거 → 단일 연속 유기체 메쉬화**:
   - 기존 Quaternius 마네킹의 목·허리·어깨·팔꿈치·손목·고관절·무릎·발목·손가락마다 존재하던 베벨 홈과 노출된 `M_Joints` 로봇 구체를 제거하고, 몸통(`골반→허리→가슴→목→두상`), 좌우 팔/손(`삼각근→상완→팔꿈치→전완→손바닥→5손가락`), 좌우 다리/부츠(`허벅지→무릎→종아리→발목→부츠`)를 연속 매니폴드로 재조각했습니다.
   - `M_Main` / `M_Joints` 경계 버텍스(`허리 벨트 y=1.008..1.043`, `넥 칼라 y=1.474..1.494`, `손목 밴드 |x|=0.724..0.742`, `부츠 칼라 y=0.145..0.164`)는 동일 좌표·동일 스무스 노말을 공유하도록 용접해 `toon_outline.gdshader` 실행 시 **관절 부위 검은 절단 외곽선이 생기지 않습니다**.
2. **두상 소년만화 V-라인 리스컬핑 (`DEF-head` 로컬 기준)**:
   - 기존 둥근 계란 두상에서 벗어나 볼선 아래부터 매끈하게 좁아지는 **날렵한 V-라인 턱선**(`chin y_local=0.014, rx=0.052 -> jaw=0.074 -> cheekbone=0.086`)과 턱 밑 그림자 단차(`y_local=0.002`)를 조각하고, 측두부 귀 부조(`±0.008m`)와 균형 잡힌 뒤통수 곡면을 형성했습니다.
   - `FaceOverlayPatch` (`rig_mesh_builder.gd`의 `y_bot=0.012..0.200, rx=0.088, rz=0.112, offset=0.0055`)와 겹치거나 뜨지 않도록 전면 얼굴 곡면(`y_local=0.012..0.200`)을 패치 안쪽 `~5.5mm` 컨포멀 프로파일로 정렬했습니다.
3. **소년만화 영웅 체형(V-Taper) & 파이터 손·부츠 비율 다듬기**:
   - 가슴/광배근 폭(`rx=0.188, rz_front=0.132, rz_back=0.146`)을 탄탄하게 키우고 허리(`rx=0.120`)를 슬림하게 테이퍼링해 역삼각형 실루엣을 강화했습니다.
   - 뭉툭한 마네킹 원통 손가락을 손바닥-너클-마디가 자연스럽게 이어지는 파이터 손 비율로 정돈했고, `Idle_Loop` / `Sword_Attack` 등 급격한 팔 굽힘에도 어깨·팔꿈치 볼륨이 찌그러지지 않도록 관절 스키닝 웨이트 구간을 보정했습니다.

---

## 2. 전체 19종 캐릭터 얼굴 텍스처 명세 (`res://assets/textures/char/`)

- **공통 규격:** `512×512` RGBA PNG (1024×1024 SDF 가변폭 3차 베지어 먹선 & 멀티스톱 그라데이션 렌더링 후 Lanczos 다운샘플링), 투명 배경
- **공통 UV 앵커 (이미지 기준 `[0..1]`, 상단 `y=0`):**
  - 좌측 눈 영역(화면 왼쪽 = **캐릭터 오른눈 `-X`**): `cx=0.335, cy=0.425`
  - 우측 눈 영역(화면 오른쪽 = **캐릭터 왼눈 `+X`**): `cx=0.665, cy=0.425`
  - 눈썹 `y ≈ 0.30..0.35`, 코 그림자 끝 `(0.506, 0.595)`, 입 중심 `(0.500, 0.710)`

### 2.1 신규 13종 얼굴 텍스처 (`Wave 1` 제작)

| `AccessoryId` | 캐릭터명 | 파일명 (`res://assets/textures/char/...`) | 파일 크기 | 표현 디테일 |
| :--- | :--- | :--- | :---: | :--- |
| `FLAME_GAUNTLET` | **에이스** | **`face_ace.png`** | `24,819 B` | 깊은 흑갈색 눈 · 양볼 4점 주근깨 · 당당한 치아 미소 |
| `CYBER_BLADE` | **사이버 닌자** | **`face_cyber.png`** | `26,441 B` | 시안 네온 발광 디지털 바이저 슬릿 · 각진 금속 하관 마스크 라인 |
| `GRAVITY_HAMMER` | **중력 해머 (성좌 중력 기사)** | **`face_hammer.png`** | `30,860 B` | 스틸-코발트 예각 눈썹 · 시안-사파이어 홍채 + 금빛 성좌 링 · 미간 다이아/광대 골드 문양 · 당당한 성기사 미소 |
| `LIGHTNING_CLAW` | **사스케** | **`face_sasuke.png`** | `21,248 B` | **오른눈(좌) 진홍 6각 만화경 사륜안** + **왼눈(우) 보라 동심원 윤회안** · 무표정 |
| `ADMIRAL_MAGMA` | **아카이누** | **`face_akainu.png`** | `27,491 B` | 짙은 미간 주름 · 날카로운 눈썹 · 왼관자놀이 흉터 · 팔자 군인 주름 |
| `ADMIRAL_ICE` | **아오키지** | **`face_aokiji.png`** | `20,969 B` | 나른한 반쯤 감긴 슬레이트블루 눈 · 턱 수염 자국 · 느긋한 입매 |
| `ADMIRAL_LIGHT` | **키자루** | **`face_kizaru.png`** | `32,551 B` | 금테 반투명 앰버 선글라스 · 비스듬한 능글맞은 미소 · 짧은 턱수염 |
| `OP_LAW` | **트라팔가 로우** | **`face_law.png`** | `35,457 B` | 회금색 눈매 + 짙은 다크서클 음영 · 날렵한 구레나룻 · 뾰족 턱수염 |
| `OP_SHANKS` | **샹크스** | **`face_shanks.png`** | `34,084 B` | **왼눈(우) 3줄 대각선 흉터** · 패왕색 갈색 안광 · 붉은 턱수염 자국 |
| `NARUTO_PAIN` | **페인** | **`face_pain.png`** | `25,203 B` | **양눈 보라 동심원 윤회안** · 콧등 가로 피어싱 바 · 양볼/턱 차크라 스터드 8개 |
| `LOL_YASUO` | **야스오** | **`face_yasuo.png`** | `24,502 B` | 콧등 가로 수평 흉터 · 깊은 스틸블루 눈빛 · 턱 수염 자국 · 단호한 일자 입 |
| `LOL_ZED` | **제드** | **`face_zed.png`** | `20,400 B` | 금속성 그림자 닌자 가면 베이스 · 날카롭게 번뜩이는 **진홍 바이저 아이 슬릿** |
| `LOL_LUX` | **럭스** | **`face_lux.png`** | `36,955 B` | 크고 맑은 푸른 애니 여캐 눈매 · 외측 속눈썹 플레어 · 볼 홍조 · 밝은 미소 |

*(기존 파일럿 6종: `face_zoro.png`, `face_leesin.png`, `face_naruto.png`, `face_luffy.png`, `face_itachi.png`, `face_kaido.png`, 공용 폴백: `face_default_hero.png` 포함 총 **20장** 완비)*

---

## 3. 신규 3D 무기 · 투구 · 갑주 `.glb` 13종 명세 (`res://assets/models/weapons/`)

- **공통 규격:** glTF 2.0 Binary (`.glb`), CCW 외측 노말, UV0 완비, 하드/스무스 노말 분리(도신/파셋은 하드 에지, 곡면/자루/끈은 스무스)
- **손 장착 무기 정렬:** 손잡이 중심 **`(0, 0, 0)`** → 무기 선단 **`+Y`**, 칼날 절단면 **`+Z`** / 칼등 **`-Z`**. (`RightHandAttach`/`LeftHandAttach` 자식으로 **`rotation_degrees = Vector3(90.0, 0.0, 0.0)`** 적용 시 손잡이가 손바닥에 맞물리고 선단이 `+Z` 전방으로 뻗음)
- **머리 장착 모자/가면 정렬:** 내측 밴드 개구부 중심 **`(0, 0, 0)`**, 정면 **`+Z`**, 상단 **`+Y`** (`base_fighter.glb` 두상 내경 `rx=0.106, rz=0.122` 실측 1:1 정합)

### 3.1 신규 13종 모델 상세 스펙

| 파일명 (`res://assets/models/weapons/...`) | 적용 캐릭터 | 파일 크기 | 버텍스 / 삼각형 | 정밀 AABB (`min` → `max`, 단위: m) | 머티리얼 슬롯 (`index: name`) |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **`hat_ace_cowboy.glb`** | 에이스 (`FLAME_GAUNTLET`) | `147,944 B` | `3,452` / `5,276` | `(-0.298, -0.069, -0.328)` → `(0.298, 0.140, 0.328)` | `0: HatOrange`, `1: HatTrimDark`, `2: BeadRed`, `3: BadgeCream`, `4: BadgeBlue`, `5: InkAccent` |
| **`blade_cyber_plasma.glb`** | 사이버 닌자 (`CYBER_BLADE`) | `101,384 B` | `2,624` / `2,230` | `(-0.033, -0.200, -0.066)` → `(0.033, 1.200, 0.066)` | `0: BladeSteel`, `1: PlasmaNeonCyan` *(발광)*, `2: TitaniumArmor`, `3: CyberGripDark` |
| **`hammer_gravity_core.glb`** | 중력 해머 (`GRAVITY_HAMMER`) | `127,024 B` | `3,079` / `2,056` | `(-0.358, -0.340, -0.121)` → `(0.358, 1.600, 0.121)` | `0: CobaltArmor`, `1: SilverSteel`, `2: AstralGold`, `3: GravityCoreGlow` *(발광)* |
| **`sword_kusanagi.glb`** | 사스케 (`LIGHTNING_CLAW`) | `37,012 B` | `920` / `598` | `(-0.024, -0.195, -0.016)` → `(0.024, 1.180, 0.028)` | `0: BladeSteel`, `1: LacquerHilt`, `2: GoldTrim`, `3: UchihaCrestRed` |
| **`hat_marine_admiral.glb`** | 아카이누 등 해군 대장 | `57,476 B` | `1,283` / `2,074` | `(-0.145, -0.029, -0.141)` → `(0.145, 0.142, 0.214)` | `0: MarineWhite`, `1: VisorNavy`, `2: GoldCrest`, `3: BandCrimson` |
| **`sword_kikoku_nodachi.glb`** | 트라팔가 로우 (`OP_LAW`) | `164,664 B` | `4,008` / `5,090` | `(-0.064, -0.503, -0.073)` → `(0.068, 1.680, 0.070)` | `0: BladeSteel`, `1: FurTsubaWhite`, `2: CrossWrapPurple`, `3: GoldTrim`, `4: TasselCrimson`, `5: HiltCoreDark` |
| **`sword_gryphon_saber.glb`** | 샹크스 (`OP_SHANKS`) | `60,576 B` | `1,506` / `1,398` | `(-0.065, -0.231, -0.059)` → `(0.066, 1.280, 0.103)` | `0: BladeSteel`, `1: GoldBasketGuard`, `2: EmeraldGrip`, `3: HakiCrimson` |
| **`rod_pain_chakra.glb`** | 페인 (`NARUTO_PAIN`) | `43,536 B` | `1,026` / `1,260` | `(-0.027, -0.240, -0.027)` → `(0.028, 1.300, 0.027)` | `0: BlackReceiverIron`, `1: VioletChakraGlow` *(발광)*, `2: DarkGripMetal` |
| **`katana_yasuo_wind.glb`** | 야스오 (`LOL_YASUO`) | `123,972 B` | `3,125` / `3,326` | `(-0.065, -0.242, -0.065)` → `(0.065, 1.280, 0.065)` | `0: BladeSteel`, `1: TsukaIndigoWrap`, `2: BrassWindTsuba`, `3: SamegawaInner` |
| **`pauldron_yasuo.glb`** | 야스오 (`LOL_YASUO`) | `39,832 B` | `855` / `1,418` | `(-0.019, -0.155, -0.152)` → `(0.178, 0.114, 0.152)` | `0: IonianSteelBlue`, `1: BrassTrim`, `2: DarkBacking`, `3: CordIvory` |
| **`mask_zed_shadow.glb`** | 제드 (`LOL_ZED`) | `39,372 B` | `969` / `724` | `(-0.144, -0.102, -0.153)` → `(0.144, 0.208, 0.146)` | `0: GunmetalArmor`, `1: ShadowSteelDark`, `2: CrimsonTrim`, `3: CrimsonEyeGlow` *(발광)* |
| **`claw_zed_shadow.glb`** | 제드 (`LOL_ZED`) | `51,148 B` | `1,339` / `712` | `(-0.059, -0.120, -0.059)` → `(0.059, 0.680, 0.082)` | `0: ShadowBladeSteel`, `1: GauntletGunmetal`, `2: CrimsonShadowGlow` *(발광)*, `3: CrimsonTrim` |
| **`staff_lux_demacia.glb`** | 럭스 (`LOL_LUX`) | `57,032 B` | `1,314` / `1,824` | `(-0.191, -0.566, -0.062)` → `(0.191, 1.644, 0.064)` | `0: IvoryStaff`, `1: DemacianGold`, `2: LightCrystalGlow` *(발광)*, `3: SapphireAccent` |

*(기존 5종: `katana_wado.glb`, `katana_enma.glb`, `katana_kitetsu.glb`, `kanabo_hassaikai.glb`, `straw_hat_hero.glb` 포함 총 **18종** 완비)*

---

## 4. Wave 2 (`37번 세션`) 소켓 장착 & 얼굴 매핑 가이드

### 4.1 `sd_character_rig.gd` `_get_face_tex_path_for_accessory` 19종 전체 매핑표

| `CharacterStyleData.AccessoryId` | 추천 얼굴 텍스처 (`res://assets/textures/char/...`) | 추천 GLB 무기/투구 (`res://assets/models/weapons/...`) |
| :--- | :--- | :--- |
| `FLAME_GAUNTLET` | `face_ace.png` | `hat_ace_cowboy.glb` |
| `CYBER_BLADE` | `face_cyber.png` | `blade_cyber_plasma.glb` |
| `GRAVITY_HAMMER` | `face_hammer.png` | `hammer_gravity_core.glb` |
| `LIGHTNING_CLAW` | `face_sasuke.png` | `sword_kusanagi.glb` *(또는 등 가로 검집)* |
| `WIND_KATANA` | `face_zoro.png` | `katana_wado.glb`, `katana_enma.glb`, `katana_kitetsu.glb` |
| `RUBBER_FIST` | `face_luffy.png` | `straw_hat_hero.glb` |
| `RASENGAN_SCROLL` | `face_naruto.png` | — *(스크롤/나선환)* |
| `ADMIRAL_MAGMA` | `face_akainu.png` | `hat_marine_admiral.glb` |
| `ADMIRAL_ICE` | `face_aokiji.png` | — *(안대/얼음창)* |
| `ADMIRAL_LIGHT` | `face_kizaru.png` | — *(광선검/선글라스)* |
| `OP_LAW` | `face_law.png` | `sword_kikoku_nodachi.glb` |
| `OP_SHANKS` | `face_shanks.png` | `sword_gryphon_saber.glb` |
| `NARUTO_ITACHI` | `face_itachi.png` | — *(아카츠키/까마귀)* |
| `NARUTO_PAIN` | `face_pain.png` | `rod_pain_chakra.glb` |
| `LOL_YASUO` | `face_yasuo.png` | `katana_yasuo_wind.glb`, `pauldron_yasuo.glb` |
| `LOL_LEESIN` | `face_leesin.png` | — *(맨손 격투)* |
| `LOL_ZED` | `face_zed.png` | `mask_zed_shadow.glb`, `claw_zed_shadow.glb` |
| `LOL_LUX` | `face_lux.png` | `staff_lux_demacia.glb` |
| `OP_KAIDO` | `face_kaido.png` | `kanabo_hassaikai.glb` |

### 4.2 소켓별 권장 장착 트랜스폼 스니펫 (Wave 2 즉시 복사용)

```gdscript
# 1) 오른손/왼손 무기 (.glb의 +Y 축 -> +Z 무기 전방 정렬)
# BladeSteel(Surface 0)에 하몬 텍스처를 입히려면 apply_hamon_surf0 = true 전달
var sword := MB.instantiate_weapon_glb("res://assets/models/weapons/sword_kikoku_nodachi.glb", true, Color.WHITE)
sword.rotation_degrees = Vector3(90.0, 0.0, 0.0)
right_hand_attach.add_child(sword)

# 제드 쌍수 칼날 (손등 방향 +Z 정렬, 양손 장착)
var zed_claw := MB.instantiate_weapon_glb("res://assets/models/weapons/claw_zed_shadow.glb", false)
zed_claw.rotation_degrees = Vector3(90.0, 0.0, 0.0)
right_hand_attach.add_child(zed_claw)

# 사스케 초나기 직도 (등/허리 가로 패용 시 rotation_degrees = Vector3(0.0, 0.0, 90.0), 또는 오른손 Vector3(90.0, 0.0, 0.0))
var kusanagi := MB.instantiate_weapon_glb("res://assets/models/weapons/sword_kusanagi.glb", true, Color.WHITE)
kusanagi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
right_hand_attach.add_child(kusanagi)

# 2) 투구 / 모자 (HeadBoneAttach 기준 직접 장착 권장 — AccessoryHeadAttach의 0.52 축소 미적용 시 scale=1.0~1.08)
# ※ AccessoryHeadAttach(scale=0.52) 내부에 달 경우 scale = Vector3.ONE * 1.92 보정 필요!
var ace_hat := MB.instantiate_weapon_glb("res://assets/models/weapons/hat_ace_cowboy.glb", false)
ace_hat.position = Vector3(0.0, 0.405, -0.020) # AccessoryHeadAttach(scale=0.52) 기준
ace_hat.scale = Vector3.ONE * 1.92
ace_hat.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
head_root.add_child(ace_hat)

var admiral_cap := MB.instantiate_weapon_glb("res://assets/models/weapons/hat_marine_admiral.glb", false)
admiral_cap.position = Vector3(0.0, 0.375, -0.008) # AccessoryHeadAttach 기준
admiral_cap.scale = Vector3.ONE * 1.96
admiral_cap.rotation_degrees = Vector3(4.0, 0.0, 0.0)
head_root.add_child(admiral_cap)

var zed_mask := MB.instantiate_weapon_glb("res://assets/models/weapons/mask_zed_shadow.glb", false)
zed_mask.position = Vector3(0.0, 0.250, 0.004) # AccessoryHeadAttach 기준 (두상 중심 덮개)
zed_mask.scale = Vector3.ONE * 1.95
head_root.add_child(zed_mask)

# 3) 야스오 왼쪽 어깨 갑주 (AccessoryTorsoAttach 또는 DEF-shoulder.L 기준)
# AccessoryTorsoAttach(scale=(0.90, 0.92, 0.88), y_world=1.045) 기준:
var yasuo_sode := MB.instantiate_weapon_glb("res://assets/models/weapons/pauldron_yasuo.glb", false)
yasuo_sode.position = Vector3(0.215, 0.440, -0.015) # 캐릭터 왼어깨(+X) 소켓 정렬
yasuo_sode.scale = Vector3.ONE * 1.12
torso_root.add_child(yasuo_sode)
```

---

## 5. Godot `4.7.2` 최종 검증 로그 요약

- `Godot_v4.7.2-stable_win64_console.exe --headless --rendering-method gl_compatibility --path emped --import` → **`IMPORT_EXIT=0`**
- `Godot_v4.7.2-stable_win64_console.exe --headless --rendering-method gl_compatibility --path emped --script res://tests/verify_rig_and_basics.gd` → **`VERIFY_RIG_AND_BASICS_PASS: accs=19 acc_meshes=1133 awk_meshes=1676 basic_vfx_checks=114 motion_slots=247 hit_react_types=6` (`VERIFY_EXIT=0`)**
- 전수 리소스 검증(`verify_wave1_godot.gd`) → `BASE_FIGHTER_GODOT_OK: bones=53 matched_ual2=53/53 anims=46+43 surfs=[M_Main,M_Joints]`, `FACES_13_GODOT_OK: count=13 size=512x512`, `WEAPON_OK` 13종 전부 통과 (**`WAVE1_VERIFY_EXIT=0`**).

---

## 6. Wave 1 (#03 GRAVITY_HAMMER 리디자인 & VRoid 호환 훅 업데이트)

- **`#03 GRAVITY_HAMMER` vs `#19 OP_KAIDO` 완전 분리 리디자인:**
  - 보라·어두운 야수형 실루엣이 `#19 OP_KAIDO`(백수 사황)와 겹치던 문제를 해소하기 위해 `#03`을 **천체 중력 기사(Astral Gravity Paladin)** 컨셉으로 전환했습니다.
  - **색감:** 로열 코발트 블루 + 실버 스틸 + 아스트랄 골드 + 시안-골드 중력 코어 (`character_style_data.gd`, `sd_character_rig.gd`, `awakening_onepiece.gd`).
  - **무기 (`hammer_gravity_core.glb`):** 둥근 가시 몽둥이(`kanabo_hassaikai.glb`)와 대조되는 오픈 프레임 팔각/육각 성체 쌍두 워해머(타격면 실버 스틸 + 골드 4점 보스 + 시안 코어 스터드 + 중앙 자이로 중력 링).
  - **실루엣 (`acc_onepiece_emperor.gd`):** 뿔 없는 서클릿 + 날개형 관자놀이 핀, 등 뒤 황금 성체 헤일로 링, 코발트-실버 스플릿 제비꼬리 망토, 흉부 성좌 메달리온.
- **외부 3D 캐릭터(`VRoid .vrm/.glb` & CC0 휴머노이드) 파일럿 준비:**
  - `SDCharacterRig`에 `set_external_model_path()`, `_detect_vroid_or_external_skeleton()`, `_calibrate_vroid_socket_offsets()`, `_apply_external_vroid_toon_material()` 및 `FaceOverlayPatch`/`StyleOrnaments`/`ual2` 안전 가드를 탑재했습니다. 상세 설계는 [VROID_EXTERNAL_3D_PILOT_DESIGN.md](VROID_EXTERNAL_3D_PILOT_DESIGN.md) 참조.
