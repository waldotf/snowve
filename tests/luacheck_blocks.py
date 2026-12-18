#!/usr/bin/env python3
"""Structural block checker for Lua 5.1 sources.

Not a full parser -- it does exactly one job precisely: strip comments and every
string form (including [[long]] / [==[level]==] brackets), then walk the keyword
stream maintaining the real block stack, so `function/if/for/while/do/repeat`
are matched against `end`/`until` the way Lua actually pairs them.

Written because the Civ5 modding environment has no Lua interpreter available
and a naive "count `end` vs count `if`" heuristic gives false alarms on this
codebase (table constructors closing with `end)`, `elseif`, `for ... do`).

Exit code 0 = balanced, 1 = mismatch (with the offending line reported).
"""
import re, sys

# Matched at an offset: re.match on src[i:] copied the rest of the file for every character
LONG_OPEN = re.compile(r"\[(=*)\[")
LONG_COMMENT_OPEN = re.compile(r"--\[(=*)\[")
KW = re.compile(r"\b(function|if|then|elseif|else|for|while|do|repeat|until|end|return)\b")

def strip(src):
    """Blank out comments and strings, preserving newlines so lines still line up."""
    out = []; i = 0; n = len(src)
    def keep_nl(s): return re.sub(r"[^\n]", " ", s)
    while i < n:
        c = src[i]
        # long bracket [[ ]] or [==[ ]==]  (string or, when after --, comment)
        m = LONG_OPEN.match(src, i)
        if m:
            lvl = m.group(1); close = "]" + lvl + "]"
            j = src.find(close, i + len(m.group(0)))
            j = n if j == -1 else j + len(close)
            out.append(keep_nl(src[i:j])); i = j; continue
        if src.startswith("--", i):
            m2 = LONG_COMMENT_OPEN.match(src, i)
            if m2:
                lvl = m2.group(1); close = "]" + lvl + "]"
                j = src.find(close, i + len(m2.group(0)))
                j = n if j == -1 else j + len(close)
                out.append(keep_nl(src[i:j])); i = j; continue
            j = src.find("\n", i); j = n if j == -1 else j
            out.append(keep_nl(src[i:j])); i = j; continue
        if c in "\"'":
            j = i + 1
            while j < n:
                if src[j] == "\\": j += 2; continue
                if src[j] == c: j += 1; break
                if src[j] == "\n": break
                j += 1
            out.append(keep_nl(src[i:j])); i = j; continue
        out.append(c); i += 1
    return "".join(out)

def check(path):
    src = open(path, "rb").read().decode("utf-8", errors="replace")
    s = strip(src)
    line_of = lambda pos: s.count("\n", 0, pos) + 1
    stack = []          # (kind, line)
    pending_do = 0      # a `for`/`while` header is open; its `do` is not a new block
    for m in KW.finditer(s):
        w, pos = m.group(1), m.start()
        ln = line_of(pos)
        if w == "function":
            stack.append(("function", ln))
        elif w == "if":
            stack.append(("if", ln))
        elif w in ("for", "while"):
            stack.append((w, ln)); pending_do += 1
        elif w == "do":
            if pending_do: pending_do -= 1      # belongs to the for/while above
            else: stack.append(("do", ln))
        elif w == "repeat":
            stack.append(("repeat", ln))
        elif w == "until":
            if not stack or stack[-1][0] != "repeat":
                return "line %d: `until` with no matching `repeat`" % ln
            stack.pop()
        elif w == "end":
            if not stack:
                return "line %d: `end` with no open block" % ln
            if stack[-1][0] == "repeat":
                return "line %d: `end` closing a `repeat` (needs `until`)" % ln
            stack.pop()
    if stack:
        k, ln = stack[-1]
        return "unclosed `%s` opened at line %d (%d block(s) still open)" % (k, ln, len(stack))
    return None

if __name__ == "__main__":
    rc = 0
    for p in sys.argv[1:]:
        err = check(p)
        if err:
            print("FAIL %s: %s" % (p, err)); rc = 1
        else:
            print("ok   %s" % p)
    sys.exit(rc)
