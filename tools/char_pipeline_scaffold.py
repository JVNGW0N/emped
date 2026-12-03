#!/usr/bin/env python3
"""
BioForge Studio (HeroCraft) — Standard 3D Character Pipeline Validator & Look-Dev Scaffold
Owner: #4 3D Pipeline Chief Architect

STRICT P0 POLICY (Zero Primitive Human Generation):
- This tool contains 0% primitive geometry generation and 0% 2D procedural face drawing.
- Instead, it enforces a pre-audit binary glTF 2.0 (.glb) quality gate that blocks
  low-poly, UV-less, fingerless, or raw-primitive assets BEFORE they reach [ART-AUDITOR],
  and scaffolds the 5-file Look-Dev + Retarget + 5-Angle Forward+ Capture package for
  validated Path A (Pro Anime Base) / Path B (Cloud AI Image-to-3D) .glb assets.

Usage:
  py tools/char_pipeline_scaffold.py validate-glb <path/to/model.glb> [--min-vertices 3500]
  py tools/char_pipeline_scaffold.py scaffold --id <asset_id> --glb <res://path.glb> --out <dir>
  py tools/char_pipeline_scaffold.py --self-test
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import struct
import sys
import tempfile
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, Dict, List, Optional, Set, Tuple

GLB_MAGIC = 0x46546C67  # b"glTF"
GLB_VERSION_2 = 2
CHUNK_TYPE_JSON = 0x4E4F534A  # b"JSON"
CHUNK_TYPE_BIN = 0x004E4942   # b"BIN\x00"

DEFAULT_MIN_CHAR_VERTICES = 3500
MAX_RECOMMENDED_MATERIAL_SLOTS = 6

MANDATORY_5_ANGLES: Tuple[str, ...] = (
    "front",
    "side",
    "back",
    "face_closeup",
    "in_game_pose",
)

AUTO_REJECT_CODES: Tuple[str, ...] = (
    "AUTO_REJECT_01_FINGERLESS_HANDS",
    "AUTO_REJECT_02_SAUSAGE_HAIR",
    "AUTO_REJECT_03_FLAT_PAINT_FACE",
    "AUTO_REJECT_04_DEFORMED_ANATOMY",
    "AUTO_REJECT_05_CARDBOARD_CLOTH",
    "AUTO_REJECT_06_SUB_COMMERCIAL_QUALITY",
)

# Raw primitive leftovers & banned procedural face-paint markers (P0 Permanent Ban)
BANNED_NAME_PATTERNS: Tuple[Tuple[str, re.Pattern[str]], ...] = (
    (
        "RAW_BLENDER_PRIMITIVE",
        re.compile(
            r"^(?:uv_?sphere|ico_?sphere|sphere|cylinder|cone|torus|metaball|mball|nurbs_?path)"
            r"(?:[._ -]?\d+|_[a-z0-9]+)?$",
            re.IGNORECASE,
        ),
    ),
    (
        "BANNED_PROCEDURAL_FACE_OR_ULTRA_SYNC_V1",
        re.compile(
            r"(?:pil_face|ms_paint_face|imagedraw_face|ultra_sync_procedural|sausage_hair|bowling_hand)",
            re.IGNORECASE,
        ),
    ),
)

# Finger joint detection across DEF-* (Rigify/HeroCraft 53-bone), VRM (J_Bip_*),
# Mixamo (mixamorig:*), and Godot SkeletonProfileHumanoid naming conventions.
FINGER_KEYWORDS_RE = re.compile(
    r"(?:thumb|index|middle|ring|pinky|little|f_index|f_middle|f_ring|f_pinky)",
    re.IGNORECASE,
)
LEFT_SIDE_RE = re.compile(
    r"(?:^|[._:\-/])(?:l|left)(?:$|[._:\-/0-9])|(?:^j_bip_l_)|(?:^left(?:hand)?(?:thumb|index|middle|ring|pinky|little))|(?:\.l$)|(?:\.l\.\d+$)",
    re.IGNORECASE,
)
RIGHT_SIDE_RE = re.compile(
    r"(?:^|[._:\-/])(?:r|right)(?:$|[._:\-/0-9])|(?:^j_bip_r_)|(?:^right(?:hand)?(?:thumb|index|middle|ring|pinky|little))|(?:\.r$)|(?:\.r\.\d+$)",
    re.IGNORECASE,
)


@dataclass
class GlbValidationReport:
    path: str
    passed: bool
    asset_type: str
    vertex_count: int = 0
    primitive_count: int = 0
    material_count: int = 0
    skin_count: int = 0
    joint_count: int = 0
    left_finger_joints: List[str] = field(default_factory=list)
    right_finger_joints: List[str] = field(default_factory=list)
    has_all_uv0: bool = False
    has_all_normals: bool = False
    has_skin_weights: bool = False
    banned_hits: List[str] = field(default_factory=list)
    errors: List[str] = field(default_factory=list)
    warnings: List[str] = field(default_factory=list)

    def to_dict(self) -> Dict[str, Any]:
        return asdict(self)


def parse_glb_json_chunk(glb_path: Path) -> Tuple[Dict[str, Any], int]:
    """Read binary glTF 2.0 header and return parsed JSON chunk + binary chunk byte length."""
    data = glb_path.read_bytes()
    if len(data) < 20:
        raise ValueError("INVALID_GLB_HEADER: File is smaller than 20-byte glTF 2.0 header.")

    magic, version, total_length = struct.unpack_from("<III", data, 0)
    if magic != GLB_MAGIC:
        raise ValueError(f"INVALID_GLB_MAGIC: Expected 0x{GLB_MAGIC:08X} ('glTF'), got 0x{magic:08X}.")
    if version != GLB_VERSION_2:
        raise ValueError(f"UNSUPPORTED_GLB_VERSION: Expected version 2, got {version}.")
    if total_length > len(data) or total_length < 20:
        raise ValueError(
            f"CORRUPT_GLB_LENGTH: Header declares {total_length} bytes, file has {len(data)} bytes."
        )

    offset = 12
    json_chunk_bytes: Optional[bytes] = None
    bin_byte_length = 0

    while offset + 8 <= total_length:
        chunk_len, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        if offset + chunk_len > total_length:
            raise ValueError("CORRUPT_GLB_CHUNK: Chunk length exceeds total GLB length.")
        chunk_payload = data[offset : offset + chunk_len]
        offset += chunk_len

        if chunk_type == CHUNK_TYPE_JSON and json_chunk_bytes is None:
            json_chunk_bytes = chunk_payload
        elif chunk_type == CHUNK_TYPE_BIN:
            bin_byte_length += chunk_len

    if json_chunk_bytes is None:
        raise ValueError("MISSING_JSON_CHUNK: GLB does not contain a JSON chunk.")

    try:
        gltf_json = json.loads(json_chunk_bytes.decode("utf-8").rstrip(" \t\r\n\x00"))
    except Exception as exc:
        raise ValueError(f"INVALID_GLB_JSON: Failed to decode glTF JSON chunk ({exc}).") from exc

    if not isinstance(gltf_json, dict):
        raise ValueError("INVALID_GLB_JSON_ROOT: Root JSON value must be an object.")

    return gltf_json, bin_byte_length


def _classify_finger_joints(joint_names: List[str]) -> Tuple[List[str], List[str]]:
    left_fingers: List[str] = []
    right_fingers: List[str] = []
    for name in joint_names:
        if not FINGER_KEYWORDS_RE.search(name):
            continue
        is_left = bool(LEFT_SIDE_RE.search(name))
        is_right = bool(RIGHT_SIDE_RE.search(name))
        if is_left and not is_right:
            left_fingers.append(name)
        elif is_right and not is_left:
            right_fingers.append(name)
    return left_fingers, right_fingers


def _scan_banned_names(gltf: Dict[str, Any]) -> List[str]:
    hits: List[str] = []
    buckets = ("nodes", "meshes", "materials", "images", "textures", "skins")
    for bucket in buckets:
        items = gltf.get(bucket, [])
        if not isinstance(items, list):
            continue
        for idx, entry in enumerate(items):
            if not isinstance(entry, dict):
                continue
            for key in ("name", "uri"):
                val = entry.get(key)
                if not isinstance(val, str) or not val.strip():
                    continue
                clean = val.strip()
                for label, pattern in BANNED_NAME_PATTERNS:
                    if pattern.search(clean):
                        hits.append(f"{label}:{bucket}[{idx}].{key}='{clean}'")
    asset_meta = gltf.get("asset", {})
    if isinstance(asset_meta, dict):
        gen = str(asset_meta.get("generator", ""))
        for label, pattern in BANNED_NAME_PATTERNS:
            if pattern.search(gen):
                hits.append(f"{label}:asset.generator='{gen}'")
    return hits


def validate_glb_file(
    glb_path: Path,
    asset_type: str = "character",
    min_vertices: int = DEFAULT_MIN_CHAR_VERTICES,
    min_finger_joints_per_hand: int = 5,
    allow_amputee_left: bool = False,
    allow_amputee_right: bool = False,
) -> GlbValidationReport:
    """
    Validate an external .glb file against BioForge P0 Art Gate rules BEFORE [ART-AUDITOR].
    Blocks low-poly blockouts, missing UVs, fingerless mitten/sphere hands, and raw primitives.
    """
    report = GlbValidationReport(
        path=str(glb_path),
        passed=False,
        asset_type=asset_type,
    )

    if not glb_path.is_file():
        report.errors.append(f"FILE_NOT_FOUND: '{glb_path}' does not exist.")
        return report

    try:
        gltf, bin_len = parse_glb_json_chunk(glb_path)
    except ValueError as exc:
        report.errors.append(str(exc))
        return report

    buffers = gltf.get("buffers", [])
    if isinstance(buffers, list) and buffers:
        first_buf = buffers[0]
        if isinstance(first_buf, dict) and "uri" not in first_buf:
            declared_len = int(first_buf.get("byteLength", 0))
            if declared_len > bin_len:
                report.errors.append(
                    f"TRUNCATED_BIN_CHUNK: Buffer[0] expects {declared_len} bytes, BIN chunk has {bin_len}."
                )

    accessors = gltf.get("accessors", [])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    nodes = gltf.get("nodes", [])
    skins = gltf.get("skins", [])

    report.material_count = len(materials) if isinstance(materials, list) else 0
    report.skin_count = len(skins) if isinstance(skins, list) else 0

    # 1. Scan banned primitive/PIL paint markers
    report.banned_hits = _scan_banned_names(gltf)
    if report.banned_hits:
        report.errors.append(
            "BANNED_PRIMITIVE_ARTIFACT: Raw primitive or procedural paint markers detected: "
            + ", ".join(report.banned_hits[:6])
        )

    # 2. Inspect mesh primitives, vertex count, UVs, normals, skinning attributes
    if not isinstance(meshes, list) or not meshes:
        report.errors.append("NO_MESHES: GLB contains zero mesh definitions.")
        return report

    total_vertices = 0
    prim_count = 0
    all_uv0 = True
    all_normals = True
    all_skinned = True

    for mesh in meshes:
        if not isinstance(mesh, dict):
            continue
        prims = mesh.get("primitives", [])
        if not isinstance(prims, list):
            continue
        for prim in prims:
            if not isinstance(prim, dict):
                continue
            prim_count += 1
            attrs = prim.get("attributes", {})
            if not isinstance(attrs, dict):
                attrs = {}

            pos_idx = attrs.get("POSITION")
            if isinstance(pos_idx, int) and isinstance(accessors, list) and 0 <= pos_idx < len(accessors):
                acc = accessors[pos_idx]
                if isinstance(acc, dict):
                    total_vertices += int(acc.get("count", 0))
            else:
                report.errors.append("MISSING_POSITION_ACCESSOR: Mesh primitive lacks valid POSITION.")

            if "TEXCOORD_0" not in attrs:
                all_uv0 = False
            if "NORMAL" not in attrs:
                all_normals = False
            if "JOINTS_0" not in attrs or "WEIGHTS_0" not in attrs:
                all_skinned = False

    report.vertex_count = total_vertices
    report.primitive_count = prim_count
    report.has_all_uv0 = prim_count > 0 and all_uv0
    report.has_all_normals = prim_count > 0 and all_normals
    report.has_skin_weights = prim_count > 0 and all_skinned

    if prim_count == 0:
        report.errors.append("NO_MESH_PRIMITIVES: Meshes contain zero renderable primitives.")

    if total_vertices < min_vertices:
        report.errors.append(
            f"INSUFFICIENT_VERTICES: Total vertices {total_vertices} < minimum required {min_vertices} "
            f"for asset_type='{asset_type}' (blocks low-poly/primitive placeholders)."
        )

    if not report.has_all_uv0:
        report.errors.append(
            "MISSING_UV_TEXCOORD_0: Every mesh primitive must include unwrapped TEXCOORD_0 UVs."
        )

    if not report.has_all_normals:
        report.errors.append(
            "MISSING_VERTEX_NORMALS: Every mesh primitive must include smooth/calibrated NORMAL vectors."
        )

    if report.material_count == 0:
        report.warnings.append("ZERO_MATERIALS: GLB defines 0 materials; 4-slot Cel Look-Dev recommended.")
    elif report.material_count > MAX_RECOMMENDED_MATERIAL_SLOTS:
        report.warnings.append(
            f"EXCESS_MATERIAL_SLOTS: {report.material_count} materials exceed {MAX_RECOMMENDED_MATERIAL_SLOTS}; "
            "merge into 4 Cel slots (Cloth/Skin/Hair/Metal + optional EyeCutout) in Blender."
        )

    # 3. Character-specific skeletal & 5-finger articulated rig gates
    if asset_type == "character":
        if report.skin_count == 0 or not report.has_skin_weights:
            report.errors.append(
                "MISSING_SKELETAL_SKIN: Character GLB must include Armature skinning (skins + JOINTS_0/WEIGHTS_0)."
            )

        joint_indices: Set[int] = set()
        if isinstance(skins, list):
            for skin in skins:
                if isinstance(skin, dict) and isinstance(skin.get("joints"), list):
                    for j_idx in skin["joints"]:
                        if isinstance(j_idx, int):
                            joint_indices.add(j_idx)

        joint_names: List[str] = []
        if isinstance(nodes, list):
            if joint_indices:
                for j_idx in sorted(joint_indices):
                    if 0 <= j_idx < len(nodes) and isinstance(nodes[j_idx], dict):
                        joint_names.append(str(nodes[j_idx].get("name", f"joint_{j_idx}")))
            else:
                for node in nodes:
                    if isinstance(node, dict) and isinstance(node.get("name"), str):
                        joint_names.append(node["name"])

        report.joint_count = len(joint_names)
        left_fingers, right_fingers = _classify_finger_joints(joint_names)
        report.left_finger_joints = left_fingers
        report.right_finger_joints = right_fingers

        if not allow_amputee_left and len(left_fingers) < min_finger_joints_per_hand:
            report.errors.append(
                f"MISSING_FINGER_RIG: Left hand has {len(left_fingers)} finger joints "
                f"(minimum {min_finger_joints_per_hand} required — bowling-ball/mitten hands are P0 banned)."
            )
        if not allow_amputee_right and len(right_fingers) < min_finger_joints_per_hand:
            report.errors.append(
                f"MISSING_FINGER_RIG: Right hand has {len(right_fingers)} finger joints "
                f"(minimum {min_finger_joints_per_hand} required — bowling-ball/mitten hands are P0 banned)."
            )
        if allow_amputee_left and allow_amputee_right:
            report.errors.append("INVALID_RIG_FLAGS: Both hands cannot be simultaneously exempted.")

    report.passed = len(report.errors) == 0
    return report


def _sanitize_identifier(raw_id: str) -> str:
    cleaned = re.sub(r"[^a-zA-Z0-9_]+", "_", raw_id.strip()).strip("_").lower()
    if not cleaned or not cleaned[0].isalpha():
        cleaned = f"char_{cleaned}" if cleaned else "char_asset"
    return cleaned


def _to_pascal_case(snake_id: str) -> str:
    return "".join(part.capitalize() for part in snake_id.split("_") if part)


def scaffold_character_package(
    asset_id: str,
    glb_res_path: str,
    output_dir: Path,
    pipeline_track: str = "HYBRID_PATH_A_PLUS_B",
    source_license: str = "VRoid Commercial Guidelines / CC0 Base + Paid Commercial AI Outfit",
) -> List[Path]:
    """
    Generate the standard 5-file Look-Dev, Retarget, and [ART-AUDITOR] 5-Angle Capture scaffold
    for an externally sculpted/generated .glb character. Contains 0% primitive mesh generation.
    """
    safe_id = _sanitize_identifier(asset_id)
    pascal_id = _to_pascal_case(safe_id)
    output_dir.mkdir(parents=True, exist_ok=True)
    now_iso = dt.datetime.now(dt.timezone(dt.timedelta(hours=9))).isoformat(timespec="seconds")

    if not glb_res_path.startswith("res://"):
        raise ValueError("glb_res_path must be a Godot resource path starting with 'res://'.")

    created_files: List[Path] = []

    # 1. Pipeline & Provenance Manifest JSON
    manifest_path = output_dir / f"{safe_id}_manifest.json"
    manifest_data = {
        "schema_version": "1.0",
        "asset_id": safe_id,
        "generated_at_kst": now_iso,
        "pipeline_track": pipeline_track,
        "source_license": source_license,
        "glb_res_path": glb_res_path,
        "zero_primitive_generation_verified": True,
        "four_slot_cel_surfaces": {
            "0_cloth": {"material_surface_type": 0.0, "use_cloth_ao": 1.0, "outline_next_pass": True},
            "1_skin": {"material_surface_type": 1.0, "sss_strength": 0.24, "outline_next_pass": True},
            "2_hair": {"material_surface_type": 2.0, "hair_angel_ring_strength": 1.15, "outline_next_pass": True},
            "3_metal": {"material_surface_type": 3.0, "specular_strength": 0.45, "outline_next_pass": True},
            "alpha_cutout_eyelash": {"preserve_alpha_scissor": True, "outline_next_pass": False},
        },
        "required_5_angles": [f"{safe_id}_{angle}.png" for angle in MANDATORY_5_ANGLES],
        "audit_status": "AWAITING_ART_AUDIT",
        "audit_json_target": f"C:/dev/emped_ceo_relay/art_audit/{safe_id}.json",
    }
    manifest_path.write_text(json.dumps(manifest_data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    created_files.append(manifest_path)

    # 2. 4-Slot Painterly Cel Look-Dev Stub (.gd)
    lookdev_path = output_dir / f"{safe_id}_lookdev_4slot.gd"
    lookdev_code = f"""class_name {pascal_id}LookDev4Slot
