#!/bin/bash
# Builds Typo.app from the command line: the Typst bridge when needed, the Xcode project, then the app.
#
#   ./build.sh            Release build into build/Typo.app
#   ./build.sh --debug    Debug build instead
#   ./build.sh --bridge   rebuild the Rust bridge even if its sources are unchanged
#   ./build.sh --test     also run the Swift package tests
#   ./build.sh --open     open the app when the build is done
set -euo pipefail
cd "$(dirname "$0")"

config=Release bridge=auto test=no open=no
for arg in "$@"; do
    case "$arg" in
        --debug) config=Debug ;;
        --bridge) bridge=yes ;;
        --test) test=yes ;;
        --open) open=yes ;;
        -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg (see --help)" >&2; exit 2 ;;
    esac
done

need() { command -v "$1" >/dev/null || { echo "Missing $1. $2" >&2; exit 1; }; }
need xcodebuild "Install Xcode 27 and run: sudo xcode-select -s /Applications/Xcode.app"
need xcodegen "Install it with: brew install xcodegen"

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

xcframework=bridge/build/TypstBridge.xcframework
stamp=bridge/build/inputs.sha256
bridge_sources=(bridge/src bridge/include bridge/Cargo.toml bridge/Cargo.lock bridge/typst-0.15.0 bridge/build-xcframework.sh)
# One hash over the bridge's sources and the Typst version Cargo.lock pins, so a pull or a branch switch that
# leaves them as they were doesn't rebuild.
inputs=$(find "${bridge_sources[@]}" -type f ! -name .DS_Store -print0 | sort -z | xargs -0 shasum -a 256 | shasum -a 256 | cut -d' ' -f1)
if [[ $bridge == auto ]]; then
    if [[ ! -d $xcframework ]]; then
        bridge=yes
    elif [[ ! -f $stamp ]]; then
        # A bridge built before the hash: trust it while no source is newer, as the old check did.
        if [[ -n $(find "${bridge_sources[@]}" -newer "$xcframework" -print -quit) ]]; then bridge=yes; else echo "$inputs" >"$stamp"; fi
    elif [[ $(<"$stamp") != "$inputs" ]]; then
        bridge=yes
    fi
fi
if [[ $bridge == yes ]]; then
    need cargo "Install Rust with: curl https://sh.rustup.rs -sSf | sh"
    step "Building the Typst bridge (the first build takes a few minutes)"
    bridge/build-xcframework.sh
    echo "$inputs" >"$stamp"
else
    step "Typst bridge is current"
fi

step "Generating Typo.xcodeproj"
xcodegen generate --quiet

if [[ $test == yes ]]; then
    step "Testing the Swift package"
    (cd Packages/Typo && swift test)
fi

step "Building Typo ($config)"
derived=build/DerivedData
log=build/xcodebuild.log
mkdir -p build
# Xcode keeps a copy of the bridge header and doesn't notice when the bridge changes it.
for d in "$derived"/Build/Products/*/include; do
    [[ -f $d/module.modulemap ]] && cp bridge/include/typst_bridge.h "$d/"
done
# SwiftTerm's build plugin writes its version info; Xcode asks once to trust it, the command line has to be told.
if ! xcodebuild -project Typo.xcodeproj -scheme Typo -configuration "$config" -derivedDataPath "$derived" -skipPackagePluginValidation build >"$log" 2>&1; then
    grep -E "error:|BUILD FAILED" "$log" | head -20 >&2
    echo "Build failed. Full log: $log" >&2
    exit 1
fi

# Xcode fills the String Catalogs only when it builds in the IDE; this does the same from the command line:
# the app's, then one per package module that has user-visible strings.
sync_catalog() {  # catalog, build folder of its target
    local stringsdata args=()
    stringsdata=$(find "$derived/Build/Intermediates.noindex/Typo.build/$config/$2" -name '*.stringsdata' 2>/dev/null)
    [[ -n $stringsdata ]] || return 0
    while IFS= read -r f; do args+=(--stringsdata "$f"); done <<<"$stringsdata"
    xcrun xcstringstool sync "$1" "${args[@]}"
}
sync_catalog App/Localizable.xcstrings Typo.build
for module in TypstEngine TypoKit TypoAssistant TypoACP TypoMCP; do
    sync_catalog "Packages/Typo/Sources/$module/Localizable.xcstrings" "$module-t.build"
done

rm -rf build/Typo.app
cp -R "$derived/Build/Products/$config/Typo.app" build/Typo.app
step "Done: build/Typo.app"

[[ $open == yes ]] && open build/Typo.app
exit 0
