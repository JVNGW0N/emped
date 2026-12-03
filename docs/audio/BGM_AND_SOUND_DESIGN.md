# BioForge × HeroCraft BGM & 음향 아키텍처 설계 · 음향 검증 보고서 (`BGM_AND_SOUND_DESIGN.md`)

> **스튜디오 / 타이틀:** `BioForge` — **`HeroCraft`**  
> **담당 부서:** `#10 사운드·BGM·음향팀`  
> **반영 지시:**  
> - `2026-12-03_1600_audio_bgm_selector_and_sound_team_upgrade.md` *(대표님 · 이준협님 피드백 — 메이플스토리 감성 테마별 멜로디 BGM + 설정 즉시 교체)*  
> - `2026-12-03_1603_emote_meme_synergy_insta_team_pipeline.md` *(`#17/#12` 인스타·밈 팀 시너지 — 시드 비틱 이모션 2종 오리지널 루프 비트)*  
> **엔진 구현:** [`scripts/bgm_manager.gd`](../../scripts/bgm_manager.gd) · [`scripts/sfx_helper.gd`](../../scripts/sfx_helper.gd)  
> **자동 검증:** [`tests/verify_audio_bgm.gd`](../../tests/verify_audio_bgm.gd) (`EXIT=0` · `VERIFY_AUDIO_BGM_PASS`)

---

## 1. 핵심 설계 철학 & 저작권 100% 안전 보증

1. **"단순 삐삐/단조로운 8비트 전자음" 완전 탈피:**
   - 모든 BGM은 **`44,100 Hz` 스테레오 멀티보이스 어쿠스틱·오케스트라 물리 모델링 DSP**로 제작했습니다.
   - **사용 악기 모델:** 스트링 비조화성(inharmonicity)을 반영한 **펠트 피아노**, 브레스 치프(chiff)·지연 비브라토·레가토 피치 스쿱을 적용한 **우든 플룻**, 블록 벡터화 **카플러스-스트롱(Karplus-Strong) 물리 도파관 어쿠스틱 기타**(+ 스프루스 바디 공명 EQ), 결정질 **오르골/첼레스타**, 보우 로진·바디 포먼트를 구현한 **솔로 첼로**, 6보이스 디튠 스테레오 **스트링 앙상블**, 모음 포먼트(`Ah`/`Ooh`) **콰이어 패드**, 다이내믹 블룸 **프렌치 호른 & 아레나 브라스**, 16비트 **스타카토 스트링**, **오케스트라 하프**, **팀파니**(원형 막 배음비 `1.0 / 1.50 / 1.98 / 2.44`), 어쿠스틱/팝록 드럼.
   - **마스터링 체인:** 스테레오 코러스 → **슈뢰더-무어러(Schroeder-Moorer) 콘서트홀 리버브**(4병렬 감쇠 콤 + 2직렬 올패스) → **심리스 루프 리버브 테일 폴딩**(끝단 리버브 잔향을 곡 시작부로 정확히 접어 넣어 루프 경계 단절 0) → 24Hz DC 제거 → 소프트 니 리미터 → **6ms 제로크로싱 경계 마감(`seam = 0.0`)** → **`libvorbis` 인코딩 후 실제 `.ogg` 디코드 트루피크(`<= -0.50 dBFS`, 클리핑 `0`) 자동 재검증**.
2. **저작권 · 상표 · 음원 100% 안전 (상업 출시 · 유튜브/인스타 릴스 무제한 사용 가능):**
   - 메이플스토리·타사 게임·상업 가요·틱톡 원곡 멜로디/샘플 복제 **0%**.
   - 오직 따뜻한 어쿠스틱 편성, 서정적 화성 진행, 기억에 남는 **`A 멜로디 → B 브릿지 → 후렴 하이라이트 → 자연 회귀`** 구조 철학과 밈 이모션의 유쾌한 리듬감만 오마주한 **100% 자체 작곡·자체 합성 오리지널 음원**입니다.
