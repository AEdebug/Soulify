#!/usr/bin/env bash
# Set up (or update) Soulify on a free PythonAnywhere account.
#
# Run in a PythonAnywhere Bash console:
#   curl -fsSL https://raw.githubusercontent.com/AEdebug/Soulify/main/deploy/pythonanywhere_setup.sh | bash
#
# Safe to re-run: it pulls the latest code, reinstalls requirements and reloads
# the site. Your .env (API key + secret) is only created the first time.
set -euo pipefail

REPO="https://github.com/AEdebug/Soulify.git"
APP_DIR="$HOME/soulify"
PY="python3.11"
WSGI="/var/www/${USER}_pythonanywhere_com_wsgi.py"

if [ ! -f "$WSGI" ]; then
  echo "No web app found yet. In the Web tab click 'Add a new web app' ->"
  echo "'Manual configuration' -> 'Python 3.11', then run this again."
  exit 1
fi

echo "==> Fetching code"
if [ -d "$APP_DIR/.git" ]; then
  git -C "$APP_DIR" pull --ff-only
else
  git clone "$REPO" "$APP_DIR"
fi
cd "$APP_DIR"

echo "==> Installing Python packages (takes a minute or two)"
"$PY" -m pip install --user --quiet -r requirements.txt

if [ ! -f .env ]; then
  echo "==> Creating .env"
  # Read from the terminal even when this script is piped in through curl.
  read -rsp "Paste your Gemini API key (typing is hidden), then press Enter: " KEY < /dev/tty
  echo
  SECRET=$("$PY" -c 'import secrets; print(secrets.token_hex(32))')
  printf 'GEMINI_API_KEY=%s\nFLASK_SECRET_KEY=%s\n' "$KEY" "$SECRET" > .env
  chmod 600 .env
fi

echo "==> Writing WSGI config"
cat > "$WSGI" <<EOF
import sys
path = '$APP_DIR'
if path not in sys.path:
    sys.path.insert(0, path)
from EmpathAI import app as application
EOF

touch "$WSGI"   # reloads the web app
echo
echo "Done! Soulify is live at: https://${USER}.pythonanywhere.com"
