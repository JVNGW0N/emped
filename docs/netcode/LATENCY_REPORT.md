# EMPED 멀티플레이 지연·패킷손실 재현 실측 및 넷코드 최적화 보고서 (`#11`)

작성 부서: `#11 버그수정·안정성/넷코드`  
기준 일시: `2026-12-03`

---

## 1. 배경 및 재현 환경 설계

현재 공개 온라인 릴레이(`wss://emped-relay.onrender.com`, 싱가포르 리전 무료 티어)는 한국 접속 기준 평시 RTT `90~150ms`, 3~4인 난투 및 무선망 환경에서 흔들림(jitter) `±30ms` 및 간헐적 패킷 유실이 발생합니다. 서버 물리 이전(오라클 오사카 `25~35ms` / AWS Lightsail 서울 `5~15ms`)과 별개로, **나쁜 네트워크 조건에서도 조작 먹통·러버밴딩·판정 불일치가 발생하지 않도록** 결정적 재현 환경부터 구축했습니다.

### 재현 토폴로지 (`tools/latency_proxy.mjs`)
- 로컬 무의존성 Node 릴레이([`relay_server/server.mjs`](../../relay_server/server.mjs)) 앞단에 RFC 6455 프레임 단위 지연·흔들림·패킷손실 프록시([`tools/latency_proxy.mjs`](../../tools/latency_proxy.mjs))를 배치했습니다.
- **방장(Host)과 참가자(Joiner) 모두 프록시를 경유**하여 실제 원격 중계 서버 구조를 그대로 재현했습니다.
  - 클라이언트 ↔ 릴레이 구간 RTT: `100ms` 및 `150ms` (방향당 `RTT/2 ± Jitter/2`, TCP 소켓 내 FIFO 버스트 보존)
  - 흔들림(Jitter): `±30ms` (결정적 Mulberry32 시드 PRNG 고정: `20261203`, `20261204`)
  - 패킷 손실(Loss): 고빈도 게임 프레임(`"k":"in"`, `"k":"snap"`) 대상 **`2.0%` 무작위 폐기**
- 두 개의 격리된 `World3D`(`SubViewport(own_world_3d=true)`)에서 실제 `PlayerFighter`, `RemotePlayerFighter`, `NetManager`를 구동하여 동일 마이크로초 시계 위에서 **개선 전(Before)** 과 **개선 후(After)** 를 완전히 동일한 시나리오로 측정했습니다.

---

## 2. 개선 전(Before) 근본 원인 진단

실측 결과 기존 넷코드에서 체감 랙을 유발하던 5가지 구조적 원인을 확인했습니다.

1. **참가자 점프·공격 로컬 시작 예측 부재 (`player.gd`):** 참가자(`net_client_puppet = true`)가 `V`(점프)나 `C`/`X`(공격)를 누르면 로컬에서는 아무 동작도 시작하지 않고 `입력 전송 → 방장 판정 → 스냅샷 수신` 왕복(`300~430ms`)이 끝날 때까지 캐릭터가 굳어 있었습니다.
2. **참가자 본인 캐릭터의 과거 스냅샷 역방향 끌림 (`fighter_base.gd` 기본 퍼핏 경로):** 이동 중에도 `200~300ms` 전 위치인 `_net_target_pos`로 매 프레임 `lerp` 보정을 걸어, 대시 중 캐릭터가 뒤로 잡아끌리는 러버밴딩(`12~14회` / 이동거리 약 `1.0~1.4m` 손실)이 발생했습니다.
3. **단발성 입력 액션 배열(`acts`) 유실 (`player.gd`):** `"acts"`를 1회 전송 후 즉시 비워버려 `2%` 패킷 손실에 걸리면 공격·점프·가드 입력이 영구 증발했습니다.
4. **지연 미보정 근접 판정 불일치 (`remote_player.gd`):** 후퇴 이동 중인 상대를 참가자 화면의 정당한 타격 거리(`~1.5m`)에서 가격해도, 입력이 방장에 도착할 때까지 상대가 `0.7~0.9m` 더 멀어져 방장 권위 판정에서 `20회 중 0회`만 적중(`20/20` 불일치)했습니다.
5. **매 스냅샷 26개 전체 필드 중복 전송 (`net_manager.gd`):** 4인 기준 매 22ms(`45.45 Hz`)마다 변경 없는 정적 필드까지 약 `927~930 bytes`를 반복 송신해 클라이언트당 `~41 KB/s`를 소모했습니다.

