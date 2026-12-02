#!/usr/bin/env python3
"""
EMPED Wave 12A — 100% Commercial-Legal Motion Retargeting Pipeline
Retargets:
  Source A: KayKit Character Animations (CC0-1.0, sketchpunklabs/kaykit_char) -> 90 clips
  Source B: CMU Motion Capture BVH (Commercial-OK, una-dinosauria/cmu-mocap) -> 29 martial/combat/acro clips
Onto:
  assets/models/base_fighter.glb (53-bone Rig/Skeleton3D:DEF-* hierarchy)
Outputs:
  assets/models/animations/emped_kaykit_cc0.tres
  assets/models/animations/emped_cmu_martial.tres
"""

from __future__ import annotations

import json
import math
import os
import struct
import sys
import tempfile
import urllib.request
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np

# ---------------------------------------------------------------------------
# Paths & Remote Sources (100% Commercial-Legal: CC0 & CMU Public Dataset)
# ---------------------------------------------------------------------------
REPO_ROOT = Path(__file__).resolve().parent.parent
BASE_GLB_PATH = REPO_ROOT / "assets" / "models" / "base_fighter.glb"
ANIM_OUT_DIR = REPO_ROOT / "assets" / "models" / "animations"
KAYKIT_OUT_PATH = ANIM_OUT_DIR / "emped_kaykit_cc0.tres"
CMU_OUT_PATH = ANIM_OUT_DIR / "emped_cmu_martial.tres"

TEMP_BASE = Path(os.environ.get("TEMP", tempfile.gettempdir()))
KAYKIT_CACHE_DIR = TEMP_BASE / "emped_motion_audit" / "kaykit_raw"
CMU_CACHE_DIR = TEMP_BASE / "emped_w12_motion" / "cmu_raw"

KAYKIT_BASE_URL = "https://raw.githubusercontent.com/sketchpunklabs/kaykit_char/main/res/anim/"
KAYKIT_FILES = [
    "Med_CombatMelee.glb",
    "Med_CombatRanged.glb",
    "Med_MovementAdvanced.glb",
    "Med_MovementBasic.glb",
    "Med_General.glb",
    "Med_Special.glb",
]

KAYKIT_LOOP_CLIPS = {
    "Crawling",
    "Crouching",
    "Idle_A",
    "Idle_B",
    "Jump_Idle",
    "Melee_2H_Idle",
    "Melee_Blocking",
    "Melee_Unarmed_Idle",
    "Ranged_1H_Aiming",
    "Ranged_2H_Aiming",
    "Ranged_Bow_Aiming_Idle",
    "Ranged_Bow_Idle",
    "Running_A",
    "Running_B",
    "Running_HoldingBow",
    "Running_HoldingRifle",
    "Running_Strafe_Left",
    "Running_Strafe_Right",
    "Skeletons_Idle",
    "Skeletons_Walking",
    "Sneaking",
    "Walking_A",
    "Walking_B",
    "Walking_Backwards",
    "Walking_C",
}

CMU_BASE_URL = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/"
# Curated commercial-legal CMU combat, martial arts, swordplay, boxing & acrobatic clips
# Format: (subject, filename, clip_name, mode, window_sec, yaw_mode)
# mode: "kick" | "combat" | "acro"
# yaw_mode: "kick_dir" | "torso_avg" | "torso_start"
CMU_CURATED_CLIPS: List[Tuple[str, str, str, str, float, str]] = [
    ("135", "135_04.bvh", "karate_front_kick", "kick", 1.25, "kick_dir"),
    ("135", "135_07.bvh", "karate_roundhouse_kick", "kick", 1.30, "kick_dir"),
    ("135", "135_11.bvh", "karate_side_kick", "kick", 1.30, "kick_dir"),
    ("135", "135_09.bvh", "karate_lunge_punch", "combat", 1.35, "torso_avg"),
    ("135", "135_10.bvh", "karate_knifehand_strike", "combat", 1.35, "torso_avg"),
    ("135", "135_05.bvh", "karate_low_block", "combat", 1.35, "torso_avg"),
    ("135", "135_02.bvh", "karate_elbow_combo", "combat", 1.45, "torso_avg"),
    ("135", "135_01.bvh", "karate_kata_finisher", "combat", 1.50, "torso_avg"),
    ("135", "135_06.bvh", "karate_heian_combo", "combat", 1.45, "torso_avg"),
    ("144", "144_05.bvh", "kick_front_right", "kick", 1.25, "kick_dir"),
    ("144", "144_09.bvh", "kick_front_left", "kick", 1.25, "kick_dir"),
    ("143", "143_24.bvh", "brawler_heavy_kick", "kick", 1.25, "kick_dir"),
    ("141", "141_14.bvh", "combo_punch_and_kick", "kick", 1.40, "kick_dir"),
    ("002", "02_05.bvh", "martial_punch_strike", "combat", 1.25, "torso_avg"),
    ("002", "02_07.bvh", "swordplay_slash_a", "combat", 1.40, "torso_avg"),
    ("002", "02_08.bvh", "swordplay_slash_b", "combat", 1.40, "torso_avg"),
    ("002", "02_09.bvh", "swordplay_slash_c", "combat", 1.40, "torso_avg"),
    ("013", "13_17.bvh", "boxing_combo_a", "combat", 1.40, "torso_avg"),
    ("013", "13_18.bvh", "boxing_combo_b", "combat", 1.40, "torso_avg"),
    ("014", "14_01.bvh", "boxing_sparring_a", "combat", 1.45, "torso_avg"),
    ("014", "14_02.bvh", "boxing_sparring_b", "combat", 1.45, "torso_avg"),
    ("014", "14_03.bvh", "boxing_sparring_c", "combat", 1.45, "torso_avg"),
    ("015", "15_13.bvh", "boxing_jab_cross", "combat", 1.40, "torso_avg"),
    ("017", "17_10.bvh", "boxing_hook_upper", "combat", 1.40, "torso_avg"),
    ("144", "144_13.bvh", "punch_left_combo", "combat", 1.35, "torso_avg"),
    ("144", "144_20.bvh", "punch_heavy_combo", "combat", 1.35, "torso_avg"),
    ("143", "143_23.bvh", "brawler_punching", "combat", 1.35, "torso_avg"),
    ("144", "144_01.bvh", "acro_cartwheel", "acro", 1.55, "torso_start"),
    ("005", "05_06.bvh", "acro_pirouette_spin", "acro", 1.55, "torso_start"),
    ("127", "127_23.bvh", "acro_dive_roll", "acro", 1.50, "torso_start"),
]

