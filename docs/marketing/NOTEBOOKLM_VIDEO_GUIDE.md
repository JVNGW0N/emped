# EMPED NotebookLM 홍보 동영상(Video Overview) 제작 완료 보고 & 활용 가이드

> **작성:** `[Wave 4B — 12. 홍보·영상팀 (NotebookLM 동영상 제작 리드)]`  
> **제작 일시:** `2026-12-02 KST`  
> **소스 마스터 문서:** [`docs/marketing/EMPED_PROMO_NOTEBOOKLM_SOURCE.md`](./EMPED_PROMO_NOTEBOOKLM_SOURCE.md)

---

## 1. 최종 제작 결과 요약 (완료 · MP4 다운로드 검증)

`notebooklm-mcp`의 저장된 CLI 인증 토큰이 만료(`Authentication expired`)된 상태였으나, 보안/인증 우회 없이 **Aside 브라우저(이미 Google PLUS 계정 `wjdgur2255@gmail.com`으로 로그인된 세션)**를 통해 공식 NotebookLM 웹 스튜디오에서 **실제 한국어 동영상 개요(Video Overview) 생성과 MP4 다운로드까지 완료**했습니다.

| 항목 | 확인된 결과 |
| :--- | :--- |
| **NotebookLM 노트북 제목** | `EMPED — 겟앰×로사 단일 용병 난투 홍보 & Sprint 40 패치 쇼케이스` |
| **NotebookLM 노트북 링크** | https://notebook.google.com/notebook/b09583e1-926d-4358-8f7f-7bb97ef06326 |
| **업로드된 소스 (총 6개)** | 1. `EMPED_PROMO_NOTEBOOKLM_SOURCE.md` (스토리텔링 마스터 소스)<br>2. `hero_boss_raid.jpg` (`2.5×` 거대 보스 레이드 · 천공 콜로세움)<br>3. `rooftop_phase2.jpg` (`네온 타워 옥상` 페이즈 2 광폭화)<br>4. `hero_duel_compare.jpg` (`#03 성좌 중력 해머` vs `#19 카이도우` 모델 분리)<br>5. `pve_reward_rank.jpg` (`S랭크` 토벌 정산 & 무파괴 성장 모달)<br>6. `combat_lockon.jpg` (오토에임 폐기 · `Z` 수동 3D 락온 레티클) |
| **비디오 아티팩트 이름** | `EMPED 3D 난투 액션 쇼케이스` |
| **생성 옵션** | 형식: **`설명 동영상 (16:9 Explainer)`** · 언어: **`한국어`** · 시각 스타일: `자동 선택` · 홍보 트레일러 포커스 프롬프트 적용 |
| **비디오 상태** | **생성 완료 (`READY`) & MP4 로컬 저장·무결성 검증 완료** |
| **지정 임시 폴더 MP4 경로** | `C:\Users\wjdgu\AppData\Local\Temp\emped_w4_video\emped_promo_overview.mp4` |
| **원본 다운로드 MP4 경로** | `C:\Users\wjdgu\Downloads\EMPED_3D_난투_액션_쇼케이스.mp4` |

### 1.1 `ffprobe` 실측 영상 스펙 & 프레임 육안 검수
- **해상도 / 프레임:** `1280 × 720` (16:9), `24 fps`, `H.264 (High)`
- **오디오:** `AAC (LC)`, `44,100 Hz`, `mono`, `95 kb/s`
- **재생 길이:** **`07:19.55` (`439.55초`)**
- **파일 용량 / 비트레이트:** **`45,348,912 bytes` (`~43.25 MiB`)**, `825 kb/s`
- **샘플 프레임 육안 검수 (`10s` / `120s` / `240s` / `390s`):**
  - `00:10`: 타이틀 슬라이드(`EMPED 3D 난투 액션 쇼케이스`) 및 브라우저 액션 일러스트 정상 출력
  - `02:00`: `"마우스 0%! 오직 키보드 조작으로 완성되는 진정한 실력주의 컨트롤."` 한글 키 메시지 슬라이드 정상 출력
  - `04:00`: 보스 레이드 흐름도(`장판 충전 → 용병 태그 → 카운터 폭딜 4.5S / 1.65X`) 3단 인포그래픽 슬라이드 정상 출력
  - `06:30`: 무설치 웹 플레이(`FREE`) 강조 슬라이드 정상 출력

---

## 2. 실행 경위 상세 (경로 A → 경로 B)

1. **경로 A (`notebooklm-mcp`) 점검:**
   - `notebook_list` 및 `refresh_auth` 실행 결과 `"Authentication expired"` (`auth_status: "stale"`) 반환.
   - 보안 및 인증 원칙에 따라 토큰 우회를 시도하지 않고 즉시 경로 B로 전환.
