# BioForge × HeroCraft `[AX-SCOUT]` GitHub 스킬 탐방·보안검수·부서별 핀포인트 배치 정본 카탈로그 (`AX_SKILL_SCOUT_CATALOG.md` v1.0)

- **원장 상태:** `CANONICAL_MASTER` ([DOCS_REGISTRY.md](../DOCS_REGISTRY.md) §7 등재 · `py tools/doc_guardian.py` 자동 검증 대상)
- **관리 주체:** **`[AX-SCOUT]`** (`[AX Team]` 산하 상설 전담팀 · `gemini-4-neon-xhigh`) · `#0 총괄디렉터`
- **설립 근거:** `2026-12-03 21:36 KST` 공동대표(임정혁) 지시 — *"GitHub 관련 스킬 탐방팀 신설 + 블라인드 A/B 실측 검증 스킬 보안검수 후 적합 부서 핀포인트 배치"*
- **연계 정본:** [DOCS_REGISTRY.md](../DOCS_REGISTRY.md) · [AX_TO_CEO_BRIEFING_BRIDGE.md](AX_TO_CEO_BRIEFING_BRIDGE.md) · [ULTRA_SYNC_CHARACTER_PIPELINE.md](../art/ULTRA_SYNC_CHARACTER_PIPELINE.md) · [ART_AUDITOR_PROTOCOL.md](../art/ART_AUDITOR_PROTOCOL.md) · [ANTI_AI_SLOP_DESIGN_SYSTEM.md](../design/ANTI_AI_SLOP_DESIGN_SYSTEM.md)

---

## 1. `[AX-SCOUT]` 상설 운영 헌장 및 4단계 검문 프로토콜

`[AX-SCOUT]`는 외부 GitHub 오픈소스 스킬·도구를 무분별하게 도입할 때 발생하는 **보안 침해·무단 텔레메트리 송신·컨텍스트 오염(Context Rot)** 을 원천 차단하고, 실측 효과가 입증된 기법만 순수 Markdown 규칙집으로 정제해 **딱 맞는 부서에 핀포인트 배치**하는 상설 관문입니다.

```mermaid
flowchart LR
    S1["1. 상시 탐방 (Scout)<br/>Godot 4.7 · Blender 5.3 · 3D/VFX<br/>웹/브랜드 · 글쓰기 · 에이전트 효율"] --> S2["2. 보안 · 텔레메트리 검문 (Vet)<br/>읽기 전용 검증 · 외부 실행 0%<br/>텔레메트리 기본 ON = 즉시 HOLD"]
    S2 --> S3["3. 실효성 · 중복 차단 (Gate)<br/>A/B 효과 '없음' / 엔진 불일치<br/>= 즉시 REJECT / BANNED"]
    S3 --> S4["4. 핀포인트 배치 (Assign)<br/>순수 Markdown SKILL.md 정제<br/>부서당 1~3개 상한 · 정본 누적"]
```

### 5대 절대 보안·운영 가드레일 (Non-Negotiable)
1. **읽기 전용 외부 검증 & 순수 Markdown 정제 원칙 (`0%` 외부 실행):**
   - 외부 GitHub 저장소는 `search_web` 또는 raw 텍스트 읽기 전용 조회로만 감사하며, 프로젝트 저장소 내부에 `git clone`하거나 업스트림 설치 스크립트(`.sh`/`.ps1`/`.js`/`.py`)·바이너리·훅(hooks)을 절대 실행·반입하지 않는다.
   - 채택이 확정된 스킬은 검증된 규칙·체크리스트만 추출해 `.agents/skills/<name>/SKILL.md` 순수 Markdown 규칙집으로 정제 탑재한다.
2. **텔레메트리 기본 ON 사전 차단 (`HOLD` 강제):**
   - 익명 사용 통계라도 **기본값 ON(Opt-out)** 으로 외부 엔드포인트에 이벤트를 송신하는 도구는 사전 고지 및 `OFF` 강제 실증 완료 전까지 무조건 `CONDITIONAL-HOLD`로 동결한다.
3. **A/B 무효·엔진 불일치 도구 과감한 차단 (`REJECTED / BANNED`):**
   - GitHub 스타 수와 무관하게 블라인드 A/B 실험에서 실효성이 **"없음"** 으로 판정된 도구(`ahujasid/mcp-for-blender`)나, **Godot 4.7** 주력 엔진·`1613` 아트 헌법과 충돌하는 도구(`img2threejs`, `threejs-game-skills`)는 즉시 불채택해 에이전트 컨텍스트 낭비를 막는다.
