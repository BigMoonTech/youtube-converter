#!/usr/bin/env bash
# Mac / Linux setup script -- creates .venv and installs deps.
set -euo pipefail
cd "$(dirname "$0")"

echo
echo "============================================================="
echo " YouTube Transcript Converter -- Setup"
echo "============================================================="
echo

if ! command -v python3 >/dev/null 2>&1; then
    echo "ERROR: python3 not found on PATH." >&2
    exit 1
fi

if [[ -x ".venv/bin/python" ]]; then
    echo "Found existing .venv -- reusing it."
else
    if [[ -d ".venv" ]]; then
        echo "Removing stale .venv..."
        rm -rf .venv
    fi
    echo "Creating .venv..."
    python3 -m venv .venv
fi

# shellcheck disable=SC1091
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt

echo
echo "============================================================="
echo " Setup complete. Run './run.sh' to start the server."
echo "============================================================="
