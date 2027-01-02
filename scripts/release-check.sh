#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Whether the checkout can be released as a version: `scripts/release-check.sh 0.2.2`. Says everything that is wrong,
# changes nothing. The job `candidate` of .github/workflows/release.yml runs it before anybody is asked to approve.
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:-}
if ! [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "usage: scripts/release-check.sh <version>, e.g. 0.2.2" >&2
  exit 2
fi

wrong=0
problem() { # file, what is wrong
  wrong=$((wrong + 1))
  echo "$1: $2" >&2
  if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::error file=$1::$2"; fi
}

# The app's version carries the number of the build after a plus sign, which app stores count.
said=$(sed -n 's/^version: *//p' pubspec.yaml)
[ "${said%%+*}" = "$version" ] || problem pubspec.yaml "says version ${said:-(none)}, not $version"
shown=$(sed -n "s/^const appVersion = '\(.*\)';/\1/p" lib/app/version.dart)
[ "$shown" = "$version" ] || problem lib/app/version.dart "shows version ${shown:-(none)}, not $version"

# The native library and the package that builds it go with the app.
says() { # file, version found
  [ "$2" = "$version" ] || problem "$1" "says version ${2:-(none)}, not $version"
}
says rust/Cargo.toml "$(sed -n 's/^version = "\(.*\)"/\1/p' rust/Cargo.toml)"
says rust/Cargo.lock "$(grep -A 1 '^name = "notenwart_bridge"$' rust/Cargo.lock | sed -n 's/^version = "\(.*\)"/\1/p')"
says rust_builder/pubspec.yaml "$(sed -n 's/^version: *//p' rust_builder/pubspec.yaml)"
says rust_builder/android/build.gradle "$(sed -n "s/^version '\(.*\)'/\1/p" rust_builder/android/build.gradle)"

# The apps share notenwart's version numbers: the first two places are those of the notenwart whose API they were made for,
# the third is its own or a later one, for a correction of the apps alone.
notenwart=$(sed -n "s/^const apiVersion = '\(.*\)';/\1/p" lib/api/api.g.dart)
own=${version%%-*}
if [ "${own%.*}" != "${notenwart%.*}" ] || [ "${own##*.}" -lt "${notenwart##*.}" ]; then
  problem lib/api/api.g.dart "is the API of notenwart ${notenwart:-(none)}, which $version does not belong to"
fi

# The notenwart that comes with the apps for desktops is of the same line, and there for each of them.
brought=$(jq -r '.version // empty' program.json)
if [ "${own%.*}" != "${brought%.*}" ]; then
  problem program.json "names notenwart ${brought:-(none)}, which $version does not belong to: scripts/program.sh pin <version>"
elif [ "$(jq -r '.archives | keys | join(" ")' program.json)" != "linux-arm64 linux-x64 macos windows" ]; then
  problem program.json "does not have an archive for each desktop"
fi

# The version has its section in the changelog, the newest, with the day of the release and something in it.
heading=$(grep '^## ' CHANGELOG.md | grep -v -m 1 '^## \[Unreleased\]' || true)
if [[ "$heading " != "## [$version] "* ]]; then
  problem CHANGELOG.md "the newest section is \"$heading\", not [$version]"
elif ! [[ $heading =~ \ –\ [0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  problem CHANGELOG.md "\"$heading\" does not end with \" – YYYY-MM-DD\""
elif ! scripts/release-notes.sh "$version" >/dev/null 2>&1; then
  problem CHANGELOG.md "nothing is written about $version"
fi

if [ "$wrong" -gt 0 ]; then
  echo "$wrong problem(s): $version cannot be released from here" >&2
  exit 1
fi
echo "$version can be released"
