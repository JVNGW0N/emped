# EMPED 멀티플레이 중계 서버 이전 원클릭 패키지 (`deploy/server/`)

> [!IMPORTANT]
> **[2026-12-03 15:07 개통 완료] AWS Lightsail 서울 (`ap-northeast-2a`) 상시 릴레이 LIVE!**
> - 공식 엔드포인트: **`wss://13-124-111-218.sslip.io`** (`scripts/net_manager.gd` `PUBLIC_RELAY_URL` 반영 완료, 기존 `wss://emped-relay.onrender.com`은 `BACKUP_RELAY_URL` 백업 유지)
> - 한국 실측 30회 WS RTT: **중앙값 `8.90ms` (`7.19~13.54ms`, 기존 Render 싱가포르 `91.30ms` 대비 `-90.3%` / `10.3×` 단축)** · 2인 방 게임 패킷 왕복 E2E **`16.99ms` PASS**
> - 과금 가드레일: AWS Free plan 크레딧 한도 내 `$5/mo` Dual-stack + AWS Budgets 월 `$10` 알림 설정 완료. 오라클 오사카 시도는 중단(`install_oracle_osaka.sh`는 향후 Oracle Cloud 한국 서울/춘천 무료 리전 재오픈 대비 참조용 보존).

현재 싱가포르 리전 무료 컨테이너(`wss://emped-relay.onrender.com`, 실측 RTT `90~150ms` / 콜드스타트 존재)에서 **초저지연 서울 상시 가동 서버**로 10분 안에 무중단 이전하기 위한 원클릭 프로비저닝 패키지입니다.

- **1순위 (최종 확정):** **AWS Lightsail — Asia Pacific (Seoul, `ap-northeast-2`)** · 한국 실측 RTT **약 `5~15ms`**, 신규 3개월 무료 / 이후 월 **약 `$5` (고정 IPv4 + AWS Budgets 월 `$10` 알림)**
- **장기 무료 대안 (감시 중):** **Oracle Cloud Always Free 한국(서울/춘천)** — 공개 웹 검색 일 2회 감시 중, 재오픈 확인 시 이전 검토 (`install_oracle_osaka.sh` 참조)

> [!IMPORTANT]
> **보안 원칙 (엄수)**
> - SSH 개인키(`.key` / `.pem`), 서버 공인 IP 개인 메모, 계정 이메일, 결제 정보는 **절대 Git 저장소에 커밋하지 않습니다.**
> - SSH 키는 반드시 저장소 외부 경로(예: `$HOME/.ssh/emped_relay_key`)에만 보관합니다.

---

## 포함 파일 구성

| 파일 | 역할 |
| --- | --- |
| [`install_oracle_osaka.sh`](./install_oracle_osaka.sh) | Ubuntu 22.04/24.04 LTS 원클릭 설치 (Node 20 LTS + `relay_server/server.mjs` + Caddy 자동 무료 HTTPS/`sslip.io` WSS + **Oracle OS `iptables` 80/443 영구 오픈** + 1GB 스왑 자동 생성 + `systemd` 자동 재시작 + 2분 로컬 헬스체크 워치독 + WS 자가검증) |
| [`install_aws_lightsail_seoul.sh`](./install_aws_lightsail_seoul.sh) | AWS Lightsail 서울 Ubuntu 22.04/24.04 LTS 원클릭 설치 (AWS IMDSv2 공인 IP 자동 감지 + Node 20 LTS + Caddy `sslip.io` WSS + UFW 22/80/443 + `systemd` 자동 재시작 + 2분 워치독) |
| [`deploy_from_pc.ps1`](./deploy_from_pc.ps1) | 로컬 Windows PowerShell에서 `scp` + `ssh`로 `relay_server/server.mjs`와 설치 스크립트를 한 번에 업로드·실행·외부 HTTPS `/health` 검증까지 마치는 원클릭 실행기 |

---

## 대표님 가입 완료 후 10분 이전 절차 (Step-by-Step)

### 경로 A — 1순위: Oracle Cloud Always Free (오사카 `ap-osaka-1`)

