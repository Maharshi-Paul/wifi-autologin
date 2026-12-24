# sophos-autologin

![sophos-autologin: you sleep, it logs in](assets/Midnight_Auto_Login_Machine.png)

Stop retyping your college WiFi login. This keeps you signed in to a **Sophos captive portal** (the "You are signed in as ..." page) by sending the same login request your browser sends, and re-sending it whenever you get logged out.

Works on Windows (PowerShell), Linux/macOS/WSL (bash) and Android (one-tap shortcuts).

> Built and tested on one campus portal (a Sophos/Cyberoam-style `login.xml` endpoint on port 8090). Your portal may differ slightly, see \\\[If it doesn't work](#if-it-doesnt-work).

## How it works

1. Every 20 seconds it requests `connectivitycheck.gstatic.com/generate\\\_204`.
2. A `204` reply means you're online, so it does nothing.
3. Anything else means the portal is intercepting traffic, so it POSTs your credentials to `http://<gateway>/login.xml`.
4. The portal replies `LIVE` and you're back online.

It only logs in with **your own** credentials, exactly like the browser does. It doesn't bypass the portal.

## Find your gateway

Disconnect and reconnect to the WiFi so the login page opens. The address bar will look like `http://192.0.2.1:8090/...`. The `host:port` part is your gateway.

## Windows (easy install, no commands)

1. Download this repo as a ZIP (green **Code** button, then **Download ZIP**) and extract it.
2. Open the `windows` folder and double-click **`setup.bat`**.
3. Answer the questions: paste the portal address from your browser bar, then enter your ID and password (typing is hidden). You can add a second account if you have one.

That's it. It saves your settings, starts auto-login immediately, starts it again every time you sign in to Windows, and puts Desktop shortcuts for **WiFi - Account 1**, **WiFi - Account 2** (if you added one) and **WiFi - Log out**.

To change your details, run `setup.bat` again. To remove everything, double-click **`uninstall.bat`**.

Notes: Windows may show a "Windows protected your PC" notice for `.bat` files downloaded from the internet. Choose **More info, Run anyway**, and read the scripts first if you want to check them. Your password is saved as a user environment variable (plain text in your Windows profile), so use this on your own computer only.

## Windows (manual setup)

```powershell
# one time: save config as user environment variables, then open a NEW PowerShell window
setx SOPHOS\\\_GATEWAY "192.0.2.1:8090"
setx SOPHOS\\\_USER1 "your\\\_id"
setx SOPHOS\\\_PASS1 "your\\\_password"
# optional second account
setx SOPHOS\\\_USER2 "other\\\_id"
setx SOPHOS\\\_PASS2 "other\\\_password"

# run
powershell -ExecutionPolicy Bypass -File windows\\\\autologin.ps1
powershell -ExecutionPolicy Bypass -File windows\\\\autologin.ps1 -Account 2 -Switch
```

`setx` stores values in plain text in your user profile. Fine on your own laptop, not on a shared one. If you don't set a password, the script asks for it when it starts.

**Short commands:** paste `windows/profile-shortcuts.ps1` into your PowerShell profile (`notepad $PROFILE`) to get `wifi1`, `wifi2` and `wifioff`, which run hidden in the background.

**Start at login:**

```powershell
schtasks /create /tn "SophosAutoLogin" /tr "powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File `"C:\\\\path\\\\to\\\\windows\\\\autologin.ps1`" -Account 1" /sc onlogon /f
```

## Linux / macOS / WSL / Termux

```bash
export SOPHOS\\\_GATEWAY="192.0.2.1:8090"
export SOPHOS\\\_USER1="your\\\_id"
export SOPHOS\\\_PASS1="your\\\_password"
./linux/autologin.sh          # account 1
./linux/autologin.sh 2 --switch
```

## Android

See [android/README.md](android/README.md). It uses HTTP Shortcuts for one-tap login and logout buttons.

## If it doesn't work

1. Open the portal page, press F12, go to **Network**, tick **Preserve log**, and log in once.
2. Find the login request, right-click it and **Copy as cURL**.
3. Compare its URL and form fields with `login.xml` and `mode=191` used here, then adjust the script.

## Security notes

* The portal uses plain **http**, so your password is sent unencrypted on the local network. This is true for the normal browser login too. Don't reuse that password anywhere else.
* Never commit credentials. The scripts read them from environment variables, and `.gitignore` blocks common secret files.
* Check your institution's network policy before automating logins.

## License

MIT

