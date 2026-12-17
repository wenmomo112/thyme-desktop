#!/usr/bin/env python3
"""Thyme 仓库的轻量质量门禁。

功能：
- 检查设备端运行文件是否混入 CR/CRLF；
- 对 shell 脚本执行语法检查；
- 若本机存在 shellcheck，则按指定严重级别执行静态检查。

只依赖 Python 标准库；shellcheck 缺失时本地可跳过，CI 中必须安装。
"""

from __future__ import annotations

import argparse
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from typing import Iterable


LF_REQUIRED_SUFFIXES = {
    ".sh",
    ".bash",
    ".script",
    ".py",
    ".service",
    ".timer",
    ".socket",
    ".rules",
    ".conf",
    ".cfg",
    ".ini",
    ".desktop",
    ".dts",
    ".dtsi",
    ".xml",
    ".yml",
    ".yaml",
}

SHELL_SUFFIXES = {".sh", ".bash", ".script"}
LF_REQUIRED_NAMES = {"tint2rc", "xorg.conf", "Xresources", "Xdefaults", "Xsession"}
SHEBANG_RE = re.compile(rb"^#!\s*\S*(?:bash|/sh|dash|zsh)\b")


@dataclass
class SourceFile:
    name: str
    data: bytes


def run_git(args: list[str]) -> bytes:
    return subprocess.check_output(["git", *args])


def git_toplevel() -> pathlib.Path:
    out = run_git(["rev-parse", "--show-toplevel"])
    return pathlib.Path(out.decode().strip())


def tracked_names() -> list[str]:
    out = run_git(["ls-files", "-z"])
    return [x.decode("utf-8", "surrogateescape") for x in out.split(b"\0") if x]


def staged_names() -> list[str]:
    out = run_git(
        ["diff", "--cached", "--name-only", "--diff-filter=ACMR", "-z"]
    )
    return [x.decode("utf-8", "surrogateescape") for x in out.split(b"\0") if x]


def read_worktree(root: pathlib.Path, name: str) -> bytes | None:
    path = root / name
    try:
        if path.is_file():
            return path.read_bytes()
    except OSError:
        return None
    return None


def read_staged(name: str) -> bytes | None:
    try:
        return run_git(["show", f":{name}"])
    except subprocess.CalledProcessError:
        return None


def is_binary(data: bytes) -> bool:
    return b"\0" in data[:8192]


def first_line(data: bytes) -> bytes:
    return data.splitlines()[0] if data.splitlines() else b""


def is_shell_file(name: str, data: bytes) -> bool:
    suffix = pathlib.PurePosixPath(name).suffix.lower()
    if suffix in SHELL_SUFFIXES:
        return True
    return bool(SHEBANG_RE.match(first_line(data)))


def requires_lf(name: str, data: bytes) -> bool:
    path = pathlib.PurePosixPath(name)
    if path.name in LF_REQUIRED_NAMES:
        return True
    if path.suffix.lower() in LF_REQUIRED_SUFFIXES:
        return True
    # 无扩展名的 thyme/wifi 等设备端可执行文件主要靠 shebang 识别。
    return bool(SHEBANG_RE.match(first_line(data)))


def collect_files(
    root: pathlib.Path,
    *,
    staged: bool,
    paths: list[str] | None,
) -> list[SourceFile]:
    if paths:
        result = []
        for name in paths:
            data = read_worktree(root, name)
            if data is not None:
                result.append(SourceFile(name.replace("\\", "/"), data))
        return result

    names = staged_names() if staged else tracked_names()
    result = []
    for name in names:
        data = read_staged(name) if staged else read_worktree(root, name)
        if data is not None and not is_binary(data):
            result.append(SourceFile(name, data))
    return result


def check_eol(files: Iterable[SourceFile]) -> list[str]:
    errors: list[str] = []
    for item in files:
        if not requires_lf(item.name, item.data):
            continue
        cr_count = item.data.count(b"\r")
        if cr_count:
            errors.append(
                f"{item.name}: 发现 {cr_count} 个 CR 字符；"
                "设备端脚本/配置必须使用 LF。"
                f" 修复：sed -i 's/\\r$//' {item.name}"
            )
    return errors


def write_temp(data: bytes, name: str) -> str:
    suffix = pathlib.PurePosixPath(name).suffix
    fd, path = tempfile.mkstemp(prefix="thyme-check-", suffix=suffix or ".sh")
    with os.fdopen(fd, "wb") as f:
        f.write(data)
    os.chmod(path, 0o700)
    return path


def run_command(cmd: list[str]) -> tuple[int, str]:
    proc = subprocess.run(cmd, text=True, capture_output=True)
    output = (proc.stdout or "") + (proc.stderr or "")
    return proc.returncode, output.strip()


def check_shell(files: Iterable[SourceFile], severity: str) -> list[str]:
    errors: list[str] = []
    shell_files = [f for f in files if is_shell_file(f.name, f.data)]
    shellcheck = shutil.which("shellcheck")
    require_shellcheck = (
        os.environ.get("REQUIRE_SHELLCHECK") == "1"
        or os.environ.get("GITHUB_ACTIONS") == "true"
    )

    if not shellcheck:
        message = (
            "shellcheck 未安装；已执行 bash -n 语法检查。"
            "安装 shellcheck 后可获得静态检查。"
        )
        if require_shellcheck:
            errors.append(message)
        else:
            print(f"NOTICE: {message}", file=sys.stderr)

    for item in shell_files:
        temp_path = write_temp(item.data, item.name)
        try:
            code, output = run_command(["bash", "-n", temp_path])
            if code != 0:
                errors.append(f"{item.name}: bash -n 语法失败\n{output}")

            if shellcheck:
                code, output = run_command(
                    [
                        shellcheck,
                        f"--severity={severity}",
                        "--format=gcc",
                        "--exclude=SC1091",
                        temp_path,
                    ]
                )
                if code != 0:
                    output = output.replace(temp_path, item.name)
                    errors.append(f"{item.name}: shellcheck 失败\n{output}")
        finally:
            try:
                os.unlink(temp_path)
            except OSError:
                pass

    print(f"检查 shell 文件: {len(shell_files)} 个")
    return errors


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Thyme runtime quality gate")
    parser.add_argument("mode", choices=["eol", "shell", "all"])
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--all", action="store_true", help="检查全部 git 跟踪文件")
    source.add_argument("--staged", action="store_true", help="只检查暂存区文件")
    source.add_argument("--paths", nargs="+", help="检查指定工作区文件")
    parser.add_argument(
        "--severity",
        default=os.environ.get("SHELLCHECK_SEVERITY", "error"),
        choices=["error", "warning", "info", "style"],
        help="ShellCheck 最低失败级别，默认 error",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    root = git_toplevel()
    files = collect_files(root, staged=args.staged, paths=args.paths)

    errors: list[str] = []
    if args.mode in {"eol", "all"}:
        eol_errors = check_eol(files)
        errors.extend(eol_errors)
        print(f"检查 LF 运行文件: {len(files)} 个")

    if args.mode in {"shell", "all"}:
        errors.extend(check_shell(files, args.severity))

    if errors:
        print("\n".join(errors), file=sys.stderr)
        print(f"\n质量检查失败：{len(errors)} 项", file=sys.stderr)
        return 1

    print("质量检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