extends RefCounted

# Auto-scaffolded by tools/char_pipeline_scaffold.py for '{safe_id}'.
# Binds validated external .glb surfaces to HeroCraft's 4-Slot Painterly Cel Shader
# (0.0=Matte Cloth, 1.0=Coral SSS Skin, 2.0=Angel-Ring Hair, 3.0=2-Tier Metal).
# Contains ZERO procedural geometry generation.

const TOON_SHADER_PATH := "res://shaders/toon_character.gdshader"
const OUTLINE_SHADER_PATH := "res://shaders/toon_outline.gdshader"
const CLOTH_AO_TEX_PATH := "res://assets/textures/char/cloth_painterly_ao.png"

const SURFACE_CLOTH: float = 0.0
const SURFACE_SKIN: float = 1.0
const SURFACE_HAIR: float = 2.0
const SURFACE_METAL: float = 3.0

const ALPHA_CUTOUT_KEYWORDS := ["eyelash", "eyebrow", "eyeline", "eyeextra", "cutout"]

static func classify_surface_type(surface_name: String) -> float:
\tvar low := surface_name.to_lower()
\tif low.contains("skin") or low.contains("face") or low.contains("body"):
\t\treturn SURFACE_SKIN
\tif low.contains("hair") or low.contains("bang") or low.contains("braid"):
\t\treturn SURFACE_HAIR
\tif low.contains("metal") or low.contains("armor") or low.contains("blade") or low.contains("gold"):
\t\treturn SURFACE_METAL
\treturn SURFACE_CLOTH

