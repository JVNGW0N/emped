# BioForge × HeroCraft — Anti-AI-Slop Design System Constitution

> **문서 등급:** P1 스튜디오 공식 디자인 헌법 (Master Design System)  
> **제정일:** 2026-12-03  
> **승인:** 임정혁 대표님 (`1606` 브랜드 통일 지시 · `1610` 디자인 대개혁 지시)  
> **관리 주체:** `[AX Team]` × `#14 홈페이지·브랜드` × `EDU-4 총괄편집장`

---

## 1. 브랜드 정체성 및 대외 경계 (`1606` 확정)

| 구분 | 공식 명칭 | 의미 및 적용 범위 |
|---|---|---|
| **스튜디오 / 연구·제작소** | **`BioForge`** | 생명과학 연구(`Bio`) × AI·게임 제작소(`Forge`). 홈페이지 헤더/푸터, 개발 블로그, 교육 자료실, 납품 보고서, SNS 공식 작성자명. |
| **게임 공식 타이틀** | **`HeroCraft`** | *"당신이 원하는 영웅으로"* — 체형·외형·기술을 자유 조립하는 3D 액션 아레나 공식 타이틀. 인게임 UI, 웹 로더, 트레일러, 홍보 문구 전면 적용. |
| **대외 퇴출 명칭** | `EMPED`, `EMPED Studio`, `임페드` | 모든 사용자 노출 웹·블로그·교육자료·납품 보고서·로더·SNS 텍스트에서 **0건** 유지. |
| **내부 보존 경계 (절대 파손 금지)** | 로컬 경로(`C:\dev\emped`), GitHub URL(`emped-team/emped` 등), AWS 릴레이(`emped-relay`), WebGL2 DOM/JS 훅(`#emped-loader`, `window.__empedSetStage`, `window.__empedFinishBoot`), 기존 `localStorage` 키 | 실행 안정성·사용자 기존 세이브/읽음 기록·배포 URL 무결성을 위해 내부 식별자와 배포 URL은 변경하지 않음. |

---

## 2. 글로벌 디자인 스킬 10선 안전성·라이선스 검증표 (`1610` 감사)

> **보안 감사 원칙:** 외부 저장소의 셸 스크립트(`install.sh`, `.sh`), Python/Node 실행 파일, `npx`, `postinstall` 훅을 **단 1줄도 실행하지 않음**. 오직 GitHub REST API 및 `raw.githubusercontent.com` 읽기 전용 조회를 통해 실존 여부·라이선스·파일 트리·악성 패턴(`curl|sh`, 난독화 `eval/base64`, `postinstall`)을 전수 확인함 (`2026-12-03` 실측).

