#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$SCRIPT_DIR/DoubaoAutoSend.swift"
OUT="$REPO_ROOT/DoubaoAutoSend"

echo "正在编译 macOS 版 DoubaoAutoSend ..."
swiftc -O -framework Cocoa -framework ApplicationServices "$SRC" -o "$OUT"
chmod +x "$OUT"
echo "编译完成：$OUT"
echo "运行方式：nohup \"$OUT\" >/tmp/doubao-autosend.log 2>&1 &"
