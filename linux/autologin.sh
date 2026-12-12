#!/bin/bash
# Sophos captive-portal auto-login (Linux / macOS / WSL / Termux)
#
# Usage:
#   ./autologin.sh              # account 1
#   ./autologin.sh 2            # account 2
#   ./autologin.sh 2 --switch   # log out configured accounts first
#
# Config (environment variables, never hardcode credentials):
#   SOPHOS_GATEWAY   e.g. 192.0.2.1:8090
#   SOPHOS_USER1 / SOPHOS_PASS1, SOPHOS_USER2 / SOPHOS_PASS2

ACCOUNT="${1:-1}"
SWITCH="$2"

GATEWAY="${SOPHOS_GATEWAY:?Set SOPHOS_GATEWAY, e.g. 192.0.2.1:8090}"
uvar="SOPHOS_USER$ACCOUNT"
pvar="SOPHOS_PASS$ACCOUNT"
USER_NAME="${!uvar:?Set $uvar}"
PASS="${!pvar:?Set $pvar}"

now_ms() { echo "$(date +%s)000"; }

logout() {
  curl -s "http://$GATEWAY/logout.xml" \
    --data-urlencode "mode=193" \
    --data-urlencode "username=$1" \
    --data-urlencode "a=$(now_ms)" \
    --data-urlencode "producttype=0" > /dev/null
}

login() {
  curl -s "http://$GATEWAY/login.xml" \
    --data-urlencode "mode=191" \
    --data-urlencode "username=$USER_NAME" \
    --data-urlencode "password=$PASS" \
    --data-urlencode "a=$(now_ms)" \
    --data-urlencode "producttype=0" | grep -io "LIVE\|invalid\|exceeded"
}

if [ "$SWITCH" = "--switch" ]; then
  echo "Logging out configured accounts..."
  for i in 1 2; do
    v="SOPHOS_USER$i"
    [ -n "${!v}" ] && logout "${!v}"
  done
  sleep 2
fi

echo "Auto-login running as $USER_NAME. Ctrl+C to stop."
while true; do
  code=$(curl -s --max-time 5 -o /dev/null -w "%{http_code}" http://connectivitycheck.gstatic.com/generate_204)
  if [ "$code" != "204" ]; then
    echo "$(date +%T) offline, logging in..."
    login
  fi
  sleep 20
done
