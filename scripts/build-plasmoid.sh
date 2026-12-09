#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

PLUGIN_ID="$(python3 -c 'import json; d=json.load(open("metadata.json")); print(d["KPlugin"]["Id"])')"
VERSION="$(python3 -c 'import json; d=json.load(open("metadata.json")); print(d["KPlugin"]["Version"])')"
DIST_DIR="$ROOT_DIR/dist"
OUT_FILE="$DIST_DIR/${PLUGIN_ID}-v${VERSION}.plasmoid"

echo "==> Validating QML files with qmllint..."
if command -v qmllint >/dev/null 2>&1; then
    mapfile -t QML_FILES < <(find contents -type f -name '*.qml' | sort)
    qmllint -I /usr/lib/qt6/qml "${QML_FILES[@]}"
    echo "    [OK] ${#QML_FILES[@]} QML files passed qmllint."
else
    echo "    [WARN] qmllint not found, skipping static QML lint."
fi

echo "==> Building clean .plasmoid archive..."
mkdir -p "$DIST_DIR"
rm -f "$OUT_FILE"

python3 - "$ROOT_DIR" "$OUT_FILE" <<'PY'
import os
import sys
import zipfile

root = sys.argv[1]
out_path = sys.argv[2]

include_files = ["metadata.json", "LICENSE"]
include_dirs = ["contents"]

count = 0
with zipfile.ZipFile(out_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
    for rel in include_files:
        full = os.path.join(root, rel)
        if os.path.isfile(full):
            zf.write(full, rel)
            count += 1
    for d in include_dirs:
        base = os.path.join(root, d)
        for dirpath, _, filenames in os.walk(base):
            for fn in sorted(filenames):
                if fn.endswith((".qmlc", ".jsc", ".pyc")) or fn.startswith("."):
                    continue
                full = os.path.join(dirpath, fn)
                rel = os.path.relpath(full, root)
                zf.write(full, rel)
                count += 1

size_kb = os.path.getsize(out_path) / 1024.0
print(f"    [OK] Built {out_path} ({count} files, {size_kb:.1f} KB)")
PY