| # | 스킬명 | 실존 GitHub URL (검증 완료) | Stars | 라이선스 | 최근 푸시 | 실행 파일·보안 감사 결과 | 결정 | 도입 경로 / 보류 사유 |
|---|---|---|---:|---|---|---|---|---|
| 1 | **Hallmark** | `https://github.com/Nutlope/hallmark` | 65,591 | MIT | 2026-11-11 | `package.json` `postinstall` 없음, 악성 패턴 0건. 평가용 Node/Py 스크립트 포함 → **실행 배제**, 순수 `SKILL.md` 16개 Floor 규칙만 추출. | **✅ 도입 (최우선)** | `.agents/skills/hallmark/SKILL.md` |
| 2 | **UI/UX Pro Max** | `https://github.com/nextlevelbuilder/ui-ux-pro-max-skill` | 157,811 | MIT | 2026-12-03 | Python 검색기(`search.py`) 포함, 악성 패턴 0건. 외부 Python 미실행 원칙에 따라 10대 우선순위 매트릭스·Design Dials 규칙만 순수 마크다운으로 정제. | **✅ 도입 (최우선)** | `.agents/skills/ui-ux-pro-max/SKILL.md` |
| 3 | **Taste Skill** | `https://github.com/Leonxlnx/taste-skill` | 124,882 | MIT | 2026-11-26 | `install.sh` 및 `SKILL.md` 내 Claude `Stop` 커맨드 훅(`exec node gate.mjs`) 존재 확인 → **훅·스크립트 100% 제거**, 9대 House Rules·아트 디렉션 원칙만 안전 추출. | **✅ 도입 (최우선)** | `.agents/skills/taste-skill/SKILL.md` |
| 4 | **Jakub's Skills** | `https://github.com/jakubkrehel/skills` | 13,355 | MIT | 2026-11-19 | **실행 파일 0개 (100% 순수 마크다운!)**, 보안 위험 0건. `better-interface`·`better-ui`·`better-typography`·`better-motion` 정밀 수치 통합. | **✅ 도입 (우선)** | `.agents/skills/jakub-ui-craft/SKILL.md` |
| 5 | **Frontend Slides** | `https://github.com/zarazhangrui/frontend-slides` | 33,593 | MIT | 2026-06-23 | 배포/PDF 셸 스크립트 포함, 악성 패턴 0건 → **스크립트 미실행**, 무의존 HTML 슬라이드·밀도 모드·비주얼 퍼스트 규격만 추출. | **✅ 도입 (직결)** | `.agents/skills/frontend-slides/SKILL.md` |
| 6 | **Archify** | `https://github.com/tt-a1i/archify` | 102,694 | Apache-2.0 | 2026-12-01 | Node CLI(`bin/archify.mjs`) 포함, 악성 패턴 0건 → **CLI 미실행**, 10종 다이어그램 라우터·라벨 비겹침·구조 검증 원칙만 추출 (8번 에디토리얼 원칙 결합). | **✅ 도입 (직결)** | `.agents/skills/archify-diagrams/SKILL.md` |
| 7 | **Google Stitch Skills** | `https://github.com/google-labs-code/stitch-skills` | 15,861 | Apache-2.0 | 2026-12-03 | Google Labs 공식, 악성 패턴 0건. 단, 외부 **Stitch MCP 서버** 및 React/Vite/Shadcn 생태계 의존성이 높아 무빌드 정적 HTML 기반 BioForge `/studio/`에는 과잉 스펙. | **⏸ 보류 (참고)** | 향후 외부 React 어드민·Stitch MCP 도입 시 재검토 |
| 8 | **Chart/SVG Viz (`diagram-design`)** | `https://github.com/cathrynlavery/diagram-design` | 78,116 | MIT | 2026-12-01 | Python 빌드 스크립트 다수 포함, 악성 패턴 0건. 핵심 철학("삭제가 최고의 디자인", 밀도 4/10, 포컬 컬러 1~2노드 제한, 그림자·Mermaid 슬롭 금지)을 `archify-diagrams`에 통합 반영. | **🔀 원칙 통합** | `.agents/skills/archify-diagrams/SKILL.md`에 흡수 |
| 9 | **Scroll World** | `https://github.com/oso95/scroll-world` | 11,393 | MIT | 2026-07-29 | 악성 패턴 0건. 스크롤 연동 비디오 시퀀스/3D WebGL 랜딩 특화 → BioForge 메인 페이지에 과도한 스크롤 잭킹·모바일 부하 유발 우려로 메인 도입 보류. | **⏸ 보류 (참고)** | 정식 런칭 티저 전용 캠페인 시 선택 검토 |
| 10 | **AI Website Cloner** | `https://github.com/JCodesMore/ai-website-cloner-template` | 40,430 | MIT | 2026-12-02 | `package.json` `postinstall` 없음, 악성 패턴 0건. 타 사이트 복제(Next.js + Tailwind) 템플릿으로, 오리지널 브랜드 독창성 원칙(`Taste Skill` §6)과 충돌하므로 도입하지 않음. | **⛔ 미도입** | 오리지널 BioForge 브랜드 정체성 수호 |

---

## 3. BioForge × HeroCraft "脫 AI-Slop" 디자인 헌법

### 3.1 절대 금지 목록 (Zero AI-Slop Floor)
1. **다크 네이비 + 보라/시안 네온 그라데이션 금지** (`linear-gradient(90deg, cyan, violet)`류 전면 퇴출).
2. **둥근 알약(Pill) 배지 도배 금지** — 과도한 `border-radius: 999px` 배지 대신 절제된 `2px–4px` 에디토리얼 인덱스 태그 사용.
3. **똑같은 3열 아이콘 벤토 카드 반복 금지** — 비대칭 히어로, 헤어라인 스펙 원장(Ledger), 월간 달력, 스텝 로드맵, 건축 CAD 평면도, 와이드 16:9 영상 프레임으로 시각 리듬 변주.
4. **UI 크롬 내 이모지 남발 금지** — 내비게이션·버튼·섹션 헤더·컨트롤 바에서 장식 이모지를 제거하고 타이포그래피·헤어라인·`currentColor` SVG 기호로 대체.
5. **과장된 브루탈리스트 검정 블록 그림자(`6px 6px 0`) 남발 금지** — `1px` 정교한 헤어라인 규칙과 절제된 종이 레이어 그림자로 전환.
6. **`transition: all` 및 레이아웃 속성(`width`/`height`/`top`/`left`) 애니메이션 금지**, 모바일 `:hover` 고착 금지(`@media (hover: hover)` 필수).

