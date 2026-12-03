# Route C 하이브리드 3D 캐릭터 파이프라인 — Phase 1 완결 보고 & 즉시 발사 런북

- **문서 상태:** `PHASE_1_INFRA_AND_PATH_A_COMPLETE` / 아트워크 판정 상태: **`AWAITING_ART_AUDIT`** *(제작 워커 자가 `APPROVE` 엄금 준수)*
- **담당 아키텍트:** `#4 3D 파이프라인 수석 아키텍트` (`gemini-4-carbon-high`)
- **연계 헌법·도구:** [ULTRA_SYNC_CHARACTER_PIPELINE.md](ULTRA_SYNC_CHARACTER_PIPELINE.md) · [ART_AUDITOR_PROTOCOL.md](ART_AUDITOR_PROTOCOL.md) · [cloud_3d_fetch.py](../../tools/cloud_3d_fetch.py) · [char_pipeline_scaffold.py](../../tools/char_pipeline_scaffold.py)
- **원시 도형·2D 그림판 금지 검증:** 원시 도형 인체 조형 `0%` · 2D 그림판 얼굴 합성 `0%` · 저장소 외부 격리(`C:/dev/emped_videos/cloud_3d_raw/`) `100%` 준수

---

## 1. Phase 1 핵심 달성 요약

대표님이 `~/.emped_3d_keys.env` 파일에 `FAL_KEY` 및 `TRIPO_API_KEY`를 기입하는 즉시 1초의 지체 없이 **경로 B 클라우드 하이폴리 조형(`Hyper3D Rodin Gen-2` / `Hunyuan3D-2` / `Tripo3D v3.0`)** 을 발사해 **경로 A 프로 애니 코어 베이스**와 결합할 수 있도록 Phase 1 기반 3대 과제를 모두 완결했습니다.

| 과제 구분 | 산출물 경로 | 기계 검증 / 실측 결과 | 비주얼 검수 상태 |
| :--- | :--- | :--- | :---: |
| **1. 클라우드 3D 생성기 CLI** | `tools/cloud_3d_fetch.py` | `--self-test` **`CLOUD_3D_FETCH_SELF_TEST_PASS` (`EXIT=0`)**<br/>`--check-keys` **`EXIT=0`** (`FAL_KEY=EMPTY`, `TRIPO_API_KEY=EMPTY`) | N/A (CLI 도구) |
| **2. 경로 A 프로 조각 애니 코어 확보** | `C:/dev/emped_videos/cloud_3d_raw/path_a_base/` | `validate-glb` **`GLB_GATE_PASS` (`EXIT=0`)**<br/>정규화 코어 `18,250 verts` · `91 joints` · 손가락 `23L + 23R` · `UV0=true` | **`AWAITING_ART_AUDIT`** |
| **3. Forward+ 실GPU 5앵글 PoC 캡처** | `C:/dev/emped_videos/cloud_3d_raw/poc_renders/` | `GTX 1060 6GB` (`D3D12 Forward+`, `4× MSAA`, `1280×1280` × 5장) | **`AWAITING_ART_AUDIT`** |

---

## 2. `tools/cloud_3d_fetch.py` 구축 및 실측 검증 결과

### 2.1 보안·아키텍처 설계 요점
- **외부 의존성 `0` (Python 3 표준 라이브러리 전용):** 추가 패키지 설치 없이 즉시 구동됩니다.
- **단일 보안 키 파일 동적 로드:** 오직 `Path.home() / ".emped_3d_keys.env"` (`~/.emped_3d_keys.env`)만 읽으며, `SecretRedactor`가 표준출력·표준에러·HTTP 예외 본문·메타 JSON 전 구간에서 비밀 키와 Base64 원본 바이트를 자동 마스킹합니다.
- **3대 클라우드 Image-to-3D 엔진 지원 + 자동 `validate-glb` 연계:**
  1. `fal-rodin`: `https://queue.fal.run/fal-ai/hyper3d/rodin` (`tier="Gen-2"`, `mesh_mode="Quad"`, `material="PBR"`, 최대 5장 멀티뷰 `--extra-images` 지원)
  2. `fal-hunyuan`: `https://queue.fal.run/fal-ai/hunyuan3d/v2` (`textured_mesh=true`, `octree_resolution=256`)
  3. `tripo-v3`: `https://api.tripo3d.ai/v2/openapi` 멀티파트 이미지 업로드(`/upload`) → `image_to_model`(`v3.0` → `v3.0-20250812` / `v2.5` → `v2.5-20250123`) 태스크 폴링 → `.glb` 다운로드 *(향후 v2 엔드포인트 종료 시 `https://openapi.tripo3d.ai/v3` 자동 페일오버 내장)*
