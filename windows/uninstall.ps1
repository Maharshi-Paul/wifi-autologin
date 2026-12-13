<#
Removes everything setup.bat installed. Start it by double-clicking uninstall.bat.
#>
$installDir = Join-Path $env:LOCALAPPDATA "SophosAutoLogin"

$ans = Read-Host "Remove Sophos auto-login, its shortcuts and saved settings? (y/N)"
if ($ans -notmatch '^[yY]') { Write-Host "Cancelled."; exit }

# Stop it
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*autologin.ps1*' -and $_.ProcessId -ne $PID } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

# Shortcuts
$startup = [Environment]::GetFolderPath("Startup")
$desktop = [Environment]::GetFolderPath("Desktop")
Remove-Item (Join-Path $startup "Sophos Auto-Login.lnk") -ErrorAction SilentlyContinue
foreach ($n in "WiFi - Account 1.lnk", "WiFi - Account 2.lnk", "WiFi - Log out.lnk") {
  Remove-Item (Join-Path $desktop $n) -ErrorAction SilentlyContinue
}

# Saved settings (including the saved passwords)
foreach ($n in "SOPHOS_GATEWAY", "SOPHOS_USER1", "SOPHOS_PASS1", "SOPHOS_USER2", "SOPHOS_PASS2") {
  [Environment]::SetEnvironmentVariable($n, $null, "User")
}

# Installed files
Remove-Item $installDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Removed. You will need to log in to the WiFi portal by hand again." -ForegroundColor Green
