# Android setup (HTTP Shortcuts)

One-tap login/logout buttons on your home screen, no ads.

1. Install **HTTP Shortcuts** (F-Droid or Play Store).
2. Tap **+** → **Import from cURL**, paste one block below, name it, save.
3. Long-press the shortcut → **Place on home screen**.

Replace the placeholders. Do not share screenshots of these shortcuts.

**Login**
```
curl -X POST "http://YOUR_GATEWAY/login.xml" -d "mode=191" -d "username=YOUR_USER" -d "password=YOUR_PASSWORD" -d "a=1" -d "producttype=0"
```

**Logout**
```
curl -X POST "http://YOUR_GATEWAY/logout.xml" -d "mode=193" -d "username=YOUR_USER" -d "a=1" -d "producttype=0"
```

For a second account, duplicate both shortcuts and change the username/password.

## Tips
- Turn off **Switch to mobile data automatically** (Adaptive WiFi) in your WiFi settings, otherwise the request may go over mobile data and never reach the portal.
- A success response contains `LIVE` / "You are signed in".
- If logging in fails with a login-limit message, log out your other device first.
