# Building the DLL on Linux

## Decision

Build `CvGameCoreDLL_Expansion2.vcproj` with the VC9 toolchain under Wine on
`snowve-dev`. Do not substitute a MinGW cross compiler: the project links the
committed MSVC Win32 import libraries and uses MSVC STL types. The build does not
install system packages. Keep the downloaded toolchain and Wine prefix outside
the repository, at `../.toolchain/snowve` relative to the repository root.

The ISO is the same pinned Visual Studio 2008 Express SP1 image used by CI:
784,924,672 bytes, SHA-1 `da6ee2ffa7831efe78f07f07ed82f3f81e55ac4c`.
Reserve about 5 GB for the ISO, extracted toolchain, Wine prefix, and build
output. The cleaned toolchain measured 4.1 GB on this host; the empty prefix
alone measured 694 MB.

## Prerequisites

The user installs packages; the build does not. These are requirements for other
Linux hosts, not an assumption that they are installed everywhere.

| Host | Packages | Reason |
|---|---|---|
| Arch / Bazzite | `wine`, `7zip`, `binutils`, `curl`, `python`, `git` | Wine with 32-bit Windows support; `7z`; `objdump`; download; repository checks and discovery |
| Debian / Ubuntu | `wine`, `wine32:i386`, `wine64`, `p7zip-full`, `binutils`, `curl`, `python3`, `git` | Both Wine loaders, including 32-bit VC9; `7z`; `objdump`; download; checks and discovery |
| Fedora | `wine`, `7zip`, `binutils`, `curl`, `python3`, `git` | Wine meta-package with 32-bit support; `7z`; `objdump`; download; checks and discovery |

On Debian/Ubuntu, enable the 32-bit architecture first if it is not already
enabled: `sudo dpkg --add-architecture i386`.

Arch/Bazzite must have `[multilib]` enabled in `/etc/pacman.conf` when Wine's
32-bit dependencies are not already available; the package name remains `wine`.
Current Fedora's `wine` meta-package pulls `wine-core(x86-32)` and
`wine-core(x86-64)`. On older Fedora releases that split Wine by architecture,
use `wine.i686` and `wine.x86_64` instead. The preflight must still prove that a
32-bit Windows executable runs. The setup also uses the base `coreutils` tools
`sha1sum`, `mkdir`, and `rm`.

Run this from the repository root before downloading anything:

```sh
for command in sh git wine winepath wineboot 7z objdump curl sha1sum python3 mkdir rm; do
    if command -v "$command" >/dev/null 2>&1; then
        printf 'PASS %s\n' "$command"
    else
        printf 'MISSING %s\n' "$command"
    fi
done
```

`python3` is needed for the preparation helper and repository checkers, not for
the compiler itself. `curl` is needed only when the ISO is not already cached;
`sha1sum` verifies both downloaded and cached images.

## Project-local setup

Set all paths explicitly for every Wine invocation, including compiler drivers;
do not let Wine use the default `~/.wine` prefix.

```sh
REPO=$PWD
TOOLCHAIN="$REPO/../.toolchain/snowve"
export WINEPREFIX="$TOOLCHAIN/wineprefix"
export WINEARCH=win64
export DISPLAY=
export WAYLAND_DISPLAY=
export WINEDEBUG=-all
export XDG_DATA_HOME="$TOOLCHAIN/xdg-data"
export XDG_CONFIG_HOME="$TOOLCHAIN/xdg-config"
export XDG_CACHE_HOME="$TOOLCHAIN/xdg-cache"
mkdir -p "$TOOLCHAIN"
wineboot --init

curl -L --fail --retry 3 --retry-delay 10 \
    -o "$TOOLCHAIN/VS2008-Express-w-SP1.ISO" \
    https://archive.org/download/vs-2008-express-w-sp-1/VS2008-Express-w-SP1.ISO
printf '%s  %s\n' \
    da6ee2ffa7831efe78f07f07ed82f3f81e55ac4c \
    "$TOOLCHAIN/VS2008-Express-w-SP1.ISO" | sha1sum -c -
7z x -y -o"$TOOLCHAIN/vs2008" "$TOOLCHAIN/VS2008-Express-w-SP1.ISO"
```

