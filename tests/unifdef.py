#!/usr/bin/env python3
"""Resolve this DLL's feature-flag #ifdefs in place, like unifdef(1).

    python3 tests/unifdef.py [--keep NAME|PREFIX*]... [--dry-run] <files>
    python3 tests/unifdef.py --self-test

Most of CvGameCoreDLL_Expansion2 is wrapped in AUI_/NQM_/... #ifdefs, and most
of those flags are #define'd inside a /* */ block in _Defines.h, so they are off.
This rewrites each file the way the compiler sees it for those flags: a branch
that cannot compile is deleted, a branch that always compiles loses its
#if/#else/#endif lines, and the directives of every other branch are kept.

Only feature flags are judged: names the defines files #define (live or inside
a /* */ block) and lint_cpp.py's KNOWN_OFF_FLAGS. Anything else -- _DEBUG,
WIN32, FINAL_RELEASE, include guards, `#if PATH_CITY_WEIGHT != 0` -- is left
exactly as it is, as is every flag named with --keep (a trailing * makes it a
prefix). A condition that mixes a judged flag with an unjudged name is also left
as it is and reported, so nothing that depends on the build configuration is
ever resolved.

Lines are removed or kept whole and their bytes (CRLF, tabs) are never touched,
so the result can be checked with `cl /P` before vs after: the token stream must
be identical apart from __LINE__ values.
"""

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lint_cpp  # noqa: E402

_DIRECTIVE_RE = re.compile(r"#\s*(ifdef|ifndef|if|elif|else|endif)\b(.*)")


class Judge(object):
    """True/False for a flag this tool may resolve, None for one it must not."""

    def __init__(self, live, known, keep=()):
        self.live, self.known = live, known
        self.keep_names = set(k for k in keep if not k.endswith("*"))
        self.keep_prefixes = tuple(k[:-1] for k in keep if k.endswith("*"))

    def __call__(self, name):
        if name in self.keep_names or name.startswith(self.keep_prefixes):
            return None
        # every name the defines files #define, prefixed or not
        # (ENHANCED_GRAPHS, TURN_TIMER_PAUSE_BUTTON, ...), is a feature flag
        if name in self.live:
            return True
        if name in self.known or name in lint_cpp.KNOWN_OFF_FLAGS:
            return False
        return None  # build config, include guard, or an unknown project flag
                     # (lint_cpp.py reports those); left alone


def _mentions_judged(expr, judge):
    return any(judge(m.group(1) or m.group(2)) is not None
               for m in lint_cpp._DEFINED_RE.finditer(expr))


def unifdef(text, judge):
    """Return (new_text, stats). `text` is the raw file; line endings are kept.

    stats: {"removed": lines dropped, "resolved": directives dropped,
            "unresolved": [(line, directive)] that mention a judged flag but
            were left alone because they also depend on something else}.
    """
    raw = text.splitlines(True)
    # comment- and string-stripped copy with the same lines, to find directives
    # the way the compiler does (an #ifdef inside /* */ is not one)
    code = lint_cpp.strip_code(text).split("\n")
    out = []
    stats = {"removed": 0, "resolved": 0, "unresolved": []}

    # One frame per open #if group:
    #   dead_parent -- the whole group sits in a deleted branch
    #   taken       -- a branch that always compiles has been seen; the rest go
    #   emitted     -- a directive for this group has been written out
    #   live        -- lines of the current branch are kept
    stack = []

    def parent_live():
        return not stack or (stack[-1]["live"] and not stack[-1]["dead_parent"])

    def emit_directive(line, keyword=None, new_keyword=None):
        if keyword and new_keyword != keyword:
            line = re.sub(r"#(\s*)" + keyword + r"\b", r"#\g<1>" + new_keyword, line, count=1)
        out.append(line)

    for idx, line in enumerate(raw):
        st = code[idx].strip() if idx < len(code) else ""
        m = _DIRECTIVE_RE.match(st)
        if not m:
            if parent_live():
                out.append(line)
            else:
                stats["removed"] += 1
            continue

        kw, rest = m.group(1), m.group(2).strip()
        if kw in ("ifdef", "ifndef", "if"):
            live_here = parent_live()
            if kw == "if":
                v = lint_cpp.eval_condition(rest, judge)
                if v is None and _mentions_judged(rest, judge):
                    stats["unresolved"].append((idx + 1, st))
            else:
                v = judge(rest.split()[0]) if rest else None
                if kw == "ifndef" and v is not None:
                    v = not v
            frame = {"dead_parent": not live_here, "taken": False,
                     "emitted": False, "live": False}
            stack.append(frame)
            if frame["dead_parent"]:
                stats["removed"] += 1
                continue
            if v is None:
                emit_directive(line)
                frame["emitted"] = frame["live"] = True
            else:
                stats["resolved"] += 1
                stats["removed"] += 1
                frame["live"] = frame["taken"] = v
            continue

        if not stack:  # stray #else/#endif; leave it for the compiler to complain
            out.append(line)
            continue
        frame = stack[-1]
        if frame["dead_parent"]:
            stats["removed"] += 1
            if kw == "endif":
                stack.pop()
            continue

        if kw == "elif":
            v = lint_cpp.eval_condition(rest, judge)
            if v is None and _mentions_judged(rest, judge):
                stats["unresolved"].append((idx + 1, st))
            if frame["taken"] or v is False:
                frame["live"] = False
                stats["removed"] += 1
                if v is not None or frame["taken"]:
                    stats["resolved"] += 1
            elif v is True:
                frame["taken"] = frame["live"] = True
                if frame["emitted"]:
                    emit_directive(line.split("#")[0] + "#else" + _line_end(line))
                else:
                    stats["removed"] += 1
                stats["resolved"] += 1
            else:
                emit_directive(line, "elif", "elif" if frame["emitted"] else "if")
                frame["emitted"] = frame["live"] = True
        elif kw == "else":
            if frame["taken"]:
                frame["live"] = False
                stats["removed"] += 1
            elif frame["emitted"]:
                emit_directive(line)
                frame["live"] = True
            else:
                frame["live"] = True
                stats["removed"] += 1
        else:  # endif
            if frame["emitted"]:
                emit_directive(line)
            else:
                stats["removed"] += 1
            stack.pop()

    return "".join(out), stats


