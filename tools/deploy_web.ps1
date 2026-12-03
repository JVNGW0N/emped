param(
  [string]$Message = "Deploy EMPED WebGL2 + Studio",
  [int]$MediaDays = 7,
  [switch]$AllowHold,
  [string]$GodotPath = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
  [string]$ProjectPath = "C:\dev\emped",
  [string]$VideosRoot = "C:\dev\emped_videos\deliveries"
)

$ErrorActionPreference = "Stop"

# 0. Auditor / Delivery status gate: refuse unapproved hold deploys unless -AllowHold is explicitly passed
$deliveriesPath = Join-Path $ProjectPath "site\data\deliveries.json"
if (Test-Path $deliveriesPath) {
  $delivJson = Get-Content -Path $deliveriesPath -Raw -Encoding UTF8 | ConvertFrom-Json
  if ($delivJson.deliveries -and $delivJson.deliveries.Count -gt 0) {
    $latest = $delivJson.deliveries | Sort-Object -Property id -Descending | Select-Object -First 1
    if ($latest.status -ne "pass" -and -not $AllowHold) {
      Write-Error ("DEPLOY_BLOCKED: latest delivery '{0}' has status='{1}' (auditor='{2}'). Pass -AllowHold only for intentional hold deliveries." -f $latest.id, $latest.status, $latest.auditor)
      exit 1
    }
    Write-Host ("DEPLOY_GATE_OK id={0} status={1} allow_hold={2}" -f $latest.id, $latest.status, $AllowHold.IsPresent)
  }
}

if (-not (Test-Path $GodotPath)) {
  Write-Error "Godot console executable not found: $GodotPath"
  exit 1
}

$buildWeb = Join-Path $ProjectPath "build\web"
if (Test-Path $buildWeb) { Remove-Item -Recurse -Force $buildWeb }
New-Item -ItemType Directory -Force -Path $buildWeb | Out-Null

# 1. Export WebGL2 build
& $GodotPath --headless --path $ProjectPath --export-release "Web" "build/web/index.html"
$exp = $LASTEXITCODE
Write-Host "EXPORT_EXIT=$exp"
if ($exp -ne 0) { exit $exp }

New-Item -ItemType File -Force -Path (Join-Path $buildWeb ".nojekyll") | Out-Null

# 2. Copy site/ into build/web/studio/ (excluding .gdignore)
$studioDst = Join-Path $buildWeb "studio"
New-Item -ItemType Directory -Force -Path $studioDst | Out-Null
Get-ChildItem -Path (Join-Path $ProjectPath "site") -Force | Where-Object { $_.Name -ne ".gdignore" } | ForEach-Object {
  Copy-Item -Path $_.FullName -Destination $studioDst -Recurse -Force
}

# 3. Inject delivery report media from out-of-repo C:\dev\emped_videos\deliveries\<id>\media (recent $MediaDays days only)
$cutoff = (Get-Date).Date.AddDays(-$MediaDays)
$injectedCount = 0
if (Test-Path $VideosRoot) {
  Get-ChildItem -Path $VideosRoot -Directory | ForEach-Object {
    $idName = $_.Name
    if ($idName -match '^(\d{4}-\d{2}-\d{2})') {
      $dParsed = [datetime]::ParseExact($matches[1], 'yyyy-MM-dd', $null)
      if ($dParsed -ge $cutoff) {
        $srcMedia = Join-Path $_.FullName "media"
        $dstReport = Join-Path $studioDst ("reports\" + $idName)
        if ((Test-Path $srcMedia) -and (Test-Path $dstReport)) {
          $dstMedia = Join-Path $dstReport "media"
          New-Item -ItemType Directory -Force -Path $dstMedia | Out-Null
          Get-ChildItem -Path $srcMedia -File | ForEach-Object {
            if ($_.Extension -eq ".mp4" -and $_.Length -gt 3145728) {
              Write-Error ("Media size > 3MB limit: {0} ({1} bytes)" -f $_.FullName, $_.Length)
              exit 1
            }
            Copy-Item -Path $_.FullName -Destination $dstMedia -Force
            $injectedCount += 1
          }
          Write-Host "INJECTED_MEDIA id=$idName files=$injectedCount"
        }
      }
    }
  }
}

# 4. Stage clean temporary git directory and force-push all 3 live URLs
$ts = Get-Date -Format "yyyyMMdd_HHmmss"
$tmp = Join-Path $env:TEMP ("emped_deploy_" + $ts)
if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
Copy-Item -Path (Join-Path $buildWeb "*") -Destination $tmp -Recurse -Force
Copy-Item -Path (Join-Path $buildWeb ".nojekyll") -Destination $tmp -Force

Push-Location $tmp
git init -b main | Out-Null
git config user.name "EMPED Studio Bot"
git config user.email "emped-team@users.noreply.github.com"
git add -A
git commit -m $Message | Out-Null
$sha = (git rev-parse --short HEAD)

git -c http.version=HTTP/1.1 -c http.postBuffer=524288000 push -4 --force "https://github.com/emped-team/emped.git" "main:gh-pages"
$e1 = $LASTEXITCODE
git -c http.version=HTTP/1.1 -c http.postBuffer=524288000 push -4 --force "https://github.com/ljh-9809/emped-play.git" "main:main"
$e2 = $LASTEXITCODE
git -c http.version=HTTP/1.1 -c http.postBuffer=524288000 push -4 --force "https://github.com/JVNGW0N/emped.git" "main:gh-pages"
$e3 = $LASTEXITCODE
Pop-Location

Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
Write-Host "DEPLOY_SHA=$sha DEPLOY_EXITS=$e1,$e2,$e3 MEDIA_FILES=$injectedCount"
if ($e1 -ne 0 -or $e2 -ne 0 -or $e3 -ne 0) { exit 1 }
exit 0
