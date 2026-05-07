#!/usr/bin/env bash
# Mac / Linux run script.
set -euo pipefail
cd "$(dirname "$0")"

echo
echo "============================================================="
echo " YouTube Transcript Converter -- Server"
echo "============================================================="
echo

if [[ ! -x ".venv/bin/python" ]]; then
    echo "ERROR: .venv not found. Run ./setup.sh first." >&2
    exit 1
fi

PORT="${1:-8000}"

# shellcheck disable=SC1091
source .venv/bin/activate

echo "Starting server at http://127.0.0.1:${PORT}"
echo "Press Ctrl+C to stop."
echo

python -m uvicorn app:app --host 127.0.0.1 --port "${PORT}"
