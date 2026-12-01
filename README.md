<div align="center">

# EMPED — All-Star 3D Action Arena

**겟앰프드(GetAmped) 스타일 3D 난투 액션 + 원피스 · 나루토 · 리그 오브 레전드 올스타 크로스오버 대전 게임**

![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)
![WebGL2](https://img.shields.io/badge/WebGL2-gl__compatibility-00ADD8)
![Windows x64](https://img.shields.io/badge/Windows-x64%20Release-0078D6?logo=windows&logoColor=white)
![Multiplayer](https://img.shields.io/badge/Multiplayer-4P%20WebSocket%20Relay-F97316)

🎮 **[웹에서 바로 플레이 (Live Mirror)](https://ljh-9809.github.io/emped-play/)** &nbsp;|&nbsp; 🌐 **[공식 GitHub Pages (`gh-pages` 활성화 시)](https://jvngw0n.github.io/emped/)** &nbsp;|&nbsp; 💻 **[Windows x64 최신 빌드 다운로드](https://github.com/JVNGW0N/emped/releases/latest)** &nbsp;|&nbsp; 📚 **[전투·캐릭터 위키](./docs/wiki/INDEX.md)**

</div>

---

## 📸 인게임 스크린샷 갤러리

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/lobby_showcase.png" alt="대전 로비 & 내 정보 3D 프리뷰" width="100%" /><br />
      <b>대전 로비 · 내 정보 3D 장비 교체</b><br />
      <sub>일반 게임 / 챌린지·연습장 탭 · 실시간 3D 턴어라운드 & 19종 액세서리 즉시 장착</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/waiting_room_2v2.png" alt="겟앰프드식 3D 포디움 대기방 2:2 팀전" width="100%" /><br />
      <b>겟앰프드식 3D 포디움 대기방 (2:2 BLUE vs RED)</b><br />
      <sub>4인 3D 포디움 실시간 렌더링 · 360° 드래그 회전 · 맵 썸네일 & 인룸 장비 교체</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/waiting_room_1v1.png" alt="겟앰프드식 3D 포디움 대기방 1:1 듀얼" width="100%" /><br />
      <b>3D 포디움 대기방 (1:1 듀얼 · 천공 콜로세움)</b><br />
      <sub>빠른 채팅 매크로 · 스톡/아이템 룰 · 무VPN 4자리 온라인 방코드</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/combat_kaido_dragon.png" alt="카이도우 완전 청룡 용폼 각성 전투" width="100%" /><br />
      <b>백수 카이도우 1단계 청룡 용폼 각성 & 근접 스미어</b><br />
      <sub>다관절 청룡 + 염운 부유 · 2단계 청룡 인수형 최종 각성 지원</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/awakening_susanoo.png" alt="컴팩트 풀바디 스사노오 사무라이 전사 리깅" width="100%" /><br />
      <b>만화경 이타치 [Q] 컴팩트 풀바디 스사노오 각성</b><br />
      <sub>토츠카의 검 · 야타의 거울 방패 · 텐구 투구 & 차크라 날개 2족 보행 리깅</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/awakening_kurama.png" alt="나루토 구미 차크라 모드 9미 각성" width="100%" /><br />
      <b>나루토 [Q] 구미 차크라 모드 · 9꼬리 & 구도옥 각성</b><br />
      <sub>9가닥 다관절 차크라 꼬리 + 선인 망토 + 구도옥 궤도 쉐이더</sub>
    </td>
  </tr>
</table>

---

## ✨ 핵심 특징

- **겟앰프드 기반 3D 난투 액션**:
  - **다단 연타 `C` (약공격)** vs **적은 타수 · 깊은 경직 + 띄우기 `X` (강공격)** + 공중/대시 파생 및 **모으기 가드 브레이크 (`X` 홀드)**
  - **`Z` 정지 정밀 록온 조준**, **`X+C` 가드 & 무적 가드 반격**, **`F` 가드 무시 잡기**, **`V` 점프 & 기상 낙법(Ukemi)**
  - **`[Q]` 게이지 100% 각성 변신**: 원작 전용 3D 리깅(청룡 용폼/인수형, 구미 9미, 컴팩트 스사노오 무사, 주인 2단계, 기어 5 니카 등)과 각성 전용 콤보
- **겟앰프드식 3D 포디움 대기방 & 대전 로비**:
  - 로비 **일반 게임** / **챌린지 · 연습장** 분리 구성, **내 정보** 탭에서 4개 스타일과 19종 액세서리 3D 프리뷰 실시간 교체
  - 대기방 중앙 **4인 실시간 3D 포디움** (좌우 드래그 360° 회전, 스포트라이트, 팀별 네온 컬러, 인룸 `내 장비 ◀ ▶` 교체, 채팅 매크로 `레디! · 고고! · 팀전ㄱㄱ · 한판더!`)
- **무VPN 4자리 방코드 온라인 멀티플레이**:
  - Node.js WebSocket 릴레이(`wss://emped-relay.onrender.com` / 로컬 `relay_server/server.mjs`) 기반 4인 실시간 접속 & AI 자동 슬롯 충원
- **2종 아레나 & 5종 게임 모드**:
  - **스테이지**: `천공 콜로세움 (SKY_ARENA)` · `네온 타워 옥상 (ROOFTOP_RING)`
  - **모드**: `1:1 듀얼` · `4인 난투` · `2:2 팀전 (아군 오사 OFF)` · `3-WAVE 챌린지 (보스전)` · `연습장 (무한 MP · 더미 AI 전환)`

---

## 🥋 기본 스타일 (4종)

| 단축키 | 스타일 | 컨셉 |
| :---: | :--- | :--- |
| `F1` | **격투가** (`BRAWLER`) | 정통 근접 연타와 어퍼컷 공중 추격이 탄탄한 밸런스 파이터 |
| `F2` | **스파이** (`SPY`) | 초고속 4연타, 암기 투척, 공중 난무로 상대를 몰아붙이는 스피드형 |
| `F3` | **에스퍼** (`ESPER`) | 긴 리치와 강력한 염동 충격파·고점프로 링아웃시키는 초능력자 |
| `F4` | **검사** (`WIND_SAMURAI`) | 넓은 검 리치와 올려베기 → 공중 일섬 추격에 특화된 근접 검사 |

---

## 🎭 크로스오버 액세서리 전체 로스터 (19종)

> 모든 액세서리는 로비 **내 정보**, 인게임 **하단 퀵독**, 대기방 **`내 장비 ◀ ▶`**에서 자유롭게 장착할 수 있습니다.

### 🏴‍☠️ 원피스 (One Piece) — 10종

| 단축키/태그 | 이름 (캐릭터) | 주요 기술 (`Z+C` / `Z+X` / `Z+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `1` | **이글 화염 주먹** (에이스) | 화권 / 조준 염계 화염기둥 / 대염제 태양폭발 | 대염제 각성 |
| `3` | **사황 중력 해머** (사황) | 조준 중력장 인력 / 가드브레이크 강타 / 중력 메테오 | 패왕 중력 각성 |
| `5` | **삼도류 귀기검** (조로) | 108번뇌봉 / 조준 용권 회오리 / 오의·삼천세계 | 아수라 삼도류 각성 |
| `6` | **고무 해적 주먹** (루피) | 8m 피스톨 / 쌍팔 바주카 / 제트 개틀링 | **기어 5 · 태양신 니카** |
| `8` | **마그마그** (아카이누) | 명구 / 대분화(가드브레이크) / 유성화산 | 마그마 대분화 각성 |
| `9` | **얼음얼음** (아오키지) | 파르티잔 5연창 / 아이스 타임(빙결) / 아이스 에이지 | 절대영도 빙하 각성 |
| `0` | **번쩍번쩍** (키자루) | 야타의 거울 / 천총운검 / 야사카니의 곡옥 | 팔척경 광속 각성 |
| `OP` | **수술수술** (트라팔가 로우) | ROOM 샴블즈 배후강습 / 라디오 나이프 / 감마 나이프 | K-ROOM 각성 |
| `OP` | **패왕색** (샹크스) | 패기 섬광참 / 패왕색 위압(흑적 번개) / 신피(카무사리) | 패왕색 각성 |
| `OP` | **백수 카이도우 (팔재계)** | 보로브레스 / 괴풍 / `D+XC` 라그나로크 / `V+XC` 용권괴풍 / 화룡대거 | **1단계 청룡 용폼 → 2단계 청룡 인수형** |

### 🍥 나루토 (Naruto) — 4종

| 단축키/태그 | 이름 (캐릭터) | 주요 기술 (`Z+C` / `Z+X` / `Z+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `4` | **치도리 뇌전 수갑** (사스케/카카시) | 비뢰신 순간이동 / 치도리 번개 관통 / 조준 기린 낙뢰 | **주인 2단계 각성** |
| `7` | **나선환 두루마리** (나루토) | 그림자 분신 2체 협공 / 나선환 돌진 / 풍둔 나선수리검 | **구미 차크라 모드 (9꼬리)** |
| `NR` | **만화경** (우치하 이타치) | 호화구 / 아마테라스(흑염) / 스사노오 토츠카의 검 | **만화경 · 풀바디 스사노오** |
| `NR` | **윤회안** (페인 천도) | 만상천인(인력) / 신라천정(전방위 폭풍) / 지폭천성 | **윤회안 육도 각성** |

### ⚔️ 리그 오브 레전드 (LoL) — 4종

| 태그 | 이름 (챔피언) | 주요 기술 (`Z+C` / `Z+X` / `Z+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `LoL` | **질풍검** (야스오) | 강철 폭풍 회오리(에어본) / 질풍검 관통 / 최후의 숨결 | 어둠의 인도자 야스오 |
| `LoL` | **용의 분노** (리 신) | 음파·공명의 일격(추격킥) / 폭풍 강타 / 용의 분노 | 폭풍용 리 신 |
| `LoL` | **그림자** (제드) | 예리한 표창 3연발 / 그림자 베기 / 죽음의 표식 | 은하계 학살자 제드 |
| `LoL` | **최후의 섬광** (럭스) | 빛의 속박(고정) / 광휘의 특이점 / 최후의 섬광(14m 레이저) | 우주 · 원소술사 럭스 |

### ⚡ 오리지널 (Classic) — 1종

| 단축키 | 이름 | 주요 기술 (`Z+C` / `Z+X` / `Z+XC`) | `[Q]` 각성 변신 |
| :---: | :--- | :--- | :--- |
| `2` | **사이버 블레이드** | 부스터 윙 + 광선검 / 2연발 검기 / 가드무시 레이저 / 일섬 | 오버드라이브 각성 |

---

## 🎮 조작법 요약

| 입력 키 | 동작 |
| :--- | :--- |
| `WASD` / `방향키` | 8방향 이동 (같은 방향 2연타 시 대시) |
| `C` | 약공격 다단 콤보 (대시/공중 파생 지원) |
| `X` | 강공격 · 경직 + 띄우기 (`X` 홀드 시 **차지 가드 브레이크**) |
| `Z` (유지) | 정지 정밀 록온 조준 · `Z+C` / `Z+X` / `Z+XC` 액세서리 필살기 |
| `X+C` (동시) | 가드 (피격 직전 방어 성공 시 `C`/`X`로 **가드 반격**) |
| `V` | 점프 · 공중 낙법 / 피격 기상 **우케미(Ukemi)** |
| `F` | 가드 무시 근접 잡기 & 던지기 |
| `Q` | 게이지 100% 달성 시 **각성 변신** (카이도우는 `[Q]` 재입력 시 2단계 인수형) |
| `F1` ~ `F4` | 스타일 실시간 교체 (격투가 / 스파이 / 에스퍼 / 검사) |
| `1` ~ `0` | 액세서리 빠른 장착 |
| `Esc` / `R` | 대기방 열기·닫기(`Esc`) / 즉시 재경기(`R`) |

---

## 🛠 로컬 실행 · QA 테스트 · 빌드 가이드

### 1. Windows 로컬 실행
> Windows 환경(특히 Intel Arc 내장 GPU)에서는 `--rendering-method gl_compatibility` 옵션 실행을 권장합니다.

```powershell
# 프로젝트 실행 (배치 파일 또는 직접 실행)
.\실행_EMPED.bat
# 또는 Godot 4.7.2 콘솔로 실행
Godot_v4.7.2-stable_win64.exe --rendering-method gl_compatibility --path "c:\Users\wjdgu\OneDrive\Desktop\jungwon\emped"
```

### 2. 헤드리스 자동화 QA 스위트 (총 4종)

```powershell
$GODOT = "Godot_v4.7.2-stable_win64_console.exe"
$PROJ  = ".\emped"

& $GODOT --headless --path $PROJ -s tests/compile_shaders.gd     # WebGL2 셰이더 11종 컴파일 검증
& $GODOT --headless --path $PROJ -s tests/verify_combat.gd       # 전투·각성·최적화 34개 E2E 검증
& $GODOT --headless --path $PROJ -s tests/test_ui_layout.gd      # 3해상도 x 4화면 = 12화면 UI 오프스크린 검증

# 멀티플레이 릴레이 테스트 (로컬 Node 릴레이 서버 구동 후 실행)
node emped/relay_server/server.mjs
& $GODOT --headless --path $PROJ -s tests/verify_multiplayer.gd  # 방 생성/참가/입력/스냅샷 4개 검증
```

### 3. Web & Windows Desktop 릴리즈 익스포트

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path ".\emped" --export-release "Web" "build/web/index.html"
Godot_v4.7.2-stable_win64_console.exe --headless --path ".\emped" --export-release "Windows Desktop" "build/win/EMPED.exe"
```

---

## 📖 공식 개발 위키 & 기획 문서

- **[EMPED 개발 · 기획 위키 홈 (`docs/wiki/INDEX.md`)](./docs/wiki/INDEX.md)**
- **[01. 겟앰프드 전투 시스템 & 헬카이트 분석](./docs/wiki/01_GETAMPED_COMBAT_AND_HELLKITE.md)**
- **[02. 원피스 카이도우 청룡 용폼 & 로스터 바이블](./docs/wiki/02_ONEPIECE_KAIDO_AND_ROSTER.md)**
- **[03. 나루토 얼티밋 스톰 각성 & 인술 메커니즘](./docs/wiki/03_NARUTO_STORM_AWAKENING.md)**
- **[04. 리그 오브 레전드 챔피언 스킬셋 & 텔레그래프 설계](./docs/wiki/04_LOL_CHAMPION_MECHANICS.md)**
- **[19종 크로스오버 로스터 통합 요약표](./docs/CROSSOVER_ROSTER_BIBLE.md)**
