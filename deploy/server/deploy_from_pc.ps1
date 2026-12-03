param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("oracle", "lightsail")]
  [string]$Provider,

  [Parameter(Mandatory = $true)]
  [string]$ServerIp,

  [Parameter(Mandatory = $true)]
  [string]$SshKeyPath,

  [string]$SshUser = "ubuntu"
)

# EMPED One-Click Remote Provisioner (Windows PowerShell)
# Uploads relay_server/server.mjs + provider installer to /tmp and runs it remotely.
# IMPORTANT: Keep SSH keys outside the Git repo (e.g. $HOME\.ssh\emped_relay_key).

$ErrorActionPreference = "Stop"

if (-not (Test-Path $SshKeyPath)) {
  throw "SSH key file not found: $SshKeyPath"
}

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$relayFile = Join-Path $repoRoot "relay_server\server.mjs"
$installScript = if ($Provider -eq "oracle") {
  Join-Path $PSScriptRoot "install_oracle_osaka.sh"
} else {
  Join-Path $PSScriptRoot "install_aws_lightsail_seoul.sh"
}

$remoteScriptName = Split-Path -Leaf $installScript
$sshOpts = @("-i", $SshKeyPath, "-o", "StrictHostKeyChecking=accept-new")

Write-Host "[1/3] Uploading relay_server/server.mjs and $remoteScriptName to ${SshUser}@${ServerIp}..."
& scp @sshOpts $relayFile "${SshUser}@${ServerIp}:/tmp/server.mjs"
if ($LASTEXITCODE -ne 0) { throw "scp server.mjs failed ($LASTEXITCODE)" }

& scp @sshOpts $installScript "${SshUser}@${ServerIp}:/tmp/${remoteScriptName}"
if ($LASTEXITCODE -ne 0) { throw "scp $remoteScriptName failed ($LASTEXITCODE)" }

Write-Host "[2/3] Running remote one-click installer..."
& ssh @sshOpts "${SshUser}@${ServerIp}" "sed -i 's/\r$//' /tmp/${remoteScriptName} && sudo PUBLIC_IP=${ServerIp} bash /tmp/${remoteScriptName}"
if ($LASTEXITCODE -ne 0) { throw "Remote installer failed ($LASTEXITCODE)" }

$dashIp = $ServerIp.Replace(".", "-")
$domain = "${dashIp}.sslip.io"
Write-Host "[3/3] Verifying external HTTPS /health endpoint: https://${domain}/health ..."
Start-Sleep -Seconds 3
$health = Invoke-RestMethod -Uri "https://${domain}/health" -TimeoutSec 15
Write-Host ("Health OK: " + ($health | ConvertTo-Json -Compress))
Write-Host ""
Write-Host "=== NEXT STEP ==="
Write-Host "Set PUBLIC_RELAY_URL in scripts/net_manager.gd to: wss://${domain}"