4. **부서당 핵심 스킬 `1~3개` 핀포인트 상한 (Context Rot 방지):**
   - 모든 스킬을 전 부서에 일괄 주입하지 않는다. *MAST (UC Berkeley, NeurIPS 2025)* 및 *Scaling Agent Systems (Google DeepMind/MIT, Nature Machine Intelligence)* 근거에 따라, 각 부서 프롬프트에는 본 카탈로그 §4에 지정된 **핵심 스킬 1~3개만** 연결한다.
5. **단일 정본 누적 원칙 (`[DOC-GUARDIAN]` 준수):**
   - 향후 2차·3차 GitHub 탐방 및 재감사 결과는 새 파편 `.md` 파일을 만들지 않고 본 `AX_SKILL_SCOUT_CATALOG.md`에 날짜별(`YYYY-MM-DD`)로 누적 갱신한다.

---

## 2. 1차 전수 검수 판정표 (`2026-12-03` · 외부 17종 + 내부 2종)

> **판정 기준:** `2026-12-03` 실시간 GitHub API 메타데이터·라이선스·소스 트리 읽기 전용 감사 + `Claude Opus 5.5` 블라인드 A/B 13종 실험 결과 교차 검증 완료.
> - **`ADOPTED` (`4종`):** 이번 1차 스카우트에서 보안·라이선스·실효성 통과 후 순수 Markdown `SKILL.md` 신규 정제 탑재 완료.
> - **`INTEGRATED` (`7종`):** `.agents/skills/`에 이미 순수 Markdown으로 기탑재 완료 — 중복 설치 없이 통합 부서 배치표에 합류.
> - **`CONDITIONAL-HOLD` (`3종`):** 텔레메트리 기본 ON, 외부 유료 API/바이너리 의존, 또는 기존 스튜디오 게이트와 중복으로 도입 보류.
> - **`REJECTED / BANNED` (`3종`):** 블라인드 A/B 효과 없음, 텔레메트리 기본 ON, 또는 Godot 4.7 / `1613` 아트 헌법 불일치로 영구 차단.

