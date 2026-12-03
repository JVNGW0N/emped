#!/usr/bin/env python3
"""
BioForge Studio (HeroCraft) — Route C Cloud Image-to-3D Fetcher & Gate Runner
Owner: #4 3D Pipeline Chief Architect

Security & P0 Guardrails:
1. Pure Python 3 standard library only (zero third-party pip dependencies).
2. Reads API keys EXCLUSIVELY from `~/.emped_3d_keys.env` (`Path.home() / ".emped_3d_keys.env"`).
3. Secret values (`FAL_KEY`, `TRIPO_API_KEY`) are NEVER printed to stdout, stderr, logs,
   HTTP error bodies, exception tracebacks, or output metadata JSON files.
4. Automatically saves downloaded `.glb` + sanitized metadata JSON into
   `C:/dev/emped_videos/cloud_3d_raw/` (outside the Git repository) and invokes
   `tools/char_pipeline_scaffold.py validate-glb` immediately after download.
5. Contains 0% primitive geometry generation (`bpy`) and 0% 2D procedural face drawing (`PIL`).

Usage:
  py tools/cloud_3d_fetch.py --check-keys
  py tools/cloud_3d_fetch.py --self-test
  py tools/cloud_3d_fetch.py fal-rodin --image <path_or_url> --name <slug> [--extra-images ...]
  py tools/cloud_3d_fetch.py fal-hunyuan --image <path_or_url> --name <slug>
  py tools/cloud_3d_fetch.py tripo-v3 --image <path_or_url> --name <slug> [--model-version v3.0|v2.5]
"""

from __future__ import annotations

import argparse
import base64
import datetime as dt
import hashlib
import http.server
import io
import json
import mimetypes
import re
import socketserver
import struct
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Sequence, Tuple

KEY_ENV_FILENAME = ".emped_3d_keys.env"
KEY_ENV_DISPLAY = "~/.emped_3d_keys.env"
REQUIRED_KEY_NAMES: Tuple[str, ...] = ("FAL_KEY", "TRIPO_API_KEY")

DEFAULT_RAW_OUT_DIR = Path("C:/dev/emped_videos/cloud_3d_raw")
DEFAULT_FAL_QUEUE_BASE = "https://queue.fal.run"
DEFAULT_TRIPO_V2_BASE = "https://api.tripo3d.ai/v2/openapi"
DEFAULT_TRIPO_V3_BASE = "https://openapi.tripo3d.ai/v3"

TRIPO_MODEL_VERSION_ALIASES: Dict[str, str] = {
    "v3.0": "v3.0-20250812",
    "v2.5": "v2.5-20250123",
}

# Generic credential patterns scrubbed in addition to exact loaded secret values
GENERIC_SECRET_PATTERNS: Tuple[re.Pattern[str], ...] = (
    re.compile(r"(Authorization\s*:\s*(?:Key|Bearer)\s+)[^\s\"',}]+", re.IGNORECASE),
    re.compile(r"\btsk_[A-Za-z0-9_\-]{8,}\b"),
    re.compile(
        r"\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}:[A-Za-z0-9_\-]{8,}\b"
    ),
    re.compile(r"((?:FAL_KEY|TRIPO_API_KEY)\s*=\s*)[^\s\"',;]+", re.IGNORECASE),
)


class SecretRedactor:
    """Guarantees loaded API secrets never leak into logs, exceptions, or JSON files."""

    def __init__(self, secrets: Iterable[str] = ()) -> None:
        cleaned = sorted(
            {s.strip() for s in secrets if isinstance(s, str) and len(s.strip()) >= 4},
            key=len,
            reverse=True,
        )
        self._secrets: Tuple[str, ...] = tuple(cleaned)

    def redact(self, text: Any) -> str:
        raw = str(text) if text is not None else ""
        if not raw:
            return ""
        masked = raw
        for secret in self._secrets:
            if secret in masked:
                masked = masked.replace(secret, "[REDACTED_SECRET]")
        for pattern in GENERIC_SECRET_PATTERNS:
            if pattern.groups >= 1:
                masked = pattern.sub(r"\1[REDACTED_SECRET]", masked)
            else:
                masked = pattern.sub("[REDACTED_SECRET]", masked)
        return masked

    def redact_obj(self, value: Any) -> Any:
        if isinstance(value, str):
            if value.startswith("data:") and ";base64," in value:
                prefix = value.split(";base64,", 1)[0]
                return f"{prefix};base64,[OMITTED_BASE64_IMAGE]"
            return self.redact(value)
        if isinstance(value, dict):
            return {self.redact(k): self.redact_obj(v) for k, v in value.items()}
        if isinstance(value, list):
            return [self.redact_obj(item) for item in value]
        if isinstance(value, tuple):
            return [self.redact_obj(item) for item in value]
        return value


class Cloud3DFetchError(RuntimeError):
    """Raised when key loading, HTTP API calls, polling, or GLB validation fails."""


def resolve_default_key_env_path() -> Path:
    return Path.home() / KEY_ENV_FILENAME


def load_keys_from_env_file(env_path: Optional[Path] = None) -> Tuple[Dict[str, str], bool]:
    """
    Parse `~/.emped_3d_keys.env` safely without `os.environ` side effects or secret logging.
    Returns `(keys_dict, file_exists)`.
    """
    target = env_path if env_path is not None else resolve_default_key_env_path()
    keys: Dict[str, str] = {k: "" for k in REQUIRED_KEY_NAMES}
    if not target.is_file():
        return keys, False

    content = target.read_text(encoding="utf-8", errors="replace")
    for raw_line in content.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[len("export ") :].strip()
        if "=" not in line:
            continue
        k_raw, v_raw = line.split("=", 1)
        k = k_raw.strip()
        if k not in keys:
            continue
        val = v_raw.strip()
        if len(val) >= 2 and ((val[0] == '"' and val[-1] == '"') or (val[0] == "'" and val[-1] == "'")):
            val = val[1:-1].strip()
        elif " #" in val:
            val = val.split(" #", 1)[0].strip()
        keys[k] = val
    return keys, True


def sanitize_slug(raw_slug: str) -> str:
    cleaned = re.sub(r"[^a-zA-Z0-9_\-]+", "_", raw_slug.strip()).strip("_-").lower()
    if not cleaned:
        raise Cloud3DFetchError("INVALID_NAME_SLUG: --name must contain at least one alphanumeric character.")
    return cleaned


def is_http_url(path_or_url: str) -> bool:
    parsed = urllib.parse.urlparse(path_or_url.strip())
    return parsed.scheme.lower() in ("http", "https") and bool(parsed.netloc)


def image_to_data_uri_or_url(path_or_url: str) -> Tuple[str, str]:
    """
    Convert a local image file into a `data:<mime>;base64,...` URI for fal.ai JSON endpoints,
    or return an `http(s)://` URL directly. Also returns a safe source descriptor for metadata.
    """
    clean = path_or_url.strip()
    if is_http_url(clean):
        return clean, clean

    img_path = Path(clean)
    if not img_path.is_file():
        raise Cloud3DFetchError(f"INPUT_IMAGE_NOT_FOUND: Local image does not exist: {img_path.name}")

    mime_type, _ = mimetypes.guess_type(img_path.name)
    if not mime_type or not mime_type.startswith("image/"):
        ext = img_path.suffix.lower().lstrip(".")
        mime_type = f"image/{'jpeg' if ext in ('jpg', 'jpeg') else (ext or 'png')}"

    encoded = base64.b64encode(img_path.read_bytes()).decode("ascii")
    return f"data:{mime_type};base64,{encoded}", f"local_file:{img_path.name}"