---

## 3. 적용한 핵심 최적화 요약

1. **참가자 1프레임 즉시 로컬 예측 + `"ack"` 히스토리 링버퍼 보정 (`scripts/player.gd`):**
   - 참가자 입력 즉시 로컬에서 이동·대시·점프 중력 궤적(`move_and_slide()`)과 실제 무기 콤보 선딜레이(`windup`) 모션을 **1프레임(`~17ms`) 내에 즉시 재생**합니다. (`X+C` 동시입력 시에는 `32ms` 디바운스 창 안에서 선딜을 즉시 가드/필살기로 캔슬해 조작감을 100% 보존합니다.)
   - 방장 `RemotePlayerFighter`가 마지막으로 처리한 참가자 타임스탬프(`"ack"`)를 스냅샷에 에코하고, 참가자는 **해당 과거 시각의 로컬 예측 위치**와 방장 권위 위치를 비교(이동 중 지터 데드밴드 `0.68m`, 정지 시 `0.06m`)하여 정상 주행 중 역방향 끌림을 `0회`로 제거했습니다. (피격 경직·다운·KO 등 권위 상태는 즉시 우선 반영)
2. **패킷 손실 무결성 슬라이딩 액션 로그(`"alog"`) + `50 Hz` 능동 입력 주기 (`scripts/player.gd`, `scripts/remote_player.gd`):**
   - 모든 이산 입력(`c`, `x`, `jump`, `dash`, `guard_on`, `special` 등)에 단조 증가 ID(`"i"`)와 입력 시점 조준 방향(`fx, fz`), 좌표(`px, pz`), 화면 기준 방장 시각(`vts`)을 부여해 최근 6개(`340ms`) 슬라이딩 윈도우로 중복 전송합니다. 단일 패킷이 `2%` 손실로 유실되어도 `20ms` 뒤 다음 패킷에서 누락 없이 1회만 정확히 복원됩니다.
3. **단조 증가 PLL 타임라인 버퍼 보간 + 방장 측 상한 지연보상 리와인드 (`scripts/remote_player.gd`):**
   - 상대 캐릭터(Puppet)는 도착 시각 노이즈 대신 **방장 시계(`_snap_ts`) 기반 속도**와 `58ms` 지터 흡수 버퍼 위에서 단조 증가 PLL 클록으로 보간되어 `±30ms` 흔들림과 단발 스냅샷 손실에서도 뒤로 튀지 않습니다.
   - 방장은 최근 `52프레임` 히트박스 이력을 기록하고, 참가자 공격 활성 프레임 동안 참가자 화면 시각(`vts + _attack_elapsed`)으로 후퇴 중인 적 히트박스를 **최대 `460ms` / 최대 `1.95m` 상한(무적·가드 상태 존중, 판정 직후 즉시 원위치 복원)** 내에서 되감아 판정함으로써 방장 화면 흔들림 없이 타격 불일치를 해결했습니다.
4. **스냅샷 델타(Delta) 압축 + 라운드 시작 3연속 키프레임 (`scripts/net_manager.gd`):**
   - 10프레임 주기 키프레임(기본값 필드 제거) + 9프레임 변경분 델타 전송 + 핵심 전투 상태(`hp`, `st`, `hs`, `hk`, `ap`, `dd` 등) 3프레임 Sticky TTL 재전송을 적용해 패킷 손실 내성을 유지하면서 4인 스냅샷 크기를 **약 `80%` 경량화**했습니다.
5. **Render 무료 서버 콜드스타트 체감 완화 (`scripts/net_manager.gd`):**
   - 일반(비헤드리스) 빌드 부팅 직후 본부(HQ) 진입 시 백그라운드에서 비차단 `/health` 웜업을 선행 호출하고, 대기 중 4분 주기 유휴 슬립 방지 핑 및 `/health 200 OK` 응답 즉시 재연결 타이머 단축(`<= 0.01s`)을 적용했습니다.