def _line_end(line):
    return line[len(line.rstrip("\r\n")):]


def load_judge(keep):
    live, known = lint_cpp.read_defines(lint_cpp.REPO_ROOT)
    return Judge(live, known, keep)


def self_test():
    judge = Judge(live={"AUI_ON", "ENHANCED_GRAPHS"}, known={"AUI_ON", "AUI_OFF", "ENHANCED_GRAPHS"},
                  keep=["SNOWVE_*"])
    cases = [
        ("plain on", "a\n#ifdef AUI_ON\nb\n#else\nc\n#endif\nd\n", "a\nb\nd\n"),
        ("plain off", "a\n#ifdef AUI_OFF\nb\n#else\nc\n#endif\nd\n", "a\nc\nd\n"),
        ("ifndef", "#ifndef AUI_OFF\nb\n#endif\n", "b\n"),
        ("unknown kept", "#ifdef _DEBUG\nb\n#endif\n", "#ifdef _DEBUG\nb\n#endif\n"),
        ("unknown project flag kept", "#ifdef AUI_TYPO\nb\n#endif\n", "#ifdef AUI_TYPO\nb\n#endif\n"),
        ("unprefixed known flag", "#ifdef ENHANCED_GRAPHS\nb\n#endif\n", "b\n"),
        ("keep prefix", "#ifdef SNOWVE_X\nb\n#endif\n", "#ifdef SNOWVE_X\nb\n#endif\n"),
        ("nested in dead", "#ifdef AUI_OFF\n#ifdef _DEBUG\nx\n#endif\n#endif\ny\n", "y\n"),
        ("unknown inside live", "#ifdef AUI_ON\n#ifdef _DEBUG\nx\n#endif\n#endif\n",
         "#ifdef _DEBUG\nx\n#endif\n"),
        ("elif true after off", "#ifdef AUI_OFF\na\n#elif defined(AUI_ON)\nb\n#else\nc\n#endif\n", "b\n"),
        ("elif after kept", "#ifdef _DEBUG\na\n#elif defined(AUI_ON)\nb\n#else\nc\n#endif\n",
         "#ifdef _DEBUG\na\n#else\nb\n#endif\n"),
        ("kept elif becomes if", "#ifdef AUI_OFF\na\n#elif defined(_DEBUG)\nb\n#else\nc\n#endif\n",
         "#if defined(_DEBUG)\nb\n#else\nc\n#endif\n"),
        ("or/and", "#if defined(AUI_OFF) || defined(AUI_ON)\na\n#endif\n#if defined(AUI_OFF) && defined(_DEBUG)\nb\n#endif\n",
         "a\n"),
        ("mixed unresolved", "#if defined(AUI_ON) && defined(_DEBUG)\na\n#endif\n",
         "#if defined(AUI_ON) && defined(_DEBUG)\na\n#endif\n"),
        ("commented directive", "/*\n#ifdef AUI_OFF\n*/\nx\n", "/*\n#ifdef AUI_OFF\n*/\nx\n"),
        ("crlf kept", "a\r\n#ifdef AUI_ON\r\n\tb\r\n#endif // AUI_ON\r\n", "a\r\n\tb\r\n"),
        ("trailing comment", "#ifdef AUI_OFF // why\nb\n#endif\n", ""),
    ]
    bad = 0
    for name, src, want in cases:
        got, stats = unifdef(src, judge)
        if got != want:
            bad += 1
            print("FAIL %s:\n  want %r\n  got  %r" % (name, want, got))
    _, stats = unifdef(dict((c[0], c[1]) for c in cases)["mixed unresolved"], judge)
    if len(stats["unresolved"]) != 1:
        bad += 1
        print("FAIL mixed condition not reported as unresolved")
    print("%d/%d self-tests passed" % (len(cases) + 1 - bad, len(cases) + 1))
    return 1 if bad else 0


def main(argv):
    if "--self-test" in argv:
        return self_test()
    keep, files, dry = [], [], False
    it = iter(argv)
    for a in it:
        if a == "--keep":
            keep.append(next(it))
        elif a == "--dry-run":
            dry = True
        else:
            files.append(a)
    if not files:
        print(__doc__)
        return 2
    judge = load_judge(keep)
    for path in files:
        data = open(path, "rb").read()
        text = data.decode("latin-1")  # byte-exact round trip, whatever the encoding
        new, stats = unifdef(text, judge)
        print("%s: %d directives resolved, %d lines removed" %
              (path, stats["resolved"], stats["removed"]))
        for line, d in stats["unresolved"]:
            print("  left as is (mixed condition) line %d: %s" % (line, d))
        if not dry and new != text:
            open(path, "wb").write(new.encode("latin-1"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