3. **데이터 드리븐 외부 교체 구조:**
   - 추후 대표님이 외주/Suno/스튜디오 음원으로 교체할 때 `assets/audio/bgm/bgm_*.ogg` 또는 `assets/audio/sfx/*.ogg` 파일만 갈아끼우면 코드 수정 없이 즉시 적용됩니다.

---

## 2. 테마별 멜로디 BGM 4곡 + 승리 팡파르 1곡 (`assets/audio/bgm/*.ogg`)

### 2.1 마스터 카탈로그 & Post-Vorbis 디코드 실측 검증표

> 아래 수치는 WAV 단계가 아니라 **실제 인코딩된 `.ogg` 파일을 `ffmpeg`로 float32 PCM 역디코드해 측정한 최종 실측치**입니다.  
> 기준 통과 조건: 루프 4곡 길이 `>= 30.0s`, 파일당 `<= 750 KB`, Post-Vorbis 피크 `<= -0.30 dBFS`, 클리핑 `0` 샘플, 루프 경계 `seam = 0.0`.

| # | `id` | 곡명 | 권장 용도 · 감성 | 조성 · BPM · 구성 | 길이 | 파일 크기 | Post-Vorbis 피크 | RMS 에너지 | 스펙트럼 센트로이드 | 루프 경계 (`seam`) | 클리핑 |
|---:|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | `dawn_plaza` | **여명의 정원** | 로비·본부 · *헤네시스/엘리니아 감성* | **G Major · 96 BPM** · 16마디 (`A → A' → B → 후렴`) | `40.000s` | `559.09 KB` | **`-1.52 dBFS`** | **`-16.20 dBFS`** | **`1,393.2 Hz`** | `0.00000` | `0` |
| 2 | `temple_chronicle` | **시간의 성소** | 스토리·챌린지 · *시간의 신전 감성* | **D Minor/F Major · 88 BPM** · 16마디 (`오르골 → 첼로·콰이어 → 호른+스트링 후렴`) | `43.636s` | `447.84 KB` | **`-0.77 dBFS`** | **`-14.76 dBFS`** | **`769.9 Hz`** | `0.00000` | `0` |
| 3 | `sky_colosseum` | **창공의 결투장** | PVP 아레나 · *경쾌·열혈 대전* | **E Major · 136 BPM** · 24마디 (`A 훅 → 프리코러스 → 비상 후렴`) | `42.353s` | `594.04 KB` | **`-0.95 dBFS`** | **`-13.30 dBFS`** | **`2,986.6 Hz`** | `0.00000` | `0` |
| 4 | `crimson_horizon` | **진홍의 결전** | 거대 보스·각성 · *클라이맥스 결전* | **F# Minor · 152 BPM** · 24마디 (`스타카토 오스티나토 → 콰이어 → 영웅 후렴`) | `37.895s` | `506.57 KB` | **`-0.82 dBFS`** | **`-11.74 dBFS`** | **`1,679.3 Hz`** | `0.00000` | `0` |
| 5 | `victory_fanfare` | **승리의 축포** | 경기 승리 팡파르 *(비루프 원샷)* | **C Major · 132 BPM** · 스네어 롤 → 브라스 팡파르 → 하프·차임 글리산도 | `4.500s` | `74.61 KB` | **`-0.67 dBFS`** | **`-13.64 dBFS`** | **`3,677.5 Hz`** | *(원샷)* | `0` |

- **총 BGM 5곡 합계 용량:** `2,182.15 KB` (`2.13 MB`, WebGL2 로딩 부담 최소화 · 전 파일 `44.1 kHz Stereo Vorbis`, `-q:a 4.0~4.5`)

### 2.2 4개 테마 곡 음향 구분도 검증 매트릭스 (Pairwise Distinction)

4곡이 청감상·스펙트럼상 뚜렷이 다른 장르/분위기로 분리되는지 정량 검증한 결과입니다.

