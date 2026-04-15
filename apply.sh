#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Parse arguments ---
WORK_DIR="$SCRIPT_DIR/build-source"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --work-dir)
            WORK_DIR="$2"
            shift 2
            ;;
        --help|-h)
            echo "Usage: apply.sh [--work-dir <path>]"
            echo ""
            echo "Assembles a patched Shipwright source tree for Nintendo Switch."
            echo "  --work-dir <path>  Output directory (default: ./build-source)"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

# --- Load config ---
source "$SCRIPT_DIR/config.env"

if [[ -z "${UPSTREAM_REPO:-}" || -z "${UPSTREAM_TAG:-}" ]]; then
    echo "ERROR: UPSTREAM_REPO and UPSTREAM_TAG must be set in config.env" >&2
    exit 1
fi

echo "=== Shipwright-Switch source assembly ==="
echo "Upstream: $UPSTREAM_REPO @ $UPSTREAM_TAG"
echo "LUS tarball: ${LUS_SWITCH_TARBALL:-<not set>}"
echo "Output: $WORK_DIR"
echo ""

# --- Step 1: Clone upstream ---
if [[ -d "$WORK_DIR" ]]; then
    echo "Removing existing work directory..."
    rm -rf "$WORK_DIR"
fi

echo "Cloning upstream Shipwright at tag $UPSTREAM_TAG..."
git clone --depth 1 --branch "$UPSTREAM_TAG" "$UPSTREAM_REPO" "$WORK_DIR"
echo ""

# --- Step 2: Apply patches ---
echo "Applying patches..."
for patch in "$SCRIPT_DIR/patches/"*.patch; do
    [[ -f "$patch" ]] || continue
    patch_name="$(basename "$patch")"
    echo "  Applying $patch_name..."
    if ! git -C "$WORK_DIR" apply "$patch"; then
        echo "ERROR: Patch failed to apply: $patch_name" >&2
        echo "The upstream source at $UPSTREAM_TAG may have changed in the area this patch modifies." >&2
        echo "Resolve the conflict, then regenerate the patch." >&2
        exit 1
    fi
done
echo ""

# --- Step 3: Copy overlay files ---
if [[ -d "$SCRIPT_DIR/overlay" ]]; then
    echo "Copying overlay files..."
    cp -r "$SCRIPT_DIR/overlay/." "$WORK_DIR/"
    echo ""
fi

# --- Step 4: Replace libultraship with LUS-switch ---
echo "Replacing libultraship with LUS-switch..."

# Remove upstream libultraship (it's a submodule pointing to kenix3/libultraship)
rm -rf "$WORK_DIR/libultraship"

# Remove libultraship from .gitmodules so git submodule update skips it
if [[ -f "$WORK_DIR/.gitmodules" ]]; then
    # Remove the [submodule "libultraship"] section
    git -C "$WORK_DIR" config --file .gitmodules --remove-section submodule.libultraship 2>/dev/null || true
fi

if [[ -n "${LUS_SWITCH_TARBALL:-}" ]]; then
    echo "  Downloading LUS-switch tarball..."
    mkdir -p "$WORK_DIR/libultraship"
    curl -sL "$LUS_SWITCH_TARBALL" | tar -xz --strip-components=1 -C "$WORK_DIR/libultraship"
    echo "  LUS-switch extracted."
else
    echo "  WARNING: LUS_SWITCH_TARBALL is not set in config.env."
    echo "  The libultraship directory is empty. You must populate it manually."
fi
echo ""

# --- Step 5: Init remaining submodules ---
echo "Initializing remaining submodules (ZAPDTR, OTRExporter)..."
git -C "$WORK_DIR" submodule update --init --recursive -- ZAPDTR OTRExporter
echo ""

echo "=== Source tree assembled at $WORK_DIR ==="
echo "To build for Switch:"
echo "  cd $WORK_DIR"
echo "  cmake -H. -Bbuild-switch -GNinja -DCMAKE_TOOLCHAIN_FILE=/opt/devkitpro/cmake/Switch.cmake -DCMAKE_BUILD_TYPE=Release"
echo "  cmake --build build-switch --target soh_nro"
