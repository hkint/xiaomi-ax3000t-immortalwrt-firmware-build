#!/usr/bin/env bash
set -euo pipefail

# Install the ARM64 sing-box-extended-lite binary for momo in an OpenWrt tree.
SRC="${1:?usage: install-sing-box-extended-lite.sh <openwrt-src>}"
cd "$SRC"

mapfile -d '' -t momo_makefiles < <(find feeds/ -path '*/momo/*' -name Makefile -print0)
[ "${#momo_makefiles[@]}" -gt 0 ] || {
  echo "momo Makefile not found in feeds" >&2
  exit 1
}
for makefile in "${momo_makefiles[@]}"; do
  sed -i 's/+sing-box//g' "$makefile"
  if grep -q '+sing-box' "$makefile"; then
    echo "failed to remove momo's sing-box dependency: $makefile" >&2
    exit 1
  fi
done

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
mkdir -p files/usr/bin
gh release download -R MANCrimSon/sing-box-extended-lite \
  --pattern '*linux-arm64.tar.gz' \
  --dir "$tmp_dir"
shopt -s nullglob
archive=
for candidate in "$tmp_dir"/*linux-arm64.tar.gz; do
  case "$candidate" in
    *upx*) continue ;;
  esac
  archive="$candidate"
  break
done
[ -n "$archive" ] || {
  echo "non-UPX linux-arm64 archive not found" >&2
  exit 1
}
tar -tzf "$archive" > "$tmp_dir/archive-members"
mapfile -t sing_box_members < <(grep -E '(^|/)sing-box$' "$tmp_dir/archive-members" || true)
[ "${#sing_box_members[@]}" -eq 1 ] || {
  echo "expected exactly one sing-box binary in archive, found ${#sing_box_members[@]}" >&2
  exit 1
}
tar -xOzf "$archive" -- "${sing_box_members[0]}" > files/usr/bin/sing-box
chmod +x files/usr/bin/sing-box
file files/usr/bin/sing-box | grep -q 'ARM aarch64'
