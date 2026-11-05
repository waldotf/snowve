#!/usr/bin/env python3
"""Print the Snowve patch fingerprint of a mod folder, as the lobby patch check sees it.

Usage: python3 scripts/patch-fingerprint.py [folder]   (default: this checkout)
       add --files to list every hashed file with its hash

Mirrors GetSnowvePatchFingerprint in CvGameCoreDLL_Expansion2/CvDllDatabaseUtility.cpp, which
the game runs on the folder its DLL was loaded from and writes into the SNOWVE_PATCH_FINGERPRINT,
SNOWVE_PATCH_FILES and SNOWVE_PATCH_PARTS defines (UI/SnowvePatchCheck.lua compares them in the
staging room). Keep the two in step: same files, same order, same bytes hashed.
  - files: .xml .lua .sql (CR bytes dropped) and .dll (raw), anywhere under the folder, except
    names starting with '.', junctions/symlinks, and the top-level folders in SKIPPED_TOP_DIRS
  - paths lowercased, '\\'-separated, sorted; FNV-1a 64 over (utf-8 path, NUL, 8-byte LE file hash)
  - parts: the same per top-level folder ("root" for files beside the DLL), low 24 bits in hex
"""
import os
import sys

FNV_OFFSET = 14695981039346656037
FNV_PRIME = 1099511628211
MASK = (1 << 64) - 1
SKIPPED_TOP_DIRS = {"cvgamecoredll_expansion2", "tests", "docs", "ci", "scripts"}


def fnv(h, data):
    for c in data:
        h = ((h ^ c) * FNV_PRIME) & MASK
    return h


def kind(name):
    ext = os.path.splitext(name)[1]
    if ext in (".xml", ".lua", ".sql"):
        return 1
    if ext == ".dll":
        return 2
    return 0


def collect(root, rel, out):
    for entry in os.scandir(os.path.join(root, *rel.split("\\")) if rel else root):
        name = entry.name.lower()
        if not name or name.startswith("."):
            continue
        if entry.is_dir(follow_symlinks=False):
            if entry.is_symlink():
                continue
            if not rel and name in SKIPPED_TOP_DIRS:
                continue
            collect(root, (rel + "\\" if rel else "") + entry.name, out)
        elif kind(name):
            out.append(((rel + "\\" if rel else "") + entry.name))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    root = args[0] if args else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    files = []
    collect(root, "", files)
    keyed = sorted((f.lower(), f) for f in files)   # the DLL sorts the lowercased paths
    h_all = FNV_OFFSET
    parts = {}
    listing = []
    for low, real in keyed:
        data = open(os.path.join(root, *real.split("\\")), "rb").read()
        if kind(low) == 1:
            data = data.replace(b"\r", b"")
        h_file = fnv(FNV_OFFSET, data)
        path = low.encode("utf-8") + b"\0"
        le = h_file.to_bytes(8, "little")
        h_all = fnv(fnv(h_all, path), le)
        group = low.split("\\", 1)[0] if "\\" in low else "root"
        parts[group] = fnv(fnv(parts.get(group, FNV_OFFSET), path), le)
        listing.append((low, h_file))
    print("SNOWVE_PATCH_FINGERPRINT %016x" % h_all)
    print("SNOWVE_PATCH_FILES       %d" % len(keyed))
    print("SNOWVE_PATCH_PARTS       %s" % ";".join("%s=%06x" % (g, parts[g] & 0xFFFFFF) for g in sorted(parts)))
    if "--files" in sys.argv:
        for low, h in listing:
            print("%016x  %s" % (h, low))


if __name__ == "__main__":
    main()
