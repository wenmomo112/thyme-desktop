# 质量检查与 Git Hooks

## 背景

设备端脚本曾因 Windows 检出/传输带入 CRLF，导致 `#!/bin/sh\r`、函数解析或开机守护流程异常。仅依赖人工注意编辑器行尾容易复发，因此仓库增加两层自动检查：

1. **LF 检查**：shell、Python、systemd、udev、网络配置、`.desktop`、设备树等运行时文本文件不得包含 CR。
2. **Shell 检查**：所有 shell 脚本至少通过 `bash -n`；安装 ShellCheck 后按 `error` 级别阻断。

## 本地使用

```bash
# 检查全部 git 跟踪文件
scripts/ci/check-line-endings.sh --all
scripts/ci/check-shell.sh --all

# 只检查暂存区（pre-commit 使用）
scripts/ci/check-line-endings.sh --staged
scripts/ci/check-shell.sh --staged

# 安装提交前 hook
scripts/install-git-hooks.sh
```

安装 ShellCheck：

```bash
sudo apt-get install -y shellcheck
```

CI（`.github/workflows/quality.yml`）会在 push 和 PR 上执行同样的检查。

## 修复 CRLF

单个文件：

```bash
sed -i 's/\r$//' path/to/script.sh
```

或使用 `dos2unix`。修复后重新 `git add`。

## 行尾策略

`.gitattributes` 对设备端 shell、配置、Python、设备树等文件强制 LF；Windows 原生 `.ps1`、`.bat`、`.cmd` 保留 CRLF。图片、固件、DTB、压缩包等按二进制处理。

当前 ShellCheck 先阻断 `error` 级别问题；历史 warning/style 可后续分批清理，避免一次性大改影响设备端稳定脚本。
