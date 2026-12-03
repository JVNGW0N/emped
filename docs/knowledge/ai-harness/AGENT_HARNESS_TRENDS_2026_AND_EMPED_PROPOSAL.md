# 2026 에이전트 하네싱(Agent Harnessing) 최신 트렌드 리서치 & EMPED 도입 제안 메모

- **작성 부서:** `[EDU-2] AI 실무·에이전트 하네스팀`
- **작성일:** `2026-12-03`
- **연계 교과서 덱:** `site/learning/ai-harness/decks.json` (`H-1` → `H-5`, 총 5편 · 30슬라이드 · 15분 코스)
- **목적:** 비전공 공동대표 2인이 최신 AI 개발 패러다임(**Harness Engineering · MCP · Multi-Agent Ops**)을 직관적으로 이해하고, 우리 EMPED 스튜디오의 기존 5단계 납품 관문·17부서 멀티세션 하네스를 한 단계 더 끌어올릴 구체적 개선안을 제안합니다.

---

## 1. 2026년 AI 엔지니어링 패러다임 전환 요약

2025년 하반기~2026년 글로벌 최상위 AI 조직(Anthropic, OpenAI, Google 등)이 공통으로 도달한 결론은 한 문장으로 요약됩니다.

> **"에이전트의 실전 성능 = LLM 모델(엔진) × 하네스(제어장치·검증 루프·컨텍스트 인프라)"**

과거에는 더 똑똑한 모델을 기다리거나 프롬프트 문장 한 줄을 다듬는 데 집중했다면, 2026년 프로덕션 AI 팀의 핵심 경쟁력은 **모델 바깥의 공학적 틀(Harness)**을 얼마나 결정적이고 재현 가능하게 설계했느냐로 완전히 이동했습니다.

### 1.1 핵심 트렌드 5대 축

1. **컨텍스트 엔지니어링 & 컨텍스트 롯(Context Rot) 방어**
   - 대화가 길어질수록 컨텍스트 윈도우 중간 지시가 흐려지고 낡은 가정이 누적되는 **컨텍스트 롯**이 실전 실패의 주원인으로 확인되었습니다.
   - 해법: ① **작업 상태 외재화(Externalization)** — 대화창 대신 저장소 파일(`docs/`, `JSON` 상태표)에 확정 상태를 기록, ② **자동/수동 압축(`/compact`)**, ③ **점진적 공개(Progressive Disclosure)** — `SKILL.md`의 메타데이터(이름·설명)만 상시 로드하고 본문은 해당 작업 시 동적 로드.
2. **프롬프트 캐싱(Prompt Caching)과 KV-Cache 적중률 최적화**
   - 대규모 에이전트 루프의 지연시간과 비용을 결정하는 핵심 지표가 **KV-Cache Hit Rate**입니다.
   - 불변 영역(시스템 규칙·프로젝트 구조 인덱스)을 컨텍스트 앞쪽에 고정하고, 변하는 지시·도구 출력만 뒤에 추가하는 구조가 표준이 되었습니다.
3. **비결정적 지시(Rules/Skills) + 결정적 제어(Hooks)의 하이브리드 계층**
   - `AGENTS.md` / `CLAUDE.md` / `.agents/rules/`와 `SKILL.md`는 모델이 읽고 따르는 유연한 계층(비결정적)입니다.
   - 반면 **Hooks(`PreToolUse`, `PostToolUse`, `Stop` 등)**는 모델의 기억력에 의존하지 않고 파일 저장·도구 호출·종료 시점에 100% 기계적으로 포맷터·린터·보안 스캐너·테스트를 강제하는 **결정적 가드레일**입니다.
4. **생성기-평가기 분리(Generator-Evaluator Pattern)**
   - Anthropic의 장기 실행 에이전트 연구에서 강조되었듯, 코드를 작성한 모델이 스스로 통과(PASS)를 선언하면 확증 편향(Blind Spot)이 발생합니다.
   - 수정 권한이 없는 깨끗한 독립 컨텍스트의 **평가기(Evaluator / 감사관)**가 실제 산출물·테스트 로그·시각 프레임을 검증해 반려/승인하는 구조가 프로덕션 표준으로 굳어졌습니다.
