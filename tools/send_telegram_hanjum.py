#!/usr/bin/env python3
"""EMPED CEO 지식 도우미 「오늘의 한줌」 Telegram 발송 도구.

외부 패키지 의존성 0개 (Python 표준 라이브러리만 사용).
토큰/Chat ID는 환경변수(TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID) 또는
리포지토리 외부 로컬 파일(C:\\Users\\wjdgu\\.emped_telegram.env)에서 로드합니다.

사용 예:
  py tools/send_telegram_hanjum.py --episode 1 --dry-run
  py tools/send_telegram_hanjum.py --episode latest --dry-run
  py tools/send_telegram_hanjum.py --episode latest
"""

from __future__ import annotations

import argparse
import html
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Dict, List, Optional, Tuple


DEFAULT_SERIES_REL = Path("docs") / "knowledge" / "CEO_GAMEDEV_HANJUM_SERIES.md"
DEFAULT_EXTERNAL_ENV_PATHS = [
    Path(r"C:\Users\wjdgu\.emped_telegram.env"),
    Path.home() / ".emped_telegram.env",
]
TELEGRAM_MAX_CHARS = 4000


def configure_utf8_console() -> None:
    """Windows PowerShell cp949 환경에서도 한글/이모지 출력 시 인코딩 오류를 방지합니다."""
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def parse_env_file(path: Path) -> Dict[str, str]:
    """KEY=VALUE 형식의 로컬 env 파일을 파싱합니다."""
    values: Dict[str, str] = {}
    if not path.is_file():
        return values
    text = path.read_text(encoding="utf-8-sig")
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[len("export "):].strip()
        if "=" not in line:
            continue
        key, val = line.split("=", 1)
        key = key.strip()
        val = val.strip()
        if len(val) >= 2 and ((val[0] == '"' and val[-1] == '"') or (val[0] == "'" and val[-1] == "'")):
            val = val[1:-1]
        if key:
            values[key] = val
    return values


def load_credentials(custom_env_file: Optional[Path] = None) -> Tuple[Optional[str], Optional[str], str]:
    """환경변수 -> 외부 로컬 env 파일 순으로 Telegram 자격증명을 안전하게 로드합니다."""
    token = os.environ.get("TELEGRAM_BOT_TOKEN", "").strip() or None
    chat_id = os.environ.get("TELEGRAM_CHAT_ID", "").strip() or None
    sources: List[str] = []

    if token and chat_id:
        return token, chat_id, "environment variables (TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID)"

    if token or chat_id:
        sources.append("environment variables (partial)")

    candidates: List[Path] = []
    if custom_env_file is not None:
        candidates.append(custom_env_file)
    for p in DEFAULT_EXTERNAL_ENV_PATHS:
        if p not in candidates:
            candidates.append(p)

    for env_path in candidates:
        parsed = parse_env_file(env_path)
        if not parsed:
            continue
        used = False
        if not token and parsed.get("TELEGRAM_BOT_TOKEN"):
            token = parsed["TELEGRAM_BOT_TOKEN"].strip()
            used = True
        if not chat_id and parsed.get("TELEGRAM_CHAT_ID"):
            chat_id = parsed["TELEGRAM_CHAT_ID"].strip()
            used = True
        if used:
            sources.append(str(env_path))
        if token and chat_id:
            break

    source_desc = " + ".join(sources) if sources else "not configured"
    return token, chat_id, source_desc


def mask_secret(value: Optional[str], keep: int = 4) -> str:
    """로그 출력 시 민감한 토큰/ID가 노출되지 않도록 마스킹합니다."""
    if not value:
        return "<NOT_SET>"
    if len(value) <= keep * 2:
        return "*" * len(value)
    return f"{value[:keep]}...{value[-keep:]}"


def parse_episodes(markdown_text: str) -> List[Tuple[int, str, str]]:
    """마크다운 문서에서 Episode 번호, 제목, 텔레그램 브리핑 본문을 추출합니다."""
    heading_re = re.compile(r"^##\s+Episode\s+#?(\d+)\s*:\s*(.+?)\s*$", re.MULTILINE)
    matches = list(heading_re.finditer(markdown_text))
    if not matches:
        raise ValueError("문서에서 '## Episode #XX: ...' 형식의 회차 헤더를 찾을 수 없습니다.")

    episodes: List[Tuple[int, str, str]] = []
    for idx, match in enumerate(matches):
        ep_num = int(match.group(1))
        ep_title = match.group(2).strip()
        start_pos = match.end()
        end_pos = matches[idx + 1].start() if idx + 1 < len(matches) else len(markdown_text)
        section_body = markdown_text[start_pos:end_pos]

        tg_match = re.search(
            r"<!--\s*TELEGRAM_START\s*-->(.*?)<!--\s*TELEGRAM_END\s*-->",
            section_body,
            re.DOTALL,
        )
        if tg_match:
            tg_text = tg_match.group(1).strip()
        else:
            fallback_match = re.search(
                r"^###\s+①[^\n]*\n(.*?)(?=^###\s+|^---\s*$|\Z)",
                section_body,
                re.DOTALL | re.MULTILINE,
            )
            if not fallback_match:
                raise ValueError(f"Episode #{ep_num:02d}에서 텔레그램 브리핑 섹션을 찾을 수 없습니다.")
            tg_text = fallback_match.group(1).strip()

        if not tg_text:
            raise ValueError(f"Episode #{ep_num:02d}의 텔레그램 브리핑 본문이 비어 있습니다.")

        episodes.append((ep_num, ep_title, tg_text))

    return episodes


