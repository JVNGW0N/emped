# EMPED 스튜디오 비주얼 에셋 팩 명세서 (`VISUAL_ASSET_PACK_SPEC.md`)

> **작성:** 29번 스튜디오 3D·모션캡처·텍스처 에셋 팩 전담 테크니컬 아티스트 세션  
> **수신:** Wave 2 (32번 셰이더·외형·전투 연출 연동 세션)  
> **대상 경로:** `res://assets/textures/{vfx,arena,char}/`, `res://assets/models/weapons/`, `res://assets/models/animations/`  
> **검증 상태:** Godot `4.7.2-stable` `--headless --rendering-method gl_compatibility` `--import` & 전수 로드/본 호환성/모션 재생 검증 **에러 0건 통과** (`IMPORT_EXIT=0`, `VERIFY_EXIT=0`, `VERIFY_ERRORS=0`)

---

## 1. 전체 에셋 요약

| 카테고리 | 경로 패턴 | 수량 | 규격 / 포맷 | 총 용량 |
| :--- | :--- | :---: | :--- | :---: |
| **VFX 페인터리 텍스처** | `res://assets/textures/vfx/*.png` | 9장 | `512×512` RGBA PNG | `1.26 MB` (`1,322,412 B`) |
| **아레나 타일링 PBR/셀 텍스처** | `res://assets/textures/arena/*.png` | 7장 | `1024×1024` RGB/L 심리스 PNG | `2.65 MB` (`2,775,949 B`) |
| **캐릭터 얼굴·직조·도신 텍스처** | `res://assets/textures/char/*.png` | 9장 | `512×512` RGBA/RGB PNG | `0.80 MB` (`840,848 B`) |
| **베벨 조각 3D 무기·소품** | `res://assets/models/weapons/*.glb` | 5종 | glTF 2.0 Binary (`.glb`) | `511.3 KB` (`523,540 B`) |
| **CC0 전투 모션캡처 확장팩** | `res://assets/models/animations/combat_ual2.glb` | 1종 (43클립) | glTF 2.0 Binary (`.glb`, `DEF-*` 100% 매핑) | `7.64 MB` (`8,007,556 B`) |
| **합계** | — | **31개 파일** | **외부 의존성 0개 · WebGL2 안전** | **`12.85 MB` (`13,470,305 B`)** |

---

## 2. VFX 페인터리 텍스처 (`res://assets/textures/vfx/`)

모든 파일은 `512×512` RGBA PNG(1024×1024 슈퍼샘플링 Lanczos 다운샘플링 + `flame_wisps_noise.png`는 4옥타브 주기 노이즈로 100% 심리스 타일링)로 제작되었습니다.

| 파일명 (`res://assets/textures/vfx/...`) | 크기 | 채널 / 알파 구조 | 추천 용도 & Wave 2 연동 가이드 |
| :--- | :---: | :--- | :--- |
| **`slash_brush_arc.png`** | `50.2 KB` | RGBA (수묵 브러시 알파 + 백색 코어) | 단발 초승달 검기 아크 카드·빌보드 슬래시 (`vfx_slash.gdshader` `trail_mode=0.0` 또는 2D/3D 슬래시 메쉬) |
| **`slash_ribbon_trail.png`** | `113.7 KB` | RGBA (좌=무기 헤드 풀폭 → 우=붓결 테이퍼 꼬리) | **`BladeTrail3D` (`scripts/vfx_blade_trail.gd`) 이미 경로 연결됨!** `vfx_slash.gdshader`의 `tex_uv` (`(1.0 - uv.x) * 0.92`, `mix(0.84, 0.16, uv.y)`)와 1:1 정렬 완료 |
| **`flame_wisps_noise.png`** | `309.6 KB` | **RGB 불투명(`A=255`) 100% 심리스 타일링**<br>`R`: 대형 소용돌이 불꽃 fBM<br>`G`: 고속 와류 에너지 스트릭<br>`B`: 에지 디졸브 마스크 | `vfx_element.gdshader`, `emped_chakra_core.gdshader`, `emped_flame_blade.gdshader`, `emped_homuragumo.gdshader`의 `noise_tex` (`repeat_enable`)로 즉시 바인딩 |
| **`lightning_ink_bolt.png`** | `65.1 KB` | RGBA (날카로운 얇은 갈래 번개 + 1차/2차 분기) | `vfx_haki_lightning.gdshader` 또는 패왕색/치도리 번개 리본 (`UV.x` = 번개 진행, `UV.y` = 리본 폭) |
| **`cel_smoke_puff.png`** | `49.1 KB` | RGBA (둥근 뭉게구름 실루엣 + 3단 셀 음영 톤) | `vfx_cel_smoke.gdshader` 빌보드 대시 먼지·착지 연기·니카 기어5 구름 파티클 |
| **`hit_spark_flare.png`** | `78.0 KB` | RGBA (극도로 날렵한 십자+방사형 침형 스파크 + 비산 파편) | 타격 히트 스파크 빌보드 (`vfx_starburst.gdshader` 오버레이 / `GPUParticles3D` 스파크 텍스처) |
| **`ground_crack_decal.png`** | `196.8 KB` | RGBA (중심 그을음 + 11줄기 방사형 분기 돌균열 + 칩 하이라이트) | 강타/다운/메테오/라그나로크 착지 지면 크레이터 데칼 (`vfx_ground_decal.gdshader` `decal_mode = 5` 또는 `Decal`/평면 쿼드) |
| **`manga_speedlines.png`** | `336.6 KB` | RGBA (중앙 `r < 0.36` 투명, 외곽→내부 260가닥 흑/백 쐐기) | `vfx_impact_frame.gdshader` 및 궁극기/각성 화면 집중선 오버레이 (`TextureRect` 또는 셰이더 텍스처) |
| **`energy_ring_ripple.png`** | `123.5 KB` | RGBA (내부 날카로운 충격 경계 + 외곽 방사형 기류 흩어짐) | 가드 브레이크 / 패왕색 위압 / 신라천정 충격파 링 평면/빌보드 |

