# EMPED 오디오 에셋 명세서 (`AUDIO_ASSET_SPEC.md`)

> **작성:** 4번 지식·기획·QA 세션  
> **수신:** 5번 사운드 어시 세션 (`scripts/bgm_manager.gd`, `scripts/sfx_helper.gd` 연동용)  
> **저장 위치:** `res://assets/audio/` (BGM 4트랙) · `res://assets/audio/sfx/` (전투 SFX 9종)  
> **검증 상태:** Godot `4.7.2-stable` `--headless --rendering-method gl_compatibility` 임포트 & 13개 스트림 전수 로드 **에러 0건 통과** (`IMPORT_EXIT=0`, `VERIFY_EXIT=0`)

---

## 1. 전체 용량 & 포맷 요약

- **총 파일 수:** **13개** (BGM 4트랙 + SFX 9종)
- **총 용량:** **`4.08 MB`** (BGM `3.93 MB` + SFX `154 KB`) — HTML5 WebGL2 웹 배포에 최적화된 경량 포맷
- **포맷:** 전체 **`AudioStreamOggVorbis` (`.ogg`, 44.1 kHz)** — Godot 4.7 데스크톱 & 웹 브라우저 모두 별도 디코더 이슈 없이 즉시 재생
- **라이선스:** **전 파일 100% CC0 1.0 Universal (Public Domain)** — 상업적 이용·수정·배포 완전 자유, 저작자 표기 의무 없음

---

## 2. BGM 트랙 목록 (`res://assets/audio/`)