def load_image_bytes_and_ext(path_or_url: str, redactor: SecretRedactor, timeout: float = 60.0) -> Tuple[bytes, str, str]:
    """Read image bytes + normalized extension (`png`/`jpg`/`webp`) from local path or HTTP(S) URL."""
    clean = path_or_url.strip()
    if is_http_url(clean):
        raw_bytes = http_get_bytes(clean, headers={}, redactor=redactor, timeout=timeout)
        parsed_path = urllib.parse.urlparse(clean).path
        ext = Path(parsed_path).suffix.lower().lstrip(".")
        if ext in ("jpeg", "jpg"):
            ext = "jpg"
        elif ext not in ("png", "webp"):
            ext = "png"
        return raw_bytes, ext, clean

    img_path = Path(clean)
    if not img_path.is_file():
        raise Cloud3DFetchError(f"INPUT_IMAGE_NOT_FOUND: Local image does not exist: {img_path.name}")
    ext = img_path.suffix.lower().lstrip(".")
    if ext in ("jpeg", "jpg"):
        ext = "jpg"
    elif ext not in ("png", "webp"):
        ext = "png"
    return img_path.read_bytes(), ext, f"local_file:{img_path.name}"


def _safe_read_http_error_body(err: urllib.error.HTTPError, redactor: SecretRedactor) -> str:
    try:
        body = err.read().decode("utf-8", errors="replace")
    except Exception:
        body = ""
    return redactor.redact(body[:600])


def http_json_request(
    method: str,
    url: str,
    headers: Dict[str, str],
    payload: Optional[Dict[str, Any]],
    redactor: SecretRedactor,
    timeout: float = 60.0,
) -> Tuple[int, Dict[str, Any]]:
    body_bytes: Optional[bytes] = None
    req_headers = {"Accept": "application/json", "User-Agent": "BioForge-Cloud3DFetch/1.0"}
    req_headers.update(headers)
    if payload is not None:
        body_bytes = json.dumps(payload).encode("utf-8")
        req_headers.setdefault("Content-Type", "application/json")

    req = urllib.request.Request(url=url, data=body_bytes, headers=req_headers, method=method.upper())
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            status_code = int(getattr(resp, "status", 200))
            raw = resp.read().decode("utf-8", errors="replace")
            parsed = json.loads(raw) if raw.strip() else {}
            if not isinstance(parsed, dict):
                raise Cloud3DFetchError(f"INVALID_JSON_OBJECT from {redactor.redact(url)}")
            return status_code, parsed
    except urllib.error.HTTPError as err:
        detail = _safe_read_http_error_body(err, redactor)
        raise Cloud3DFetchError(
            f"HTTP_ERROR status={err.code} url={redactor.redact(url)} detail={detail}"
        ) from None
    except urllib.error.URLError as err:
        raise Cloud3DFetchError(
            f"NETWORK_ERROR url={redactor.redact(url)} reason={redactor.redact(err.reason)}"
        ) from None
    except json.JSONDecodeError as err:
        raise Cloud3DFetchError(
            f"JSON_DECODE_ERROR url={redactor.redact(url)} msg={redactor.redact(err)}"
        ) from None