| 비교 쌍 | RMS 에너지 차이 (`ΔRMS`) | 스펙트럼 센트로이드 차이 (`ΔCentroid`) | 청감 성격 대비 |
|---|---:|---:|---|
| `dawn_plaza` vs `temple_chronicle` | **`1.44 dB`** | **`623.3 Hz`** | 따뜻한 햇살 어쿠스틱 기타/플룻 vs 깊고 웅장한 대성당 오르골·첼로·콰이어 |
| `dawn_plaza` vs `sky_colosseum` | **`2.90 dB`** | **`1,593.4 Hz`** | 포근한 평온 로비(96 BPM) vs 밝고 청량한 고공 PVP(136 BPM) |
| `dawn_plaza` vs `crimson_horizon` | **`4.46 dB`** | **`286.1 Hz`** | 가장 부드러운 로비(`-16.2 dB`) vs 가장 강렬한 보스 결전(`-11.7 dB`, 152 BPM) |
| `temple_chronicle` vs `sky_colosseum` | **`1.46 dB`** | **`2,216.7 Hz`** | 가장 깊고 어두운 서사(`770 Hz`) vs 가장 밝고 경쾌한 대전(`2,987 Hz`) |
| `temple_chronicle` vs `crimson_horizon` | **`3.02 dB`** | **`909.4 Hz`** | 애절한 88 BPM 서사 빌드업 vs 질주하는 152 BPM 스타카토 보스전 |
| `sky_colosseum` vs `crimson_horizon` | **`1.56 dB`** | **`1,307.3 Hz`** | 밝은 E장조 아케이드 팝록 vs 중후한 F#단조 다크 오케스트라 결전 |

> **검증 결론:** 6개 모든 비교 쌍에서 **RMS 에너지 최소 `1.44 dB` 이상(최대 `4.46 dB`)**, **스펙트럼 센트로이드 최소 `286 Hz` 이상(최대 `2,217 Hz`)** 차이를 확보하여, 설정에서 트랙을 바꿀 때 즉각적인 분위기 전환이 체감됩니다.

### 2.3 곡별 편성 · 멜로디 전개 요약

1. **`여명의 정원` (`bgm_dawn_plaza.ogg`):** `Gmaj7 → D/F# → Em7 → Bm7`의 서정적 하행 베이스 위에 카플러스-스트롱 어쿠스틱 기타가 8분음표 아르페지오를 깔고, 브레스/비브라토 우든 플룻이 멜로디를 노래합니다. 5마디부터 따뜻한 스트링 패드와 어쿠스틱 셰이커가 합류하고, 13~16마디 후렴에서 첼레스타 반짝임과 함께 `D6`까지 맑게 뻗어 올라간 뒤 1마디로 매끄럽게 순환합니다.
2. **`시간의 성소` (`bgm_temple_chronicle.ogg`):** 1~4마디는 영롱한 오르골과 하프만으로 시간의 정적을 연출하고, 5~8마디 B브릿지에서 애절한 솔로 첼로와 몽환적인 `Ooh` 콰이어 패드가 서사를 깊게 쌓아 올립니다. 9~14마디 후렴에서 풀 스트링 + 프렌치 호른 + 옥타브 플룻 + 팀파니가 폭발적으로 치솟은 뒤, 15~16마디에서 다시 오르골 여운으로 잔잔히 회귀합니다.
3. **`창공의 결투장` (`bgm_sky_colosseum.ogg`):** E장조 136 BPM의 밝고 경쾌한 피아노 + 아레나 신스브라스 유니즌 주선율, 옥타브를 오가는 펑키 일렉트릭 베이스, 생동감 있는 팝록 드럼과 스네어 필인이 어우러져 대전 액션의 몰입도를 끌어올립니다. 17~24마디 후렴에서는 첼레스타 아르페지오와 함께 `E6` 고음 훅이 시원하게 터집니다.
4. **`진홍의 결전` (`bgm_crimson_horizon.ogg`):** F#단조 152 BPM의 쉴 새 없이 몰아치는 16비트 스타카토 스트링 오스티나토와 팀파니·더블킥 위에, 프렌치 호른과 아레나 브라스가 웅장한 결전 테마를 외칩니다. B브릿지에서 콰이어 `Ah` 패드가 긴장감을 끌어올린 뒤, 17~24마디 영웅적 오버드라이브 후렴으로 치닫습니다.