# Ordered target DEF-* bones (topological parent-before-child)
TARGET_BONES_ORDERED = [
    "DEF-hips",
    "DEF-spine.001",
    "DEF-spine.002",
    "DEF-spine.003",
    "DEF-neck",
    "DEF-head",
    "DEF-shoulder.L",
    "DEF-upper_arm.L",
    "DEF-forearm.L",
    "DEF-hand.L",
    "DEF-shoulder.R",
    "DEF-upper_arm.R",
    "DEF-forearm.R",
    "DEF-hand.R",
    "DEF-thigh.L",
    "DEF-shin.L",
    "DEF-foot.L",
    "DEF-toe.L",
    "DEF-thigh.R",
    "DEF-shin.R",
    "DEF-foot.R",
    "DEF-toe.R",
]

SAMPLE_FPS = 20.0
TRACK_PREFIX = "Rig/Skeleton3D:"


# ---------------------------------------------------------------------------
# Quaternion Math Utilities (xyzw convention matching glTF & Godot)
# ---------------------------------------------------------------------------
def qnorm(q: np.ndarray) -> np.ndarray:
    n = float(np.linalg.norm(q))
    if n < 1e-12:
        return np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
    out = q / n
    if out[3] < 0.0:
        pass
    return out


def qinv(q: np.ndarray) -> np.ndarray:
    return np.array([-q[0], -q[1], -q[2], q[3]], dtype=np.float64)


def qmul(q1: np.ndarray, q2: np.ndarray) -> np.ndarray:
    x1, y1, z1, w1 = q1
    x2, y2, z2, w2 = q2
    return np.array(
        [
            w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2,
            w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
            w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2,
            w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2,
        ],
        dtype=np.float64,
    )


def qrot(q: np.ndarray, v: np.ndarray) -> np.ndarray:
    qv = q[:3]
    t = 2.0 * np.cross(qv, v)
    return v + q[3] * t + np.cross(qv, t)


def qslerp(q0: np.ndarray, q1: np.ndarray, t: float) -> np.ndarray:
    q0 = qnorm(q0)
    q1 = qnorm(q1)
    dot = float(np.dot(q0, q1))
    if dot < 0.0:
        q1 = -q1
        dot = -dot
    if dot > 0.9995:
        return qnorm(q0 + t * (q1 - q0))
    theta_0 = math.acos(min(1.0, max(-1.0, dot)))
    sin_0 = math.sin(theta_0)
    theta = theta_0 * t
    s0 = math.cos(theta) - dot * math.sin(theta) / sin_0
    s1 = math.sin(theta) / sin_0
    return qnorm(s0 * q0 + s1 * q1)


def q_from_axis_y(rad: float) -> np.ndarray:
    h = rad * 0.5
    return np.array([0.0, math.sin(h), 0.0, math.cos(h)], dtype=np.float64)


def quat_angle_diff(q1: np.ndarray, q2: np.ndarray) -> float:
    dot = min(1.0, abs(float(np.dot(q1, q2))))
    return 2.0 * math.acos(dot)


# ---------------------------------------------------------------------------
# GLB Binary / JSON Parsing
# ---------------------------------------------------------------------------
def read_glb(path: Path) -> Tuple[dict, bytes]:
    with open(path, "rb") as f:
        magic, ver, length = struct.unpack("<III", f.read(12))
        if magic != 0x46546C67:
            raise ValueError(f"Not a valid GLB file: {path}")
        clen, ctype = struct.unpack("<II", f.read(8))
        jdata = json.loads(f.read(clen).decode("utf-8"))
        blen, btype = struct.unpack("<II", f.read(8))
        bdata = f.read(blen)
    return jdata, bdata


def read_accessor(j: dict, b: bytes, idx: int) -> np.ndarray:
    acc = j["accessors"][idx]
    bv = j["bufferViews"][acc["bufferView"]]
    off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    cnt = acc["count"]
    fmt_map = {5126: "f", 5123: "H", 5125: "I", 5121: "B", 5122: "h", 5120: "b"}
    cnt_map = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    dt = np.dtype(fmt_map[acc["componentType"]])
    nc = cnt_map[acc["type"]]
    st = bv.get("byteStride", dt.itemsize * nc)
    if st == dt.itemsize * nc:
        arr = np.frombuffer(b, dtype=dt, count=cnt * nc, offset=off).reshape(cnt, nc)
    else:
        arr = np.zeros((cnt, nc), dtype=dt)
        for i in range(cnt):
            arr[i] = np.frombuffer(b, dtype=dt, count=nc, offset=off + i * st)
    return arr.astype(np.float64)


