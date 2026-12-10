#!/bin/bash
# Godot's source at a tag, with our patches/ applied, and the prebuilt libraries the Windows and Linux builds link.
#
#   ci/fetch_source.sh <godot tag, e.g. 4.8-stable> <work dir>
#
# Leaves <work dir>/godot (the patched source) and <work dir>/deps/{accesskit,angle,mesa}. A patch that no
# longer applies stops here, before hours of build: rebase it on the new tag (git diff in a clone of the tag).
set -euo pipefail

tag="${1:?godot tag, e.g. 4.8-stable}"
work="${2:?work dir}"
here="$(cd "$(dirname "$0")/.." && pwd)"

mkdir -p "${work}"
cd "${work}"

rm -rf godot
git clone --quiet --depth 1 --branch "${tag}" https://github.com/godotengine/godot.git godot
for patch_file in "${here}"/patches/*.patch; do
  echo "Applying $(basename "${patch_file}")"
  git -C godot apply --check "${patch_file}"
  git -C godot apply "${patch_file}"
done

# The libraries of godotengine/godot-build-scripts build.sh, main at 4.8-stable (the official 4.8 builds): keep them
# in step with it when moving to another Godot branch (4.8 wants accesskit 0.23.1 exactly: platform_methods.py
# check_accesskit_version; it no longer uses the WinRT headers).
mkdir -p deps
fetch() {  # fetch <dir> <url> [<url>...]: each zip unpacked in deps/<dir>, once
  local dir="deps/$1"
  shift
  [ -d "${dir}" ] && return 0
  mkdir -p "${dir}.tmp"
  for url in "$@"; do
    curl -sSfL -o "${dir}.tmp/dl.zip" "${url}"
    unzip -q -o "${dir}.tmp/dl.zip" -d "${dir}.tmp"
    rm -f "${dir}.tmp/dl.zip"
  done
  mv "${dir}.tmp" "${dir}"
}

fetch accesskit https://github.com/godotengine/godot-accesskit-c-static/releases/download/0.23.1/accesskit-c-0.23.1.zip
if [ ! -d deps/accesskit/accesskit-c ]; then
  mv deps/accesskit/accesskit-c-* deps/accesskit/accesskit-c
fi
fetch angle \
  "https://github.com/godotengine/godot-angle-static/releases/download/chromium%2F8118.1/godot-angle-static-x86_64-gcc-13-release.zip"
fetch mesa \
  "https://github.com/godotengine/godot-nir-static/releases/download/25.3.1-3/godot-nir-static-x86_64-gcc-release.zip"

echo "Source ready: ${work}/godot ($(git -C godot log --oneline -1))"
