# `#11 버그수정·안정성/넷코드` → 총괄디렉터(`#0`) / QA·배포(`#9`) HANDOFF

독점 소유권 원칙에 따라 `#11` 소유 범위 밖의 파일은 일절 수정하지 않았으며, 18:30 납품 관문 병합 시 아래 항목만 반영해 주시면 됩니다.

## 1. `tools/run_qa_parallel.ps1` 관문 스위트 편입 (1줄 추가)
- [`tests/verify_netcode_latency.gd`](../../tests/verify_netcode_latency.gd)는 자체 격리 포트(`28765` / `28766`)로 `relay_server/server.mjs`와 `tools/latency_proxy.mjs`를 자동 기동하고 종료 시 `OS.kill()`로 완전 정리합니다 (`verify_multiplayer.gd`의 `18765` 포트와 충돌 없음).
- `tools/run_qa_parallel.ps1`의 `$parallelSuites` 배열(또는 후반 솔로 블록)에 아래 1줄을 추가하면 납품 관문에서 자동 검증됩니다:
  ```powershell
  "tests/verify_netcode_latency.gd",
  ```

## 2. `scripts/main.gd` 호환성 확인 (수정 불필요 · 무결 호환)
- [`scripts/player.gd`](../../scripts/player.gd)의 `_resolve_net_manager()`가 부모 노드(`MainGame`)의 `net` 프로퍼티를 자동 탐색하므로 `scripts/main.gd` 수정 없이도 실시간 RTT 참조·클라이언트 예측·스냅샷 델타 압축이 즉시 작동합니다.

## 3. 대표님 서버 가입 완료 후 10분 이전 체크리스트
1. [`deploy/server/README.md`](../../deploy/server/README.md) 절차에 따라 `deploy\server\deploy_from_pc.ps1` 실행 (`-Provider oracle` 또는 `-Provider lightsail`, SSH 키는 저장소 외부 `$HOME\.ssh\` 보관).
2. 출력된 `wss://<공인IP하이픈>.sslip.io` 주소를 [`scripts/net_manager.gd`](../../scripts/net_manager.gd) 22행 `PUBLIC_RELAY_URL`에 반영.
3. 전체 헤드리스 QA 통과 확인 후 WebGL2 빌드 및 공식 3곳 URL 배포(기존 Render 서버는 안정화 확인 전까지 백업 유지).
4. 납품 보고서 표지 안내 문구 제안(가입 완료 전):
   - **`[대표님 액션 필요]`** *Oracle Cloud(홈 리전: Japan Central Osaka) 가입 완료 후 비서 채널로 알려주시면 10분 내 오사카 서버(`25~35ms`) 이전 및 3곳 재배포를 완료합니다(인증·용량 막힘 시 AWS Lightsail 서울 `5~15ms` 즉시 전환 가능).*