- **저장 및 품질 게이트 자동 실행:** 다운로드된 `<slug>.glb`와 `<slug>_meta.json`을 `C:/dev/emped_videos/cloud_3d_raw/`에 저장한 직후 `tools/char_pipeline_scaffold.py validate-glb`를 자동 호출해 저폴리곤·무UV·불량 메쉬를 즉시 차단합니다.

### 2.2 `--self-test` & `--check-keys` 실측 로그
```text
> py tools/cloud_3d_fetch.py --self-test
...
VALIDATE_GLB_EXIT=0 passed=True verts=6400 uv0=True   # fal-rodin (Gen-2 Quad PBR)
VALIDATE_GLB_EXIT=0 passed=True verts=6400 uv0=True   # fal-hunyuan (Hunyuan3D-2)
VALIDATE_GLB_EXIT=0 passed=True verts=6400 uv0=True   # tripo-v3 (image_to_model v3.0)
VALIDATE_GLB_EXIT=2 passed=False verts=240 uv0=True   # 불량 저폴리곤 자동 차단 검증
CLOUD_3D_FETCH_SELF_TEST_PASS (EXIT=0)

> py tools/cloud_3d_fetch.py --check-keys
KEY_FILE=~/.emped_3d_keys.env EXISTS=true
FAL_KEY=EMPTY
TRIPO_API_KEY=EMPTY (EXIT=0)
```

---

## 3. 경로 A 프로 조각 애니 코어 베이스 확보 · `validate-glb` 실측 · 5앵글 PoC 렌더

### 3.1 확보 에셋 출처 · 라이선스 · SHA-256 · `validate-glb` 실측표
모든 원본 및 정규화 파일과 메타데이터 원장(`provenance_manifest.json`)은 저장소 외부 `C:/dev/emped_videos/cloud_3d_raw/path_a_base/`에 격리 보관되어 있습니다.

| 에셋 식별자 (파일명) | 공식 출처 및 라이선스 검증 | SHA-256 해시 | 버텍스 수 (`verts`) | 관절 / 손가락 본 (`joints` / `L·R`) | `TEXCOORD_0` UV / 재질 슬롯 | `validate-glb` 판정 |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| **`vroid_cc0_male_anime_base.vrm` / `.glb`** *(원본 보관본)* | **pixiv Inc. VRoid 공식 샘플 `HairSample_Male`**<br/>출처: `https://raw.githubusercontent.com/madjin/vrm-samples/master/vroid/beta/HairSample_Male.vrm` (branch: `master`)<br/>라이선스: **`CC0 1.0 Public Domain`** *(바이너리 내장 `VRM.meta.licenseName = "CC0"`, `commercialUssageName = "Allow"` 검증 완료)* | `7aeca142dabbc26ba0f5b9c998c8f3cb6df341287d67788427ac837223785a3f` | 고유 `18,145` *(서브프리미티브 합산 `965,948`)* | `91` 본<br/>(`L=23` / `R=23`) | `UV0 = true`<br/>(`14` 슬롯) | **`GLB_GATE_PASS` (`EXIT=0`)** |
| **`vroid_cc0_male_anime_base_normalized.glb`** *(주력 남성 코어 정규화본)* | 위 `CC0 1.0` 원본을 **Blender 5.3**에서 원시 도형 생성 `0%`로 무손실 glTF2 정규화 (114개 헤어 드로우콜 → **단일 `1` 프리미티브 병합**, 용량 `18.48MB → 9.76MB` 경량화, `J_Bip_*` 5손가락 리그 보존) | `fc43ae0943f101bbe664314117dbf5e486513810493b54fe953e3f48d6d264a1` | **`18,250`** | **`91` 본**<br/>(**`L=23` / `R=23`**) | `UV0 = true`<br/>(`14` 슬롯 → 의상 결합 시 4슬롯 병합 예정) | **`GLB_GATE_PASS` (`EXIT=0`)** |
| **`vrmc_official_vrm1_twist_sample.vrm` / `.glb`** *(VRM 1.0 표준 보조 레퍼런스)* | **VRM Consortium 공식 `VRM1_Constraint_Twist_Sample`**<br/>출처: `https://raw.githubusercontent.com/vrm-c/vrm-specification/master/samples/VRM1_Constraint_Twist_Sample/vrm/VRM1_Constraint_Twist_Sample.vrm` (branch: `master`)<br/>라이선스: **`VRM Public License 1.0`** (`commercialUsage = "corporation"`, `creditNotation = "unnecessary"`, 수정·재배포 허용) | `12c2b97e95e700783a6a550dc0eee2d7880aeedccef9ae67bc4c5a2f0f2631a2` | **`24,951`** | **`154` 본**<br/>(**`L=15` / `R=15`**) | `UV0 = true`<br/>(`13` 슬롯) | **`GLB_GATE_PASS` (`EXIT=0`)** |

