<#
Helper used by the desktop shortcuts created by setup.bat.
  switch.ps1 -Account 2    # stop auto-login, then restart it with account 2
  switch.ps1 -Off          # stop auto-login and log out
#>
param(
  [int]$Account = 1,
  [switch]$Off
)

function Get-Cfg($name) {
  $v = [Environment]::GetEnvironmentVariable($name, "Process")
  if (-not $v) { $v = [Environment]::GetEnvironmentVariable($name, "User") }
  return $v
}

$dir    = Split-Path -Parent $MyInvocation.MyCommand.Path
$script = Join-Path $dir "autologin.ps1"

# Stop any running auto-login
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*autologin.ps1*' -and $_.ProcessId -ne $PID } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

if ($Off) {
  $gw = Get-Cfg "SOPHOS_GATEWAY"
  foreach ($i in 1, 2) {
    $u = Get-Cfg "SOPHOS_USER$i"
    if ($u -and $gw) {
      try {
        Invoke-WebRequest "http://$gw/logout.xml" -Method POST -UseBasicParsing -TimeoutSec 5 `
          -Body @{ mode = "193"; username = $u; a = [string][DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(); producttype = "0" } | Out-Null
      } catch {}
    }
  }
  exit
}

Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$script`" -Account $Account -Switch"
