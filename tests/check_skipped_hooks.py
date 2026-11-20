#!/usr/bin/env python3
"""
Fails if any Lua script listens to a GameEvent that the DLL skips.

_Defines.h's SNOWVE_SKIP_UNLISTENED_LUA_HOOKS compiles out a handful of GameEvent calls on hot paths,
because every GameEvent call releases the game core lock whether or not anything listens. That is only
safe while nothing listens: a listener added later would silently never run. This script collects the
skipped event names straight from the guarded blocks in the DLL source (so there is no second list to
keep in sync) and then looks for GameEvents.<Name> in every .lua file in the repo.

    python3 tests/check_skipped_hooks.py
    python3 tests/check_skipped_hooks.py --self-test

Exit code 0 = no conflicts (or the flag is off), 1 = a script listens to a skipped event.
"""
import os
import re
import shutil
import sys
import tempfile

FLAG = "SNOWVE_SKIP_UNLISTENED_LUA_HOOKS"
DLL_DIR = "CvGameCoreDLL_Expansion2"
TABLE_BEGIN = "SKIPPED_LUA_HOOKS_BEGIN"
TABLE_END = "SKIPPED_LUA_HOOKS_END"
TABLE_RE = re.compile(r'\s*"(\w+)",')
CALL_RE = re.compile(r'LuaSupport::Call(?:Hook|TestAll|TestAny)\s*\(\s*\w+\s*,\s*"(\w+)"')


def flag_enabled(root):
    with open(os.path.join(root, DLL_DIR, "_Defines.h"), encoding="utf-8", errors="replace") as f:
        return any(line.strip() == "#define " + FLAG for line in f)


def skipped_events(root):
    """Event names called inside #ifndef FLAG ... #endif blocks, tracking nested #if depth."""
    names = {}
    for dirpath, _, files in os.walk(os.path.join(root, DLL_DIR)):
        for fn in sorted(files):
            if not fn.endswith((".cpp", ".h")):
                continue
            path = os.path.join(dirpath, fn)
            depth = 0
            with open(path, encoding="utf-8", errors="replace") as f:
                for lineno, line in enumerate(f, 1):
                    s = line.strip()
                    if depth == 0:
                        if s.startswith("#ifndef") and FLAG in s:
                            depth = 1
                        continue
                    if s.startswith("#if"):
                        depth += 1
                    elif s.startswith("#endif"):
                        depth -= 1
                    else:
                        for m in CALL_RE.finditer(line):
                            names.setdefault(m.group(1), "%s:%d" % (os.path.relpath(path, root), lineno))
    # Plus the name table LuaSupport checks at run time (CvLuaSupport.cpp), between these markers.
    for dirpath, _, files in os.walk(os.path.join(root, DLL_DIR)):
        for fn in sorted(files):
            if not fn.endswith((".cpp", ".h")):
                continue
            path = os.path.join(dirpath, fn)
            inside = False
            with open(path, encoding="utf-8", errors="replace") as f:
                for lineno, line in enumerate(f, 1):
                    if TABLE_BEGIN in line:
                        inside = True
                    elif TABLE_END in line:
                        inside = False
                    elif inside:
                        m = TABLE_RE.match(line)
                        if m:
                            names.setdefault(m.group(1), "%s:%d" % (os.path.relpath(path, root), lineno))
    return names


def listeners(root, names):
    """(path, line, name) for every GameEvents.<name> / GameEvents["<name>"] outside a -- comment."""
    alt = "|".join(re.escape(n) for n in names)
    listen_re = re.compile(r'GameEvents\s*(?:\.\s*(%s)\b|\[\s*["\'](%s)["\']\s*\])' % (alt, alt))
    found = []
    for dirpath, dirnames, files in os.walk(root):
        dirnames[:] = [d for d in dirnames if d != ".git"]
        for fn in sorted(files):
            if not fn.lower().endswith(".lua"):
                continue
            path = os.path.join(dirpath, fn)
            with open(path, encoding="utf-8", errors="replace") as f:
                for lineno, line in enumerate(f, 1):
                    m = listen_re.search(line.split("--", 1)[0])
                    if m:
                        found.append((os.path.relpath(path, root), lineno, m.group(1) or m.group(2)))
    return found


