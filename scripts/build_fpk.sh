#!/bin/bash
# scripts/build_fpk.sh v1.3.1
# Build an ASUSTOR/FnOS FPK (third-party app) package from the repo.
#
# FPK format (verified against a real FnOS .fpk):
#   <appname>_<version>.fpk  = gzip-compressed tar containing:
#     - manifest             (key=value, at root)
#     - ICON.PNG / ICON_256.PNG
#     - app.tgz              (the app/ directory, itself gzip tar)
#     - cmd/  config/  wizard/   (plain directories)
#
# NOTE: `app/` must be nested as `app.tgz`, NOT a plain `app/` dir,
# otherwise FnOS reports "不是有效的 fpk" (not a valid fpk).
#
# Usage:
#   bash scripts/build_fpk.sh [output_dir]
# Requires: tar (with gzip support). No system modifications.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

OUT_DIR="${1:-$REPO_ROOT}"
mkdir -p "$OUT_DIR"

# --- Read version & appname from manifest (key=value) --------------------
APPNAME="$(grep -oP '^appname\s*=\s*\K\S+' manifest || true)"
VERSION="$(grep -oP '^version\s*=\s*\K\S+' manifest || true)"
if [ -z "$APPNAME" ] || [ -z "$VERSION" ]; then
    echo "ERROR: could not parse appname/version from manifest" >&2
    exit 1
fi

FPK_NAME="${APPNAME}_${VERSION}.fpk"
FPK_PATH="$OUT_DIR/$FPK_NAME"

# --- Sanity checks -------------------------------------------------------
for f in manifest ICON.PNG ICON_256.PNG app cmd config wizard; do
    if [ ! -e "$f" ]; then
        echo "WARNING: expected FPK member '$f' not found" >&2
    fi
done
for j in config/privilege config/resource; do
    if ! (grep -q . "$j" && python3 -c "import json,sys; json.load(open('$j'))" 2>/dev/null); then
        echo "WARNING: '$j' is empty or not valid JSON (FnOS will reject the package)" >&2
    fi
done

# --- Stage layout in a temp dir -------------------------------------------
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

# app/ -> app.tgz (gzip tar); exclude VCS/pycache from the inner archive
tar --exclude='.git' --exclude='__pycache__' --exclude='*.pyc' \
    -czf "$STAGE/app.tgz" -C "$REPO_ROOT" app

# Remaining members copied as-is (excluding dev-only paths)
for m in manifest ICON.PNG ICON_256.PNG cmd config wizard; do
    cp -a "$REPO_ROOT/$m" "$STAGE/"
done

# --- Final package: gzip tar of the staged layout ------------------------
echo "Building $FPK_NAME ..."
tar -czf "$FPK_PATH" -C "$STAGE" \
    manifest ICON.PNG ICON_256.PNG app.tgz cmd config wizard

echo "OK: $FPK_PATH"
echo "    size: $(du -h "$FPK_PATH" | cut -f1)"
echo "    members:"
tar -tzf "$FPK_PATH"