| 용도 | Godot 리소스 경로 | 길이 | 파일 크기 | 루프 권장 | 권장 볼륨 | 원곡명 · 원작자 · 출처 · 라이선스 |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **로비 / 대기방 / 마이룸** | `res://assets/audio/lobby.ogg` | `49.56s` | `502 KB` | **`loop = true`** | `-12 dB` | *Crystal Cave (song18)* · **cynicmusic** · [OpenGameArt](https://opengameart.org/content/crystal-cave-song18) · **CC0** |
| **일반 대전 / 연습장** | `res://assets/audio/battle.ogg` | `95.85s` | `1.46 MB` | **`loop = true`** | `-10 dB` | *Battle Theme A* · **cynicmusic** · [OpenGameArt](https://opengameart.org/content/battle-theme-a) · **CC0** |
| **`[Q]` 각성 / 보스전** | `res://assets/audio/awakening.ogg` | `123.43s` | `1.87 MB` | **`loop = true`** *(심리스 루프 설계)* | `-9 dB` | *Boss Battle Music (Epic Boss Battle)* · **SubspaceAudio (Juhani Junkala)** · [OpenGameArt](https://opengameart.org/content/boss-battle-music) · **CC0** |
| **승리 / 결과 화면** | `res://assets/audio/victory.ogg` | `6.86s` | `123 KB` | **`loop = false`** | `-8 dB` | *Victory Fanfare* · **ARoachIFoundOnMyPillow** · [OpenGameArt](https://opengameart.org/content/victory-fanfare) · **CC0** |

---

## 3. 전투 타격감 SFX 목록 (`res://assets/audio/sfx/`)

기존 `scripts/sfx_helper.gd`의 키 이름(`hit_light`, `hit_heavy`, `guard`, `guard_break`, `awakening`, `ko`)과 바로 1:1 매칭되도록 파일명을 통일했습니다.

| `SfxHelper` 매핑 키 | Godot 리소스 경로 | 길이 | 파일 크기 | 용도 / 추천 연출 | 원본 파일 · 원작자 · 출처 · 라이선스 |
| :--- | :--- | :---: | :---: | :--- | :--- |
| `hit_light` | `res://assets/audio/sfx/hit_light.ogg` | `0.22s` | `6.5 KB` | 약공격(`C1~C4`) 기본 타격음 (`pitch_scale = 0.94~1.08` 랜덤 추천) | `sfx100v2_hit_03.ogg` (*100 CC0 SFX #2*) · **rubberduck** · [OpenGameArt](https://opengameart.org/content/100-cc0-sfx-2) · **CC0** |
| `hit_light` *(변주)* | `res://assets/audio/sfx/hit_light_alt.ogg` | `0.27s` | `14.4 KB` | 다단 연타(`C` 콤보) 교차 재생용 약타 변주 | `hit_01.ogg` (*100 CC0 SFX*) · **rubberduck** · [OpenGameArt](https://opengameart.org/content/100-cc0-sfx) · **CC0** |
| `hit_heavy` / `hit_critical` | `res://assets/audio/sfx/hit_heavy.ogg` | `0.47s` | `23.9 KB` | 강공격(`X` 띄우기)·피니시·벽바운드 묵직한 강타 | `slam_01.ogg` (*100 CC0 SFX*) · **rubberduck** · [OpenGameArt](https://opengameart.org/content/100-cc0-sfx) · **CC0** |
| `guard` | `res://assets/audio/sfx/guard.ogg` | `0.21s` | `7.0 KB` | `X+C` 전방 가드 성공 시 경쾌한 금속 방패 튕김 | `sfx100v2_metal_hit_02.ogg` (*100 CC0 SFX #2*) · **rubberduck** · [OpenGameArt](https://opengameart.org/content/100-cc0-sfx-2) · **CC0** |
| `guard_break` | `res://assets/audio/sfx/guard_break.ogg` | `0.36s` | `7.5 KB` | 디꾹·가불기 가드 크러시 시 방패 파쇄음 | `sfx100v2_glass_01.ogg` (*100 CC0 SFX #2*) · **rubberduck** · [OpenGameArt](https://opengameart.org/content/100-cc0-sfx-2) · **CC0** |
| `slash` / `dash` | `res://assets/audio/sfx/slash.ogg` | `0.23s` | `8.9 KB` | 검기(`조로/야스오/샹크스`) 베기 · 고속 스윙 | `swing.wav`→`.ogg` (*RPG Sound Pack*) · **artisticdude** · [OpenGameArt](https://opengameart.org/content/rpg-sound-pack) · **CC0** |
| `awakening` / `special` | `res://assets/audio/sfx/awakening.ogg` | `0.88s` | `15.8 KB` | `[Q]` 각성 발동 · 필살기 개방 에너지 파동 | `magic1.wav`→`.ogg` (*RPG Sound Pack*) · **artisticdude** · [OpenGameArt](https://opengameart.org/content/rpg-sound-pack) · **CC0** |
| `ko` | `res://assets/audio/sfx/ko.ogg` | `0.56s` | `24.9 KB` | K.O. / 링아웃 / 궁극기 폭발 피니시 | `explosion.ogg` (*100 CC0 SFX*) · **rubberduck** · [OpenGameArt](https://opengameart.org/content/100-cc0-sfx) · **CC0** |
| `ko` *(공 레이어)* | `res://assets/audio/sfx/ko_gong.ogg` | `1.19s` | `45.2 KB` | 경기 종료 / 라운드 KO 시 아케이드 격투 공(Gong) 울림 | `gong_02.ogg` (*100 CC0 SFX*) · **rubberduck** · [OpenGameArt](https://opengameart.org/content/100-cc0-sfx) · **CC0** |

---

## 4. 5번 사운드 세션 연동 체크리스트

1. **런타임 루프 설정 (중요!)**: `AudioStreamOggVorbis`는 `.import` 기본값이 `loop = false`일 수 있으므로, `bgm_manager.gd`에서 `lobby.ogg`, `battle.ogg`, `awakening.ogg` 로드 직후 `if stream is AudioStreamOggVorbis: stream.loop = true`를 명시하고, `victory.ogg`와 모든 `sfx/*.ogg`는 `loop = false`로 유지하세요.
2. **기존 신스 폴백(Fallback) 유지**: `sfx_helper.gd`에서 `ResourceLoader.exists("res://assets/audio/sfx/" + sfx_name + ".ogg")`를 먼저 확인해 `.ogg`를 우선 로드하고, 아직 파일이 없는 보조 키(`ukemi`, `tag`, `charge`, `jump` 등)는 기존 절차적 `AudioStreamWAV` 신스로 자동 폴백하면 에러 0건으로 안전합니다.
3. **WebGL2 자동재생 정책 대응**: 브라우저에서는 최초 키보드/마우스 클릭 전까지 오디오 컨텍스트가 잠겨 있을 수 있으므로, `lobby.ogg`는 `_input` 첫 입력 시 재시도(resume) 훅을 두면 웹에서도 끊김 없이 재생됩니다.
4. **크로스페이드 & 각성 복귀**: `[Q]` 각성 발동 시 `battle.ogg` → `awakening.ogg`로 `0.35s` Tween 크로스페이드하고, 각성 종료(`14s` 후) 시 `battle.ogg`로 부드럽게 복귀하면 연출 임팩트가 극대화됩니다.