---

## 3. 아레나 타일링 텍스처 (`res://assets/textures/arena/`)

모든 파일은 `1024×1024` **100% 심리스 타일링** PNG이며, 노말맵은 **OpenGL 탄젠트 스페이스 (`+X` 우, `+Y` 상, `+Z` 외곽)** Sobel 3×3 필터로 높이맵에서 직접 생성했습니다.

| 파일명 (`res://assets/textures/arena/...`) | 크기 | 맵 종류 | 세부 스타일 & 연동 팁 |
| :--- | :---: | :--- | :--- |
| **`colosseum_stone_albedo.png`** | `420.5 KB` | Albedo (RGB) | 따뜻한 중명도 그랑블루/스카이피아풍 트래버틴 석판 (`6×4` 엇갈림, 눈부신 순백 배제, 풍화 얼룩 + 모타르 이끼) |
| **`colosseum_stone_normal.png`** | `893.7 KB` | Normal (RGB, OpenGL) | 석판 베벨 경사·줄눈·트래버틴 기공·미세 균열이 일치하는 Sobel 노말맵 |
| **`colosseum_stone_roughness.png`** | `146.9 KB` | Roughness (L) | 닳은 석판 표면(`0.56~0.68`) vs 기공/풍화(`0.78~0.88`) vs 거친 줄눈(`0.94`) |
| **`pillar_marble_albedo.png`** | `317.1 KB` | Albedo (RGB) | 12홈 고대 신전 수직 플루팅 대리석 + 상·하단 금장 메앤더 릴리프 프리즈 |
| **`pillar_marble_normal.png`** | `372.2 KB` | Normal (RGB, OpenGL) | 플루팅 오목 홈 + 몰딩 단차 + 금장 부조 릴리프 노말맵 |
| **`rooftop_neon_concrete_albedo.png`** | `177.6 KB` | Albedo (RGB) | 다크 슬레이트 프리캐스트 콘크리트 패널(`4×4` 엇갈림) + 젖은 빗물 톤 + 코너 앵커 볼트 |
| **`rooftop_neon_concrete_normal.png`** | `448.0 KB` | Normal (RGB, OpenGL) | 패널 신축 줄눈 + 중앙 확장선 + 볼트 홈 노말맵 |

> **Wave 2 연동 팁 (`arena_stone_floor.gdshader` / `arena_pillar_stone.gdshader`)**:  
> 월드 좌표 기반 트라이플래너 또는 `wp.xz * 0.25` UV로 샘플링하면 타일링 이음매 없이 기존 절차적 링아웃 라인·황금 룬·네온 테두리와 자연스럽게 합성됩니다.

---

## 4. 캐릭터 얼굴·의상 직조·도신 텍스처 (`res://assets/textures/char/`)