---

## 3. 전투 · 탈출 · 뽑기 · 비틱 · 시드 밈 SFX 22종 (`assets/audio/sfx/*.ogg`)

> 전 22종 모두 `44.1 kHz` 스테레오 레이어드 사운드 디자인 + `libvorbis -q:a 4.0`, 파일당 `<= 80 KB`, Post-Vorbis 피크 `<= -0.51 dBFS`, 클리핑 `0` 샘플 검증 완료.  
> *(기존 `slash.ogg`, `awakening.ogg`, `ko.ogg`, `ko_gong.ogg` 4종은 하위 호환을 위해 그대로 보존됩니다.)*

### 3.1 전투 · 시스템 SFX (11종)

| `SfxHelper` 키 | 파일명 | 길이 | 크기 | Post-Vorbis 피크 | RMS | 센트로이드 | 사운드 디자인 레이어 |
|---|---|---:|---:|---:|---:|---:|---|
| `hit_light` | `hit_light.ogg` | `0.15s` | `6.5 KB` | `-0.72 dBFS` | `-12.38 dBFS` | `2,527 Hz` | 370→92Hz 타격 바디 + 스킨/의류 스맥 크랙 + 짧은 룸 테일 |
| `hit_light_alt` | `hit_light_alt.ogg` | `0.18s` | `6.6 KB` | `-1.08 dBFS` | `-13.69 dBFS` | `2,431 Hz` | 연타 청감 피로 방지용 고피치(425→108Hz) 사이드 스냅 변주 |
| `hit_medium` | `hit_medium.ogg` | `0.22s` | `7.1 KB` | `-0.81 dBFS` | `-11.27 dBFS` | `1,632 Hz` | 245→60Hz 복부 묵직 바디 + 미드 크런치 + 펀치 크랙 |
| `hit_heavy` | `hit_heavy.ogg` | `0.34s` | `9.4 KB` | `-0.51 dBFS` | `-10.06 dBFS` | `2,775 Hz` | 169→34Hz 피니시 서브 드롭 + 0ms/16ms 이중 충격파 + 스테레오 에어 붐 |
| `ground_bounce` | `ground_bounce.ogg` | `0.30s` | `8.7 KB` | `-0.83 dBFS` | `-9.32 dBFS` | `2,012 Hz` | 바닥 충돌 저역 지진파 + 52ms 2차 바운드 팝 + 석재 파편 산란 |
| `screw_spin` | `screw_spin.ogg` | `0.38s` | `9.4 KB` | `-0.89 dBFS` | `-14.13 dBFS` | `2,463 Hz` | 발사 팝 + 좌우 도플러 패닝 회전 터빈/스크류 휘슬 + 와류 바람 |
| `wall_bounce` | `wall_bounce.ogg` | `0.36s` | `9.8 KB` | `-0.81 dBFS` | `-9.56 dBFS` | `2,869 Hz` | 벽꽝 저역 배리어 충격 + 22ms 지연 콘크리트 균열음 + 잔해 붕괴 |
| `vv_escape` | `vv_escape.ogg` | `0.29s` | `8.4 KB` | `-0.97 dBFS` | `-12.63 dBFS` | `4,479 Hz` | 상승 기류 스냅 + 무적 탈출 시그널 크리스탈 더블 핑(`E5→E6`) |
| `guard` | `guard.ogg` | `0.19s` | `7.5 KB` | `-1.09 dBFS` | `-15.35 dBFS` | `5,119 Hz` | 묵직한 방패 넉 + 5배음 비조화 강철 공명 + 스파크 히스 |
| `guard_counter` | `guard_counter.ogg` | `0.40s` | `10.3 KB` | `-0.79 dBFS` | `-12.69 dBFS` | `3,306 Hz` | 저스트 패링 강철 **SHING!**(`1.48~4.43kHz`) + 반격 충격 서브 |
| `guard_break` | `guard_break.ogg` | `0.46s` | `11.3 KB` | `-0.96 dBFS` | `-11.16 dBFS` | `5,377 Hz` | 쉴드 파쇄 충격파 + 4단계 시차 스테레오 크리스탈 유리 파편 폭산 |

