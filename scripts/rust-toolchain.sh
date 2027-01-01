#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Installs the Rust that kernoid's kit is built with, for this machine: scripts/rust-toolchain.sh, after `flutter pub get`.
# The kit's native library comes as source, and names its toolchain in the package kernoid_bridge.
set -euo pipefail
cd "$(dirname "$0")/.."
# `file:///C:/…` on Windows.
bridge=$(grep -A 1 '"name": "kernoid_bridge"' .dart_tool/package_config.json |
  sed -n 's|.*"rootUri": "file://\(.*\)".*|\1|p' | sed 's|^/\([A-Za-z]:\)|\1|')
[ -n "$bridge" ] || { echo "kernoid_bridge is not there: run flutter pub get first" >&2; exit 1; }
cd "$bridge/rust"
rustup toolchain install