def compute_node_globals(
    nodes: List[dict],
    local_t: Optional[List[np.ndarray]] = None,
    local_r: Optional[List[np.ndarray]] = None,
) -> Tuple[List[np.ndarray], List[np.ndarray], Dict[int, int]]:
    parent: Dict[int, int] = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    n_cnt = len(nodes)
    if local_t is None:
        local_t = [np.array(n.get("translation", [0.0, 0.0, 0.0]), dtype=np.float64) for n in nodes]
    if local_r is None:
        local_r = [qnorm(np.array(n.get("rotation", [0.0, 0.0, 0.0, 1.0]), dtype=np.float64)) for n in nodes]

    gpos: List[Optional[np.ndarray]] = [None] * n_cnt
    grot: List[Optional[np.ndarray]] = [None] * n_cnt

    def resolve(idx: int) -> Tuple[np.ndarray, np.ndarray]:
        if grot[idx] is not None:
            return gpos[idx], grot[idx]  # type: ignore[return-value]
        if idx in parent:
            pp, pr = resolve(parent[idx])
            gp = pp + qrot(pr, local_t[idx])
            gr = qnorm(qmul(pr, local_r[idx]))
        else:
            gp = local_t[idx].copy()
            gr = local_r[idx].copy()
        gpos[idx] = gp
        grot[idx] = gr
        return gp, gr

    for i in range(n_cnt):
        resolve(i)
    return gpos, grot, parent  # type: ignore[return-value]


class BaseRigInfo:
    """Exact rest pose metadata extracted from assets/models/base_fighter.glb."""

    def __init__(self, glb_path: Path) -> None:
        j, _ = read_glb(glb_path)
        self.nodes = j["nodes"]
        self.name_to_idx = {n.get("name", f"node_{i}"): i for i, n in enumerate(self.nodes)}
        self.gpos, self.grot, self.parent = compute_node_globals(self.nodes)
        self.local_pos = [
            np.array(n.get("translation", [0.0, 0.0, 0.0]), dtype=np.float64) for n in self.nodes
        ]
        self.local_rot = [
            qnorm(np.array(n.get("rotation", [0.0, 0.0, 0.0, 1.0]), dtype=np.float64)) for n in self.nodes
        ]
        self.root_idx = self.name_to_idx["root"]
        self.hips_idx = self.name_to_idx["DEF-hips"]
        self.root_rest_grot = self.grot[self.root_idx]
        self.root_rest_grot_inv = qinv(self.root_rest_grot)
        self.hips_rest_pos_in_root = self.local_pos[self.hips_idx].copy()
        self.hips_rest_world_y = float(self.gpos[self.hips_idx][1])
        self.foot_rest_world_y = float(
            min(self.gpos[self.name_to_idx["DEF-foot.L"]][1], self.gpos[self.name_to_idx["DEF-foot.R"]][1])
        )
        self.leg_height = self.hips_rest_world_y - self.foot_rest_world_y


# ---------------------------------------------------------------------------
# Generic Target Animation Builder (Global Delta -> Target Local)
# ---------------------------------------------------------------------------
def build_retargeted_clip(
    base: BaseRigInfo,
    times: np.ndarray,
    delta_world_fn,  # callable(t_idx) -> Dict[str, np.ndarray] mapping DEF-* name -> global delta quat
    hips_world_offset_fn,  # callable(t_idx) -> np.ndarray (dx, dy, dz) in world space
    loop_mode: int = 0,
) -> dict:
    """
    Reconstructs exact DEF-* local rotations & DEF-hips position_3d for all keyframes
    using global rest-pose delta projection:
        G_tgt(b, t) = delta_world(b, t) * G_tgt_rest(b)
        L_tgt(b, t) = G_tgt(parent(b), t)^-1 * G_tgt(b, t)
    """
    n_keys = len(times)
    rot_tracks: Dict[str, List[np.ndarray]] = {bn: [] for bn in TARGET_BONES_ORDERED}
    hips_positions: List[np.ndarray] = []

    for ti in range(n_keys):
        deltas: Dict[str, np.ndarray] = delta_world_fn(ti)
        tgt_grot: Dict[str, np.ndarray] = {}
        # Root bone stays at base rest orientation
        tgt_grot["root"] = base.grot[base.root_idx]

        for bn in TARGET_BONES_ORDERED:
            bi = base.name_to_idx[bn]
            pi = base.parent[bi]
            p_name = base.nodes[pi]["name"]
            p_grot = tgt_grot.get(p_name, base.grot[pi])
            dq = deltas.get(bn, np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64))
            g_des = qnorm(qmul(dq, base.grot[bi]))
            tgt_grot[bn] = g_des
            l_des = qnorm(qmul(qinv(p_grot), g_des))
            # Enforce shortest-path hemisphere continuity along each rotation track
            if rot_tracks[bn]:
                if float(np.dot(rot_tracks[bn][-1], l_des)) < 0.0:
                    l_des = -l_des
            else:
                # Align initial keyframe sign close to base rest local rot for cleanest Godot slerp
                if float(np.dot(base.local_rot[bi], l_des)) < 0.0:
                    l_des = -l_des
            rot_tracks[bn].append(l_des)

        w_off = hips_world_offset_fn(ti)
        # Convert clamped world offset into root-local space
        local_off = qrot(base.root_rest_grot_inv, w_off)
        hips_positions.append(base.hips_rest_pos_in_root + local_off)

    return {
        "length": float(times[-1]),
        "loop_mode": loop_mode,
        "times": times,
        "hips_positions": hips_positions,
        "rot_tracks": rot_tracks,
    }


