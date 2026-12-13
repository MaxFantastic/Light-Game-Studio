#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
if command -v node >/dev/null 2>&1; then
  node scripts/server.mjs --open
elif command -v python3 >/dev/null 2>&1; then
  python3 scripts/serve.py
else
  echo '请安装 Node.js 或 Python 3，或使用 release/ 中的单文件兼容版。'
  exit 1
fi