def http_multipart_upload(
    url: str,
    headers: Dict[str, str],
    field_name: str,
    filename: str,
    content_type: str,
    file_bytes: bytes,
    redactor: SecretRedactor,
    timeout: float = 90.0,
) -> Tuple[int, Dict[str, Any]]:
    boundary = f"----BioForgeBoundary{uuid.uuid4().hex}"
    buf = io.BytesIO()
    buf.write(f"--{boundary}\r\n".encode("utf-8"))
    buf.write(
        f'Content-Disposition: form-data; name="{field_name}"; filename="{filename}"\r\n'.encode("utf-8")
    )
    buf.write(f"Content-Type: {content_type}\r\n\r\n".encode("utf-8"))
    buf.write(file_bytes)
    buf.write(f"\r\n--{boundary}--\r\n".encode("utf-8"))
    body = buf.getvalue()

    req_headers = {
        "Accept": "application/json",
        "User-Agent": "BioForge-Cloud3DFetch/1.0",
        "Content-Type": f"multipart/form-data; boundary={boundary}",
    }
    req_headers.update(headers)
    req = urllib.request.Request(url=url, data=body, headers=req_headers, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            status_code = int(getattr(resp, "status", 200))
            raw = resp.read().decode("utf-8", errors="replace")
            parsed = json.loads(raw) if raw.strip() else {}
            if not isinstance(parsed, dict):
                raise Cloud3DFetchError(f"INVALID_UPLOAD_JSON from {redactor.redact(url)}")
            return status_code, parsed
    except urllib.error.HTTPError as err:
        detail = _safe_read_http_error_body(err, redactor)
        raise Cloud3DFetchError(
            f"HTTP_UPLOAD_ERROR status={err.code} url={redactor.redact(url)} detail={detail}"
        ) from None
    except urllib.error.URLError as err:
        raise Cloud3DFetchError(
            f"NETWORK_UPLOAD_ERROR url={redactor.redact(url)} reason={redactor.redact(err.reason)}"
        ) from None


def http_get_bytes(
    url: str,
    headers: Dict[str, str],
    redactor: SecretRedactor,
    timeout: float = 180.0,
) -> bytes:
    req_headers = {"User-Agent": "BioForge-Cloud3DFetch/1.0"}
    req_headers.update(headers)
    req = urllib.request.Request(url=url, headers=req_headers, method="GET")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.read()
    except urllib.error.HTTPError as err:
        detail = _safe_read_http_error_body(err, redactor)
        raise Cloud3DFetchError(
            f"HTTP_DOWNLOAD_ERROR status={err.code} url={redactor.redact(url)} detail={detail}"
        ) from None
    except urllib.error.URLError as err:
        raise Cloud3DFetchError(
            f"NETWORK_DOWNLOAD_ERROR url={redactor.redact(url)} reason={redactor.redact(err.reason)}"
        ) from None


def _extract_fal_glb_url(result_json: Dict[str, Any]) -> str:
    """Locate `.glb` URL across fal.ai Rodin & Hunyuan3D response envelopes."""
    candidates: List[Any] = [
        result_json.get("model_mesh"),
        result_json.get("glb"),
        result_json.get("mesh"),
        result_json.get("model"),
    ]
    data_sub = result_json.get("data")
    if isinstance(data_sub, dict):
        candidates.extend(
            [
                data_sub.get("model_mesh"),
                data_sub.get("glb"),
                data_sub.get("mesh"),
                data_sub.get("model"),
                data_sub.get("url"),
            ]
        )
    output_sub = result_json.get("output")
    if isinstance(output_sub, dict):
        candidates.extend([output_sub.get("model_mesh"), output_sub.get("glb"), output_sub.get("url")])
    candidates.append(result_json.get("url"))

    for item in candidates:
        if isinstance(item, str) and is_http_url(item):
            return item
        if isinstance(item, dict):
            u = item.get("url")
            if isinstance(u, str) and is_http_url(u):
                return u
    raise Cloud3DFetchError("FAL_MISSING_GLB_URL: Completed fal.ai payload did not include a valid model_mesh URL.")


def _extract_tripo_glb_url(task_data: Dict[str, Any]) -> str:
    """Locate `.glb` URL across Tripo v2/v3 task output schemas."""
    output_obj = task_data.get("output")
    result_obj = task_data.get("result")
    candidates: List[Any] = []
    if isinstance(output_obj, dict):
        candidates.extend(
            [
                output_obj.get("pbr_model"),
                output_obj.get("model"),
                output_obj.get("base_model"),
                output_obj.get("model_url"),
                output_obj.get("glb"),
            ]
        )
    if isinstance(result_obj, dict):
        candidates.extend(
            [
                result_obj.get("pbr_model"),
                result_obj.get("model"),
                result_obj.get("base_model"),
                result_obj.get("model_url"),
            ]
        )
    for item in candidates:
        if isinstance(item, str) and is_http_url(item):
            return item
        if isinstance(item, dict):
            u = item.get("url")
            if isinstance(u, str) and is_http_url(u):
                return u
    raise Cloud3DFetchError("TRIPO_MISSING_GLB_URL: Succeeded Tripo task did not include pbr_model/model URL.")


def run_validate_glb_gate(
    glb_path: Path,
    asset_type: str,
    min_vertices: int,
    redactor: SecretRedactor,
    scaffold_script: Optional[Path] = None,
) -> Tuple[int, Dict[str, Any], str]:
    """
    Invoke `tools/char_pipeline_scaffold.py validate-glb <glb_path> --json` and verify EXIT=0.
    """
    script_path = (
        scaffold_script
        if scaffold_script is not None
        else Path(__file__).resolve().parent / "char_pipeline_scaffold.py"
    )
    if not script_path.is_file():
        raise Cloud3DFetchError(f"MISSING_VALIDATOR_SCRIPT: {script_path.name} not found.")

    cmd = [
        sys.executable,
        str(script_path),
        "validate-glb",
        str(glb_path),
        "--asset-type",
        asset_type,
        "--min-vertices",
        str(min_vertices),
        "--json",
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    stdout_clean = redactor.redact(proc.stdout.strip())
    stderr_clean = redactor.redact(proc.stderr.strip())

    parsed_report: Dict[str, Any] = {}
    if stdout_clean:
        try:
            parsed_report = json.loads(stdout_clean)
        except json.JSONDecodeError:
            parsed_report = {"raw_stdout": stdout_clean}

    summary = (
        f"VALIDATE_GLB_EXIT={proc.returncode} passed={parsed_report.get('passed')} "
        f"verts={parsed_report.get('vertex_count')} uv0={parsed_report.get('has_all_uv0')}"
    )
    if stderr_clean:
        summary += f" stderr={stderr_clean}"
    return proc.returncode, parsed_report, summary


def _persist_glb_and_validate(
    *,
    engine_id: str,
    slug: str,
    glb_bytes: bytes,
    out_dir: Path,
    asset_type: str,
    min_vertices: int,
    request_meta: Dict[str, Any],
    response_meta: Dict[str, Any],
    redactor: SecretRedactor,
) -> Tuple[Path, Path, int]:
    out_dir.mkdir(parents=True, exist_ok=True)
    glb_path = out_dir / f"{slug}.glb"
    meta_path = out_dir / f"{slug}_meta.json"

    glb_path.write_bytes(glb_bytes)
    sha256_hex = hashlib.sha256(glb_bytes).hexdigest()

    val_code, val_report, val_summary = run_validate_glb_gate(
        glb_path=glb_path,
        asset_type=asset_type,
        min_vertices=min_vertices,
        redactor=redactor,
    )

    now_kst = dt.datetime.now(dt.timezone(dt.timedelta(hours=9))).isoformat(timespec="seconds")
    meta_doc = {
        "schema_version": "1.0",
        "fetched_at_kst": now_kst,
        "engine": engine_id,
        "slug": slug,
        "glb_path": str(glb_path).replace("\\", "/"),
        "byte_size": len(glb_bytes),
        "sha256": sha256_hex,
        "request": redactor.redact_obj(request_meta),
        "provider_response": redactor.redact_obj(response_meta),
        "validate_glb": {
            "exit_code": val_code,
            "report": redactor.redact_obj(val_report),
        },
        "art_audit_status": "AWAITING_BLENDER_RIG_AND_ART_AUDIT",
    }
    meta_path.write_text(json.dumps(meta_doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    print(redactor.redact(f"SAVED_GLB={glb_path} bytes={len(glb_bytes)} sha256={sha256_hex}"))
    print(redactor.redact(f"SAVED_META={meta_path}"))
    print(redactor.redact(val_summary))
    return glb_path, meta_path, val_code


def execute_fal_queue_job(
    *,
    endpoint_path: str,
    engine_label: str,
    fal_key: str,
    payload: Dict[str, Any],
    source_summary: Dict[str, Any],
    slug: str,
    out_dir: Path,
    asset_type: str,
    min_vertices: int,
    poll_interval: float,
    timeout: float,
    fal_base_url: str,
    redactor: SecretRedactor,
) -> int:
    if not fal_key:
        raise Cloud3DFetchError(
            f"MISSING_FAL_KEY: Populate FAL_KEY in {KEY_ENV_DISPLAY} before calling {engine_label}."
        )

    base = fal_base_url.rstrip("/")
    submit_url = f"{base}/{endpoint_path.lstrip('/')}"
    auth_headers = {"Authorization": f"Key {fal_key}"}

    print(redactor.redact(f"[{engine_label}] Submitting job slug={slug} to {submit_url} ..."))
    _, submit_json = http_json_request(
        method="POST",
        url=submit_url,
        headers=auth_headers,
        payload=payload,
        redactor=redactor,
        timeout=90.0,
    )

    # Handle immediate synchronous result if returned directly
    if isinstance(submit_json.get("model_mesh"), dict):
        final_json = submit_json
        request_id = str(submit_json.get("request_id", "sync"))
    else:
        request_id = str(submit_json.get("request_id", "")).strip()
        if not request_id:
            raise Cloud3DFetchError(f"[{engine_label}] FAL_SUBMIT_FAILED: Missing request_id in queue response.")

        # Prefer authoritative status_url / response_url returned by fal.ai Queue API
        segments = [s for s in endpoint_path.strip("/").split("/") if s]
        app_prefix = "/".join(segments[:2]) if len(segments) >= 2 else endpoint_path.strip("/")
        status_url = str(
            submit_json.get("status_url") or f"{base}/{app_prefix}/requests/{request_id}/status"
        )
        response_url = str(
            submit_json.get("response_url") or f"{base}/{app_prefix}/requests/{request_id}"
        )

        deadline = time.monotonic() + timeout
        while True:
            if time.monotonic() > deadline:
                raise Cloud3DFetchError(
                    f"[{engine_label}] FAL_POLL_TIMEOUT: request_id={request_id} exceeded {timeout:.0f}s."
                )
            _, status_json = http_json_request(
                method="GET",
                url=status_url,
                headers=auth_headers,
                payload=None,
                redactor=redactor,
                timeout=60.0,
            )
            state = str(status_json.get("status", "")).upper()
            if state == "COMPLETED":
                break
            if state in ("IN_QUEUE", "IN_PROGRESS"):
                q_pos = status_json.get("queue_position", "-")
                print(redactor.redact(f"[{engine_label}] request_id={request_id} status={state} queue_pos={q_pos}"))
                time.sleep(max(0.05, poll_interval))
                continue
            raise Cloud3DFetchError(
                f"[{engine_label}] FAL_JOB_FAILED: request_id={request_id} state={state} "
                f"detail={redactor.redact(json.dumps(status_json))}"
            )

        _, final_json = http_json_request(
            method="GET",
            url=response_url,
            headers=auth_headers,
            payload=None,
            redactor=redactor,
            timeout=90.0,
        )

    glb_url = _extract_fal_glb_url(final_json)
    glb_bytes = http_get_bytes(glb_url, headers={}, redactor=redactor, timeout=180.0)

    _, _, val_code = _persist_glb_and_validate(
        engine_id=engine_label,
        slug=slug,
        glb_bytes=glb_bytes,
        out_dir=out_dir,
        asset_type=asset_type,
        min_vertices=min_vertices,
        request_meta={"endpoint": endpoint_path, "request_id": request_id, **source_summary},
        response_meta=final_json,
        redactor=redactor,
    )
    return 0 if val_code == 0 else val_code


def execute_tripo_job(
    *,
    tripo_key: str,
    image_arg: str,
    slug: str,
    model_version_arg: str,
    pbr: bool,
    quad: bool,
    face_limit: Optional[int],
    out_dir: Path,
    asset_type: str,
    min_vertices: int,
    poll_interval: float,
    timeout: float,
    tripo_base_url: str,
    redactor: SecretRedactor,
) -> int:
    if not tripo_key:
        raise Cloud3DFetchError(
            f"MISSING_TRIPO_API_KEY: Populate TRIPO_API_KEY in {KEY_ENV_DISPLAY} before calling tripo-v3."
        )

    resolved_model_ver = TRIPO_MODEL_VERSION_ALIASES.get(model_version_arg, model_version_arg)
    auth_headers = {"Authorization": f"Bearer {tripo_key}"}
    img_bytes, img_ext, source_desc = load_image_bytes_and_ext(image_arg, redactor=redactor)
    mime_type = "image/jpeg" if img_ext == "jpg" else f"image/{img_ext}"

    base = tripo_base_url.rstrip("/")
    use_v3_schema = base.endswith("/v3")

    # 1. Upload source image to obtain image_token / file_token (auto-failover to v3 if v2 returns 410 Gone)
    upload_url = f"{base}/upload"
    print(redactor.redact(f"[tripo-v3] Uploading {source_desc} ({len(img_bytes)} bytes) to {upload_url} ..."))
    try:
        _, upload_json = http_multipart_upload(
            url=upload_url,
            headers=auth_headers,
            field_name="file",
            filename=f"{slug}.{img_ext}",
            content_type=mime_type,
            file_bytes=img_bytes,
            redactor=redactor,
        )
    except Cloud3DFetchError as exc:
        if (not use_v3_schema) and base == DEFAULT_TRIPO_V2_BASE and ("status=410" in str(exc) or "status=404" in str(exc)):
            base = DEFAULT_TRIPO_V3_BASE
            use_v3_schema = True
            upload_url = f"{base}/upload"
            _, upload_json = http_multipart_upload(
                url=upload_url,
                headers=auth_headers,
                field_name="file",
                filename=f"{slug}.{img_ext}",
                content_type=mime_type,
                file_bytes=img_bytes,
                redactor=redactor,
            )
        else:
            raise

    if upload_json.get("code", 0) not in (0, None):
        raise Cloud3DFetchError(
            f"[tripo-v3] TRIPO_UPLOAD_REJECTED: {redactor.redact(json.dumps(upload_json))}"
        )

    upload_data = upload_json.get("data") if isinstance(upload_json.get("data"), dict) else upload_json
    image_token = str(
        upload_data.get("image_token") or upload_data.get("file_token") or ""
    ).strip()
    if not image_token:
        raise Cloud3DFetchError("[tripo-v3] TRIPO_MISSING_IMAGE_TOKEN: Upload response lacked image_token/file_token.")

    # 2. Submit image_to_model task
    if use_v3_schema:
        task_url = f"{base}/generation/image-to-model"
        task_payload: Dict[str, Any] = {
            "model": resolved_model_ver,
            "file": {"type": img_ext, "file_token": image_token},
            "texture": True,
            "pbr": bool(pbr),
        }
    else:
        task_url = f"{base}/task"
        task_payload = {
            "type": "image_to_model",
            "model_version": resolved_model_ver,
            "file": {"type": img_ext, "file_token": image_token},
            "texture": True,
            "pbr": bool(pbr),
        }
    if quad:
        task_payload["quad"] = True
    if face_limit is not None and face_limit > 0:
        task_payload["face_limit"] = int(face_limit)

    _, task_resp = http_json_request(
        method="POST",
        url=task_url,
        headers=auth_headers,
        payload=task_payload,
        redactor=redactor,
        timeout=60.0,
    )
    if task_resp.get("code", 0) not in (0, None):
        raise Cloud3DFetchError(
            f"[tripo-v3] TRIPO_TASK_CREATE_REJECTED: {redactor.redact(json.dumps(task_resp))}"
        )

    task_resp_data = task_resp.get("data") if isinstance(task_resp.get("data"), dict) else task_resp
    task_id = str(task_resp_data.get("task_id") or "").strip()
    if not task_id:
        raise Cloud3DFetchError("[tripo-v3] TRIPO_MISSING_TASK_ID: Task creation response lacked task_id.")

    # 3. Poll task status
    poll_url = f"{base}/tasks/{task_id}" if use_v3_schema else f"{base}/task/{task_id}"
    deadline = time.monotonic() + timeout
    final_task_data: Dict[str, Any] = {}

    while True:
        if time.monotonic() > deadline:
            raise Cloud3DFetchError(f"[tripo-v3] TRIPO_POLL_TIMEOUT: task_id={task_id} exceeded {timeout:.0f}s.")
        _, poll_json = http_json_request(
            method="GET",
            url=poll_url,
            headers=auth_headers,
            payload=None,
            redactor=redactor,
            timeout=60.0,
        )
        if poll_json.get("code", 0) not in (0, None):
            raise Cloud3DFetchError(
                f"[tripo-v3] TRIPO_POLL_ERROR: {redactor.redact(json.dumps(poll_json))}"
            )
        t_data = poll_json.get("data") if isinstance(poll_json.get("data"), dict) else poll_json
        status_str = str(t_data.get("status", "")).lower()
        progress = t_data.get("progress", 0)
        if status_str in ("success", "succeeded", "completed"):
            final_task_data = t_data
            break
        if status_str in ("queued", "running", "pending", "in_progress", "processing"):
            print(redactor.redact(f"[tripo-v3] task_id={task_id} status={status_str} progress={progress}%"))
            time.sleep(max(0.05, poll_interval))
            continue
        raise Cloud3DFetchError(
            f"[tripo-v3] TRIPO_TASK_FAILED: task_id={task_id} status={status_str} "
            f"detail={redactor.redact(json.dumps(t_data))}"
        )

    glb_url = _extract_tripo_glb_url(final_task_data)
    glb_bytes = http_get_bytes(glb_url, headers={}, redactor=redactor, timeout=180.0)

    _, _, val_code = _persist_glb_and_validate(
        engine_id="tripo-v3",
        slug=slug,
        glb_bytes=glb_bytes,
        out_dir=out_dir,
        asset_type=asset_type,
        min_vertices=min_vertices,
        request_meta={
            "api_base": base,
            "task_id": task_id,
            "model_version_requested": model_version_arg,
            "model_version_resolved": resolved_model_ver,
            "source_image": source_desc,
            "pbr": bool(pbr),
            "quad": bool(quad),
            "face_limit": face_limit,
        },
        response_meta=final_task_data,
        redactor=redactor,
    )
    return 0 if val_code == 0 else val_code


def cmd_check_keys(env_path: Optional[Path] = None) -> int:
    keys, exists = load_keys_from_env_file(env_path)
    print(f"KEY_FILE={KEY_ENV_DISPLAY} EXISTS={'true' if exists else 'false'}")
    for k_name in REQUIRED_KEY_NAMES:
        state = "SET" if bool(keys.get(k_name, "").strip()) else "EMPTY"
        print(f"{k_name}={state}")
    return 0


def _build_mock_valid_glb_bytes(vertex_count: int = 6400) -> bytes:
    """Build a valid binary glTF 2.0 container for deterministic offline `--self-test`."""
    finger_bones: List[str] = []
    for side in ("L", "R"):
        for fname in ("thumb", "f_index", "f_middle", "f_ring", "f_pinky"):
            for seg in ("01", "02", "03"):
                finger_bones.append(f"DEF-{fname}.{seg}.{side}")
    core_bones = ["DEF-hips", "DEF-spine", "DEF-neck", "DEF-head", "DEF-hand.L", "DEF-hand.R"]
    all_bones = core_bones + finger_bones

    gltf_dict: Dict[str, Any] = {
        "asset": {"version": "2.0", "generator": "Cloud3DFetch Mock Exporter"},
        "buffers": [{"byteLength": 64}],
        "accessors": [{"componentType": 5126, "count": vertex_count, "type": "VEC3"}],
        "materials": [
            {"name": "Mat_Cloth"},
            {"name": "Mat_Skin"},
            {"name": "Mat_Hair"},
            {"name": "Mat_Metal"},
        ],
        "meshes": [
            {
                "name": "Cloud3D_HighPoly_Sculpt",
                "primitives": [
                    {
                        "attributes": {
                            "POSITION": 0,
                            "NORMAL": 0,
                            "TEXCOORD_0": 0,
                            "JOINTS_0": 0,
                            "WEIGHTS_0": 0,
                        },
                        "material": 0,
                    }
                ],
            }
        ],
        "nodes": [{"name": b} for b in all_bones] + [{"name": "Cloud3D_HighPoly_Sculpt", "mesh": 0, "skin": 0}],
        "skins": [{"name": "MockRig", "joints": list(range(len(all_bones)))}],
    }
    raw_json = json.dumps(gltf_dict, separators=(",", ":")).encode("utf-8")
    json_pad = (4 - (len(raw_json) % 4)) % 4
    json_chunk = raw_json + (b" " * json_pad)
    bin_chunk = b"\x00" * 64
    total_len = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    chunk0 = struct.pack("<II", len(json_chunk), 0x4E4F534A) + json_chunk
    chunk1 = struct.pack("<II", len(bin_chunk), 0x004E4942) + bin_chunk
    return header + chunk0 + chunk1


def run_self_test() -> int:
    """
    Deterministic offline integration test on 127.0.0.1 ephemeral port:
      1. `--check-keys` EMPTY vs SET states without leaking secrets.
      2. `fal-rodin` submit -> IN_QUEUE -> IN_PROGRESS -> COMPLETED -> GLB download -> validate-glb PASS.
      3. `fal-hunyuan` submit -> IN_QUEUE -> COMPLETED -> GLB download -> validate-glb PASS.
      4. `tripo-v3` multipart upload -> image_to_model (v3.0) -> running -> success -> GLB download -> validate-glb PASS.
      5. Secret redaction torture test on echoed HTTP 401 body & metadata JSON files.
      6. Negative `validate-glb` gate rejection when cloud GLB has insufficient vertices.
    """
    fake_fal_secret = "fal_live_secret_987654321_NEVER_PRINT"
    fake_tripo_secret = "tsk_live_secret_123456789_NEVER_PRINT"
    valid_glb = _build_mock_valid_glb_bytes(vertex_count=6400)
    lowpoly_glb = _build_mock_valid_glb_bytes(vertex_count=240)

    # Minimal valid 1x1 PNG bytes
    png_1x1 = base64.b64decode(
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC"
    )

    poll_counts: Dict[str, int] = {"rodin": 0, "hunyuan": 0, "tripo": 0}
    observed_payloads: Dict[str, Any] = {}

    class MockCloudHandler(http.server.BaseHTTPRequestHandler):
        def log_message(self, format: str, *args: Any) -> None:
            return  # Keep test output clean and deterministic

        def _send_json(self, code: int, data: Dict[str, Any]) -> None:
            raw = json.dumps(data).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def do_POST(self) -> None:
            length = int(self.headers.get("Content-Length", "0"))
            body = self.rfile.read(length) if length > 0 else b""
            auth = self.headers.get("Authorization", "")
            base_url = f"http://127.0.0.1:{self.server.server_port}"

            if self.path == "/fal-ai/hyper3d/rodin":
                if auth != f"Key {fake_fal_secret}":
                    self._send_json(401, {"error": f"Bad key echo: {fake_fal_secret} / {fake_tripo_secret}"})
                    return
                req_json = json.loads(body.decode("utf-8"))
                observed_payloads["rodin"] = req_json
                req_id = "req_rodin_001"
                self._send_json(
                    200,
                    {
                        "status": "IN_QUEUE",
                        "request_id": req_id,
                        "status_url": f"{base_url}/fal-ai/hyper3d/requests/{req_id}/status",
                        "response_url": f"{base_url}/fal-ai/hyper3d/requests/{req_id}",
                    },
                )
                return

            if self.path == "/fal-ai/hunyuan3d/v2":
                if auth != f"Key {fake_fal_secret}":
                    self._send_json(401, {"error": f"Unauthorized {fake_fal_secret}"})
                    return
                req_json = json.loads(body.decode("utf-8"))
                observed_payloads["hunyuan"] = req_json
                req_id = "req_lowpoly_999" if req_json.get("seed") == 999 else "req_hunyuan_001"
                self._send_json(
                    200,
                    {
                        "status": "IN_QUEUE",
                        "request_id": req_id,
                        "status_url": f"{base_url}/fal-ai/hunyuan3d/requests/{req_id}/status",
                        "response_url": f"{base_url}/fal-ai/hunyuan3d/requests/{req_id}",
                    },
                )
                return

            if self.path == "/v2/openapi/upload":
                if auth != f"Bearer {fake_tripo_secret}":
                    self._send_json(401, {"code": 401, "message": f"Invalid token {fake_tripo_secret}"})
                    return
                ctype = self.headers.get("Content-Type", "")
                if "multipart/form-data" not in ctype or png_1x1[:8] not in body:
                    self._send_json(400, {"code": 400, "message": "Expected multipart PNG upload"})
                    return
                self._send_json(200, {"code": 0, "data": {"image_token": "tok_tripo_img_001"}})
                return

            if self.path == "/v2/openapi/task":
                if auth != f"Bearer {fake_tripo_secret}":
                    self._send_json(401, {"code": 401, "message": "Unauthorized"})
                    return
                req_json = json.loads(body.decode("utf-8"))
                observed_payloads["tripo"] = req_json
                self._send_json(200, {"code": 0, "data": {"task_id": "task_tripo_001"}})
                return

            self._send_json(404, {"error": "unknown_post_route"})

        def do_GET(self) -> None:
            base_url = f"http://127.0.0.1:{self.server.server_port}"

            if self.path == "/fal-ai/hyper3d/requests/req_rodin_001/status":
                poll_counts["rodin"] += 1
                if poll_counts["rodin"] == 1:
                    self._send_json(200, {"status": "IN_QUEUE", "queue_position": 1})
                elif poll_counts["rodin"] == 2:
                    self._send_json(200, {"status": "IN_PROGRESS"})
                else:
                    self._send_json(200, {"status": "COMPLETED"})
                return

            if self.path == "/fal-ai/hyper3d/requests/req_rodin_001":
                self._send_json(
                    200,
                    {
                        "model_mesh": {
                            "url": f"{base_url}/downloads/valid_model.glb",
                            "content_type": "model/gltf-binary",
                            "file_name": "rodin_gen2.glb",
                        }
                    },
                )
                return

            if self.path in (
                "/fal-ai/hunyuan3d/requests/req_hunyuan_001/status",
                "/fal-ai/hunyuan3d/requests/req_lowpoly_999/status",
            ):
                poll_counts["hunyuan"] += 1
                state = "IN_QUEUE" if poll_counts["hunyuan"] == 1 else "COMPLETED"
                self._send_json(200, {"status": state})
                return

            if self.path == "/fal-ai/hunyuan3d/requests/req_hunyuan_001":
                self._send_json(
                    200,
                    {"model_mesh": {"url": f"{base_url}/downloads/valid_model.glb", "file_name": "hunyuan.glb"}},
                )
                return

            if self.path == "/fal-ai/hunyuan3d/requests/req_lowpoly_999":
                self._send_json(
                    200,
                    {"model_mesh": {"url": f"{base_url}/downloads/lowpoly_bad.glb", "file_name": "bad.glb"}},
                )
                return

            if self.path == "/v2/openapi/task/task_tripo_001":
                poll_counts["tripo"] += 1
                if poll_counts["tripo"] == 1:
                    self._send_json(200, {"code": 0, "data": {"status": "running", "progress": 55}})
                else:
                    self._send_json(
                        200,
                        {
                            "code": 0,
                            "data": {
                                "status": "success",
                                "progress": 100,
                                "output": {"pbr_model": f"{base_url}/downloads/valid_model.glb"},
                            },
                        },
                    )
                return

            if self.path == "/downloads/valid_model.glb":
                self.send_response(200)
                self.send_header("Content-Type", "model/gltf-binary")
                self.send_header("Content-Length", str(len(valid_glb)))
                self.end_headers()
                self.wfile.write(valid_glb)
                return

            if self.path == "/downloads/lowpoly_bad.glb":
                self.send_response(200)
                self.send_header("Content-Type", "model/gltf-binary")
                self.send_header("Content-Length", str(len(lowpoly_glb)))
                self.end_headers()
                self.wfile.write(lowpoly_glb)
                return

            self._send_json(404, {"error": "unknown_get_route"})

    class EphemeralThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
        daemon_threads = True

    temp_parent: Optional[str] = str(DEFAULT_RAW_OUT_DIR.parent) if DEFAULT_RAW_OUT_DIR.parent.is_dir() else None
    with tempfile.TemporaryDirectory(prefix="cloud_3d_fetch_selftest_", dir=temp_parent) as tmp:
        tmp_dir = Path(tmp)
        out_dir = tmp_dir / "cloud_out"
        img_front = tmp_dir / "concept_front.png"
        img_side = tmp_dir / "concept_side.png"
        img_front.write_bytes(png_1x1)
        img_side.write_bytes(png_1x1)

        missing_env = tmp_dir / "nonexistent.env"
        populated_env = tmp_dir / KEY_ENV_FILENAME
        populated_env.write_text(
            f"# Test keys\nFAL_KEY='{fake_fal_secret}'\nTRIPO_API_KEY=\"{fake_tripo_secret}\"\n",
            encoding="utf-8",
        )

        # 1. Verify key loading & check-keys output redaction
        empty_keys, exists_flag = load_keys_from_env_file(missing_env)
        assert not exists_flag and empty_keys["FAL_KEY"] == "" and empty_keys["TRIPO_API_KEY"] == ""
        loaded_keys, exists_flag2 = load_keys_from_env_file(populated_env)
        assert exists_flag2
        assert loaded_keys["FAL_KEY"] == fake_fal_secret
        assert loaded_keys["TRIPO_API_KEY"] == fake_tripo_secret

        redactor = SecretRedactor(loaded_keys.values())
        sample_leak = (
            f"Authorization: Key {fake_fal_secret} | Authorization: Bearer {fake_tripo_secret} | "
            f"raw={fake_fal_secret}"
        )
        scrubbed = redactor.redact(sample_leak)
        assert fake_fal_secret not in scrubbed and fake_tripo_secret not in scrubbed

        server = EphemeralThreadingServer(("127.0.0.1", 0), MockCloudHandler)
        port = server.server_port
        srv_thread = threading.Thread(target=server.serve_forever, daemon=True)
        srv_thread.start()
        mock_fal_base = f"http://127.0.0.1:{port}"
        mock_tripo_base = f"http://127.0.0.1:{port}/v2/openapi"

        try:
            # 2. Test fal-rodin (multi-image Gen-2 Quad PBR + character/prop validate-glb PASS)
            rc_rodin = main(
                [
                    "fal-rodin",
                    "--image",
                    str(img_front),
                    "--extra-images",
                    str(img_side),
                    "--name",
                    "selftest_shanks_cape",
                    "--out-dir",
                    str(out_dir),
                    "--asset-type",
                    "character",
                    "--poll-interval",
                    "0.05",
                ],
                env_path_override=populated_env,
                fal_base_override=mock_fal_base,
            )
            assert rc_rodin == 0, f"Expected fal-rodin rc=0, got {rc_rodin}"
            assert len(observed_payloads["rodin"]["input_image_urls"]) == 2
            assert observed_payloads["rodin"]["tier"] == "Gen-2"
            assert observed_payloads["rodin"]["mesh_mode"] == "Quad"
            assert observed_payloads["rodin"]["material"] == "PBR"

            # 3. Test fal-hunyuan
            rc_hunyuan = main(
                [
                    "fal-hunyuan",
                    "--image",
                    str(img_front),
                    "--name",
                    "selftest_kaido_dragon",
                    "--out-dir",
                    str(out_dir),
                    "--poll-interval",
                    "0.05",
                ],
                env_path_override=populated_env,
                fal_base_override=mock_fal_base,
            )
            assert rc_hunyuan == 0, f"Expected fal-hunyuan rc=0, got {rc_hunyuan}"
            assert observed_payloads["hunyuan"]["textured_mesh"] is True

            # 4. Test tripo-v3 (multipart upload + image_to_model v3.0 + polling + validate-glb PASS)
            rc_tripo = main(
                [
                    "tripo-v3",
                    "--image",
                    str(img_front),
                    "--name",
                    "selftest_gryphon_sword",
                    "--model-version",
                    "v3.0",
                    "--quad",
                    "--out-dir",
                    str(out_dir),
                    "--asset-type",
                    "weapon",
                    "--poll-interval",
                    "0.05",
                ],
                env_path_override=populated_env,
                tripo_base_override=mock_tripo_base,
            )
            assert rc_tripo == 0, f"Expected tripo-v3 rc=0, got {rc_tripo}"
            assert observed_payloads["tripo"]["type"] == "image_to_model"
            assert observed_payloads["tripo"]["model_version"] == TRIPO_MODEL_VERSION_ALIASES["v3.0"]
            assert observed_payloads["tripo"]["file"]["file_token"] == "tok_tripo_img_001"

            # 5. Secret redaction test on HTTP 401 error body that echoes secrets
            bad_env = tmp_dir / "bad_keys.env"
            bad_env.write_text("FAL_KEY=wrong_client_key_12345\nTRIPO_API_KEY=wrong_tripo_12345\n", encoding="utf-8")
            combined_Redactor = SecretRedactor(
                [fake_fal_secret, fake_tripo_secret, "wrong_client_key_12345", "wrong_tripo_12345"]
            )
            err_caught = False
            try:
                execute_fal_queue_job(
                    endpoint_path="fal-ai/hyper3d/rodin",
                    engine_label="fal-rodin",
                    fal_key="wrong_client_key_12345",
                    payload={"input_image_urls": ["https://example.com/a.png"]},
                    source_summary={},
                    slug="unauthorized_check",
                    out_dir=out_dir,
                    asset_type="prop",
                    min_vertices=3500,
                    poll_interval=0.05,
                    timeout=5.0,
                    fal_base_url=mock_fal_base,
                    redactor=combined_Redactor,
                )
            except Cloud3DFetchError as exc:
                err_caught = True
                err_msg = str(exc)
                assert fake_fal_secret not in err_msg
                assert fake_tripo_secret not in err_msg
                assert "wrong_client_key_12345" not in err_msg
            assert err_caught, "Expected HTTP 401 Cloud3DFetchError"

            # 6. Negative validate-glb gate check (240 verts < 3500 must fail with non-zero exit)
            poll_counts["hunyuan"] = 0
            rc_bad_glb = main(
                [
                    "fal-hunyuan",
                    "--image",
                    str(img_front),
                    "--name",
                    "selftest_rejected_lowpoly",
                    "--seed",
                    "999",
                    "--out-dir",
                    str(out_dir),
                    "--poll-interval",
                    "0.05",
                ],
                env_path_override=populated_env,
                fal_base_override=mock_fal_base,
            )
            assert rc_bad_glb != 0, "Low-poly GLB should fail validate-glb gate!"

            # Verify zero secret leakage across all generated metadata JSON files
            for meta_file in out_dir.glob("*_meta.json"):
                meta_txt = meta_file.read_text(encoding="utf-8")
                assert fake_fal_secret not in meta_txt, f"FAL secret leaked in {meta_file.name}"
                assert fake_tripo_secret not in meta_txt, f"TRIPO secret leaked in {meta_file.name}"
                assert ";base64,iVBOR" not in meta_txt, f"Raw base64 image leaked in {meta_file.name}"
        finally:
            server.shutdown()
            server.server_close()

    print("CLOUD_3D_FETCH_SELF_TEST_PASS")
    return 0


def _add_common_fetch_args(subparser: argparse.ArgumentParser, default_asset_type: str = "prop") -> None:
    subparser.add_argument(
        "--image",
        required=True,
        help="Primary 2D reference image (local file path or https:// URL).",
    )
    subparser.add_argument(
        "--name",
        required=True,
        help="Output asset slug (saved as <out-dir>/<slug>.glb and <slug>_meta.json).",
    )
    subparser.add_argument(
        "--out-dir",
        type=Path,
        default=DEFAULT_RAW_OUT_DIR,
        help=f"External raw output folder (default: {DEFAULT_RAW_OUT_DIR.as_posix()}).",
    )
    subparser.add_argument(
        "--asset-type",
        choices=("prop", "weapon", "character"),
        default=default_asset_type,
        help="Category passed to `char_pipeline_scaffold.py validate-glb` (default: prop for raw unrigged AI sculpts).",
    )
    subparser.add_argument(
        "--min-vertices",
        type=int,
        default=3500,
        help="Minimum vertex threshold passed to `validate-glb` (default: 3500).",
    )
    subparser.add_argument(
        "--poll-interval",
        type=float,
        default=3.0,
        help="Queue polling interval in seconds (default: 3.0).",
    )
    subparser.add_argument(
        "--timeout",
        type=float,
        default=600.0,
        help="Maximum queue wait timeout in seconds (default: 600).",
    )


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="BioForge HeroCraft Route C Cloud Image-to-3D CLI (fal.ai Rodin Gen-2 / Hunyuan3D-2 / Tripo3D v3.0)"
    )
    parser.add_argument(
        "--check-keys",
        action="store_true",
        help=f"Safely report SET/EMPTY key status from {KEY_ENV_DISPLAY} without printing key values.",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run deterministic offline self-test suite across all 3 cloud engines + key masking + validate-glb.",
    )

    sub = parser.add_subparsers(dest="command")

    # 1. fal-rodin (`fal-ai/hyper3d/rodin`)
    p_rodin = sub.add_parser(
        "fal-rodin",
        help="Generate clean-Quad PBR `.glb` via fal.ai Hyper3D Rodin Gen-2 (`fal-ai/hyper3d/rodin`).",
    )
    _add_common_fetch_args(p_rodin)
    p_rodin.add_argument(
        "--extra-images",
        nargs="*",
        default=[],
        help="Optional multi-view reference images (side/back/3-quarter, up to 4 extra images).",
    )
    p_rodin.add_argument(
        "--tier",
        choices=("Gen-2", "Regular", "Sketch", "Gen-2.5-Minimum", "Gen-2.5-Extreme-Low", "Gen-2.5-Low", "Gen-2.5-High"),
        default="Gen-2",
        help="Hyper3D Rodin generation tier (default: Gen-2).",
    )
    p_rodin.add_argument(
        "--mesh-mode",
        choices=("Quad", "Raw"),
        default="Quad",
        help="Topology mode: Quad (clean animation/retopo friendly) or Raw (dense triangles).",
    )
    p_rodin.add_argument(
        "--quality",
        choices=("high", "medium", "low", "extra-low"),
        default="high",
        help="Mesh density/quality preset (default: high).",
    )
    p_rodin.add_argument(
        "--material",
        choices=("PBR", "Shaded", "All"),
        default="PBR",
        help="Material baking mode (default: PBR).",
    )
    p_rodin.add_argument("--prompt", default="", help="Optional text prompt hint alongside reference image(s).")
    p_rodin.add_argument("--seed", type=int, default=None, help="Optional deterministic seed (0..65535).")

    # 2. fal-hunyuan (`fal-ai/hunyuan3d/v2`)
    p_hy = sub.add_parser(
        "fal-hunyuan",
        help="Generate textured `.glb` via fal.ai Tencent Hunyuan3D-2 (`fal-ai/hunyuan3d/v2`).",
    )
    _add_common_fetch_args(p_hy)
    p_hy.add_argument(
        "--no-textured-mesh",
        action="store_true",
        help="Disable PBR texture generation (outputs geometry-only mesh).",
    )
    p_hy.add_argument(
        "--octree-resolution",
        type=int,
        default=256,
        help="Octree geometry resolution (default: 256).",
    )
    p_hy.add_argument(
        "--num-inference-steps",
        type=int,
        default=50,
        help="Diffusion inference steps (default: 50).",
    )
    p_hy.add_argument(
        "--guidance-scale",
        type=float,
        default=7.5,
        help="Guidance scale (default: 7.5).",
    )
    p_hy.add_argument("--seed", type=int, default=None, help="Optional random seed.")

    # 3. tripo-v3 (`api.tripo3d.ai/v2/openapi` with v3 failover)
    p_tripo = sub.add_parser(
        "tripo-v3",
        help="Upload image & run `image_to_model` (`v3.0` / `v2.5`) via Tripo3D OpenAPI.",
    )
    _add_common_fetch_args(p_tripo)
    p_tripo.add_argument(
        "--model-version",
        default="v3.0",
        help="Tripo model version (`v3.0`, `v2.5`, `v3.0-20250812`, `v2.5-20250123`, `v3.1-20260211`; default: v3.0).",
    )
    p_tripo.add_argument(
        "--no-pbr",
        action="store_true",
        help="Disable PBR map generation.",
    )
    p_tripo.add_argument(
        "--quad",
        action="store_true",
        help="Request native Quad topology output from Tripo.",
    )
    p_tripo.add_argument(
        "--face-limit",
        type=int,
        default=None,
        help="Optional target polygon face limit.",
    )

    return parser


def main(
    argv: Optional[Sequence[str]] = None,
    *,
    env_path_override: Optional[Path] = None,
    fal_base_override: Optional[str] = None,
    tripo_base_override: Optional[str] = None,
) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(list(argv) if argv is not None else None)

    if args.self_test:
        return run_self_test()

    if args.check_keys:
        return cmd_check_keys(env_path_override)

    if not args.command:
        parser.print_help()
        return 1

    keys, _ = load_keys_from_env_file(env_path_override)
    redactor = SecretRedactor(keys.values())

    try:
        slug = sanitize_slug(args.name)
        if args.command == "fal-rodin":
            all_img_args = [args.image] + list(args.extra_images or [])
            if len(all_img_args) > 5:
                raise Cloud3DFetchError("RODIN_MAX_IMAGES_EXCEEDED: Hyper3D Rodin accepts at most 5 images total.")
            encoded_urls: List[str] = []
            source_descs: List[str] = []
            for item in all_img_args:
                uri, desc = image_to_data_uri_or_url(item)
                encoded_urls.append(uri)
                source_descs.append(desc)

            payload: Dict[str, Any] = {
                "input_image_urls": encoded_urls,
                "tier": args.tier,
                "geometry_file_format": "glb",
                "material": args.material,
                "quality": args.quality,
                "mesh_mode": args.mesh_mode,
            }
            if args.prompt.strip():
                payload["prompt"] = args.prompt.strip()
            if args.seed is not None:
                payload["seed"] = int(args.seed)

            return execute_fal_queue_job(
                endpoint_path="fal-ai/hyper3d/rodin",
                engine_label="fal-rodin",
                fal_key=keys["FAL_KEY"],
                payload=payload,
                source_summary={
                    "images": source_descs,
                    "tier": args.tier,
                    "mesh_mode": args.mesh_mode,
                    "quality": args.quality,
                    "material": args.material,
                },
                slug=slug,
                out_dir=args.out_dir,
                asset_type=args.asset_type,
                min_vertices=args.min_vertices,
                poll_interval=args.poll_interval,
                timeout=args.timeout,
                fal_base_url=fal_base_override or DEFAULT_FAL_QUEUE_BASE,
                redactor=redactor,
            )

        if args.command == "fal-hunyuan":
            uri, desc = image_to_data_uri_or_url(args.image)
            payload = {
                "input_image_url": uri,
                "textured_mesh": not bool(args.no_textured_mesh),
                "octree_resolution": int(args.octree_resolution),
                "num_inference_steps": int(args.num_inference_steps),
                "guidance_scale": float(args.guidance_scale),
            }
            if args.seed is not None:
                payload["seed"] = int(args.seed)

            return execute_fal_queue_job(
                endpoint_path="fal-ai/hunyuan3d/v2",
                engine_label="fal-hunyuan",
                fal_key=keys["FAL_KEY"],
                payload=payload,
                source_summary={
                    "image": desc,
                    "textured_mesh": not bool(args.no_textured_mesh),
                    "octree_resolution": int(args.octree_resolution),
                    "num_inference_steps": int(args.num_inference_steps),
                    "guidance_scale": float(args.guidance_scale),
                },
                slug=slug,
                out_dir=args.out_dir,
                asset_type=args.asset_type,
                min_vertices=args.min_vertices,
                poll_interval=args.poll_interval,
                timeout=args.timeout,
                fal_base_url=fal_base_override or DEFAULT_FAL_QUEUE_BASE,
                redactor=redactor,
            )

        if args.command == "tripo-v3":
            return execute_tripo_job(
                tripo_key=keys["TRIPO_API_KEY"],
                image_arg=args.image,
                slug=slug,
                model_version_arg=args.model_version,
                pbr=not bool(args.no_pbr),
                quad=bool(args.quad),
                face_limit=args.face_limit,
                out_dir=args.out_dir,
                asset_type=args.asset_type,
                min_vertices=args.min_vertices,
                poll_interval=args.poll_interval,
                timeout=args.timeout,
                tripo_base_url=tripo_base_override or DEFAULT_TRIPO_V2_BASE,
                redactor=redactor,
            )

        parser.print_help()
        return 1
    except Cloud3DFetchError as exc:
        print(f"CLOUD_3D_FETCH_ERROR: {redactor.redact(exc)}", file=sys.stderr)
        return 2
    except Exception as exc:
        print(f"UNEXPECTED_CLOUD_3D_ERROR: {redactor.redact(exc)}", file=sys.stderr)
        return 3


if __name__ == "__main__":
    sys.exit(main())