def clip_to_tres_subresource(sub_id: str, clip: dict) -> str:
    times: np.ndarray = clip["times"]
    dur = max(0.05, float(clip["length"]))
    loop_mode = int(clip["loop_mode"])
    hips_pos: List[np.ndarray] = clip["hips_positions"]
    rot_tracks: Dict[str, List[np.ndarray]] = clip["rot_tracks"]

    lines = [
        f'[sub_resource type="Animation" id="{sub_id}"]',
        f"length = {dur:.4f}",
    ]
    if loop_mode != 0:
        lines.append(f"loop_mode = {loop_mode}")

    tr_idx = 0

    # Track 0: static root position (matches base_fighter.glb / combat_ual2.glb convention)
    lines.append(f'tracks/{tr_idx}/type = "position_3d"')
    lines.append(f"tracks/{tr_idx}/imported = false")
    lines.append(f"tracks/{tr_idx}/enabled = true")
    lines.append(f'tracks/{tr_idx}/path = NodePath("{TRACK_PREFIX}root")')
    lines.append(f"tracks/{tr_idx}/interp = 1")
    lines.append(f"tracks/{tr_idx}/loop_wrap = true")
    lines.append(f"tracks/{tr_idx}/keys = PackedFloat32Array(0, 1, 0, 0, 0)")
    tr_idx += 1

    # Track 1: DEF-hips position_3d (prune if constant)
    p0 = hips_pos[0]
    p_max_dev = max(float(np.linalg.norm(p - p0)) for p in hips_pos)
    p_vals: List[str] = []
    if p_max_dev < 0.0015 and len(times) > 2:
        for idx in (0, len(times) - 1):
            p = hips_pos[idx]
            p_vals.append(f"{times[idx]:.3f}, 1, {p[0]:.4f}, {p[1]:.4f}, {p[2]:.4f}")
    else:
        for t, p in zip(times, hips_pos):
            p_vals.append(f"{t:.3f}, 1, {p[0]:.4f}, {p[1]:.4f}, {p[2]:.4f}")

    lines.append(f'tracks/{tr_idx}/type = "position_3d"')
    lines.append(f"tracks/{tr_idx}/imported = false")
    lines.append(f"tracks/{tr_idx}/enabled = true")
    lines.append(f'tracks/{tr_idx}/path = NodePath("{TRACK_PREFIX}DEF-hips")')
    lines.append(f"tracks/{tr_idx}/interp = 1")
    lines.append(f"tracks/{tr_idx}/loop_wrap = true")
    lines.append(f"tracks/{tr_idx}/keys = PackedFloat32Array({', '.join(p_vals)})")
    tr_idx += 1

    # Rotation tracks for all mapped DEF-* bones
    for bn in TARGET_BONES_ORDERED:
        quats = rot_tracks[bn]
        q0 = quats[0]
        q_max_dev = max(quat_angle_diff(q, q0) for q in quats)
        q_vals: List[str] = []
        if q_max_dev < 0.002 and len(times) > 2:
            for idx in (0, len(times) - 1):
                q = quats[idx]
                q_vals.append(f"{times[idx]:.3f}, 1, {q[0]:.4f}, {q[1]:.4f}, {q[2]:.4f}, {q[3]:.4f}")
        else:
            for t, q in zip(times, quats):
                q_vals.append(f"{t:.3f}, 1, {q[0]:.4f}, {q[1]:.4f}, {q[2]:.4f}, {q[3]:.4f}")

        lines.append(f'tracks/{tr_idx}/type = "rotation_3d"')
        lines.append(f"tracks/{tr_idx}/imported = false")
        lines.append(f"tracks/{tr_idx}/enabled = true")
        lines.append(f'tracks/{tr_idx}/path = NodePath("{TRACK_PREFIX}{bn}")')
        lines.append(f"tracks/{tr_idx}/interp = 1")
        lines.append(f"tracks/{tr_idx}/loop_wrap = true")
        lines.append(f"tracks/{tr_idx}/keys = PackedFloat32Array({', '.join(q_vals)})")
        tr_idx += 1

    return "\n".join(lines)


def write_animation_library_tres(out_path: Path, clips: Dict[str, dict]) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sub_blocks: List[str] = []
    data_entries: List[str] = []
    for idx, (cname, clip) in enumerate(sorted(clips.items())):
        sub_id = f"Anim_{idx:03d}_{cname}"
        sub_blocks.append(clip_to_tres_subresource(sub_id, clip))
        data_entries.append(f'&"{cname}": SubResource("{sub_id}")')

    content = (
        '[gd_resource type="AnimationLibrary" format=3]\n\n'
        + "\n\n".join(sub_blocks)
        + "\n\n[resource]\n_data = {\n"
        + ",\n".join(data_entries)
        + "\n}\n"
    )
    out_path.write_text(content, encoding="utf-8")


# ---------------------------------------------------------------------------
# Source A: KayKit Character Animations (CC0-1.0)
# ---------------------------------------------------------------------------
def ensure_kaykit_downloads() -> None:
    KAYKIT_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    for fn in KAYKIT_FILES:
        dst = KAYKIT_CACHE_DIR / fn
        if not dst.exists() or dst.stat().st_size < 1024:
            url = KAYKIT_BASE_URL + fn
            print(f"[KayKit] Downloading {url} -> {dst}")
            urllib.request.urlretrieve(url, dst)


def sample_channel_vec3(ts: np.ndarray, vals: np.ndarray, t: float) -> np.ndarray:
    if len(ts) == 1 or t <= ts[0]:
        return vals[0].copy()
    if t >= ts[-1]:
        return vals[-1].copy()
    hi = int(np.searchsorted(ts, t, side="right"))
    lo = max(0, hi - 1)
    dt = ts[hi] - ts[lo]
    alpha = (t - ts[lo]) / dt if dt > 1e-8 else 0.0
    return (1.0 - alpha) * vals[lo] + alpha * vals[hi]


