# EMPED 방코드 멀티플레이어 중계 서버 & 배포 가이드

외부 패키지 설치(`npm install`) 없이 Node.js 18+ 내장 모듈만으로 동작하는 초경량 WebSocket 4자리 방코드 릴레이 서버입니다.

## 주요 기능
- **실시간 공개 방 목록**: `GET /rooms` (CORS 지원 JSON API) 및 WebSocket `list_rooms` 메시지 (`code`, `title`, `mode`, `players`, `max_players`, `count_text`, `host_name`, `in_game` 제공)
- **대기방 동기화**: 실시간 채팅(`chat`), 준비 토글(`ready`), 팀 선택(`team`: `RED`/`BLUE`/`NONE`), 장비 로드아웃(`loadout`: `style`/`acc`), 방 설정 변경(`room_update`)
- **자동 방장 위임(Host Migration)**: 방장 퇴장 시 방을 닫지 않고 다음 참가자에게 자동으로 방장 권한을 위임하고 `host_migrated` + `peer_left` 브로드캐스트
- **실시간 RTT(Ping ms) 측정**: `ping` / `pong` 타임스탬프 에코 + 25초 WebSocket Keepalive

## 1. 무료 영구 배포 (Render.com — 카드 등록 불필요, 1분 완료)
저장소 루트에 [`render.yaml`](../render.yaml) 블루프린트가 준비되어 있습니다.
1. https://dashboard.render.com 로그인 (GitHub 계정)
2. **New + → Blueprint** 클릭
3. 저장소 선택 → **Apply**
4. 배포 완료 후 생성된 주소가 `https://emped-relay.onrender.com` 이면, WebSocket 주소는 **`wss://emped-relay.onrender.com`** (EMPED 기본 `온라인` 서버 주소로 등록됨)
   - 무료 플랜 슬립 상태에서 최초 접속 시 `NetManager`가 `/health` 웜업 및 자동 재시도를 수행합니다.

## 2. 게임 배포 (웹 바로 실행)
- **공식 웹 게임 주소**: `https://emped-team.github.io/emped/`
- 방 생성 후 **초대 링크 복사** 시 `https://emped-team.github.io/emped/?room=ABCD` 형태로 공유됩니다.

## 3. HTTP & WebSocket 프로토콜 요약
- `GET /health` → `{ "status": "ok", "service": "emped-relay", "rooms": 0, "peers": 0, "uptime_sec": 12 }`
- `GET /rooms` (선택 쿼리 `?mode=1v1|FFA|2v2`) → `{ "rooms": [ { "code", "title", "mode", "players", "max_players", "count_text", "host_name", "host_id", "in_game", "stage" } ], "total": 1 }`
- WS 클라이언트 → 서버:
  - `{"t":"list_rooms","mode":""}` → `{"t":"room_list","rooms":[...]}`
  - `{"t":"create","name":"방장","title":"방제목","mode":"2v2","max_players":4,"is_public":true}` → `{"t":"created",...}`
  - `{"t":"join","code":"ABCD","name":"참가자","style":0,"acc":0}` → `{"t":"joined",...}` / 타인에게 `peer_joined`
  - `{"t":"chat","text":"안녕하세요"}` → 방 전체 `{"t":"chat","peer_id":1,"name":"방장","text":"안녕하세요","ts":...}`
  - `{"t":"ready","ready":true}` / `{"t":"team","team":"RED"}` / `{"t":"loadout","style":1,"acc":5}` → 방 전체 `peer_state`
  - `{"t":"room_update","title":"...","mode":"FFA","in_game":true}` (방장 전용) → 방 전체 `room_updated`
  - `{"t":"ping","ts":123456,"seq":1}` → `{"t":"pong","ts":123456,"seq":1,"server_ts":...}`
  - `{"t":"relay","to":0|"host"|<peer_id>,"data":{...}}` → 대상에게 `{"t":"msg","from":<id>,"data":{...}}`

## 4. 내 PC 로컬 멀티 테스트
```powershell
node relay_server/server.mjs
```
- EMPED 창 2개 실행 → `대전 대기실` → **`로컬`** 버튼 클릭(`ws://127.0.0.1:8765`) → 방 만들기 / 참가
