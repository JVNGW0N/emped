/* ==========================================================================
   EMPED STUDIO — Live Office Floorplan, Inspector & Editorial Gallery App
   ========================================================================== */

(() => {
  'use strict';

  const SVG_NS = 'http://www.w3.org/2000/svg';

  const STATUS_META = {
    working: {
      label: 'WORKING',
      kr: '작업중',
      color: '#22C55E',
      ledClass: 'led-working'
    },
    shipped: {
      label: 'SHIPPED',
      kr: '완료',
      color: '#3B82F6',
      ledClass: 'led-shipped'
    },
    standby: {
      label: 'STANDBY',
      kr: '대기',
      color: '#64748B',
      ledClass: 'led-standby'
    }
  };

  const GALLERY_FRAMES = [
    {
      frame: 'FRAME 01A · FORWARD+ / SKY COLOSSEUM',
      src: './assets/hero_boss_raid.jpg',
      alt: '천공 콜로세움 2.5배 거대 보스 카이도우 레이드',
      title: '2.5× 거대 보스 레이드 · 천공 콜로세움',
      desc: '기존 대비 +40% 확장된 천공 콜로세움 위에서 발동하는 대형 공격 텔레그래프와 1.35× 그로기 카운터 실전 장면.'
    },
    {
      frame: 'FRAME 02A · WEBGL2 GL_COMPATIBILITY',
      src: './assets/rooftop_phase2.jpg',
      alt: '네온 타워 옥상 보스 페이즈 2 광폭화 장판',
      title: '네온 타워 옥상 · 페이즈 2 광폭화',
      desc: 'HP 50% 이하 진입 시 어둠의 인도자 야스오 각성 & 원형·직선 복합 장판 패턴 전개 (WebGL2 실측).'
    },
    {
      frame: 'FRAME 03A · 7,480 TRIS · 18 WEAPONS GLB',
      src: './assets/hero_duel_compare.jpg',
      alt: '사황 중력 해머와 백수 카이도우 3D 모델 클로즈업',
      title: '유기체 리스컬핑 & 3D 무기 클로즈업',
      desc: '로봇 마네킹을 탈피한 53본 7,480 tris 인체와 전용 얼굴 텍스처, 베벨 조각 3D 무기 매쉬 정합.'
    },
    {
      frame: 'FRAME 04A · PVE CLEAR RANK & PITY +10',
      src: './assets/pve_reward_rank.jpg',
      alt: '보스 토벌 S랭크 종합 스코어 및 보상 모달',
      title: 'S랭크 토벌 정산 & 무파괴 성장',
      desc: '타임·피격·콤보·브레이크 정산 보상. 파밍한 강화석은 파괴 0% 천장 강화로 +10까지 안전 누적.'
    },
    {
      frame: 'FRAME 05A · NO AUTO-AIM / Z-LOCK RETICLE',
      src: './assets/combat_lockon.jpg',
      alt: '오토에임 제거 후 Z 수동 락온 3D 레티클 표시',
      title: '오토에임 폐기 · Z 수동 3D 락온 레티클',
      desc: '자석 자동 보정을 제거하고 Z 키를 누르는 동안만 발밑 링·머리 마커·조준 라인이 활성화됩니다.'
    }
  ];

  // Fallback used ONLY when opened directly via file:// protocol where fetch() is blocked by browser CORS.
  const FALLBACK_STUDIO_DATA = {
    "studio_name": "EMPED STUDIO",
    "sprint": "Sprint 40",
    "version": "v0.40.0-s40",
    "qa_status": "9/9 PASS",
    "perf_ms": "6.8ms (60fps)",
    "live_play_url": "../",
    "fallback_play_url": "https://emped-team.github.io/emped/",
    "repo_url": "https://github.com/emped-team/emped",
    "mirror_urls": [
      {
        "label": "Official (emped-team)",
        "url": "https://emped-team.github.io/emped/",
        "note": "Primary GitHub Pages WebGL2"
      },
      {
        "label": "Mirror 1 (emped-play)",
        "url": "https://ljh-9809.github.io/emped-play/",
        "note": "Secondary Mirror"
      },
      {
        "label": "Mirror 2 (JVNGW0N)",
        "url": "https://jvngw0n.github.io/emped/",
        "note": "Co-Founder Mirror"
      }
    ],
    "updated_at": "2026-12-02 11:20 KST",
    "zones": [
      {
        "id": "command_bridge",
        "code": "ZONE 01",
        "name": "COMMAND BRIDGE",
        "kr_name": "총괄 지휘실",
        "x": 20,
        "y": 20,
        "w": 330,
        "h": 210
      },
      {
        "id": "combat_lab",
        "code": "ZONE 02",
        "name": "COMBAT & STABILITY LAB",
        "kr_name": "전투 · 안정성 연구실",
        "x": 20,
        "y": 254,
        "w": 330,
        "h": 486
      },
      {
        "id": "art_atelier",
        "code": "ZONE 03",
        "name": "3D ART & VFX ATELIER",
        "kr_name": "3D · 셰이딩 · VFX 아틀리에",
        "x": 378,
        "y": 20,
        "w": 404,
        "h": 350
      },
      {
        "id": "content_engine",
        "code": "ZONE 04",
        "name": "CONTENT & ENGINE ROOM",
        "kr_name": "콘텐츠 · 엔진실",
        "x": 378,
        "y": 394,
        "w": 404,
        "h": 346
      },
      {
        "id": "publishing_lounge",
        "code": "ZONE 05",
        "name": "PUBLISHING & GROWTH LOUNGE",
        "kr_name": "퍼블리싱 · 성장 라운지",
        "x": 810,
        "y": 20,
        "w": 330,
        "h": 720
      }
    ],
    "desks": [
      {
        "id": "0",
        "number": "00",
        "name": "총괄디렉터",
        "full_title": "0. 총괄디렉터",
        "wing": "COMMAND BRIDGE",
        "zone_id": "command_bridge",
        "role_tag": "WAVE RELAY & MERGE",
        "status": "working",
        "current_task": "Sprint 40 Wave 2 병렬 워커 산출물 통합 검수 및 9/9 헤드리스 QA·WebGL2 3타겟 배포 총괄",
        "recent_deliverables": [
          "14개 전문 부서 파일 소유권 분리 및 Wave 1·2 릴레이 오케스트레이션",
          "단일 용병 체제 + 피통 100 장기전 + 2.5× 거대 보스 로드맵 확정",
          "Forward+ & WebGL2 듀얼 GPU 실사 눈 검수 게이트 운영"
        ],
        "owned_files": [
          ".agents/rules/emped_studio_director.md",
          "docs/STUDIO_HANDOFF.md"
        ],
        "speech_bubble": "커밋은 내가 한 번에 묶는다. 파일 소유권 선 넘지 마!",
        "desk_coord": {
          "x": 38,
          "y": 76,
          "w": 196,
          "h": 128,
          "layout": "compact",
          "shirt": "#E5392D"
        }
      },
      {
        "id": "1",
        "number": "01",
        "name": "전투·프레임",
        "full_title": "1. 전투·프레임",
        "wing": "COMBAT & STABILITY LAB",
        "zone_id": "combat_lab",
        "role_tag": "COMBAT FSM & LOCKON",
        "status": "shipped",
        "current_task": "오토에임 전면 제거 + Z 수동 3D 락온 레티클 + IPS 무한콤보 방지 FSM 납품 완료",
        "recent_deliverables": [
          "Z 홀드 전용 발밑 링·상단 마커·레이저 3D 락온 레티클 구현",
          "연속 5타 / 누적 경직 2.1s 강제 다운 & 기상 무적 0.75s 보장",
          "피격·가드 중심 각성 충전 및 라운드당 1회 사용 제한 적용"
        ],
        "owned_files": [
          "scripts/fighter_base.gd",
          "scripts/player.gd",
          "scripts/projectile.gd",
          "scripts/rig/accessory_basic_moves.gd"
        ],
        "speech_bubble": "오토에임 뺐으니까 이제 진짜 Z 예측샷 실력으로 승부 보시죠.",
        "desk_coord": {
          "x": 46,
          "y": 304,
          "w": 278,
          "h": 92,
          "layout": "wide",
          "shirt": "#1D4ED8"
        }
      },
      {
        "id": "10",
        "number": "10",
        "name": "전투 밸런스팀",
        "full_title": "10. 전투 밸런스팀",
        "wing": "COMBAT & STABILITY LAB",
        "zone_id": "combat_lab",
        "role_tag": "DAMAGE & TEMPO",
        "status": "shipped",
        "current_task": "HP 100 장기전 호흡 정립 (평타 1.5~3 / 강타 4~6.5 / 필살 12, BASE_SPEED 5.5) 완료",
        "recent_deliverables": [
          "3초 컷 난전 해소를 위해 이동속도 -23.6%, 선후딜 +14% 여유 부여",
          "투사체 속도 0.80× 하향으로 보고 가드·반격 가능한 심리전 확보",
          "42ms Chord 디바운스 & 기술 위계별 MP 경제 밸런싱"
        ],
        "owned_files": [
          "scripts/character_style_data.gd",
          "docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md"
        ],
        "speech_bubble": "피통 100에 평타 2뎀, 이제 3초 컷은 없다. 숨 좀 쉬면서 싸우자!",
        "desk_coord": {
          "x": 46,
          "y": 414,
          "w": 278,
          "h": 92,
          "layout": "wide",
          "shirt": "#0EA5E9"
        }
      },
      {
        "id": "11",
        "number": "11",
        "name": "버그수정·안정성팀",
        "full_title": "11. 버그수정·안정성팀",
        "wing": "COMBAT & STABILITY LAB",
        "zone_id": "combat_lab",
        "role_tag": "P0 WATCHDOG & FIX",
        "status": "shipped",
        "current_task": "키난타(고속 연타) 시 멈춤 P0 버그 근절 및 7종 상태머신 워치독 가동 완료",
        "recent_deliverables": [
          "빈 _active_move 상태의 ATTACK 루프 프리즈 및 IPS 조기 기상 버그 수정",
          "히트스톱 최대 0.24s 상한 + NaN/Inf 벡터 매 프레임 정규화",
          "BladeTrail3D 링버퍼 인덱스 클램프 및 투사체 이중히트 차단"
        ],
        "owned_files": [
          "scripts/fighter_base.gd",
          "scripts/vfx_blade_trail.gd",
          "tests/verify_combat.gd"
        ],
        "speech_bubble": "C/X 키보드 부서지게 연타해도 이제 절대 안 멈춥니다. 테스트 끝!",
        "desk_coord": {
          "x": 46,
          "y": 524,
          "w": 278,
          "h": 92,
          "layout": "wide",
          "shirt": "#10B981"
        }
      },
      {
        "id": "4",
        "number": "04",
        "name": "3D모델·텍스처",
        "full_title": "4. 3D모델·텍스처",
        "wing": "3D ART & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "7.4K TRIS & 18 WEAPONS",
        "status": "shipped",
        "current_task": "7,480 tris 유기체 base_fighter.glb, 19종 전용 얼굴, 18종 3D 무기 .glb 납품 완료",
        "recent_deliverables": [
          "로봇 마네킹 파기 → 연속 매니폴드 53본 소년만화 바디 리스컬핑",
          "전 19종 512×512 맞춤 얼굴 텍스처 & 18종 베벨 조각 무기 .glb 제작",
          "CC0 Quaternius UAL2 43클립 모션 팩 통합 (총 89모션)"
        ],
        "owned_files": [
          "assets/models/base_fighter.glb",
          "assets/models/weapons/",
          "assets/textures/char/"
        ],
        "speech_bubble": "53본에 89클립 딱 맞췄습니다. 다음엔 VRoid 외부 메쉬도 붙이죠!",
        "desk_coord": {
          "x": 398,
          "y": 76,
          "w": 172,
          "h": 104,
          "layout": "compact",
          "shirt": "#D97706"
        }
      },
      {
        "id": "5",
        "number": "05",
        "name": "셀셰이딩·아레나",
        "full_title": "5. 셀셰이딩·아레나",
        "wing": "3D ART & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "SHADERS & +40% MAP",
        "status": "shipped",
        "current_task": "천공 콜로세움 · 네온 타워 옥상 전장 면적 +40% 확장 및 24종 셰이더 검수 완료",
        "recent_deliverables": [
          "장기전·거대 보스전을 위한 아레나 반경 확장 및 발판 레이아웃 재설계",
          "Forward+ 4× MSAA & WebGL2 gl_compatibility 24종 셰이더 동시 정합",
          "바람 깃발(arena_banner_wind) · 습윤 반사 헬리패드 구현"
        ],
        "owned_files": [
          "scripts/arena_builder.gd",
          "shaders/toon_character.gdshader",
          "shaders/arena_banner_wind.gdshader"
        ],
        "speech_bubble": "보스 2.5배 커져서 전장도 +40% 넓혔습니다. 링아웃 각 잘 나와요.",
        "desk_coord": {
          "x": 590,
          "y": 76,
          "w": 172,
          "h": 104,
          "layout": "compact",
          "shirt": "#3B82F6"
        }
      },
      {
        "id": "6",
        "number": "06",
        "name": "VFX·타격감",
        "full_title": "6. VFX·타격감",
        "wing": "3D ART & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "BLADETRAIL & HITSTOP",
        "status": "shipped",
        "current_task": "3D 검기 스미어 리본 · 방향성 카메라 펀치 · 2프레임 임팩트 프레임 튜닝 완료",
        "recent_deliverables": [
          "Catmull-Rom 보간 실시간 3D 검기 리본 (BladeTrail3D)",
          "방향성 카메라 진동 + FOV 킥 + 강타 2프레임 만화 임팩트 프레임",
          "투명도·발광 최적화된 텔레그래프 장판 및 페인터리 VFX 팩"
        ],
        "owned_files": [
          "scripts/vfx_helper.gd",
          "scripts/camera_rig.gd",
          "shaders/vfx_slash.gdshader"
        ],
        "speech_bubble": "강타 꽂힐 때 2프레임 흑백 반전 들어가야 겟앰 손맛이 살죠!",
        "desk_coord": {
          "x": 398,
          "y": 200,
          "w": 172,
          "h": 104,
          "layout": "compact",
          "shirt": "#EF4444"
        }
      },
      {
        "id": "7",
        "number": "07",
        "name": "용병·각성 리깅",
        "full_title": "7. 용병·각성 리깅",
        "wing": "3D ART & VFX ATELIER",
        "zone_id": "art_atelier",
        "role_tag": "19 ROSTER & 20 AWK",
        "status": "shipped",
        "current_task": "19종 용병 다관절 리깅 및 카이도우 1·2단 · 구미 9꼬리 · 스사노오 각성 완료",
        "recent_deliverables": [
          "89클립 + 14종 무술 절차 오버레이 + 6방향 피격 리액션 결합",
          "카이도우 완전 청룡→인수형 2단계 변신 및 스사노오 반투명 영체 셰이더",
          "단일 용병 체제 전환 대비 19종 고유 실루엣·장신구 분리 준비"
        ],
        "owned_files": [
          "scripts/sd_character_rig.gd",
          "scripts/combat_motion_choreographer.gd",
          "scripts/rig/rig_dispatcher.gd"
        ],
        "speech_bubble": "이타치 스사노오 눈 안 부시게 영체 투명도 기깔나게 깎았습니다.",
        "desk_coord": {
          "x": 590,
          "y": 200,
          "w": 172,
          "h": 104,
          "layout": "compact",
          "shirt": "#6366F1"
        }
      },
      {
        "id": "2",
        "number": "02",
        "name": "PVE 사업부",
        "full_title": "2. PVE 사업부",
        "wing": "CONTENT & ENGINE ROOM",
        "zone_id": "content_engine",
        "role_tag": "2.5X BOSS & TOWER",
        "status": "shipped",
        "current_task": "2.5× 거대 보스 레이드 · 장판 텔레그래프 카운터 · 페이즈 2 광폭화 업데이트 완료",
        "recent_deliverables": [
          "4대 스토리 챕터 보스 2.5× 체급 확장 및 호위 정예 AI 패턴화",
          "원형·도넛·직선·부채꼴 장판 시전 중 강타 적중 시 1.35× 그로기 캔슬",
          "무한의 탑 18종 로그라이트 3택1 버프 카드 & S/A/B/C 정산 모달"
        ],
        "owned_files": [
          "scripts/pve_manager.gd",
          "scripts/enemy_ai.gd",
          "docs/pve/PVE_MASTER_DESIGN.md"
        ],
        "speech_bubble": "보스 2.5배 키우니까 장판 피하고 브레이크 거는 맛이 확 삽니다.",
        "desk_coord": {
          "x": 398,
          "y": 450,
          "w": 172,
          "h": 104,
          "layout": "compact",
          "shirt": "#EA580C"
        }
      },
      {
        "id": "3",
        "number": "03",
        "name": "보상·강화·BM",
        "full_title": "3. 보상·강화·BM",
        "wing": "CONTENT & ENGINE ROOM",
        "zone_id": "content_engine",
        "role_tag": "PITY +10 & FAIR PLAY",
        "status": "standby",
        "current_task": "+0→+10 무파괴 천장 강화 · PVP 1.0× 중립화 검증 완료, S41 단일 용병 코인 구조 대기",
        "recent_deliverables": [
          "파괴·하락 0% 장인의 기운 100% 천장 확정 강화 & Tier 1~3 오라",
          "일반 PVP 스탯 1.0× 자동 평준화 프로토콜 (Fair Play) 적용",
          "IndexedDB / Windows 로컬 user://emped_profile.json 영구 저장"
        ],
        "owned_files": [
          "scripts/progression_manager.gd",
          "docs/economy/REWARD_UPGRADE_BM_DESIGN.md"
        ],
        "speech_bubble": "강화 터질 걱정? EMPED엔 파괴 확률 코드 자체가 없습니다.",
        "desk_coord": {
          "x": 590,
          "y": 450,
          "w": 172,
          "h": 104,
          "layout": "compact",
          "shirt": "#64748B"
        }
      },
      {
        "id": "8",
        "number": "08",
        "name": "전담 최적화",
        "full_title": "8. 전담 최적화",
        "wing": "CONTENT & ENGINE ROOM",
        "zone_id": "content_engine",
        "role_tag": "6.8MS / 60FPS GUARD",
        "status": "standby",
        "current_task": "4인 각성 난투 6.8ms 프레임 예산 방어선 확인 — 릴리즈 직전 최종 프로파일링 대기",
        "recent_deliverables": [
          "4P 각성 난투 120프레임 평균 6.799ms / p95 9.78ms (60fps 여유 확보)",
          "OmniLight3D 0개 유지 & 아레나·VFX·각성 풀링 및 WebGL2 워밍업",
          "오브젝트 누수 0건(obj_delta=0) 회귀 가드 테스트 통과"
        ],
        "owned_files": [
          "tests/verify_performance.gd",
          "project.godot"
        ],
        "speech_bubble": "라이트 1개만 몰래 늘려도 경고등 켭니다. 6.8ms 방어선 사수!",
        "desk_coord": {
          "x": 398,
          "y": 576,
          "w": 172,
          "h": 104,
          "layout": "compact",
          "shirt": "#475569"
        }
      },
      {
        "id": "9",
        "number": "09",
        "name": "UI·로비·QA·웹배포",
        "full_title": "9. UI·로비·QA·웹배포",
        "wing": "PUBLISHING & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "HUD · 9 QA · WEBGL2",
        "status": "working",
        "current_task": "Wave 2 변경분 포함 9종 헤드리스 QA 최종 점검 및 GitHub Pages 3타겟 웹 배포 준비",
        "recent_deliverables": [
          "60화면 UI 레이아웃 무충돌 검증 & 3D 포디움 로비/대기방/마이룸",
          "무VPN 4자리 방코드 WebSocket 릴레이(wss://emped-relay.onrender.com)",
          "Godot WebGL2 Export 및 GitHub Pages 3사이트 동시 배포 파이프라인"
        ],
        "owned_files": [
          "scripts/ui.gd",
          "scripts/ui_shonen_theme.gd",
          "scripts/main.gd",
          "tests/test_ui_layout.gd"
        ],
        "speech_bubble": "9종 QA 전부 초록불 찍어야 오늘 배포 버튼 누릅니다!",
        "desk_coord": {
          "x": 836,
          "y": 72,
          "w": 278,
          "h": 88,
          "layout": "wide",
          "shirt": "#E5392D"
        }
      },
      {
        "id": "12",
        "number": "12",
        "name": "홍보·커뮤니티·바이럴팀",
        "full_title": "12. 홍보·커뮤니티·바이럴팀",
        "wing": "PUBLISHING & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "DEVLOG & 2P REELS",
        "status": "working",
        "current_task": "겟콤카·로사 타임게이트 개발일지 1~3화 검수 및 공동창업자 2인 얼굴공개 릴스 콘티 제작",
        "recent_deliverables": [
          "겟콤카·로사카페 약관 준수 무링크 진정성 개발일지 1~3화 초안",
          "상단 2인 실사 티키타카 + 하단 60fps 플레이 분할 릴스 포맷 설계",
          "오리지널 IP 안전 선별 가이드 및 초기 테스터 피드백 루프 구축"
        ],
        "owned_files": [
          "docs/marketing/COMMUNITY_PR_PLAYBOOK.md",
          "docs/marketing/DEVLOG_EPISODES_DRAFT.md"
        ],
        "speech_bubble": "형님들 이모지 빼고 'ㅋㅋ' 써야 진짜 겟콤카 글로 읽혀요!",
        "desk_coord": {
          "x": 836,
          "y": 176,
          "w": 278,
          "h": 88,
          "layout": "wide",
          "shirt": "#2563EB"
        }
      },
      {
        "id": "13",
        "number": "13",
        "name": "브레인스토밍·아이디어실",
        "full_title": "13. 브레인스토밍·아이디어실",
        "wing": "PUBLISHING & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "ORIGINAL IP INCUBATOR",
        "status": "working",
        "current_task": "단일 용병 체제 오리지널 IP 신캐(사채업자·데드라인 메이지 등) 10종 기믹 인큐베이팅",
        "recent_deliverables": [
          "Sprint 40 카톡 브레인스토밍 5대 코어 결정 PRM-S40 승격 아카이브",
          "FUN·VIRAL·COST·IP 4축 평가 게이트 및 오리지널 시드 10종 설계",
          "유저 댓글 참여형 48시간 병맛 용병 제작 이벤트 포맷 기획"
        ],
        "owned_files": [
          "docs/IDEA_INBOX_AND_BRAINSTORM.md",
          "docs/character_bible/04_FUN_IDEAS_BACKLOG.md"
        ],
        "speech_bubble": "서류가방에 [압류] 딱지 붙이고 이자 넉백 터뜨리면 개웃길 듯요.",
        "desk_coord": {
          "x": 836,
          "y": 280,
          "w": 278,
          "h": 88,
          "layout": "wide",
          "shirt": "#F59E0B"
        }
      },
      {
        "id": "14",
        "number": "14",
        "name": "홈페이지·오피스 대시보드팀",
        "full_title": "14. 홈페이지·오피스 대시보드팀",
        "wing": "PUBLISHING & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "EDITORIAL WEB & FLOORPLAN",
        "status": "working",
        "current_task": "AI 티 0% 에디토리얼 공식 홈페이지 & 실시간 15석 스튜디오 오피스 배치도 구축",
        "recent_deliverables": [
          "studio_status.json 기반 5구역·15석 인터랙티브 SVG 평면도 설계",
          "Forward+ & WebGL2 GPU 실사 5종 1280px 경량 콘택트 시트 구축",
          "Godot .gdignore 격리 및 GitHub Pages 루트 즉시 플레이 CTA 연동"
        ],
        "owned_files": [
          "site/index.html",
          "site/styles.css",
          "site/app.js",
          "site/data/studio_status.json"
        ],
        "speech_bubble": "보라색 그라데이션 넣으면 바로 시말서 씁니다. 에디토리얼 종이 질감!",
        "desk_coord": {
          "x": 836,
          "y": 384,
          "w": 278,
          "h": 88,
          "layout": "wide",
          "shirt": "#14151A"
        }
      }
    ]
  };

  let studioData = null;
  let activeFilter = 'all';
  let selectedDeskId = '0';
  let lightboxIndex = 0;

  function el(tag, attrs = {}, text = '') {
    const node = document.createElementNS(SVG_NS, tag);
    for (const [key, val] of Object.entries(attrs)) {
      node.setAttribute(key, String(val));
    }
    if (text) {
      node.textContent = text;
    }
    return node;
  }

  function resolvePlayLinks(data) {
    const fallbackUrl = data.fallback_play_url || 'https://emped-team.github.io/emped/';
    let targetHref = data.live_play_url || '../';
    let openNewTab = false;

    const isFileProtocol = window.location.protocol === 'file:';
    const isLocalHost = window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1';
    const servedStandaloneFromSite = isLocalHost && !window.location.pathname.includes('/site/');

    if (isFileProtocol || servedStandaloneFromSite) {
      targetHref = fallbackUrl;
      openNewTab = true;
    }

    document.querySelectorAll('a.play-cta').forEach((anchor) => {
      anchor.setAttribute('href', targetHref);
      if (openNewTab) {
        anchor.setAttribute('target', '_blank');
        anchor.setAttribute('rel', 'noopener');
      }
    });
  }

  function hydrateMeta(data) {
    const navSprint = document.getElementById('nav-sprint-tag');
    const heroUpdated = document.getElementById('hero-updated-at');
    const statSprint = document.getElementById('stat-sprint');
    const statQa = document.getElementById('stat-qa');
    const statPerf = document.getElementById('stat-perf');
    const statDesks = document.getElementById('stat-desks');

    if (navSprint) navSprint.textContent = `${data.sprint.toUpperCase()} · 14-DIV`;
    if (heroUpdated) heroUpdated.textContent = `UPDATED: ${data.updated_at}`;
    if (statSprint) statSprint.textContent = data.sprint;
    if (statQa) statQa.textContent = data.qa_status;
    if (statPerf) statPerf.textContent = data.perf_ms;
    if (statDesks) statDesks.textContent = `${data.desks.length} / ${data.desks.length} ONLINE`;

    const counts = { all: data.desks.length, working: 0, shipped: 0, standby: 0 };
    data.desks.forEach((d) => {
      if (counts[d.status] !== undefined) counts[d.status] += 1;
    });

    const mapIds = [
      ['count-working', counts.working],
      ['count-shipped', counts.shipped],
      ['count-standby', counts.standby],
      ['pill-all', counts.all],
      ['pill-working', counts.working],
      ['pill-shipped', counts.shipped],
      ['pill-standby', counts.standby]
    ];
    mapIds.forEach(([id, value]) => {
      const node = document.getElementById(id);
      if (node) node.textContent = String(value);
    });

    const footerRepo = document.getElementById('footer-repo-link');
    if (footerRepo && data.repo_url) {
      footerRepo.href = data.repo_url;
    }
  }

  function buildSvgDefs(svg) {
    const defs = el('defs');
    const pattern = el('pattern', {
      id: 'cad-dot-grid',
      width: 20,
      height: 20,
      patternUnits: 'userSpaceOnUse'
    });
    pattern.appendChild(el('circle', { cx: 10, cy: 10, r: 1, fill: '#202432' }));
    defs.appendChild(pattern);
    svg.appendChild(defs);
  }

  function renderStudioProps(svg, data) {
    const propsLayer = el('g', { class: 'studio-props', 'aria-hidden': 'true' });

    // Corridors & Architectural Doorway Arcs
    const corridors = el('g', { stroke: '#232837', 'stroke-width': 1, fill: 'none' });
    // Corridor dashed centerlines
    corridors.appendChild(el('line', { x1: 364, y1: 32, x2: 364, y2: 730, 'stroke-dasharray': '5 6' }));
    corridors.appendChild(el('line', { x1: 796, y1: 32, x2: 796, y2: 730, 'stroke-dasharray': '5 6' }));
    corridors.appendChild(el('line', { x1: 32, y1: 242, x2: 346, y2: 242, 'stroke-dasharray': '5 6' }));
    corridors.appendChild(el('line', { x1: 386, y1: 382, x2: 774, y2: 382, 'stroke-dasharray': '5 6' }));
    propsLayer.appendChild(corridors);

    // Door openings & swing arcs (CAD style)
    const doors = [
      // Zone 01 east door into vertical corridor
      { x1: 350, y1: 112, x2: 350, y2: 148, arc: 'M 350 112 A 36 36 0 0 1 314 148', lx1: 350, ly1: 112, lx2: 314, ly2: 112 },
      // Zone 02 east door
      { x1: 350, y1: 350, x2: 350, y2: 386, arc: 'M 350 350 A 36 36 0 0 1 314 386', lx1: 350, ly1: 350, lx2: 314, ly2: 350 },
      // Zone 03 west door
      { x1: 378, y1: 140, x2: 378, y2: 176, arc: 'M 378 140 A 36 36 0 0 0 414 176', lx1: 378, ly1: 140, lx2: 414, ly2: 140 },
      // Zone 04 west door
      { x1: 378, y1: 500, x2: 378, y2: 536, arc: 'M 378 500 A 36 36 0 0 0 414 536', lx1: 378, ly1: 500, lx2: 414, ly2: 500 },
      // Zone 05 west door
      { x1: 810, y1: 190, x2: 810, y2: 226, arc: 'M 810 190 A 36 36 0 0 0 846 226', lx1: 810, ly1: 190, lx2: 846, ly2: 190 }
    ];
    doors.forEach((d) => {
      propsLayer.appendChild(el('line', { x1: d.x1, y1: d.y1, x2: d.x2, y2: d.y2, stroke: '#0D0F14', 'stroke-width': 4 }));
      propsLayer.appendChild(el('path', { d: d.arc, fill: 'none', stroke: '#475569', 'stroke-width': 1, 'stroke-dasharray': '3 3' }));
      propsLayer.appendChild(el('line', { x1: d.lx1, y1: d.ly1, x2: d.lx2, y2: d.ly2, stroke: '#64748B', 'stroke-width': 1.5 }));
    });

    // Helper: Studio Plant (top-down leaves)
    const addPlant = (cx, cy, scale = 1) => {
      const g = el('g', { transform: `translate(${cx}, ${cy}) scale(${scale})` });
      g.appendChild(el('circle', { cx: 0, cy: 0, r: 12, fill: '#1B222C', stroke: '#334155', 'stroke-width': 1 }));
      const angles = [0, 60, 120, 180, 240, 300];
      angles.forEach((deg, idx) => {
        const rad = (deg * Math.PI) / 180;
        const lx = Math.cos(rad) * 8;
        const ly = Math.sin(rad) * 8;
        g.appendChild(el('ellipse', {
          cx: lx, cy: ly, rx: 6.5, ry: 3.5,
          fill: idx % 2 === 0 ? '#15803D' : '#16A34A',
          opacity: 0.9,
          transform: `rotate(${deg} ${lx} ${ly})`
        }));
      });
      g.appendChild(el('circle', { cx: 0, cy: 0, r: 3.5, fill: '#22C55E' }));
      propsLayer.appendChild(g);
    };

    // ZONE 01: Relay Monitor Wallboard + Plant (x: 248..336, y: 76..204)
    const z1Board = el('g');
    z1Board.appendChild(el('rect', { x: 242, y: 74, width: 96, height: 88, rx: 3, fill: '#111520', stroke: '#3D4B6A', 'stroke-width': 1.4 }));
    z1Board.appendChild(el('rect', { x: 247, y: 79, width: 86, height: 17, fill: '#1D4ED8', opacity: 0.95 }));
    z1Board.appendChild(el('text', { x: 290, y: 91, 'text-anchor': 'middle', fill: '#FFFFFF', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, 'RELAY BOARD'));
    z1Board.appendChild(el('text', { x: 252, y: 113, fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 600 }, `QA: ${data.qa_status}`));
    z1Board.appendChild(el('text', { x: 252, y: 131, fill: '#4ADE80', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 700 }, 'FPS: 6.8ms'));
    z1Board.appendChild(el('text', { x: 252, y: 149, fill: '#FCA5A5', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 700 }, 'SEATS: 15'));
    propsLayer.appendChild(z1Board);
    addPlant(314, 188, 0.95);

    // ZONE 02 Bottom Props (y: 634..724): Fight Stick Bench + Frame Whiteboard
    const z2Props = el('g');
    // Fight Stick Test Bench
    z2Props.appendChild(el('rect', { x: 42, y: 636, width: 136, height: 82, rx: 3, fill: '#171C28', stroke: '#3D4863', 'stroke-width': 1.3 }));
    z2Props.appendChild(el('text', { x: 110, y: 654, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, 'ARCADE TEST RIG'));
    // Two stick boxes
    [56, 118].forEach((bx) => {
      z2Props.appendChild(el('rect', { x: bx, y: 664, width: 46, height: 36, rx: 2, fill: '#0E1017', stroke: '#475569' }));
      z2Props.appendChild(el('circle', { cx: bx + 13, cy: 682, r: 5.2, fill: '#E5392D' }));
      z2Props.appendChild(el('circle', { cx: bx + 28, cy: 676, r: 2.5, fill: '#3B82F6' }));
      z2Props.appendChild(el('circle', { cx: bx + 36, cy: 676, r: 2.5, fill: '#22C55E' }));
      z2Props.appendChild(el('circle', { cx: bx + 28, cy: 686, r: 2.5, fill: '#F59E0B' }));
      z2Props.appendChild(el('circle', { cx: bx + 36, cy: 686, r: 2.5, fill: '#F8FAFC' }));
    });
    // Frame-Data Whiteboard
    z2Props.appendChild(el('rect', { x: 188, y: 636, width: 140, height: 82, rx: 3, fill: '#1D2333', stroke: '#4E5C7A', 'stroke-width': 1.3 }));
    z2Props.appendChild(el('text', { x: 198, y: 655, fill: '#93C5FD', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, 'FRAME / IPS SPEC'));
    z2Props.appendChild(el('text', { x: 198, y: 674, fill: '#F1F5F9', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8 }, 'HP 100 · SPD 5.5'));
    z2Props.appendChild(el('text', { x: 198, y: 691, fill: '#F1F5F9', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8 }, 'IPS: 5-HIT → KD'));
    z2Props.appendChild(el('text', { x: 198, y: 708, fill: '#4ADE80', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 700 }, 'WATCHDOG: ARMED'));
    propsLayer.appendChild(z2Props);

    // ZONE 03 Bottom Strip (y: 316..360): 3D Turntable + Palette Swatches + Plant
    const z3Props = el('g');
    // Turntable
    z3Props.appendChild(el('rect', { x: 396, y: 316, width: 152, height: 42, rx: 3, fill: '#171C28', stroke: '#3D4863' }));
    z3Props.appendChild(el('circle', { cx: 418, cy: 337, r: 12, fill: '#0F131D', stroke: '#3B82F6', 'stroke-width': 1.4 }));
    z3Props.appendChild(el('circle', { cx: 418, cy: 337, r: 5, fill: '#60A5FA', opacity: 0.85 }));
    z3Props.appendChild(el('text', { x: 438, y: 333, fill: '#FFFFFF', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, '3D TURNTABLE'));
    z3Props.appendChild(el('text', { x: 438, y: 349, fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.5 }, '53-BONE / 89-CLIP'));
    // Palette rail
    z3Props.appendChild(el('rect', { x: 558, y: 316, width: 162, height: 42, rx: 3, fill: '#171C28', stroke: '#3D4863' }));
    z3Props.appendChild(el('text', { x: 568, y: 332, fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.5, 'font-weight': 700 }, 'CEL-SHADE PALETTE'));
    ['#F5F3EE', '#E5392D', '#1D4ED8', '#F59E0B', '#22C55E', '#14151A'].forEach((hex, idx) => {
      z3Props.appendChild(el('rect', { x: 568 + idx * 23, y: 340, width: 17, height: 11, rx: 1, fill: hex, stroke: '#475569', 'stroke-width': 0.9 }));
    });
    propsLayer.appendChild(z3Props);
    addPlant(748, 337, 1.0);

    // ZONE 04 Bottom-Right Bay (x: 590..762, y: 576..680): Server Rack & Telemetry Bay
    const z4Rack = el('g');
    z4Rack.appendChild(el('rect', { x: 590, y: 576, width: 172, height: 104, rx: 3, fill: '#121621', stroke: '#3D4863', 'stroke-width': 1.5 }));
    z4Rack.appendChild(el('text', { x: 602, y: 597, fill: '#93C5FD', 'font-family': 'JetBrains Mono, monospace', 'font-size': 11, 'font-weight': 700 }, 'SERVER & PERF BAY'));
    [0, 1, 2].forEach((rIdx) => {
      const ry = 609 + rIdx * 22;
      z4Rack.appendChild(el('rect', { x: 602, y: ry, width: 148, height: 16, rx: 2, fill: '#1B2130', stroke: '#3D4863' }));
      z4Rack.appendChild(el('circle', {
        cx: 612, cy: ry + 8, r: 2.8,
        fill: rIdx === 1 ? '#3B82F6' : '#22C55E',
        class: rIdx % 2 === 0 ? 'server-blink-a' : 'server-blink-b'
      }));
      z4Rack.appendChild(el('circle', { cx: 622, cy: ry + 8, r: 2.8, fill: '#22C55E' }));
      z4Rack.appendChild(el('rect', { x: 634, y: ry + 5.5, width: 58, height: 5, rx: 1, fill: '#2E384E' }));
      z4Rack.appendChild(el('text', { x: 744, y: ry + 11.5, 'text-anchor': 'end', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.5, 'font-weight': 700 }, ['WEBGL2', '6.8MS', '0 LEAK'][rIdx]));
    });
    z4Rack.appendChild(el('text', { x: 580, y: 717, 'text-anchor': 'middle', fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 600 }, 'ARENA +40% · OMNI: 0 · 25 SHADERS OK'));
    propsLayer.appendChild(z4Rack);

    // ZONE 05 Lounge Area (y: 492..724): Brainstorm Table + Coffee Machine + Whiteboard + Plants
    const z5Lounge = el('g');
    // Brainstorm Round Table
    z5Lounge.appendChild(el('rect', { x: 836, y: 492, width: 142, height: 136, rx: 3, fill: '#161B26', stroke: '#364057' }));
    z5Lounge.appendChild(el('text', { x: 907, y: 511, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 700 }, 'IDEA TABLE'));
    // 4 Stools
    [[907, 529], [907, 609], [866, 569], [948, 569]].forEach(([sx, sy]) => {
      z5Lounge.appendChild(el('circle', { cx: sx, cy: sy, r: 9, fill: '#262D40', stroke: '#52607D' }));
    });
    // Round table surface
    z5Lounge.appendChild(el('circle', { cx: 907, cy: 569, r: 27, fill: '#2E2622', stroke: '#7B695B', 'stroke-width': 1.5 }));
    // Sticky notes on table
    z5Lounge.appendChild(el('rect', { x: 893, y: 557, width: 10, height: 10, fill: '#F59E0B', transform: 'rotate(-8 898 562)' }));
    z5Lounge.appendChild(el('rect', { x: 909, y: 560, width: 10, height: 10, fill: '#E5392D', transform: 'rotate(10 914 565)' }));
    z5Lounge.appendChild(el('rect', { x: 899, y: 573, width: 10, height: 10, fill: '#3B82F6', transform: 'rotate(4 904 578)' }));

    // Espresso Coffee Bar
    z5Lounge.appendChild(el('rect', { x: 990, y: 492, width: 124, height: 136, rx: 3, fill: '#161B26', stroke: '#364057' }));
    z5Lounge.appendChild(el('text', { x: 1052, y: 511, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 700 }, 'ESPRESSO BAR'));
    // Countertop & coffee machine
    z5Lounge.appendChild(el('rect', { x: 1004, y: 526, width: 96, height: 40, rx: 2, fill: '#232837', stroke: '#52607D' }));
    z5Lounge.appendChild(el('rect', { x: 1014, y: 533, width: 42, height: 26, rx: 2, fill: '#11131A', stroke: '#E5392D', 'stroke-width': 1.2 }));
    z5Lounge.appendChild(el('circle', { cx: 1047, cy: 540, r: 2.8, fill: '#22C55E' }));
    // 2 Mugs
    z5Lounge.appendChild(el('circle', { cx: 1072, cy: 546, r: 6, fill: '#F5F3EE' }));
    z5Lounge.appendChild(el('circle', { cx: 1088, cy: 546, r: 6, fill: '#E5392D' }));
    z5Lounge.appendChild(el('text', { x: 1052, y: 597, 'text-anchor': 'middle', fill: '#F1F5F9', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, '2-DEV FUEL'));
    z5Lounge.appendChild(el('text', { x: 1052, y: 614, 'text-anchor': 'middle', fill: '#94A3B8', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.2 }, 'NO CRUNCH SLEEP'));

    // Lounge Bottom Whiteboard & Plants
    z5Lounge.appendChild(el('rect', { x: 874, y: 642, width: 202, height: 78, rx: 3, fill: '#1D2333', stroke: '#52607D', 'stroke-width': 1.4 }));
    z5Lounge.appendChild(el('text', { x: 975, y: 663, 'text-anchor': 'middle', fill: '#FCA5A5', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 700 }, 'WHITEBOARD // ROADMAP'));
    z5Lounge.appendChild(el('text', { x: 975, y: 684, 'text-anchor': 'middle', fill: '#FFFFFF', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.2, 'font-weight': 700 }, 'SINGLE MERCENARY 4-DECK'));
    z5Lounge.appendChild(el('text', { x: 975, y: 703, 'text-anchor': 'middle', fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8 }, '100% ORIGINAL IP · 2P REELS'));
    propsLayer.appendChild(z5Lounge);

    addPlant(850, 682, 1.0);
    addPlant(1100, 682, 1.0);

    svg.appendChild(propsLayer);
  }

  const ROAMING_STAFF_CONFIG = [
    {
      deskId: '0',
      label: '#00 총괄',
      shirt: '#E5392D',
      speed: 44,
      route: [
        { x: 364, y: 130, pause: 1.8, act: '지휘 체크' },
        { x: 364, y: 368, pause: 2.0, act: '전투 검수' },
        { x: 580, y: 382, pause: 1.6, act: '빌드 합류' },
        { x: 796, y: 382, pause: 0.4, act: '' },
        { x: 796, y: 208, pause: 2.0, act: '배포 릴레이' },
        { x: 796, y: 540, pause: 2.2, act: '회의 브리핑' },
        { x: 796, y: 382, pause: 0.3, act: '' },
        { x: 364, y: 382, pause: 0.3, act: '' }
      ]
    },
    {
      deskId: '12',
      label: '#12 홍보',
      shirt: '#0EA5E9',
      speed: 40,
      route: [
        { x: 796, y: 208, pause: 1.4, act: '겟콤카 동향' },
        { x: 796, y: 382, pause: 0.3, act: '' },
        { x: 470, y: 382, pause: 2.3, act: '스샷 수집' },
        { x: 796, y: 382, pause: 0.3, act: '' },
        { x: 796, y: 560, pause: 0.3, act: '' },
        { x: 1040, y: 575, pause: 2.5, act: '에스프레소' },
        { x: 796, y: 560, pause: 0.3, act: '' }
      ]
    },
    {
      deskId: '13',
      label: '#13 아이디어',
      shirt: '#F59E0B',
      speed: 38,
      route: [
        { x: 907, y: 618, pause: 2.4, act: '카톡 브레인' },
        { x: 975, y: 636, pause: 2.2, act: '로드맵 메모' },
        { x: 1052, y: 580, pause: 1.9, act: '커피 수혈' },
        { x: 796, y: 560, pause: 0.4, act: '' },
        { x: 796, y: 382, pause: 0.3, act: '' },
        { x: 364, y: 382, pause: 2.0, act: '용병 아이디어' },
        { x: 796, y: 382, pause: 0.3, act: '' },
        { x: 796, y: 560, pause: 0.3, act: '' }
      ]
    },
    {
      deskId: '8',
      label: '#08 최적화',
      shirt: '#10B981',
      speed: 42,
      route: [
        { x: 580, y: 700, pause: 2.4, act: '60fps 점검' },
        { x: 364, y: 690, pause: 0.3, act: '' },
        { x: 364, y: 518, pause: 1.8, act: '서버 체크' },
        { x: 364, y: 382, pause: 0.3, act: '' },
        { x: 364, y: 242, pause: 0.3, act: '' },
        { x: 185, y: 242, pause: 2.2, act: '프레임 측정' },
        { x: 364, y: 242, pause: 0.3, act: '' },
        { x: 364, y: 690, pause: 0.3, act: '' }
      ]
    },
    {
      deskId: '3',
      label: '#03 보상',
      shirt: '#3B82F6',
      speed: 36,
      route: [
        { x: 796, y: 520, pause: 1.8, act: '강화 밸런스' },
        { x: 796, y: 640, pause: 0.3, act: '' },
        { x: 907, y: 632, pause: 2.5, act: '보상 회의' },
        { x: 1050, y: 582, pause: 2.2, act: '커피 브레이크' },
        { x: 796, y: 560, pause: 0.3, act: '' },
        { x: 796, y: 382, pause: 1.6, act: '시트 확인' }
      ]
    }
  ];

  const ROAMING_DESK_IDS = new Set(ROAMING_STAFF_CONFIG.map((r) => r.deskId));
  let roamingRafId = null;

  function renderAvatarAndDeskRig(group, cx, cy, desk, compact) {
    const shirt = (desk.desk_coord && desk.desk_coord.shirt) || '#3B82F6';
    const isWorking = desk.status === 'working';
    const isShipped = desk.status === 'shipped';
    const isAwayRoaming = ROAMING_DESK_IDS.has(String(desk.id));

    // Mini Desk Workstation Sub-group
    const rig = el('g', { transform: `translate(${cx}, ${cy})`, 'aria-hidden': 'true' });

    // Monitor screen (top)
    rig.appendChild(el('rect', { x: -24, y: -18, width: 48, height: 14, rx: 2, fill: '#0A0D14', stroke: '#52607D', 'stroke-width': 1.1 }));
    // Monitor tiny graphic lines
    rig.appendChild(el('line', { x1: -18, y1: -13, x2: 4, y2: -13, stroke: isWorking ? '#22C55E' : '#3B82F6', 'stroke-width': 1.8 }));
    rig.appendChild(el('line', { x1: -18, y1: -9, x2: 14, y2: -9, stroke: '#64748B', 'stroke-width': 1.3 }));

    // Keyboard
    rig.appendChild(el('rect', { x: -16, y: 0, width: 32, height: 6, rx: 1, fill: '#2A3142', stroke: '#475569', 'stroke-width': 0.8 }));

    // Chair back behind developer
    rig.appendChild(el('rect', { x: -12, y: 18, width: 24, height: 6, rx: 3, fill: '#11131A', stroke: '#475569', 'stroke-width': 1 }));

    if (isAwayRoaming) {
      // Empty swivel chair cushion (staff is currently walking around the office!)
      rig.appendChild(el('rect', { x: -10, y: 10, width: 20, height: 9, rx: 4, fill: '#1D2332', stroke: '#3D4863', 'stroke-width': 1, 'stroke-dasharray': '2 2' }));
    } else {
      // Developer shoulders
      rig.appendChild(el('rect', { x: -13, y: 9, width: 26, height: 11, rx: 5, fill: shirt, stroke: '#0D0F14', 'stroke-width': 1 }));

      // Left & Right typing hands
      rig.appendChild(el('circle', { cx: -7, cy: 6, r: 2.5, fill: '#F3D2B3', class: 'hand-left' }));
      rig.appendChild(el('circle', { cx: 7, cy: 6, r: 2.5, fill: '#F3D2B3', class: 'hand-right' }));

      // Head
      rig.appendChild(el('circle', { cx: 0, cy: 13, r: 6.2, fill: '#F3D2B3', stroke: '#0D0F14', 'stroke-width': 1 }));
      // Hair cap
      rig.appendChild(el('path', { d: 'M -6.2 13 A 6.2 6.2 0 0 1 6.2 13 L 6.2 10 Q 0 7 -6.2 10 Z', fill: '#14151A' }));
    }

    // Tiny coffee mug or shipped badge on desk side
    if (isShipped) {
      rig.appendChild(el('circle', { cx: 22, cy: 1, r: 4.5, fill: '#1D4ED8' }));
      rig.appendChild(el('path', { d: 'M 19.8 1 L 21.3 2.5 L 24.4 -0.8', fill: 'none', stroke: '#FFFFFF', 'stroke-width': 1.3, 'stroke-linecap': 'round' }));
    } else if (!compact) {
      rig.appendChild(el('circle', { cx: 23, cy: 2, r: 3.5, fill: '#F5F3EE' }));
    }

    group.appendChild(rig);
  }

  function renderDeskNode(svg, desk) {
    const { x, y, w, h, layout } = desk.desk_coord;
    const meta = STATUS_META[desk.status] || STATUS_META.standby;
    const isWorking = desk.status === 'working';

    const g = el('g', {
      class: 'desk-node',
      'data-id': desk.id,
      'data-status': desk.status,
      role: 'button',
      tabindex: '0',
      'aria-label': `${desk.full_title}, 구역 ${desk.wing}, 상태 ${meta.kr}`
    });

    // Outer desk frame
    g.appendChild(el('rect', {
      class: 'desk-shell',
      x, y, width: w, height: h, rx: 4
    }));

    if (layout === 'wide') {
      // Wide Horizontal Desk (278 x 88~92)
      renderAvatarAndDeskRig(g, x + 42, y + h / 2 - 2, desk, false);

      // Divider
      g.appendChild(el('line', {
        x1: x + 78, y1: y + 10, x2: x + 78, y2: y + h - 10,
        stroke: '#364057', 'stroke-width': 1.2
      }));

      // Top line: #number + LED + Status text
      g.appendChild(el('text', { class: 'desk-num', x: x + 88, y: y + 24 }, `#${desk.number}`));

      const ledX = x + w - 82;
      const ledY = y + 19;
      if (isWorking) {
        g.appendChild(el('circle', {
          class: 'led-pulse-ring',
          cx: ledX, cy: ledY, r: 4.2, fill: meta.color
        }));
      }
      g.appendChild(el('circle', { cx: ledX, cy: ledY, r: 4, fill: meta.color }));
      g.appendChild(el('text', {
        class: 'desk-status-txt',
        x: ledX + 8, y: y + 23,
        fill: meta.color
      }, meta.label));

      // Department Name (bigger, crisper white!)
      g.appendChild(el('text', {
        class: 'desk-name',
        x: x + 88, y: y + 51
      }, desk.name));

      // Role Tag
      g.appendChild(el('text', {
        class: 'desk-role',
        x: x + 88, y: y + 73
      }, desk.role_tag));
    } else {
      // Compact Desk (172 x 104 or 196 x 128)
      g.appendChild(el('text', { class: 'desk-num', x: x + 11, y: y + 22 }, `#${desk.number}`));

      const ledX = x + w - 74;
      const ledY = y + 18;
      if (isWorking) {
        g.appendChild(el('circle', {
          class: 'led-pulse-ring',
          cx: ledX, cy: ledY, r: 4, fill: meta.color
        }));
      }
      g.appendChild(el('circle', { cx: ledX, cy: ledY, r: 3.8, fill: meta.color }));
      g.appendChild(el('text', {
        class: 'desk-status-txt',
        x: ledX + 7.5, y: y + 21.5,
        fill: meta.color
      }, meta.label));

      renderAvatarAndDeskRig(g, x + w / 2, y + h / 2 - 4, desk, true);

      // Department Name centered at bottom (bigger, pure white!)
      g.appendChild(el('text', {
        class: 'desk-name',
        x: x + w / 2, y: y + h - 11,
        'text-anchor': 'middle'
      }, desk.name));
    }

    // Event bindings
    g.addEventListener('click', () => selectDesk(desk.id));
    g.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter' || ev.key === ' ') {
        ev.preventDefault();
        selectDesk(desk.id);
      }
    });
    g.addEventListener('mouseenter', () => showSpeechBubble(desk, g));
    g.addEventListener('focus', () => showSpeechBubble(desk, g));
    g.addEventListener('mouseleave', hideSpeechBubble);
    g.addEventListener('blur', hideSpeechBubble);

    svg.appendChild(g);
  }

  function renderFloorplan(data) {
    const svg = document.getElementById('floorplan-svg');
    if (!svg) return;
    svg.innerHTML = '';

    buildSvgDefs(svg);

    // Architectural Blueprint Base
    svg.appendChild(el('rect', { x: 0, y: 0, width: 1160, height: 760, fill: '#0D0F14' }));
    svg.appendChild(el('rect', { x: 0, y: 0, width: 1160, height: 760, fill: 'url(#cad-dot-grid)' }));

    // Outer boundary frame
    svg.appendChild(el('rect', { x: 8, y: 8, width: 1144, height: 744, fill: 'none', stroke: '#232837', 'stroke-width': 1 }));

    // Render 5 Zone Rooms with bold Korean headers + compact English badges + top wing color bars
    const zoneAccents = {
      'ZONE 01': '#E5392D',
      'ZONE 02': '#3B82F6',
      'ZONE 03': '#F59E0B',
      'ZONE 04': '#10B981',
      'ZONE 05': '#06B6D4'
    };
    const zoneShortEn = {
      'ZONE 01': 'BRIDGE',
      'ZONE 02': 'COMBAT LAB',
      'ZONE 03': 'ART ATELIER',
      'ZONE 04': 'ENGINE ROOM',
      'ZONE 05': 'GROWTH LOUNGE'
    };
    const roomsLayer = el('g', { class: 'studio-zones' });
    data.zones.forEach((zone) => {
      const accent = zoneAccents[zone.code] || '#60A5FA';
      const shortEn = zoneShortEn[zone.code] || zone.name;
      const zGroup = el('g');
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: zone.h, rx: 3,
        fill: '#141822', stroke: '#46526E', 'stroke-width': 2
      }));
      // Zone Header Bar
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: 36, rx: 2,
        fill: '#1E2434', stroke: '#46526E', 'stroke-width': 1
      }));
      // Distinct 3.5px top architectural wing stripe
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: 3.5, rx: 1,
        fill: accent
      }));
      const zoneNum = zone.code.replace('ZONE ', '');
      // Accent number badge
      zGroup.appendChild(el('rect', {
        x: zone.x + 9, y: zone.y + 9, width: 26, height: 19, rx: 2,
        fill: accent
      }));
      zGroup.appendChild(el('text', {
        x: zone.x + 22, y: zone.y + 22.5,
        'text-anchor': 'middle',
        fill: '#FFFFFF',
        'font-family': 'JetBrains Mono, monospace',
        'font-size': 11,
        'font-weight': 700
      }, zoneNum));

      // Big, high-contrast Korean Zone Title
      zGroup.appendChild(el('text', {
        x: zone.x + 42, y: zone.y + 23.5,
        fill: '#FFFFFF',
        'font-family': 'Pretendard Variable, Pretendard, sans-serif',
        'font-size': 13.5,
        'font-weight': 800
      }, zone.kr_name));

      // Compact right English wing tag
      zGroup.appendChild(el('text', {
        x: zone.x + zone.w - 10, y: zone.y + 22.5,
        'text-anchor': 'end',
        fill: '#94A3B8',
        'font-family': 'JetBrains Mono, monospace',
        'font-size': 10,
        'font-weight': 700
      }, shortEn));

      roomsLayer.appendChild(zGroup);
    });
    svg.appendChild(roomsLayer);

    // Render Doors, Furniture, Server Rack, Espresso Bar, Plants
    renderStudioProps(svg, data);

    // Render all 15 Interactive Desks
    data.desks.forEach((desk) => renderDeskNode(svg, desk));

    // Render Living Roaming Studio Staff Walking Along Hallways & Visiting Rooms
    renderRoamingStaff(svg, data);
  }

  function renderRoamingStaff(svg, data) {
    if (roamingRafId) {
      cancelAnimationFrame(roamingRafId);
      roamingRafId = null;
    }

    const layer = el('g', { id: 'roaming-staff-layer', class: 'roaming-staff-layer' });
    const walkers = [];

    ROAMING_STAFF_CONFIG.forEach((cfg, idx) => {
      const desk = data.desks.find((d) => String(d.id) === String(cfg.deskId));
      if (!desk) return;

      const startPt = cfg.route[0];
      const g = el('g', {
        class: 'roamer-node',
        'data-id': desk.id,
        transform: `translate(${startPt.x}, ${startPt.y})`,
        role: 'button',
        tabindex: '0',
        'aria-label': `${desk.full_title} 스튜디오 순회 중`
      });

      // Soft ground shadow
      g.appendChild(el('ellipse', { cx: 0, cy: 13, rx: 10, ry: 4.5, fill: '#000000', opacity: 0.45 }));

      // Animated walking feet
      const footL = el('circle', { cx: -4, cy: 11, r: 2.7, fill: '#0F172A', stroke: '#64748B', 'stroke-width': 0.8 });
      const footR = el('circle', { cx: 4, cy: 11, r: 2.7, fill: '#0F172A', stroke: '#64748B', 'stroke-width': 0.8 });
      g.appendChild(footL);
      g.appendChild(footR);

      // Character body sub-group (for gentle walk bob)
      const body = el('g');
      // Torso hoodie
      body.appendChild(el('rect', { x: -8.5, y: -1, width: 17, height: 12, rx: 5, fill: cfg.shirt, stroke: '#0B0D14', 'stroke-width': 1.2 }));
      // Arms
      body.appendChild(el('circle', { cx: -9.5, cy: 4, r: 2.5, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 0.8 }));
      body.appendChild(el('circle', { cx: 9.5, cy: 4, r: 2.5, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 0.8 }));
      // Head
      body.appendChild(el('circle', { cx: 0, cy: -6.5, r: 6.8, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 1.1 }));
      // Hair
      body.appendChild(el('path', { d: 'M -6.8 -6.5 A 6.8 6.8 0 0 1 6.8 -6.5 L 6.8 -9.5 Q 0 -13 -6.8 -9.5 Z', fill: '#14151A' }));
      // Tiny eyes
      body.appendChild(el('circle', { cx: -2.2, cy: -5.5, r: 1, fill: '#14151A' }));
      body.appendChild(el('circle', { cx: 2.2, cy: -5.5, r: 1, fill: '#14151A' }));
      g.appendChild(body);

      // High-contrast floating name tag above head
      const tagW = cfg.label.length > 6 ? 78 : 66;
      const tagBg = el('rect', {
        class: 'roamer-tag-bg',
        x: -tagW / 2, y: -33, width: tagW, height: 17, rx: 3,
        fill: '#0B0E17', stroke: cfg.shirt, 'stroke-width': 1.3
      });
      g.appendChild(tagBg);
      g.appendChild(el('text', {
        class: 'roamer-tag-txt',
        x: 0, y: -21, 'text-anchor': 'middle'
      }, cfg.label));

      // Activity chip shown while paused at destination
      const actGroup = el('g', { opacity: 0 });
      actGroup.appendChild(el('rect', {
        x: -36, y: -51, width: 72, height: 15, rx: 2,
        fill: '#1E2434', stroke: '#F59E0B', 'stroke-width': 0.9
      }));
      const actTxt = el('text', {
        class: 'roamer-act-txt',
        x: 0, y: -40.5, 'text-anchor': 'middle'
      }, startPt.act || '');
      actGroup.appendChild(actTxt);
      g.appendChild(actGroup);

      g.addEventListener('click', () => selectDesk(desk.id));
      g.addEventListener('mouseenter', () => showSpeechBubble(desk, g));
      g.addEventListener('mouseleave', hideSpeechBubble);

      layer.appendChild(g);

      // Stagger initial positions along route so walkers spread naturally across the studio on first paint!
      const initSeg = idx % cfg.route.length;
      const pA = cfg.route[initSeg];
      const pB = cfg.route[(initSeg + 1) % cfg.route.length];
      const initT = 0.35;
      const startX = pA.x + (pB.x - pA.x) * initT;
      const startY = pA.y + (pB.y - pA.y) * initT;
      g.setAttribute('transform', `translate(${startX.toFixed(1)}, ${startY.toFixed(1)})`);

      walkers.push({
        cfg,
        g,
        body,
        footL,
        footR,
        actGroup,
        actTxt,
        segIdx: initSeg,
        x: startX,
        y: startY,
        pauseLeft: idx === 0 ? 0.6 : 0,
        phase: idx * 1.4
      });
    });

    svg.appendChild(layer);

    if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      return;
    }

    let lastTs = performance.now();
    const tick = (now) => {
      const dt = Math.min(0.05, Math.max(0.001, (now - lastTs) / 1000));
      lastTs = now;

      for (const w of walkers) {
        const route = w.cfg.route;
        const nextIdx = (w.segIdx + 1) % route.length;
        const target = route[nextIdx];

        if (w.pauseLeft > 0) {
          w.pauseLeft -= dt;
          w.body.setAttribute('transform', 'translate(0, 0)');
          w.footL.setAttribute('cy', '11');
          w.footR.setAttribute('cy', '11');
          const curAct = route[w.segIdx].act || '';
          if (curAct) {
            w.actTxt.textContent = curAct;
            w.actGroup.setAttribute('opacity', '0.96');
          } else {
            w.actGroup.setAttribute('opacity', '0');
          }
          continue;
        }

        w.actGroup.setAttribute('opacity', '0');
        const dx = target.x - w.x;
        const dy = target.y - w.y;
        const dist = Math.hypot(dx, dy);
        const step = w.cfg.speed * dt;

        if (dist <= step + 0.5) {
          w.x = target.x;
          w.y = target.y;
          w.segIdx = nextIdx;
          w.pauseLeft = target.pause || 0;
        } else {
          w.x += (dx / dist) * step;
          w.y += (dy / dist) * step;
          w.phase += dt * 11;
          const stride = Math.sin(w.phase);
          const bob = Math.abs(stride) * -1.8;
          w.body.setAttribute('transform', `translate(0, ${bob.toFixed(2)})`);
          w.footL.setAttribute('cy', (11 + stride * 2.4).toFixed(1));
          w.footR.setAttribute('cy', (11 - stride * 2.4).toFixed(1));
        }

        w.g.setAttribute('transform', `translate(${w.x.toFixed(1)}, ${w.y.toFixed(1)})`);
      }

      roamingRafId = requestAnimationFrame(tick);
    };

    roamingRafId = requestAnimationFrame(tick);
  }

  function showSpeechBubble(desk, svgGroup) {
    const popover = document.getElementById('speech-popover');
    const viewport = document.getElementById('floorplan-viewport');
    const deptNode = document.getElementById('speech-dept');
    const textNode = document.getElementById('speech-text');
    if (!popover || !viewport || !deptNode || !textNode) return;

    deptNode.textContent = `${desk.number}. ${desk.name}`;
    textNode.textContent = `“${desk.speech_bubble}”`;
    popover.hidden = false;
    popover.classList.remove('is-below');

    const vpRect = viewport.getBoundingClientRect();
    const deskRect = svgGroup.getBoundingClientRect();
    const popRect = popover.getBoundingClientRect();

    let left = deskRect.left - vpRect.left + viewport.scrollLeft + deskRect.width / 2 - popRect.width / 2;
    const minLeft = viewport.scrollLeft + 10;
    const maxLeft = viewport.scrollLeft + viewport.clientWidth - popRect.width - 10;
    left = Math.max(minLeft, Math.min(left, maxLeft));

    let top = deskRect.top - vpRect.top - popRect.height - 10;
    if (top < 8) {
      top = deskRect.bottom - vpRect.top + 10;
      popover.classList.add('is-below');
    }

    popover.style.left = `${Math.round(left)}px`;
    popover.style.top = `${Math.round(top)}px`;
  }

  function hideSpeechBubble() {
    const popover = document.getElementById('speech-popover');
    if (popover) popover.hidden = true;
  }

  function renderDeskPills(data) {
    const container = document.getElementById('desk-pills');
    if (!container) return;
    container.innerHTML = '';

    data.desks.forEach((desk) => {
      const meta = STATUS_META[desk.status] || STATUS_META.standby;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'desk-pill';
      btn.setAttribute('data-id', desk.id);
      btn.setAttribute('data-status', desk.status);
      btn.innerHTML = `
        <i class="led ${meta.ledClass}" aria-hidden="true"></i>
        <span class="desk-pill-num mono">#${desk.number}</span>
        <span class="desk-pill-name">${desk.name}</span>
      `;
      btn.addEventListener('click', () => selectDesk(desk.id));
      container.appendChild(btn);
    });
  }

  function updateInspector(desk) {
    if (!desk) return;
    const meta = STATUS_META[desk.status] || STATUS_META.standby;

    const setText = (id, text) => {
      const node = document.getElementById(id);
      if (node) node.textContent = text;
    };

    setText('insp-num', `#${desk.number}`);
    setText('insp-status-label', `${meta.label} · ${meta.kr}`);
    setText('insp-title', desk.full_title);
    setText('insp-wing', desk.wing);
    setText('insp-role', desk.role_tag);
    setText('insp-bubble', `“${desk.speech_bubble}”`);
    setText('insp-task', desk.current_task);

    const led = document.getElementById('insp-status-led');
    if (led) {
      led.className = `led ${meta.ledClass}`;
    }

    const delivList = document.getElementById('insp-deliverables');
    if (delivList) {
      delivList.innerHTML = '';
      (desk.recent_deliverables || []).forEach((item) => {
        const li = document.createElement('li');
        li.textContent = item;
        delivList.appendChild(li);
      });
    }

    const filesWrap = document.getElementById('insp-files');
    if (filesWrap) {
      filesWrap.innerHTML = '';
      (desk.owned_files || []).forEach((filePath) => {
        const span = document.createElement('span');
        span.className = 'insp-file-tag';
        span.textContent = filePath;
        filesWrap.appendChild(span);
      });
    }
  }

  function applySelectionAndFilter() {
    if (!studioData) return;

    document.querySelectorAll('.desk-node').forEach((node) => {
      const id = node.getAttribute('data-id');
      const status = node.getAttribute('data-status');
      const matches = activeFilter === 'all' || status === activeFilter;
      node.classList.toggle('is-selected', id === selectedDeskId);
      node.classList.toggle('is-dimmed', !matches);
    });

    document.querySelectorAll('.desk-pill').forEach((pill) => {
      const id = pill.getAttribute('data-id');
      const status = pill.getAttribute('data-status');
      const matches = activeFilter === 'all' || status === activeFilter;
      pill.classList.toggle('is-selected', id === selectedDeskId);
      pill.classList.toggle('is-dimmed', !matches);
    });

    const filterNote = document.getElementById('roster-filter-note');
    if (filterNote) {
      const visibleCount = studioData.desks.filter(
        (d) => activeFilter === 'all' || d.status === activeFilter
      ).length;
      const labelMap = {
        all: `SHOWING ALL ${visibleCount} SEATS`,
        working: `FILTER: WORKING (${visibleCount})`,
        shipped: `FILTER: SHIPPED (${visibleCount})`,
        standby: `FILTER: STANDBY (${visibleCount})`
      };
      filterNote.textContent = labelMap[activeFilter] || `SHOWING ${visibleCount}`;
    }
  }

  function selectDesk(id) {
    if (!studioData) return;
    const found = studioData.desks.find((d) => String(d.id) === String(id));
    if (!found) return;
    selectedDeskId = String(found.id);
    updateInspector(found);
    applySelectionAndFilter();
  }

  function setupFilterButtons() {
    const buttons = document.querySelectorAll('.filter-btn');
    buttons.forEach((btn) => {
      btn.addEventListener('click', () => {
        const filter = btn.getAttribute('data-filter') || 'all';
        activeFilter = filter;
        buttons.forEach((b) => {
          const active = b === btn;
          b.classList.toggle('is-active', active);
          b.setAttribute('aria-pressed', active ? 'true' : 'false');
        });

        // If current selected desk doesn't match filter, switch to first matching desk
        if (studioData && activeFilter !== 'all') {
          const current = studioData.desks.find((d) => d.id === selectedDeskId);
          if (!current || current.status !== activeFilter) {
            const firstMatch = studioData.desks.find((d) => d.status === activeFilter);
            if (firstMatch) selectedDeskId = firstMatch.id;
          }
          const sel = studioData.desks.find((d) => d.id === selectedDeskId);
          if (sel) updateInspector(sel);
        }

        applySelectionAndFilter();
      });
    });
  }

  function setupInspectorSteppers() {
    const prevBtn = document.getElementById('prev-desk-btn');
    const nextBtn = document.getElementById('next-desk-btn');
    const step = (delta) => {
      if (!studioData) return;
      const pool = activeFilter === 'all'
        ? studioData.desks
        : studioData.desks.filter((d) => d.status === activeFilter);
      if (!pool.length) return;
      const idx = pool.findIndex((d) => d.id === selectedDeskId);
      const nextIdx = idx < 0 ? 0 : (idx + delta + pool.length) % pool.length;
      selectDesk(pool[nextIdx].id);
    };
    if (prevBtn) prevBtn.addEventListener('click', () => step(-1));
    if (nextBtn) nextBtn.addEventListener('click', () => step(1));
  }

  function setupMobileMenu() {
    const btn = document.getElementById('mobile-menu-btn');
    const drawer = document.getElementById('mobile-drawer');
    if (!btn || !drawer) return;

    const toggle = (forceOpen) => {
      const open = typeof forceOpen === 'boolean' ? forceOpen : drawer.hidden;
      drawer.hidden = !open;
      btn.setAttribute('aria-expanded', open ? 'true' : 'false');
    };

    btn.addEventListener('click', () => toggle());
    drawer.querySelectorAll('a').forEach((a) => {
      a.addEventListener('click', () => toggle(false));
    });
  }

  function setupLightbox() {
    const modal = document.getElementById('lightbox');
    const img = document.getElementById('lightbox-img');
    const frameEl = document.getElementById('lightbox-frame');
    const titleEl = document.getElementById('lightbox-title');
    const descEl = document.getElementById('lightbox-desc');
    const prevBtn = document.getElementById('lightbox-prev');
    const nextBtn = document.getElementById('lightbox-next');

    if (!modal || !img) return;

    const renderFrame = (idx) => {
      lightboxIndex = (idx + GALLERY_FRAMES.length) % GALLERY_FRAMES.length;
      const item = GALLERY_FRAMES[lightboxIndex];
      img.src = item.src;
      img.alt = item.alt;
      if (frameEl) frameEl.textContent = item.frame;
      if (titleEl) titleEl.textContent = item.title;
      if (descEl) descEl.textContent = item.desc;
    };

    const open = (idx) => {
      renderFrame(idx);
      modal.hidden = false;
      document.body.style.overflow = 'hidden';
    };

    const close = () => {
      modal.hidden = true;
      document.body.style.overflow = '';
    };

    document.querySelectorAll('.contact-trigger').forEach((trigger) => {
      trigger.addEventListener('click', () => {
        const idx = Number(trigger.getAttribute('data-gallery-index') || 0);
        open(idx);
      });
    });

    document.querySelectorAll('[data-lightbox-close]').forEach((node) => {
      node.addEventListener('click', close);
    });

    if (prevBtn) prevBtn.addEventListener('click', () => renderFrame(lightboxIndex - 1));
    if (nextBtn) nextBtn.addEventListener('click', () => renderFrame(lightboxIndex + 1));

    document.addEventListener('keydown', (ev) => {
      if (modal.hidden) return;
      if (ev.key === 'Escape') close();
      if (ev.key === 'ArrowLeft') renderFrame(lightboxIndex - 1);
      if (ev.key === 'ArrowRight') renderFrame(lightboxIndex + 1);
    });
  }

  async function loadStudioData() {
    if (window.location.protocol === 'file:') {
      return FALLBACK_STUDIO_DATA;
    }
    try {
      const res = await fetch('./data/studio_status.json', { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      return await res.json();
    } catch (err) {
      console.warn('[EMPED] Falling back to embedded studio snapshot:', err);
      return FALLBACK_STUDIO_DATA;
    }
  }

  function setupScrollSpy() {
    const progressBar = document.getElementById('scroll-progress-bar');
    const navLinks = Array.from(document.querySelectorAll('.site-nav a[data-section]'));
    const targets = ['overview', 'office', 'gallery', 'changelog', 'controls']
      .map((id) => ({ id, el: document.getElementById(id) }))
      .filter((t) => t.el);

    const update = () => {
      const doc = document.documentElement;
      const scrollTop = window.scrollY || doc.scrollTop || 0;
      const maxScroll = Math.max(1, doc.scrollHeight - window.innerHeight);
      if (progressBar) {
        const pct = Math.min(100, Math.max(0, (scrollTop / maxScroll) * 100));
        progressBar.style.width = `${pct.toFixed(1)}%`;
      }
      let currentId = 'overview';
      const probeY = scrollTop + 140;
      for (const t of targets) {
        const rect = t.el.getBoundingClientRect();
        const topAbs = rect.top + scrollTop;
        if (topAbs <= probeY) {
          currentId = t.id;
        }
      }
      if (scrollTop + window.innerHeight >= doc.scrollHeight - 24) {
        currentId = 'controls';
      }
      navLinks.forEach((a) => {
        a.classList.toggle('is-current', a.getAttribute('data-section') === currentId);
      });
    };

    window.addEventListener('scroll', update, { passive: true });
    window.addEventListener('resize', update, { passive: true });
    update();
  }

  async function init() {
    setupMobileMenu();
    setupLightbox();
    setupFilterButtons();
    setupInspectorSteppers();
    setupScrollSpy();

    studioData = await loadStudioData();
    resolvePlayLinks(studioData);
    hydrateMeta(studioData);
    renderFloorplan(studioData);
    renderDeskPills(studioData);

    // Default active desk: #0 총괄디렉터
    selectDesk('0');
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