#### 1단계: 인스턴스 생성 & 고정 공인 IP 확인 (약 3분)
1. Oracle Cloud 콘솔 접속 (**홈 리전: `Japan Central (Osaka)`** 확인) → **Compute → Instances → Create instance**
2. **Image:** `Canonical Ubuntu 22.04` 또는 `24.04` (Minimal 아님, 표준 이미지 권장)
3. **Shape 선택 (중요 — 용량 부족 대안 포함):**
   - **기본 시도:** `Ampere` → `VM.Standard.A1.Flex` (`1~2 OCPU`, `6~12 GB RAM`, Always Free 범위 내)
   - **`Out of capacity for shape VM.Standard.A1.Flex` 오류 발생 시 즉시 대안:**
     - 재시도하느라 시간을 쓰지 말고 즉시 **`AMD` → `VM.Standard.E2.1.Micro` (1/8 OCPU 버스터블, 1 GB RAM, Always Free 2대 제공)** 를 선택합니다.
     - EMPED Node 릴레이(`server.mjs`)는 외부 의존성 0개로 유휴 메모리 `~40MB`, 4인 방 20개 동시 가동 시에도 메모리 `< 80MB` · CPU `< 5%`만 사용하며, `install_oracle_osaka.sh`가 1GB RAM 환경에서 자동으로 `/swapfile` 1GB를 생성하므로 **`E2.1.Micro`만으로도 체감 지연 차이는 0ms**입니다.
4. **Networking:** Public Subnet 선택 + **`Assign a public IPv4 address`** 체크 (생성 후 인스턴스 상세 화면 또는 **Networking → Reserved public IPs**에서 고정 IP 확인)
5. **Add SSH keys:** SSH 키 쌍을 다운로드해 저장소 밖(`$HOME\.ssh\emped_oracle_osaka.key`)에 저장 후 **Create** 클릭

#### 2단계: Oracle VCN 보안 목록(Security List) 80 / 443 오픈 (약 2분)
> [!WARNING]
> 오라클 클라우드는 **① 클라우드 콘솔 VCN Security List** 와 **② Ubuntu 내부 OS `iptables`** 두 곳이 모두 열려야 외부 접속이 됩니다. ②번(`iptables`)은 `install_oracle_osaka.sh`가 자동으로 `REJECT` 규칙 앞단에 삽입·영구 저장하므로, 콘솔에서는 ①번만 열면 됩니다.

