#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# `apps.json`, from which notenwart's website shows the downloads: scripts/apps-json.sh <version> <folder of the packages>
#
# In the form of kernoid's apps (kernoid/apps, .github/workflows/release.yml), with the size in bytes besides. Writes
# SHA256SUMS and apps.json into the folder. Exit status 1 if a package is missing or there is one too many.
set -euo pipefail
[ $# = 2 ] || { echo "usage: scripts/apps-json.sh <version> <folder>" >&2; exit 2; }
version=$1
repository=https://github.com/${GITHUB_REPOSITORY:-notenwart/apps}
cd "$2"
expected=(android.apk linux-arm64.tar.gz linux-x64.tar.gz macos.zip windows.zip)
packages=("${expected[@]/#/notenwart-app-$version-}")
found=(notenwart-app-*)
if [ "${found[*]}" != "${packages[*]}" ]; then
  echo "::error::expected ${packages[*]}, found ${found[*]}" >&2
  exit 1
fi
if command -v sha256sum >/dev/null; then sha256sum "${packages[@]}"; else shasum -a 256 "${packages[@]}"; fi > SHA256SUMS
while read -r sum name; do
  platform=${name#"notenwart-app-$version-"}
  jq -n --arg sha256 "$sum" --arg name "$name" --arg url "$repository/releases/download/v$version/$name" \
    --arg platform "${platform%%.*}" --argjson size "$(wc -c < "$name")" '{$sha256, $name, $url, $platform, $size}'
done < SHA256SUMS | jq -s --arg version "$version" --arg page "$repository/releases/tag/v$version" \
  '{$version, $page, signed: false, files: .}' > apps.json
