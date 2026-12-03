# BioForge × HeroCraft 교육개발 본부 `[EDU-3] AX Paper Lab` — 2대 거물급 논문 계보 & 실제 Figure 주석 카탈로그

> **담당 파트:** `[EDU-3] 거물급 논문·실제 Figure 해설팀 (AX Paper Lab)`  
> **최종 갱신:** `2026-12-04 05:45 KST`  
> **데이터 산출물:** `site/learning/papers/decks.json` 및 `site/data/learning.json` (`track: "papers"`, 7개 덱 · 42장 슬라이드 · 실제 원문 주석 Figure 14장 + 비유 도식/일러스트 5장 + 전/후 비교 도식 SVG 7장 + HeroCraft 실GPU 쇼케이스 1장)  
> **원본 대용량 PDF 보관 (저장소 외부):** `C:\dev\emped_videos\learning\papers_raw\` (Git 저장소 외부 격리 완료)

---

## 1. `[AX Team]` 공신력 4대 헌장 검증표 (7개 덱 · 11편 원전 100% 확인)

| 계보 순서 | 덱 ID (`next_id`) | 원전 논문명 | 저자 · 소속 대학/연구실 | 정식 채택 학회/저널 (심사 상태) | 오픈액세스 / DOI 링크 | 추출·주석 가공 원문 Figure (`site/learning/papers/assets/`) |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| **A-1** | `paper-a1-attention`<br>→ `paper-a2-cot-react` | *Attention Is All You Need* (2017) | Ashish Vaswani, Noam Shazeer et al. — **Google Brain & Google Research** | **NeurIPS 2017** (정식 동료심사 채택) | https://arxiv.org/abs/1706.03762 | `fig_a1_transformer_real.webp` (Fig. 1)<br>`fig_a1_attention_real.webp` (Fig. 2) |
| **A-2** | `paper-a2-cot-react`<br>→ `paper-a3-swe-metagpt` | *Chain-of-Thought Prompting* (2022)<br>*ReAct: Synergizing Reasoning and Acting* (2022/2023) | Jason Wei et al. (**Google Research Brain Team**)<br>Shunyu Yao, Karthik Narasimhan et al. (**Princeton Univ. & Google Brain**) | **NeurIPS 2022** & **ICLR 2023** (정식 동료심사 채택) | https://arxiv.org/abs/2201.11903<br>https://arxiv.org/abs/2210.03629 | `fig_a2_cot_real.webp` (CoT Fig. 1)<br>`fig_a2_react_real.webp` (ReAct Fig. 1) |
| **A-3·4** | `paper-a3-swe-metagpt`<br>→ `paper-b1-contact-motion` | *SWE-agent: Agent-Computer Interfaces* (2024)<br>*MetaGPT: Multi-Agent Collaborative Framework* (2023/2024) | John Yang, Ofir Press et al. (**Princeton Univ.**)<br>Sirui Hong et al. (**DeepWisdom / KAUST / HKUST**) | **NeurIPS 2024** & **ICLR 2024 Oral** (정식 동료심사 채택) | https://arxiv.org/abs/2405.15793<br>https://arxiv.org/abs/2308.00352 | `fig_a3_swe_aci_real.webp` (SWE Figs. 1-2)<br>`fig_a3_metagpt_sop_real.webp` (MetaGPT Fig. 1) |
| **B-1** | `paper-b1-contact-motion`<br>→ `paper-b2-rollback-seoul` | *Physics-Based Motion Tracking of Contact-Rich Interacting Characters* (2026)<br>*(기초 계보: Learned Motion Matching, Holden et al., 2020)* | Xiaotang Zhang, Ziyi Chang, Qianhui Men, Hubert P. H. Shum — **Durham Univ. Visual Computing Lab**<br>*(Daniel Holden et al., Ubisoft La Forge & Concordia Univ.)* | **Eurographics 2026 / Computer Graphics Forum** (정식 동료심사 채택)<br>*(ACM TOG / SIGGRAPH 2020)* | https://arxiv.org/abs/2604.07984<br>https://doi.org/10.1145/3386569.3392440 | `fig_b1_pnn_overview_real.webp` (Fig. 2)<br>`fig_b1_boxing_compare_real.webp` (Fig. 3) |
| **B-2** | `paper-b2-rollback-seoul`<br>→ `paper-b3-gamefeel` | *A Survey and Taxonomy of Latency Compensation Techniques* (2022)<br>*(보조 오픈액세스 웹 GGPO: CoGrid & MUG, 2026)* | Shengmei Liu, Xiaokun Xu, Mark Claypool — **Worcester Polytechnic Institute (WPI)**<br>*(Chase McDonald, Cleotilde Gonzalez — CMU)* | ***ACM Computing Surveys* 2022** (정식 등재)<br>*(보조: `[미심사 프리프린트 · CMU Dynamic Decision Making Lab]`)* | https://doi.org/10.1145/3519023<br>https://arxiv.org/abs/2604.15044 | `fig_b2_taxonomy_timewarp_real.webp` (WPI TR Figs. 3 & 11)<br>`fig_b2_ggpo_rollback_real.webp` (CMU Fig. 3) |
| **B-3** | `paper-b3-gamefeel`<br>→ `paper-b4-motion-retargeting` | *Designing Game Feel: A Survey* (2022)<br>*What Features Influence Impact Feel? A Study of Impact Feedback in Action Games* (2022) | Martin Pichlmair, Mads Johansen (**IT Univ. of Copenhagen**)<br>Zhonghao Lin, Haihan Duan, Zikai Alex Wen, Wei Cai (**CUHK-Shenzhen & HKUST(GZ)**) | ***IEEE Transactions on Games* 2022** & **IEEE GEM 2022** (정식 동료심사 채택) | https://arxiv.org/abs/2011.09201<br>https://arxiv.org/abs/2208.06155 | `fig_b3_gamefeel_domains_real.webp` (Table II & Fig. 3)<br>`fig_b3_impact_feel_real.webp` (Figs. 1-2 & Table I) |
| **B-4** | `paper-b4-motion-retargeting`<br>→ *(계보 완주)* | *Skeleton-Aware Networks for Deep Motion Retargeting* (2020)<br>*(기초 계보: Retargetting Motion to New Characters, Gleicher, 1998)* | Kfir Aberman, Peizhuo Li, Dani Lischinski, Olga Sorkine-Hornung, Daniel Cohen-Or, Baoquan Chen — **ETH Zurich · Tel-Aviv Univ. · Hebrew Univ. · Peking Univ. (CFCS)**<br>*(Michael Gleicher, Univ. of Wisconsin-Madison)* | ***ACM Transactions on Graphics* (SIGGRAPH 2020)** (정식 동료심사 채택)<br>*(SIGGRAPH 1998)* | https://arxiv.org/abs/2005.05732<br>https://doi.org/10.1145/280814.280820 | `fig_b4_primal_skeleton_real.webp` (Figs. 2–3)<br>`fig_b4_retargeting_compare_real.webp` (Figs. 1 & 10) |

---

## 2. BioForge × HeroCraft 실전 성과 연결 요약 (트랙 A · B)

- **트랙 A (AI · 멀티에이전트 명작 계보):**
  - `A-1 Attention` → 컨텍스트 다이어트(규칙 파일 중복 제거로 핵심 지시 어텐션 집중도 극대화).
  - `A-2 CoT + ReAct` → Antigravity의 `추론(Thought) → Godot QA 실행(Act) → GPU 스크린샷 육안 확인(Obs)` 필수 검수 루프.
  - `A-3·4 SWE-agent + MetaGPT` → BioForge 17개 부서 배타적 파일 소유권, `run_qa_parallel.ps1` 전용 작업대(ACI), `docs/*/HANDOFF.md` 표준 절차(SOP) 및 감사관 최종 승인 체계.
- **트랙 B (게임공학 명작 계보):**
  - `B-1 접촉 물리 & 모션 매칭` → `#7 Carbon` Wave 26~27 감사 10건 결함 해결, 공중 무릎꿇기 원천 차단, 한쪽 무릎 접지 & 니킥 밀착 접촉 P1 개선.
  - `B-2 롤백 넷코드 & 서울 실서버` → **AWS Lightsail 서울 실서버 개통(`91.30ms → 8.90ms`, 10.3배 단축 · 2인 E2E `16.99ms`)** + `#11` 1프레임 예측(`427.7ms → 17.3ms`) · 52프레임 리와인드(`20/20 → 0/20` 불일치 해소) · 4인 스냅샷 `-79.8%` 경량화.
  - `B-3 게임필 · 히트스톱 · 애니 VFX` → `#6 VFX` 44종 전수 감사 결과 **C등급 21종 즉시 OFF**(`vfx_quality_flags.gd`) + 1~2프레임 흑백 반전 임팩트 프레임 · 24fps 집중선 · 진한 먹선 3단 셀 검기 정제.
  - `B-4 모션 리타게팅 & Mixamo 274클립 (2026-12-04 신규)` → **Blender 5.3 일괄 정규화 + Godot `SkeletonProfileHumanoid` 공통 표준 뼈대**로 Mixamo 실모캡 **274클립** 탑재(`2e666f8` · `17dbc8a`), 절차적 덮어쓰기 `0%` · 66ms RTT 2클라 실본 회전(`109.5°~117.1°`) · 인게임 평범이 3연타 & 모듈형 여성 마네킹 v3 돌려차기 동시 공유(`[ART-AUDITOR]` `APPROVE`)!

---

## 3. `[EDU-4]` 총괄 편집국 병합 안내

- `site/learning/papers/decks.json`과 `site/data/learning.json` 양쪽 모두 공통 병합 스키마(`track: "papers"`, `subtrack`, `step_num`, `order`, `next_id`, `source_paper`, `paper_meta`, `glossary`, `slides`)를 100% 준수해 7개 덱(`A-1..3`, `B-1..4`)을 동기화 완료했습니다.
- 모든 상대 경로(`cover_image`, `visual.src`, `left_src`, `right_src`)는 `site/learning/` 기준이며, 신규 `.webp` 3종(`fig_b4_primal_skeleton_real.webp` 83KB · `fig_b4_retargeting_compare_real.webp` 79KB · `herocraft_b4_mixamo_real.webp` 102KB)과 신규 `.svg` 2종(`analogy_b4_motion_retarget.svg` · `cmp_b4_retargeting_before_after.svg`) 모두 전수 PNG 렌더링 육안 검수(글자 겹침·잘림 0건)를 완료했습니다.