def check(root, out=sys.stdout):
    if not flag_enabled(root):
        out.write("%s is not defined; nothing is skipped.\n" % FLAG)
        return 0
    names = skipped_events(root)
    if not names:
        out.write("error: %s is defined but no guarded GameEvent calls were found -- has the source moved?\n" % FLAG)
        return 1
    out.write("Skipped GameEvents: %s\n" % ", ".join(sorted(names)))
    problems = listeners(root, names)
    if not problems:
        out.write("OK: no script listens to them.\n")
        return 0
    for path, lineno, name in problems:
        out.write("FAIL %s:%d: listens to GameEvents.%s, which the DLL never raises while %s is defined "
                  "(skipped at %s)\n" % (path, lineno, name, FLAG, names[name]))
    out.write("Remove that event's #ifndef %s guard (or its s_aszUnlistenedLuaHooks entry in CvLuaSupport.cpp) "
              "in the DLL before adding the listener.\n" % FLAG)
    return 1


def self_test():
    """Each check must be seen to fire: build a tiny fake repo and assert on the results."""
    tmp = tempfile.mkdtemp()
    try:
        def write(rel, text):
            path = os.path.join(tmp, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w") as f:
                f.write(text)

        write(DLL_DIR + "/_Defines.h", "#define %s\n" % FLAG)
        write(DLL_DIR + "/A.cpp",
              '#ifndef %s\n'
              'LuaSupport::CallTestAll(pkScriptSystem, "Skipped", args.get(), b);\n'
              '#ifdef OTHER\n#endif\n'
              'LuaSupport::CallHook(pkScriptSystem, "AlsoSkipped", args.get(), b);\n'
              '#endif\n'
              'LuaSupport::CallHook(pkScriptSystem, "NotSkipped", args.get(), b);\n' % FLAG)
        assert sorted(skipped_events(tmp)) == ["AlsoSkipped", "Skipped"], skipped_events(tmp)
        write(DLL_DIR + "/B.cpp",
              'static const char* const t[] = {\n\t// %s\n\t"Tabled",\n\t// %s\n};\n'
              '"NotTabled",\n' % (TABLE_BEGIN, TABLE_END))
        assert sorted(skipped_events(tmp)) == ["AlsoSkipped", "Skipped", "Tabled"], skipped_events(tmp)

        write("ok.lua", "GameEvents.NotSkipped.Add(f)\n-- GameEvents.Skipped.Add(f)\n"
                        "GameEvents.SkippedToo.Add(f)\n")
        assert listeners(tmp, skipped_events(tmp)) == [], "false positive"
        assert check(tmp, open(os.devnull, "w")) == 0

        write("bad.lua", 'GameEvents.Skipped.Add(f)\nGameEvents["AlsoSkipped"].Add(f)\nGameEvents.Tabled.Add(f)\n')
        got = [(p, n) for p, _, n in listeners(tmp, skipped_events(tmp))]
        assert got == [("bad.lua", "Skipped"), ("bad.lua", "AlsoSkipped"), ("bad.lua", "Tabled")], got
        assert check(tmp, open(os.devnull, "w")) == 1

        write(DLL_DIR + "/_Defines.h", "//#define %s\n" % FLAG)
        assert check(tmp, open(os.devnull, "w")) == 0, "flag off must pass"
    finally:
        shutil.rmtree(tmp)
    print("self-test passed")
    return 0


if __name__ == "__main__":
    if "--self-test" in sys.argv[1:]:
        sys.exit(self_test())
    sys.exit(check(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
