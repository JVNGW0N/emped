# Anime Brawler Pose & Model Study — *One Piece* / *Naruto* × EMPED LoL 4 Champions

> **작성 부서**: EMPED Studio — 4·7. 3D 모델·리깅·애니 포즈 리드 (Wave 4A)  
> **대상 캐릭터**: `LOL_ZED` (제드), `LOL_LEESIN` (리신), `LOL_YASUO` (야스오), `LOL_LUX` (럭스)  
> **레퍼런스**: *Naruto Shippuden: Ultimate Ninja Storm 4 / Connections*, *One Piece: Pirate Warriors 4*, *One Piece: Fighting Path*, *One Piece Bounty Rush*

---

## 1. Before 실사 GPU 검수 & 근본 원인 진단

`Forward+` (`1600×900`) 초기 캡처(`before_lol4_closeup_fp.png`, `before_lol4_heads_fp.png`) 및 `base_fighter.glb` 소켓·본 실측(`DEF-head` local `y=[-0.0066..0.250]`, `rx_max=0.0912`, `z=[-0.109..+0.107]`; `AccessoryHeadAttach` `y=-0.035, scale=0.52` 기준 눈 `y=0.313`, 이마 `y=0.413`, 정수리 `y=0.548`; `AccessoryTorsoAttach` 기준 허리 `rx=0.147, rz=0.120`, 가슴 `rx=0.209, rz_front=0.142`)을 통해 확인된 **"못생겨 보이던 5대 원인"**:

| 대상 | Before 결함 진단 | 근본 원인 |
|---|---|---|
| **제드 (`LOL_ZED`)** | 투구 폭이 과대해 둥근 헬멧처럼 보이고 안테나형 뿔이 수직으로 솟음. 얼굴 슬릿이 2D 남색 사각형 위 3줄 핑크 막대로 보임. 전신/무기가 하늘색으로 뜨는 현상. | `mask_zed_shadow.glb` 폭(`rx=±0.144`) 과다 및 수직 뿔, `gunmetal_mat` 고메탈(`0.88`)/저거칠기(`0.22`)가 Sky Arena 하늘색 반사, `edge_aura_mat`의 파란빛 `color.lerp` 혼입. |
| **리신 (`LOL_LEESIN`)** | 공용 `StyleOrnaments` 바가지 머리로 실루엣 단조로움. 염주 구슬이 가슴에 파묻히거나 너무 큼. 허리띠가 훌라후프처럼 공중에 뜸. 손목에서 흰 뿔 위스프가 삐져나옴. | `_acc_provides_own_full_hair()`에 `LOL_LEESIN` 미포함, `LeeSinPrayerBeads` 곡률·Z깊이 오차, `LeeSinWaistSash` 반지름(`rx=0.208` vs `0.147`), 정적 손목 오라 뿔, 차렷형 `Idle` 포즈. |
| **야스오 (`LOL_YASUO`)** | 이마·정수리 뒤쪽 대머리 구멍 노출. 사방으로 뻗은 포니테일 뿔. 등 뒤 1.1m 흰색 막대형 스카프. 박스형 견갑/목깃. 카타나가 옆 챔피언(리신) 쪽을 찌름. | 헤어 돔 반경/전면 앞머리 부족, `YasuoWindSash` 수평 연장 길이(`z=-1.06`) 및 백색 플라스틱 색감, `Sword_Idle` 기반 + 우측으로 열린 `spine` 회전으로 무기가 화면 왼쪽(`-X`) 침범. |
| **럭스 (`LOL_LUX`)** | 금발 이마 위 허공에 뜨는 티아라(`rx=0.188` vs `0.165`). 과노출 순백 흉갑·피부에 파묻힌 로열블루 라펠(`z=0.148 < 0.178`). 일자 튜브형 옆머리, 개구리 쩍벌 스탠스 및 프레임 잘리는 수직 지팡이. | 두개골 곡면과 불일치한 티아라 반경, 곡면 흉갑(`z_max=0.178`) 내부에 묻힌 가슴 장식, `0.98` 고명도 피부/갑주(WebGL2 백화), `Sword_Idle` 기마 자세 + `90°` 수직 지팡이 각도. |

---

## 2. *One Piece* / *Naruto* 대전 게임 조형·포즈 3원칙 이식