static func is_alpha_cutout_surface(surface_name: String, src_mat: Material) -> bool:
\tvar low := surface_name.to_lower()
\tfor kw in ALPHA_CUTOUT_KEYWORDS:
\t\tif low.contains(kw):
\t\t\treturn true
\tif src_mat is BaseMaterial3D:
\t\tvar bm := src_mat as BaseMaterial3D
\t\tif bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
\t\t\treturn true
\treturn false

static func apply_4slot_cel_lookdev(root: Node3D, palette: Dictionary = {{}}) -> int:
\tvar toon_shader: Shader = load(TOON_SHADER_PATH) as Shader
\tvar outline_shader: Shader = load(OUTLINE_SHADER_PATH) as Shader
\tvar cloth_ao: Texture2D = load(CLOTH_AO_TEX_PATH) as Texture2D
\tif toon_shader == null:
\t\tpush_error("Missing toon shader: " + TOON_SHADER_PATH)
\t\treturn 0

\tvar outline_mat: ShaderMaterial = null
\tif outline_shader != null:
\t\toutline_mat = ShaderMaterial.new()
\t\toutline_mat.shader = outline_shader
\t\toutline_mat.set_shader_parameter("outline_color", palette.get("outline_ink", Color(0.12, 0.11, 0.20, 1.0)))

