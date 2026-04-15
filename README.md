# Shipwright-Switch

Nintendo Switch builds of [Ship of Harkinian](https://github.com/HarbourMasters/Shipwright) (SoH), the PC port of The Legend of Zelda: Ocarina of Time.

This is **not a fork**. It maintains a small set of patches applied on top of upstream Shipwright releases to enable Switch compilation. The upstream game code, enhancements, and randomizer are unmodified.

**Current upstream target:** see [`config.env`](config.env)

## Getting Builds

Download `soh.nro` and `soh.otr` from the [Releases](../../releases) page.

### Installation on Switch

1. Copy `soh.nro` to `/switch/soh/soh.nro` on your SD card
2. Copy `soh.otr` to `/switch/soh/soh.otr` on your SD card
3. Launch via Homebrew Menu

## What This Repo Changes

This repo applies a minimal set of changes to upstream Shipwright:

| Change | File | Purpose |
|--------|------|---------|
| GCC compatibility flags | `soh/CMakeLists.txt` | Adds `-std=gnu17`, `-Wno-int-conversion`, `-Wno-implicit-int` for devkitpro's ARM GCC 14.2+ |
| libzip build dependency | `.github/workflows/apt-deps.txt` | Adds `libzip-dev` required by LUS 9.0.0+ |
| Switch CI workflow | `.github/workflows/generate-switch-builds.yml` | New file: OTR generation + devkitpro cross-compile |
| libultraship replacement | runtime (apply.sh) | Swaps upstream LUS with [libultraship-switch](https://github.com/HarbourMasters/libultraship-switch) source tarball |

Patches are in [`patches/`](patches/), new files are in [`overlay/`](overlay/).

## Building from Source

### Prerequisites

- Git
- CMake 3.16+
- Ninja
- [devkitpro](https://devkitpro.org) with Switch packages (`switch-zlib switch-sdl2 switch-mesa switch-glad switch-glm switch-freetype`)

### Steps

```bash
# Clone this repo
git clone https://github.com/Dire-Tomatoes/Shipwright-Switch-Patches.git
cd Shipwright-Switch-Patches

# Assemble the patched source tree
./apply.sh

# Build (from the assembled source directory)
cd build-source
cmake -H. -Bbuild-switch -GNinja \
  -DCMAKE_TOOLCHAIN_FILE=/opt/devkitpro/cmake/Switch.cmake \
  -DCMAKE_BUILD_TYPE=Release
cmake --build build-switch --target soh_nro
```

The `apply.sh` script:
1. Clones upstream Shipwright at the pinned tag
2. Applies patches from `patches/`
3. Copies overlay files from `overlay/`
4. Downloads and extracts the libultraship-switch source tarball
5. Initializes remaining submodules (ZAPDTR, OTRExporter)

Use `./apply.sh --work-dir <path>` to specify a custom output directory.

## Updating to a New Upstream Version

1. Edit `config.env` — set `UPSTREAM_TAG` to the new version (e.g., `9.0.1`)
2. Update `LUS_SWITCH_TARBALL` if libultraship-switch has a new release
3. Run `./apply.sh` locally
4. If patches apply cleanly: commit and push
5. If a patch fails: resolve the conflict, regenerate the patch file, commit and push
6. Tag the release (e.g., `v9.0.1-switch`) to trigger automated builds

## Project Structure

```
patches/          Diffs applied to upstream files (can conflict on upstream updates)
overlay/          New files copied into the source tree (never conflict)
config.env        Pinned upstream tag and LUS-switch tarball URL
apply.sh          Assembles a buildable source tree from upstream + patches
.github/workflows/build-switch.yml   CI: assemble, build, release
```

## Links

- **Upstream:** [HarbourMasters/Shipwright](https://github.com/HarbourMasters/Shipwright)
- **LUS Switch:** [HarbourMasters/libultraship-switch](https://github.com/HarbourMasters/libultraship-switch)
- **devkitpro:** https://devkitpro.org
