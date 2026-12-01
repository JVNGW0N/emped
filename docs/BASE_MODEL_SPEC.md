# EMPED 베이스 캐릭터 3D 모델 명세서 (`BASE_MODEL_SPEC.md`)

> **작성:** 4번 지식·기획·QA 세션  
> **수신:** 2번 외형·리깅 세션 ("탈-로블록스" 베이스 스켈레톤 교체 작업용)  
> **파일 위치:** `res://assets/models/base_fighter.glb` (`emped/assets/models/base_fighter.glb`)  
> **검증 상태:** Godot `4.7.2-stable` `--headless --rendering-method gl_compatibility` 임포트 & 로드 **에러 0건 통과** (`IMPORT_EXIT=0`, `INSPECT_EXIT=0`)

---

## 1. 출처 · 라이선스 · 경량화 스펙

| 항목 | 값 | 비고 |
| :--- | :--- | :--- |
| **원본 에셋** | **Quaternius — Universal Animation Library (Godot Standard)** | 스탠다드 휴머노이드 마네킹 + 46종 애니메이션 포함 |
| **원작자** | Quaternius (`https://quaternius.com` / `https://quaternius.itch.io/universal-animation-library`) | |
| **다운로드 미러** | `https://github.com/J-Ponzo/gltf-universal-animation-library` (`glTF/AnimationLibrary_Godot_Standard.gltf` + `.bin`을 무손실 GLB 2.0 단일 바이너리로 패키징) | 로그인 불필요 공개 미러 |
| **라이선스** | **CC0 1.0 Universal (Public Domain)** | 상업적 이용·수정·재배포 완전 자유, 저작자 표기 의무 없음 |
| **파일 크기** | **`3.08 MB`** (`3,232,220` bytes) | 외부 텍스처 0개, 단일 `.glb` 완결 |
| **총 삼각형 수** | **`13,743` tris** (`8,547` verts) | WebGL2 (`gl_compatibility`) 4인 대전 기준 경량 안전 범위 |
| **서피스 / 머티리얼** | **2 Surfaces**: `Surface 0 = M_Main` (`5,731 tris`, 본체 외피) / `Surface 1 = M_Joints` (`8,012 tris`, 관절/이너슈트) | EMPED `toon_character.gdshader` + `toon_outline.gdshader` 2개 슬롯에 즉시 오버라이드 가능 |
| **실제 신장 (AABB)** | **`1.829 m`** (`pos=(-0.972, 0.000, -0.164)`, `size=(1.944, 1.829, 0.370)`) | 기존 EMPED 3.7등신(`1.84m`)과 거의 1:1 일치 — **스케일 `1.0` 바로 사용 가능** |
| **정면 방향 (Forward)** | **`+Z` (`Vector3(0, 0, +1)`)** *(발끝 `DEF-toe` `z=+0.113` > 발목 `DEF-foot` `z=-0.036`)* | 기존 EMPED `visual_root.rotation.y = atan2(facing_dir.x, facing_dir.z)`와 **방향 완전 일치 (180° 회전 불필요!)** |

---

## 2. 씬 트리 구조 (`res://assets/models/base_fighter.glb`)

```text
base_fighter (Node3D)
├── Rig (Node3D)
│   └── Skeleton3D (Skeleton3D — 53 bones)
│       └── Mannequin (MeshInstance3D — Surface 0: M_Main, Surface 1: M_Joints)
└── AnimationPlayer (AnimationPlayer — 46 clips)
```

- `Skeleton3D` 노드 경로: `Rig/Skeleton3D`
- `MeshInstance3D` 노드 경로: `Rig/Skeleton3D/Mannequin`
- `AnimationPlayer` 노드 경로: `AnimationPlayer`

---

## 3. `Skeleton3D` 핵심 본(Bone) 소켓 매핑 가이드 (`BoneAttachment3D`)

2번 세션이 기존 19종 액세서리(`acc_*`)와 각성 릭(`awakening_*`)을 `BoneAttachment3D`로 이식할 때 사용하는 **핵심 본 이름**입니다.