1. 인스턴스 상세 화면 → **Primary VNIC → Subnet** 클릭 → **Default Security List** 클릭
2. **Add Ingress Rules** 클릭 후 아래 2개 규칙 추가:
   - **Source CIDR:** `0.0.0.0/0` · **IP Protocol:** `TCP` · **Destination Port Range:** `80` (Caddy Let's Encrypt 인증서 발급용)
   - **Source CIDR:** `0.0.0.0/0` · **IP Protocol:** `TCP` · **Destination Port Range:** `443` (`wss://` 암호화 게임 중계용)
   - *(포트 `8765`는 Caddy가 내부 `127.0.0.1:8765`로 리버스 프록시하므로 외부에 열지 않아도 안전하게 동작합니다.)*

#### 3단계: 원클릭 설치 스크립트 실행 (약 2분)
PowerShell에서 아래 명령 1줄 실행 (`<공인IP>`만 실제 IPv4로 교체):
```powershell
pwsh -ExecutionPolicy Bypass -File deploy\server\deploy_from_pc.ps1 `
  -Provider oracle `
  -ServerIp "<공인IP>" `
  -SshKeyPath "$HOME\.ssh\emped_oracle_osaka.key" `
  -SshUser "ubuntu"
```
- 스크립트가 자동으로 `https://<공인IP하이픈>.sslip.io/health` TLS 인증서 발급 및 WebSocket `ping/pong` 자가검증까지 완료하고, 교체할 `wss://<공인IP하이픈>.sslip.io` 주소를 출력합니다.

#### 4단계: 클라이언트 기본 서버 교체 · QA · 3곳 배포 (약 3분)
1. [`scripts/net_manager.gd`](../../scripts/net_manager.gd)의 `PUBLIC_RELAY_URL` 상수 1줄을 출력된 `wss://<공인IP하이픈>.sslip.io`로 교체합니다.
2. 납품 관문 헤드리스 QA(`verify_multiplayer.gd`, `verify_netcode_latency.gd` 포함) 통과 확인 후 WebGL2 빌드 및 공식 3개 URL에 재배포합니다.
3. 기존 Render 서버(`wss://emped-relay.onrender.com`)는 신규 서버 안정화 확인 전까지 삭제하지 않고 백업으로 유지합니다.

---

### 경로 B — 2순위 (즉시 대체): AWS Lightsail 서울 (`ap-northeast-2`)

1. **AWS Lightsail 콘솔** → 리전 **`Seoul (ap-northeast-2)`** → **Create instance**
   - **Platform:** `Linux/Unix` → **Blueprint:** `OS Only` → **`Ubuntu 22.04 LTS`** (또는 `24.04 LTS`)
   - **Plan:** Dual-stack `$5/month` (`1 GB RAM, 2 vCPU, 40 GB SSD, 2 TB Transfer`)
2. **고정 IP 연결 & 방화벽 오픈:**
   - **Networking 탭 → Attach static IP**로 고정 공인 IPv4 부여
   - **IPv4 Firewall → Add rule:** `HTTP (TCP 80)`는 기본 허용 확인, **`HTTPS (TCP 443)` 추가**
   - **AWS Budgets 알림 설정:** AWS Billing → Budgets에서 **월 `$10` 초과 시 알림** 설정
3. **SSH 키 다운로드** (`$HOME\.ssh\emped_lightsail_seoul.pem`) 후 원클릭 배포 실행:
```powershell
pwsh -ExecutionPolicy Bypass -File deploy\server\deploy_from_pc.ps1 `
  -Provider lightsail `
  -ServerIp "<고정공인IP>" `
  -SshKeyPath "$HOME\.ssh\emped_lightsail_seoul.pem" `
  -SshUser "ubuntu"
```
4. 출력된 `wss://<고정공인IP하이픈>.sslip.io`를 [`scripts/net_manager.gd`](../../scripts/net_manager.gd) `PUBLIC_RELAY_URL`에 반영 후 QA 및 3곳 배포를 수행합니다.

---

## 오라클 Always Free "7일 유휴 인스턴스 회수(Idle Reclamation)" 방지책 정밀 비교

Oracle Cloud 공식 문서(*Idle Always Free Compute Instances*) 기준, **순수 Free Tier 계정**의 인스턴스는 **최근 7일간의 95백분위수(95th percentile)** 가 아래 조건에 **모두** 해당하면 유휴 상태로 판정되어 자동 중지(회수)될 수 있습니다.
- CPU 사용률 95백분위수 `< 20%`
- 네트워크 사용률 95백분위수 `< 20%`
- 메모리 사용률 95백분위수 `< 20%` *(메모리 조건은 `A1.Flex` ARM에만 적용, `E2.1.Micro`에는 미적용)*

이에 대한 두 가지 현실적인 대응책을 과장 없이 비교합니다.

| 구분 | 방안 1: 가벼운 헬스체크 트래픽 (외부/내부 주기적 `/health` 호출) | 방안 2 (권장·영구 해결): Pay-As-You-Go(PAYG) 업그레이드 + Always Free 한도 내 고정 운영 |
| --- | --- | --- |
| **작동 원리** | 1~5분 주기로 `/health` 또는 WS `ping` 호출 | 계정을 PAYG 등급으로 전환하되 인스턴스·스토리지는 Always Free 한도 내에서만 생성 |
| **Render 슬립 방지 효과** | 효과 있음 (15분 비활성 슬립 방지) | 해당 없음 (VM은 슬립 자체가 없음) |
| **오라클 7일 회수 방지 효과** | **불충분 (솔직한 한계):** `/health` 호출은 CPU `< 0.5%`, 대역폭 `< 0.01%`만 쓰므로 95백분위수 `20%` 기준을 넘지 못함. 인위적 CPU 부하 스크립트는 OCI 약관 위반 소지가 있어 절대 비권장 | **100% 영구 해결:** OCI 정책상 **PAYG 계정은 Always Free 리소스라도 유휴 회수 대상에서 완전히 제외**됨 |
| **실제 월 청구 비용** | `$0` | **월 `$0` (무료 한도 내 사용 시 실청구 0원)** — *단, 전환 시 카드 유효성 확인용 일시적 가승인(약 $100 hold 후 자동 취소) 발생 가능* |
| **안전장치** | `systemd` 2분 로컬 워치독으로 프로세스 죽음만 즉시 복구 | Always Free 한도(`A1 <= 4 OCPU / 24GB` 또는 `E2.1.Micro <= 2대`, 부트볼륨 합계 `<= 200GB`, 아웃바운드 `<= 10TB/월`) 엄수 + **OCI Budgets 월 `$1` 알림 설정** |

> [!CAUTION]
> **승인 게이트 원칙:** 오라클 계정의 **Pay-As-You-Go 전환** 또는 **AWS Lightsail 유료 인스턴스 생성**은 에이전트가 임의로 수행하지 않으며, **반드시 대표님의 명시적 확인·승인 후에만 진행**합니다. 초기 개통 직후 7일간은 순수 Always Free 상태로도 즉시 테스트·운영이 가능합니다.
