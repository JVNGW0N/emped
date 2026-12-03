#!/usr/bin/env python3
"""
BioForge Studio × HeroCraft — Mixamo 3D Mocap Blender 5.3 Retargeting Pipeline
Owner: #4/#7 3D Avatar, Motion & Rigging Team

Scans C:\\dev\\emped_mixamo_raw\\ (READY.flag, MANIFEST.json, 15 core .fbx + 6 .zip packs),
extracts packs to %TEMP%, strips mesh-only character bots (X Bot / Y Bot), normalizes all
clips to 30 fps In-Place (0.000m horizontal Hips XZ drift while preserving vertical Y jump/fall
arcs and ground foot contact), and retargets via global-delta quaternion projection onto
HeroCraft's 53-bone `Rig/Skeleton3D` (`DEF-*` / `SkeletonProfileHumanoid` 1:1 compatible)
into lightweight Armature+Animation-only .glb bundles under `assets/models/animations/mixamo/`.

Usage:
  py tools/import_mixamo_mocap.py
  py tools/import_mixamo_mocap.py --core-only
  py tools/import_mixamo_mocap.py --jobs 4
  py tools/import_mixamo_mocap.py --self-test
"""

from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple


# Detect whether we are running inside Blender's embedded Python (`--blender-worker`)
IN_BLENDER = False
try:
    import bpy  # type: ignore

    IN_BLENDER = True
except ImportError:
    IN_BLENDER = False


REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_RAW_DIR = Path(r"C:\dev\emped_mixamo_raw")
DEFAULT_BASE_GLB = REPO_ROOT / "assets" / "models" / "base_fighter.glb"
DEFAULT_OUT_DIR = REPO_ROOT / "assets" / "models" / "animations" / "mixamo"
TARGET_FPS = 30

CORE_15_EXPECTED: Tuple[str, ...] = (
    "Lead Jab",
    "Cross Punch",
    "Hook Punch",
    "Uppercut",
    "Roundhouse Kick",
    "Mma Kick",
    "Flying Kick",
    "Chapa Giratoria 2",
    "Mutant Swiping",
    "Center Block",
    "Hit To Body",
    "Head Hit",
    "Stomach Hit",
    "Knocked Down",
    "Getting Up",
)

PACK_BUNDLE_MAP: Dict[str, str] = {
    "Capoeira Pack": "mixamo_capoeira",
    "Action Adventure Pack": "mixamo_action_adventure",
    "Pro Melee Axe Pack": "mixamo_pro_melee_axe",
    "Great Sword Pack": "mixamo_great_sword",
    "Pro Sword and Shield Pack": "mixamo_pro_sword_shield",
    "Sword and Shield Pack": "mixamo_sword_shield",
}