### 3.1 EMPED 소켓 ↔ `Skeleton3D` 본 1:1 매핑
| EMPED 기존 소켓 | 연결할 `Skeleton3D` 본 이름 | 본 인덱스 | Rest 글로벌 위치 `(x, y, z)` | 부착 팁 / 오프셋 참고 |
| :--- | :--- | :---: | :---: | :--- |
| **루트 / 각성 릭 루트** | `root` 또는 `DEF-hips` | `00` / `01` | `(0.000, 0.000, 0.000)` / `(0.000, 0.917, -0.050)` | 바닥 기준 각성(`kaido_dragon`, `susanoo`)은 `root`, 허리/꼬리(`kurama_9tails`)는 `DEF-hips` |
| **머리 (`accessory_head_attach`)** | **`DEF-head`** *(목: `DEF-neck`)* | `06` (`05`) | `(0.000, 1.569, 0.005)` | 밀짚모자·서클릿·화염모자·용뿔·헤어 부착 |
| **가슴 / 상체 (`torso_pivot`)** | **`DEF-spine.003`** *(중앙: `DEF-spine.002`, 복부: `DEF-spine.001`)* | `04` (`03`, `02`) | `(0.000, 1.315, -0.005)` | 자켓·갑옷·흉갑 부착 기준 |
| **등 (`accessory_back_attach`)** | **`DEF-spine.003`** | `04` | `(0.000, 1.315, -0.005)` | 등 부착물(망토·검집·구름 날개·두루마리)은 로컬 `-Z` (`z ≈ -0.15 ~ -0.19`) 오프셋 적용 |
| **오른손 (`right_hand_attach`)** | **`DEF-hand.R`** *(팔뚝: `DEF-forearm.R`, 상완: `DEF-upper_arm.R`)* | `29` (`28`, `27`) | `(-0.739, 1.441, -0.065)` | `+Z` 정면 기준 캐릭터 오른손은 `-X` 방향 |
| **왼손 (`left_hand_attach`)** | **`DEF-hand.L`** *(팔뚝: `DEF-forearm.L`, 상완: `DEF-upper_arm.L`)* | `10` (`09`, `08`) | `(+0.739, 1.441, -0.065)` | `+Z` 정면 기준 캐릭터 왼손은 `+X` 방향 |
| **어깨 (`shoulder`)** | `DEF-shoulder.L` / `DEF-shoulder.R` | `07` / `26` | `(±0.019, 1.458, 0.071)` | 해군 대장 코트 견장·갑옷 어깨뽕 |
| **다리 / 발 (`legs / feet`)** | `DEF-thigh.L/R`, `DEF-shin.L/R`, `DEF-foot.L/R`, `DEF-toe.L/R` | `45~52` | 발목 `y=0.104`, 발끝 `y=0.015` | 킥 이펙트·발바닥 스텝 먼지 위치 참조 |

### 3.2 전체 53개 본 목록 (참고용)
- **척추/머리 (7)**: `root`, `DEF-hips`, `DEF-spine.001`, `DEF-spine.002`, `DEF-spine.003`, `DEF-neck`, `DEF-head`
- **왼팔/왼손가락 (19)**: `DEF-shoulder.L`, `DEF-upper_arm.L`, `DEF-forearm.L`, `DEF-hand.L`, `DEF-f_{index,middle,ring,pinky,thumb}.{01,02,03}.L`
- **오른팔/오른손가락 (19)**: `DEF-shoulder.R`, `DEF-upper_arm.R`, `DEF-forearm.R`, `DEF-hand.R`, `DEF-f_{index,middle,ring,pinky,thumb}.{01,02,03}.R`
- **양다리 (8)**: `DEF-thigh.L`, `DEF-shin.L`, `DEF-foot.L`, `DEF-toe.L`, `DEF-thigh.R`, `DEF-shin.R`, `DEF-foot.R`, `DEF-toe.R`

---

## 4. 내장 애니메이션 클립 목록 (총 46종 · Godot 임포트명 기준)

> **주의:** Godot 4.7이 glTF 임포트 시 `_Loop` 접미사를 자동 제거하고 `Animation.LOOP_LINEAR`로 변환했습니다. 코드에서는 반드시 아래 **Godot 임포트 클립명**을 호출하세요.

### 4.1 EMPED 전투 상태머신(FSM) 권장 매핑표
| EMPED 상태 / 액션 | 권장 클립명 | 길이 | 루프 | 튜닝 권장 (`custom_speed` / 블렌드) |
| :--- | :--- | :---: | :---: | :--- |
| `IDLE` (대기) | **`Idle`** *(무기 대기: `Sword_Idle`)* | `2.500s` | `LOOP_LINEAR` | `blend = 0.12s` |
| `MOVE` (걷기/이동) | **`Jog_Fwd`** *(느린 걷기: `Walk`)* | `0.917s` | `LOOP_LINEAR` | `speed = 1.15 ~ 1.30` |
| `DASH` (대시 돌진) | **`Sprint`** | `0.667s` | `LOOP_LINEAR` | `speed = 1.25` |
| `JUMP` (도약 / 체공 / 착지) | **`Jump_Start`** → **`Jump`** → **`Jump_Land`** | `1.333s` / `2.500s` / `1.250s` | `NONE` / `LOOP` / `NONE` | `Jump_Start`는 `speed = 2.0`으로 경쾌하게 |
| `ATTACK` (맨손 약/강) | **`Punch_Jab`**, **`Punch_Cross`**, `Punch_Enter` | `0.833s` / `1.000s` | `NONE` | `speed = 2.2 ~ 2.8` (겟앰프드식 고속 스냅!) |
| `ATTACK` (검/무기) | **`Sword_Attack`** *(루트모션 주의: `_RM` 말고 기본 사용!)* | `1.500s` | `NONE` | `speed = 2.4 ~ 3.0` |
| `AIM` (`Z` 정지 조준) | **`Spell_Simple_Idle`** 또는 **`Pistol_Aim_Neutral`** | `2.083s` / `0.167s` | `LOOP` / `NONE` | 원거리 사격/마법 시 **`Spell_Simple_Shoot`** (`0.500s`) |
| `GUARD` (`X+C` 가드) | **`Crouch_Idle`** 또는 `Spell_Simple_Enter` | `2.917s` / `0.500s` | `LOOP` / `NONE` | 가드 방패 VFX와 조합 |
| `STUNNED` (피격 경직) | **`Hit_Chest`**, **`Hit_Head`** | `0.333s` / `0.417s` | `NONE` | 약타=`Hit_Chest`, 강타=`Hit_Head` |
| `UKEMI` / 구르기 회피 | **`Roll`** *(제자리 버전, `_RM` 제외)* | `1.458s` | `NONE` | `speed = 2.2` |
| `DOWNED` / `DEAD` | **`Death01`** | `2.375s` | `NONE` | 다운 시 후반부 프레임 정지 또는 `speed = 1.6` |
| `PICKUP` (아이템 줍기) | **`PickUp_Table`** | `0.833s` | `NONE` | `speed = 2.0` |