### 4.1 정면 소년만화 얼굴 오버레이 (`512×512` RGBA, 투명 배경)

1024×1024 SDF + 가변폭 3차 베지어 먹선 잉크로 렌더링 후 Lanczos 다운샘플링했습니다.  
모든 얼굴 텍스처는 **정면 얼굴 쿼드/곡면 패치에 동일 UV로 교체 장착** 가능하도록 기준 좌표를 통일했습니다.

- **공통 UV 앵커 (이미지 기준 `[0..1, 0..1]`, 상단 `y=0`)**:
  - 좌안(화면 왼쪽 = **캐릭터 오른눈 `-X`**): `cx ≈ 0.335`, `cy ≈ 0.425`
  - 우안(화면 오른쪽 = **캐릭터 왼눈 `+X`**): `cx ≈ 0.665`, `cy ≈ 0.425`
  - 눈썹: `y ≈ 0.30..0.35`, 코 그림자 끝: `(0.506, 0.595)`, 입 중심: `(0.500, 0.710)`
- **`base_fighter.glb` `DEF-head` 부착 권장 위치**:
  - `HeadBoneAttach` 기준 정면 커브드 쿼드(`width ≈ 0.16m, height ≈ 0.17m`)를 `Vector3(0.0, 0.118, 0.112)` 부근에 두상 전면 곡면에 맞춰 밀착(`alpha_scissor_threshold` 또는 `blend_mix`, `unshaded` 또는 `toon_character` 얼굴 쉐이더).

| 파일명 (`res://assets/textures/char/...`) | 크기 | 적용 대상 캐릭터 / 액세서리 | 표현 디테일 |
| :--- | :---: | :--- | :--- |
| **`face_zoro.png`** | `24.0 KB` | **조로** (`WIND_KATANA`) | 캐릭터 왼눈(화면 우측) 감긴 눈+수직 흉터, 오른눈(화면 좌측) 날카로운 올리브 안광, 치켜올린 진지한 눈썹, 비장한 미소 |
| **`face_leesin.png`** | `52.0 KB` | **리 신** (`LOL_LEESIN`) | 주름진 진홍색 천 안대 + 중앙 황금 매듭 문양 + 턱선 음영 + 결의에 찬 입 |
| **`face_naruto.png`** | `33.3 KB` | **나루토** (`NARUTO_RASENGAN`) | 선명한 푸른 소년만화 눈 + 양볼 3줄 여우 수염 + 자신감 있는 치아 미소 |
| **`face_luffy.png`** | `31.2 KB` | **루피** (`RUBBER_FIST`) | 크고 강렬한 결의의 검은 눈 + 캐릭터 왼눈(화면 우측) 밑 꿰맨 흉터 + 호탕한 D의 웃음 |
| **`face_itachi.png`** | `24.1 KB` | **이타치** (`NARUTO_ITACHI`) | 진홍색 3구옥 사륜안 + 팔자 눈물선(`팔자 주름`) + 냉정한 일자 입 |
| **`face_kaido.png`** | `41.1 KB` | **카이도우** (`OP_KAIDO`) | 금빛 용의 세로 동공 + 거칠고 굵은 검은 눈썹 + 송곳니 드러난 야성적 포효 |
| **`face_default_hero.png`** | `21.8 KB` | **기타 전 캐릭터 공용** (에이스·샹크스·로우·아카이누·아오키지·키자루·사스케·페인·야스오·제드·럭스·사이버·중력해머) | 날카로운 코발트블루 소년만화 눈 + 깔끔한 눈썹 + 결연한 미소 |

### 4.2 의상 직조 노말맵 & 일본도 강철 알베도 (`512×512`)

| 파일명 (`res://assets/textures/char/...`) | 크기 | 포맷 | UV 규격 & 용도 |
| :--- | :---: | :--- | :--- |
| **`fabric_weave_normal.png`** | `547.3 KB` | `512×512` RGB (OpenGL Normal) | `48×48` 2×2 능직(Twill) 직조 심리스 노말맵 (`UV * 6.0 ~ 10.0` 타일링 시 의상·망토·붕대에 미세 직물 질감 부여) |
| **`katana_hamon_albedo.png`** | `66.0 KB` | `512×512` RGB | 다마스커스 종방향 단조 결 + **`u=0.0` 칼등(`mune`) → `u=0.40` 시노기 능선(`shinogi`) → `u=0.68` 물결 하몬(`hamon`) → `u=1.0` 날끝(`ha`)**, `v=0..1` 칼날 길이 방향 정렬 (아래 `.glb` 도신 UV와 1:1 일치) |