### 3.2 Forward+ 실GPU 5앵글 PoC 렌더 제출 명세 (`AWAITING_ART_AUDIT`)
`Godot 4.7.2-stable` (`D3D12 Forward+`, `NVIDIA GeForce GTX 1060 6GB`, `4× MSAA`, `1280×1280`, `toon_outline.gdshader` 색상 연동 외곽선 + 60-30-10 명도 상한 보정)으로 렌더링한 5앵글 시각 증거입니다.

| 앵글 키 | 저장소 외부 렌더 경로 | 해상도 / 용량 | SHA-256 | 제작자 자체 사전 점검 메모 *(승인 아님 — 독립 `[ART-AUDITOR]` 상정 대기)* |
| :--- | :--- | :---: | :--- | :--- |
| **`front`** | `C:/dev/emped_videos/cloud_3d_raw/poc_renders/front.png` | `1280×1280` (`292 KB`) | `abd6399f573dde183def09da102202e1bb51d7a02205fc69a0007f02ae0753a5` | 8등신 남성 애니 비례, 좌·우 펼쳐진 **5손가락 전 마디** 노출, 순백 화이트아웃 없는 의상 주름 명암 |
| **`side`** | `C:/dev/emped_videos/cloud_3d_raw/poc_renders/side.png` | `1280×1280` (`222 KB`) | `f2d4e8a5f53db3bd50959e8f660a325a2ad94dc8c7683fdefcb1aa580724fca4` | 이마→콧대→코끝→입술→턱선 입체 애니 옆모습 실루엣, 자연스러운 목 두께·각도 |
| **`back`** | `C:/dev/emped_videos/cloud_3d_raw/poc_renders/back.png` | `1280×1280` (`280 KB`) | `318a83cf1fffd40a2c813fd78f76401301548b6bea68a923688aa0636a329223` | 레이어드 뒷머리 테이퍼링 볼륨, 후드·어깨 재봉선 폴드 |
| **`face_closeup`** | `C:/dev/emped_videos/cloud_3d_raw/poc_renders/face_closeup.png` | `1280×1280` (`940 KB`) | `0991114efac0c3bd714eb6c87e085105e18cb9022f2f5a82a5e87c6683c8e1d3` | 3D 안구 홍채·하이라이트, 알파 컷아웃 속눈썹·눈썹(검은 사각 번짐 `0%`), 세피아 잉크 턱선 외곽선 |
| **`in_game_pose`** | `C:/dev/emped_videos/cloud_3d_raw/poc_renders/in_game_pose.png` | `1280×1280` (`331 KB`) | `a497496bb10e4a0dc8d68ae43a0af83738ab9d4ac275fc89fff65267742b23fc` | 3/4 격투 스탠스 스키닝 검증 — 오른손 3마디 파지 그립 + 왼손 5손가락 펼침 가드, 관절 비틀림 `0%` |

