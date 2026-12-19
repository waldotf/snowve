#!/usr/bin/env python3
"""Prepare external case aliases and a no-manifest VC9 project copy."""

import hashlib
import os
from pathlib import Path
import shutil
import sys


def windows_path(path):
    return "Z:" + os.path.abspath(path).replace("/", "\\")


def write_wrapper(destination, target):
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.is_symlink():
        destination.unlink()
    if not target.is_file():
        raise SystemExit(f"missing shim target: {target}")
    guard = "SNOWVE_SHIM_" + hashlib.sha1(
        os.path.abspath(destination).encode()
    ).hexdigest().upper()
    with destination.open("w", encoding="utf-8", newline="\n") as stream:
        stream.write(
            f"#ifndef {guard}\n#define {guard}\n"
            f"#include \"{windows_path(target)}\"\n#endif\n"
        )


def directory_alias(link, target):
    link.symlink_to(target, target_is_directory=True)


def find_header(directories, names):
    for directory in directories:
        for name in names:
            candidate = directory / name
            if candidate.is_file():
                return candidate
    raise SystemExit(f"cannot find any of {', '.join(names)} in {directories}")


def main():
    if len(sys.argv) != 5:
        raise SystemExit(
            "usage: prepare-linux-build.py REPO TOOLCHAIN SDK_INCLUDE VC_INCLUDE"
        )
    repo, toolchain, sdk_include, vc_include = map(Path, sys.argv[1:])
    source = repo / "CvGameCoreDLL_Expansion2" / "FirePlace" / "include"
    shim = toolchain / "include-shim"
    if shim.is_symlink():
        shim.unlink()
    elif shim.exists():
        shutil.rmtree(shim)
    shim.mkdir(parents=True)

    for target in source.rglob("*"):
        if target.is_file():
            write_wrapper(shim / target.relative_to(source), target)

    directory_alias(shim / "Fireworks", shim / "FireWorks")
    directory_alias(shim / "FireWorks" / "FLua", shim / "FireWorks" / "Flua")
    directory_alias(
        shim / "FireWorks" / "Flua" / "Include",
        shim / "FireWorks" / "Flua" / "include",
    )
    directory_alias(shim / "FLua", shim / "FireWorks" / "Flua")

    aliases = {
        "FUnDefNew.h": source / "FireWorks" / "FUndefNew.h",
        "ICvDllUserInterface.h": repo
        / "CvGameCoreDLL_Expansion2"
        / "CvGameCoreDLLUtil"
        / "include"
        / "ICvDLLUserInterface.h",
        "CvDLLDatabaseUtility.h": repo
        / "CvGameCoreDLL_Expansion2"
        / "CvDllDatabaseUtility.h",
        "CvDllLeaderHeadInfo.h": repo
        / "CvGameCoreDLL_Expansion2"
        / "CvDllLeaderheadInfo.h",
    }
    for alias, target in aliases.items():
        write_wrapper(shim / alias, target)

    for header, alias in (("mmsystem.h", "MMSystem.h"), ("dbghelp.h", "DbgHelp.h")):
        target = find_header((sdk_include, vc_include), (header, alias))
        write_wrapper(shim / header, target)
        write_wrapper(shim / alias, target)

    project = (
        repo
        / "CvGameCoreDLL_Expansion2"
        / "CvGameCoreDLL_Expansion2.vcproj"
    )
    linux_project = project.with_name("CvGameCoreDLL_Expansion2.linux.vcproj")
    text = project.read_text(encoding="utf-8")
    linker = 'Name="VCLinkerTool"\n'
    manifest = 'Name="VCManifestTool"\n'
    if linker not in text or manifest not in text:
        raise SystemExit(f"unexpected project format: {project}")
    text = text.replace(linker, linker + '\t\t\t\tGenerateManifest="false"\n', 1)
    text = text.replace(manifest, manifest + '\t\t\t\tEmbedManifest="false"\n', 1)
    with linux_project.open("w", encoding="utf-8", newline="") as stream:
        stream.write(text)
    print(f"prepared {shim}")
    print(f"prepared {linux_project}")


if __name__ == "__main__":
    main()