### 3.2 뽑기 · 전설 비틱 이모션 SFX (9종)

| `SfxHelper` 키 | 파일명 | 길이 | 크기 | Post-Vorbis 피크 | RMS | 센트로이드 | 사운드 디자인 & 연동 이모션 |
|---|---|---:|---:|---:|---:|---:|---|
| `gacha_shake` | `gacha_shake.ogg` | `0.58s` | `12.7 KB` | `-0.75 dBFS` | `-16.36 dBFS` | `5,042 Hz` | 3박자 캡슐 바운스 + 내부 코인/구슬 찰랑임 + 상승 기대 허밍 |
| `gacha_open_common` | `gacha_open_common.ogg` | `0.62s` | `11.1 KB` | `-0.58 dBFS` | `-10.68 dBFS` | `1,068 Hz` | 산뜻한 캡슐 팝 + C장조 3화음 차임(`C5-E5-G5`) |
| `gacha_open_rare` | `gacha_open_rare.ogg` | `0.92s` | `16.5 KB` | `-1.04 dBFS` | `-12.59 dBFS` | `3,420 Hz` | 레어 개방 에어 후시 + D장조 하프 & 첼레스타 상승 아르페지오 |
| `gacha_open_epic` | `gacha_open_epic.ogg` | `1.32s` | `22.5 KB` | `-0.68 dBFS` | `-14.14 dBFS` | `3,512 Hz` | 상승 라이저 → 팀파니 폭발 → E장조 브라스·스트링·요정 차임 |
| `gacha_open_legendary` | `gacha_open_legendary.ogg` | `2.25s` | `38.2 KB` | `-0.64 dBFS` | `-12.54 dBFS` | `4,166 Hz` | **전설 잭팟!** 0.36초 빌드업 스네어/라이저 → 폭발 → 콰이어·브라스 팡파르·황금 하프 글리산도 |
| `emote_taunt_spark` | `emote_taunt_spark.ogg` | `0.50s` | `9.9 KB` | `-0.76 dBFS` | `-11.06 dBFS` | `2,111 Hz` | 일반/레어 도발 5종 공용 — 깐족 상승 블립 + 손가락 스냅 + 반짝 핑 |
| `emote_legendary_crown` | `emote_legendary_crown.ogg` | `1.48s` | `24.0 KB` | `-0.79 dBFS` | `-13.21 dBFS` | `1,913 Hz` | `황금 왕관 강림` — 왕실 호른 콜 + 황금 왕관 착지 팅! + 하프 여운 |
| `emote_legendary_thunder` | `emote_legendary_thunder.ogg` | `1.38s` | `24.7 KB` | `-0.96 dBFS` | `-15.43 dBFS` | `4,782 Hz` | `천뢰 강림 패왕` — 전기 스파크 충전 → 스테레오 벼락 폭음 → D5 패왕 브라스 |
| `emote_legendary_dance` | `emote_legendary_dance.ogg` | `3.24s` | `52.6 KB` | `-0.76 dBFS` | `-12.37 dBFS` | `2,296 Hz` | `스포트라이트 댄스 파티` — 148 BPM 2마디 펑키 디스코 베이스·브라스·클랩 루프 |

### 3.3 대표님 시드 밈 이모션 전용 자체 제작 오리지널 루프 비트 (2종)

> `#17 인스타·밈 팀` (`docs/marketing/MEME_EMOTE_TREND_PIPELINE.md`) 및 `#3 상점·BM 팀` (`docs/economy/VICTORY_EMOTE_GACHA_DESIGN.md`)과 키 이름·길이를 1:1 정렬했습니다. **100% 자체 작곡 오리지널 비트(저작권 침해 0%)**이며, 제로크로싱 심리스 루프로 설계되어 원샷 재생과 반복 루프 모두 매끄럽습니다.