5. **MCP(Model Context Protocol) 표준화 & 멀티에이전트 배타적 소유권**
   - AI 앱(Host) ↔ 1:1 통역·권한 관리(Client) ↔ 외부 도구 어댑터(Server)의 3계층 표준(`JSON-RPC 2.0`, `Tools / Resources / Prompts`)이 $M \times N$ 연동 지옥을 $M + N$으로 해소했습니다.
   - 다중 에이전트 병렬 실행에서는 **배타적 파일 소유권(Disjoint File Ownership)**과 **역할 기반 모델 라우팅(깊은 추론 모델 vs 고속 병렬 모델)**이 충돌 0건·선형 가속의 전제 조건입니다.

---

## 2. EMPED 스튜디오 현행 하네스 진단 (이미 최상위권인 강점)

우리 EMPED 스튜디오는 2026년 기준 글로벌 최첨단 하네스 패턴의 핵심을 이미 실전 가동 중입니다.

| 하네스 영역 | 글로벌 최신 표준 | EMPED 스튜디오 현재 구현 | 성숙도 |
| :--- | :--- | :--- | :---: |
| **사내 규정 계층** | `AGENTS.md` / 계층형 Rules | `.agents/rules/` 4종 (총괄·전투검수·디자인·릴레이) | ★★★★★ |
| **모듈형 절차 팩** | `SKILL.md` 점진적 공개 | `.agents/skills/emped-agent-team`, `emped-fast-dev` | ★★★★☆ |
| **생성기-평가기 분리** | 독립 Evaluator 에이전트 | 별도 `Carbon High` 감사관(`audit/*.json`, 수정 금지) | ★★★★★ |
| **자동 검증 루프** | 기계식 QA + 시각 검증 | 5단계 납품 관문 (18종+ 병렬 QA + GPU 연속 프레임 육안) | ★★★★★ |
| **멀티에이전트 운영** | 파일 소유권 분리 + 모델 라우팅 | 17부서+교육4파트 배타적 경로 + `Carbon × Neon` 투톱 | ★★★★★ |
| **무인 자동화 & 보험** | Cron 스케줄 + Safe Checkpoint | 30분 인박스 + 하루 3회 납품 + `main` 금고 + 무유휴 당겨 넣기 | ★★★★★ |
| **외부 도구 표준** | MCP 3대 프리미티브 + 권한 경계 | Chrome DevTools · NotebookLM · Aside(서울 8.90ms 지원) | ★★★★☆ |

---

## 3. EMPED 스튜디오 차기 하네스 고도화 제안 (Top 4)

이미 최상위 수준인 EMPED 하네스를 **"사람 개입 0% · 회귀 0% · 캐시 속도 최대화"** 단계로 끌어올리기 위한 4가지 구체적 실행안입니다.

### 제안 1. 결정적 로컬 자동 훅(Deterministic Pre-Gate Hook) 강화
- **배경:** 현재 `emped_studio_director.md`에 개인정보·로컬 경로·300KB 초과·JSON 문법 금지 규칙이 잘 적혀 있으나(비결정적 Rules), 워커 종료 직전 기계적으로 차단하는 단일 검증 훅을 더 촘촘히 묶으면 실수 여지를 0%로 줄일 수 있습니다.
- **제안:** 교육 본부(`site/learning/**`)와 납품 보고서(`site/reports/**`)를 대상으로 **단일 원클릭 검증 스크립트**(JSON 스키마 + 링크 실존 + 300KB 상한 + SVG XML/텍스트 겹침 + 개인정보 정규식 스캔)를 `tools/`에 표준화해, 모든 교육/보고서 워커가 종료 전 `EXIT=0`을 의무 통과하도록 연결합니다.

### 제안 2. 컨텍스트 경량화 & 프롬프트 캐시 적중률 극대화 (`Rules` 다이어트)
- **배경:** `emped_studio_director.md`가 프로젝트 성장과 함께 약 220줄+ 규모로 커졌습니다. 매 워커 세션 시작 시 모든 부서에 동일한 초대형 규칙을 전부 싣는 것보다 **핵심 불변 규칙(안전·모델·소유권·거짓 PASS 금지)**은 얇은 공통 룰에 고정(캐시 100% 적중)하고, 부서별 세부 절차(VFX A/B/C 등급표, 챌린지 보스 체크리스트, 교육 슬라이드 5단계 가이드)는 **전용 `SKILL.md`**로 분리하면 워커 책상 점유율을 30~40% 이상 아낄 수 있습니다.
- **기대 효과:** 워커 응답 속도 상승 + 장기 세션 컨텍스트 롯 추가 억제.

