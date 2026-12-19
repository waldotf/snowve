#!/bin/sh
# Build the native VC9 project after installing VC9 in the project-local Wine prefix.
set -eu

repo=$(git rev-parse --show-toplevel)
toolchain=${TOOLCHAIN:-"$repo/../.toolchain/snowve"}
export WINEPREFIX="$toolchain/wineprefix"
export WINEARCH=${WINEARCH:-win64}
export DISPLAY=
export WAYLAND_DISPLAY=
export WINEDEBUG=-all
export XDG_DATA_HOME="$toolchain/xdg-data"
export XDG_CONFIG_HOME="$toolchain/xdg-config"
export XDG_CACHE_HOME="$toolchain/xdg-cache"

for command in wine winepath python3; do
	command -v "$command" >/dev/null 2>&1 || {
		echo "build-dll-linux: missing $command" >&2
		exit 1
	}
done

vcbuild=${VCBUILD:-"$WINEPREFIX/drive_c/Program Files (x86)/Microsoft Visual Studio 9.0/VC/vcpackages/vcbuild.exe"}
if [ ! -f "$vcbuild" ]; then
	echo "build-dll-linux: VC9 vcbuild.exe not found at $vcbuild" >&2
	echo "build-dll-linux: install VC9 in $WINEPREFIX first" >&2
	exit 1
fi

sdk_include=${SDK_INCLUDE:-"$WINEPREFIX/drive_c/Program Files/Microsoft SDKs/Windows/v6.0A/Include"}
vc_include=${VC_INCLUDE:-"$WINEPREFIX/drive_c/Program Files (x86)/Microsoft Visual Studio 9.0/VC/include"}
vc_lib=${VC_LIB:-"$WINEPREFIX/drive_c/Program Files (x86)/Microsoft Visual Studio 9.0/VC/lib"}
sdk_lib=${SDK_LIB:-"$WINEPREFIX/drive_c/Program Files/Microsoft SDKs/Windows/v6.0A/Lib"}
shim="$toolchain/include-shim"
linux_project="$repo/CvGameCoreDLL_Expansion2/CvGameCoreDLL_Expansion2.linux.vcproj"
trap 'rm -f "$linux_project"' EXIT

python3 "$repo/scripts/prepare-linux-build.py" \
	"$repo" "$toolchain" "$sdk_include" "$vc_include"

shim_win=$(winepath -w "$shim")
vc_include_win=$(winepath -w "$vc_include")
sdk_include_win=$(winepath -w "$sdk_include")
vc_lib_win=$(winepath -w "$vc_lib")
sdk_lib_win=$(winepath -w "$sdk_lib")
project_win=$(winepath -w "$linux_project")
INCLUDE="$shim_win;$vc_include_win;$sdk_include_win${INCLUDE:+;$INCLUDE}"
LIB="$vc_lib_win;$sdk_lib_win${LIB:+;$LIB}"
export INCLUDE LIB

wine "$vcbuild" /nologo /rebuild "$project_win" 'Mod|Win32'