---

## 5. 베벨 조각된 3D 무기·소품 `.glb` (`res://assets/models/weapons/`)

외부 툴의 단순 원시도형이 아닌 **마름모/육각 시노기-즈쿠리 단면(Split Hard Edge Normals) · 곡도(Sori) · 3D X자 교차 이토마키 자루 감기 · 베벨 츠바 · 팔각 쇠징 피라미드 배열 · 양면 곡면 밀짚모자**를 정밀 glTF 2.0 바이너리로 구축했습니다.

### 5.1 모델별 상세 스펙

| 리소스 경로 (`res://assets/models/weapons/...`) | 파일 크기 | 삼각형 / 버텍스 | 정밀 AABB (`min` → `max`, 단위: m) | 원점 / 정렬 기준 | 머티리얼 슬롯 (인덱스 순) |
| :--- | :---: | :---: | :--- | :--- | :--- |
| **`katana_wado.glb`** *(화도일문자)* | `110.5 KB` | `3,724 tris` / `2,711 verts` | `(-0.054, -0.172, -0.059)` → `(0.054, 1.180, 0.054)` | 손잡이 중심 `(0, 0, 0)` → 칼끝 **`(0, 1.180, 0)`** (`+Z` 날, `-Z` 등) | `0: BladeSteel`, `1: TsukaWrap` *(백)*, `2: GoldTrim` *(둥근 마루 츠바)*, `3: SamegawaInner` |
| **`katana_enma.glb`** *(엔마)* | `110.5 KB` | `3,724 tris` / `2,711 verts` | `(-0.038, -0.172, -0.059)` → `(0.063, 1.220, 0.056)` | 손잡이 중심 `(0, 0, 0)` → 칼끝 **`(0, 1.220, 0)`** (`+Z` 날, `-Z` 등) | `0: BladeSteel` *(암자빛)*, `1: TsukaWrap` *(자주/보라)*, `2: GoldTrim` *(3엽 클로버 츠바)*, `3: SamegawaInner` |
| **`katana_kitetsu.glb`** *(삼대귀철)* | `110.5 KB` | `3,724 tris` / `2,711 verts` | `(-0.064, -0.172, -0.064)` → `(0.064, 1.180, 0.064)` | 손잡이 중심 `(0, 0, 0)` → 칼끝 **`(0, 1.180, 0)`** (`+Z` 날, `-Z` 등) | `0: BladeSteel` *(적빛)*, `1: TsukaWrap` *(진홍)*, `2: GoldTrim` *(4엽 모코 십자 츠바)*, `3: SamegawaInner` |
| **`kanabo_hassaikai.glb`** *(팔재계)* | `85.3 KB` | `2,028 tris` / `2,225 verts` | `(-0.160, -0.301, -0.160)` → `(0.160, 1.780, 0.160)` | 손잡이 중심 `(0, 0, 0)` → 선단 쇠징 끝 **`(0, 1.780, 0)`** | `0: BlackIron` *(팔각 흑철)*, `1: StudSteel` *(사각 피라미드 쇠징 32+1개)*, `2: GoldCollar` *(금테)*, `3: LeatherGrip` |
| **`straw_hat_hero.glb`** *(밀짚모자)* | `94.4 KB` | `3,840 tris` / `2,205 verts` | `(-0.280, -0.053, -0.301)` → `(0.280, 0.124, 0.301)` | 내측 밴드 개구부 중심 `(0, 0, 0)` *(인체 머리 1:1 실측: 내경 `rx=0.106, rz=0.122`)* | `0: StrawWeave` *(밀짚)*, `1: CrimsonRibbon` *(진홍 띠)*, `2: StrawTrim` *(챙 테두리)* |

### 5.2 Wave 2 소켓 장착 좌표 가이드 (`sd_character_rig.gd` 기준)