def select_episode(episodes: List[Tuple[int, str, str]], selector: str) -> Tuple[int, str, str]:
    """--episode 인자('latest' 또는 번호)에 맞는 회차를 선택합니다."""
    norm = selector.strip().lower().lstrip("#")
    if norm == "latest":
        return max(episodes, key=lambda item: item[0])
    try:
        target_num = int(norm)
    except ValueError as exc:
        raise ValueError(f"잘못된 --episode 값입니다: '{selector}' ('latest' 또는 숫자 입력)") from exc

    for ep in episodes:
        if ep[0] == target_num:
            return ep
    available = ", ".join(f"#{ep[0]:02d}" for ep in episodes)
    raise ValueError(f"Episode #{target_num:02d}를 찾을 수 없습니다. 현재 수록된 회차: {available}")


def markdown_to_telegram_html(md_text: str) -> str:
    """간단한 마크다운(**bold**, *italic*, `code`)을 Telegram HTML 모드로 안전하게 변환합니다.

    언더스코어(_)가 포함된 파일명(예: fighter_base.gd)이나 별표(*) 때문에
    Telegram Markdown 파서가 400 오류를 일으키지 않도록 HTML 태그로 변환합니다.
    """
    code_spans: List[str] = []

    def _stash_code(match: re.Match[str]) -> str:
        code_spans.append(html.escape(match.group(1), quote=False))
        return f"\x00CODE{len(code_spans) - 1}\x00"

    text = re.sub(r"`([^`\n]+)`", _stash_code, md_text)
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)
    text = re.sub(r"(?<!\*)\*(?!\s)([^\*\n]+?)(?<!\s)\*(?!\*)", r"<i>\1</i>", text)

    def _restore_code(match: re.Match[str]) -> str:
        idx = int(match.group(1))
        return f"<code>{code_spans[idx]}</code>"

    text = re.sub(r"\x00CODE(\d+)\x00", _restore_code, text)
    return text.strip()


def markdown_to_plain_text(md_text: str) -> str:
    """순수 텍스트 미리보기/발송용으로 마크다운 기호만 정리합니다."""
    text = re.sub(r"`([^`\n]+)`", r"\1", md_text)
    text = re.sub(r"\*\*(.+?)\*\*", r"\1", text)
    return text.strip()


def split_telegram_chunks(text: str, max_chars: int = TELEGRAM_MAX_CHARS) -> List[str]:
    """Telegram 4096자 제한을 넘기지 않도록 문단 경계 기준으로 메시지를 분할합니다."""
    if len(text) <= max_chars:
        return [text]

    chunks: List[str] = []
    current = ""
    for para in text.split("\n\n"):
        candidate = f"{current}\n\n{para}" if current else para
        if len(candidate) <= max_chars:
            current = candidate
            continue

        if current:
            chunks.append(current)
            current = ""

        if len(para) <= max_chars:
            current = para
        else:
            # 단일 문단이 너무 긴 경우 줄 단위로 분할
            for line in para.splitlines():
                line_cand = f"{current}\n{line}" if current else line
                if len(line_cand) <= max_chars:
                    current = line_cand
                else:
                    if current:
                        chunks.append(current)
                    current = line[:max_chars]

    if current:
        chunks.append(current)
    return chunks


def send_telegram_message(
    token: str,
    chat_id: str,
    text: str,
    parse_mode: Optional[str],
    timeout_sec: int = 15,
) -> dict:
    """Telegram Bot API sendMessage를 호출합니다."""
    url = f"https://api.telegram.org/bot{token}/sendMessage"
    payload: Dict[str, object] = {
        "chat_id": chat_id,
        "text": text,
        "disable_web_page_preview": True,
    }
    if parse_mode:
        payload["parse_mode"] = parse_mode

    body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": "application/json; charset=utf-8"},
        method="POST",
    )

    try:
        with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            data = json.loads(raw)
    except urllib.error.HTTPError as err:
        err_body = err.read().decode("utf-8", errors="replace")
        safe_msg = err_body.replace(token, "<REDACTED_TOKEN>")
        raise RuntimeError(f"Telegram API HTTP {err.code}: {safe_msg}") from err
    except urllib.error.URLError as err:
        safe_reason = str(err.reason).replace(token, "<REDACTED_TOKEN>")
        raise RuntimeError(f"Telegram API 연결 오류: {safe_reason}") from err

    if not data.get("ok"):
        raise RuntimeError(f"Telegram API 응답 실패: {json.dumps(data, ensure_ascii=False)}")
    return data