| `SfxHelper` 키 | 파일명 | 길이 | BPM · 구성 | 크기 | Post-Vorbis 피크 | RMS | 센트로이드 | 오리지널 편성 특징 |
|---|---|---:|---|---:|---:|---:|---:|---|
| `emote_take_the_l` | `emote_take_the_l.ogg` | **`3.200s`** | **150 BPM · 4마디 (2/4)** | `52.0 KB` | `-0.80 dBFS` | `-11.60 dBFS` | `2,603 Hz` | 킹받는 4마디 카니발·폴카 스타카토 브라스 + 튜바 움파 베이스 + 오프비트 클랩·실로폰 더블링 *(리깅 주기 0.80s와 정확히 동기화!)* |
| `emote_cream_cheese_honey` | `emote_cream_cheese_honey.ogg` | **`3.400s`** | **141.18 BPM · 4마디 (2/4)** | `56.1 KB` | `-0.52 dBFS` | `-11.45 dBFS` | `2,290 Hz` | 달달하고 중독성 있게 킹받는 `Fmaj7→G7→Em7→Am7` 신스팝 바운스 + 치프 플럭·벨 훅 + 하트 스파클 차임 + 4-on-the-floor 클랩 그루브 |

---

## 4. 엔진 아키텍처 & Wave 28F UI/전투 연동 계약

### 4.1 `BgmManager` (`scripts/bgm_manager.gd`) API 규격

- **100% 하위 호환 유지:** `enum Track { NONE, LOBBY, BATTLE, AWAKENING, VICTORY }`, `attach()`, `play_track()`, `play_track_name()`, `stop_bgm()`, `set_volume_db()`, `get_volume_db()`, `set_muted()`, `is_muted()`, `get_current_track()`, `is_using_external_audio()`, `prewarm()`, `build_procedural_stream()`.
- **신규 데이터 드리븐 API (Wave 28F 설정 모달 연동용):**
  - `BgmManager.BGM_CATALOG: Array[Dictionary]` — 4종 선택 가능 테마 메타데이터(`id`, `title`, `subtitle`, `mood`, `path`, `bpm`, `recommended_context`).
  - `bgm.get_bgm_catalog() -> Array[Dictionary]` — UI 버튼 목록 자동 생성용.
  - `bgm.select_bgm_by_id(bgm_id: String, crossfade_sec: float = 0.40, save_now: bool = true) -> bool`
    - `bgm_id == "auto"`: 모드별 자동 전환 (`LOBBY → dawn_plaza`, `STORY/CHALLENGE → temple_chronicle`, `BATTLE/PVP → sky_colosseum`, `AWAKENING/BOSS → crimson_horizon`).
    - `bgm_id in ["dawn_plaza", "temple_chronicle", "sky_colosseum", "crimson_horizon"]`: 사용자 트랙 고정 + 설정창에서 **즉시 `0.40s` 크로스페이드 미리듣기**!
    - 고정 모드에서도 **`Track.VICTORY` 승리 팡파르는 정상 재생**되며, 다음 라운드/로비 복귀 시 다시 고정 트랙으로 매끄럽게 복원됩니다.
  - `bgm.get_selected_bgm_id() -> String` / `bgm.get_active_bgm_id() -> String`
  - `bgm.set_bgm_volume_linear(vol: float, save_now: bool = false)` / `bgm.get_bgm_volume_linear() -> float`
    - `main.gd`의 컨텍스트별 `set_volume_db(-12/-10/-9/-8)`와 독립적으로 곱해지므로, 씬 전환 시 사용자 슬라이더 값이 덮어쓰이지 않습니다.
  - `bgm.set_sfx_volume_linear(vol: float, save_now: bool = false)` / `bgm.get_sfx_volume_linear() -> float`
  - `bgm.set_sfx_muted(muted: bool, save_now: bool = false)` / `bgm.is_sfx_muted() -> bool`
  - `bgm.save_audio_settings() -> bool` / `bgm.load_audio_settings() -> bool`
    - 저장 경로: 런타임 `user://emped_audio_settings.json` (헤드리스 테스트 시 `user://emped_audio_settings_headless.json`으로 완전 격리).