# Exact 52-bone 1:1 anatomical mapping:
# Mixamo (65-bone rig) -> base_fighter.glb (53-bone DEF-* rig) -> Godot 4.7 SkeletonProfileHumanoid -> VRoid J_Bip_*
HUMANOID_52_TABLE: Tuple[Tuple[str, str, str, str], ...] = (
    # (Mixamo stripped name, DEF-* bone, SkeletonProfileHumanoid bone, VRoid J_Bip_* bone)
    ("Hips", "DEF-hips", "Hips", "J_Bip_C_Hips"),
    ("Spine", "DEF-spine.001", "Spine", "J_Bip_C_Spine"),
    ("Spine1", "DEF-spine.002", "Chest", "J_Bip_C_Chest"),
    ("Spine2", "DEF-spine.003", "UpperChest", "J_Bip_C_UpperChest"),
    ("Neck", "DEF-neck", "Neck", "J_Bip_C_Neck"),
    ("Head", "DEF-head", "Head", "J_Bip_C_Head"),
    ("LeftShoulder", "DEF-shoulder.L", "LeftShoulder", "J_Bip_L_Shoulder"),
    ("LeftArm", "DEF-upper_arm.L", "LeftUpperArm", "J_Bip_L_UpperArm"),
    ("LeftForeArm", "DEF-forearm.L", "LeftLowerArm", "J_Bip_L_LowerArm"),
    ("LeftHand", "DEF-hand.L", "LeftHand", "J_Bip_L_Hand"),
    ("LeftHandThumb1", "DEF-thumb.01.L", "LeftThumbMetacarpal", "J_Bip_L_Thumb1"),
    ("LeftHandThumb2", "DEF-thumb.02.L", "LeftThumbProximal", "J_Bip_L_Thumb2"),
    ("LeftHandThumb3", "DEF-thumb.03.L", "LeftThumbDistal", "J_Bip_L_Thumb3"),
    ("LeftHandIndex1", "DEF-f_index.01.L", "LeftIndexProximal", "J_Bip_L_Index1"),
    ("LeftHandIndex2", "DEF-f_index.02.L", "LeftIndexIntermediate", "J_Bip_L_Index2"),
    ("LeftHandIndex3", "DEF-f_index.03.L", "LeftIndexDistal", "J_Bip_L_Index3"),
    ("LeftHandMiddle1", "DEF-f_middle.01.L", "LeftMiddleProximal", "J_Bip_L_Middle1"),
    ("LeftHandMiddle2", "DEF-f_middle.02.L", "LeftMiddleIntermediate", "J_Bip_L_Middle2"),
    ("LeftHandMiddle3", "DEF-f_middle.03.L", "LeftMiddleDistal", "J_Bip_L_Middle3"),
    ("LeftHandRing1", "DEF-f_ring.01.L", "LeftRingProximal", "J_Bip_L_Ring1"),
    ("LeftHandRing2", "DEF-f_ring.02.L", "LeftRingIntermediate", "J_Bip_L_Ring2"),
    ("LeftHandRing3", "DEF-f_ring.03.L", "LeftRingDistal", "J_Bip_L_Ring3"),
    ("LeftHandPinky1", "DEF-f_pinky.01.L", "LeftLittleProximal", "J_Bip_L_Little1"),
    ("LeftHandPinky2", "DEF-f_pinky.02.L", "LeftLittleIntermediate", "J_Bip_L_Little2"),
    ("LeftHandPinky3", "DEF-f_pinky.03.L", "LeftLittleDistal", "J_Bip_L_Little3"),
    ("RightShoulder", "DEF-shoulder.R", "RightShoulder", "J_Bip_R_Shoulder"),
    ("RightArm", "DEF-upper_arm.R", "RightUpperArm", "J_Bip_R_UpperArm"),
    ("RightForeArm", "DEF-forearm.R", "RightLowerArm", "J_Bip_R_LowerArm"),
    ("RightHand", "DEF-hand.R", "RightHand", "J_Bip_R_Hand"),
    ("RightHandThumb1", "DEF-thumb.01.R", "RightThumbMetacarpal", "J_Bip_R_Thumb1"),
    ("RightHandThumb2", "DEF-thumb.02.R", "RightThumbProximal", "J_Bip_R_Thumb2"),
    ("RightHandThumb3", "DEF-thumb.03.R", "RightThumbDistal", "J_Bip_R_Thumb3"),
    ("RightHandIndex1", "DEF-f_index.01.R", "RightIndexProximal", "J_Bip_R_Index1"),
    ("RightHandIndex2", "DEF-f_index.02.R", "RightIndexIntermediate", "J_Bip_R_Index2"),
    ("RightHandIndex3", "DEF-f_index.03.R", "RightIndexDistal", "J_Bip_R_Index3"),
    ("RightHandMiddle1", "DEF-f_middle.01.R", "RightMiddleProximal", "J_Bip_R_Middle1"),
    ("RightHandMiddle2", "DEF-f_middle.02.R", "RightMiddleIntermediate", "J_Bip_R_Middle2"),
    ("RightHandMiddle3", "DEF-f_middle.03.R", "RightMiddleDistal", "J_Bip_R_Middle3"),
    ("RightHandRing1", "DEF-f_ring.01.R", "RightRingProximal", "J_Bip_R_Ring1"),
    ("RightHandRing2", "DEF-f_ring.02.R", "RightRingIntermediate", "J_Bip_R_Ring2"),
    ("RightHandRing3", "DEF-f_ring.03.R", "RightRingDistal", "J_Bip_R_Ring3"),
    ("RightHandPinky1", "DEF-f_pinky.01.R", "RightLittleProximal", "J_Bip_R_Little1"),
    ("RightHandPinky2", "DEF-f_pinky.02.R", "RightLittleIntermediate", "J_Bip_R_Little2"),
    ("RightHandPinky3", "DEF-f_pinky.03.R", "RightLittleDistal", "J_Bip_R_Little3"),
    ("LeftUpLeg", "DEF-thigh.L", "LeftUpperLeg", "J_Bip_L_UpperLeg"),
    ("LeftLeg", "DEF-shin.L", "LeftLowerLeg", "J_Bip_L_LowerLeg"),
    ("LeftFoot", "DEF-foot.L", "LeftFoot", "J_Bip_L_Foot"),
    ("LeftToeBase", "DEF-toe.L", "LeftToes", "J_Bip_L_ToeBase"),
    ("RightUpLeg", "DEF-thigh.R", "RightUpperLeg", "J_Bip_R_UpperLeg"),
    ("RightLeg", "DEF-shin.R", "RightLowerLeg", "J_Bip_R_LowerLeg"),
    ("RightFoot", "DEF-foot.R", "RightFoot", "J_Bip_R_Foot"),
    ("RightToeBase", "DEF-toe.R", "RightToes", "J_Bip_R_ToeBase"),
)

MIXAMO_TO_DEF: Dict[str, str] = {m: d for m, d, _, _ in HUMANOID_52_TABLE}
FINGER_DEF_BONES = {
    d
    for _, d, _, _ in HUMANOID_52_TABLE
    if any(k in d for k in ("thumb", "f_index", "f_middle", "f_ring", "f_pinky"))
}


def sanitize_clip_name(raw_stem: str, preserve_title_case: bool = False) -> str:
    """Convert raw Mixamo filename stem into a deterministic Godot-safe clip identifier."""
    s = raw_stem.strip()
    if preserve_title_case:
        s = re.sub(r"[^A-Za-z0-9]+", "_", s).strip("_")
        return s
    s = s.lower()
    s = re.sub(r"[^a-z0-9]+", "_", s).strip("_")
    return s


def is_loop_candidate(clip_name: str) -> bool:
    """Identify continuous locomotion/idle/strafe/ginga loops vs one-shot combat actions."""
    low = clip_name.lower()
    non_loop_tokens = (
        "attack",
        "slash",
        "punch",
        "jab",
        "hook",
        "uppercut",
        "kick",
        "chapa",
        "martelo",
        "armada",
        "bencao",
        "pontera",
        "meia_lua",
        "queshada",
        "rasteira",
        "esquiva",
        "macaco",
        "troca",
        "au_to",
        "_to_",
        "jump",
        "falling_to",
        "landing",
        "death",
        "knocked",
        "getting_up",
        "impact",
        "hit",
        "react",
        "disarm",
        "draw",
        "sheath",
        "equip",
        "turn",
        "cast",
        "power_up",
        "taunt",
        "swiping",
        "looking",
    )
    if any(tok in low for tok in non_loop_tokens):
        return False
    loop_tokens = (
        "idle",
        "walk",
        "walking",
        "run",
        "running",
        "strafe",
        "sneak",
        "crouching",
        "ginga",
    )
    return any(tok in low for tok in loop_tokens)


