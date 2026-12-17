#!/usr/bin/env bash
# 检查设备端脚本和配置是否被 Windows CRLF 污染。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec python3 "$SCRIPT_DIR/thyme_quality.py" eol "$@"
