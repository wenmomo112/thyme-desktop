#!/usr/bin/env bash
# bash -n 全量语法检查；安装 shellcheck 后追加静态检查。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec python3 "$SCRIPT_DIR/thyme_quality.py" shell "$@"