### 3.2 BioForge 시그니처 컬러 토큰 (`:root` 단일 진실 원천)

| 역할 | 토큰 | HEX | 사용 원칙 |
|---|---|---|---|
| **스튜디오 페이퍼 (기본 지면)** | `--paper` | `#F5F3EE` | 실험노트·매거진 따뜻한 종이 지면 (눈부신 순백 `#FFF` 남발 지양) |
| **서피스 카드** | `--paper-card` | `#FAF8F4` | 정보 블록·카드 표면 |
| **보조 지면** | `--paper-deep` | `#EBE7DE` | 코드 블록·비활성 셀·보조 배경 |
| **수묵 잉크 (주 텍스트)** | `--ink` | `#14151A` | 고대비 제목·본문 (`>= 14:1` 대비) |
| **보조 잉크** | `--ink-muted` / `--ink-soft` | `#4C505B` / `#6E7380` | 설명문 및 메타 캡션 (`>= 4.5:1` 준수) |
| **제도 헤어라인** | `--hairline` / `--hairline-strong` | `#DDD8CE` / `#C5BFB2` | 모든 그리드·구분선·카드 테두리 (`1px` 정교함) |
| **단일 시그니처 포인트 (주홍)** | `--vermilion` | `#E5392D` | **단 하나의 브랜드 시그니처 컬러.** 주 CTA, 현재 진행선, 핵심 포컬 노드 `1~2`곳에만 절제 사용 |
| **건축 옵시디언 플레이트** | `--obsidian` | `#121318` | 라이브 오피스 평면도·슬라이드 교차 플레이트 등 대비 구간 전용 |
| **시맨틱 상태색 (제한 사용)** | `--cobalt` `#1D4ED8` / `--emerald` `#16A34A` | — | 각각 논문·정보 링크 / QA `PASS` 상태에만 한정 (장식 사용 금지) |

### 3.3 타이포그래피 & 공간 규율
- **서체 3종 고정:** 한글·본문 `Pretendard Variable`, 영문 디스플레이 `Space Grotesk`, 수치·코드·메타 `JetBrains Mono` (`font-variant-numeric: tabular-nums`).
- **행간(단위 없는 숫자):** Display `1.12–1.16` · Heading `1.22–1.28` · Body `1.58–1.65`.
- **줄바꿈 정밀화:** 제목 `text-wrap: balance`, 본문 `text-wrap: pretty; word-break: keep-all; overflow-wrap: break-word`.
- **컨테이너 및 여백:** `max-width: 1280px–1320px` 중앙 정렬, 섹션 간 넉넉한 수직 여백(`64px–80px`), `1280px` 데스크톱 내비게이션 **1줄 유지(줄바꿈 0건)**, 모바일 `390px` 가로 스크롤 **0px** 및 터치 타겟 `>= 44px`.
- **접근성·모션:** 모든 인터랙티브 요소 즉시 `:focus-visible`(`2px solid var(--vermilion)`), 오버레이 `overscroll-behavior: contain`, `@media (prefers-reduced-motion: reduce)` 완비.

### 3.4 적용 대상 Surface 매트릭스
1. **스튜디오 공식 홈 (`/studio/`):** `site/index.html`, `site/styles.css`, `site/app.js` — `BioForge` 브랜드, `./blog/` 개발 블로그 직결, 실제 60fps `HeroCraft` 캡처 & 라이브 오피스 중심.
2. **교육 자료실 (`/studio/learning/`):** `site/learning/{index,deck}.html`, `learning.css`, `learning.js`, `decks.json`, `site/data/{learning,glossary}.json` — `<meta name="robots" content="noindex" />` 유지, 18개 덱 100% 동기화, 69개 용어사전 `HeroCraft` 실전 연동.
3. **일 3회 정기 납품 보고서 (`tools/build_delivery_report.py`):** `Frontend Slides` 수준의 Paper/Obsidian 교차 에디토리얼 슬라이드, 5관문·감사관 판정, `BioForge // DELIVERY` 브랜딩.
4. **웹 게임 로더 (`web/custom_shell.html`):** 다크 네이비·무지개 그라데이션 제거 → `BioForge × HeroCraft` 정밀 계기판 에디토리얼 로더 (`#emped-loader` 및 `window.__emped*` 내부 훅 100% 보존).
