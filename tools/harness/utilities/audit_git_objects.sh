#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd -P)"
command -v python3 >/dev/null 2>&1 || { echo "ERROR: required tool missing: python3" >&2; exit 2; }
exec python3 "$SCRIPT_DIR/audit_git_objects.py" "$@"
