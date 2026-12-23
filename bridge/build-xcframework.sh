#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=27.0
T="aarch64-apple-darwin"
for t in $T; do cargo build --release --target $t; done
# The older Typst versions the user can pick. They share target/, so common crates build once.
for v in 0.15.0; do
    cargo build --release --target aarch64-apple-darwin --manifest-path typst-$v/Cargo.toml --target-dir target
    mkdir -p build
    cp target/aarch64-apple-darwin/release/libtypst_bridge_${v//./_}.dylib build/typst-$v.dylib
    install_name_tool -id @rpath/typst-$v.dylib build/typst-$v.dylib    # cargo records the path on this Mac
done
rm -rf build/TypstBridge.xcframework; mkdir -p build
args=()
for t in $T; do args+=(-library target/$t/release/libtypst_bridge.a -headers include); done
xcodebuild -create-xcframework "${args[@]}" -output build/TypstBridge.xcframework