1. **도검 & 팔재계 (`RightHandAttach` / `LeftHandAttach`)**:
   - `sd_character_rig.gd`의 손 소켓은 `+Z`가 무기 전방 축, `+Y`가 주먹 등 방향입니다.
   - 모든 무기 `.glb`는 `+Y` 축으로 뻗도록 정렬되어 있으므로, 자식 노드에 **`rotation_degrees = Vector3(90.0, 0.0, 0.0)`** 만 주면 손잡이 `(0,0,0)`이 손바닥에 정확히 쥐어지고 칼끝/곤봉 끝이 `+Z` 전방으로 뻗습니다! (조로 입에 무는 화도일문자는 `HeadBoneAttach` 기준 `position = Vector3(0.0, 0.085, 0.135)`, `rotation_degrees = Vector3(0.0, 0.0, -90.0)` 또는 가로 물기 회전 적용)
   - `BladeSteel` (Surface `0`)에 `katana_hamon_albedo.png`를 오버라이드하면 UVs(`u: 0=등 → 0.40=시노기 → 1.0=날`, `v: 0..1`)가 즉시 물결 하몬과 정렬됩니다.
2. **밀짚모자 (`HeadBoneAttach` 또는 `AccessoryHeadAttach`)**:
   - `base_fighter.glb` 두개골 실측(`half_x=0.087m`, `z=-0.112..+0.118m`, 정수리 `local_y=+0.260m`)에 1:1로 맞춰 설계했습니다.
   - **`HeadBoneAttach`** 직결 시: `scale = Vector3.ONE` (또는 소년만화 과장 시 `1.12`), `position = Vector3(0.0, 0.215, -0.012)`, `rotation_degrees = Vector3(-9.0, 0.0, 0.0)`
   - **`AccessoryHeadAttach`** (`scale=0.52`) 내부 부착 시: `scale = Vector3.ONE * 1.92`, `position = Vector3(0.0, 0.480, -0.025)`, `rotation_degrees = Vector3(-9.0, 0.0, 0.0)`

---

## 6. CC0 전투 모션캡처 확장팩 (`res://assets/models/animations/combat_ual2.glb`)

### 6.1 출처 · 라이선스 · `base_fighter.glb` 100% 본 호환성

- **원본:** **Quaternius — Universal Animation Library 2 (`UAL2_Standard.glb`)** (미러: `github.com/odincyliu/silan-arpg-lab/assets/animations/UAL2_Standard.glb` + 동봉 `UAL2_LICENSE.txt`)
- **라이선스:** **CC0 1.0 Universal (Public Domain Dedication)**
- **스켈레톤 변환 내역:** 원본 UAL2의 UE5 본 명칭(`pelvis`, `spine_01`, `upperarm_l`, ...)이 `base_fighter.glb`의 53개 Quaternius Godot Standard `DEF-*` 본과 **위계·로컬 위치(`max diff 6e-7m`)·로컬 회전(`max quat diff 5e-8`)까지 수학적으로 완전히 동일한 스켈레톤**임을 검증한 뒤, 노드/본 이름을 `Rig` + `DEF-*`로 1:1 리매핑하고 미사용 `*_leaf_*` 더미 트랙(`1,548`개)을 정리해 패키징했습니다.
- **Godot 4.7.2 검증 결과:**
  - `BONE_COMPAT base=53 ual2=65 matched=53/53` (**`base_fighter.glb` 53본 100% 일치**)
  - 트랙 경로 형식: `Rig/Skeleton3D:DEF-hips`, `Rig/Skeleton3D:DEF-spine.003` 등 (`base_fighter.glb`와 100% 동일, 52트랙/클립)
  - `base_fighter.glb`의 `AnimationPlayer`에 `AnimationLibrary`로 바로 마운트해 `Sword_Regular_A`, `Melee_Hook`, `NinjaJump_Start`, `Hit_Knockback`, `Slide` 재생 시 **에러 0건 / 경고 0건 / 정상 포즈 변형** 확인!

### 6.2 전체 43종 임포트 클립 목록 & EMPED 전투 매핑 권장

> **주의:** Godot 4.7이 glTF 임포트 시 `_Loop` 접미사를 자동 제거하고 `loop_mode = 1` (`Animation.LOOP_LINEAR`)로 변환합니다. 아래 **Godot 임포트 클립명**을 사용하세요.