> [!IMPORTANT]
> **삼권분립 준수 (`ART_AUDITOR_PROTOCOL.md`):**
> 본 세션(`#4 3D 파이프라인 수석 아키텍트`)은 제작 세션이므로 최종 시각 `APPROVE`를 선언하지 않습니다. 위 5종 이미지는 독립 **`[ART-AUDITOR]` (`gemini-4-carbon-high`)** 세션의 정식 육안 감사를 대기(`AWAITING_ART_AUDIT`)하며, 승인 전까지 메인 빌드(`build/web/`) 및 `/studio/` 노출은 `0%` 차단됩니다.

---

## 4. API 키 입력 즉시 실행하는 복붙용 1줄 런북 (Windows PowerShell)

### 4.1 키 설정 상태 1초 점검 (`~/.emped_3d_keys.env` 저장 직후)
`~/.emped_3d_keys.env` 파일에 `FAL_KEY=...` 및 `TRIPO_API_KEY=...` 기입 후 아래 1줄로 키 인식 여부를 안전하게 확인합니다(키 값은 절대 화면에 출력되지 않음).

```powershell
py C:\dev\emped\tools\cloud_3d_fetch.py --check-keys
```

### 4.2 플래그십 에셋 6종 즉시 생성 1줄 커맨드 (원화 경로만 준비된 정면/측면 시트로 지정)

1. **샹크스 — 패왕의 대망토 & 셔츠 의상 (`fal.ai Hyper3D Rodin Gen-2` · Clean Quad PBR):**
```powershell
py C:\dev\emped\tools\cloud_3d_fetch.py fal-rodin --image C:\dev\emped_videos\cloud_3d_raw\concepts\shanks_outfit_front.png --name shanks_captain_coat_quad --tier Gen-2 --mesh-mode Quad --quality high --material PBR
```

2. **샹크스 — 명검 그리폰 (`Tripo3D v3.0` · Quad 무기 스컬프트 & 자동 `validate-glb`):**
```powershell
py C:\dev\emped\tools\cloud_3d_fetch.py tripo-v3 --image C:\dev\emped_videos\cloud_3d_raw\concepts\shanks_gryphon_sword.png --name shanks_gryphon_sword --model-version v3.0 --quad --asset-type weapon
```

3. **카이도우 — 도깨비 쌍뿔 + 퍼 망토 + 요대 갑주 (`fal.ai Hyper3D Rodin Gen-2` · Clean Quad PBR):**
```powershell
py C:\dev\emped\tools\cloud_3d_fetch.py fal-rodin --image C:\dev\emped_videos\cloud_3d_raw\concepts\kaido_armor_front.png --name kaido_oni_cape_and_horns_quad --tier Gen-2 --mesh-mode Quad --quality high --material PBR
```

4. **카이도우 — 거대 금쇄봉 하사카이 (`Tripo3D v3.0` · Quad 무기 스컬프트):**
```powershell
py C:\dev\emped\tools\cloud_3d_fetch.py tripo-v3 --image C:\dev\emped_videos\cloud_3d_raw\concepts\kaido_hassaikai_club.png --name kaido_hassaikai_kanabo --model-version v3.0 --quad --asset-type weapon
```

5. **카이도우 — 각성 청룡 크리처 하이폴리 조형 (`fal.ai Hyper3D Rodin Gen-2` vs `Hunyuan3D-2` 듀얼 비교 생성):**
```powershell
py C:\dev\emped\tools\cloud_3d_fetch.py fal-rodin --image C:\dev\emped_videos\cloud_3d_raw\concepts\kaido_azure_dragon.png --name kaido_azure_dragon_rodin_quad --tier Gen-2 --mesh-mode Quad --quality high --material PBR; py C:\dev\emped\tools\cloud_3d_fetch.py fal-hunyuan --image C:\dev\emped_videos\cloud_3d_raw\concepts\kaido_azure_dragon.png --name kaido_azure_dragon_hunyuan_v2
```

6. **멀티뷰(정면+측면+후면) 정밀 생성 예시 (`--extra-images` 활용):**
```powershell
py C:\dev\emped\tools\cloud_3d_fetch.py fal-rodin --image C:\dev\emped_videos\cloud_3d_raw\concepts\shanks_front.png --extra-images C:\dev\emped_videos\cloud_3d_raw\concepts\shanks_side.png C:\dev\emped_videos\cloud_3d_raw\concepts\shanks_back.png --name shanks_multiview_rodin_quad --tier Gen-2 --mesh-mode Quad --quality high --material PBR
```
