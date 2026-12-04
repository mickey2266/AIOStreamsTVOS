#!/usr/bin/env bash
# Builds AIOStreams' torrent and usenet engine (Engine/, its host crate behind C functions) for tvOS
# and packs it as Packages/AIOEngine/AIOEngineFFI.xcframework, which the app links. tvOS is a tier 3
# Rust target with no prebuilt standard library, so it's built from source (-Zbuild-std) with the
# nightly pinned in Engine/rust-toolchain.toml. Needs rustup and Xcode.
#
#   bash scripts/build-engine.sh                                     # the Apple TV and the simulator
#   ENGINE_TARGETS=aarch64-apple-tvos bash scripts/build-engine.sh   # the Apple TV only, as CI builds
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
crate="$here/Engine"
out="$here/Packages/AIOEngine/AIOEngineFFI.xcframework"
read -r -a targets <<< "${ENGINE_TARGETS:-aarch64-apple-tvos aarch64-apple-tvos-sim}"

if ! command -v rustup >/dev/null 2>&1; then
  echo "The engine needs rustup (https://rustup.rs)" >&2
  exit 1
fi

cd "$crate"
# Newer rustup no longer installs a pinned toolchain on first use.
channel="$(sed -n 's/^channel *= *"\(.*\)"/\1/p' rust-toolchain.toml)"
rustup toolchain install "$channel" --profile minimal --component rust-src
cargo --version

# The app's own floor, for rustc and for the C that ring and others compile (cc reads it too).
export TVOS_DEPLOYMENT_TARGET=18.0

# Cargo ignores a git dependency's own lockfile, so without ours every crate under the engine floats
# to its newest release on each build. Committed, it holds them; --locked fails rather than change it.
locked=()
if [ -f Cargo.lock ]; then locked=(--locked); else echo "No Engine/Cargo.lock: the crates resolve afresh" >&2; fi

libraries=()
for target in "${targets[@]}"; do
  # ${a[@]+...}: macOS's bash 3.2 calls an empty array unbound under set -u.
  cargo build --release ${locked[@]+"${locked[@]}"} -Zbuild-std=std,panic_abort --target "$target"
  lib="$crate/target/$target/release/libaio_engine.a"
  ls -lh "$lib"
  # The header and module map sit in include/AIOEngineFFI/, not at the top: Xcode copies every static
  # xcframework's headers into one include/ folder, where LibDovi's module.modulemap already is
  # ("Multiple commands produce .../include/module.modulemap"). Clang finds a module's map in a
  # subfolder named for it.
  libraries+=(-library "$lib" -headers "$crate/include")
done

rm -rf "$out"
xcodebuild -create-xcframework "${libraries[@]}" -output "$out"
echo "Built $(basename "$out") with engine host $(sed -n 's/.*tag = "\(v[^"]*\)".*/\1/p' Cargo.toml) for ${targets[*]}"