### 제안 3. 장기 스프린트용 구조화 상태 파일(`sprint_state.json`) 외재화
- **배경:** 하루 3회 납품과 무유휴 당겨 넣기가 겹칠 때, "어떤 항목이 1차 금고에 잠겼고 어떤 항목이 2차 실험 중인지"를 대화 요약 대신 단일 JSON 체크리스트(`expected / executed / pass / fail / unverified`)로 외부화하면, 총괄 세션이 `/compact`되거나 새 PC에서 열려도 0.1초 만에 정확한 진행 상태를 복원합니다.
- **연계:** `emped_combat_motion_review.md`의 전수 검수 manifest 원칙과 완벽히 일치합니다.

### 제안 4. 교육 트랙 `H-6` (실전 감사 · 최신 하네스 사례) 상시 업데이트 슬롯 신설 (`2026-12-04 06:30 KST` 발행 완료!)
- **배경:** 에이전트 하네스 분야는 분기마다 새로운 표준(MCP Streamable HTTP 보안 확장, 컴퓨터 유즈 샌드박스, 멀티에이전트 평가 벤치마크 등)과 실전 감사 교훈이 빠르게 누적됩니다.
- **실행 완료:** 기존 기초 교과서 5편(`H-1`~`H-5`) 뒤에 **`H-6 · 31/31 초록불 뒤에 숨은 데드 코드 · 듀얼 카본 감사관 · Mixamo 274클립 리타게팅`** (`harness-h6-deadcode-dual-audit`, 6슬라이드 · 5 SVG + 실GPU 비교)을 신설해 `[EDU-3] AX Paper Lab`의 `A-1` 및 `B-4` 논문 트랙과 끊김 없이 교차 연결했습니다.

---

## 4. `[EDU-2]` 산출물 매니페스트 (`H-1` → `H-6`, 총 6편 · 36슬라이드)

| 순서 | Deck ID | 제목 | 핵심 비유 | 연결(`next_id`) | 슬라이드 / SVG |
| :---: | :--- | :--- | :--- | :--- | :---: |
| 1 | `harness-h1-llm-context` | AI의 기억력은 '작업 책상 넓이'로 결정돼요 | 작업 책상 넓이 + 레고 블록 + 교과서 핀 고정 | `harness-h2-rules-skills-hooks` | 6장 / 6 SVG |
| 2 | `harness-h2-rules-skills-hooks` | 매번 말로 시키지 마세요 — 룰 · 스킬 · 훅 4단 계층 | 구두 지시 · 사내 규정집 · 작업 매뉴얼 · 자동 도어락 | `harness-h3-mcp` | 6장 / 6 SVG |
| 3 | `harness-h3-mcp` | MCP — AI에게 손발을 달아 주는 '만능 USB-C 포트' | 충전기 10개 지옥 → USB-C 케이블 하나로 끝 | `harness-h4-agent-harnessing` | 6장 / 6 SVG |
| 4 | `harness-h4-agent-harnessing` | 에이전트 하네싱 — F1 엔진보다 브레이크와 심판이 실력이에요 | 브레이크 없는 F1 엔진 충돌 vs 5단계 납품 관문 완주 | `harness-h5-multi-agent-ops` | 6장 / 6 SVG |
| 5 | `harness-h5-multi-agent-ops` | AI 6명이 6배 빨라지는 비밀 — 도마 쪼개기와 뇌·손발 분업 | 셰프 6명 도마 1개 충돌 vs 도마 100% 분리 가속 | `harness-h6-deadcode-dual-audit` | 6장 / 6 SVG |
| 6 | `harness-h6-deadcode-dual-audit` | 31/31 초록불인데 버그가 숨어 있었다? — 데드 코드 · 듀얼 감사관 · 274클립 | 이름표 오타 전등 스위치 + 위생검사관·미슐랭 이중 심판 | `paper-a1-attention` *(+ `paper-b4-motion-retargeting` 교차 연결)* | 6장 / 5 SVG + 실GPU |

---

## 5. 참고 공식 문서 및 업계 레퍼런스

- **Anthropic:** *Building Effective Agents*, *Claude Code Documentation (CLAUDE.md, Skills, Hooks)*, *Effective Harnesses for Long-Running Agents*
- **Model Context Protocol (MCP):** Official Specification (`modelcontextprotocol.io` — Host/Client/Server Architecture, JSON-RPC 2.0, Tools/Resources/Prompts)
- **Google Antigravity:** Agent-first IDE Architecture (`Orchestrator`, Plan↔Execute separation, Filesystem Rules & Skills, Automated Context Compaction)
- **EMPED 내부 근거:** `.agents/rules/emped_studio_director.md`, `.agents/rules/emped_combat_motion_review.md`, `.agents/rules/emped_design_context.md`
