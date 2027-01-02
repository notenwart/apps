#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# The macOS app of a release with the licences, as an archive: scripts/release-macos.sh <name.zip> <folder>
# The folder has the notenwart that goes into the app (scripts/program.sh fetch).
#
# Rust, C and Swift write the paths of source files into a program. Releases may be built on a Mac of our own, whose home
# directory names a person: the app is built from the commit in a copy outside of it, with the packages and the crates
# beside it, and Rust gets another name for it, through CARGO_ENCODED_RUSTFLAGS: Dart hands a build hook only variables of
# certain names, and RUSTFLAGS is none of them. Not with CFLAGS: OpenSSL writes those into the program. The archive is
# refused if the home directory or the account is left. As kernoid's apps do it.
set -euo pipefail

[ $# = 2 ] || { echo "usage: scripts/release-macos.sh <name.zip> <folder>" >&2; exit 2; }
cd "$(dirname "$0")/.."
mkdir -p "$(dirname "$1")"
archive="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
name=$(basename "$1" .zip)
program="$(cd "$2" && pwd)"
work=$(mktemp -d /private/tmp/notenwart-app.XXXXXX)
trap 'rm -rf "$work"' EXIT
mkdir "$work/app"
git archive HEAD | tar -x -C "$work/app"
cd "$work/app"

export PUB_CACHE="$work/pub"
export CARGO_HOME="$work/cargo"
unset RUSTFLAGS
# It replaces the flags in rust/.cargo/config.toml, so the one for Apple's systems is here again; 0x1f is between two flags.
export CARGO_ENCODED_RUSTFLAGS="--remap-path-prefix=$HOME=/home"$'\x1f'"-Clink-arg=-Wl,-U,_notenwart_fstatfs"
unset CFLAGS CXXFLAGS
flutter=${FLUTTER:-flutter}
"$flutter" pub get --enforce-lockfile
scripts/rust-toolchain.sh
"$flutter" build macos --release
scripts/program.sh place macos "$program" build/macos/Build/Products/Release/notenwart.app
mkdir "$work/$name"
cp -R LICENSE LICENSES README.md "$work/$name/"
ditto build/macos/Build/Products/Release/notenwart.app "$work/$name/notenwart.app"
# The home directory, and the account by itself as a word; GitHub's is called `runner`, which says nothing and is in
# every Flutter app. What is found is not printed: the log is public.
if left=$(cd "$work" && LC_ALL=C grep -rlaF "$HOME" "$name"); then
  echo "::error::these files name the home directory: $left" >&2
  exit 1
fi
account=$(id -un)
if [ "$account" != runner ] && left=$(cd "$work" && LC_ALL=C grep -rlawF "$account" "$name"); then
  echo "::error::these files name the account: $left" >&2
  exit 1
fi
# Without the attributes macOS gives to files on a Mac in use: `unzip` makes files of them, which break the signature.
ditto -c -k --norsrc --noextattr --keepParent "$work/$name" "$archive"
