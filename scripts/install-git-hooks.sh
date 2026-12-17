#!/usr/bin/env bash
# 将仓库自带 hooks 安装到当前 clone。
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
chmod +x "$REPO_ROOT/scripts/githooks/pre-commit"
git -C "$REPO_ROOT" config core.hooksPath scripts/githooks

echo "已设置 core.hooksPath=scripts/githooks"
echo "如需临时跳过（不推荐）：git commit --no-verify"
