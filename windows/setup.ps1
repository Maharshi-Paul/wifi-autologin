<#
Guided setup for Sophos auto-login on Windows. Start it by double-clicking setup.bat.
It saves your settings, installs the script, starts it at every Windows login,
and puts shortcuts on your Desktop. Run it again any time to change your details.
#>

$ErrorActionPreference = "Stop"
$installDir = Join-Path $env:LOCALAPPDATA "SophosAutoLogin"
$psExe      = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"

function Save-Var($name, $value) {
  [Environment]::SetEnvironmentVariable($name, $value, "User")
  [Environment]::SetEnvironmentVariable($name, $value, "Process")
}

function Read-Secret($prompt) {
  $s = Read-Host $prompt -AsSecureString
  $p = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
  try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($p) }
  finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($p) }
}

function New-Shortcut($path, $arguments) {
  $ws = New-Object -ComObject WScript.Shell
  $sc = $ws.CreateShortcut($path)
  $sc.TargetPath       = $psExe
  $sc.Arguments        = $arguments
  $sc.WorkingDirectory = $installDir
  $sc.WindowStyle      = 7
  $sc.Save()
}

Clear-Host
Write-Host "=== Sophos WiFi Auto-Login Setup ===" -ForegroundColor Cyan
Write-Host ""

# --- 1. Portal address -------------------------------------------------------
Write-Host "Step 1: Portal address"
Write-Host "  Connect to your WiFi so the login page opens, then copy the address from the"
Write-Host "  browser bar (it looks like http://172.16.68.6:8090/httpclient.html)."
$raw = (Read-Host "  Paste it here").Trim()
if (-not $raw) { Write-Host "No address entered. Stopping."; exit 1 }
if ($raw -notmatch '^https?://') { $raw = "http://$raw" }
try { $gateway = ([uri]$raw).Authority } catch { Write-Host "That doesn't look like an address. Stopping."; exit 1 }
if (-not $gateway) { Write-Host "That doesn't look like an address. Stopping."; exit 1 }
Write-Host "  Using: $gateway" -ForegroundColor Green
Write-Host ""

# --- 2. Accounts -------------------------------------------------------------
Write-Host "Step 2: Your login"
$user1 = (Read-Host "  ID / username").Trim()
$pass1 = Read-Secret "  Password (typing is hidden)"
if (-not $user1 -or -not $pass1) { Write-Host "ID and password are required. Stopping."; exit 1 }

$user2 = ""; $pass2 = ""
$more = Read-Host "  Do you have a second account you want to switch to sometimes? (y/N)"
if ($more -match '^[yY]') {
  $user2 = (Read-Host "  Second ID / username").Trim()
  $pass2 = Read-Secret "  Second password (typing is hidden)"
}
Write-Host ""

# --- 3. Save settings ---------------------------------------------------------
Write-Host "Step 3: Saving settings..."
Save-Var "SOPHOS_GATEWAY" $gateway
Save-Var "SOPHOS_USER1" $user1
Save-Var "SOPHOS_PASS1" $pass1
if ($user2 -and $pass2) {
  Save-Var "SOPHOS_USER2" $user2
  Save-Var "SOPHOS_PASS2" $pass2
} else {
  Save-Var "SOPHOS_USER2" $null
  Save-Var "SOPHOS_PASS2" $null
}
$hasSecond = [bool]($user2 -and $pass2)

# --- 4. Install files ---------------------------------------------------------
Write-Host "Step 4: Installing..."
if (-not (Test-Path "$PSScriptRoot\autologin.ps1")) { Write-Host "autologin.ps1 not found next to setup.ps1. Stopping."; exit 1 }

# stop an older running copy before replacing its files
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*autologin.ps1*' -and $_.ProcessId -ne $PID } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

New-Item -ItemType Directory -Path $installDir -Force | Out-Null
Copy-Item "$PSScriptRoot\autologin.ps1" $installDir -Force
Copy-Item "$PSScriptRoot\switch.ps1"    $installDir -Force
Get-ChildItem $installDir -Filter *.ps1 | Unblock-File

# --- 5. Start at Windows login + Desktop shortcuts ----------------------------
$startup = [Environment]::GetFolderPath("Startup")
$desktop = [Environment]::GetFolderPath("Desktop")

New-Shortcut (Join-Path $startup "Sophos Auto-Login.lnk") `
  "-WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File `"$installDir\autologin.ps1`" -Account 1"

New-Shortcut (Join-Path $desktop "WiFi - Account 1.lnk") `
  "-WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File `"$installDir\switch.ps1`" -Account 1"
if ($hasSecond) {
  New-Shortcut (Join-Path $desktop "WiFi - Account 2.lnk") `
    "-WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File `"$installDir\switch.ps1`" -Account 2"
}
New-Shortcut (Join-Path $desktop "WiFi - Log out.lnk") `
  "-WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File `"$installDir\switch.ps1`" -Off"

# --- 6. Start now --------------------------------------------------------------
Write-Host "Step 5: Starting auto-login..."
Start-Process $psExe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$installDir\autologin.ps1`" -Account 1"

$online = $false
for ($i = 0; $i -lt 6 -and -not $online; $i++) {
  Start-Sleep 3
  try {
    $r = Invoke-WebRequest "http://connectivitycheck.gstatic.com/generate_204" -TimeoutSec 4 -UseBasicParsing -MaximumRedirection 0 -ErrorAction Stop
    $online = ($r.StatusCode -eq 204)
  } catch { $online = $false }
}

Write-Host ""
if ($online) {
  Write-Host "Done. You're online and auto-login is running." -ForegroundColor Green
} else {
  Write-Host "Setup finished, but the internet check didn't pass yet." -ForegroundColor Yellow
  Write-Host "Check that you're connected to the college WiFi and that the ID, password"
  Write-Host "and address are right. You can run setup.bat again to fix them."
}
Write-Host ""
Write-Host "What happens now:"
Write-Host " - It starts by itself every time you sign in to Windows (account 1)."
Write-Host " - Desktop shortcuts: 'WiFi - Account 1'" -NoNewline
if ($hasSecond) { Write-Host ", 'WiFi - Account 2'" -NoNewline }
Write-Host " and 'WiFi - Log out'."
Write-Host " - To remove everything, run uninstall.bat."