# ==============================================================================
# BLENDER 5.3 WORKER IMPLEMENTATION (`--blender-worker`)
# ==============================================================================
def _run_blender_bundle_worker(spec_path: Path, out_report_path: Path) -> int:
    import bmesh  # type: ignore
    from bpy_extras import anim_utils  # type: ignore
    from mathutils import Quaternion, Vector  # type: ignore

    spec = json.loads(spec_path.read_text(encoding="utf-8"))
    base_glb = Path(spec["base_glb"])
    out_glb = Path(spec["out_glb"])
    bundle_id = spec["bundle_id"]
    clips: List[Dict[str, Any]] = spec["clips"]

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(base_glb))

    if "Rig" not in bpy.data.objects:
        raise RuntimeError(f"Expected 'Rig' armature in {base_glb}")
    rig = bpy.data.objects["Rig"]

    # Purge base_fighter.glb actions, materials, and heavy Mannequin mesh
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)
    if rig.animation_data:
        rig.animation_data_clear()

    for obj in list(bpy.data.objects):
        if obj != rig:
            bpy.data.objects.remove(obj, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    for mat in list(bpy.data.materials):
        bpy.data.materials.remove(mat)
    for img in list(bpy.data.images):
        bpy.data.images.remove(img)

    # Attach 36-byte 1-triangle zero-area skin anchor so glTF 2.0 exports a genuine `skins` array
    # (`Rig/Skeleton3D` in Godot 4.7) with ~0 bytes mesh overhead!
    anchor_me = bpy.data.meshes.new("RigSkinAnchor_Mesh")
    bm = bmesh.new()
    v0 = bm.verts.new((0.0, 0.0, 0.0))
    v1 = bm.verts.new((0.00005, 0.0, 0.0))
    v2 = bm.verts.new((0.0, 0.00005, 0.0))
    bm.faces.new((v0, v1, v2))
    bm.to_mesh(anchor_me)
    bm.free()

    anchor_obj = bpy.data.objects.new("RigSkinAnchor", anchor_me)
    bpy.context.scene.collection.objects.link(anchor_obj)
    anchor_obj.parent = rig
    vg = anchor_obj.vertex_groups.new(name="root")
    vg.add([0, 1, 2], 1.0, "REPLACE")
    arm_mod = anchor_obj.modifiers.new(name="Armature", type="ARMATURE")
    arm_mod.object = rig

    bpy.context.scene.render.fps = TARGET_FPS
    bpy.context.view_layer.update()

    # Precompute target Rig rest poses & topological parent->child hierarchy for zero-depsgraph FK
    tgt_mw = rig.matrix_world.copy()
    tgt_mw_inv = tgt_mw.inverted()
    tgt_mw_rot = tgt_mw.to_quaternion()
    tgt_mw_rot_inv = tgt_mw_rot.inverted()

    tgt_rest_world_rot: Dict[str, Any] = {}
    tgt_bone_rest_arm_mat: Dict[str, Any] = {}
    tgt_bone_rest_arm_rot: Dict[str, Any] = {}
    tgt_bone_parent: Dict[str, Optional[str]] = {}
    tgt_rel_rest_mat: Dict[str, Any] = {}
    tgt_rel_rest_rot: Dict[str, Any] = {}

    for b in rig.data.bones:
        tgt_rest_world_rot[b.name] = (tgt_mw @ b.matrix_local).to_quaternion()
        tgt_bone_rest_arm_mat[b.name] = b.matrix_local.copy()
        tgt_bone_rest_arm_rot[b.name] = b.matrix_local.to_quaternion()
        p_name = b.parent.name if b.parent else None
        tgt_bone_parent[b.name] = p_name
        if b.parent:
            rel_m = b.parent.matrix_local.inverted() @ b.matrix_local
        else:
            rel_m = b.matrix_local.copy()
        tgt_rel_rest_mat[b.name] = rel_m
        tgt_rel_rest_rot[b.name] = rel_m.to_quaternion()

    tgt_hips_rest_world_pos = (tgt_mw @ rig.data.bones["DEF-hips"].head_local).copy()
    tgt_thigh_rest_z = float((tgt_mw @ rig.data.bones["DEF-thigh.R"].head_local).z)
    tgt_hips_rest_arm_head = rig.data.bones["DEF-hips"].head_local.copy()
    tgt_hips_rest_arm_3x3_inv = rig.data.bones["DEF-hips"].matrix_local.to_3x3().inverted()

    topo_all_bones: List[str] = []

    def _visit_bone(b_obj) -> None:
        topo_all_bones.append(b_obj.name)
        for ch in b_obj.children:
            _visit_bone(ch)

    for rb in rig.data.bones:
        if rb.parent is None:
            _visit_bone(rb)

    def _strip_prefix(bname: str) -> str:
        return bname.split(":", 1)[1] if ":" in bname else bname

    def _decimate_quat_keys(quats: List[Any], max_angle_rad: float) -> List[int]:
        """Keep exact endpoints & strike extrema while collapsing collinear/static slerp segments."""
        n = len(quats)
        if n <= 2:
            return list(range(n))
        kept = [0, n - 1]
        stack = [(0, n - 1)]
        while stack:
            i0, i1 = stack.pop()
            if i1 - i0 <= 1:
                continue
            q0 = quats[i0]
            q1 = quats[i1]
            span = float(i1 - i0)
            worst_err = -1.0
            worst_idx = -1
            for k in range(i0 + 1, i1):
                alpha = float(k - i0) / span
                q_interp = q0.slerp(q1, alpha)
                dot_v = min(1.0, abs(float(q_interp.dot(quats[k]))))
                ang = 2.0 * math.acos(dot_v)
                if ang > worst_err:
                    worst_err = ang
                    worst_idx = k
            if worst_err > max_angle_rad and worst_idx > i0:
                kept.append(worst_idx)
                stack.append((i0, worst_idx))
                stack.append((worst_idx, i1))
        kept.sort()
        return kept

    def _decimate_vec_keys(vecs: List[Any], max_dist: float) -> List[int]:
        n = len(vecs)
        if n <= 2:
            return list(range(n))
        kept = [0, n - 1]
        stack = [(0, n - 1)]
        while stack:
            i0, i1 = stack.pop()
            if i1 - i0 <= 1:
                continue
            v0 = vecs[i0]
            v1 = vecs[i1]
            span = float(i1 - i0)
            worst_err = -1.0
            worst_idx = -1
            for k in range(i0 + 1, i1):
                alpha = float(k - i0) / span
                v_interp = v0.lerp(v1, alpha)
                err = (v_interp - vecs[k]).length
                if err > worst_err:
                    worst_err = err
                    worst_idx = k
            if worst_err > max_dist and worst_idx > i0:
                kept.append(worst_idx)
                stack.append((i0, worst_idx))
                stack.append((worst_idx, i1))
        kept.sort()
        return kept

    if not rig.animation_data:
        rig.animation_data_create()

    clip_reports: List[Dict[str, Any]] = []

    for clip_entry in clips:
        fbx_path = Path(clip_entry["fbx_path"])
        clip_name = str(clip_entry["clip_name"])
        raw_name = str(clip_entry["raw_name"])

        before_objs = set(bpy.data.objects)
        before_acts = set(bpy.data.actions)
        before_meshes = set(bpy.data.meshes)
        before_mats = set(bpy.data.materials)

        bpy.ops.import_scene.fbx(filepath=str(fbx_path))

        new_objs = [o for o in bpy.data.objects if o not in before_objs]
        new_acts = [a for a in bpy.data.actions if a not in before_acts]
        new_meshes = [m for m in bpy.data.meshes if m not in before_meshes]
        new_mats = [m for m in bpy.data.materials if m not in before_mats]

        arm_candidates = [o for o in new_objs if o.type == "ARMATURE"]
        if not arm_candidates:
            for o in new_objs:
                bpy.data.objects.remove(o, do_unlink=True)
            continue
        src_arm = arm_candidates[0]
        src_act = (
            src_arm.animation_data.action
            if (src_arm.animation_data and src_arm.animation_data.action)
            else (new_acts[0] if new_acts else None)
        )
        if src_act is None:
            for o in new_objs:
                bpy.data.objects.remove(o, do_unlink=True)
            continue

        src_mw = src_arm.matrix_world.copy()
        src_map: Dict[str, str] = {}
        src_rest_world_rot: Dict[str, Any] = {}
        for b in src_arm.data.bones:
            clean = _strip_prefix(b.name)
            if clean in MIXAMO_TO_DEF:
                def_name = MIXAMO_TO_DEF[clean]
                src_map[def_name] = b.name
                src_rest_world_rot[def_name] = (src_mw @ b.matrix_local).to_quaternion()

        if "DEF-hips" not in src_map:
            for o in new_objs:
                bpy.data.objects.remove(o, do_unlink=True)
            for a in new_acts:
                bpy.data.actions.remove(a)
            continue

        src_hips_name = src_map["DEF-hips"]
        src_hips_rest_world_pos = (src_mw @ src_arm.data.bones[src_hips_name].head_local).copy()
        src_upleg_name = src_map.get("DEF-thigh.R", src_hips_name)
        src_upleg_rest_z = float((src_mw @ src_arm.data.bones[src_upleg_name].head_local).z)
        leg_scale = tgt_thigh_rest_z / max(src_upleg_rest_z, 0.25)
        leg_scale = max(0.75, min(1.25, leg_scale))

        # Resample source frame range cleanly onto 30fps
        src_fps = float(bpy.context.scene.render.fps) if bpy.context.scene.render.fps > 0 else 30.0
        f_start_raw = float(src_act.frame_range[0])
        f_end_raw = float(src_act.frame_range[1])
        dur_raw_sec = max(0.0, (f_end_raw - f_start_raw) / src_fps)
        n_frames = max(2, int(round(dur_raw_sec * TARGET_FPS)) + 1)

        topo_mapped = [bn for bn in topo_all_bones if bn in src_map]
        frames_rot: Dict[str, List[Any]] = {bn: [] for bn in topo_mapped}

        src_hips_z_list: List[float] = []
        src_min_foot_z_list: List[float] = []
        tgt_min_foot_rel_z_list: List[float] = []
        raw_xz_drift_max = 0.0

        # Track strike telemetry on target skeleton in Godot coordinates (+Z = -Y_blender, +Y = +Z_blender)
        limb_peaks: Dict[str, Tuple[float, int, float]] = {
            "left_hand": (-999.0, 0, 0.0),
            "right_hand": (-999.0, 0, 0.0),
            "left_foot": (-999.0, 0, 0.0),
            "right_foot": (-999.0, 0, 0.0),
        }

        src_foot_bones = [
            src_map[k]
            for k in ("DEF-foot.L", "DEF-toe.L", "DEF-foot.R", "DEF-toe.R")
            if k in src_map
        ]

        hips_f0_xy: Optional[Tuple[float, float]] = None

        for fi in range(n_frames):
            t_sec = float(fi) / float(TARGET_FPS)
            src_frame = f_start_raw + t_sec * src_fps
            if src_frame > f_end_raw:
                src_frame = f_end_raw
            bpy.context.scene.frame_set(int(src_frame), subframe=src_frame - int(src_frame))
            bpy.context.view_layer.update()

            hips_cur_w = src_mw @ src_arm.pose.bones[src_hips_name].head
            if hips_f0_xy is None:
                hips_f0_xy = (float(hips_cur_w.x), float(hips_cur_w.y))
            else:
                dx = float(hips_cur_w.x) - hips_f0_xy[0]
                dy = float(hips_cur_w.y) - hips_f0_xy[1]
                raw_xz_drift_max = max(raw_xz_drift_max, math.hypot(dx, dy))

            src_hips_z_list.append(float(hips_cur_w.z))
            if src_foot_bones:
                s_fz = min(float((src_mw @ src_arm.pose.bones[sb].head).z) for sb in src_foot_bones)
            else:
                s_fz = 0.0
            src_min_foot_z_list.append(s_fz)

            # Global-delta rotation projection
            desired_world_rot: Dict[str, Any] = {}
            for def_name in topo_mapped:
                sb_name = src_map[def_name]
                pb_src = src_arm.pose.bones[sb_name]
                cur_src_world_q = (src_mw @ pb_src.matrix).to_quaternion()
                delta_world_q = cur_src_world_q @ src_rest_world_rot[def_name].inverted()
                desired_world_rot[def_name] = delta_world_q @ tgt_rest_world_rot[def_name]

            # Algebraic parent->child FK on target Rig (computes both PoseBone basis quats & relative joint positions!)
            posed_arm_rot: Dict[str, Any] = {"root": tgt_bone_rest_arm_rot["root"]}
            # Position relative to DEF-hips at origin in Blender world space (rot-only FK from DEF-hips)
            world_rel_pos: Dict[str, Any] = {"DEF-hips": Vector((0.0, 0.0, 0.0))}

            for def_name in topo_all_bones:
                if def_name == "root":
                    continue
                p_name = tgt_bone_parent[def_name]
                p_posed_q = posed_arm_rot.get(p_name, Quaternion()) if p_name else Quaternion()
                unposed_q = p_posed_q @ tgt_rel_rest_rot[def_name]

                if def_name in desired_world_rot:
                    target_arm_q = tgt_mw_rot_inv @ desired_world_rot[def_name]
                    q_basis = unposed_q.inverted() @ target_arm_q
                    q_basis.normalize()
                    if frames_rot[def_name] and frames_rot[def_name][-1].dot(q_basis) < 0.0:
                        q_basis = -q_basis
                    frames_rot[def_name].append(q_basis)
                    posed_arm_rot[def_name] = target_arm_q
                else:
                    posed_arm_rot[def_name] = unposed_q

                if def_name != "DEF-hips" and p_name in world_rel_pos:
                    # Child head offset in parent bone's rest frame = tgt_rel_rest_mat[def_name].translation
                    offset_in_parent = tgt_rel_rest_mat[def_name].translation
                    world_parent_q = tgt_mw_rot @ p_posed_q
                    world_rel_pos[def_name] = world_rel_pos[p_name] + (world_parent_q @ offset_in_parent)

            foot_rels = [
                float(world_rel_pos[fb].z)
                for fb in ("DEF-foot.L", "DEF-toe.L", "DEF-foot.R", "DEF-toe.R")
                if fb in world_rel_pos
            ]
            tgt_min_foot_rel_z_list.append(min(foot_rels) if foot_rels else -0.90)

            # Record relative strike forward reach (-Y_blender = +Z_godot)
            for limb_key, b_key in (
                ("left_hand", "DEF-hand.L"),
                ("right_hand", "DEF-hand.R"),
                ("left_foot", "DEF-foot.L"),
                ("right_foot", "DEF-foot.R"),
            ):
                if b_key in world_rel_pos:
                    rel_v = world_rel_pos[b_key]
                    fwd_z = -float(rel_v.y)
                    if fwd_z > limb_peaks[limb_key][0]:
                        limb_peaks[limb_key] = (fwd_z, fi, float(rel_v.z))

        # Ground Foot Contact Calibration + Preserved Jump/Knockdown Vertical Y Trajectory
        naive_hips_z = [
            float(tgt_hips_rest_world_pos.z) + (sz - float(src_hips_rest_world_pos.z)) * leg_scale
            for sz in src_hips_z_list
        ]
        grounded_diffs = [
            (0.0152 + src_min_foot_z_list[i]) - (naive_hips_z[i] + tgt_min_foot_rel_z_list[i])
            for i in range(n_frames)
            if src_min_foot_z_list[i] < 0.055 and src_hips_z_list[i] > 0.45
        ]
        if grounded_diffs:
            grounded_diffs.sort()
            calib_dz = grounded_diffs[len(grounded_diffs) // 2]
            calib_dz = max(-0.14, min(0.14, calib_dz))
        else:
            calib_dz = 0.0

        frames_hips_loc: List[Any] = []
        final_hips_y_list: List[float] = []
        for fi in range(n_frames):
            hz = max(0.14, naive_hips_z[fi] + calib_dz)
            # Soft sole guard for standing/crouching frames so planted toes never sink under floor Y=0
            if src_hips_z_list[fi] > 0.48 and (hz + tgt_min_foot_rel_z_list[fi]) < 0.008:
                hz = 0.008 - tgt_min_foot_rel_z_list[fi]
            final_hips_y_list.append(hz)

            target_hips_world = Vector(
                (
                    float(tgt_hips_rest_world_pos.x),
                    float(tgt_hips_rest_world_pos.y),
                    hz,
                )
            )
            target_hips_arm = tgt_mw_inv @ target_hips_world
            delta_arm = target_hips_arm - tgt_hips_rest_arm_head
            loc_basis = tgt_hips_rest_arm_3x3_inv @ delta_arm
            frames_hips_loc.append(loc_basis)

        # Write Blender 5.3 Slotted Action + NLA Track
        out_act = bpy.data.actions.new(name=clip_name)
        rig.animation_data.action = out_act
        slot = out_act.slots.new(id_type="OBJECT", name="Rig") if len(out_act.slots) == 0 else out_act.slots[0]
        rig.animation_data.action_slot = slot
        cb = anim_utils.action_ensure_channelbag_for_slot(out_act, slot)

        kept_loc_indices = _decimate_vec_keys(frames_hips_loc, max_dist=0.0008)
        for axis_i in range(3):
            fc = cb.fcurves.new(data_path='pose.bones["DEF-hips"].location', index=axis_i)
            fc.keyframe_points.add(len(kept_loc_indices))
            co_flat: List[float] = []
            for ki in kept_loc_indices:
                co_flat.extend([float(ki), float(frames_hips_loc[ki][axis_i])])
            fc.keyframe_points.foreach_set("co", co_flat)
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR"
            fc.update()

        for def_name in topo_mapped:
            tol = 0.0080 if def_name in FINGER_DEF_BONES else 0.0012
            kept_q_indices = _decimate_quat_keys(frames_rot[def_name], max_angle_rad=tol)
            dpath = f'pose.bones["{def_name}"].rotation_quaternion'
            for qi in range(4):
                fc = cb.fcurves.new(data_path=dpath, index=qi)
                fc.keyframe_points.add(len(kept_q_indices))
                co_flat = []
                for ki in kept_q_indices:
                    co_flat.extend([float(ki), float(frames_rot[def_name][ki][qi])])
                fc.keyframe_points.foreach_set("co", co_flat)
                for kp in fc.keyframe_points:
                    kp.interpolation = "LINEAR"
                fc.update()

        track = rig.animation_data.nla_tracks.new()
        track.name = clip_name
        strip = track.strips.new(name=clip_name, start=0, action=out_act)
        strip.action_slot = slot
        track.mute = False
        rig.animation_data.action = None

        # Determine dominant striking limb & impact peak frame
        best_limb = max(limb_peaks.items(), key=lambda kv: kv[1][0])
        p_limb_name = best_limb[0]
        p_reach_m, p_frame_idx, p_rel_h = best_limb[1]
        p_abs_height = final_hips_y_list[p_frame_idx] + p_rel_h

        clip_reports.append(
            {
                "clip_name": clip_name,
                "raw_name": raw_name,
                "bundle_id": bundle_id,
                "fps": TARGET_FPS,
                "frames": n_frames,
                "duration_sec": round((n_frames - 1) / float(TARGET_FPS), 3),
                "loop": is_loop_candidate(clip_name),
                "mapped_bones": len(topo_mapped),
                "primary_limb": p_limb_name,
                "peak_frame": p_frame_idx,
                "peak_time_sec": round(p_frame_idx / float(TARGET_FPS), 3),
                "peak_reach_z_m": round(p_reach_m, 3),
                "peak_height_y_m": round(p_abs_height, 3),
                "hips_y_min_m": round(min(final_hips_y_list), 3),
                "hips_y_max_m": round(max(final_hips_y_list), 3),
                "raw_xz_drift_removed_m": round(raw_xz_drift_max, 3),
            }
        )

        # Clean up imported FBX datablocks immediately so memory stays flat
        for o in new_objs:
            if o.name in bpy.data.objects:
                bpy.data.objects.remove(o, do_unlink=True)
        for a in new_acts:
            if a.name in bpy.data.actions:
                bpy.data.actions.remove(a)
        for m in new_meshes:
            if m.name in bpy.data.meshes:
                bpy.data.meshes.remove(m)
        for m in new_mats:
            if m.name in bpy.data.materials:
                bpy.data.materials.remove(m)

    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.hide_set(False)
    anchor_obj.hide_set(False)
    rig.select_set(True)
    anchor_obj.select_set(True)
    bpy.context.view_layer.objects.active = rig

    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_frame_range=False,
        export_force_sampling=False,
        export_optimize_animation_size=True,
        export_optimize_animation_keep_anim_armature=True,
        export_materials="NONE",
    )

    report_payload = {
        "bundle_id": bundle_id,
        "glb_file": out_glb.name,
        "bytes": out_glb.stat().st_size,
        "mb": round(out_glb.stat().st_size / (1024.0 * 1024.0), 3),
        "clip_count": len(clip_reports),
        "clips": clip_reports,
    }
    out_report_path.write_text(json.dumps(report_payload, indent=2, ensure_ascii=False), encoding="utf-8")
    print(
        f"[BLENDER-OK] {out_glb.name}: clips={len(clip_reports)} size={report_payload['mb']:.3f} MB"
    )
    return 0


# ==============================================================================
# HOST ORCHESTRATOR & BONEMAP GENERATOR
# ==============================================================================
def find_blender_executable() -> Path:
    candidates = [
        Path(r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"),
        Path(r"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"),
        Path(r"C:\Program Files\Blender Foundation\Blender 4.3\blender.exe"),
    ]
    for c in candidates:
        if c.is_file():
            return c
    which_bl = shutil.which("blender")
    if which_bl:
        return Path(which_bl)
    raise FileNotFoundError("Blender 5.3 executable not found on workstation.")


def write_skeleton_profile_humanoid_bonemaps(out_dir: Path) -> None:
    """Write Godot 4.7 SkeletonProfileHumanoid BoneMap .tres resources for DEF-* and VRoid J_Bip_* rigs."""
    out_dir.mkdir(parents=True, exist_ok=True)

    def _format_bonemap(mapping_pairs: List[Tuple[str, str]]) -> str:
        lines = [
            '[gd_resource type="BoneMap" format=3]',
            "",
            '[sub_resource type="SkeletonProfileHumanoid" id="SkeletonProfileHumanoid_1"]',
            "",
            "[resource]",
            'profile = SubResource("SkeletonProfileHumanoid_1")',
        ]
        for hum_name, skel_bone in mapping_pairs:
            lines.append(f'bone_map/{hum_name} = &"{skel_bone}"')
        return "\n".join(lines) + "\n"

    def_pairs = [(hum, def_b) for _, def_b, hum, _ in HUMANOID_52_TABLE]
    jbip_pairs = [(hum, jbip_b) for _, _, hum, jbip_b in HUMANOID_52_TABLE]

    (out_dir / "bonemap_def_humanoid.tres").write_text(_format_bonemap(def_pairs), encoding="utf-8")
    (out_dir / "bonemap_jbip_humanoid.tres").write_text(_format_bonemap(jbip_pairs), encoding="utf-8")


def discover_and_stage_mixamo_sources(
    raw_dir: Path, extract_root: Path, core_only: bool = False
) -> List[Dict[str, Any]]:
    ready_flag = raw_dir / "READY.flag"
    manifest_file = raw_dir / "MANIFEST.json"
    if not ready_flag.is_file():
        raise FileNotFoundError(f"Missing READY.flag in {raw_dir}")
    if not manifest_file.is_file():
        raise FileNotFoundError(f"Missing MANIFEST.json in {raw_dir}")

    print(f"[INFO] Verified READY.flag: {ready_flag.read_text(encoding='utf-8').strip()}")
    raw_manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
    print(f"[INFO] Verified MANIFEST.json entries: {len(raw_manifest)}")

    # 1. Core 15 individual .fbx files -> mixamo_core_combat.glb
    core_clips: List[Dict[str, Any]] = []
    used_names = set()
    for expected_stem in CORE_15_EXPECTED:
        fbx_p = raw_dir / f"{expected_stem}.fbx"
        if not fbx_p.is_file():
            raise FileNotFoundError(f"Missing required core Mixamo FBX: {fbx_p}")
        cname = sanitize_clip_name(fbx_p.stem, preserve_title_case=True)
        used_names.add(cname.lower())
        core_clips.append(
            {
                "fbx_path": str(fbx_p),
                "raw_name": fbx_p.name,
                "clip_name": cname,
            }
        )

    # Include any extra top-level .fbx files if present
    for extra_fbx in sorted(raw_dir.glob("*.fbx")):
        if extra_fbx.stem in CORE_15_EXPECTED:
            continue
        if extra_fbx.stem.lower() in ("x bot", "y bot"):
            continue
        cname = sanitize_clip_name(extra_fbx.stem, preserve_title_case=True)
        if cname.lower() not in used_names:
            used_names.add(cname.lower())
            core_clips.append(
                {
                    "fbx_path": str(extra_fbx),
                    "raw_name": extra_fbx.name,
                    "clip_name": cname,
                }
            )

    bundles: List[Dict[str, Any]] = [
        {
            "bundle_id": "mixamo_core_combat",
            "pack_label": "Core 15 Individual Combat Mocap",
            "clips": core_clips,
        }
    ]

    if core_only:
        return bundles

    # 2. Extract 6 .zip packs into %TEMP% (zero raw extraction inside repo!)
    extract_root.mkdir(parents=True, exist_ok=True)
    for pack_stem, bundle_id in PACK_BUNDLE_MAP.items():
        zip_path = raw_dir / f"{pack_stem}.zip"
        if not zip_path.is_file():
            raise FileNotFoundError(f"Missing required Mixamo pack zip: {zip_path}")
        pack_dir = extract_root / pack_stem
        if pack_dir.exists():
            shutil.rmtree(pack_dir)
        pack_dir.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(zip_path, "r") as zf:
            zf.extractall(pack_dir)

        pack_clips: List[Dict[str, Any]] = []
        seen_in_pack = set()
        for fbx_p in sorted(pack_dir.rglob("*.fbx")):
            if fbx_p.stem.strip().lower() in ("x bot", "y bot"):
                continue
            base_cname = sanitize_clip_name(fbx_p.stem, preserve_title_case=False)
            cname = base_cname
            suffix_idx = 2
            while cname in seen_in_pack:
                cname = f"{base_cname}_v{suffix_idx}"
                suffix_idx += 1
            seen_in_pack.add(cname)
            pack_clips.append(
                {
                    "fbx_path": str(fbx_p),
                    "raw_name": fbx_p.name,
                    "clip_name": cname,
                }
            )
        bundles.append(
            {
                "bundle_id": bundle_id,
                "pack_label": pack_stem,
                "clips": pack_clips,
            }
        )

    return bundles


def _invoke_single_blender_job(
    blender_exe: Path,
    script_path: Path,
    base_glb: Path,
    out_dir: Path,
    work_dir: Path,
    bundle: Dict[str, Any],
) -> Dict[str, Any]:
    bundle_id = bundle["bundle_id"]
    spec_path = work_dir / f"{bundle_id}_spec.json"
    report_path = work_dir / f"{bundle_id}_report.json"
    out_glb = out_dir / f"{bundle_id}.glb"

    spec_payload = {
        "bundle_id": bundle_id,
        "base_glb": str(base_glb),
        "out_glb": str(out_glb),
        "clips": bundle["clips"],
    }
    spec_path.write_text(json.dumps(spec_payload, indent=2, ensure_ascii=False), encoding="utf-8")

    env = os.environ.copy()
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    cmd = [
        str(blender_exe),
        "-b",
        "--factory-startup",
        "--python-exit-code",
        "1",
        "-P",
        str(script_path),
        "--",
        "--blender-worker",
        "--spec",
        str(spec_path),
        "--report",
        str(report_path),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, env=env)
    if proc.returncode != 0:
        raise RuntimeError(
            f"Blender worker failed for {bundle_id} (exit={proc.returncode}):\n{proc.stdout}\n{proc.stderr}"
        )
    if not report_path.is_file():
        raise RuntimeError(f"Blender worker produced no report for {bundle_id}")
    report = json.loads(report_path.read_text(encoding="utf-8"))
    report["pack_label"] = bundle["pack_label"]
    return report


def run_self_test() -> int:
    assert sanitize_clip_name("Lead Jab", preserve_title_case=True) == "Lead_Jab"
    assert sanitize_clip_name("Chapa Giratoria 2", preserve_title_case=True) == "Chapa_Giratoria_2"
    assert sanitize_clip_name("sword and shield slash (2).fbx"[:-4]) == "sword_and_shield_slash_2"
    assert is_loop_candidate("ginga_forward") is True
    assert is_loop_candidate("sword_and_shield_idle") is True
    assert is_loop_candidate("Lead_Jab") is False
    assert is_loop_candidate("Roundhouse_Kick") is False
    assert is_loop_candidate("Knocked_Down") is False
    assert is_loop_candidate("standing_idle_looking_ver_1") is False
    assert len(HUMANOID_52_TABLE) == 52
    print("IMPORT_MIXAMO_MOCAP_SELF_TEST_PASS")
    return 0


def main(argv: Optional[List[str]] = None) -> int:
    if IN_BLENDER and "--" in sys.argv:
        bl_args = sys.argv[sys.argv.index("--") + 1 :]
        wp = argparse.ArgumentParser()
        wp.add_argument("--blender-worker", action="store_true")
        wp.add_argument("--spec", required=True)
        wp.add_argument("--report", required=True)
        wns = wp.parse_args(bl_args)
        return _run_blender_bundle_worker(Path(wns.spec), Path(wns.report))

    parser = argparse.ArgumentParser(description="BioForge HeroCraft Mixamo Mocap Retargeter")
    parser.add_argument("--raw-dir", type=Path, default=DEFAULT_RAW_DIR)
    parser.add_argument("--base-glb", type=Path, default=DEFAULT_BASE_GLB)
    parser.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR)
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--core-only", action="store_true")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    t0 = time.time()
    blender_exe = find_blender_executable()
    print(f"[INFO] Using Blender: {blender_exe}")

    temp_root = Path(os.environ.get("TEMP", tempfile.gettempdir())) / "emped_mixamo_pipeline_work"
    extract_dir = temp_root / "extracted_packs"
    specs_dir = temp_root / "worker_specs"
    specs_dir.mkdir(parents=True, exist_ok=True)

    bundles = discover_and_stage_mixamo_sources(args.raw_dir, extract_dir, core_only=args.core_only)
    total_clips_planned = sum(len(b["clips"]) for b in bundles)
    print(f"[INFO] Staged {len(bundles)} bundles ({total_clips_planned} mocap clips, X Bot meshes excluded).")

    args.out_dir.mkdir(parents=True, exist_ok=True)
    write_skeleton_profile_humanoid_bonemaps(args.out_dir)

    script_self = Path(__file__).resolve()
    reports_by_id: Dict[str, Dict[str, Any]] = {}

    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        fut_map = {
            pool.submit(
                _invoke_single_blender_job,
                blender_exe,
                script_self,
                args.base_glb,
                args.out_dir,
                specs_dir,
                b,
            ): b["bundle_id"]
            for b in bundles
        }
        for fut in concurrent.futures.as_completed(fut_map):
            bid = fut_map[fut]
            rep = fut.result()
            reports_by_id[bid] = rep
            print(f"[DONE] {bid}.glb -> {rep['clip_count']} clips ({rep['mb']:.3f} MB)")

    ordered_reports = [reports_by_id[b["bundle_id"]] for b in bundles]
    total_bytes = sum(int(r["bytes"]) for r in ordered_reports)
    total_clips = sum(int(r["clip_count"]) for r in ordered_reports)

    manifest_out = {
        "schema": "BioForge_HeroCraft_Mixamo_Mocap_Catalog_v1",
        "fps": TARGET_FPS,
        "in_place_xz_normalized": True,
        "vertical_y_preserved": True,
        "mesh_geometry_stripped": True,
        "target_skeleton": "Rig/Skeleton3D (53 DEF-* bones / 52 SkeletonProfileHumanoid mapped)",
        "bonemap_resources": [
            "res://assets/models/animations/mixamo/bonemap_def_humanoid.tres",
            "res://assets/models/animations/mixamo/bonemap_jbip_humanoid.tres",
        ],
        "total_bundles": len(ordered_reports),
        "total_clips": total_clips,
        "total_bytes": total_bytes,
        "total_mb": round(total_bytes / (1024.0 * 1024.0), 3),
        "bundles": ordered_reports,
    }
    manifest_path = args.out_dir / "mixamo_manifest.json"
    manifest_path.write_text(json.dumps(manifest_out, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    elapsed = time.time() - t0
    print(
        f"\n=== MIXAMO PIPELINE COMPLETE in {elapsed:.1f}s ===\n"
        f"Total Bundles: {len(ordered_reports)} | Total Clips: {total_clips} | Total GLB Size: {manifest_out['total_mb']:.3f} MB\n"
        f"Manifest: {manifest_path}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
