<#
Sophos captive-portal auto-login (Windows PowerShell 5.1+)

Usage:
  .\autologin.ps1                      # use account 1
  .\autologin.ps1 -Account 2           # use account 2
  .\autologin.ps1 -Account 2 -Switch   # log out the accounts first, then use account 2

Config comes from environment variables (never hardcode credentials):
  SOPHOS_GATEWAY            e.g. 192.0.2.1:8090
  SOPHOS_USER1, SOPHOS_PASS1
  SOPHOS_USER2, SOPHOS_PASS2   (optional second account)
#>
param(
  [int]$Account = 1,
  [switch]$Switch
)

function Get-Cfg($name) {
  $v = [Environment]::GetEnvironmentVariable($name, "Process")
  if (-not $v) { $v = [Environment]::GetEnvironmentVariable($name, "User") }
  return $v
}

$gateway = Get-Cfg "SOPHOS_GATEWAY"
$user    = Get-Cfg "SOPHOS_USER$Account"
$pass    = Get-Cfg "SOPHOS_PASS$Account"

if (-not $gateway) { Write-Host "SOPHOS_GATEWAY is not set (example: 192.0.2.1:8090)"; exit 1 }
if (-not $user)    { Write-Host "SOPHOS_USER$Account is not set"; exit 1 }
if (-not $pass)    { $pass = Read-Host "Password for $user" }

function Now-Ms { [string][DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }

function Test-Online {
  try {
    $r = Invoke-WebRequest "http://connectivitycheck.gstatic.com/generate_204" -TimeoutSec 5 -UseBasicParsing -MaximumRedirection 0 -ErrorAction Stop
    return ($r.StatusCode -eq 204)
  } catch { return $false }
}

function Do-Logout($u) {
  try {
    $body = @{ mode = "193"; username = $u; a = (Now-Ms); producttype = "0" }
    Invoke-WebRequest "http://$gateway/logout.xml" -Method POST -Body $body -UseBasicParsing -TimeoutSec 10 | Out-Null
  } catch {}
}

function Do-Login {
  $body = @{ mode = "191"; username = $user; password = $pass; a = (Now-Ms); producttype = "0" }
  try {
    $xml = (Invoke-WebRequest "http://$gateway/login.xml" -Method POST -Body $body -UseBasicParsing -TimeoutSec 10).Content
    if ($xml -match "<status><!\[CDATA\[LIVE\]\]>") { Write-Host "  logged in as $user" }
    elseif ($xml -match "<message><!\[CDATA\[(.*?)\]\]>") { Write-Host "  failed: $($Matches[1])" }
  } catch { Write-Host "  login request failed: $($_.Exception.Message)" }
}

if ($Switch) {
  Write-Host "Logging out configured accounts..."
  foreach ($i in 1, 2) {
    $u = Get-Cfg "SOPHOS_USER$i"
    if ($u) { Do-Logout $u }
  }
  Start-Sleep 2
}

Write-Host "Auto-login running as $user. Press Ctrl+C to stop."
while ($true) {
  if (-not (Test-Online)) {
    Write-Host "$(Get-Date -Format 'HH:mm:ss') offline, logging in..."
    Do-Login
  }
  Start-Sleep 20
}
