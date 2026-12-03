param(
  [string]$GodotPath = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
  [string]$ProjectPath = "C:\dev\emped",
  [int]$MaxParallel = 14,
  [switch]$Loop
)

# EMPED AX ROI #1 — Parallel 18-Suite Headless QA Runner (strict suite count, SCRIPT ERROR gate, PID-isolated!)
# Never globally kill unrelated running Godot sessions; only kill processes spawned by this runner.

$parallelSuites = @(
  "tests/verify_awakening_skills.gd",
  "tests/verify_combat.gd",
  "tests/verify_3body_real_input_qa.gd",
  "tests/verify_signature_combo_trials.gd",
  "tests/verify_key_mash_stability.gd",
  "tests/verify_wave10_combat_depth.gd",
  "tests/verify_balance_metrics.gd",
  "tests/verify_projectiles.gd",
  "tests/verify_custom_lab.gd",
  "tests/verify_tutorial_and_ux.gd",
  "tests/verify_motion_library.gd",
  "tests/test_ui_layout.gd",
  "tests/verify_rig_and_basics.gd",
  "tests/compile_shaders.gd",
  "tests/verify_pve.gd",
  "tests/verify_progression.gd"
)

if ($Loop) {
  $parallelSuites = @($parallelSuites | Where-Object { $_ -ne "tests/verify_awakening_skills.gd" })
}

$totalSw = [System.Diagnostics.Stopwatch]::StartNew()
$jobs = @()
$results = @()

# Launch parallel worker jobs throttled to MaxParallel (longest suites first for optimal makespan!)
$queue = [System.Collections.Queue]::new()
foreach ($s in $parallelSuites) { $queue.Enqueue($s) }

$running = @()
while ($queue.Count -gt 0 -or $running.Count -gt 0) {
  while ($queue.Count -gt 0 -and $running.Count -lt $MaxParallel) {
    $suite = $queue.Dequeue()
    $job = Start-Job -ScriptBlock {
      param($g, $p, $s)
      $sw = [System.Diagnostics.Stopwatch]::StartNew()
      $out = & $g --headless --rendering-method gl_compatibility --path $p -s $s 2>&1
      $code = $LASTEXITCODE
      $hasScriptErr = (($out | Out-String) -match "SCRIPT ERROR:|Parse Error:")
      if ($hasScriptErr -and $code -eq 0) { $code = 2 }
      $sw.Stop()
      [PSCustomObject]@{
        Suite = $s
        Exit  = $code
        Sec   = [int]$sw.Elapsed.TotalSeconds
        Tail  = (($out | Select-Object -Last 3) -join " | ")
        FailLog = if ($code -ne 0) { ($out | Select-Object -Last 35) -join "`n" } else { "" }
      }
    } -ArgumentList $GodotPath, $ProjectPath, $suite
    $running += $job
  }
  $done = $running | Where-Object { $_.State -ne "Running" }
  if ($done) {
    foreach ($d in $done) {
      $res = Receive-Job $d
      Remove-Job $d -Force
      if ($res) {
        $results += $res
        Write-Host ("[{0}s] EXIT={1} {2} :: {3}" -f $res.Sec, $res.Exit, $res.Suite, $res.Tail)
        if ($res.Exit -ne 0) {
          Write-Output ("=== FAIL OUTPUT: " + $res.Suite + " ===")
          Write-Output $res.FailLog
        }
      }
    }
    $running = @($running | Where-Object { $done -notcontains $_ })
  } else {
    Start-Sleep -Milliseconds 300
  }
}

# Run verify_performance.gd SOLO (clean CPU timing without parallel contention!)
$swPerf = [System.Diagnostics.Stopwatch]::StartNew()
$perfOut = & $GodotPath --headless --rendering-method gl_compatibility --path $ProjectPath -s "tests/verify_performance.gd" 2>&1
$perfCode = $LASTEXITCODE
$swPerf.Stop()
$perfTail = ($perfOut | Select-Object -Last 3) -join " | "
Write-Host ("[{0}s] EXIT={1} tests/verify_performance.gd (solo) :: {2}" -f [int]$swPerf.Elapsed.TotalSeconds, $perfCode, $perfTail)
$results += [PSCustomObject]@{ Suite = "tests/verify_performance.gd"; Exit = $perfCode; Sec = [int]$swPerf.Elapsed.TotalSeconds; Tail = $perfTail; FailLog = "" }
if ($perfCode -ne 0) { Write-Output "=== FAIL OUTPUT: verify_performance ==="; $perfOut | Select-Object -Last 30 }

# Run verify_multiplayer.gd SOLO with isolated relay server
$env:PORT = "18765"; $env:EMPED_TEST_PORT = "18765"
$srv = Start-Process -FilePath "node" -ArgumentList "relay_server/server.mjs" -WorkingDirectory $ProjectPath -PassThru -WindowStyle Hidden
Start-Sleep -Milliseconds 1500
$swMp = [System.Diagnostics.Stopwatch]::StartNew()
$mpOut = & $GodotPath --headless --rendering-method gl_compatibility --path $ProjectPath -s "tests/verify_multiplayer.gd" 2>&1
$mpCode = $LASTEXITCODE
$swMp.Stop()
Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
$mpTail = ($mpOut | Select-Object -Last 3) -join " | "
Write-Host ("[{0}s] EXIT={1} tests/verify_multiplayer.gd (solo) :: {2}" -f [int]$swMp.Elapsed.TotalSeconds, $mpCode, $mpTail)
$results += [PSCustomObject]@{ Suite = "tests/verify_multiplayer.gd"; Exit = $mpCode; Sec = [int]$swMp.Elapsed.TotalSeconds; Tail = $mpTail; FailLog = "" }
if ($mpCode -ne 0) { Write-Output "=== FAIL OUTPUT: verify_multiplayer ==="; $mpOut | Select-Object -Last 30 }

$totalSw.Stop()
$expectedCount = $parallelSuites.Count + 2
$failed = ($results | Where-Object { $_.Exit -ne 0 }).Count
$missing = [Math]::Max(0, $expectedCount - $results.Count)
$modeTag = if ($Loop) { " (LOOP MODE: awakening excluded)" } else { "" }
Write-Output ("=== PARALLEL QA SUMMARY ({0}/{1} SUITES) in {2}s | FAILED={3} MISSING={4}{5} ===" -f $results.Count, $expectedCount, [int]$totalSw.Elapsed.TotalSeconds, $failed, $missing, $modeTag)
$results | Select-Object Suite, Exit, Sec, Tail | Format-Table -AutoSize -Wrap
if ($failed -gt 0 -or $missing -gt 0) { exit 1 } else { exit 0 }