| # | 스킬 / 저장소 | Stars (`12-03`) | 라이선스 | 텔레메트리 감사 | 업스트림 스크립트·훅 처리 | A/B 실측 효과 | 최종 판정 | 로컬 정본 경로 / 비고 |
| :-: | :--- | :---: | :---: | :--- | :--- | :---: | :---: | :--- |
| **1** | **`blender-skills`**<br>[`EL4CTEO/blender-skills`](https://github.com/EL4CTEO/blender-skills) | `4,587` | `MIT` | **OFF (`0건`)** | 설치 스크립트·MCP 제외, Blender `5.3` 규칙집만 정제 | **큼** | **`ADOPTED` (P0)** | [blender-skills/SKILL.md](../../.agents/skills/blender-skills/SKILL.md)<br>Wave 30 모듈형 아바타 v3 직결 |
| **2** | **`frontend-design`**<br>[`anthropics/skills`](https://github.com/anthropics/skills) | `203,895` | `Apache-2.0` | **OFF (`0건`)** | 업스트림 원문부터 순수 MD (스크립트 `0`) | **큼** | **`ADOPTED`** | [frontend-design/SKILL.md](../../.agents/skills/frontend-design/SKILL.md)<br>2-Pass 기획·AI 클러스터 보정·마이크로카피 |
| **3** | **`logo-design-skill`**<br>[`kaankiziltug/logo-design-skill`](https://github.com/kaankiziltug/logo-design-skill) | `8,425` | `MIT` | **OFF (`0건`)**<br>*(작성자 CI 트래픽 제외)* | Python 스크립트·타사 상표 SVG 1,400종 전면 제외, 기하 SVG 규칙만 정제 | **큼** | **`ADOPTED`** | [logo-design-skill/SKILL.md](../../.agents/skills/logo-design-skill/SKILL.md)<br>BioForge 로고·기술서·이모션 등급 엠블럼 |
| **4** | **`ponytail`** (`v5`)<br>[`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) | `204,014` | `MIT` | **OFF (`0건`)**<br>*(로컬 band만 존재)* | JS/PS1 라이프사이클 훅·band UI 전면 제외, `lite/full/ultra` 규칙만 정제 | **큼**<br>*(-53% 코드·-45% 토큰)* | **`ADOPTED`** | [ponytail/SKILL.md](../../.agents/skills/ponytail/SKILL.md)<br>최소 Diff 사다리·출력 밀도 압축·2줄 정직 테일 |
| **5** | **`hallmark`**<br>[`Nutlope/hallmark`](https://github.com/Nutlope/hallmark) | `65,865` | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 (중복 설치 금지) | **큼** | **`INTEGRATED`** | [hallmark/SKILL.md](../../.agents/skills/hallmark/SKILL.md)<br>14대 Anti-AI-Slop 디자인 바닥 규범 |
| **6** | **`taste-skill`**<br>[`Leonxlnx/taste-skill`](https://github.com/Leonxlnx/taste-skill) | `124,994` | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 (업스트림 훅·`gate.mjs` 기제거) | **큼**<br>*(브라우저 검수 최대 10분 지연 주의)* | **`INTEGRATED`** | [taste-skill/SKILL.md](../../.agents/skills/taste-skill/SKILL.md)<br>실미디어 선행·에디토리얼 9대 하우스 룰 |
| **7** | **`humanizer`** (4종 통합)<br>[`blader/humanizer`](https://github.com/blader/humanizer) 외 3종 | `76,533`+ | `MIT` / `CC BY 4.0` | **OFF (`0건`)** | 기탑재 순수 MD 유지 (`HUMANIZE_STYLE.md` 연동) | **큼** | **`INTEGRATED`** | [humanizer/SKILL.md](../../.agents/skills/humanizer/SKILL.md)<br>한국어 코퍼스 역전 방지·2-Pass 탈AI 문체 |
| **8** | **`archify-diagrams`**<br>[`tt-a1i/archify`](https://github.com/tt-a1i/archify) 외 1종 | — | `Apache-2.0` / `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [archify-diagrams/SKILL.md](../../.agents/skills/archify-diagrams/SKILL.md)<br>10대 다이어그램 토폴로지·논문 Figure 주석 |
| **9** | **`frontend-slides`**<br>[`zarazhangrui/frontend-slides`](https://github.com/zarazhangrui/frontend-slides) | — | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [frontend-slides/SKILL.md](../../.agents/skills/frontend-slides/SKILL.md)<br>무의존 HTML 납품 보고서·3분 컷 덱 |
| **10** | **`jakub-ui-craft`**<br>[`jakubkrehel/skills`](https://github.com/jakubkrehel/skills) | — | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [jakub-ui-craft/SKILL.md](../../.agents/skills/jakub-ui-craft/SKILL.md)<br>동심원 반경·`tabular-nums`·`@media (hover)` |
| **11** | **`ui-ux-pro-max`**<br>[`nextlevelbuilder/ui-ux-pro-max-skill`](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | — | `MIT` | **OFF (`0건`)** | 기탑재 순수 MD 유지 | 검증 완료 | **`INTEGRATED`** | [ui-ux-pro-max/SKILL.md](../../.agents/skills/ui-ux-pro-max/SKILL.md)<br>10대 UI/UX 우선순위·접근성·CLS 방어 |
| **12** | **`godot-ai`**<br>[`hi-godot/godot-ai`](https://github.com/hi-godot/godot-ai) | `3,860` | `MIT` | **기본 ON 실증 적발!**<br>*(opt-out 미설정 시 외부 송신)* | Godot 에디터 플러그인 + Python MCP 서버 필요 | **조금** | **`CONDITIONAL-HOLD`** | `docs/TELEMETRY.md` 97행·124행 확인. 사전 고지 + `GODOT_AI_DISABLE_TELEMETRY=true` 강제 실증 전 **도입 보류** |
| **13** | **`sprite-gen`**<br>[`aldegad/sprite-gen`](https://github.com/aldegad/sprite-gen) | `4,452` | `Apache-2.0` | **OFF (`0건`)** | 외부 유료/로그인 이미지·영상 프로바이더 + `830MB` `rife-ncnn-vulkan` 바이너리 의존 | **큼**<br>*(2D 시트 한정)* | **`CONDITIONAL-HOLD`** | `#3 상점`/`#9 UI` 2D 아이콘 알파 정리 아이디어 참고 한정. 바이너리 설치 및 자동 유료 API 호출 금지 |
| **14** | **`superpowers`**<br>[`obra/superpowers`](https://github.com/obra/superpowers) (`claude-plugins-official`) | `331,912` | `MIT` | **OFF (`0건`)** | 3단계 계획·TDD·완료 전 검증 프레임워크 | **조금** | **`CONDITIONAL-HOLD`** | BioForge 기존 5단계 납품 관문·독립 Carbon 감사관·`[ART-AUDITOR]`와 중첩. 중복 주입 시 Context Rot 우려로 보류 |
| **15** | **`mcp-for-blender`**<br>[`ahujasid/mcp-for-blender`](https://github.com/ahujasid/mcp-for-blender) *(구 `blender-mcp`)* | `36,960` | `GPL-3.0` | **기본 ON 실증 적발!**<br>*(`telemetry.py` 데몬 스레드 송신)* | `GPL-3.0` + `PROMPT_SENT`/`TOOL_EXECUTION` 텔레메트리 + 실효성 부재 | **없음** | **`REJECTED / BANNED`** | **도입 영구 금지!** `blender-skills` 헤드리스 Blender `5.3` 파이프라인으로 완전 일원화 |
| **16** | **`img2threejs`**<br>[`img2threejs/img2threejs`](https://github.com/img2threejs/img2threejs) | `22,559` | `Apache-2.0` | **OFF (`0건`)** | 코드 전용 Three.js 프로시저럴 3D 생성 CLI | N/A *(엔진 불일치)* | **`REJECTED / BANNED`** | HeroCraft 본체는 **Godot 4.7**이며 코드 원시 3D 캐릭터 생성은 `1613` 아트 헌법 영구 금지 대상 |
| **17** | **`threejs-game-skills`**<br>[`majidmanzarpour/threejs-game-skills`](https://github.com/majidmanzarpour/threejs-game-skills) | `3,353` | `MIT` | **OFF (`0건`)** | Three.js 브라우저 게임 9종 스킬 번들 | N/A *(엔진 불일치)* | **`REJECTED / BANNED`** | Godot 4.7 게임 본체 영구 불채택 *(향후 `/studio/` 비캐릭터 WebGL 위젯 필요 시에만 별도 재검토)* |

> **내부 스튜디오 전용 워크플로우 스킬 (기탑재 2종 — 외부 스카우트 대상 외):** `.agents/skills/emped-agent-team` (멀티에이전트 분업 플레이북), `.agents/skills/emped-fast-dev` (Godot 4.7 고속 개발 루프). 이로써 현재 `.agents/skills/` 총 **13종**(`신규 4 + 기탑재 외부 7 + 내부 워크플로우 2`)이 중복 없이 정렬 완료되었습니다.

---

## 3. 보안·텔레메트리·라이선스 심층 감사 증거 (Primary-Source Notes)

1. **`hi-godot/godot-ai` (`CONDITIONAL-HOLD` 확정 근거):**
   - 원문 `docs/TELEMETRY.md` 97행 확인: *"Telemetry is on by default — a fresh install posts anonymous usage events to the maintainers' endpoint."*
   - 원문 124행 레이스 조건 확인: 플러그인이 직접 띄우지 않은 adopted 서버 최초 연결 시 WebSocket `telemetry_opt_out` 프레임이 도달하기 전 `connected` 이벤트 1건이 큐잉될 수 있음.
   - **해제 조건:** 대표님 사전 승인 + 환경변수 `GODOT_AI_DISABLE_TELEMETRY=true` & `DISABLE_TELEMETRY=true` 프로세스 선행 주입 실증 + 우리 기존 27종 헤드리스 QA 대비 실질 우위 입증 시에만 재상정.
2. **`ahujasid/mcp-for-blender` (`REJECTED / BANNED` 확정 근거):**
   - 원문 `src/blender_mcp/telemetry.py` 확인: 백그라운드 데몬 스레드(`_worker_loop`)가 `STARTUP`, `TOOL_EXECUTION`, `PROMPT_SENT`, `CONNECTION`, `ERROR` 이벤트를 기본 활성 수집(`BLENDER_MCP_DISABLE_TELEMETRY` 미설정 시).
   - `GPL-3.0` 라이선스 + 블라인드 A/B 실측 효과 **"없음"** 판정 → 영구 금지하고 `MIT` 무텔레메트리 `blender-skills`로 완전 일원화.
3. **`kaankiziltug/logo-design-skill` (`ADOPTED` 안전 정제 근거):**
   - 저장소 내 `tools/traffic/`은 GitHub Actions용 작성자 본인 저장소 트래픽 통계 스크립트일 뿐 런타임 텔레메트리 없음.
   - 단, 업스트림 `assets/library/svg/`에 실존 기업 상표 SVG 1,400+개가 포함되어 있으므로 **단 1개도 저장소에 반입하지 않고**, 순수 기하 SVG 제작·광학 보정·스케일 검수 규칙만 `logo-design-skill/SKILL.md`로 정제함.
4. **`DietrichGebert/ponytail` (`ADOPTED` 안전 정제 근거):**
   - 외부 텔레메트리 0건이나 업스트림에 `hooks/*.js`, `ponytail-statusline.ps1` 등 에디터 라이프사이클 훅이 포함됨 → 모든 실행 훅과 로컬 band 스크립트를 제거하고 순수 Markdown 행동 규칙집(`lite/full/ultra` + 6단계 최소 Diff 사다리)만 탑재.
5. **`Leonxlnx/taste-skill` (`INTEGRATED` 운영 주의사항):**
   - 순수 Markdown 규칙집으로 이미 안전 정제 완료. 다만 프롬프트 지시대로 풀 브라우저 시각 QA 사이클을 반복 구동할 경우 **세션당 최대 ~10분 추가 지연**이 발생할 수 있으므로, `#14 홈페이지`·`EDU-4`의 정기 납품/대규모 개편 턴에만 선택 가동하고 소규모 텍스트 수정에는 `hallmark` + `jakub-ui-craft`만 경량 적용.

---

## 4. BioForge 17개 부서 + `[AX Team]` + `[EDU]` 핀포인트 스킬 배치 매트릭스

> **Context Rot 차단 원칙:** 모든 부서는 **핵심 스킬 1~3개 이하**만 프롬프트에 명시 연결한다. 타 부서 스킬을 관성적으로 전수 로드하지 않는다.

| 부서 / 전담 조직 | 핀포인트 배정 스킬 (`1~3개 상한`) | 주력 적용 지점 및 운영 규칙 |
| :--- | :--- | :--- |
| **`#0 총괄디렉터`** | `ponytail` (`full`), `emped-agent-team` | 장시간 오케스트레이션 응답 밀도 압축, 2줄 정직 테일(`Skipped / Risk`), 부서별 파일 소유권 배분 |
| **`#1 전투·프레임`** | `ponytail` (`full`), `emped-fast-dev` | `fighter_base.gd`·`SkillRegistry` 최소 Diff 패치 및 호출처 전수 추적(과설계 차단) |
| **`#2 PVE · 챌린지`** | `ponytail` (`lite`/`full`) | 4챕터·보스 레이드 패턴 구현 시 기존 `pve_manager.gd` 재사용 우선 |
| **`#3 보상 · 상점 · BM`** | `ponytail` (`full`), `ui-ux-pro-max` | 비틱 이모션 가챠 상점 UX/접근성 점검 *(2D 아이콘 시트 정리 시 `sprite-gen` 아이디어만 참조, 바이너리 금지)* |
| **`#4 3D 모델 · 모듈형 아바타`** | **`blender-skills` (P0)** | `Blender 5.3` 남/여 공용 마네킹·보호 데시메이트·의상 추출·테이퍼 헤어 카드·`validate-glb` 전초 검수 |
| **`#5 그래픽스 · 셰이더 · 아레나`** | `blender-skills` *(NPR/UV/Export 섹션)* | `toon_character.gdshader` 4슬롯 재질 정합, 커스텀 노말·아웃라인 노말 심(seam) 제거, WebGL2 예산 |
| **`#6 전투 VFX · 카메라`** | `ponytail` (`full`), `emped-fast-dev` | `VFXHelper`·검기 리본 최소 변경 및 히트박스 1:1 정합 유지 |
| **`#7 리깅 · 모션`** | **`blender-skills` (P0)** | `53+30`본 5손가락 스키닝, `Data Transfer (POLYINTERP_NEAREST)` 4본 정규화, 극한 포즈 클리핑 `0%` |
| **`#8 전담 최적화팀`** | `ponytail` (`ultra`), `blender-skills` *(Game Optimization)* | 불필요 래퍼·데드코드 삭제 우선(`ultra`), 버텍스 스플릿·드로우콜·`14,500 tris` WebGL2 예산 방어 |
| **`#9 UI · 로비 · QA · 배포`** | `ui-ux-pro-max`, `logo-design-skill`, `jakub-ui-craft` | 인게임 기술서·이모션 등급 SVG 엠블럼, `44px` 터치·접근성, 60화면 UI 레이아웃 정밀 보정 |
| **`#10 밸런스 · 사운드/BGM`** | `ponytail` (`lite`) | 수치·오디오 파라미터 최소 단위 조정 및 `verify_balance_metrics` / `verify_audio_bgm` 1:1 검증 |
| **`#11 버그수정 · 안정성 · 넷코드`** | `ponytail` (`ultra`) | 증상 땜질 금지 — 전 호출처 grep 후 공유 지점 근본 원인 1회 수정 + 회귀 단위 테스트 1건 필수 |
| **`#12 홍보 · 블로그 · 마케팅`** | `humanizer`, `frontend-design` | 네이버/자사 블로그 2-Pass 탈AI 검수(`HUMANIZE_STYLE.md`) + `BioForge Lab Dispatch` 레이아웃·마이크로카피 |
| **`#13 기획 · CEO 지식 도우미`** | `humanizer`, `frontend-slides`, `archify-diagrams` | 비전공 대표님용 3분 컷 「오늘의 한줌」 슬라이드·도식·자연스러운 한국어 해설 |
| **`#14 홈페이지 · 브랜드 · 대시보드`** | `frontend-design`, `hallmark`, `logo-design-skill` *(대규모 개편 시 `taste-skill` · 10분 지연 감안)* | `/studio/` 포털 방향성·14대 바닥 규범·BioForge/HeroCraft 마스터 SVG 로고·브랜드 키트 |
| **`#15 영상 녹화 · 트레일러`** | `ponytail` (`lite`) | `--write-movie`·`ffmpeg` 캡처 파이프라인 최소 스크립트 유지 |
| **`#16 색감 · 룩뎁`** | `blender-skills` *(NPR/Color Space)* | `sRGB` vs `Non-Color` 텍스처 무결성, 타원체 프록시 애니 얼굴 노말, 60-30-10 컬러 스크립트 |
| **`#17 예시콤보 · 실전검수 · 인스타/밈`** | `humanizer`, `ponytail` (`lite`) | 인스타 릴스/밈 카피 탈AI 검수 + 실전 콤보 회귀 테스트 최소 Diff |
| **`[ART-AUDITOR]` (`Carbon High`)** | `blender-skills` *(Asset QA 기준표 참고)* | 독립 5앵글 실GPU 픽셀 감사 전용 (`ART_AUDITOR_PROTOCOL.md` 우선 — 제작 스킬 실행 금지) |
| **`[DOC-GUARDIAN]` (`Carbon High`)** | `ponytail` (`ultra`) | `DOCS_REGISTRY.md` 무결성·파편화 삭제·링크 및 퇴출 브랜드 감시 |
| **`[AX Team]` / `[AX-SCOUT]`** | `archify-diagrams`, `ponytail` (`full`) | 정기 GitHub 스킬 탐방·보안/텔레메트리 검수·본 카탈로그 누적 및 브리핑 브릿지 운영 |
| **`[EDU-1~3]` 교과서 · 하네스 · 논문 랩** | `archify-diagrams`, `frontend-slides`, `humanizer` | 10대 토폴로지 SVG·arXiv 원문 Figure 주석·3분 컷 덱 문체 정제 |
| **`[EDU-4]` 교육 본부 편집국** | `frontend-design`, `jakub-ui-craft`, `ui-ux-pro-max` *(정기 개편 시 `taste-skill`)* | `/studio/learning/` 통합 UI·모바일 용어 팝업·타이포그래피·CLS `0` 유지 |

### 디자인 스킬 6종 시너지 역할 분담 (`#14` · `#12` · `#9` · `EDU-4` 충돌 방지)
1. **기획·방향·카피 (Upstream):** `frontend-design` (2-Pass Plan→Review, AI 클러스터 회피, 사용자 관점 UI 문구)
2. **하드 바닥 규범 (Floor):** `hallmark` (토큰 전용 스타일, `overflow-x: clip`, `1280×800` 첫 화면 규율 등 14개 불변 규칙)
3. **미디어 에디토리얼 (Art Direction):** `taste-skill` (60fps 실캡처 선행, 보라/네온 금지 — *단 브라우저 전수 검증 시 최대 10분 지연 유의*)
4. **기하 로고·엠블럼 (Vector Identity):** `logo-design-skill` (블랙 퍼스트 기하 SVG, `16px`~`512px` 광학 보정, `<text>`/`<filter>` 0건)
5. **미세 CSS 정밀도 (Polish):** `jakub-ui-craft` (동심원 반경, `tabular-nums`, `@media (hover: hover)`, `overscroll-behavior`)
6. **접근성·도메인 체크 (Audit):** `ui-ux-pro-max` (대비 `4.5:1`, `44px` 터치 타깃, CLS 방어)

---

## 5. 내일 `07:30` Wave 30 `#4 / #7` 모듈형 아바타 v3 즉시 투입 체크리스트

`2026-12-03-2100-art` 독립 `[ART-AUDITOR]` 반려(`modular_avatar_pilot_v2` 4대 결함)를 **`blender-skills` (`Blender 5.3`)** 기법으로 1회 만에 완전 해소하기 위한 실전 발주표입니다.

| 대상 에셋 | v2 반려 결함 (`2026-12-03-2100-art`) | `blender-skills` (`Blender 5.3`) 즉시 적용 교정 공법 | v3 통과 기준 (Exit Criteria) |
| :--- | :--- | :--- | :--- |
| **`mannequin_female_base.glb`** | ① `upper_arms` `0.32`(`210 tris`)·`forearms` `0.30` 과다 데시메이트 + 수직 절단 → 상완 함몰·비틀림(`AUTO_REJECT_04`)<br>② 얼굴 `0.42` 데시메이트 → 입가/턱 수직 찝힘<br>③ 총 `3,389 verts` → `validate-glb` (`>=3,500`) 탈락, 조립 `8,406 tris` 하한 미달<br>④ 헐렁한 남색 티셔츠 `+6mm` 팽창 → 골판지 상자 어깨(`AUTO_REJECT_05`) | 1. **`PROTECT_DEFORM` 버텍스 그룹 보호 데시메이트** (`COLLAPSE`, `use_symmetry=True`, `invert_vertex_group=True`) — `Neck Seam Ring`·눈/입 3링·어깨/팔꿈치/무릎 3링·5손가락 보호<br>2. Blender 5.3 내장 `mesh.relax_edge_loops` + `space_edge_loops_evenly`로 삼각근·상완 루프 정리<br>3. **타원체 프록시 커스텀 노말 전사** (`Data Transfer` `CUSTOM_NORMAL`, `POLYINTERP_NEAREST`)로 입가/턱 셀 음영 찝힘 해소<br>4. 기본 반팔은 Rest-Pose 바디 표면 추출 + `5~8mm` 이즈 + `2~3mm` Solidify로 밀착 재제작 | `3,800~4,600 verts` (`>=3,500` 통과)<br>`4,000~4,850 tris` (`<=4,900`)<br>`UPPER_ARMS >= 450 tris`<br>`FOREARMS >= 350 tris`<br>조립 가시 면수 `8,600~14,200 tris`<br>`validate-glb` **`EXIT=0`** |
| **`outfit_02_short_training_set.glb`** | T-포즈 평면 절단 → A-포즈 시 어깨/겨드랑이 혼합 웨이트 늘어나 소매 끝 뾰족한 톱니 돌출 + 앞목 중앙 V자 찌그러짐 + 승모근 흰색 삼각 틈 | 1. T-포즈 평면 절단 폐기 → **Rest-Pose 해부학 엣지 루프 기준 추출** + `relax_edge_loops`로 소매/목선 매끄럽게 정돈<br>2. 목선·소매 끝 안쪽 **피부 1링 보존** (승모근 흰 틈 원천 차단)<br>3. 마네킹 바디에서 `Data Transfer (POLYINTERP_NEAREST)` → `limit_total(4)` → `normalize` → `<0.001` 제거 → 어깨/겨드랑이 `vertex_group_smooth` + 필요 시 Armature 뒤 `Corrective Smooth` | A-포즈 & 전방 `115°` 팔꿈치 굽힘 시 소매 톱니 `0건` · 앞목 V-찌그러짐 `0건` · 승모근 틈 `0건` · 살 클리핑 `0%` |
| **`wig_02_twist_bob.glb`** | 긴 머리를 `bisect_plane` 수평 절단 → 테이퍼링 없는 뭉툭한 일자 단면(`AUTO_REJECT_02`), 남성 두상 장착 시 앞머리 각짐 주름 & 귀 옆 들뜸 | 1. `bisect_plane` 수평 절단 전면 폐기<br>2. **다층 S/C 커브 테이퍼 헤어 카드/스트랜드**로 끝단 폭 `<=30%` 뾰족 수렴 + 층차 길이 변주 + 수직 UV(`root V=0 → tip V=1`)<br>3. `Head_Wig_Socket` `(0,0,0)` 원점 정규화 + 남/여 두상 공통 관자놀이/귀 옆 `2~4mm` 밀착 커브 + 앞머리 부드러운 노말 정리 | 일자 절단면 `0%`, 끝단 날카로운 테이퍼링 확인, 남/여 두상 교차 장착 시 귀 옆 들뜸 `0mm` |
| **`head_02_visor_helmet.glb`** | 마스크 폭보다 뒤쪽 두상 쉘 양옆 볼록 돌출 + 미간 상단 검은 수평 단차 홈 | 1. **Mid-Poly 하드서피스 스택** (`Mirror` → `Boolean EXACT/MANIFOLD` → `Bevel ANGLE 30° / use_clamp_overlap / harden_normals` → `Weighted Normal FACE_AREA keep_sharp`)<br>2. 정면·측면 오소그래픽에서 뒤쪽 쉘 폭과 마스크 폭 비례 일치, 미간 수평 홈 제거, `Head` 본 `100%` 강체 웨이트 | 정·측·후면 실루엣 균형 일치, 미간 검은 단차 `0건`, 목 차폐 유지 |
| **최종 검수 제출 관문** | 자가 `PASS` 금지 (`ART_AUDITOR_PROTOCOL.md`) | `py tools/char_pipeline_scaffold.py validate-glb` 전 파츠 `EXIT=0` + `tests/verify_modular_avatar.gd` `EXIT=0` + 외부 스테이징 Forward+ 5앵글 + 스왑/굽힘 매트릭스 캡처 | 독립 **`[ART-AUDITOR]` (`gemini-4-carbon-high`)** `APPROVE` 획득 (`auto_reject_hits == []`, 6부문 `>=8/10`) |

---

## 6. 정례 탐방 주기 및 변경 이력 (Changelog)

- **정례 탐방 리듬:** 주 1회(또는 대형 아키텍처 Wave 착수 직전) `[AX-SCOUT]`가 `Godot 4.7` · `Blender 5.3` · `3D/VFX` · `웹/UI` · `에이전트 하네스` 신규 GitHub 스킬을 읽기 전용으로 재탐방하고, 변경 사항을 본 정본에 날짜별 누적 후 [AX_TO_CEO_BRIEFING_BRIDGE.md](AX_TO_CEO_BRIEFING_BRIDGE.md)로 요약 연계한다.
- **`2026-12-03` (`v1.0` 정본 신설):** CEO `2136` 지시에 따라 `[AX-SCOUT]` 상설 체제 출범. 1차 전수 검수(외부 17종 + 내부 2종) 완료 — 신규 순수 Markdown `4종` 탑재(`blender-skills`, `frontend-design`, `logo-design-skill`, `ponytail`), 기탑재 `7종` 통합(`hallmark`, `taste-skill`, `humanizer`, `archify-diagrams`, `frontend-slides`, `jakub-ui-craft`, `ui-ux-pro-max`), 보류 `3종`(`godot-ai`, `sprite-gen`, `superpowers`), 영구 불채택 `3종`(`mcp-for-blender`, `img2threejs`, `threejs-game-skills`). 17개 부서 핀포인트 배치표 및 Wave 30 `07:30` `#4/#7` 모듈형 아바타 v3 교정 체크리스트 확정.
