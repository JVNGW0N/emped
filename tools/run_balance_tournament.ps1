param(
  [string]$GodotPath = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
  [string]$ProjectPath = "C:\dev\emped",
  [int]$Shards = 12,
  [int]$Rounds = 1,
  [double]$MaxSec = 35.0,
  [int]$Seed = 20261202,
  [string]$Stage = "SKY_ARENA",
  [string]$Roster = "all",
  [string]$Tag = "latest",
  [string]$OutDir = ""
)

# EMPED Wave 13 — Parallel Multi-Core AI-vs-AI Round-Robin Balance Tournament Runner
# Runs 19x18 = 342 mirrored 1v1 matches (x Rounds) across parallel Godot headless shards.

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

if (-not (Test-Path $GodotPath)) {
  $found = Get-Command "Godot_v4.7.2-stable_win64_console.exe" -ErrorAction SilentlyContinue
  if ($found) {
    $GodotPath = $found.Source
  } else {
    $cand = Get-ChildItem -Path "$env:LOCALAPPDATA\Programs" -Filter "*Godot*console*.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cand) { $GodotPath = $cand.FullName }
  }
}

if (-not (Test-Path $GodotPath)) {
  Write-Error "Godot console binary not found: $GodotPath"
  exit 1
}

if ($OutDir -eq "") {
  $OutDir = Join-Path $env:TEMP ("emped_w13_bal\" + $Tag)
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
Get-ChildItem -Path $OutDir -Filter "shard_*.json" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue

$swTotal = [System.Diagnostics.Stopwatch]::StartNew()
$nChars = if ($Roster -eq "elite6") { 6 } else { 19 }
Write-Host ("=== EMPED BALANCE TOURNAMENT [{0}] | Roster={1} | Shards={2} | Rounds={3} ({4} matches) | Stage={5} | MaxSec={6} ===" -f $Tag, $Roster, $Shards, $Rounds, ($nChars * ($nChars - 1) * $Rounds), $Stage, $MaxSec)

$jobs = @()
for ($s = 0; $s -lt $Shards; $s++) {
  $shardJson = Join-Path $OutDir ("shard_{0}.json" -f $s)
  $job = Start-Job -ScriptBlock {
    param($g, $p, $sIdx, $sTotal, $outJson, $sd, $mSec, $rnd, $stg, $rost)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $out = & $g --headless --fixed-fps 60 --rendering-method gl_compatibility --path $p -s "res://tools/run_balance_arena_sim.gd" -- ("--shard=" + $sIdx) ("--shards=" + $sTotal) ("--out=" + $outJson) ("--seed=" + $sd) ("--max-sec=" + $mSec) ("--rounds=" + $rnd) ("--stage=" + $stg) ("--roster=" + $rost) 2>&1
    $code = $LASTEXITCODE
    $sw.Stop()
    [PSCustomObject]@{
      Shard = $sIdx
      Exit  = $code
      Sec   = [math]::Round($sw.Elapsed.TotalSeconds, 2)
      Out   = ($out -join "`n")
    }
  } -ArgumentList $GodotPath, $ProjectPath, $s, $Shards, $shardJson, $Seed, $MaxSec, $Rounds, $Stage, $Roster
  $jobs += $job
}

Wait-Job -Job $jobs | Out-Null

$failedShards = 0
foreach ($j in $jobs) {
  $res = Receive-Job $j
  Remove-Job $j -Force
  if (-not $res -or $res.Exit -ne 0) {
    $failedShards++
    Write-Host ("[FAIL] Shard {0} EXIT={1}" -f $res.Shard, $res.Exit)
    Write-Host $res.Out
  } else {
    $tail = ($res.Out -split "`n" | Where-Object { $_ -match "SHARD" } | Select-Object -Last 1)
    Write-Host ("[{0}s] {1}" -f $res.Sec, $tail)
  }
}

$swTotal.Stop()
if ($failedShards -gt 0) {
  Write-Error ("Tournament failed with {0} failed shard(s)." -f $failedShards)
  exit 1
}

$aggScript = @'
import json
import math
import os
import sys
from collections import defaultdict

out_dir = sys.argv[1]
tag = sys.argv[2]
elapsed_s = float(sys.argv[3])

shard_files = sorted(
    [os.path.join(out_dir, fn) for fn in os.listdir(out_dir) if fn.startswith("shard_") and fn.endswith(".json")],
    key=lambda p: int(os.path.basename(p).replace("shard_", "").replace(".json", ""))
)

records = []
roster = {}
for sf in shard_files:
    with open(sf, "r", encoding="utf-8") as f:
        data = json.load(f)
    if data.get("roster"):
        for r in data["roster"]:
            roster[int(r["id"])] = r
    records.extend(data.get("records", []))

if not records:
    print("ERROR: No match records found!", file=sys.stderr)
    sys.exit(1)

char_stats = {}
for cid, rinfo in sorted(roster.items()):
    char_stats[cid] = {
        "id": cid,
        "short": rinfo["short"],
        "name": rinfo["name"],
        "universe": rinfo["universe"],
        "archetype": rinfo["archetype"],
        "role_badge": rinfo["role_badge"],
        "max_hp": rinfo["max_hp"],
        "stats": rinfo.get("stats", {}),
        "games": 0,
        "score": 0.0,
        "wins": 0,
        "losses": 0,
        "draws": 0,
        "left_games": 0,
        "left_score": 0.0,
        "right_games": 0,
        "right_score": 0.0,
        "dmg_dealt_sum": 0.0,
        "dmg_taken_sum": 0.0,
        "dur_sum": 0.0,
        "awk_count": 0,
        "basics_sum": 0,
        "specials_sum": 0,
        "mp_spent_sum": 0.0,
        "mp_gained_sum": 0.0,
        "ko_wins": 0,
        "ring_wins": 0,
        "to_wins": 0,
        "ko_losses": 0,
        "ring_losses": 0,
        "to_losses": 0,
    }

matrix = defaultdict(lambda: defaultdict(lambda: {"games": 0, "score": 0.0}))
outcomes = defaultdict(int)
total_dur = 0.0
left_total_score = 0.0
right_total_score = 0.0

for rec in records:
    lid = int(rec["left_id"])
    rid = int(rec["right_id"])
    ls = float(rec["left_score"])
    rs = float(rec["right_score"])
    dur = float(rec["duration_sec"])
    outc = str(rec["outcome"])
    outcomes[outc] += 1
    total_dur += dur
    left_total_score += ls
    right_total_score += rs

    matrix[lid][rid]["games"] += 1
    matrix[lid][rid]["score"] += ls
    matrix[rid][lid]["games"] += 1
    matrix[rid][lid]["score"] += rs

    for side, cid, opp_id, sc, opp_sc in [
        ("left", lid, rid, ls, rs),
        ("right", rid, lid, rs, ls),
    ]:
        st = char_stats[cid]
        opp_side = "right" if side == "left" else "left"
        st["games"] += 1
        st["score"] += sc
        if sc > 0.75:
            st["wins"] += 1
            if outc == "KO":
                st["ko_wins"] += 1
            elif outc == "RING_OUT":
                st["ring_wins"] += 1
            elif outc == "TIMEOUT":
                st["to_wins"] += 1
        elif sc < 0.25:
            st["losses"] += 1
            if outc == "KO":
                st["ko_losses"] += 1
            elif outc == "RING_OUT":
                st["ring_losses"] += 1
            elif outc == "TIMEOUT":
                st["to_losses"] += 1
        else:
            st["draws"] += 1

        if side == "left":
            st["left_games"] += 1
            st["left_score"] += sc
        else:
            st["right_games"] += 1
            st["right_score"] += sc

        st["dmg_dealt_sum"] += float(rec[f"{side}_dmg_dealt"])
        st["dmg_taken_sum"] += float(rec[f"{opp_side}_dmg_dealt"])
        st["dur_sum"] += dur
        st["awk_count"] += 1 if rec.get(f"{side}_awk") else 0
        st["basics_sum"] += int(rec.get(f"{side}_basics", 0))
        st["specials_sum"] += int(rec.get(f"{side}_specials", 0))
        st["mp_spent_sum"] += float(rec.get(f"{side}_mp_spent", 0.0))
        st["mp_gained_sum"] += float(rec.get(f"{side}_mp_gained", 0.0))

rows = []
for cid, st in char_stats.items():
    g = max(1, st["games"])
    wr = (st["score"] / g) * 100.0
    rows.append({
        "id": cid,
        "short": st["short"],
        "name": st["name"],
        "universe": st["universe"],
        "archetype": st["archetype"],
        "role_badge": st["role_badge"],
        "max_hp": st["max_hp"],
        "stats": st["stats"],
        "games": st["games"],
        "wins": st["wins"],
        "losses": st["losses"],
        "draws": st["draws"],
        "score": round(st["score"], 2),
        "winrate": round(wr, 2),
        "left_wr": round((st["left_score"] / max(1, st["left_games"])) * 100.0, 2),
        "right_wr": round((st["right_score"] / max(1, st["right_games"])) * 100.0, 2),
        "avg_dmg_dealt": round(st["dmg_dealt_sum"] / g, 1),
        "avg_dmg_taken": round(st["dmg_taken_sum"] / g, 1),
        "avg_dur": round(st["dur_sum"] / g, 2),
        "awk_rate": round((st["awk_count"] / g) * 100.0, 1),
        "avg_basics": round(st["basics_sum"] / g, 1),
        "avg_specials": round(st["specials_sum"] / g, 2),
        "avg_mp_spent": round(st["mp_spent_sum"] / g, 1),
        "avg_mp_gained": round(st["mp_gained_sum"] / g, 1),
        "ko_wins": st["ko_wins"],
        "ring_wins": st["ring_wins"],
        "to_wins": st["to_wins"],
        "ko_losses": st["ko_losses"],
        "ring_losses": st["ring_losses"],
        "to_losses": st["to_losses"],
    })

rows.sort(key=lambda r: (-r["winrate"], -r["avg_dmg_dealt"], r["id"]))
winrates = [r["winrate"] for r in rows]
mean_wr = sum(winrates) / len(winrates)
std_wr = math.sqrt(sum((w - mean_wr) ** 2 for w in winrates) / len(winrates))
min_wr = min(winrates)
max_wr = max(winrates)
in_45_55 = sum(1 for w in winrates if 45.0 <= w <= 55.0)
in_42_58 = sum(1 for w in winrates if 42.0 <= w <= 58.0)

arch_summary = {}
for arch in ["close", "mid", "ranged"]:
    sub = [r for r in rows if r["archetype"] == arch]
    arch_summary[arch] = {
        "count": len(sub),
        "avg_winrate": round(sum(r["winrate"] for r in sub) / max(1, len(sub)), 2),
        "min_winrate": min((r["winrate"] for r in sub), default=0.0),
        "max_winrate": max((r["winrate"] for r in sub), default=0.0),
    }

ip_summary = {}
for univ in ["원피스", "나루토", "롤(LoL)", "오리지널"]:
    sub = [r for r in rows if r["universe"] == univ]
    if sub:
        ip_summary[univ] = {
            "count": len(sub),
            "avg_winrate": round(sum(r["winrate"] for r in sub) / len(sub), 2),
            "min_winrate": min(r["winrate"] for r in sub),
            "max_winrate": max(r["winrate"] for r in sub),
        }

matchup_matrix = {}
for r in rows:
    cid = r["id"]
    matchup_matrix[str(cid)] = {}
    for c2 in rows:
        oid = c2["id"]
        if cid == oid:
            matchup_matrix[str(cid)][str(oid)] = None
        else:
            m = matrix[cid][oid]
            matchup_matrix[str(cid)][str(oid)] = round((m["score"] / max(1, m["games"])) * 100.0, 1)

summary = {
    "tag": tag,
    "total_matches": len(records),
    "wall_elapsed_sec": round(elapsed_s, 2),
    "avg_match_duration_sec": round(total_dur / len(records), 2),
    "left_side_winrate": round((left_total_score / len(records)) * 100.0, 2),
    "right_side_winrate": round((right_total_score / len(records)) * 100.0, 2),
    "outcomes": dict(outcomes),
    "metrics": {
        "mean_winrate": round(mean_wr, 2),
        "stdev_winrate": round(std_wr, 2),
        "min_winrate": round(min_wr, 2),
        "max_winrate": round(max_wr, 2),
        "spread_pp": round(max_wr - min_wr, 2),
        "in_45_55": in_45_55,
        "in_42_58": in_42_58,
    },
    "archetype_summary": arch_summary,
    "ip_summary": ip_summary,
    "leaderboard": rows,
    "matchup_matrix": matchup_matrix,
}

sum_json_path = os.path.join(out_dir, "summary.json")
with open(sum_json_path, "w", encoding="utf-8") as f:
    json.dump(summary, f, ensure_ascii=False, indent=2)

lines = []
lines.append(f"# EMPED AI-vs-AI Balance Tournament Summary ({tag})")
lines.append(f"- Matches: {len(records)} | Wall Time: {elapsed_s:.2f}s | Avg Match Duration: {summary['avg_match_duration_sec']:.2f}s")
lines.append(f"- Side Balance: Left {summary['left_side_winrate']:.2f}% vs Right {summary['right_side_winrate']:.2f}%")
lines.append(f"- Outcomes: {dict(outcomes)}")
lines.append(f"- Winrate Spread: Min **{min_wr:.2f}%** ~ Max **{max_wr:.2f}%** (Spread {max_wr - min_wr:.2f}%p) | StdDev: **{std_wr:.2f}%**")
lines.append(f"- Target Bands: 45%~55% = **{in_45_55}/19** | 42%~58% = **{in_42_58}/19**")
lines.append("")
lines.append("## 19-Hero Leaderboard")
lines.append("| Rank | ID | Mercenary | IP | Role | HP | W-L-D | Win% | DmgDealt | DmgTaken | Dur(s) | Awk% | Basic | Spec | MP_In | MP_Out | KO/RO/TO (W) |")
lines.append("| :---: | :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |")
for idx, r in enumerate(rows, 1):
    lines.append(
        f"| {idx} | {r['id']} | {r['short']} | {r['universe']} | {r['role_badge']} | {int(r['max_hp'])} | "
        f"{r['wins']}-{r['losses']}-{r['draws']} | **{r['winrate']:.1f}%** | {r['avg_dmg_dealt']:.1f} | {r['avg_dmg_taken']:.1f} | "
        f"{r['avg_dur']:.1f} | {r['awk_rate']:.0f}% | {r['avg_basics']:.1f} | {r['avg_specials']:.1f} | "
        f"{r['avg_mp_gained']:.1f} | {r['avg_mp_spent']:.1f} | {r['ko_wins']}/{r['ring_wins']}/{r['to_wins']} |"
    )

lines.append("")
lines.append("## Archetype Summary")
for k, v in arch_summary.items():
    lines.append(f"- **{k}** ({v['count']}): Avg **{v['avg_winrate']:.2f}%** (Min {v['min_winrate']:.1f}% ~ Max {v['max_winrate']:.1f}%)")

lines.append("")
lines.append("## IP Summary")
for k, v in ip_summary.items():
    lines.append(f"- **{k}** ({v['count']}): Avg **{v['avg_winrate']:.2f}%** (Min {v['min_winrate']:.1f}% ~ Max {v['max_winrate']:.1f}%)")

sum_md_path = os.path.join(out_dir, "summary.md")
with open(sum_md_path, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")

print("\n".join(lines))
print(f"\n[SAVED] {sum_json_path}")
print(f"[SAVED] {sum_md_path}")
'@

$aggPyPath = Join-Path $OutDir "aggregate.py"
Set-Content -Path $aggPyPath -Value $aggScript -Encoding UTF8
& py $aggPyPath $OutDir $Tag ([string][math]::Round($swTotal.Elapsed.TotalSeconds, 2))
$aggExit = $LASTEXITCODE
if ($aggExit -ne 0) {
  Write-Error "Aggregation failed with exit code $aggExit"
  exit 1
}
exit 0