### ① 낮은 무게중심 & 비대칭 S-커브 전투 스탠스 (`combat_motion_choreographer.gd`)
원피스(`PW4`, `Fighting Path`)와 나루토(`Storm 4`) 캐릭터가 정면·쿼터뷰 모두에서 역동적으로 보이는 핵심은 **정적 대칭 제거**에 있다.
- **Tri-Axis Counter-Twist**: `Hips`, `Spine`, `Head`가 같은 방향으로 돌지 않고 `Hips +Y → Spine +Y(가속) → Head -Y(타겟 주시)` 역회전(`Counter-Twist`)을 형성해 목·허리 S-커브 텐션을 생성.
- **비대칭 가드 높낮이**:
  - **제드 (`"lol_zed"`)**: 나루토 스톰 닌자풍 전방 숙임(`spine.x=+0.22`) + 왼손 흉부 앞 가드 + 오른손 뒷허리 코일 크로스 클로.
  - **리신 (`"lol_leesin"`)**: 록 리/가이풍 용권 무술 스탠스 — 앞손(`+X`) 견제, 뒷손(`-X`) 늑골 옆 장전 주먹, 넓은 궁보-기마 보폭.
  - **야스오 (`"lol_yasuo"`)**: 조로/낭인 발도(Iaido) 풍 왼쪽 어깨 리드 코일 + 오른손 카타나를 자신 오른쪽 뒷허리(`-Z`) 아래로 비스듬히 눕혀 인접 캐릭터 침범 없이 날렵한 대각 리딩 라인 형성.
  - **럭스 (`"lol_lux"`)**: 우아한 직립 마도 기사 포즈(`0.0` 접지) + 데마시아 스태프를 앞쪽 `~28°` 대각선으로 세워 상단 크리스탈이 어깨·두부 실루엣과 자연스럽게 어우러지도록 조율.
- **발바닥 접지 보정**: `out_body_pos.y`를 `0.0 ~ -0.006` 범위로 재보정해 무릎 굴곡 시에도 부츠 밑창이 하늘 콜로세움 바닥 타일 아래로 잠기지 않도록 고정.

### ② 실루엣 3대 앵커 (`acc_lol_classic.gd`, `assets/models/weapons/*.glb`)
1. **동세 헤드·등 장식**: 플랫 리본형 앞머리(`scale (1.44, 1.0, 0.42)`), 제드 후방 42° 스웹트 카부토 핀(`mask_zed_shadow.glb`), 야스오 상향-후방 와일드 포니테일 + 중력 낙하 네이비 하오리 리본, 리신 두 갈래 안대 꼬리 + 땋은 포니테일, 럭스 인워드 턱-프레이밍 옆머리 + 로열블루 하프 케이프.
2. **V-테이퍼 상체/허리 대비**: 모든 허리 오비·벨트를 `rx=0.154~0.156, rz=0.128~0.130`으로 두꺼운 틈 없이 밀착시키고, 하의 타셋/스커트 플레어로 하체 실루엣 분리.
3. **무기·질감 셀 통일**: Sky Arena 하늘 반사로 백화/청화되던 고메탈(`0.88`) 재질을 **툰 셰이더(`MB.make_toon_mat`)** 및 절제된 브러시드 메탈로 전환하고, 제드의 장갑·수리검(`claw_zed_shadow.glb`, `ZedBackShuriken`)을 다크 차콜 스틸 + 순수 크림슨 아우라로 통일.

### ③ 소년만화 SDF/Bezier 512×512 얼굴 규격 (`assets/textures/char/face_*.png`)
기존 호평 얼굴 에셋(`face_naruto.png`, `face_sasuke.png`)의 UV 스케일을 역산해 LoL 4종을 **2048×2048 슈퍼샘플링 → 512×512 Lanczos** 파이프라인으로 통일했다.
- **눈 규격**: `cx = 0.50 ± 0.168~0.172`, `cy = 0.398~0.408`, `ew = 0.214`, 가변폭 베지에 상·하 속눈썹, 2단 아이리스 그라데이션 + 2점 하이라이트.
- **블러 프린지 차단**: 홍조·눈빛 글로우 레이어 생성 시 투명 검은색 `(0,0,0,0)` 대신 **대응 색상의 Alpha=0 배경**에 가우시안 블러 적용.
- **WebGL2 피부톤 안전**: `sd_character_rig.gd`에서 `LOL_LUX` `"skin"`을 `(0.91, 0.73, 0.63)`, `"primary"`를 `(0.83, 0.86, 0.91)`으로 조정해 `gl_compatibility` 환경에서도 코/입술/라펠 명암이 날아가지 않도록 방어.

---

## 3. 수정 파일 목록 (Wave 4A 독점)
- `docs/ANIME_BRAWLER_POSE_AND_MODEL_STUDY.md`
- `scripts/rig/acc_lol_classic.gd`
- `scripts/rig/combat_motion_choreographer.gd`
- `scripts/sd_character_rig.gd` (`_get_accessory_palette_override`, `_get_lol_stance_profile`, `_acc_provides_own_full_hair`, `apply_accessory_visuals`, `_update_glb_pose`)
- `assets/textures/char/face_zed.png`, `face_leesin.png`, `face_yasuo.png`, `face_lux.png`
- `assets/models/weapons/mask_zed_shadow.glb`, `claw_zed_shadow.glb`, `pauldron_yasuo.glb`, `staff_lux_demacia.glb`