\tvar bound_surfaces := 0
\tvar stack: Array[Node] = [root]
\twhile not stack.is_empty():
\t\tvar cur: Node = stack.pop_back()
\t\tfor child in cur.get_children():
\t\t\tstack.append(child)
\t\tif not (cur is MeshInstance3D):
\t\t\tcontinue
\t\tvar mi := cur as MeshInstance3D
\t\tif mi.mesh == null:
\t\t\tcontinue
\t\tfor s_idx in range(mi.mesh.get_surface_count()):
\t\t\tvar surf_name := mi.mesh.surface_get_name(s_idx)
\t\t\tif surf_name.is_empty():
\t\t\t\tsurf_name = mi.name
\t\t\tvar src_mat := mi.get_active_material(s_idx)
\t\t\tif is_alpha_cutout_surface(surf_name, src_mat):
\t\t\t\tbound_surfaces += 1
\t\t\t\tcontinue
\t\t\tvar surf_type := classify_surface_type(surf_name)
\t\t\tvar cel := ShaderMaterial.new()
\t\t\tcel.shader = toon_shader
\t\t\tcel.set_shader_parameter("use_region_palette", 0.0)
\t\t\tcel.set_shader_parameter("material_surface_type", surf_type)
\t\t\tcel.set_shader_parameter("shadow_tint", palette.get("shadow_tint", Color(0.54, 0.50, 0.74, 1.0)))
\t\t\tcel.set_shader_parameter("key_warm_tint", palette.get("key_warm_tint", Color(0.98, 0.94, 0.88, 1.0)))
\t\t\tcel.set_shader_parameter("rim_strength", 0.14 if is_equal_approx(surf_type, SURFACE_SKIN) else 0.24)
\t\t\tif is_equal_approx(surf_type, SURFACE_CLOTH) and cloth_ao != null:
\t\t\t\tcel.set_shader_parameter("cloth_ao_tex", cloth_ao)
\t\t\t\tcel.set_shader_parameter("use_cloth_ao", 1.0)
\t\t\tif src_mat is BaseMaterial3D:
\t\t\t\tvar bm := src_mat as BaseMaterial3D
\t\t\t\tcel.set_shader_parameter("albedo_color", bm.albedo_color)
\t\t\t\tif bm.albedo_texture != null:
\t\t\t\t\tcel.set_shader_parameter("albedo_tex", bm.albedo_texture)
\t\t\t\t\tcel.set_shader_parameter("use_albedo_tex", 1.0)
\t\t\tif outline_mat != null and not surf_name.to_lower().contains("iris"):
\t\t\t\tcel.next_pass = outline_mat
\t\t\tmi.set_surface_override_material(s_idx, cel)
\t\t\tbound_surfaces += 1
\treturn bound_surfaces
"""
    lookdev_path.write_text(lookdev_code, encoding="utf-8")
    created_files.append(lookdev_path)

    # 3. 53-Bone / Humanoid Retarget & Finger Rig Verification Stub (.gd)
    retarget_path = output_dir / f"{safe_id}_bonemap_retarget.gd"
    retarget_code = f"""class_name {pascal_id}BoneMapRetarget