---

## 4. 개선 전(Before) vs 개선 후(After) 정밀 실측 비교표

### 프로파일 A: `100ms` RTT + 흔들림 `±30ms` + 패킷 손실 `2.0%` (`seed=20261203`)

| 측정 항목 | 대상 | 개선 전 (Before) | 개선 후 (After) | 변화량 |
| --- | --- | ---: | ---: | --- |
| **① 키 입력 → 내 화면 반응 (이동)** | 방장 | `17.2 ms` | **`17.5 ms`** | 1프레임 즉시 반응 유지 |
| **① 키 입력 → 내 화면 반응 (점프 `V`)** | 방장 | `17.4 ms` | **`17.2 ms`** | 1프레임 즉시 반응 유지 |
| **① 키 입력 → 내 화면 반응 (약공격 `C`)** | 방장 | `17.8 ms` | **`17.4 ms`** | 1프레임 즉시 반응 유지 |
| **① 키 입력 → 내 화면 반응 (이동)** | 참가자 | `17.2 ms` | **`17.2 ms`** | 역방향 끌림 제거 (`12.38m → 14.30m`) |
| **① 키 입력 → 내 화면 반응 (점프 `V`)** | 참가자 | `326.4 ms` | **`17.2 ms`** | **`-309.2 ms (-94.7%)` 단축** |
| **① 키 입력 → 내 화면 반응 (약공격 `C`)** | 참가자 | `294.2 ms` | **`17.5 ms`** | **`-276.7 ms (-94.1%)` 단축** |
| **② 연속 대시·점프 러버밴딩 횟수** | 참가자 본인 | `12 회` | **`0 회`** | **완전 해소** |
| **② 상대 캐릭터 끊김/러버밴딩 횟수** | 참가자·방장 화면 | `0 ~ 6 회` | **`0 회`** | **지터 버퍼 보간으로 해소** |
| **③ 후퇴 타깃 20회 타격 판정 불일치** | 방장 → 참가자 | `0 / 20 회` | **`0 / 20 회`** | `20/20` 정합 유지 |
| **③ 후퇴 타깃 20회 타격 판정 불일치** | 참가자 → 방장 | `20 / 20 회` | **`0 / 20 회`** | **`20/20` 정합 달성** |
| **④ 4인 난투 평균 스냅샷 크기 (대역폭)** | 릴레이 → 클라 | `926.7 B` (`41.1 KB/s`) | **`187.4 B` (`8.3 KB/s`)** | **`-79.8%` 패킷 경량화** |

### 프로파일 B: `150ms` RTT + 흔들림 `±30ms` + 패킷 손실 `2.0%` (`seed=20261204`)

| 측정 항목 | 대상 | 개선 전 (Before) | 개선 후 (After) | 변화량 |
| --- | --- | ---: | ---: | --- |
| **① 키 입력 → 내 화면 반응 (이동 / 점프 / 공격)** | 방장 | `17.1 / 17.3 / 17.2 ms` | **`17.3 / 18.2 / 17.4 ms`** | 1프레임 즉시 반응 유지 |
| **① 키 입력 → 내 화면 반응 (이동)** | 참가자 | `17.4 ms` | **`18.1 ms`** | 역방향 끌림 제거 (`11.95m → 14.44m`) |
| **① 키 입력 → 내 화면 반응 (점프 `V`)** | 참가자 | `427.7 ms` | **`17.3 ms`** | **`-410.4 ms (-96.0%)` 단축** |
| **① 키 입력 → 내 화면 반응 (약공격 `C`)** | 참가자 | `393.6 ms` | **`17.8 ms`** | **`-375.8 ms (-95.5%)` 단축** |
| **② 연속 대시·점프 러버밴딩 횟수** | 참가자 본인 | `14 회` | **`0 회`** | **완전 해소** |
| **② 상대 캐릭터 끊김/러버밴딩 횟수** | 참가자·방장 화면 | `0 ~ 4 회` | **`0 회`** | **완전 해소** |
| **③ 후퇴 타깃 20회 타격 판정 불일치** | 방장 → 참가자 | `0 / 20 회` | **`0 / 20 회`** | `20/20` 정합 유지 |
| **③ 후퇴 타깃 20회 타격 판정 불일치** | 참가자 → 방장 | `20 / 20 회` | **`0 / 20 회`** | **`20/20` 정합 달성** |
| **④ 4인 난투 평균 스냅샷 크기 (대역폭)** | 릴레이 → 클라 | `930.0 B` (`41.3 KB/s`) | **`193.4 B` (`8.6 KB/s`)** | **`-79.2%` 패킷 경량화** |