### 4.2 전체 46개 클립 알파벳순 인덱스
- **전투/액션 (16)**: `Hit_Chest` (`0.333s`), `Hit_Head` (`0.417s`), `Death01` (`2.375s`), `Punch_Enter` (`0.833s`), `Punch_Jab` (`0.833s`), `Punch_Cross` (`1.000s`), `Sword_Idle` (`1.667s`), `Sword_Attack` (`1.500s`), `Sword_Attack_RM` (`1.500s`), `Spell_Simple_Enter` (`0.500s`), `Spell_Simple_Idle` (`2.083s`, LOOP), `Spell_Simple_Shoot` (`0.500s`), `Spell_Simple_Exit` (`0.417s`), `Pistol_Idle` (`1.667s`, LOOP), `Pistol_Aim_Neutral/Up/Down` (`0.167s`), `Pistol_Shoot` (`0.625s`), `Pistol_Reload` (`1.667s`)
- **이동/점프/회피 (12)**: `Idle` (`2.500s`, LOOP), `Walk` (`1.333s`, LOOP), `Walk_Formal` (`1.333s`, LOOP), `Jog_Fwd` (`0.917s`, LOOP), `Sprint` (`0.667s`, LOOP), `Jump_Start` (`1.333s`), `Jump` (`2.500s`, LOOP), `Jump_Land` (`1.250s`), `Crouch_Idle` (`2.917s`, LOOP), `Crouch_Fwd` (`2.000s`, LOOP), `Roll` (`1.458s`), `Roll_RM` (`1.458s`)
- **로비/소셜/기타 (15)**: `A_TPose` (`0.167s`), `Dance` (`1.000s`, LOOP), `Idle_Talking` (`2.917s`, LOOP), `Idle_Torch` (`1.250s`, LOOP), `Interact` (`2.000s`), `PickUp_Table` (`0.833s`), `Push` (`2.667s`, LOOP), `Driving` (`1.667s`, LOOP), `Fixing_Kneeling` (`5.167s`), `Sitting_Enter` (`1.292s`), `Sitting_Idle` (`1.667s`, LOOP), `Sitting_Talking` (`2.917s`, LOOP), `Sitting_Exit` (`1.000s`), `Swim_Idle` (`3.333s`, LOOP), `Swim_Fwd` (`1.333s`, LOOP)

> **⚠️ Root Motion (`_RM`) 주의사항**: `Roll_RM`, `Sword_Attack_RM`은 루트 본 이동이 포함되어 있으므로, 물리 이동을 `CharacterBody3D`가 직접 제어하는 EMPED에서는 반드시 일반 버전인 **`Roll`**, **`Sword_Attack`**을 사용하세요.

---

## 5. 2번 외형 세션 적용 시 WebGL2 / 셰이더 팁

1. **카툰 셰이더 즉시 교체**: `Mannequin` (`MeshInstance3D`)의 `set_surface_override_material(0, toon_main_mat)`과 `set_surface_override_material(1, toon_joints_mat)`로 스타일별 색상(격투가·스파이·에스퍼·검사) + 검은 먹선 외곽선(`toon_outline.gdshader`)을 바로 입힐 수 있습니다.
2. **SD/소년만화 비율 미세 튜닝**: 마네킹은 6~7등신 표준 체형(`1.829m`)이므로, 원한다면 `DEF-head` 본 스케일을 `1.15 ~ 1.25`로 살짝 키우거나 전체 `scale = Vector3(1.04, 0.96, 1.04)`로 조정하면 겟앰프드/소년만화 감성에 더 가까워집니다.
3. **기존 각성 폼 호환**: 카이도우 완전 청룡(`hide_human_body = true`) 등 변신 시에는 `base_fighter` 인스턴스의 `visible = false`로 숨기고 각성 릭을 띄우면 기존 `rig_dispatcher.gd` 계약과 100% 호환됩니다.
