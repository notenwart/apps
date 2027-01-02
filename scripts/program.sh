#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# The notenwart that comes with the app on desktops. program.json says which: the version, and for each platform the archive
# of notenwart's release with its SHA-256.
#
#   scripts/program.sh pin <version>                     writes program.json: fetches the archives of that release, and takes them
#                                                        if they are what the release says and its workflow built them
#   scripts/program.sh fetch <folder>                    fetches the archives program.json names, and checks the same again
#   scripts/program.sh place <platform> <folder> <app>   puts the program into an app that is built, from the archive in the
#                                                        folder: macos, windows, linux-x64 or linux-arm64
#   scripts/program.sh check <app> [<version>]           has an app that is packed start the program in it, ask it, and end it:
#                                                        fails if any of that does
#   scripts/program.sh try <program> <app>               puts a program there that is in no release, for working on either
#
# <app> is the .app on macOS, and elsewhere the folder the app's program is in. An app nothing is put into does not offer
# a library on this computer; so are those for phones and for Apple's App Store. pin and fetch need GitHub's `gh`, signed in.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
pinned="$here/program.json"

stop() {
  echo "${GITHUB_ACTIONS:+::error::}scripts/program.sh: $*" >&2
  exit 1
}
usage() {
  sed -n 's/^#   \(scripts\/program.sh [a-z]* [^ ]*\( <[a-z]*>\)*\).*/\1/p' "$0" >&2
  exit 2
}
# jq ends its lines with CR LF on Windows.
said() { jq -r "$@" "$pinned" | tr -d '\r'; }
sum_of() {
  if command -v sha256sum >/dev/null; then sha256sum < "$1"; else shasum -a 256 < "$1"; fi | cut -d ' ' -f 1
}
# That this archive was built by the release workflow of its repository, from the tag of this version.
built_there() { # archive, repository, version
  gh attestation verify "$1" --repo "$2" --signer-workflow "$2/.github/workflows/release.yml" \
    --source-ref "refs/tags/v$3" >/dev/null || stop "$(basename "$1"): nothing proves that $2 built it for v$3"
}

pin() { # version
  local version=$1 repository program folder archives='{}' platform target file sum named
  [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || usage
  repository=$(said .repository)
  program=$(said .program)
  folder=$(mktemp -d)
  # shellcheck disable=SC2064 # the folder is known now
  trap "rm -rf '$folder'" EXIT
  while read -r platform target; do
    file="$program-$version-$target"
    gh release download "v$version" --repo "$repository" --dir "$folder" --pattern "$file" --pattern "$file.sha256"
    sum=$(sum_of "$folder/$file")
    named=$(cut -d ' ' -f 1 "$folder/$file.sha256" | tr -d '\r\n')
    [ "$sum" = "$named" ] || stop "$file: its SHA-256 is $sum, its release says $named"
    built_there "$folder/$file" "$repository" "$version"
    archives=$(jq --arg platform "$platform" --arg file "$file" --arg sum "$sum" \
      '. + {($platform): {file: $file, sha256: $sum}}' <<< "$archives")
    echo "$file: checked"
  done <<'TARGETS'
macos aarch64-apple-darwin.tar.gz
windows x86_64-pc-windows-msvc.zip
linux-x64 x86_64-unknown-linux-gnu.tar.gz
linux-arm64 aarch64-unknown-linux-gnu.tar.gz
TARGETS
  jq --arg version "$version" --argjson archives "$archives" '.version = $version | .archives = $archives' \
    "$pinned" > "$folder/program.json"
  cp "$folder/program.json" "$pinned"
}

fetch() { # folder
  local folder=$1 repository version platform file
  repository=$(said .repository)
  version=$(said '.version // empty')
  [ -n "$version" ] || stop "program.json names no version"
  mkdir -p "$folder"
  for platform in $(said '.archives | keys[]'); do
    file=$(said --arg platform "$platform" '.archives[$platform].file')
    curl --fail --silent --show-error --location --retry 3 --output "$folder/$file" \
      "https://github.com/$repository/releases/download/v$version/$file"
    same "$platform" "$folder"
    built_there "$folder/$file" "$repository" "$version"
    echo "$file: checked"
  done
}

same() { # platform, folder: the archive is the one that was pinned
  local file sum
  file=$(said --arg platform "$1" '.archives[$platform].file // empty')
  [ -n "$file" ] || stop "program.json has nothing for $1"
  [ -f "$2/$file" ] || stop "$2 does not have $file"
  sum=$(said --arg platform "$1" '.archives[$platform].sha256')
  [ "$(sum_of "$2/$file")" = "$sum" ] || stop "$file is not the one program.json names"
}

place() { # platform, folder, app
  local platform=$1 folder=$2 app=$3 file version repository work name
  same "$platform" "$folder"
  file=$(said --arg platform "$platform" '.archives[$platform].file')
  version=$(said .version)
  repository=$(said .repository)
  work=$(mktemp -d)
  # shellcheck disable=SC2064 # the folder is known now
  trap "rm -rf '$work'" EXIT
  case "$file" in
    *.zip) unzip -q "$folder/$file" -d "$work" ;;
    *) tar -xzf "$folder/$file" -C "$work" ;;
  esac
  name=${file%.zip}
  name="$work/${name%.tar.gz}"
  for file in LICENSE licenses.txt; do
    [ -s "$name/$file" ] || stop "the archive has no $file"
  done
  # Under the AGPL: who gets the program gets to know where the source of this very version is.
  cat > "$name/SOURCE.txt" <<SOURCE