### 정직한 물리적 한계 및 AWS Lightsail 서울(`ap-northeast-2`) 실서버 개통 완료 실측
- 로컬 이동·점프·공격 선딜 반응(`~17ms`)과 근접 판정 정합성(`0/20` 불일치)은 `150ms` 악조건에서도 해결되었으며, 싱가포르 리전의 물리적 전파 지연(`~91ms`)까지 해소하기 위해 **2026-12-03 AWS Lightsail 서울(`ap-northeast-2a`, Ubuntu 24.04 LTS + Node 20 LTS + Caddy 자동 `sslip.io` WSS + `systemd` 2분 워치독, AWS Free plan 크레딧 내 `$5` Dual-stack + AWS Budgets 월 `$10` 알림)** 상시 릴레이를 구축하고 `scripts/net_manager.gd` 기본 서버(`PUBLIC_RELAY_URL := "wss://13-124-111-218.sslip.io"`, 기존 Render는 `BACKUP_RELAY_URL` 백업 유지)로 교체를 완료했습니다.
- **이 PC(한국) → 실서버 30회 WebSocket `ping/pong` + 2인 방 중계 E2E 실측 비교** (`seoul_relay_rtt_benchmark.json`):

| 측정 항목 | 기존 Render 싱가포르 (`wss://emped-relay.onrender.com`) | **신규 AWS Lightsail 서울 (`wss://13-124-111-218.sslip.io`)** | 개선 폭 |
| --- | ---: | ---: | --- |
| **WS 초기 연결 시간** | `273.05 ms` | **`31.62 ms`** | **`-88.4%` (`8.6×` 빠름)** |
| **30회 WS RTT 중앙값 (Median)** | `91.30 ms` | **`8.90 ms`** | **`-90.3%` (`10.3×` 빠름)** |
| **30회 WS RTT 최소 / 평균 / P95** | `89.52 / 91.68 / 95.02 ms` | **`7.19 / 9.55 / 13.54 ms`** | **목표 `5~15ms` 구간 달성** |
| **2클라이언트 방 생성·입장·게임 패킷 왕복 E2E** | — | **`16.99 ms` (PASS)** | **2인 왕복 1프레임(`16.7ms`)급** |

---

## 5. 결정적 헤드리스 QA 실행 명령

### 1) 신규 지연·패킷손실 관문 테스트 (`tests/verify_netcode_latency.gd`)
별도 서버 사전 실행 없이 테스트 내부에서 격리 포트(`28765`/`28766`)로 `relay_server/server.mjs`와 `tools/latency_proxy.mjs`를 자동 기동·검증·종료합니다 (`run_qa_parallel.ps1`과 100% 동일한 호출 규격):

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --rendering-method gl_compatibility `
  --path C:\dev\emped -s tests/verify_netcode_latency.gd
```

### 2) 기존 멀티플레이 통합 회귀 테스트 (`tests/verify_multiplayer.gd`)
```powershell
$env:PORT = "18765"; $env:EMPED_TEST_PORT = "18765"
$srv = Start-Process -FilePath "node" -ArgumentList "relay_server/server.mjs" -WorkingDirectory "C:\dev\emped" -PassThru -WindowStyle Hidden
Start-Sleep -Milliseconds 1200
& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --rendering-method gl_compatibility `
  --path C:\dev\emped -s tests/verify_multiplayer.gd
Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
```

### 3) 수동 지연 프록시 단독 실행 (`tools/latency_proxy.mjs`)
```powershell
node relay_server/server.mjs
# 별도 터미널: 100ms RTT, +-30ms jitter, 2% packet loss 프록시 (ws://127.0.0.1:18766)
node tools/latency_proxy.mjs --listen 18766 --target 8765 --rtt 100 --jitter 30 --loss 2 --seed 20261203
```

---

## 6. Phase 2 전환 설계 요약 (`2026-12-04` 누적) — 호스트 `0ms` 유리 해소용 AWS 서울 Dedicated / Server-Authoritative 아키텍처

작성: BioForge `[AX Team]` · `#2/#11 멀티·넷코드` 연계 (근거: `2026-12-03 23:46 KST` P0 총지시서 §5.3 · [AX_PREFLIGHT_HOOK.md](../ax/AX_PREFLIGHT_HOOK.md))