extends RefCounted

# Auto-scaffolded by tools/char_pipeline_scaffold.py for '{safe_id}'.
# Verifies Skeleton3D humanoid core chains + articulated 5-finger joints on imported .glb
# and calibrates Head / Hand.L / Hand.R / Back attachment offsets for DEF-* or J_Bip_* rigs.

const CORE_BONE_SLOTS := {{
\t"hips": ["DEF-hips", "J_Bip_C_Hips", "Hips", "mixamorig:Hips"],
\t"spine": ["DEF-spine.001", "DEF-spine", "J_Bip_C_Spine", "Spine"],
\t"chest": ["DEF-spine.002", "DEF-spine.003", "J_Bip_C_UpperChest", "J_Bip_C_Chest", "UpperChest", "Chest"],
\t"neck": ["DEF-neck", "J_Bip_C_Neck", "Neck"],
\t"head": ["DEF-head", "J_Bip_C_Head", "Head"],
\t"hand_l": ["DEF-hand.L", "J_Bip_L_Hand", "LeftHand", "mixamorig:LeftHand"],
\t"hand_r": ["DEF-hand.R", "J_Bip_R_Hand", "RightHand", "mixamorig:RightHand"],
}}

static func find_skeleton(root: Node) -> Skeleton3D:
\tif root is Skeleton3D:
\t\treturn root as Skeleton3D
\tfor child in root.get_children():
\t\tvar found := find_skeleton(child)
\t\tif found != null:
\t\t\treturn found
\treturn null

static func inspect_rig_contract(skel: Skeleton3D) -> Dictionary:
\tvar missing_core: Array[String] = []
\tvar resolved_core := {{}}
\tfor slot_key in CORE_BONE_SLOTS.keys():
\t\tvar matched := ""
\t\tfor candidate in CORE_BONE_SLOTS[slot_key]:
\t\t\tif skel.find_bone(candidate) >= 0:
\t\t\t\tmatched = candidate
\t\t\t\tbreak
\t\tif matched.is_empty():
\t\t\tmissing_core.append(slot_key)
\t\telse:
\t\t\tresolved_core[slot_key] = matched

\tvar finger_bone_count := 0
\tfor b_idx in range(skel.get_bone_count()):
\t\tvar b_name := skel.get_bone_name(b_idx).to_lower()
\t\tif b_name.contains("thumb") or b_name.contains("index") or b_name.contains("middle") or b_name.contains("ring") or b_name.contains("pinky") or b_name.contains("little"):
\t\t\tfinger_bone_count += 1

\treturn {{
\t\t"valid": missing_core.is_empty() and finger_bone_count >= 10,
\t\t"is_vroid_jbip": skel.find_bone("J_Bip_C_Hips") >= 0,
\t\t"bone_count": skel.get_bone_count(),
\t\t"finger_bone_count": finger_bone_count,
\t\t"resolved_core": resolved_core,
\t\t"missing_core": missing_core,
\t}}
"""
    retarget_path.write_text(retarget_code, encoding="utf-8")
    created_files.append(retarget_path)

    # 4. 5-Angle [ART-AUDITOR] Forward+ GPU Capture Harness (.gd)
    capture_path = output_dir / f"{safe_id}_capture_5angles.gd"
    capture_code = f"""extends SceneTree

# Auto-scaffolded Forward+ GPU 5-Angle Capture Harness for [ART-AUDITOR] ('{safe_id}').
# Run with real GPU (NEVER headless dummy) into an external staging directory:
#   Godot_v4.7.2-stable_win64_console.exe --rendering-method forward_plus --path c:/dev/emped \\
#     -s <staging_dir>/{safe_id}_capture_5angles.gd -- --out-dir=C:/dev/emped_videos/art_audit_staging/{safe_id}

const ASSET_ID := "{safe_id}"
const MODEL_RES_PATH := "{glb_res_path}"
const CAPTURE_SIZE := Vector2i(1280, 1280)

func _parse_out_dir() -> String:
\tfor arg in OS.get_cmdline_user_args():
\t\tif arg.begins_with("--out-dir="):
\t\t\treturn arg.trim_prefix("--out-dir=")
\treturn "C:/dev/emped_videos/art_audit_staging/" + ASSET_ID

func _initialize() -> void:
\tcall_deferred("_run_capture")