#### 전투 · 대시 · 파쿠르 핵심 추천 클립 (23종)
| EMPED 추천 용도 | Godot 임포트 클립명 | 길이 | 루프 | 트랙 수 |
| :--- | :--- | :---: | :---: | :---: |
| 검 평타 1타 / 2타 / 3타 | **`Sword_Regular_A`**, **`Sword_Regular_B`**, **`Sword_Regular_C`** | `0.433s` / `0.533s` / `2.000s` | `NONE (0)` | 52 |
| 검 회수 동작 (캔슬 후딜) | `Sword_Regular_A_Rec`, `Sword_Regular_B_Rec` | `0.967s` / `1.033s` | `NONE (0)` | 52 |
| 검 3연 콤보 / 강공격 콤보 | **`Sword_Regular_Combo`**, **`Sword_Heavy_Combo`** | `3.000s` / `4.333s` | `NONE (0)` | 52 |
| 대시 일섬 (`D+C` / `D+X`) | **`Sword_Dash`** | `1.567s` | `NONE (0)` | 52 |
| 검 가드 (`X+C`) | **`Sword_Block`** | `1.233s` | `NONE (0)` | 52 |
| 맨손 훅 강타 & 회수 | **`Melee_Hook`**, `Melee_Hook_Rec` | `0.467s` / `0.600s` | `NONE (0)` | 52 |
| 닌자 점프 도약 · 체공 · 착지 | **`NinjaJump_Start`**, **`NinjaJump_Idle`**, **`NinjaJump_Land`** | `0.967s` / `2.000s (LOOP)` / `1.267s` | `0 / 1 / 0` | 52 |
| 강타 넉백 피격 | **`Hit_Knockback`** | `0.833s` | `NONE (0)` | 52 |
| 대시 슬라이딩 시작 · 유지 · 종료 | **`Slide_Start`**, **`Slide`**, **`Slide_Exit`** | `0.833s` / `2.000s (LOOP)` / `0.500s` | `0 / 1 / 0` | 52 |
| 투척 / 암기 발사 | **`OverhandThrow`** | `1.333s` | `NONE (0)` | 52 |
| 방패 가드 / 대시 / 강타 / 브레이크 | `Idle_Shield` (`LOOP`), `Shield_Dash`, `Shield_OneShot`, `Idle_Shield_Break` | `2.500s` / `1.100s` / `0.833s` / `1.067s` | `1 / 0 / 0 / 0` | 52 |
| 팔짱 대기 (조로/이타치/샹크스 로비) | **`Idle_FoldArms`** | `2.500s` | `LOOP (1)` | 52 |
| 기상 (다운 → 대기) | **`LayToIdle`** | `1.533s` | `NONE (0)` | 52 |

#### 기타 내장 클립 인덱스 (로비·연출·상호작용 20종)
- `A_TPose` (`2.500s`), `Chest_Open` (`1.367s`), `ClimbUp_1m` (`0.667s`), `Consume` (`1.333s`), `Farm_Harvest` (`2.500s`), `Farm_PlantSeed` (`2.767s`), `Farm_Watering` (`3.800s`), `Idle_Lantern` (`2.500s`, LOOP), `Idle_No` (`2.500s`, LOOP), `Idle_Rail` (`2.500s`, LOOP), `Idle_Rail_Call` (`2.500s`), `Idle_TalkingPhone` (`2.933s`, LOOP), `TreeChopping` (`0.967s`, LOOP), `Walk_Carry` (`2.000s`, LOOP), `Yes` (`2.500s`), `Zombie_Idle` (`1.333s`, LOOP), `Zombie_Scratch` (`1.800s`), `Zombie_Walk_Fwd` (`1.333s`, LOOP).

---

## 7. Wave 2 (`32번 세션`) 즉시 연동 코드 스니펫

```gdscript
# 1) base_fighter.glb AnimationPlayer에 UAL2 전투 클립 마운트
var ual2_scene: PackedScene = load("res://assets/models/animations/combat_ual2.glb")
if ual2_scene:
	var ual2_inst := ual2_scene.instantiate()
	var ual2_ap := ual2_inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ual2_ap and _anim_player:
		var lib := AnimationLibrary.new()
		for clip_name in ual2_ap.get_animation_list():
			lib.add_animation(clip_name, ual2_ap.get_animation(clip_name).duplicate())
		_anim_player.add_animation_library("ual2", lib) # _anim_player.play("ual2/Sword_Regular_A")
	ual2_inst.queue_free()

# 2) 무기 .glb 장착 (RightHandAttach / LeftHandAttach 기준)
var wado := (load("res://assets/models/weapons/katana_wado.glb") as PackedScene).instantiate()
wado.rotation_degrees = Vector3(90.0, 0.0, 0.0) # +Y 칼날 -> +Z 무기 전방 축 정렬
right_hand_attach.add_child(wado)
```
