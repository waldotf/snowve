#!/usr/bin/env python3
"""
Fails if any Lua script listens to a GameEvent that the DLL skips.

Every GameEvent call releases the game core lock, whether or not anything listens. With
SKIRM_SKIP_UNLISTENED_LUA_HOOKS defined in _Defines.h, LuaSupport::Call* (Lua/CvLuaSupport.cpp)
answers the events in s_aszUnlistenedLuaHooks with "no listeners" before touching the lock. That is only
safe while nothing listens: a listener added later would silently never run. This script reads the
names between the SKIPPED_LUA_HOOKS_BEGIN/END markers and checks that
- they are in strcmp order (the DLL looks them up with a binary search),
- each one is still raised somewhere in the DLL (a typo would skip nothing),
- no .lua file in the repo mentions GameEvents.<Name> outside a -- comment.

Taken from megawac1/snowve (snowve-dev, tests/check_skipped_hooks.py), cut down to the name table.

    python3 tests/check_skipped_hooks.py
    python3 tests/check_skipped_hooks.py --self-test

Exit code 0 = no problems (or the flag is off), 1 = a problem was found.
"""
import os
import re
import shutil
import sys
import tempfile

FLAG = "SKIRM_SKIP_UNLISTENED_LUA_HOOKS"
DLL_DIR = os.path.join("tools", "dll", "source", "CvGameCoreDLL_Expansion2")
TABLE_BEGIN = "SKIPPED_LUA_HOOKS_BEGIN"
TABLE_END = "SKIPPED_LUA_HOOKS_END"
TABLE_RE = re.compile(r'\s*"(\w+)",')
CALL_RE = re.compile(r'LuaSupport::Call(?:Hook|TestAll|TestAny|Accumulator)\s*\(\s*\w+\s*,\s*"(\w+)"')


def dll_files(root):
    for dirpath, _, files in os.walk(os.path.join(root, DLL_DIR)):
        for fn in sorted(files):
            if fn.endswith((".cpp", ".h")):
                yield os.path.join(dirpath, fn)


def flag_enabled(root):
    with open(os.path.join(root, DLL_DIR, "_Defines.h"), encoding="utf-8", errors="replace") as f:
        return any(line.strip() == "#define " + FLAG for line in f)


def table_names(root):
    """[(name, 'path:line')] in table order."""
    names = []
    for path in dll_files(root):
        inside = False
        with open(path, encoding="latin-1") as f:
            for lineno, line in enumerate(f, 1):
                if TABLE_BEGIN in line:
                    inside = True
                elif TABLE_END in line:
                    inside = False
                elif inside:
                    m = TABLE_RE.match(line)
                    if m:
                        names.append((m.group(1), "%s:%d" % (os.path.relpath(path, root), lineno)))
    return names


def raised_events(root):
    found = set()
    for path in dll_files(root):
        with open(path, encoding="latin-1") as f:
            for m in CALL_RE.finditer(f.read()):
                found.add(m.group(1))
    return found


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
    table = table_names(root)
    if not table:
        out.write("error: %s is defined but no %s table was found -- has the source moved?\n" % (FLAG, TABLE_BEGIN))
        return 1
    rc = 0
    names = [n for n, _ in table]
    where = dict(table)
    # Python compares str by code point, which for these ASCII names is strcmp order.
    for (a, _), (b, loc) in zip(table, table[1:]):
        if not a < b:
            out.write("FAIL %s: \"%s\" comes after \"%s\"; the table must be in strcmp order without repeats\n" % (loc, b, a))
            rc = 1
    raised = raised_events(root)
    for name, loc in table:
        if name not in raised:
            out.write("FAIL %s: the DLL raises no GameEvent \"%s\" (typo, or the call was removed)\n" % (loc, name))
            rc = 1
    out.write("Skipped GameEvents: %d\n" % len(names))
    problems = listeners(root, names)
    for path, lineno, name in problems:
        out.write("FAIL %s:%d: listens to GameEvents.%s, which the DLL never raises while %s is defined "
                  "(skipped at %s)\n" % (path, lineno, name, FLAG, where[name]))
    if problems:
        out.write("Remove that event's entry from s_aszUnlistenedLuaHooks in CvLuaSupport.cpp before adding the listener.\n")
        rc = 1
    if rc == 0:
        out.write("OK: sorted, all raised by the DLL, no script listens to them.\n")
    return rc


def self_test():
    """Each check must be seen to fire: build a tiny fake repo and assert on the results."""
    tmp = tempfile.mkdtemp()
    devnull = open(os.devnull, "w")
    try:
        def write(rel, text):
            path = os.path.join(tmp, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w") as f:
                f.write(text)

        def table(*names):
            write(os.path.join(DLL_DIR, "Lua", "T.cpp"),
                  'static const char* const t[] = {\n\t// %s\n%s\t// %s\n};\n'
                  % (TABLE_BEGIN, "".join('\t"%s",\n' % n for n in names), TABLE_END))

        write(os.path.join(DLL_DIR, "_Defines.h"), "#define %s\n" % FLAG)
        write(os.path.join(DLL_DIR, "A.cpp"),
              'LuaSupport::CallHook(pkScriptSystem, "Apple", args.get(), b);\n'
              'if(LuaSupport::CallTestAll(pkScriptSystem, "CanZap", args.get(), b))\n'
              'LuaSupport::CallHook(pkScriptSystem, "Listened", args.get(), b);\n')
        table("Apple", "CanZap")
        assert [n for n, _ in table_names(tmp)] == ["Apple", "CanZap"], table_names(tmp)
        assert raised_events(tmp) == {"Apple", "CanZap", "Listened"}, raised_events(tmp)

        write("ok.lua", "GameEvents.Listened.Add(f)\n-- GameEvents.Apple.Add(f)\nGameEvents.AppleTree.Add(f)\n")
        assert listeners(tmp, ["Apple", "CanZap"]) == [], "false positive"
        assert check(tmp, devnull) == 0

        table("CanZap", "Apple")
        assert check(tmp, devnull) == 1, "unsorted table must fail"
        table("Apple", "Apple", "CanZap")
        assert check(tmp, devnull) == 1, "repeated name must fail"
        table("Apple", "Banana", "CanZap")
        assert check(tmp, devnull) == 1, "name the DLL never raises must fail"
        table("Apple", "CanZap")

        write("bad.lua", 'GameEvents.Apple.Add(f)\nGameEvents["CanZap"].Add(f)\n')
        got = [(p, n) for p, _, n in listeners(tmp, ["Apple", "CanZap"])]
        assert got == [("bad.lua", "Apple"), ("bad.lua", "CanZap")], got
        assert check(tmp, devnull) == 1
        os.remove(os.path.join(tmp, "bad.lua"))

        write(os.path.join(DLL_DIR, "_Defines.h"), "//#define %s\n" % FLAG)
        table("Zeta", "Alpha")
        assert check(tmp, devnull) == 0, "flag off must pass"
    finally:
        devnull.close()
        shutil.rmtree(tmp)
    print("self-test passed")
    return 0


if __name__ == "__main__":
    if "--self-test" in sys.argv[1:]:
        sys.exit(self_test())
    sys.exit(check(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