def sample_channel_quat(ts: np.ndarray, vals: np.ndarray, t: float) -> np.ndarray:
    if len(ts) == 1 or t <= ts[0]:
        return qnorm(vals[0])
    if t >= ts[-1]:
        return qnorm(vals[-1])
    hi = int(np.searchsorted(ts, t, side="right"))
    lo = max(0, hi - 1)
    dt = ts[hi] - ts[lo]
    alpha = (t - ts[lo]) / dt if dt > 1e-8 else 0.0
    return qslerp(vals[lo], vals[hi], alpha)


def eval_kaykit_pose(
    nodes: List[dict],
    chan_map: Dict[Tuple[int, str], Tuple[np.ndarray, np.ndarray]],
    t: float,
) -> Tuple[List[np.ndarray], List[np.ndarray]]:
    lt = [np.array(n.get("translation", [0.0, 0.0, 0.0]), dtype=np.float64) for n in nodes]
    lr = [qnorm(np.array(n.get("rotation", [0.0, 0.0, 0.0, 1.0]), dtype=np.float64)) for n in nodes]
    for (ni, path), (ts, vals) in chan_map.items():
        if path == "translation":
            lt[ni] = sample_channel_vec3(ts, vals, t)
        elif path == "rotation":
            lr[ni] = sample_channel_quat(ts, vals, t)
    gp, gr, _ = compute_node_globals(nodes, lt, lr)
    return gp, gr


def extract_kaykit_clips(base: BaseRigInfo) -> Dict[str, dict]:
    ensure_kaykit_downloads()
    clips: Dict[str, dict] = {}

    for fn in KAYKIT_FILES:
        j, b = read_glb(KAYKIT_CACHE_DIR / fn)
        nodes = j["nodes"]
        nm = {n.get("name", f"n_{i}"): i for i, n in enumerate(nodes)}

        # Find T-Pose animation in this GLB to establish exact global rest orientations
        tpose_anim = next((a for a in j["animations"] if a["name"].split("|")[-1] == "T-Pose"), None)
        if tpose_anim is not None:
            tpose_chans = {}
            for ch in tpose_anim["channels"]:
                samp = tpose_anim["samplers"][ch["sampler"]]
                ts = read_accessor(j, b, samp["input"]).flatten()
                vals = read_accessor(j, b, samp["output"])
                tpose_chans[(ch["target"]["node"], ch["target"]["path"])] = (ts, vals)
            gp_rest, gr_rest = eval_kaykit_pose(nodes, tpose_chans, 0.0)
        else:
            gp_rest, gr_rest, _ = compute_node_globals(nodes)

        kk_hips_idx = nm["hips"]
        kk_rest_hips_pos = gp_rest[kk_hips_idx].copy()
        kk_foot_y = float(min(gp_rest[nm["foot.l"]][1], gp_rest[nm["foot.r"]][1]))
        kk_leg_h = max(0.2, float(kk_rest_hips_pos[1]) - kk_foot_y)
        height_scale = base.leg_height / kk_leg_h

        for a in j["animations"]:
            clip_name = a["name"].split("|")[-1]
            if clip_name == "T-Pose":
                continue

            chan_map: Dict[Tuple[int, str], Tuple[np.ndarray, np.ndarray]] = {}
            max_dur = 0.0
            for ch in a["channels"]:
                p = ch["target"]["path"]
                if p not in ("translation", "rotation"):
                    continue
                samp = a["samplers"][ch["sampler"]]
                ts = read_accessor(j, b, samp["input"]).flatten()
                vals = read_accessor(j, b, samp["output"])
                if len(ts) > 0:
                    max_dur = max(max_dur, float(ts[-1]))
                chan_map[(ch["target"]["node"], p)] = (ts, vals)

            max_dur = max(0.08, max_dur)
            n_samples = max(2, int(round(max_dur * SAMPLE_FPS)) + 1)
            times = np.linspace(0.0, max_dur, n_samples)

            frame_deltas: List[Dict[str, np.ndarray]] = []
            frame_hip_offs: List[np.ndarray] = []

            for t in times:
                gp, gr = eval_kaykit_pose(nodes, chan_map, float(t))

                def gdelta(kname: str) -> np.ndarray:
                    ki = nm[kname]
                    return qnorm(qmul(gr[ki], qinv(gr_rest[ki])))

                d_hips = gdelta("hips")
                d_spine = gdelta("spine")
                d_chest = gdelta("chest")
                d_head = gdelta("head")
                d_ua_l = gdelta("upperarm.l")
                d_ua_r = gdelta("upperarm.r")

                deltas = {
                    "DEF-hips": d_hips,
                    "DEF-spine.001": qslerp(d_hips, d_spine, 0.45),
                    "DEF-spine.002": d_spine,
                    "DEF-spine.003": d_chest,
                    "DEF-neck": qslerp(d_chest, d_head, 0.40),
                    "DEF-head": d_head,
                    "DEF-shoulder.L": qslerp(d_chest, d_ua_l, 0.16),
                    "DEF-upper_arm.L": d_ua_l,
                    "DEF-forearm.L": gdelta("lowerarm.l"),
                    "DEF-hand.L": gdelta("hand.l"),
                    "DEF-shoulder.R": qslerp(d_chest, d_ua_r, 0.16),
                    "DEF-upper_arm.R": d_ua_r,
                    "DEF-forearm.R": gdelta("lowerarm.r"),
                    "DEF-hand.R": gdelta("hand.r"),
                    "DEF-thigh.L": gdelta("upperleg.l"),
                    "DEF-shin.L": gdelta("lowerleg.l"),
                    "DEF-foot.L": gdelta("foot.l"),
                    "DEF-toe.L": gdelta("toes.l"),
                    "DEF-thigh.R": gdelta("upperleg.r"),
                    "DEF-shin.R": gdelta("lowerleg.r"),
                    "DEF-foot.R": gdelta("foot.r"),
                    "DEF-toe.R": gdelta("toes.r"),
                }
                frame_deltas.append(deltas)

                # In-place clamp: dampen & clamp horizontal motion, preserve safe vertical offset
                raw_off = (gp[kk_hips_idx] - kk_rest_hips_pos) * height_scale
                dx = max(-0.12, min(0.12, float(raw_off[0]) * 0.18))
                dz = max(-0.12, min(0.12, float(raw_off[2]) * 0.18))
                dy = max(-0.35, min(0.65, float(raw_off[1])))
                frame_hip_offs.append(np.array([dx, dy, dz], dtype=np.float64))

            loop_mode = 1 if clip_name in KAYKIT_LOOP_CLIPS else 0
            clips[clip_name] = build_retargeted_clip(
                base,
                times,
                lambda ti, fd=frame_deltas: fd[ti],
                lambda ti, ho=frame_hip_offs: ho[ti],
                loop_mode=loop_mode,
            )

    return clips


