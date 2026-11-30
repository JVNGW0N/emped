# EMPED 방코드 멀티플레이어 중계 서버 (무VPN)

외부 패키지 설치(`npm install`) 없이 Node.js 내장 모듈만으로 동작하는 초경량 WebSocket 4자리 방코드 릴레이 서버입니다.

## 1. 내 PC에서 로컬 멀티 테스트 (창 2개)
```powershell
node relay_server/server.mjs
```
- EMPED 창 2개 실행 → `대전 대기실` → 중계 서버 주소 `ws://127.0.0.1:8765`
- 창 1: **`방 만들기 (코드 생성)`** → 4자리 코드 확인 (예: `K7M2`)
- 창 2: 코드 입력 후 **`방 참가`** → 창 1에서 **`게임 시작!`**

## 2. 친구(정원이)와 VPN 없이 인터넷으로 같이 하기 (2가지 중 택 1)

### 방법 A: Cloudflare Quick Tunnel (가입 X, 무료, 10초 컷)
1. 터미널 1: `node relay_server/server.mjs`
2. 터미널 2: `cloudflared tunnel --url http://localhost:8765`
3. 출력된 `https://xxxx.trycloudflare.com` 주소를 `wss://xxxx.trycloudflare.com` 으로 바꿔서 둘 다 대기실 중계 서버 칸에 붙여넣기 → 4자리 방코드로 바로 접속!

### 방법 B: 무료 클라우드 영구 배포 (Render / Fly.io / Railway)
- `relay_server/server.mjs` 하나만 Node 서비스로 올리면 영구 `wss://emped-relay.onrender.com` 주소 생성!
- 한 번 올려두면 매번 터미널 켤 필요 없이 둘 다 방코드 4자리만으로 언제든 접속 가능.