### 6.1 현행 Phase 1 (릴레이 + 호스트 권위) 구조의 근본 한계
현재 AWS Lightsail 서울(`ap-northeast-2a`, `emped-relay-seoul`, `wss://13-124-111-218.sslip.io`) 실측은 한국 기준 **WS RTT 중앙값 `8.90 ms` (P95 `13.54 ms`), 2클라 중계 왕복 E2E `16.99 ms`** 로 물리 네트워크 병목은 이미 해소되었습니다. 그러나 방장(Host) 브라우저가 매치 판정 권위를 갖는 **Listen-Host 구조**인 이상 아래 3가지 구조적 불공정이 남습니다:
1. **비대칭 판정 지연 (`0ms` vs `~17~25ms`):** 호스트는 로컬 입력이 `0ms`로 즉시 판정되는 반면, 게스트는 `게스트 → 서울 릴레이 → 호스트` 편도 네트워크 + 지터 + `30Hz`/`33Hz` 틱 정렬 지연이 필연적으로 발생해 동시 타격·가드 쟁탈전에서 호스트가 구조적으로 유리합니다.
2. **호스트 브라우저 성능 의존성:** 호스트 탭이 백그라운드로 내려가거나 WebGL2 프레임 드랍이 발생하면 방 전체의 스냅샷 송신과 물리 틱이 함께 끊깁니다.
3. **공정전·랭크 치트 방어 불가:** 판정 연산이 호스트 브라우저 메모리에서 수행되므로 향후 랭크 매치·토너먼트 도입 시 클라이언트 변조 방지가 불가능합니다.

### 6.2 권위 서버 엔진 대안 비교 (Godot 4.7 Headless vs Go vs Rust)

HeroCraft는 **브라우저(WebGL2) 1차 배포**이므로 전송 계층은 방화벽 통과와 무설치 접속을 위해 **`WSS (WebSocket)`** 를 기본으로 유지하되, 향후 고빈도 액션 확장 시 `WebRTC DataChannel`을 선택 추가하는 전제로 3대 권위 서버 옵션을 비교했습니다.

| 평가 항목 | **Option A: Godot 4.7 `--headless` Dedicated** *(단기 Phase 2A 추천)* | **Option B: Go 권위 틱 서버** (`gobwas/ws` · Goroutine) | **Option C: Rust 권위 틱 서버** (`tokio` · `tungstenite`) |
| :--- | :--- | :--- | :--- |
| **전투·물리 코드 재사용** | **100% 단일 코드베이스 공유** (`fighter_base.gd` · `body_morph_data.gd` · `jungwon_combo_profile.gd` · Mixamo 프레임 타이밍 그대로 실행, 드리프트 `0%`) | **0% (이중 구현 필요)** — 히트박스·넉백·경직·IPS·벽 충돌을 Go로 재작성, 밸런스 패치마다 불일치 위험 | **0% (이중 구현 필요)** — 전투 규칙·물리 전량 Rust 재작성 및 동기화 부담 최대 |
| **매치/룸당 RAM 점유** | 높음 (`~60~140 MB` / 워커 프로세스; 1워커 내 `SubViewport(own_world_3d=true)` 2~4룸 격리 시 **룸당 `~35~55 MB`** 로 절감) | 매우 낮음 (**`~10~25 MB`** 로 수십 룸 수용, Goroutine 스택 `~2 KB`) | 최저 (**`~3~10 MB`** 로 수십 룸 수용, 제로 코스트 메모리 레이아웃) |
| **60Hz 틱 CPU 효율 & P99** | 중 (`GDScript` + 3D 물리, 렌더링/VFX/오디오 노드 스킵 시 `2 vCPU`당 `12~24` 동시 매치 가능) | 높음 (경량 수학 히트박스 기준 `2 vCPU`당 `100+` 룸, 간헐적 GC 스파이크 주의) | 최상 (`GC Pause 0ms`, `60Hz` P99 꼬리지연 최강, `2 vCPU`당 `200+` 룸) |
| **개발 속도 (2인 초기 스튜디오 ROI)** | **최상 (`1~2주` 내 파일럿 가동)** — 이미 `verify_netcode_latency.gd`에서 헤드리스 멀티월드 시뮬레이션 검증 완료 | 중 (`4~8주` — 전투 스펙 안정화 전까지 재작업 비용 과다) | 낮음 (`8~12주+` — 초기 전투·모캡 고속 이터레이션 단계에 부적합) |
| **최적 투입 시점** | **Phase 2A (즉시~동시접속 `~100명` 구간, 공정 랭크전 개시)** | **Phase 2B (동시접속 `300~1,000+` 상용 스케일업 시 로비+틱 서버 통합)** | **Phase 2B+ (초대규모 `1,000+` 동접 · 60Hz 초저비용 밀도 극대화 시)** |