$(said .program) $version comes with this app as a program of its own, under the GNU Affero General Public License, version 3 or later.
The app itself is under the MIT licence.

Source of this version: https://github.com/$repository/tree/v$version
As an archive: https://github.com/$repository/archive/refs/tags/v$version.tar.gz
SOURCE
  put release "$name" "$app"
}

check() { # app, version: that of program.json without one
  local app=$1 run program version
  program=$(said .program)
  version=${2:-$(said '.version // empty')}
  run="$app/$program"
  [[ "$app" != *.app ]] || run="$app/Contents/MacOS/$program"
  [ ! -f "$run.exe" ] || run="$run.exe"
  # The app does it, since on a Mac nothing but the app can start what is in its sandbox. It opens no library and no key store.
  NOTENWART_CHECK="$version" "$run" || stop "the $program in $app does not run here"
  echo "$program $version in $app: started, asked and ended"
}

try() { # program, app
  local work
  work=$(mktemp -d)
  # shellcheck disable=SC2064 # the folder is known now
  trap "rm -rf '$work'" EXIT
  cp "$1" "$work/$(said .program)$([[ "$1" != *.exe ]] || echo .exe)"
  echo "Put here by hand, of no release." | tee "$work/SOURCE.txt" "$work/LICENSE" > "$work/licenses.txt"
  put try "$work" "$2"
}

put() { # release or try, folder with the program and its texts, app
  local for=$1 from=$2 app=$3 program texts entitlements file
  program=$(said .program)
  if [[ "$app" != *.app ]]; then
    rm -rf "$app/program"
    mkdir "$app/program"
    for file in "$from/$program" "$from/$program.exe"; do
      [ ! -f "$file" ] || install -m 755 "$file" "$app/program/"
    done
    texts="$app/program"
  else
    mkdir -p "$app/Contents/Helpers"
    install -m 755 "$from/$program" "$app/Contents/Helpers/$program"
    texts="$app/Contents/Resources/$program"
    rm -rf "$texts"
    mkdir "$texts"
  fi
  for file in SOURCE.txt LICENSE licenses.txt; do
    [ ! -f "$from/$file" ] || install -m 644 "$from/$file" "$texts/"
  done
  [ ! -d "$from/LICENSES" ] || cp -R "$from/LICENSES" "$texts/"
  [[ "$app" == *.app ]] || return 0

  # From the inside to the outside: a signature holds what is in the app by its own. The program takes the App Sandbox of the app
  # that starts it, and nothing else may be among its rights. The app keeps its own, and has to be allowed to listen, or its
  # program is not, either. Signed for nobody: there is no developer account yet.
  entitlements=$(mktemp -d)
  cat > "$entitlements/program.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>com.apple.security.app-sandbox</key><true/>
<key>com.apple.security.inherit</key><true/>
</dict></plist>
PLIST
  codesign -d --entitlements "$entitlements/app.plist" --xml "$app" 2>/dev/null
  [ "$(plutil -extract 'com\.apple\.security\.app-sandbox' raw "$entitlements/app.plist")" = true ] ||
    stop "$app is not in the App Sandbox"
  plutil -replace 'com\.apple\.security\.network\.server' -bool true "$entitlements/app.plist"
  # Xcode lets other programs look into an app that is signed for nobody. Good for working on it, not for a release.
  [ "$for" = try ] || plutil -remove 'com\.apple\.security\.get-task-allow' "$entitlements/app.plist" 2>/dev/null || true
  codesign --force --sign - --entitlements "$entitlements/program.plist" "$app/Contents/Helpers/$program"
  codesign --force --sign - --entitlements "$entitlements/app.plist" "$app"
  codesign --verify --deep --strict "$app"
  rm -rf "$entitlements"
}

case "${1:-} $#" in
  "pin 2") pin "$2" ;;
  "fetch 2") fetch "$2" ;;
  "place 4") place "$2" "$3" "$4" ;;
  "check 2" | "check 3") check "$2" "${3:-}" ;;
  "try 3") try "$2" "$3" ;;
  *) usage ;;
esac