func _run_capture() -> void:
\tvar out_dir := _parse_out_dir()
\tif out_dir.replace("\\\\", "/").to_lower().contains("/dev/emped/"):
\t\tpush_error("FORBIDDEN_OUTPUT_DIR: Raw audit PNGs must never be saved inside the emped repository.")
\t\tquit(3)
\t\treturn

\tDirAccess.make_dir_recursive_absolute(out_dir)
\tvar packed: PackedScene = load(MODEL_RES_PATH) as PackedScene
\tif packed == null:
\t\tpush_error("MISSING_VALIDATED_GLB: Cannot load " + MODEL_RES_PATH + " (placeholder meshes are strictly forbidden).")
\t\tquit(2)
\t\treturn

\tvar stage := Node3D.new()
\troot.add_child(stage)
\troot.size = CAPTURE_SIZE

\tvar env := Environment.new()
\tenv.background_mode = Environment.BG_COLOR
\tenv.background_color = Color(0.14, 0.15, 0.19, 1.0)
\tenv.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
\tenv.ambient_light_color = Color(0.76, 0.80, 0.90, 1.0)
\tenv.ambient_light_energy = 0.58
\tvar world_env := WorldEnvironment.new()
\tworld_env.environment = env
\tstage.add_child(world_env)

\tvar key_light := DirectionalLight3D.new()
\tkey_light.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
\tkey_light.light_energy = 1.25
\tkey_light.shadow_enabled = true
\tstage.add_child(key_light)

\tvar rim_light := DirectionalLight3D.new()
\trim_light.rotation_degrees = Vector3(-18.0, -148.0, 0.0)
\trim_light.light_energy = 0.42
\tstage.add_child(rim_light)

\tvar model_inst: Node3D = packed.instantiate() as Node3D
\tstage.add_child(model_inst)

\tvar lookdev_script: GDScript = load(get_script().resource_path.get_base_dir().path_join("{safe_id}_lookdev_4slot.gd")) as GDScript
\tif lookdev_script != null:
\t\tlookdev_script.apply_4slot_cel_lookdev(model_inst)

\tvar cam := Camera3D.new()
\tstage.add_child(cam)
\tcam.current = true

\tvar shots := [
\t\t{{"key": "front", "pos": Vector3(0.0, 1.02, 2.75), "target": Vector3(0.0, 0.96, 0.0), "fov": 36.0}},
\t\t{{"key": "side", "pos": Vector3(2.65, 1.02, 0.45), "target": Vector3(0.0, 0.96, 0.0), "fov": 36.0}},
\t\t{{"key": "back", "pos": Vector3(0.0, 1.02, -2.75), "target": Vector3(0.0, 0.96, 0.0), "fov": 36.0}},
\t\t{{"key": "face_closeup", "pos": Vector3(0.0, 1.54, 0.82), "target": Vector3(0.0, 1.50, 0.0), "fov": 28.0}},
\t\t{{"key": "in_game_pose", "pos": Vector3(1.55, 2.15, 2.45), "target": Vector3(0.0, 0.92, 0.0), "fov": 40.0}},
\t]

\tfor shot in shots:
\t\tcam.fov = float(shot["fov"])
\t\tcam.look_at_from_position(shot["pos"], shot["target"], Vector3.UP)
\t\tfor _i in range(4):
\t\t\tawait process_frame
\t\tvar img := root.get_texture().get_image()
\t\tvar out_file := out_dir.path_join(ASSET_ID + "_" + String(shot["key"]) + ".png")
\t\tvar err := img.save_png(out_file)
\t\tif err != OK:
\t\t\tpush_error("CAPTURE_SAVE_FAILED: " + out_file)
\t\t\tquit(4)
\t\t\treturn
\t\tprint("CAPTURED_ANGLE=" + out_file)