# ---------------------------------------------------------------------------
# Source B: CMU Motion Capture BVH (Commercial-OK)
# ---------------------------------------------------------------------------
def ensure_cmu_downloads() -> None:
    CMU_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    for subj, fn, _cname, _mode, _win, _ym in CMU_CURATED_CLIPS:
        dst = CMU_CACHE_DIR / fn
        if not dst.exists() or dst.stat().st_size < 1024:
            url = f"{CMU_BASE_URL}{subj}/{fn}"
            print(f"[CMU] Downloading {url} -> {dst}")
            urllib.request.urlretrieve(url, dst)


def parse_bvh(path: Path) -> Tuple[List[dict], float, np.ndarray]:
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    joints: List[dict] = []
    stack: List[int] = []
    cur = -1
    i = 0
    in_end = False
    ftime = 1.0 / 120.0
    data = np.zeros((0, 0), dtype=np.float64)

    while i < len(lines):
        tok = lines[i].strip().split()
        if not tok:
            i += 1
            continue
        if tok[0] in ("ROOT", "JOINT"):
            joints.append(
                {
                    "name": tok[1],
                    "parent": stack[-1] if stack else -1,
                    "offset": (0.0, 0.0, 0.0),
                    "channels": [],
                    "ch_start": 0,
                }
            )
            cur = len(joints) - 1
            in_end = False
        elif tok[0] == "End":
            in_end = True
        elif tok[0] == "{":
            stack.append(-1 if in_end else cur)
        elif tok[0] == "}":
            stack.pop()
            in_end = False
        elif tok[0] == "OFFSET" and not in_end and cur >= 0:
            joints[cur]["offset"] = (float(tok[1]), float(tok[2]), float(tok[3]))
        elif tok[0] == "CHANNELS" and not in_end and cur >= 0:
            joints[cur]["channels"] = tok[2 : 2 + int(tok[1])]
        elif tok[0] == "MOTION":
            i += 2
            ftime = float(lines[i].split(":")[1].strip())
            i += 1
            data = np.loadtxt(lines[i:], dtype=np.float64)
            break
        i += 1

    off = 0
    for j in joints:
        j["ch_start"] = off
        off += len(j["channels"])
    return joints, ftime, data


def bvh_euler_to_quat(angles_deg: List[float], order: List[str]) -> np.ndarray:
    q = np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
    for a, ch in zip(angles_deg, order):
        r = math.radians(a) * 0.5
        s, c = math.sin(r), math.cos(r)
        ax = ch[0]
        if ax == "X":
            qa = np.array([s, 0.0, 0.0, c], dtype=np.float64)
        elif ax == "Y":
            qa = np.array([0.0, s, 0.0, c], dtype=np.float64)
        else:
            qa = np.array([0.0, 0.0, s, c], dtype=np.float64)
        q = qmul(q, qa)
    return qnorm(q)


def bvh_fk(joints: List[dict], row: np.ndarray) -> Tuple[List[np.ndarray], List[np.ndarray]]:
    gp: List[np.ndarray] = []
    gr: List[np.ndarray] = []
    for j in joints:
        s = j["ch_start"]
        pos = np.array(j["offset"], dtype=np.float64)
        rcs: List[str] = []
        rvs: List[float] = []
        for k, ch in enumerate(j["channels"]):
            v = float(row[s + k])
            if ch == "Xposition":
                pos[0] += v
            elif ch == "Yposition":
                pos[1] += v
            elif ch == "Zposition":
                pos[2] += v
            else:
                rcs.append(ch)
                rvs.append(v)
        lq = bvh_euler_to_quat(rvs, rcs) if rcs else np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
        pr = j["parent"]
        if pr < 0:
            gp.append(pos)
            gr.append(lq)
        else:
            gp.append(gp[pr] + qrot(gr[pr], pos))
            gr.append(qnorm(qmul(gr[pr], lq)))
    return gp, gr


