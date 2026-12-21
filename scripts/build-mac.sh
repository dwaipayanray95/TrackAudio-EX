#!/usr/bin/env bash
# Build a small, unsigned TrackAudio .dmg on this Mac, from scratch.
#
#   ./scripts/build-mac.sh                 # build for this Mac's architecture
#   ./scripts/build-mac.sh --x64           # build an Intel build instead
#   ./scripts/build-mac.sh --skip-backend  # reuse the already-built C++ module
#   ./scripts/build-mac.sh --clean-after   # delete ~3-5 GB of temp build files at the end
#
# First run: ~15-25 min (compiles ~74 C++ libraries once) and needs ~15 GB free.
# Later runs reuse the compiled libraries from ~/.cache/vcpkg and are much faster.
set -euo pipefail

ARCH=""
SKIP_BACKEND=0
CLEAN_AFTER=0
for arg in "$@"; do
  case "$arg" in
    --arm64) ARCH=arm64 ;;
    --x64) ARCH=x64 ;;
    --skip-backend) SKIP_BACKEND=1 ;;
    --clean-after) CLEAN_AFTER=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg (see --help)"; exit 1 ;;
  esac
done

cd "$(dirname "$0")/.."
ROOT="$(pwd)"

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
fail() { printf '\n\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || fail "This script is for macOS."

if [[ -z "$ARCH" ]]; then
  [[ "$(uname -m)" == "arm64" ]] && ARCH=arm64 || ARCH=x64
fi

# --------------------------------------------------------------------------
step "Checking prerequisites"

xcode-select -p >/dev/null 2>&1 \
  || fail "Xcode Command Line Tools missing. Run: xcode-select --install  (then re-run this script)"

command -v brew >/dev/null 2>&1 \
  || fail "Homebrew missing. Install it from https://brew.sh then re-run this script."

missing=()
for tool in cmake ninja pkg-config; do
  command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if ((${#missing[@]})); then
  echo "Installing with Homebrew: ${missing[*]}"
  HOMEBREW_NO_AUTO_UPDATE=1 brew install "${missing[@]}"
fi

node_major="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"
if [[ "$node_major" != "24" ]]; then
  fail "Node.js 24 is required (found: $(node -v 2>/dev/null || echo none)).
Run: brew install node@24 && brew link --overwrite --force node@24"
fi

if ! command -v pnpm >/dev/null 2>&1; then
  echo "Enabling pnpm via corepack"
  corepack enable || fail "Could not enable pnpm. Run: npm install -g pnpm"
fi

command -v cmake-js >/dev/null 2>&1 || npm install -g cmake-js

# On Intel Macs Homebrew lives in /usr/local, which the compiler searches by
# default: Homebrew's OpenSSL headers would shadow the project's own copy and
# break the build of afv-native.
if [[ -d /usr/local/include/openssl ]]; then
  fail "Found OpenSSL headers in /usr/local/include (Homebrew on an Intel Mac).
They break this build. Temporarily hide them with:  brew unlink openssl@3
(re-link afterwards with:  brew link openssl@3)"
fi

free_gb=$(df -g "$ROOT" | awk 'NR==2 {print $4}')
if ((free_gb < 15)) && ((SKIP_BACKEND == 0)); then
  echo "WARNING: only ${free_gb} GB free; a first build can need ~15 GB."
fi

# Keep vcpkg's compiled-library cache outside the project, so it is reused
# between builds and never ends up inside the app.
export VCPKG_DEFAULT_BINARY_CACHE="${VCPKG_DEFAULT_BINARY_CACHE:-$HOME/.cache/vcpkg/archives}"
mkdir -p "$VCPKG_DEFAULT_BINARY_CACHE"

# --------------------------------------------------------------------------
step "Fetching submodules"
git submodule update --init --recursive backend/vcpkg backend/extern/afv-native backend/extern/libuiohook

# --------------------------------------------------------------------------
if ((SKIP_BACKEND)) && [[ -f backend/trackaudio-afv-1.0.0.tgz ]]; then
  step "Skipping C++ backend build (--skip-backend)"
else
  if [[ "$ARCH" != "$( [[ "$(uname -m)" == "arm64" ]] && echo arm64 || echo x64 )" ]]; then
    fail "Cross-compiling the C++ backend is not supported by this script; build on a Mac of the target architecture."
  fi
  step "Building the C++ backend (slow the first time)"
  pnpm run build:backend
fi

# --------------------------------------------------------------------------
step "Installing JavaScript dependencies"
pnpm install

step "Building the app"
pnpm run build

step "Packaging the .dmg ($ARCH, ad-hoc signed)"
rm -rf dist
pnpm exec electron-builder --mac dmg "--$ARCH" -c electron-builder-mac-unsigned.js --publish=never

step "Verifying the packaged app"
pnpm run verify:asar-deps

# --------------------------------------------------------------------------
if ((CLEAN_AFTER)); then
  step "Removing temporary build files"
  rm -rf backend/vcpkg/buildtrees backend/vcpkg/downloads backend/vcpkg/packages
fi

dmg="$(ls dist/*.dmg | head -1)"
step "Done"
echo "DMG:  $ROOT/$dmg ($(du -h "$dmg" | cut -f1))"
cat <<'EOF'

Next:
  1. Open the .dmg and drag TrackAudio to Applications (replace the old one).
  2. First launch: macOS blocks unsigned apps. Go to System Settings >
     Privacy & Security and click "Open Anyway".
  3. PTT: System Settings > Privacy & Security > Input Monitoring:
     remove TrackAudio (-), add it again (+), switch it on, restart TrackAudio,
     then Settings > Set PTT 1 and press your key.
EOF