\tprint("CAPTURE_5ANGLES_COMPLETE asset=" + ASSET_ID + " status=AWAITING_ART_AUDIT")
\tquit(0)
"""
    capture_path.write_text(capture_code, encoding="utf-8")
    created_files.append(capture_path)

    # 5. Independent [ART-AUDITOR] Verdict JSON Template
    audit_template_path = output_dir / f"{safe_id}_art_audit_template.json"
    staging_prefix = f"C:/dev/emped_videos/art_audit_staging/{safe_id}"
    audit_template = {
        "schema_version": "1.0",
        "asset_id": safe_id,
        "audited_at_kst": "",
        "auditor_role": "[ART-AUDITOR]",
        "auditor_model": "gemini-4-carbon-high",
        "producer_session_id": "",
        "verdict": "PENDING_INDEPENDENT_AUDIT",
        "glb_gate_passed": True,
        "checked_images": {
            angle: f"{staging_prefix}/{safe_id}_{angle}.png" for angle in MANDATORY_5_ANGLES
        },
        "auto_reject_checklist_reference": list(AUTO_REJECT_CODES),
        "auto_reject_hits": [],
        "scores": {
            "anatomy_proportion": 0,
            "face_sculpt_expression": 0,
            "hair_strands_silhouette": 0,
            "five_finger_hands_grip": 0,
            "cloth_drape_thickness": 0,
            "cel_shader_lookdev": 0,
        },
        "summary": "Producer self-PASS is prohibited. An independent gemini-4-carbon-high [ART-AUDITOR] session must inspect all 5 images via read_file and write APPROVE or REJECT to C:/dev/emped_ceo_relay/art_audit/"
        + f"{safe_id}.json.",
        "fix_instructions": [],
    }
    audit_template_path.write_text(
        json.dumps(audit_template, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    created_files.append(audit_template_path)

    return created_files


def _pack_mock_glb_container(gltf_dict: Dict[str, Any], bin_size: int = 64) -> bytes:
    """Pack a glTF 2.0 JSON dictionary + padded BIN chunk for deterministic validator self-testing."""
    raw_json = json.dumps(gltf_dict, separators=(",", ":")).encode("utf-8")
    json_pad = (4 - (len(raw_json) % 4)) % 4
    json_chunk = raw_json + (b" " * json_pad)

    bin_pad = (4 - (bin_size % 4)) % 4
    bin_chunk = b"\x00" * (bin_size + bin_pad)

    total_len = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)
    header = struct.pack("<III", GLB_MAGIC, GLB_VERSION_2, total_len)
    chunk0 = struct.pack("<II", len(json_chunk), CHUNK_TYPE_JSON) + json_chunk
    chunk1 = struct.pack("<II", len(bin_chunk), CHUNK_TYPE_BIN) + bin_chunk
    return header + chunk0 + chunk1


def run_self_test() -> int:
    """
    Self-test suite:
      1. Valid external Pro/Retopo character GLB (14,200 verts, UV0, 4 Cel slots, 15L+15R finger joints) -> PASS.
      2. Fingerless low-poly primitive GLB (280 verts, no UV0, 0 finger joints, raw primitive markers) -> AUTO-REJECT.
      3. 5-file Look-Dev + Retarget + 5-Angle [ART-AUDITOR] scaffold generation & zero-primitive-code verification.
    """
    with tempfile.TemporaryDirectory(prefix="char_pipeline_selftest_") as tmp:
        tmp_dir = Path(tmp)

        # Case 1: Valid 53+finger bone humanoid GLB fixture
        core_bones = [
            "DEF-hips",
            "DEF-spine",
            "DEF-spine.001",
            "DEF-spine.002",
            "DEF-neck",
            "DEF-head",
            "DEF-upper_arm.L",
            "DEF-forearm.L",
            "DEF-hand.L",
            "DEF-upper_arm.R",
            "DEF-forearm.R",
            "DEF-hand.R",
            "DEF-thigh.L",
            "DEF-shin.L",
            "DEF-foot.L",
            "DEF-thigh.R",
            "DEF-shin.R",
            "DEF-foot.R",
        ]
        finger_bones: List[str] = []
        for side in ("L", "R"):
            for fname in ("thumb", "f_index", "f_middle", "f_ring", "f_pinky"):
                for seg in ("01", "02", "03"):
                    finger_bones.append(f"DEF-{fname}.{seg}.{side}")
        all_bones = core_bones + finger_bones

        valid_gltf: Dict[str, Any] = {
            "asset": {"version": "2.0", "generator": "Blender 4.3 glTF 2.0 Exporter"},
            "buffers": [{"byteLength": 64}],
            "accessors": [
                {"componentType": 5126, "count": 4800, "type": "VEC3"},
                {"componentType": 5126, "count": 3600, "type": "VEC3"},
                {"componentType": 5126, "count": 3800, "type": "VEC3"},
                {"componentType": 5126, "count": 2000, "type": "VEC3"},
            ],
            "materials": [
                {"name": "Mat_Cloth_Coat"},
                {"name": "Mat_Skin_Anime"},
                {"name": "Mat_Hair_Strands"},
                {"name": "Mat_Metal_Trim"},
            ],
            "meshes": [
                {
                    "name": "Hero_Body_Retopo",
                    "primitives": [
                        {
                            "attributes": {
                                "POSITION": idx,
                                "NORMAL": idx,
                                "TEXCOORD_0": idx,
                                "JOINTS_0": idx,
                                "WEIGHTS_0": idx,
                            },
                            "material": idx,
                        }
                        for idx in range(4)
                    ],
                }
            ],
            "nodes": [{"name": bname} for bname in all_bones] + [{"name": "Hero_Body_Retopo", "mesh": 0, "skin": 0}],
            "skins": [{"name": "Armature_53_Plus_Fingers", "joints": list(range(len(all_bones)))}],
        }
        valid_glb_path = tmp_dir / "valid_pro_hero.glb"
        valid_glb_path.write_bytes(_pack_mock_glb_container(valid_gltf, bin_size=64))

        valid_report = validate_glb_file(valid_glb_path)
        if not valid_report.passed:
            print(f"SELF_TEST_FAIL: Valid GLB unexpectedly failed: {valid_report.errors}", file=sys.stderr)
            return 1
        assert valid_report.vertex_count == 14200, f"Expected 14200 verts, got {valid_report.vertex_count}"
        assert len(valid_report.left_finger_joints) == 15
        assert len(valid_report.right_finger_joints) == 15
        assert valid_report.has_all_uv0 is True

        # Case 2: Invalid fingerless low-poly primitive GLB fixture (must be blocked)
        invalid_gltf: Dict[str, Any] = {
            "asset": {"version": "2.0", "generator": "ultra_sync_procedural"},
            "buffers": [{"byteLength": 32}],
            "accessors": [{"componentType": 5126, "count": 280, "type": "VEC3"}],
            "materials": [{"name": "pil_face_scar"}],
            "meshes": [
                {
                    "name": "Sphere.001",
                    "primitives": [
                        {
                            "attributes": {
                                "POSITION": 0,
                                "NORMAL": 0,
                                "JOINTS_0": 0,
                                "WEIGHTS_0": 0,
                            },
                            "material": 0,
                        }
                    ],
                }
            ],
            "nodes": [
                {"name": "Hips"},
                {"name": "Hand.L"},
                {"name": "Hand.R"},
                {"name": "Cylinder.002", "mesh": 0, "skin": 0},
            ],
            "skins": [{"name": "FingerlessRig", "joints": [0, 1, 2]}],
        }
        invalid_glb_path = tmp_dir / "invalid_fingerless_lowpoly.glb"
        invalid_glb_path.write_bytes(_pack_mock_glb_container(invalid_gltf, bin_size=32))

        invalid_report = validate_glb_file(invalid_glb_path)
        if invalid_report.passed:
            print("SELF_TEST_FAIL: Invalid fingerless low-poly GLB was not rejected!", file=sys.stderr)
            return 1

        joined_errors = " | ".join(invalid_report.errors)
        for required_err in (
            "BANNED_PRIMITIVE_ARTIFACT",
            "INSUFFICIENT_VERTICES",
            "MISSING_UV_TEXCOORD_0",
            "MISSING_FINGER_RIG",
        ):
            if required_err not in joined_errors:
                print(
                    f"SELF_TEST_FAIL: Expected error '{required_err}' missing from: {invalid_report.errors}",
                    file=sys.stderr,
                )
                return 1

        # Case 3: Verify 5-file scaffold generation & zero primitive generation code
        scaffold_dir = tmp_dir / "scaffold_out"
        generated = scaffold_character_package(
            asset_id="hero_valkyrie_v1",
            glb_res_path="res://assets/models/heroes/hero_valkyrie_v1.glb",
            output_dir=scaffold_dir,
        )
        if len(generated) != 5:
            print(f"SELF_TEST_FAIL: Expected exactly 5 scaffold files, got {len(generated)}", file=sys.stderr)
            return 1

        forbidden_codegen_tokens = (
            "SphereMesh.new",
            "CylinderMesh.new",
            "CapsuleMesh.new",
            "BoxMesh.new",
            "primitive_uv_sphere_add",
            "primitive_cylinder_add",
            "ImageDraw",
        )
        for fpath in generated:
            if not fpath.is_file() or fpath.stat().st_size == 0:
                print(f"SELF_TEST_FAIL: Missing or empty scaffold file {fpath}", file=sys.stderr)
                return 1
            text = fpath.read_text(encoding="utf-8")
            for tok in forbidden_codegen_tokens:
                if tok in text:
                    print(f"SELF_TEST_FAIL: Forbidden primitive token '{tok}' in {fpath}", file=sys.stderr)
                    return 1
            if fpath.suffix == ".json":
                parsed = json.loads(text)
                assert isinstance(parsed, dict)

    print("CHAR_PIPELINE_SCAFFOLD_SELF_TEST_PASS")
    return 0


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="BioForge HeroCraft 3D Character GLB Quality Gate & 4-Slot Look-Dev / 5-Angle Audit Scaffold"
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run deterministic self-tests (valid GLB pass, fingerless/low-poly GLB reject, 5 scaffold files).",
    )
    sub = parser.add_subparsers(dest="command")

    p_val = sub.add_parser("validate-glb", help="Validate external .glb before [ART-AUDITOR] submission.")
    p_val.add_argument("glb_path", type=Path, help="Path to the .glb file to inspect.")
    p_val.add_argument(
        "--asset-type",
        choices=("character", "weapon", "prop"),
        default="character",
        help="Asset category ('character' enforces skeletal skinning + 5-finger joints).",
    )
    p_val.add_argument(
        "--min-vertices",
        type=int,
        default=DEFAULT_MIN_CHAR_VERTICES,
        help=f"Minimum total vertex count (default: {DEFAULT_MIN_CHAR_VERTICES}).",
    )
    p_val.add_argument(
        "--allow-amputee-left",
        action="store_true",
        help="Exempt left-hand finger check for intentional one-armed character designs.",
    )
    p_val.add_argument(
        "--allow-amputee-right",
        action="store_true",
        help="Exempt right-hand finger check for intentional one-armed character designs.",
    )
    p_val.add_argument("--json", action="store_true", help="Print full JSON validation report.")

    p_scaf = sub.add_parser(
        "scaffold",
        help="Generate 5-file 4-Slot Cel Look-Dev + BoneMap + 5-Angle [ART-AUDITOR] Capture scaffold.",
    )
    p_scaf.add_argument("--id", required=True, dest="asset_id", help="Character/asset identifier (e.g. hero_valkyrie_v1).")
    p_scaf.add_argument("--glb", required=True, dest="glb_res_path", help="Godot res:// path of the validated .glb.")
    p_scaf.add_argument("--out", required=True, type=Path, dest="out_dir", help="Target directory for the 5 scaffold files.")
    p_scaf.add_argument(
        "--track",
        default="HYBRID_PATH_A_PLUS_B",
        help="Pipeline track tag recorded in manifest.json.",
    )
    p_scaf.add_argument(
        "--license",
        default="VRoid Commercial Guidelines / CC0 Base + Paid Commercial AI Outfit",
        dest="source_license",
        help="Asset provenance/license summary recorded in manifest.json.",
    )
    return parser


def main(argv: Optional[List[str]] = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    if args.command == "validate-glb":
        report = validate_glb_file(
            glb_path=args.glb_path,
            asset_type=args.asset_type,
            min_vertices=args.min_vertices,
            allow_amputee_left=args.allow_amputee_left,
            allow_amputee_right=args.allow_amputee_right,
        )
        if args.json:
            print(json.dumps(report.to_dict(), indent=2, ensure_ascii=False))
        else:
            verdict_str = "GLB_GATE_PASS" if report.passed else "GLB_GATE_REJECT"
            print(
                f"{verdict_str} path={report.path} verts={report.vertex_count} "
                f"mats={report.material_count} fingers_L={len(report.left_finger_joints)} "
                f"fingers_R={len(report.right_finger_joints)}"
            )
            for warn in report.warnings:
                print(f"  WARN: {warn}")
            for err in report.errors:
                print(f"  ERROR: {err}", file=sys.stderr)
        return 0 if report.passed else 2

    if args.command == "scaffold":
        files = scaffold_character_package(
            asset_id=args.asset_id,
            glb_res_path=args.glb_res_path,
            output_dir=args.out_dir,
            pipeline_track=args.track,
            source_license=args.source_license,
        )
        for fpath in files:
            print(f"SCAFFOLD_CREATED={fpath}")
        return 0

    parser.print_help()
    return 1


if __name__ == "__main__":
    sys.exit(main())