def build_arg_parser() -> argparse.ArgumentParser:
    repo_root = Path(__file__).resolve().parent.parent
    default_series = repo_root / DEFAULT_SERIES_REL

    parser = argparse.ArgumentParser(
        description="EMPED [CEO 지식 도우미] 오늘의 한줌 — 텔레그램 브리핑 자동 발송기",
    )
    parser.add_argument(
        "--episode",
        default="latest",
        help="발송할 회차 ('latest' 또는 숫자 예: 1, 2). 기본값: latest",
    )
    parser.add_argument(
        "--series-file",
        type=Path,
        default=default_series,
        help=f"시리즈 마크다운 경로 (기본값: {default_series})",
    )
    parser.add_argument(
        "--env-file",
        type=Path,
        default=None,
        help="추가로 읽을 외부 .env 파일 경로 (기본: C:\\Users\\wjdgu\\.emped_telegram.env)",
    )
    parser.add_argument(
        "--parse-mode",
        choices=("HTML", "plain"),
        default="HTML",
        help="Telegram 전송 포맷 ('HTML' 권장 또는 'plain'). 기본값: HTML",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="실제로 텔레그램 API를 호출하지 않고 페이로드 미리보기만 출력합니다.",
    )
    return parser


def main(argv: Optional[List[str]] = None) -> int:
    configure_utf8_console()
    parser = build_arg_parser()
    args = parser.parse_args(argv)

    series_path: Path = args.series_file
    if not series_path.is_file():
        print(f"[ERROR] 시리즈 문서를 찾을 수 없습니다: {series_path}", file=sys.stderr)
        return 1

    md_text = series_path.read_text(encoding="utf-8")
    try:
        episodes = parse_episodes(md_text)
        ep_num, ep_title, tg_raw = select_episode(episodes, args.episode)
    except ValueError as err:
        print(f"[ERROR] {err}", file=sys.stderr)
        return 1

    if args.parse_mode == "HTML":
        formatted_text = markdown_to_telegram_html(tg_raw)
        api_parse_mode: Optional[str] = "HTML"
    else:
        formatted_text = markdown_to_plain_text(tg_raw)
        api_parse_mode = None

    chunks = split_telegram_chunks(formatted_text)
    token, chat_id, cred_source = load_credentials(args.env_file)

    if args.dry_run:
        print("=== [EMPED CEO 지식 도우미 · 오늘의 한줌 DRY-RUN] ===")
        print(f"Series File : {series_path}")
        print(f"Episode     : #{ep_num:02d} — {ep_title}")
        print(f"Parse Mode  : {args.parse_mode}")
        print(f"Chunks      : {len(chunks)} (chars: {[len(c) for c in chunks]})")
        print(f"Credentials : {cred_source}")
        print(f"  BOT_TOKEN : {mask_secret(token)}")
        print(f"  CHAT_ID   : {mask_secret(chat_id, keep=2)}")
        print("--------------------------------------------------------")
        for idx, chunk in enumerate(chunks, start=1):
            preview_payload = {
                "chat_id": mask_secret(chat_id, keep=2) if chat_id else "<TELEGRAM_CHAT_ID>",
                "parse_mode": api_parse_mode,
                "disable_web_page_preview": True,
                "text": chunk,
            }
            print(f"[Payload Preview #{idx}/{len(chunks)}]")
            print(json.dumps(preview_payload, ensure_ascii=False, indent=2))
            print("--------------------------------------------------------")
            print(f"[Rendered Message #{idx}/{len(chunks)}]")
            print(chunk)
        print("=== DRY-RUN COMPLETE (EXIT=0) ===")
        return 0

    if not token or not chat_id:
        print(
            "[ERROR] TELEGRAM_BOT_TOKEN 또는 TELEGRAM_CHAT_ID가 설정되지 않았습니다.\n"
            "다음 중 하나를 설정한 뒤 다시 실행하세요:\n"
            "  1) 환경변수 TELEGRAM_BOT_TOKEN / TELEGRAM_CHAT_ID 설정\n"
            "  2) 레포 외부 파일 C:\\Users\\wjdgu\\.emped_telegram.env 에 KEY=VALUE 형식으로 저장\n"
            "     예:\n"
            "       TELEGRAM_BOT_TOKEN=123456:ABC...\n"
            "       TELEGRAM_CHAT_ID=-100...\n"
            "(테스트 미리보기는 --dry-run 옵션을 사용하세요.)",
            file=sys.stderr,
        )
        return 1

    print(f"[SEND] Episode #{ep_num:02d} ({ep_title}) -> {len(chunks)} chunk(s) via {cred_source}")
    for idx, chunk in enumerate(chunks, start=1):
        try:
            res = send_telegram_message(token, chat_id, chunk, api_parse_mode)
            msg_id = res.get("result", {}).get("message_id")
            print(f"  [OK] Chunk {idx}/{len(chunks)} sent (message_id={msg_id})")
        except RuntimeError as err:
            print(f"  [ERROR] Chunk {idx}/{len(chunks)} failed: {err}", file=sys.stderr)
            return 1

    print("[DONE] 오늘의 한줌 텔레그램 발송 완료!")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