- **WebGL2 + Desktop/Headless 듀얼 로더 안전성:**
  1. `ResourceLoader.exists(path)` → `ResourceLoader.load(path)` (WebGL2 `.pck` 및 임포트 완료 데스크톱 우선).
  2. 미임포트 데스크톱/헤드리스 환경(`not OS.has_feature("web")`)에서는 `ProjectSettings.globalize_path(path)` 존재 확인 후 `AudioStreamOggVorbis.load_from_file(abs_path)` 로드 및 `.loop` 플래그 명시 설정.
  3. 파일 부재 시 기존 절차적 `AudioStreamWAV` 신스로 무에러 폴백.
  4. 브라우저 Autoplay 정책 대응: 첫 키/마우스/터치 `_input` 이벤트 시 잠금 해제 및 자동 재개(`_web_needs_resume`).

### 4.2 `SfxHelper` (`scripts/sfx_helper.gd`) API 규격

- `static var master_volume_db_offset: float = 0.0` · `static var muted: bool = false`
- `SfxHelper.set_master_volume_linear(vol)` / `get_master_volume_linear()` / `set_muted(b)` / `is_muted()`
- `SfxHelper.play(parent, sfx_name, volume_db, pitch_scale)` 호출 시 `muted` 즉시 차단 및 `clampf(volume_db + master_volume_db_offset, -80.0, 6.0)` 자동 적용.
- `EXTERNAL_SFX_PATHS`에 전 22종 `.ogg` + 기존 4종 보존 에셋 등록 완료, 프로시저럴 폴백 100% 구비.

### 4.3 Wave 28F UI 설정 모달 권장 연결 예시

```gdscript
# 설정(🎵 설정·BGM) 모달 초기화 예시
var opts := [{"id": "auto", "title": "자동 (모드별 테마)"}]
opts.append_array(bgm.get_bgm_catalog())
# 트랙 버튼 클릭 시 즉시 미리듣기 & 로컬 저장
bgm.select_bgm_by_id(track_id, 0.40, true)
# 볼륨 슬라이더 (0.0 ~ 1.0)
bgm.set_bgm_volume_linear(slider_bgm.value, true)
bgm.set_sfx_volume_linear(slider_sfx.value, true)
```

---

## 5. 자동 검증 결과 (`tests/verify_audio_bgm.gd`)

- **실행 커맨드:** `Godot_v4.7.2-stable_win64_console.exe --headless --rendering-method gl_compatibility --path c:\dev\emped --script res://tests/verify_audio_bgm.gd`
- **검증 항목 (전수 통과):**
  1. `BGM_CATALOG.size() == 4` 및 필수 메타데이터(`id`, `title`, `path`, `loop`) 정합.
  2. 4개 루프 BGM(`loop == true`, 길이 `>= 30s`) + 1개 승리 팡파르(`loop == false`, `4.5s`) 외부 `.ogg` 로드(`is_external == true`).
  3. 5개 상태(`auto` + 4개 테마) 순환 크로스페이드 `0` 에러 + 잠금 상태에서 `Track.VICTORY` 정상 팡파르 재생 및 복귀.
  4. `user://emped_audio_settings_headless.json` 영속 저장 → 인스턴스 재생성 후 복원 + `SfxHelper` 볼륨/음소거 동기화.
  5. 22종 신규/업그레이드 `.ogg` SFX 전원 외부 로드(`22/22`) + 프로시저럴 폴백 검증 + 시드 밈 이모션 길이 검증(`3.20s` / `3.40s`).
- **결과:** `VERIFY_AUDIO_BGM_PASS` (`EXIT=0`, `Failures=0`)
