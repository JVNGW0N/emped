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
    "sprint": "Sprint 41",
    "version": "v0.41.0-w5",
    "qa_status": "10/10 QA",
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
    "updated_at": "2026-12-02 12:55 KST",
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
        "kr_name": "퍼블리싱 · 영상 · 성장 라운지",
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
        "role_tag": "15-DIV WAVE RELAY",
        "status": "working",
        "current_task": "Sprint 41 Wave 4(LoL 4종·6대 VFX·60fps 캡처) 통합 및 Wave 5 실전 피드백 9건 · 10종 QA · 15부서 오피스 총괄",
        "recent_deliverables": [
          "15개 전문 부서(총 16석) 스튜디오 오케스트레이션 & Wave 4~5 파일 소유권 분리",
          "12:30·12:45 실전 플레이테스트 피드백 9건 즉시 Wave 5 승격 지휘",
          "10종 헤드리스 QA(verify_balance_metrics 포함) & WebGL2 3타겟 배포 총괄"
        ],
        "owned_files": [
          ".agents/rules/emped_studio_director.md",
          "docs/STUDIO_HANDOFF.md"
        ],
        "speech_bubble": "형광 빼고 손맛 살리고 15부서 릴스까지, Wave 5 한 번에 묶어 간다!",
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
        "role_tag": "COMBO · UKEMI · ZX",
        "status": "working",
        "current_task": "Wave 5 미끄덩 제거 · 3~4타 콤보 복원 · 초근접 미세 락온 · 낙법 0.6s 무적/회피/MP · ZX 선딜 & Z+XC 리턴 강화",
        "recent_deliverables": [
          "4인 용병 덱 F1~F4 히트-캔슬 태그 · Z 수동 3D 락온 · IPS 무콤 차단 구현",
          "Wave 5 관성 슬라이딩 제거, 3~4타 연타 손맛 & 초근접 미세 방향 보정 적용 중",
          "낙법 0.6s 무적+회피+MP 보너스 및 ZX 선딜 단축·Z+XC 필살 리턴 상향 중"
        ],
        "owned_files": [
          "scripts/fighter_base.gd",
          "scripts/player.gd",
          "scripts/projectile.gd",
          "scripts/rig/accessory_basic_moves.gd"
        ],
        "speech_bubble": "미끄덩 싹 잡고 초근접 미세 보정 넣으니까 3~4타 손맛이 확 살아납니다!",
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
        "role_tag": "ROLE & AUTO-BALANCE",
        "status": "working",
        "current_task": "원/중/근 역할군 정립 · 아오키지 빙결 상한/파쇄/면역 · 원피스 vs 나루토·롤 자동 수렴(verify_balance_metrics) 구축",
        "recent_deliverables": [
          "19종 용병 원거리·중거리·근거리 3대 역할군 및 니가와 타파 공격자 리워드 설계",
          "아오키지 빙결 지속/중첩 상한 + 피격 즉시 파쇄 해제 + 빙결 면역 룰 정립",
          "10번째 QA verify_balance_metrics.gd 진영/역할군 자동 수치 수렴 검증 추진"
        ],
        "owned_files": [
          "scripts/character_style_data.gd",
          "docs/COMBAT_BALANCE_AND_STABILITY_SPEC.md",
          "tests/verify_balance_metrics.gd"
        ],
        "speech_bubble": "원피스랑 나루토/롤 어느 쪽도 날먹 못 하게 매 버전 자동 숫자로 맞춥니다.",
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
        "current_task": "키난타 프리즈 P0 버그 근절(19종 1,425프레임 퍼즈 0에러) 완료 — Wave 5 회귀 테스트 대기",
        "recent_deliverables": [
          "19종 용병 1,425프레임 키난타 퍼즈 테스트(verify_key_mash_stability) 0에러 통과",
          "빈 _active_move ATTACK 루프 프리즈 수정, 히트스톱 0.24s 상한 & NaN 정규화",
          "BladeTrail3D 링버퍼 인덱스 클램프 및 투사체 이중히트 차단"
        ],
        "owned_files": [
          "scripts/fighter_base.gd",
          "scripts/vfx_blade_trail.gd",
          "tests/verify_combat.gd",
          "tests/verify_key_mash_stability.gd"
        ],
        "speech_bubble": "1,425프레임 키난타 퍼즈 0에러! Wave 5 신기능도 바로 퍼즈 돌립니다.",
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
        "role_tag": "LOL 4 REDESIGN & 512 FACE",
        "status": "shipped",
        "current_task": "Wave 4A LoL 4종(제드·리신·야스오·럭스) 512×512 SDF 얼굴 & 3D 투구/클로/견갑/지팡이 리디자인 완료",
        "recent_deliverables": [
          "제드 투구·클로, 야스오 견갑, 럭스 스태프 .glb 리모델링 & 블러 프린지 제거 512px 얼굴",
          "#03 성좌 중력 해머 vs #19 카이도우 분리 및 VRoid 외부 3D 파일럿 설계 완료",
          "53본 7,480 tris 유기체 바디 + 19종 얼굴 + 18종 3D 무기 + UAL2 89모션 통합"
        ],
        "owned_files": [
          "assets/models/base_fighter.glb",
          "assets/models/weapons/",
          "assets/textures/char/",
          "docs/ANIME_BRAWLER_POSE_AND_MODEL_STUDY.md"
        ],
        "speech_bubble": "제드 둥근 투구·럭스 뜬 티아라 싹 깎고 만화 눈 규격으로 다시 그렸습니다!",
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
        "role_tag": "NO NEON · 2F FLOOR",
        "status": "working",
        "current_task": "Wave 5 형광색 톤다운 · 전장/캐릭터 가시성 개선 & 천공/옥상 2층 플로어 상향 작업 중",
        "recent_deliverables": [
          "+40% 광활 아레나(천공 콜로세움·네온 옥상) 확장 및 2.5× 거대 보스전 레이아웃 완성",
          "Wave 5 과포화 형광 알베도·글로우 톤다운으로 WebGL2 눈부심·백화 해소 중",
          "2층 상단 플랫폼 높이·동선 상향으로 입체 고저차 공방 활성화"
        ],
        "owned_files": [
          "scripts/arena_builder.gd",
          "shaders/toon_character.gdshader",
          "shaders/arena_banner_wind.gdshader"
        ],
        "speech_bubble": "형광 빼고 2층 플로어 올리니까 캐릭터 실루엣이랑 점프 각이 딱 보입니다!",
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
        "role_tag": "6-ELEM VFX · 1:1 SYNC",
        "status": "shipped",
        "current_task": "Wave 4C 6대 속성 멀티레이어 VFX & 히트박스 1:1 정합(VFX_HITBOX_SYNC_SPEC) 납품 완료",
        "recent_deliverables": [
          "화염·패기번개·질풍·빙정·그림자사이버·무술충격 6대 속성 풀링 VFX 팩 구축",
          "FighterBase._get_move_hitbox_metrics 단일 기준과 검기·장판·빔 1:1 정밀 정합",
          "HDR 백화 상한 제어 + Catmull-Rom BladeTrail3D + 2프레임 임팩트 프레임"
        ],
        "owned_files": [
          "scripts/vfx_helper.gd",
          "scripts/camera_rig.gd",
          "shaders/vfx_slash.gdshader",
          "docs/VFX_HITBOX_SYNC_SPEC.md"
        ],
        "speech_bubble": "이제 칼빛 닿으면 진짜 맞고 안 닿으면 안 맞습니다. 1:1 자 대고 맞췄어요!",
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
        "role_tag": "S-CURVE · 19 ROSTER",
        "status": "shipped",
        "current_task": "Wave 4A 나루토/원피스식 비대칭 S-커브 스탠스 & LoL 4종 + 19종 용병·20종 각성 리깅 완료",
        "recent_deliverables": [
          "Tri-Axis Counter-Twist 비대칭 전투 스탠스 & 부츠 바닥 접지 보정 적용",
          "제드 전방 숙임·리신 용권·야스오 발도·럭스 마도기사 전용 Idle 포즈 구축",
          "단일 용병 19종 고유 실루엣 · VRoid/J_Bip 훅 · 20종 각성 변신 완비"
        ],
        "owned_files": [
          "scripts/sd_character_rig.gd",
          "scripts/rig/combat_motion_choreographer.gd",
          "scripts/rig/acc_lol_classic.gd",
          "scripts/rig/rig_dispatcher.gd"
        ],
        "speech_bubble": "차렷 자세 버리고 허리·어깨 역회전 S-커브 넣으니까 바로 소년만화 폼 나죠?",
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
        "role_tag": "ACTIVE AI · 2.5X BOSS",
        "status": "working",
        "current_task": "Wave 5 니가와 타파 능동 AI(적극 추격·점프 압박) & 2.5× 거대 보스 레이드 패턴 고도화 중",
        "recent_deliverables": [
          "4대 스토리 챕터 보스 2.5× 체급 · 장판 텔레그래프 1.35× 그로기 브레이크 완료",
          "Wave 5 도망형 AI 폐기 → 거리 좁히기·대시 추격·가드 압박 능동형 AI 전환 중",
          "무한의 탑 18종 로그라이트 3택1 버프 카드 & S/A/B/C 정산 모달"
        ],
        "owned_files": [
          "scripts/pve_manager.gd",
          "scripts/enemy_ai.gd",
          "docs/pve/PVE_MASTER_DESIGN.md"
        ],
        "speech_bubble": "AI도 이제 뒷걸음질 안 칩니다. 먼저 붙어서 간 보고 압박 들어옵니다!",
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
        "current_task": "+0→+10 무파괴 천장 강화 · PVP 1.0× 중립화 검증 완료, 단일 용병 코인 구조 대기",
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
        "role_tag": "WEBGL2 & 6.8MS GUARD",
        "status": "working",
        "current_task": "Wave 5 WebGL2 웹 브라우저 로딩·셰이더 워밍업·드로우콜 추가 최적화 및 6.8ms 방어선 수호",
        "recent_deliverables": [
          "4P 각성 난투 120프레임 평균 6.799ms / p95 9.78ms · obj_delta=0 회귀 방어",
          "OmniLight3D 0개 유지 & 6대 속성 VFX 풀링(_pool_elem_atk/hit) 통합",
          "Wave 5 WebGL2 브라우저 초기 로딩 및 프레임 스파이크 경량화 진행 중"
        ],
        "owned_files": [
          "tests/verify_performance.gd",
          "project.godot"
        ],
        "speech_bubble": "PC는 물론 크롬 웹 브라우저에서도 60fps 칼유지 되게 깎고 있습니다!",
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
        "role_tag": "HUD · 10 QA · WEBGL2",
        "status": "working",
        "current_task": "10종 헤드리스 QA(verify_balance_metrics 추가) 최종 검증 및 3타겟 WebGL2 + /studio/ 배포 준비",
        "recent_deliverables": [
          "4인 용병 덱(F1~F4 태그) 로비·대기방·인게임 HUD 및 60화면 레이아웃 무충돌",
          "기존 9/9 QA PASS 기반 → 10번째 자동 밸런스 QA 스위트 통합 검수",
          "무VPN 4자리 방코드 릴레이 & GitHub Pages 3타겟(/studio/ 포함) 동시 배포"
        ],
        "owned_files": [
          "scripts/ui.gd",
          "scripts/ui_shonen_theme.gd",
          "scripts/main.gd",
          "tests/test_ui_layout.gd"
        ],
        "speech_bubble": "이제 10종 QA 전부 초록불 찍고 3곳 동시 배포 버튼 누릅니다!",
        "desk_coord": {
          "x": 836,
          "y": 66,
          "w": 278,
          "h": 82,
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
        "role_tag": "NOTEBOOKLM · REELS",
        "status": "shipped",
        "current_task": "Wave 4B NotebookLM 7분19초 홍보 동영상 개요 완본 & 겟콤카·로사 개발일지 + 오늘의 한줌 연동 완료",
        "recent_deliverables": [
          "NotebookLM 한국어 홍보 동영상 'EMPED 3D 난투 액션 쇼케이스'(7:19 · 720p) 제작",
          "겟콤카·로사카페 무링크 개발일지 1~3화 & 2인 실사 릴스 5편 대본 완성",
          "CEO 지식 도우미 '오늘의 한줌' #01 블로그/카드뉴스/30초 릴스 원소스 연계"
        ],
        "owned_files": [
          "docs/marketing/COMMUNITY_PR_PLAYBOOK.md",
          "docs/marketing/DEVLOG_EPISODES_DRAFT.md",
          "docs/marketing/EMPED_PROMO_NOTEBOOKLM_SOURCE.md",
          "docs/marketing/NOTEBOOKLM_VIDEO_GUIDE.md"
        ],
        "speech_bubble": "NotebookLM 7분 쇼케이스에 60fps 릴스·오늘의 한줌까지 홍보 탄약 가득합니다!",
        "desk_coord": {
          "x": 836,
          "y": 158,
          "w": 278,
          "h": 82,
          "layout": "wide",
          "shirt": "#2563EB"
        }
      },
      {
        "id": "13",
        "number": "13",
        "name": "브레인스토밍·CEO지식",
        "full_title": "13. 브레인스토밍·아이디어 · CEO 지식 도우미",
        "wing": "PUBLISHING & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "WAVE 5 · CEO HANJUM",
        "status": "working",
        "current_task": "12:30·12:45 실전 피드백 9건 Wave 5 승격 아카이빙 + CEO 지식 도우미 「오늘의 한줌 #01」 & 텔레그램 발송기 구축",
        "recent_deliverables": [
          "우정원·임정혁 12:30/12:45 플레이테스트 피드백 9종 PRM-S41-01~09 아카이빙",
          "나루토/원피스 3인칭 백뷰·모바일 대비(BRN-11) & CEO 지식 파이프라인(BRN-12) 기획",
          "오늘의 한줌 #01 창간호(텔레그램·블로그·릴스) + tools/send_telegram_hanjum.py 완성"
        ],
        "owned_files": [
          "docs/IDEA_INBOX_AND_BRAINSTORM.md",
          "docs/knowledge/CEO_GAMEDEV_HANJUM_SERIES.md",
          "tools/send_telegram_hanjum.py"
        ],
        "speech_bubble": "대표님 매일 아침 1분 텔레그램 한줌 읽으시면 개발팀이랑 10배 빨라집니다!",
        "desk_coord": {
          "x": 836,
          "y": 250,
          "w": 278,
          "h": 82,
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
        "role_tag": "EDITORIAL WEB · 15-DIV",
        "status": "working",
        "current_task": "15개 부서(총 16석) 인터랙티브 오피스 배치도 · Sprint 41 Wave 4~5 공식 홈페이지 동기화",
        "recent_deliverables": [
          "15부서(#15 영상 캡처팀 합류 · 총 16석) 인터랙티브 SVG 오피스 평면도 확장",
          "Sprint 41 Wave 4~5 개발일지(LoL 4종·6대 VFX·10종 QA·오늘의 한줌) 반영",
          "1440×900 Headless Edge 실사 렌더링 눈검수 & /studio/ 3타겟 배포 대비"
        ],
        "owned_files": [
          "site/index.html",
          "site/styles.css",
          "site/app.js",
          "site/data/studio_status.json"
        ],
        "speech_bubble": "15개 부서 16석으로 늘어나도 에디토리얼 그리드 비율은 1px도 안 깨집니다.",
        "desk_coord": {
          "x": 836,
          "y": 342,
          "w": 278,
          "h": 82,
          "layout": "wide",
          "shirt": "#14151A"
        }
      },
      {
        "id": "15",
        "number": "15",
        "name": "영상 녹화·트레일러팀",
        "full_title": "15. 플레이 영상 녹화·트레일러 캡처팀",
        "wing": "PUBLISHING & GROWTH LOUNGE",
        "zone_id": "publishing_lounge",
        "role_tag": "60FPS MOVIE & REELS",
        "status": "shipped",
        "current_task": "Godot --write-movie 60fps Forward+ 캡처 + ffmpeg 16:9 트레일러 & 9:16 인스타 릴스 MP4 파이프라인 구축 완료",
        "recent_deliverables": [
          "3씬 실전 전투 디렉팅(4인 덱 태그 → 2.5× 카이도우 브레이크 → 스사노오 링아웃)",
          "1280×720 16:9 트레일러(35.7MB) & 1080×1920 9:16 릴스(34.9MB) 60fps MP4 생성",
          "tools/.gdignore + C:\\dev\\emped_videos\\ 리포 외부 격리 및 키프레임 6종 눈검수 통과"
        ],
        "owned_files": [
          "tools/capture_gameplay_video.gd",
          "tools/build_promo_videos.ps1",
          "tools/.gdignore",
          "docs/marketing/VIDEO_CAPTURE_PIPELINE.md"
        ],
        "speech_bubble": "Godot 60fps 실플레이에 상단 35% 페이스캠 안전영역까지 한 방에 뽑아놨습니다!",
        "desk_coord": {
          "x": 836,
          "y": 434,
          "w": 278,
          "h": 82,
          "layout": "wide",
          "shirt": "#0D9488"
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

    const divCount = Math.max(0, (data.desks ? data.desks.length : 16) - 1);
    if (navSprint) navSprint.textContent = `${data.sprint.toUpperCase()} · ${divCount}-DIV`;
    if (heroUpdated) heroUpdated.textContent = `UPDATED: ${data.updated_at}`;
    if (statSprint) statSprint.textContent = data.sprint;
    if (statQa) statQa.textContent = data.qa_status;
    if (statPerf) statPerf.textContent = data.perf_ms;
    if (statDesks) statDesks.textContent = `${data.desks.length} / ${data.desks.length} ONLINE`;

    updateCountsUI(data);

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
    z1Board.appendChild(el('text', { x: 252, y: 149, fill: '#FCA5A5', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8, 'font-weight': 700 }, `SEATS: ${data.desks ? data.desks.length : 16}`));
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
    z4Rack.appendChild(el('text', { x: 580, y: 717, 'text-anchor': 'middle', fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 600 }, 'ARENA +40% · 6-ELEM VFX · 25 SHADERS OK'));
    propsLayer.appendChild(z4Rack);

    // ZONE 05 Lounge Area (y: 528..726): Brainstorm Table + Coffee Machine + Whiteboard + Plants
    const z5Lounge = el('g');
    // Brainstorm Round Table
    z5Lounge.appendChild(el('rect', { x: 836, y: 528, width: 142, height: 114, rx: 3, fill: '#161B26', stroke: '#364057' }));
    z5Lounge.appendChild(el('text', { x: 907, y: 545, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.2, 'font-weight': 700 }, 'IDEA TABLE'));
    // 4 Stools
    [[907, 560], [907, 628], [871, 594], [943, 594]].forEach(([sx, sy]) => {
      z5Lounge.appendChild(el('circle', { cx: sx, cy: sy, r: 8, fill: '#262D40', stroke: '#52607D' }));
    });
    // Round table surface
    z5Lounge.appendChild(el('circle', { cx: 907, cy: 594, r: 23, fill: '#2E2622', stroke: '#7B695B', 'stroke-width': 1.5 }));
    // Sticky notes on table
    z5Lounge.appendChild(el('rect', { x: 895, y: 583, width: 9, height: 9, fill: '#F59E0B', transform: 'rotate(-8 899 587)' }));
    z5Lounge.appendChild(el('rect', { x: 909, y: 586, width: 9, height: 9, fill: '#E5392D', transform: 'rotate(10 913 590)' }));
    z5Lounge.appendChild(el('rect', { x: 900, y: 598, width: 9, height: 9, fill: '#3B82F6', transform: 'rotate(4 904 602)' }));

    // Espresso Coffee Bar
    z5Lounge.appendChild(el('rect', { x: 990, y: 528, width: 124, height: 114, rx: 3, fill: '#161B26', stroke: '#364057' }));
    z5Lounge.appendChild(el('text', { x: 1052, y: 545, 'text-anchor': 'middle', fill: '#E2E8F0', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.2, 'font-weight': 700 }, 'ESPRESSO BAR'));
    // Countertop & coffee machine
    z5Lounge.appendChild(el('rect', { x: 1004, y: 556, width: 96, height: 36, rx: 2, fill: '#232837', stroke: '#52607D' }));
    z5Lounge.appendChild(el('rect', { x: 1014, y: 562, width: 42, height: 24, rx: 2, fill: '#11131A', stroke: '#E5392D', 'stroke-width': 1.2 }));
    z5Lounge.appendChild(el('circle', { cx: 1047, cy: 569, r: 2.6, fill: '#22C55E' }));
    // 2 Mugs
    z5Lounge.appendChild(el('circle', { cx: 1072, cy: 574, r: 5.5, fill: '#F5F3EE' }));
    z5Lounge.appendChild(el('circle', { cx: 1088, cy: 574, r: 5.5, fill: '#E5392D' }));
    z5Lounge.appendChild(el('text', { x: 1052, y: 614, 'text-anchor': 'middle', fill: '#F1F5F9', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10, 'font-weight': 700 }, '2-DEV FUEL'));
    z5Lounge.appendChild(el('text', { x: 1052, y: 630, 'text-anchor': 'middle', fill: '#94A3B8', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.2 }, 'NO CRUNCH SLEEP'));

    // Lounge Bottom Whiteboard & Plants
    z5Lounge.appendChild(el('rect', { x: 874, y: 652, width: 202, height: 74, rx: 3, fill: '#1D2333', stroke: '#52607D', 'stroke-width': 1.4 }));
    z5Lounge.appendChild(el('text', { x: 975, y: 672, 'text-anchor': 'middle', fill: '#FCA5A5', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.5, 'font-weight': 700 }, 'WHITEBOARD // ROADMAP'));
    z5Lounge.appendChild(el('text', { x: 975, y: 692, 'text-anchor': 'middle', fill: '#FFFFFF', 'font-family': 'JetBrains Mono, monospace', 'font-size': 10.2, 'font-weight': 700 }, 'WAVE 5 · 15-DIV STUDIO'));
    z5Lounge.appendChild(el('text', { x: 975, y: 711, 'text-anchor': 'middle', fill: '#CBD5E1', 'font-family': 'JetBrains Mono, monospace', 'font-size': 9.8 }, '60FPS REELS · CEO HANJUM'));
    propsLayer.appendChild(z5Lounge);

    addPlant(850, 689, 1.0);
    addPlant(1100, 689, 1.0);

    svg.appendChild(propsLayer);
  }

  const AGENT_SHORT_LABELS = {
    '0': '#00 총괄',
    '1': '#01 전투',
    '2': '#02 PVE',
    '3': '#03 보상',
    '4': '#04 3D모델',
    '5': '#05 아레나',
    '6': '#06 VFX',
    '7': '#07 리깅',
    '8': '#08 최적화',
    '9': '#09 UI·QA',
    '10': '#10 밸런스',
    '11': '#11 버그수정',
    '12': '#12 홍보',
    '13': '#13 CEO지식',
    '14': '#14 홈피',
    '15': '#15 영상캡처'
  };

  const STUDIO_NAV_NODES = {
    L1: { x: 364, y: 130 },
    L2: { x: 364, y: 242 },
    L3: { x: 364, y: 382 },
    L4: { x: 364, y: 518 },
    L5: { x: 364, y: 706 },
    C3: { x: 580, y: 382 },
    R1: { x: 796, y: 208 },
    R3: { x: 796, y: 382 },
    R4: { x: 796, y: 582 },
    R5: { x: 796, y: 696 },
    P_ARC: { x: 145, y: 724 },
    P_PERF: { x: 675, y: 696 },
    P_TURN: { x: 472, y: 382 },
    P_PAL: { x: 642, y: 382 },
    P_IDEA: { x: 896, y: 622 },
    P_BRD: { x: 975, y: 644 },
    P_COF: { x: 1052, y: 606 }
  };

  const STUDIO_NAV_EDGES = {
    L1: ['L2'],
    L2: ['L1', 'L3'],
    L3: ['L2', 'L4', 'P_TURN', 'C3'],
    L4: ['L3', 'L5'],
    L5: ['L4', 'P_ARC', 'P_PERF'],
    C3: ['L3', 'P_TURN', 'P_PAL', 'R3'],
    R1: ['R3'],
    R3: ['R1', 'C3', 'P_PAL', 'R4'],
    R4: ['R3', 'R5', 'P_IDEA', 'P_BRD', 'P_COF'],
    R5: ['R4', 'P_PERF'],
    P_ARC: ['L5'],
    P_PERF: ['L5', 'R5'],
    P_TURN: ['L3', 'C3'],
    P_PAL: ['C3', 'R3'],
    P_IDEA: ['R4', 'P_BRD', 'P_COF'],
    P_BRD: ['R4', 'P_IDEA', 'P_COF'],
    P_COF: ['R4', 'P_IDEA', 'P_BRD']
  };

  const STROLL_SPOTS = {
    coffee1: { x: 1052, y: 588, act: '에스프레소' },
    coffee2: { x: 1052, y: 592, act: '커피 수혈' },
    idea1: { x: 896, y: 622, act: '수다 타임' },
    idea2: { x: 930, y: 626, act: '아이디어 구경' },
    board: { x: 975, y: 648, act: '로드맵 체크' },
    boardReels: { x: 676, y: 724, act: '릴스 휴식' },
    turntable: { x: 472, y: 400, act: '턴테이블 구경' },
    palette: { x: 642, y: 400, act: '색감 감상' },
    arcade: { x: 145, y: 724, act: '오락실 한판' },
    perf: { x: 676, y: 724, act: '서버 산책' },
    hallL: { x: 364, y: 268, act: '복도 어슬렁' },
    hallR: { x: 796, y: 310, act: '기지개 켜기' }
  };

  const DESK_STROLL_LOOPS = {
    '0': ['coffee2', 'hallR', 'board', 'hallL'],
    '1': ['arcade', 'hallL', 'coffee1', 'idea2'],
    '2': ['perf', 'idea1', 'coffee2', 'hallL'],
    '3': ['idea1', 'coffee2', 'board', 'hallR'],
    '4': ['turntable', 'palette', 'coffee1', 'hallL'],
    '5': ['palette', 'turntable', 'coffee2', 'hallR'],
    '6': ['palette', 'turntable', 'idea2', 'coffee2'],
    '7': ['hallR', 'perf', 'coffee1', 'turntable'],
    '8': ['perf', 'arcade', 'coffee2', 'hallR'],
    '9': ['coffee1', 'board', 'hallR', 'turntable'],
    '10': ['arcade', 'idea2', 'coffee1', 'hallL'],
    '11': ['arcade', 'hallL', 'perf', 'idea1'],
    '12': ['coffee1', 'board', 'idea2', 'hallR'],
    '13': ['idea2', 'coffee1', 'board', 'turntable'],
    '14': ['board', 'coffee2', 'palette', 'hallR'],
    '15': ['boardReels', 'coffee2', 'turntable', 'hallR']
  };

  let roamingRafId = null;
  let agentStates = new Map();
  let deskNodesById = new Map();
  let roamerNodesById = new Map();

  function getDeskSeatAnchor(desk) {
    const { x, y, w, h, layout } = desk.desk_coord;
    if (layout === 'wide') {
      const cy = y + h / 2 - (h <= 84 ? 1 : 2);
      return { x: x + 42, y: cy + 12, rigX: x + 42, rigY: cy, compact: false };
    }
    const cy = y + h / 2 - 4;
    return { x: x + w / 2, y: cy + 9, rigX: x + w / 2, rigY: cy, compact: true };
  }

  function getZoneDoorPoint(desk) {
    switch (desk.zone_id) {
      case 'command_bridge':
        return { x: 356, y: 130, node: 'L1' };
      case 'combat_lab':
        return { x: 356, y: 368, node: 'L3' };
      case 'art_atelier':
        return { x: 372, y: 158, node: 'L1' };
      case 'content_engine':
        return { x: 372, y: 518, node: 'L4' };
      case 'publishing_lounge':
        if (String(desk.id) === '15') {
          return { x: 802, y: 476, node: 'R4' };
        }
        return { x: 802, y: 208, node: 'R1' };
      default:
        return { x: 580, y: 382, node: 'C3' };
    }
  }

  function findNearestNavNode(pt) {
    let bestKey = 'C3';
    let bestDist = Infinity;
    for (const [key, node] of Object.entries(STUDIO_NAV_NODES)) {
      const d = Math.hypot(node.x - pt.x, node.y - pt.y);
      if (d < bestDist) {
        bestDist = d;
        bestKey = key;
      }
    }
    return bestKey;
  }

  function bfsNavNodes(startKey, endKey) {
    if (startKey === endKey) return [startKey];
    const queue = [[startKey]];
    const visited = new Set([startKey]);
    while (queue.length > 0) {
      const path = queue.shift();
      const tail = path[path.length - 1];
      const neighbors = STUDIO_NAV_EDGES[tail] || [];
      for (const next of neighbors) {
        if (next === endKey) return path.concat(next);
        if (!visited.has(next)) {
          visited.add(next);
          queue.push(path.concat(next));
        }
      }
    }
    return [startKey, endKey];
  }

  function buildCorridorPath(fromPt, toPt, options = {}) {
    const startKey = options.startNode || findNearestNavNode(fromPt);
    const endKey = options.endNode || findNearestNavNode(toPt);
    const navKeys = bfsNavNodes(startKey, endKey);

    const pts = [];
    const pushUnique = (pt) => {
      const prev = pts[pts.length - 1];
      if (!prev || Math.hypot(pt.x - prev.x, pt.y - prev.y) > 4) {
        pts.push({ x: pt.x, y: pt.y });
      }
    };

    if (options.exitDoor) pushUnique(options.exitDoor);
    navKeys.forEach((k) => {
      if (STUDIO_NAV_NODES[k]) pushUnique(STUDIO_NAV_NODES[k]);
    });
    if (options.entryDoor) pushUnique(options.entryDoor);
    pushUnique(toPt);
    return pts;
  }

  function renderDeskRigSlot(rigSlot, desk, isSeated) {
    rigSlot.innerHTML = '';
    const seat = getDeskSeatAnchor(desk);
    const shirt = (desk.desk_coord && desk.desk_coord.shirt) || '#3B82F6';
    const isWorking = desk.status === 'working';
    const isShipped = desk.status === 'shipped';

    const rig = el('g', { transform: `translate(${seat.rigX}, ${seat.rigY})`, 'aria-hidden': 'true' });

    // Monitor screen (top)
    rig.appendChild(el('rect', {
      x: -24, y: -18, width: 48, height: 14, rx: 2,
      fill: isSeated && isWorking ? '#0E1722' : '#0A0D14',
      stroke: isSeated && isWorking ? '#34D399' : '#52607D',
      'stroke-width': 1.1
    }));

    // Monitor code/activity lines (pulses when actively working & seated!)
    const screenContent = el('g', { class: isSeated && isWorking ? 'screen-glow' : '' });
    screenContent.appendChild(el('line', {
      x1: -18, y1: -13, x2: 6, y2: -13,
      stroke: isWorking ? '#22C55E' : '#3B82F6',
      'stroke-width': 1.8
    }));
    screenContent.appendChild(el('line', {
      x1: -18, y1: -9, x2: 15, y2: -9,
      stroke: isWorking ? '#86EFAC' : '#64748B',
      'stroke-width': 1.3
    }));
    rig.appendChild(screenContent);

    // Keyboard
    rig.appendChild(el('rect', { x: -16, y: 0, width: 32, height: 6, rx: 1, fill: '#2A3142', stroke: '#475569', 'stroke-width': 0.8 }));

    // Chair back behind developer
    rig.appendChild(el('rect', { x: -12, y: 18, width: 24, height: 6, rx: 3, fill: '#11131A', stroke: '#475569', 'stroke-width': 1 }));

    if (!isSeated) {
      // Empty swivel chair cushion (developer is currently out strolling or dashing!)
      rig.appendChild(el('rect', {
        x: -10, y: 10, width: 20, height: 9, rx: 4,
        fill: '#1D2332', stroke: '#475569', 'stroke-width': 1, 'stroke-dasharray': '2 2'
      }));
    } else {
      // Seated Developer Shoulders
      rig.appendChild(el('rect', { x: -13, y: 9, width: 26, height: 11, rx: 5, fill: shirt, stroke: '#0D0F14', 'stroke-width': 1 }));

      // Left & Right typing hands
      rig.appendChild(el('circle', { cx: -7, cy: 6, r: 2.5, fill: '#F3D2B3', class: 'hand-left' }));
      rig.appendChild(el('circle', { cx: 7, cy: 6, r: 2.5, fill: '#F3D2B3', class: 'hand-right' }));

      // Head & Hair
      rig.appendChild(el('circle', { cx: 0, cy: 13, r: 6.2, fill: '#F3D2B3', stroke: '#0D0F14', 'stroke-width': 1 }));
      rig.appendChild(el('path', { d: 'M -6.2 13 A 6.2 6.2 0 0 1 6.2 13 L 6.2 10 Q 0 7 -6.2 10 Z', fill: '#14151A' }));

      // Subtle floating "타닥" typing indicator when actively working at desk
      if (isWorking) {
        const clack = el('g', { class: 'typing-clack' });
        const clackX = seat.compact ? 43 : 0;
        const clackY = seat.compact ? -1 : -23;
        clack.appendChild(el('text', {
          class: 'typing-clack-txt',
          x: clackX, y: clackY,
          'text-anchor': 'middle'
        }, '타닥'));
        rig.appendChild(clack);
      }
    }

    // Tiny coffee mug or shipped badge on desk side
    if (isShipped) {
      rig.appendChild(el('circle', { cx: 22, cy: 1, r: 4.5, fill: '#1D4ED8' }));
      rig.appendChild(el('path', { d: 'M 19.8 1 L 21.3 2.5 L 24.4 -0.8', fill: 'none', stroke: '#FFFFFF', 'stroke-width': 1.3, 'stroke-linecap': 'round' }));
    } else if (!seat.compact) {
      rig.appendChild(el('circle', { cx: 23, cy: 2, r: 3.5, fill: '#F5F3EE' }));
    }

    rigSlot.appendChild(rig);
  }

  function refreshDeskVisualNode(desk) {
    const refs = deskNodesById.get(String(desk.id));
    if (!refs) return;
    const meta = STATUS_META[desk.status] || STATUS_META.standby;
    const isWorking = desk.status === 'working';
    const agent = agentStates.get(String(desk.id));
    const isSeated = agent ? agent.mode === 'seated' : isWorking;

    refs.g.setAttribute('data-status', desk.status);
    refs.g.classList.toggle('is-seated', isSeated);
    refs.g.setAttribute('aria-label', `${desk.full_title}, 구역 ${desk.wing}, 상태 ${meta.kr}`);

    if (refs.pulseRing) {
      refs.pulseRing.style.display = isWorking ? '' : 'none';
      refs.pulseRing.setAttribute('fill', meta.color);
    }
    refs.ledCircle.setAttribute('fill', meta.color);
    refs.statusTxt.setAttribute('fill', meta.color);
    refs.statusTxt.textContent = meta.label;

    renderDeskRigSlot(refs.rigSlot, desk, isSeated);

    if (refs.seatedPop) {
      const showPop = agent && agent.seatedPopTimer > 0 && isSeated;
      refs.seatedPop.setAttribute('opacity', showPop ? '1' : '0');
    }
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

    const rigSlot = el('g', { class: 'desk-rig-slot' });
    g.appendChild(rigSlot);

    let pulseRing = null;
    let ledCircle = null;
    let statusTxt = null;

    if (layout === 'wide') {
      const isSlim = h <= 84;
      g.appendChild(el('line', {
        x1: x + 78, y1: y + 10, x2: x + 78, y2: y + h - 10,
        stroke: '#364057', 'stroke-width': 1.2
      }));
      g.appendChild(el('text', { class: 'desk-num', x: x + 88, y: y + (isSlim ? 21 : 24) }, `#${desk.number}`));

      const ledX = x + w - 82;
      const ledY = y + (isSlim ? 16 : 19);
      pulseRing = el('circle', {
        class: 'led-pulse-ring',
        cx: ledX, cy: ledY, r: 4.2, fill: meta.color
      });
      if (!isWorking) pulseRing.style.display = 'none';
      g.appendChild(pulseRing);

      ledCircle = el('circle', { cx: ledX, cy: ledY, r: 4, fill: meta.color });
      g.appendChild(ledCircle);

      statusTxt = el('text', {
        class: 'desk-status-txt',
        x: ledX + 8, y: y + (isSlim ? 20 : 23),
        fill: meta.color
      }, meta.label);
      g.appendChild(statusTxt);

      g.appendChild(el('text', {
        class: 'desk-name',
        x: x + 88, y: y + (isSlim ? 45 : 51)
      }, desk.name));

      g.appendChild(el('text', {
        class: 'desk-role',
        x: x + 88, y: y + (isSlim ? 66 : 73)
      }, desk.role_tag));
    } else {
      g.appendChild(el('text', { class: 'desk-num', x: x + 11, y: y + 22 }, `#${desk.number}`));

      const ledX = x + w - 74;
      const ledY = y + 18;
      pulseRing = el('circle', {
        class: 'led-pulse-ring',
        cx: ledX, cy: ledY, r: 4, fill: meta.color
      });
      if (!isWorking) pulseRing.style.display = 'none';
      g.appendChild(pulseRing);

      ledCircle = el('circle', { cx: ledX, cy: ledY, r: 3.8, fill: meta.color });
      g.appendChild(ledCircle);

      statusTxt = el('text', {
        class: 'desk-status-txt',
        x: ledX + 7.5, y: y + 21.5,
        fill: meta.color
      }, meta.label);
      g.appendChild(statusTxt);

      g.appendChild(el('text', {
        class: 'desk-name',
        x: x + w / 2, y: y + h - 11,
        'text-anchor': 'middle'
      }, desk.name));
    }

    // "착석!" pop badge shown briefly when agent finishes dashing back into chair
    const seat = getDeskSeatAnchor(desk);
    const seatedPop = el('g', {
      class: 'seated-pop-group',
      transform: `translate(${seat.rigX}, ${seat.rigY - 26})`,
      opacity: 0,
      'aria-hidden': 'true'
    });
    seatedPop.appendChild(el('rect', {
      x: -20, y: -11, width: 40, height: 16, rx: 3,
      fill: '#15803D', stroke: '#86EFAC', 'stroke-width': 1.1
    }));
    seatedPop.appendChild(el('text', {
      x: 0, y: 0.5, 'text-anchor': 'middle',
      fill: '#FFFFFF', 'font-family': 'Pretendard Variable, Pretendard, sans-serif',
      'font-size': 10, 'font-weight': 800
    }, '착석!'));
    g.appendChild(seatedPop);

    deskNodesById.set(String(desk.id), {
      g,
      rigSlot,
      pulseRing,
      ledCircle,
      statusTxt,
      seatedPop
    });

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
    refreshDeskVisualNode(desk);
  }

  function renderFloorplan(data) {
    const svg = document.getElementById('floorplan-svg');
    if (!svg) return;
    svg.innerHTML = '';
    deskNodesById.clear();
    roamerNodesById.clear();
    agentStates.clear();

    buildSvgDefs(svg);

    // Architectural Blueprint Base
    svg.appendChild(el('rect', { x: 0, y: 0, width: 1160, height: 760, fill: '#0D0F14' }));
    svg.appendChild(el('rect', { x: 0, y: 0, width: 1160, height: 760, fill: 'url(#cad-dot-grid)' }));

    // Outer boundary frame
    svg.appendChild(el('rect', { x: 8, y: 8, width: 1144, height: 744, fill: 'none', stroke: '#232837', 'stroke-width': 1 }));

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
      'ZONE 05': 'LOUNGE'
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
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: 36, rx: 2,
        fill: '#1E2434', stroke: '#46526E', 'stroke-width': 1
      }));
      zGroup.appendChild(el('rect', {
        x: zone.x, y: zone.y, width: zone.w, height: 3.5, rx: 1,
        fill: accent
      }));
      const zoneNum = zone.code.replace('ZONE ', '');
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

      zGroup.appendChild(el('text', {
        x: zone.x + 42, y: zone.y + 23.5,
        fill: '#FFFFFF',
        'font-family': 'Pretendard Variable, Pretendard, sans-serif',
        'font-size': 13.5,
        'font-weight': 800
      }, zone.kr_name));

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

    // Initialize runtime state per desk BEFORE rendering desks & roamers
    data.desks.forEach((desk, idx) => {
      desk._restStatus = desk.status === 'working' ? 'standby' : desk.status;
      const seat = getDeskSeatAnchor(desk);
      const isWorking = desk.status === 'working';
      const loopKeys = DESK_STROLL_LOOPS[String(desk.id)] || ['coffee1', 'hallR', 'turntable', 'hallL'];
      const loopPts = loopKeys.map((k) => STROLL_SPOTS[k] || STROLL_SPOTS.coffee1);
      const startSpot = loopPts[0];

      agentStates.set(String(desk.id), {
        desk,
        mode: isWorking ? 'seated' : 'strolling',
        x: isWorking ? seat.x : startSpot.x,
        y: isWorking ? seat.y : startSpot.y,
        seatX: seat.x,
        seatY: seat.y,
        strollSpeed: 35 + (idx % 4) * 3,
        dashSpeed: 245,
        loopPts,
        spotIdx: 0,
        waypoints: [],
        pauseLeft: isWorking ? 0 : 1.0 + (idx % 5) * 0.65,
        currentAct: isWorking ? '' : startSpot.act,
        leaveBubbleTimer: 0,
        seatedPopTimer: 0,
        phase: idx * 1.15
      });
    });

    // Render all 16 Interactive Desks
    data.desks.forEach((desk) => renderDeskNode(svg, desk));

    // Render All 16 Staff Agents in Roaming Layer (visible when strolling/leaving/dashing!)
    renderRoamingStaff(svg, data);
  }

  function createRoamerNode(desk, agent) {
    const shirt = (desk.desk_coord && desk.desk_coord.shirt) || '#3B82F6';
    const label = AGENT_SHORT_LABELS[String(desk.id)] || `#${desk.number} ${desk.name}`;

    const g = el('g', {
      class: 'roamer-node',
      'data-id': desk.id,
      'data-status': desk.status,
      transform: `translate(${agent.x.toFixed(1)}, ${agent.y.toFixed(1)})`,
      role: 'button',
      tabindex: '0',
      'aria-label': `${desk.full_title} 오피스 이동 중`
    });
    if (agent.mode === 'seated') {
      g.style.display = 'none';
    }

    // Dash Dust Puffs & Speed Streaks (shown only when dashing back to seat!)
    const dustGroup = el('g', { opacity: 0, 'aria-hidden': 'true' });
    dustGroup.appendChild(el('circle', { class: 'dash-dust-a', cx: -14, cy: 11, r: 4.5, fill: '#F5F3EE', opacity: 0.78 }));
    dustGroup.appendChild(el('circle', { class: 'dash-dust-b', cx: -22, cy: 8, r: 3.4, fill: '#E2E8F0', opacity: 0.62 }));
    dustGroup.appendChild(el('line', { x1: -12, y1: -2, x2: -26, y2: -2, stroke: '#FCA5A5', 'stroke-width': 1.8, 'stroke-linecap': 'round' }));
    dustGroup.appendChild(el('line', { x1: -14, y1: 4, x2: -29, y2: 4, stroke: '#FDE68A', 'stroke-width': 1.5, 'stroke-linecap': 'round' }));
    g.appendChild(dustGroup);

    // Ground shadow
    g.appendChild(el('ellipse', { cx: 0, cy: 13, rx: 10, ry: 4.5, fill: '#000000', opacity: 0.45 }));

    // Animated walking/sprinting feet
    const footL = el('circle', { cx: -4, cy: 11, r: 2.7, fill: '#0F172A', stroke: '#64748B', 'stroke-width': 0.8 });
    const footR = el('circle', { cx: 4, cy: 11, r: 2.7, fill: '#0F172A', stroke: '#64748B', 'stroke-width': 0.8 });
    g.appendChild(footL);
    g.appendChild(footR);

    // Character body sub-group (bob + lean when dashing)
    const body = el('g');
    body.appendChild(el('rect', { x: -8.5, y: -1, width: 17, height: 12, rx: 5, fill: shirt, stroke: '#0B0D14', 'stroke-width': 1.2 }));
    body.appendChild(el('circle', { cx: -9.5, cy: 4, r: 2.5, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 0.8 }));
    body.appendChild(el('circle', { cx: 9.5, cy: 4, r: 2.5, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 0.8 }));
    body.appendChild(el('circle', { cx: 0, cy: -6.5, r: 6.8, fill: '#F3D2B3', stroke: '#0B0D14', 'stroke-width': 1.1 }));
    body.appendChild(el('path', { d: 'M -6.8 -6.5 A 6.8 6.8 0 0 1 6.8 -6.5 L 6.8 -9.5 Q 0 -13 -6.8 -9.5 Z', fill: '#14151A' }));
    body.appendChild(el('circle', { cx: -2.2, cy: -5.5, r: 1, fill: '#14151A' }));
    body.appendChild(el('circle', { cx: 2.2, cy: -5.5, r: 1, fill: '#14151A' }));
    g.appendChild(body);

    // High-contrast floating name tag above head
    const tagW = label.length > 7 ? 84 : 72;
    g.appendChild(el('rect', {
      class: 'roamer-tag-bg',
      x: -tagW / 2, y: -33, width: tagW, height: 17, rx: 3,
      fill: '#0B0E17', stroke: shirt, 'stroke-width': 1.3
    }));
    g.appendChild(el('text', {
      class: 'roamer-tag-txt',
      x: 0, y: -21, 'text-anchor': 'middle'
    }, label));

    // Hangout activity chip when paused strolling
    const actGroup = el('g', { opacity: agent.mode === 'strolling' && agent.currentAct ? 0.96 : 0 });
    actGroup.appendChild(el('rect', {
      x: -38, y: -51, width: 76, height: 15, rx: 2,
      fill: '#1E2434', stroke: '#F59E0B', 'stroke-width': 0.9
    }));
    const actTxt = el('text', {
      class: 'roamer-act-txt',
      x: 0, y: -40.5, 'text-anchor': 'middle'
    }, agent.currentAct || '');
    actGroup.appendChild(actTxt);
    g.appendChild(actGroup);

    // Comic "도도도도!" Dash Bubble
    const dashGroup = el('g', { opacity: 0 });
    dashGroup.appendChild(el('rect', {
      x: -34, y: -53, width: 68, height: 17, rx: 3,
      fill: '#E5392D', stroke: '#FEF08A', 'stroke-width': 1.3
    }));
    dashGroup.appendChild(el('text', {
      class: 'roamer-dash-txt',
      x: 0, y: -41, 'text-anchor': 'middle'
    }, '도도도도!'));
    g.appendChild(dashGroup);

    // "휴식~" Leaving Bubble
    const leaveGroup = el('g', { opacity: 0 });
    leaveGroup.appendChild(el('rect', {
      x: -24, y: -51, width: 48, height: 15, rx: 3,
      fill: '#1D4ED8', stroke: '#93C5FD', 'stroke-width': 1.0
    }));
    leaveGroup.appendChild(el('text', {
      class: 'roamer-dash-txt',
      x: 0, y: -40.5, 'text-anchor': 'middle'
    }, '휴식~'));
    g.appendChild(leaveGroup);

    g.addEventListener('click', () => selectDesk(desk.id));
    g.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter' || ev.key === ' ') {
        ev.preventDefault();
        selectDesk(desk.id);
      }
    });
    g.addEventListener('mouseenter', () => showSpeechBubble(desk, g));
    g.addEventListener('mouseleave', hideSpeechBubble);

    return { g, dustGroup, body, footL, footR, actGroup, actTxt, dashGroup, leaveGroup };
  }

  function renderRoamingStaff(svg, data) {
    if (roamingRafId) {
      cancelAnimationFrame(roamingRafId);
      roamingRafId = null;
    }

    const layer = el('g', { id: 'roaming-staff-layer', class: 'roaming-staff-layer' });

    data.desks.forEach((desk) => {
      const agent = agentStates.get(String(desk.id));
      if (!agent) return;
      const refs = createRoamerNode(desk, agent);
      roamerNodesById.set(String(desk.id), refs);
      layer.appendChild(refs.g);
    });

    svg.appendChild(layer);

    if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      return;
    }

    let lastTs = performance.now();
    const tick = (now) => {
      const dt = Math.min(0.05, Math.max(0.001, (now - lastTs) / 1000));
      lastTs = now;

      for (const agent of agentStates.values()) {
        const refs = roamerNodesById.get(String(agent.desk.id));
        if (!refs) continue;

        if (agent.seatedPopTimer > 0) {
          agent.seatedPopTimer = Math.max(0, agent.seatedPopTimer - dt);
          if (agent.seatedPopTimer === 0) {
            refreshDeskVisualNode(agent.desk);
          }
        }

        if (agent.mode === 'seated') {
          if (refs.g.style.display !== 'none') {
            refs.g.style.display = 'none';
          }
          continue;
        }

        if (refs.g.style.display === 'none') {
          refs.g.style.display = '';
        }

        const isDashing = agent.mode === 'dashing';
        const isLeaving = agent.mode === 'leaving';
        refs.g.classList.toggle('is-dashing', isDashing);

        if (agent.leaveBubbleTimer > 0) {
          agent.leaveBubbleTimer = Math.max(0, agent.leaveBubbleTimer - dt);
        }

        // Handle idle pause while strolling at a hangout spot
        if (agent.mode === 'strolling' && agent.pauseLeft > 0) {
          agent.pauseLeft -= dt;
          refs.body.setAttribute('transform', 'translate(0, 0)');
          refs.footL.setAttribute('cy', '11');
          refs.footR.setAttribute('cy', '11');
          refs.dustGroup.setAttribute('opacity', '0');
          refs.dashGroup.setAttribute('opacity', '0');
          refs.leaveGroup.setAttribute('opacity', '0');

          if (agent.currentAct) {
            refs.actTxt.textContent = agent.currentAct;
            refs.actGroup.setAttribute('opacity', '0.96');
          } else {
            refs.actGroup.setAttribute('opacity', '0');
          }

          if (agent.pauseLeft <= 0) {
            const curSpot = agent.loopPts[agent.spotIdx];
            const nextIdx = (agent.spotIdx + 1) % agent.loopPts.length;
            const nextSpot = agent.loopPts[nextIdx];
            agent.spotIdx = nextIdx;
            agent.currentAct = nextSpot.act;
            agent.waypoints = buildCorridorPath(curSpot, nextSpot);
          }
          continue;
        }

        // Ensure strolling agents always have a next waypoint
        if (agent.waypoints.length === 0) {
          const nextIdx = (agent.spotIdx + 1) % agent.loopPts.length;
          const nextSpot = agent.loopPts[nextIdx];
          agent.spotIdx = nextIdx;
          agent.currentAct = nextSpot.act;
          agent.waypoints = buildCorridorPath({ x: agent.x, y: agent.y }, nextSpot);
        }

        const target = agent.waypoints[0];
        const dx = target.x - agent.x;
        const dy = target.y - agent.y;
        const dist = Math.hypot(dx, dy);
        const speed = isDashing ? agent.dashSpeed : (isLeaving ? agent.strollSpeed * 1.25 : agent.strollSpeed);
        const step = speed * dt;

        // UI Bubble & Dust visibility during motion
        refs.actGroup.setAttribute('opacity', '0');
        refs.dashGroup.setAttribute('opacity', isDashing ? '1' : '0');
        refs.leaveGroup.setAttribute('opacity', !isDashing && agent.leaveBubbleTimer > 0 ? '1' : '0');
        refs.dustGroup.setAttribute('opacity', isDashing ? '0.95' : '0');

        if (isDashing && dist > 1) {
          // Flip dust trail behind movement direction
          const dustDir = dx < -1 ? -1 : 1;
          refs.dustGroup.setAttribute('transform', `scale(${dustDir}, 1)`);
        }

        if (dist <= step + 0.8) {
          agent.x = target.x;
          agent.y = target.y;
          agent.waypoints.shift();

          if (agent.waypoints.length === 0) {
            if (isDashing) {
              // Arrived right back at own desk seat! Snap into seated working mode!
              agent.mode = 'seated';
              agent.seatedPopTimer = 1.4;
              refs.g.style.display = 'none';
              refs.g.classList.remove('is-dashing');
              refs.dustGroup.setAttribute('opacity', '0');
              refs.dashGroup.setAttribute('opacity', '0');
              refreshDeskVisualNode(agent.desk);
              if (String(selectedDeskId) === String(agent.desk.id)) {
                updateInspector(agent.desk);
              }
              continue;
            } else {
              // Arrived at hangout spot (either from 'leaving' or 'strolling')
              agent.mode = 'strolling';
              agent.pauseLeft = 2.2 + ((Number(agent.desk.id) || 0) % 4) * 0.5;
            }
          }
        } else {
          agent.x += (dx / dist) * step;
          agent.y += (dy / dist) * step;
          agent.phase += dt * (isDashing ? 32 : 11);
          const stride = Math.sin(agent.phase);
          const bob = Math.abs(stride) * (isDashing ? -2.8 : -1.8);
          const leanDeg = isDashing ? (dx >= 0 ? 12 : -12) : 0;
          refs.body.setAttribute('transform', `translate(0, ${bob.toFixed(2)}) rotate(${leanDeg})`);
          refs.footL.setAttribute('cy', (11 + stride * (isDashing ? 3.8 : 2.4)).toFixed(1));
          refs.footR.setAttribute('cy', (11 - stride * (isDashing ? 3.8 : 2.4)).toFixed(1));
        }

        refs.g.setAttribute('transform', `translate(${agent.x.toFixed(1)}, ${agent.y.toFixed(1)})`);
      }

      roamingRafId = requestAnimationFrame(tick);
    };

    roamingRafId = requestAnimationFrame(tick);
  }

  function updateCountsUI(data) {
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
  }

  function setDeskWorking(deskId, shouldWork) {
    if (!studioData) return;
    const desk = studioData.desks.find((d) => String(d.id) === String(deskId));
    if (!desk) return;
    const agent = agentStates.get(String(desk.id));
    const door = getZoneDoorPoint(desk);
    const seat = getDeskSeatAnchor(desk);

    if (shouldWork) {
      desk.status = 'working';
      if (agent) {
        if (agent.mode !== 'seated') {
          agent.mode = 'dashing';
          agent.pauseLeft = 0;
          agent.leaveBubbleTimer = 0;
          const distToSeat = Math.hypot(seat.x - agent.x, seat.y - agent.y);
          if (distToSeat < 110) {
            agent.waypoints = [{ x: seat.x, y: seat.y }];
          } else {
            agent.waypoints = buildCorridorPath(
              { x: agent.x, y: agent.y },
              { x: seat.x, y: seat.y },
              { endNode: door.node, entryDoor: { x: door.x, y: door.y } }
            );
          }
        }
      }
    } else {
      desk.status = desk._restStatus || 'standby';
      if (agent) {
        if (agent.mode === 'seated') {
          agent.x = seat.x;
          agent.y = seat.y;
        }
        agent.mode = 'leaving';
        agent.pauseLeft = 0;
        agent.seatedPopTimer = 0;
        agent.leaveBubbleTimer = 1.65;
        const targetSpot = agent.loopPts[agent.spotIdx] || STROLL_SPOTS.coffee1;
        agent.currentAct = targetSpot.act;
        agent.waypoints = buildCorridorPath(
          { x: agent.x, y: agent.y },
          targetSpot,
          { startNode: door.node, exitDoor: { x: door.x, y: door.y } }
        );
      }
    }

    const roamerRefs = roamerNodesById.get(String(desk.id));
    if (roamerRefs) {
      roamerRefs.g.setAttribute('data-status', desk.status);
      if (agent && agent.mode !== 'seated') {
        roamerRefs.g.style.display = '';
        roamerRefs.g.setAttribute('transform', `translate(${agent.x.toFixed(1)}, ${agent.y.toFixed(1)})`);
      }
    }

    const pill = document.querySelector(`.desk-pill[data-id="${desk.id}"]`);
    if (pill) {
      const meta = STATUS_META[desk.status] || STATUS_META.standby;
      pill.setAttribute('data-status', desk.status);
      const led = pill.querySelector('.led');
      if (led) led.className = `led ${meta.ledClass}`;
    }

    refreshDeskVisualNode(desk);
    updateCountsUI(studioData);
    applySelectionAndFilter();

    if (String(selectedDeskId) === String(desk.id)) {
      updateInspector(desk);
    }
  }

  function triggerRandomDrill() {
    if (!studioData) return;
    const resting = studioData.desks.filter((d) => {
      const a = agentStates.get(String(d.id));
      return d.status !== 'working' || (a && (a.mode === 'strolling' || a.mode === 'leaving'));
    });
    const workingSeated = studioData.desks.filter((d) => {
      const a = agentStates.get(String(d.id));
      return d.status === 'working' && a && a.mode === 'seated';
    });

    const shuffle = (arr) => arr.slice().sort(() => Math.random() - 0.5);
    const toSummon = shuffle(resting).slice(0, 2);
    const toRest = shuffle(workingSeated).slice(0, toSummon.length > 0 ? 1 : 2);

    toSummon.forEach((d) => setDeskWorking(d.id, true));
    toRest.forEach((d) => setDeskWorking(d.id, false));

    if (toSummon.length > 0) {
      selectDesk(toSummon[0].id);
    } else if (toRest.length > 0) {
      selectDesk(toRest[0].id);
    }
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
    const agent = agentStates.get(String(desk.id));
    const isWorking = desk.status === 'working';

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

    const stateNode = document.getElementById('insp-agent-state');
    const toggleBtn = document.getElementById('toggle-work-btn');
    if (stateNode) {
      if (agent && agent.mode === 'dashing') {
        stateNode.textContent = '💨 도도도도! 자기 자리로 전력 복귀 중';
      } else if (isWorking) {
        stateNode.textContent = '🪑 자리 착석 · 타이핑 열일 중';
      } else {
        const actLabel = agent && agent.currentAct ? ` (${agent.currentAct})` : '';
        stateNode.textContent = `☕ 자리 비움 · 오피스 산책 중${actLabel}`;
      }
    }
    if (toggleBtn) {
      if (isWorking) {
        toggleBtn.textContent = '☕ 휴식 보내기 (산책)';
        toggleBtn.className = 'agent-toggle-btn is-rest';
      } else {
        toggleBtn.textContent = '⚡ 작업 투입 (도도도 복귀!)';
        toggleBtn.className = 'agent-toggle-btn is-work';
      }
    }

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

    document.querySelectorAll('.roamer-node').forEach((node) => {
      const id = node.getAttribute('data-id');
      const desk = studioData.desks.find((d) => String(d.id) === String(id));
      const status = desk ? desk.status : node.getAttribute('data-status');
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
    const toggleBtn = document.getElementById('toggle-work-btn');
    const drillBtn = document.getElementById('random-drill-btn');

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

    if (toggleBtn) {
      toggleBtn.addEventListener('click', () => {
        if (!studioData) return;
        const desk = studioData.desks.find((d) => String(d.id) === String(selectedDeskId));
        if (!desk) return;
        setDeskWorking(desk.id, desk.status !== 'working');
      });
    }

    if (drillBtn) {
      drillBtn.addEventListener('click', triggerRandomDrill);
    }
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
