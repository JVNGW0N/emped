# EMPED 방코드 멀티플레이어 중계 서버 & 배포 가이드

외부 패키지 설치(`npm install`) 없이 Node.js 내장 모듈만으로 동작하는 초경량 WebSocket 4자리 방코드 릴레이 서버입니다.

## 1. 무료 영구 배포 (Render.com — 카드 등록 불필요, 1분 완료)
저장소 루트에 [`render.yaml`](../render.yaml) 블루프린트가 준비되어 있습니다.
1. https://dashboard.render.com 로그인 (GitHub 계정)
2. **New + → Blueprint** 클릭
3. **`JVNGW0N/emped`** 저장소 선택 → **Apply**
4. 배포 완료 후 생성된 주소가 `https://emped-relay.onrender.com` 이면, WebSocket 주소는 **`wss://emped-relay.onrender.com`** (이미 EMPED 기본 `온라인` 서버 주소로 등록되어 있어 바로 연결됩니다!)
   - 서비스 이름이 다르게 생성됐다면(예: `emped-relay-xxxx.onrender.com`), 대기실 중계 서버 칸에 `wss://emped-relay-xxxx.onrender.com` 을 붙여넣고 `방 만들기` → **`초대 링크 복사`**를 누르면 친구에게 주소까지 포함된 링크가 바로 복사됩니다!

## 2. 게임 배포 (웹 바로 실행 + Windows `.exe`)
`main` 브랜치에 푸시되면 GitHub Actions([deploy.yml](../.github/workflows/deploy.yml))가 자동으로 테스트 후 2가지를 동시 배포합니다:
- **웹 브라우저 바로 플레이 (GitHub Pages)**: `https://jvngw0n.github.io/emped/`
  - 최초 1회만 GitHub 저장소 **Settings → Pages → Source: GitHub Actions** 활성화 필요
- **Windows 실행 파일 (GitHub Releases)**: `https://github.com/JVNGW0N/emped/releases/tag/latest`
  - `EMPED-Windows-x64.zip` 다운로드 후 `EMPED.exe` 더블클릭

## 3. 내 PC 로컬 멀티 테스트 (창 2개)
```powershell
node relay_server/server.mjs
```
- EMPED 창 2개 실행 → `대전 대기실` → **`로컬`** 버튼 클릭(`ws://127.0.0.1:8765`) → 방 만들기 / 참가