> **아키텍처 결론 (하이브리드 2단계 권장):** 현재 HeroCraft는 Mixamo 실모캡·3체형 콤보·기술서(Skill Tome) 등 전투 로직이 매주 고속 진화하는 단계이므로, **Phase 2A는 `기존 Node 릴레이 게이트웨이 + Godot 4.7 --headless Match Worker Pool`** 로 0% 코드 중복·2주 내 공정 판정을 달성하고, 전투 데이터(`SkillRegistry` JSON 프레임표)가 완전 동결되고 동접이 `300+`를 돌파하는 **Phase 2B에서 Go(또는 Rust) 경량 틱 엔진 + WebRTC DataChannel** 로 전환하는 것이 ROI와 안정성 모두 압도적입니다.

### 6.3 Phase 2A 목표 토폴로지 (대칭 `~4.5ms` 편도 공정 판정)

```mermaid
flowchart LR
    P1["플레이어 A (WebGL2)<br/>로컬 1프레임 예측<br/>입력 alog 송신"] <-->|"WSS ~8.9ms RTT"| GW["AWS 서울 게이트웨이<br/>Caddy WSS + Room Manager<br/>(emped-relay-seoul 진화)"]
    P2["플레이어 B (WebGL2)<br/>로컬 1프레임 예측<br/>입력 alog 송신"] <-->|"WSS ~8.9ms RTT"| GW
    GW <-->|"로컬 IPC / WS"| W1["Godot 4.7 --headless 워커<br/>60Hz 권위 물리·히트박스 판정<br/>30Hz 델타 스냅샷 브로드캐스트"]
```

- **호스트 `0ms` 특권 완전 소멸:** 플레이어 A·B 모두 서울 권위 워커와 동일한 대칭 RTT(`중앙값 8.90ms`, 편도 `~4.5ms`) 위에서 입력만 송신하고, 양쪽 모두 로컬 1프레임 예측(`~17ms`) + 서버 권위 리와인드 보정(상한 `150ms`)을 동등하게 적용받습니다.
- **무중단 하이브리드 라우팅:** 친선방·연습·서버 부하 초과 시 기존 Phase 1 릴레이(`relay_server/server.mjs`)로 자동 폴백하고, **공정 1:1 듀얼 / 랭크전**은 Phase 2A 서울 헤드리스 권위 워커로 배정합니다.

### 6.4 단계별 마이그레이션 로드맵 & 검증 관문

