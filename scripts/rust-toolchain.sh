#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Installs the Rust that the native library is built with, for this machine: scripts/rust-toolchain.sh. rust/rust-toolchain.toml
# names it.
set -euo pipefail
cd "$(dirname "$0")/../rust"
rustup toolchain install
