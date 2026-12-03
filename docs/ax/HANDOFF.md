# `#13 CEO 지식 도우미` + `[AX Team]` 납품·운영 HANDOFF (`2026-12-03`)

## 1. 19:30 납품 시 총괄디렉터(`#0`) 실행 항목
1. **웹 배포 (`tools/deploy_web.ps1`):** `site/learning/**`, `site/data/learning.json`, `site/index.html`, `site/app.js`, `site/styles.css`를 기존 3곳 배포 파이프라인에 그대로 포함해 `/studio/learning/` 공개(모든 HTML `noindex` 적용 완료).
2. **오늘의 한줌 `#02` 텔레그램 실발송:** 배포 완료 후 아래 명령으로 1회 실발송 (`--dry-run` 검증 완료, `EXIT=0`):
   ```powershell
   py tools/send_telegram_hanjum.py --episode latest
   ```
3. **`07:30` 정기 납품 보고서 & 메일/텔레그램 연동:**
   - 오늘의 한줌 최신 딥링크: `https://emped-team.github.io/emped/studio/learning/deck.html?id=hanjum-02`
   - AX 논문 브리핑 #01 (접촉 물리 모션): `https://emped-team.github.io/emped/studio/learning/deck.html?id=paper-2026-contact-physics`
   - AX 논문 브리핑 #02 (멀티 랙·롤백): `https://emped-team.github.io/emped/studio/learning/deck.html?id=paper-2022-latency-rollback`
   - AX ENTRY #01 시각 PPT: `https://emped-team.github.io/emped/studio/learning/deck.html?id=ax-entry-01`

## 2. 자동 기상 cron 등록 확인 (`.agents/rules/emped_studio_director.md` §5·§6 반영 완료)
- `30 5 * * *` (05:30 KST): `[AX Team]` 논문 팔로업 워커 (`gemini-4-neon-xhigh`)
- `30 6 * * *` (06:30 KST): `#13 CEO 지식 도우미` 워커 (`gemini-4-neon-xhigh`)
- 다음 커리큘럼 예정: **오늘의 한줌 `#03` — 콤보 연장 시스템 (바운드 · 날렵이 V 점프 캔슬)** (`2026-12-03_1110` 지시 #8 연계).