| 단계 | 목표 및 핵심 구현 범위 | 선행 조건 / 완료 Gate |
| :--- | :--- | :--- |
| **Step 0 (현행 유지)** | AWS 서울 `emped-relay-seoul` (`$5/mo`) + `30Hz` 스냅샷 코얼레싱 + 게스트 예측/2클라 3D 본 QA 안정화 | `verify_guest_motion_and_net_sync.gd` + `verify_host_guest_visual_motion.gd` 전수 `PASS` |
| **Step 1 (Phase 2A-1 · 서버 모드 분리, 1~2주)** | 1) `scripts/net_manager.gd`에 `AUTHORITY_MODE := DEDICATED_SERVER` 추가<br>2) 서버 전용 진입점(`server_match_host.gd`): 3D 메시/셰이더/VFX/오디오 노드 인스턴싱 스킵(순수 충돌·히트박스·타이머만 실행해 RAM ~40% 절감)<br>3) `relay_server/server.mjs`에 워커 풀 헬스체크·룸 배정 API 추가 | 신규 `tests/verify_dedicated_fairness.gd`: 양측 동일 `10ms` RTT 환경에서 **P1 vs P2 입력→판정 지연 편차 `<= 5ms`** · 동시 타격 상쇄(Trade) 대칭성 `PASS` |
| **Step 2 (Phase 2A-2 · AWS 서울 파일럿 배포)** | Lightsail 서울 `2GB`→`4GB` Linux 인스턴스에 `Caddy WSS` + `Room Manager` + `Godot 4.7.2 Linux --headless` systemd 워커 풀 배포 (워커당 `2~4`룸 `SubViewport` 격리 + 메모리 상한 초과 시 룸 종료 후 자동 리사이클) | 서울 실서버 2클라 E2E 실측 RTT `<= 15ms`, 양측 프레임 드랍 0건, 4인 매치 30분 연속 무누수(`RSS` 안정) 확인 |
| **Step 3 (Phase 2B · 상용 스케일업)** | 동시 매치 `50+` (동접 `200+`) 도달 시 ① ECS Fargate / EC2 Graviton(`c7g.large` 서울) 오토스케일링 또는 ② 프레임 데이터 JSON 기반 Go/Rust 60Hz 순수 수학 권위 틱 엔진 이식 + WebRTC DataChannel(비신뢰 UDP) 병행 도입 | 100 동시 매치 부하 테스트 `P99 Tick <= 8ms`, TCP Head-of-Line 지연 50% 이상 추가 단축 |

### 6.5 AWS 서울 (`ap-northeast-2`) 월간 인프라 비용 추정표

Phase 1 실측 4인 델타 스냅샷 대역폭은 **클라당 `~8.5 KB/s`** (4인 매치 양방향 합산 `~40 KB/s` ≈ **`144 MB/시간`**)이므로, 서울 Lightsail 기본 포함 트래픽(`1~4 TB/월`)만으로 **월 `7,000~27,000` 매치-시간**을 추가 과금 없이 소화합니다 *(초과 시 서울 `$0.13/GB`)*.

| 단계 / 구성 | AWS 서울 (`ap-northeast-2`) 스펙 | 예상 수용량 (동시 매치 / 동접) | 월간 추정 비용 (USD) | 비고 |
| :--- | :--- | :---: | :---: | :--- |
| **Phase 1 (현행 릴레이)** | Lightsail Linux `512 MB` · `2 vCPU` · `1 TB` | 릴레이 `100+`방 *(판정: 호스트)* | **`$5 / mo`** | 현재 가동 중 (AWS Free 크레딧 + 월 `$10` Budgets 알람) |
| **Phase 2A 파일럿 (최소 비용)** | Lightsail Linux `2 GB` · `2 vCPU` · `3 TB` | Godot 헤드리스 **`4~8` 매치 (`16~32` 동접)** | **`$12 / mo`** | 공동대표·초기 커뮤니티 공정 랭크전 즉시 실증 최적 |
| **Phase 2A 소프트런칭** | Lightsail Linux `4 GB` · `2 vCPU` · `4 TB` | Godot 헤드리스 **`12~24` 매치 (`48~96` 동접)** | **`$24 / mo`** | 워커 풀 자동 리사이클 + 일반방 Phase 1 폴백 병행 |
| **Phase 2B 상용 확장 (Go/Rust 전환)** | Lightsail `8 GB` (`$44`) 또는 EC2 `c7g.large/xlarge` 서울 Spot | Go/Rust 권위 **`100~300+` 매치 (`400~1,200+` 동접)** | **`$44 ~ $80 / mo`** | 매치당 서버 단가 `10×` 절감 + WebRTC DataChannel 확장 가능 |
