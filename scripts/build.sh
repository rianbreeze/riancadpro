#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# RianCAD's profile ZIPs are generated build artifacts. They must exist before
# Vite copies public/ into dist/; otherwise the web console's downloads 404.
if ! command -v uv >/dev/null 2>&1; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
fi
command -v git >/dev/null 2>&1 || { echo "git is required" >&2; exit 1; }
command -v npm >/dev/null 2>&1 || { echo "npm is required" >&2; exit 1; }

# pack.py validates clean checkouts at these exact revisions. Never use floating
# branches here: changing an upstream snapshot requires a deliberate source review.
clone_pinned() {
  local owner="$1" repo="$2" revision="$3" target="/tmp/$1"
  rm -rf "$target"
  git clone --quiet --filter=blob:none "https://github.com/${owner}/${repo}.git" "$target"
  git -C "$target" checkout --quiet --detach "$revision"
  test "$(git -C "$target" rev-parse HEAD)" = "$revision"
  test -z "$(git -C "$target" status --porcelain)"
}

clone_pinned "U-C4N" "Autocad-MCP" "fb2d517ed0442b3d44b3c8fe7dd6cfcc7c915896"
clone_pinned "puran-water" "autocad-mcp" "4e5aa9c6480a2096f739ff191cc5b25306c90281"
clone_pinned "daobataotie" "CAD-MCP" "daf7502951175e01aba9126a702400186ba2d4f9"
clone_pinned "AnCode666" "multiCAD-mcp" "d724ee4cbc49dffc0f51f61608d02dbc5e1ed3a8"

export CLONES=/tmp
uv python install 3.12
uv run --python 3.12 python pack.py
uv run --python 3.12 python bundle.py

# Fail early if any payload or checksum entry is absent/empty.
python3 - <<'PY'
import json
from pathlib import Path
checksums = json.loads(Path('src/checksums.json').read_text())
expected = {
    'kit.zip',
    'profiles/link.zip',
    'profiles/cad.zip',
    'profiles/multi.zip',
    'profiles/pro.zip',
    'profiles/water.zip',
}
if set(checksums) != expected:
    raise SystemExit(f'Unexpected package manifest: {sorted(checksums)}')
for rel in expected:
    path = Path('public') / rel
    if not path.is_file() or path.stat().st_size == 0:
        raise SystemExit(f'Missing or empty package: {path}')
print('All RianCAD packages and checksum entries are present.')
PY

npm run build