2. **경로 B (`Aside` 브라우저) 정상 완료:**
   - `wjdgur2255@gmail.com` 계정이 이미 로그인되어 있는 Aside 브라우저로 `https://notebook.google.com/` 정상 접속(별도 로그인/CAPTCHA 차단 없음).
   - 새 노트북 생성 → `EMPED_PROMO_NOTEBOOKLM_SOURCE.md` 및 `site/assets/*.jpg` 5종 업로드(총 6개 소스) → 노트북 제목 설정 → 스튜디오 패널 `동영상 개요`에서 `설명 동영상(16:9)` / `한국어` / 홍보 포커스 프롬프트 입력 후 생성 완료 및 MP4 다운로드 검증 완료.

---

## 3. 바로 활용하는 방법 & 홍보 주의사항

### 3.1 유튜브 / 팀 리뷰 / 스튜디오 공유
- **팀 내부 리뷰 & 스튜디오 쇼케이스:**
  - `C:\Users\wjdgu\AppData\Local\Temp\emped_w4_video\emped_promo_overview.mp4` 또는 `C:\Users\wjdgu\Downloads\EMPED_3D_난투_액션_쇼케이스.mp4`를 그대로 재생하거나 유튜브 **일부 공개 / 공개(개발일지 브리핑)** 영상으로 업로드할 수 있습니다.
  - 웹에서 바로 확인·공유하려면 위 **NotebookLM 노트북 링크**를 열어 우측 `스튜디오` 패널의 `EMPED 3D 난투 액션 쇼케이스` → `공유` 버튼을 사용하세요.
- **9:16 릴스/쇼츠용 `짧은 버전` 추가 뽑기:**
  - 같은 노트북(`b09583e1-926d-4358-8f7f-7bb97ef06326`)에 소스 6개가 이미 준비되어 있으므로, 스튜디오 패널에서 `동영상 개요`를 다시 클릭해 형식을 **`짧은 버전 (9:16)`**으로 고르면 세로형 릴스/쇼츠 초안도 추가 생성할 수 있습니다.

### 3.2 외부 공개 전 IP 안전 체크 (필수 참고)
- [`COMMUNITY_PR_PLAYBOOK.md`](./COMMUNITY_PR_PLAYBOOK.md)의 Green Zone 원칙에 따라, **불특정 다수 공개 채널(겟콤카·로사카페·인스타 릴스)**에 영상을 올리기 전에는 7분 19초 전체 구간에 **원작 오마주 캐릭터명이나 프로토타입 모델(`#19 카이도우` 등) 이미지가 인용 컷으로 등장하지 않는지** 1회 재생 검수 후 해당 구간만 컷 편집하거나 블러 처리해 업로드하는 것을 권장합니다.

---

## 4. 추후 `notebooklm-mcp` CLI/MCP 자동화 재개용 원클릭 안내

향후 Sprint 41+ 패치 영상이나 `짧은 버전(9:16)` 등을 터미널/MCP(`notebooklm-mcp`)로 즉시 자동 생성하고 싶다면, 아래 순서대로 **1회만 `nlm login` 인증을 갱신**하면 바로 동작합니다.

### Step 1. PowerShell에서 1회 로그인 갱신
```powershell
nlm login
```
*(브라우저 창이 열리면 `wjdgur2255@gmail.com` 계정으로 1회 로그인 완료)*

### Step 2. 인증 복구 확인 및 MCP 연결 점검
```powershell
nlm login --check
```
에이전트에게 다음 작업을 요청하면 `refresh_auth` 후 기존 노트북(`b09583e1-926d-4358-8f7f-7bb97ef06326`) 또는 새 노트북으로 즉시 `studio_create(artifact_type="video")`를 실행할 수 있습니다.

### Step 3. 향후 패치 브리핑용 MCP 호출 레퍼런스
1. `refresh_auth()`
2. `notebook_create(title="EMPED — Sprint 41 패치 쇼케이스")` (또는 기존 `b09583e1-926d-4358-8f7f-7bb97ef06326` 재사용)
3. `source_add(notebook_id=..., source_type="file", file_path="c:\\dev\\emped\\docs\\marketing\\EMPED_PROMO_NOTEBOOKLM_SOURCE.md", wait=True)`
4. `studio_create(notebook_id=..., artifact_type="video", language="ko", video_format="explainer", focus_prompt="한국어 게임 홍보 트레일러 및 패치 하이라이트 브리핑 톤으로 역동적이고 몰입감 있게 소개해줘.", confirm=True)`
5. `studio_status(notebook_id=...)` 완료 확인 후 `download_artifact(notebook_id=..., artifact_type="video", output_path="emped_promo_overview.mp4", wait=True)`