def detect_cmu_highlight_window(
    joints: List[dict],
    nm: Dict[str, int],
    ft: float,
    data: np.ndarray,
    leg_h: float,
    foot_y0: float,
    mode: str,
    win_sec: float,
) -> Tuple[int, int, int]:
    """Finds (start_frame, peak_frame, end_frame) in 1..N-1 for peak combat energy."""
    step = max(1, int(round((1.0 / 15.0) / ft)))
    idxs = list(range(1, len(data), step))
    if len(idxs) < 4:
        return 1, max(1, len(data) // 2), len(data) - 1

    hi_idx = nm["Hips"]
    lh_idx = nm["LeftHand"]
    rh_idx = nm["RightHand"]
    lf_idx = nm["LeftFoot"]
    rf_idx = nm["RightFoot"]

    pts = []
    for fi in idxs:
        gp, _ = bvh_fk(joints, data[fi])
        hp = gp[hi_idx]
        lh = gp[lh_idx] - hp
        rh = gp[rh_idx] - hp
        lf = gp[lf_idx] - hp
        rf = gp[rf_idx] - hp
        lf_y = gp[lf_idx][1] - foot_y0
        rf_y = gp[rf_idx][1] - foot_y0
        pts.append([lf_y, rf_y, lh[0], lh[1], lh[2], rh[0], rh[1], rh[2], lf[0], lf[1], lf[2], rf[0], rf[1], rf[2]])

    arr = np.array(pts, dtype=np.float64)
    dt = step * ft
    v_lh = np.linalg.norm(np.diff(arr[:, 2:5], axis=0, prepend=arr[:1, 2:5]), axis=1) / (dt * leg_h)
    v_rh = np.linalg.norm(np.diff(arr[:, 5:8], axis=0, prepend=arr[:1, 5:8]), axis=1) / (dt * leg_h)
    v_lf = np.linalg.norm(np.diff(arr[:, 8:11], axis=0, prepend=arr[:1, 8:11]), axis=1) / (dt * leg_h)
    v_rf = np.linalg.norm(np.diff(arr[:, 11:14], axis=0, prepend=arr[:1, 11:14]), axis=1) / (dt * leg_h)
    foot_lift = np.maximum(arr[:, 0], arr[:, 1]) / leg_h

    if mode == "kick":
        score = 8.0 * np.maximum(0.0, foot_lift - 0.18) + 1.5 * (v_lf + v_rf) + 0.3 * (v_lh + v_rh)
    elif mode == "acro":
        score = 4.0 * np.maximum(0.0, foot_lift - 0.15) + v_lh + v_rh + v_lf + v_rf
    else:
        # Smooth velocity over ~0.25s so sharp combo bursts win over isolated single-frame jitter
        hand_spd = v_lh + v_rh + 0.4 * (v_lf + v_rf)
        k_w = max(3, int(round(0.25 / dt)))
        kernel = np.ones(k_w, dtype=np.float64) / float(k_w)
        score = np.convolve(hand_spd, kernel, mode="same")

    pk_grid_i = int(np.argmax(score))
    pk_f = idxs[pk_grid_i]
    pre_frames = int(round(win_sec * 0.42 / ft))
    total_frames = int(round(win_sec / ft))
    sf = max(1, pk_f - pre_frames)
    ef = min(len(data) - 1, sf + total_frames)
    if ef - sf < int(0.6 * total_frames):
        sf = max(1, ef - total_frames)
    return sf, pk_f, ef


def extract_cmu_clips(base: BaseRigInfo) -> Dict[str, dict]:
    ensure_cmu_downloads()
    clips: Dict[str, dict] = {}

    for _subj, fn, clip_name, mode, win_sec, yaw_mode in CMU_CURATED_CLIPS:
        joints, ft, data = parse_bvh(CMU_CACHE_DIR / fn)
        nm = {j["name"]: i for i, j in enumerate(joints)}

        # Frame 0 in 2010 CMU BVH release is the explicit MotionBuilder-compatible T-Pose
        gp_rest, gr_rest = bvh_fk(joints, data[0])
        hip_idx = nm["Hips"]
        cmu_rest_hip_y = float(gp_rest[hip_idx][1])
        cmu_foot_y0 = float(min(gp_rest[nm["LeftFoot"]][1], gp_rest[nm["RightFoot"]][1]))
        cmu_leg_h = max(1.0, cmu_rest_hip_y - cmu_foot_y0)
        height_scale = base.leg_height / cmu_leg_h

        sf, pk_f, ef = detect_cmu_highlight_window(joints, nm, ft, data, cmu_leg_h, cmu_foot_y0, mode, win_sec)

        # Compute horizontal yaw alignment so the attack/kick aims cleanly along +Z
        gp_st, gr_st = bvh_fk(joints, data[sf])
        gp_pk, gr_pk = bvh_fk(joints, data[pk_f])

        spine_j = nm.get("Spine1", nm.get("Spine", hip_idx))
        if yaw_mode == "kick_dir":
            lf_d = gp_pk[nm["LeftFoot"]] - gp_pk[hip_idx]
            rf_d = gp_pk[nm["RightFoot"]] - gp_pk[hip_idx]
            k_vec = lf_d if lf_d[1] > rf_d[1] else rf_d
            yaw_src = math.atan2(float(k_vec[0]), float(k_vec[2]))
        elif yaw_mode == "torso_start":
            fwd = qrot(gr_st[spine_j], np.array([0.0, 0.0, 1.0]))
            yaw_src = math.atan2(float(fwd[0]), float(fwd[2]))
        else:
            # Average torso forward during [sf .. pk_f]
            fwd_sum = np.zeros(3, dtype=np.float64)
            step_y = max(1, (pk_f - sf) // 6)
            for fi in range(sf, pk_f + 1, step_y):
                _, gr_tmp = bvh_fk(joints, data[fi])
                fwd_sum += qrot(gr_tmp[spine_j], np.array([0.0, 0.0, 1.0]))
            yaw_src = math.atan2(float(fwd_sum[0]), float(fwd_sum[2]))

        q_yaw_align = q_from_axis_y(-yaw_src)

        # Resample [sf .. ef] uniformly at SAMPLE_FPS (24 fps)
        dur = max(0.20, (ef - sf) * ft)
        n_samples = max(2, int(round(dur * SAMPLE_FPS)) + 1)
        times = np.linspace(0.0, dur, n_samples)

        hip_start_pos = gp_st[hip_idx].copy()
        frame_deltas: List[Dict[str, np.ndarray]] = []
        frame_hip_offs: List[np.ndarray] = []

        for t in times:
            f_float = sf + t / ft
            f0 = min(ef, max(sf, int(math.floor(f_float))))
            f1 = min(ef, f0 + 1)
            alpha = f_float - f0
            gp0, gr0 = bvh_fk(joints, data[f0])
            if f1 == f0 or alpha < 1e-6:
                gp, gr = gp0, gr0
            else:
                gp1, gr1 = bvh_fk(joints, data[f1])
                gp = [(1.0 - alpha) * a + alpha * b_ for a, b_ in zip(gp0, gp1)]
                gr = [qslerp(a, b_, alpha) for a, b_ in zip(gr0, gr1)]

            def cdelta(bname: str, fallback: Optional[str] = None) -> np.ndarray:
                ji = nm.get(bname, nm.get(fallback, -1) if fallback else -1)
                if ji < 0:
                    return np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
                # Rotate animated pose by world-space yaw alignment first, then take delta from T-Pose rest
                g_aligned = qnorm(qmul(q_yaw_align, gr[ji]))
                return qnorm(qmul(g_aligned, qinv(gr_rest[ji])))

            d_hips = cdelta("Hips")
            d_lb = cdelta("LowerBack", "Spine")
            d_sp = cdelta("Spine")
            d_sp1 = cdelta("Spine1", "Spine")
            d_neck = cdelta("Neck1", "Neck")
            d_head = cdelta("Head")
            d_ua_l = cdelta("LeftArm")
            d_ua_r = cdelta("RightArm")

            deltas = {
                "DEF-hips": d_hips,
                "DEF-spine.001": qslerp(d_hips, d_lb, 0.55),
                "DEF-spine.002": d_sp,
                "DEF-spine.003": d_sp1,
                "DEF-neck": d_neck,
                "DEF-head": d_head,
                "DEF-shoulder.L": qslerp(d_sp1, d_ua_l, 0.16),
                "DEF-upper_arm.L": d_ua_l,
                "DEF-forearm.L": cdelta("LeftForeArm"),
                "DEF-hand.L": cdelta("LeftHand"),
                "DEF-shoulder.R": qslerp(d_sp1, d_ua_r, 0.16),
                "DEF-upper_arm.R": d_ua_r,
                "DEF-forearm.R": cdelta("RightForeArm"),
                "DEF-hand.R": cdelta("RightHand"),
                "DEF-thigh.L": cdelta("LeftUpLeg"),
                "DEF-shin.L": cdelta("LeftLeg"),
                "DEF-foot.L": cdelta("LeftFoot"),
                "DEF-toe.L": cdelta("LeftToeBase", "LeftFoot"),
                "DEF-thigh.R": cdelta("RightUpLeg"),
                "DEF-shin.R": cdelta("RightLeg"),
                "DEF-foot.R": cdelta("RightFoot"),
                "DEF-toe.R": cdelta("RightToeBase", "RightFoot"),
            }
            frame_deltas.append(deltas)

            # Root-aligned hip offset relative to standing height, in-place horizontal clamp
            raw_xz = qrot(q_yaw_align, gp[hip_idx] - hip_start_pos) * height_scale
            raw_y = (float(gp[hip_idx][1]) - cmu_rest_hip_y) * height_scale
            dx = max(-0.12, min(0.12, float(raw_xz[0]) * 0.22))
            dz = max(-0.12, min(0.12, float(raw_xz[2]) * 0.22))
            dy = max(-0.35, min(0.65, raw_y))
            frame_hip_offs.append(np.array([dx, dy, dz], dtype=np.float64))

        clips[clip_name] = build_retargeted_clip(
            base,
            times,
            lambda ti, fd=frame_deltas: fd[ti],
            lambda ti, ho=frame_hip_offs: ho[ti],
            loop_mode=0,
        )

    return clips


def main() -> int:
    if not BASE_GLB_PATH.exists():
        print(f"ERROR: Missing base skeleton GLB at {BASE_GLB_PATH}", file=sys.stderr)
        return 1

    base = BaseRigInfo(BASE_GLB_PATH)
    print(
        f"[BaseRig] DEF-hips rest_pos={np.round(base.hips_rest_pos_in_root, 4)} "
        f"leg_h={base.leg_height:.4f}m"
    )

    print("[Step 1/2] Retargeting KayKit Character Animations (CC0-1.0)...")
    kk_clips = extract_kaykit_clips(base)
    write_animation_library_tres(KAYKIT_OUT_PATH, kk_clips)
    kk_kb = KAYKIT_OUT_PATH.stat().st_size / 1024.0
    print(f"  -> Wrote {len(kk_clips)} clips to {KAYKIT_OUT_PATH} ({kk_kb:.1f} KB)")

    print("[Step 2/2] Retargeting CMU Martial/Combat BVH Mocap (Commercial-OK)...")
    cmu_clips = extract_cmu_clips(base)
    write_animation_library_tres(CMU_OUT_PATH, cmu_clips)
    cmu_kb = CMU_OUT_PATH.stat().st_size / 1024.0
    print(f"  -> Wrote {len(cmu_clips)} clips to {CMU_OUT_PATH} ({cmu_kb:.1f} KB)")

    print(f"[DONE] Total retargeted clips: {len(kk_clips) + len(cmu_clips)} (KK={len(kk_clips)}, CMU={len(cmu_clips)})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
