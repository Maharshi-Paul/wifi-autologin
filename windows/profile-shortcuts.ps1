# Optional: paste into your PowerShell profile (run `notepad $PROFILE`)
# Gives you three short commands: wifi1, wifi2, wifioff
# Edit $SophosScript to point at where you saved autologin.ps1

$SophosScript = "$HOME\sophos-autologin\windows\autologin.ps1"

function Stop-AutoLogin {
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -like '*autologin.ps1*' -and $_.ProcessId -ne $PID } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
}

function wifi1 {
  Stop-AutoLogin
  Start-Process powershell -WindowStyle Hidden -ArgumentList "-ExecutionPolicy Bypass -File `"$SophosScript`" -Account 1 -Switch"
  "Account 1 login started"
}

function wifi2 {
  Stop-AutoLogin
  Start-Process powershell -WindowStyle Hidden -ArgumentList "-ExecutionPolicy Bypass -File `"$SophosScript`" -Account 2 -Switch"
  "Account 2 login started"
}

function wifioff {
  Stop-AutoLogin
  $gw = [Environment]::GetEnvironmentVariable("SOPHOS_GATEWAY", "User")
  foreach ($i in 1, 2) {
    $u = [Environment]::GetEnvironmentVariable("SOPHOS_USER$i", "User")
    if ($u) {
      try {
        Invoke-WebRequest "http://$gw/logout.xml" -Method POST -UseBasicParsing -TimeoutSec 5 `
          -Body @{ mode = "193"; username = $u; a = [string][DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(); producttype = "0" } | Out-Null
      } catch {}
    }
  }
  "Logged out"
}