The XDG overrides also keep Wine's desktop-entry, icon, and MIME-cache writes
inside the toolchain instead of `~/.local/share`.

This host's Wine uses WoW64 mode, so `WINEARCH=win32` is rejected and `win64` is
used for the prefix. The VC9 compiler remains a 32-bit Windows executable; the
build must test that executable rather than infer support from `wine --version`.

The bootstrapper's `setup.exe /q` route fails under Wine. Extract its
self-extracting payload and install the main MSI with the adjacent cabinet;
this is the verified route and installs the complete compiler and SDK feature
set:

```sh
7z x -y -o"$TOOLCHAIN/ixpvc" "$TOOLCHAIN/vs2008/VCExpress/Ixpvc.exe"
MSI_WIN=$(winepath -w "$TOOLCHAIN/ixpvc/vs_setup.msi")
ADDLOCAL='Graphical_IDE_11130_x86_enu,FT_Graphical_IDE_ATL_x86,FT_Graphical_IDE_CRT_x86,FT_Graphical_IDE_MFC_x86,VC_EXP_enu_x86_net_SETUP,Servicing_Key,KB947540,KB948127,KB947789,KB945282,KB946040,KB946308,SP1_Intellisense____enu,Command_Line_Tools_11126_x86_enu,FT_Command_Line_Tools_CRT_x86,FT_Command_Line_Tools_DebugCRT_x86,CRT_Express_SKU_11127_x86_enu,CRT2_Static_Libraries_52_x86_enu,VCpp_Tools_Express_SKU_11128_x86_enu,Error_Lookup_70_x86_enu,VC_Express_PID_regkey_12217_x86_enu,dte90a_x86'
wine msiexec /i "$MSI_WIN" /qn \
    'VSEXTUI=1' 'REBOOT=ReallySuppress' 'ALLUSERS=1' 'REINSTALLMODE=omus' \
    "ADDLOCAL=$ADDLOCAL"
```

## Case-sensitive include shim

The source and vendored headers have case-mismatched includes: 12 `Fireworks/`
paths against the real `FireWorks/` directory, the Lua `FLua/Include` paths
against `Flua/include`, and `FUnDefNew.h`, `ICvDllUserInterface.h`,
`CvDLLDatabaseUtility.h`, and `CvDllLeaderHeadInfo.h`. The helper also emits
both casings of `MMSystem.h` and `DbgHelp.h` so either SDK layout works.

Do not commit a `Fireworks` symlink: it collides with `FireWorks` on Windows
checkouts. `scripts/prepare-linux-build.py` creates an external shim of guarded
wrapper headers. Each wrapper includes its real file by absolute `Z:` path;
this avoids MSVC `#pragma once` treating symlink and hard-link aliases as
distinct files. The shim is build scratch, not a source change.

## Build and acceptance

After VC9 is installed in that prefix, run the build entry point from the
repository root:

```sh
scripts/build-dll-linux.sh
```

The script prepares the shim and a temporary `.linux.vcproj`, sets `INCLUDE`
and `LIB`, and invokes the native project with configuration `Mod|Win32`; do not
use the v120 `.vcxproj`. Wine 11.23 crashes in the SDK `mt.exe` during manifest
embedding, so the temporary project disables `GenerateManifest` and
`EmbedManifest`. The script removes that temporary project on exit; the tracked
`.vcproj` is unchanged. The expected output is
`CvGameCoreDLL_Expansion2/BuildOutput/VS2008_ModWin32/`.

Check the resulting DLL with `objdump -p`. `objdump` indents `DLL Name:` with a
tab, so the import parser must accept whitespace and must assert a non-empty
parse. Against the committed reference DLL, acceptance is shape rather than
bytes: PE32/i386, exactly 11 imported DLLs, and the `DllGetGameContext` export.
The linker timestamp makes byte-for-byte equality inappropriate.

Verified on this host: the reusable script completed a full rebuild with zero
errors and 28 linker warnings. The DLL passed the shape check above. An in-game
check of a variant that uses the DLL remains mandatory and has not been run.
