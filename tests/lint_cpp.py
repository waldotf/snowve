#!/usr/bin/env python3
"""
lint_cpp.py -- static checks for the snowve Civ5 DLL (CvGameCoreDLL_Expansion2).

WHY THIS EXISTS
---------------
The DLL is an MSVC project for a Windows game; it cannot be compiled in the
environment where these edits are usually made. That means ordinary compile
errors survive all the way to whoever next opens Visual Studio, and subtler
things (a Read/Write serialization mismatch) survive even that, corrupting
saves at runtime instead.

It grew out of real incidents in this repo:
  1. `if(nVersion >= 17)` in CvPlayer::Read -- `nVersion` was declared nowhere
     in the entire source tree. The function declares `uiVersion` and uses
     `uiVersion >= N` in ten other guards. A hard compile error that sat in
     HEAD, silently meaning the DLL could not be built at all.
  2. Game Variants gated with a bare `isOption("GAMEOPTION_VARIANT_X")`
     instead of `isVariantOption(...)`, so a variant still applied in game
     after the master GAMEOPTION_GAME_VARIANTS toggle was switched off.
  3. Edits that changed brace/paren balance -- invisible in a 900KB file until
     the compiler complains about something 400 lines away.

Usage:
    python3 tests/lint_cpp.py                  # whole DLL
    python3 tests/lint_cpp.py a.cpp b.cpp      # specific files
    python3 tests/lint_cpp.py --changed        # files git reports as changed

Exit code 0 if there are no FAILs (WARNs are advisory). Non-zero on any FAIL.

Extending: add a `def check_*(files, ctx) -> list[Issue]` and register it in
CHECKS. Keep each check named after the failure it catches, and add a fixture
to self_test() proving it actually fires -- a check that never fires is worse
than no check, because it reads as coverage.
"""

import os
import re
import sys
import subprocess
from collections import namedtuple

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DLL_DIR = os.path.join(REPO_ROOT, "CvGameCoreDLL_Expansion2")

_KEYWORDS = (r"return|if|while|for|switch|case|else|sizeof|delete|new|throw|do"
             r"|and|or|not|const|static|inline|typedef|struct|class|union|namespace")

Issue = namedtuple("Issue", ["level", "file", "line", "message"])  # FAIL | WARN


# --------------------------------------------------------------------------
# source scrubbing
# --------------------------------------------------------------------------

def strip_code(src):
    """Blank comments and string/char literals, preserving offsets and newlines.

    Offsets are preserved so line numbers stay accurate for reporting.
    """
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j == -1 else j
            out.append(" " * (j - i)); i = j; continue
        if src.startswith("/*", i):
            j = src.find("*/", i + 2)
            j = n if j == -1 else j + 2
            seg = src[i:j]
            out.append("".join(ch if ch == "\n" else " " for ch in seg))
            i = j; continue
        if c in "\"'":
            q = c; j = i + 1
            while j < n:
                if src[j] == "\\": j += 2; continue
                if src[j] == q: j += 1; break
                if src[j] == "\n": break
                j += 1
            seg = src[i:j]
            out.append("".join(ch if ch == "\n" else " " for ch in seg))
            i = j; continue
        out.append(c); i += 1
    return "".join(out)


def strip_comments_only(src):
    """Blank comments but KEEP string literals, offsets preserved.

    Checks that inspect string *contents* (the GAMEOPTION_VARIANT_* ones) need
    this: strip_code() blanks literals, so searching its output for an option
    name finds nothing.
    """
    out = []
    i, n = 0, len(src)
    while i < n:
        if src.startswith("//", i):
            j = src.find("\n", i); j = n if j == -1 else j
            out.append(" " * (j - i)); i = j; continue
        if src.startswith("/*", i):
            j = src.find("*/", i + 2); j = n if j == -1 else j + 2
            seg = src[i:j]
            out.append("".join(ch if ch == "\n" else " " for ch in seg))
            i = j; continue
        if src[i] in "\"'":
            q = src[i]; j = i + 1
            while j < n:
                if src[j] == "\\": j += 2; continue
                if src[j] == q: j += 1; break
                if src[j] == "\n": break
                j += 1
            out.append(src[i:j]); i = j; continue
        out.append(src[i]); i += 1
    return "".join(out)


def line_of(text, pos):
    return text.count("\n", 0, pos) + 1


def defined_macros(root):
    """Macros actually #define'd in _Defines.h (commented-out ones excluded).

    This tree switches large blocks of code on and off with AUI_*/NQM_* flags,
    most of which are commented out. Code inside a disabled block never reaches
    the compiler, so a broken identifier in there is latent, not fatal -- the
    difference between "the DLL will not build" and "do not enable this flag".
    """
    out = set()
    path = os.path.join(root, "CvGameCoreDLL_Expansion2", "_Defines.h")
    if not os.path.exists(path):
        return out
    for line in open(path, "rb").read().decode("utf-8", errors="replace").split("\n"):
        m = re.match(r"\s*#\s*define\s+(\w+)", line)
        if m:
            out.add(m.group(1))
    return out


def dead_regions(text, macros):
    """Line numbers (1-based) that sit inside a preprocessor block that cannot
    be compiled given `macros`. Only #ifdef/#ifndef on a bare name are judged;
    anything more complex is treated as live so we never under-report."""
    dead = set()
    stack = []          # list of bool: is this level dead?
    for idx, line in enumerate(text.split("\n"), start=1):
        st = line.strip()
        m = re.match(r"#\s*ifdef\s+(\w+)\s*$", st)
        n = re.match(r"#\s*ifndef\s+(\w+)\s*$", st)
        if m:
            stack.append(m.group(1) not in macros)
        elif n:
            stack.append(n.group(1) in macros)
        elif re.match(r"#\s*if\b", st):
            stack.append(False)          # complex condition: assume live
        elif re.match(r"#\s*else\b", st) and stack:
            stack[-1] = not stack[-1]
        elif re.match(r"#\s*elif\b", st) and stack:
            stack[-1] = False
        elif re.match(r"#\s*endif\b", st) and stack:
            stack.pop()
        if any(stack):
            dead.add(idx)
    return dead


# --------------------------------------------------------------------------
# context shared by all checks
# --------------------------------------------------------------------------

class Context(object):
    def __init__(self, all_sources, xml_variant_options=None, macros=None):
        # all_sources: {path: raw text}
        self.sources = all_sources
        self.stripped = {p: strip_code(t) for p, t in all_sources.items()}
        # comments removed, string literals intact
        self.nocomments = {p: strip_comments_only(t) for p, t in all_sources.items()}
        self.xml_variant_options = xml_variant_options or set()
        self.macros = macros if macros is not None else set()
        self._dead_cache = {}

        # Every identifier that appears anywhere in a declaration-shaped
        # position: "<word> [*&] <ident>" followed by ; , = ) [ or newline.
        # Deliberately loose -- a false *declaration* only costs a missed
        # finding, whereas a false *use* would be a bogus FAIL.
        self.declared = set()
        # Kept deliberately simple: an optional template-args group here
        # backtracks catastrophically over 13MB of source (26s vs 0.4s).
        # The `>` alternative covers `std::vector<X> aFoo;`. Keywords are
        # excluded so `if (bFoo)` is not read as a declaration. `(` in the
        # lookahead covers constructor-style decls: `CvString kFoo(x);`
        decl_re = re.compile(
            r"(?:\b(?!(?:" + _KEYWORDS + r")\b)[A-Za-z_]\w*|>)"
            r"[\s*&]+([A-Za-z_]\w*)\s*(?=[;,=)\[(])")
        # second and later declarators: `int iFoo, iBar;`
        decl2_re = re.compile(r",[\s*&]*([A-Za-z_]\w*)\s*(?=[;,=\[])")
        # enum bodies (tag and members) and template parameters
        enum_re = re.compile(r"\benum\s+(?:class\s+)?(\w+)?[^{;]*\{([^}]*)\}", re.S)
        tmpl_re = re.compile(r"\btemplate\s*<([^>]*)>")
        for t in self.stripped.values():
            for m in decl_re.finditer(t):
                self.declared.add(m.group(1))
            for m in decl2_re.finditer(t):
                self.declared.add(m.group(1))
            for m in enum_re.finditer(t):
                if m.group(1):
                    self.declared.add(m.group(1))
                for part in m.group(2).split(","):
                    w = re.match(r"\s*([A-Za-z_]\w*)", part)
                    if w:
                        self.declared.add(w.group(1))
            for m in tmpl_re.finditer(t):
                for w in re.findall(r"([A-Za-z_]\w*)\s*(?:,|$)", m.group(1)):
                    self.declared.add(w)
        # for-loop and catch declarations, e.g. "for(int iI = 0; ...)"
        for t in self.stripped.values():
            for m in re.finditer(r"\bfor\s*\(\s*[A-Za-z_][\w:<>,\s*&]*?\b(\w+)\s*[=:]", t):
                self.declared.add(m.group(1))


    def dead_lines(self, path):
        """Line numbers in `path` that a disabled #ifdef makes unreachable."""
        if path not in self._dead_cache:
            src = self.sources.get(path, "")
            self._dead_cache[path] = dead_regions(src, self.macros)
        return self._dead_cache[path]


def build_context(paths_for_xml=True):
    sources = {}
    for root, _dirs, files in os.walk(DLL_DIR):
        for f in files:
            if f.endswith((".cpp", ".h", ".hpp", ".inl")):
                p = os.path.join(root, f)
                try:
                    sources[p] = open(p, "rb").read().decode("utf-8", errors="replace")
                except IOError:
                    pass
    xml_opts = set()
    if paths_for_xml:
        xml_path = os.path.join(REPO_ROOT, "Override", "CIV5Units.xml")
        if os.path.exists(xml_path):
            data = open(xml_path, "rb").read().decode("utf-8", errors="replace")
            xml_opts = set(re.findall(r"GAMEOPTION_VARIANT_[A-Z0-9_]+", data))
    return Context(sources, xml_opts, defined_macros(REPO_ROOT))


# --------------------------------------------------------------------------
# checks
# --------------------------------------------------------------------------

# Hungarian-ish local variable prefixes used throughout this codebase.
LOCALVAR_RE = re.compile(r"^(?:ui|i|b|e|sz|f|k|n|p|a|dw|w)[A-Z]\w*$")

# Words that look like locals but are types/macros/enums in this tree.
LOCALVAR_ALLOW = set()


def check_undeclared_identifiers(files, ctx):
    """An identifier used in an expression that is declared nowhere in the tree.

    This is the `nVersion` bug: `if(nVersion >= 17)` in CvPlayer::Read, where
    the name existed exactly once in 13MB of source. A hard compile error that
    reading the diff did not catch, because the typo looks entirely plausible.

    Graded by whether the code can actually compile:
      FAIL -- live code; the DLL will not build.
      WARN -- inside a disabled #ifdef; latent, breaks if that flag is enabled.
    """
    issues = []
    for p in files:
        t = ctx.stripped.get(p)
        if t is None or not p.endswith((".cpp", ".inl")):
            continue
        dead = ctx.dead_lines(p)
        for m in re.finditer(r"\b([A-Za-z_]\w*)\b", t):
            name = m.group(1)
            if not LOCALVAR_RE.match(name) or name in LOCALVAR_ALLOW:
                continue
            if name in ctx.declared:
                continue
            # a call, not a variable
            if t[m.end():m.end() + 1] == "(":
                continue
            # Class::kEnum, obj.member, ptr->member -- not locals, and their
            # declarations live in headers this tree may not even contain.
            before2 = t[max(0, m.start() - 2):m.start()]
            if before2 in ("::", "->") or before2[-1:] == ".":
                continue
            ln = line_of(t, m.start())
            if ln in dead:
                issues.append(Issue("WARN", p, ln,
                    "identifier `%s` is declared nowhere in the DLL source tree, "
                    "but sits inside a disabled #ifdef -- latent, would break if "
                    "that flag is ever enabled" % name))
            else:
                issues.append(Issue("FAIL", p, ln,
                    "identifier `%s` is used but declared nowhere in the DLL "
                    "source tree (compile error -- likely a typo for a nearby "
                    "local)" % name))
    return issues


def check_serialization_symmetry(files, ctx):
    """Members streamed in Read but never in Write, or vice versa.

    A mismatch here does not fail to compile. It silently misaligns the save
    stream, so every field after the mismatch loads garbage.
    """
    issues = []
    for p in files:
        t = ctx.stripped.get(p)
        if t is None or not p.endswith(".cpp"):
            continue
        for m in re.finditer(r"\bvoid\s+(\w+)::Read\s*\(", t):
            cls = m.group(1)
            read_body = _function_body(t, m.start())
            wm = re.search(r"\bvoid\s+%s::Write\s*\(" % re.escape(cls), t)
            if not wm or read_body is None:
                continue
            write_body = _function_body(t, wm.start())
            if write_body is None:
                continue
            reads = set(re.findall(r"kStream\s*>>\s*(m_\w+)", read_body))
            writes = set(re.findall(r"kStream\s*<<\s*(m_\w+)", write_body))
            for name in sorted(reads - writes):
                issues.append(Issue("WARN", p, line_of(t, m.start()),
                    "%s::Read streams `%s` but %s::Write never does -- save "
                    "stream will misalign on load" % (cls, name, cls)))
            for name in sorted(writes - reads):
                issues.append(Issue("WARN", p, line_of(t, wm.start()),
                    "%s::Write streams `%s` but %s::Read never does -- save "
                    "stream will misalign on load" % (cls, name, cls)))
    return issues


def _function_body(text, start):
    """Return the {...} body following a signature starting at `start`."""
    o = text.find("{", start)
    if o == -1:
        return None
    depth = 0
    for i in range(o, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[o:i + 1]
    return None


def check_variant_master_toggle(files, ctx):
    """GAMEOPTION_VARIANT_* reached via bare isOption() instead of isVariantOption().

    A variant sub-option only counts as on when the master
    GAMEOPTION_GAME_VARIANTS toggle is also on. Using isOption() here means the
    variant keeps applying after the master toggle is switched off.
    """
    issues = []
    for p in files:
        t = ctx.nocomments.get(p)
        if t is None or not p.endswith(".cpp"):
            continue
        for m in re.finditer(r"(\w+)\s*\(\s*\"(GAMEOPTION_VARIANT_[A-Z0-9_]+)\"", t):
            fn, opt = m.group(1), m.group(2)
            if fn == "isOption":
                issues.append(Issue("FAIL", p, line_of(t, m.start()),
                    "`%s` gated with isOption(); use isVariantOption() so the "
                    "master GAMEOPTION_GAME_VARIANTS toggle is honoured" % opt))
    return issues


def check_variant_options_registered(files, ctx):
    """A GAMEOPTION_VARIANT_* used in C++ with no row in the XML GameOptions table."""
    issues = []
    if not ctx.xml_variant_options:
        return issues
    for p in files:
        t = ctx.nocomments.get(p)
        if t is None or not p.endswith(".cpp"):
            continue
        for m in re.finditer(r"\"(GAMEOPTION_VARIANT_[A-Z0-9_]+)\"", t):
            opt = m.group(1)
            if opt not in ctx.xml_variant_options:
                issues.append(Issue("FAIL", p, line_of(t, m.start()),
                    "`%s` is referenced in C++ but has no row in "
                    "Override/CIV5Units.xml GameOptions -- it can never be "
                    "enabled" % opt))
    return issues


def check_bracket_balance(files, ctx):
    """Brace/paren/bracket balance changed relative to git HEAD.

    Absolute balance is NOT zero in these files -- they contain #ifdef/#else
    blocks with intentionally unbalanced braces -- so only the delta against
    HEAD is meaningful.
    """
    issues = []
    cand = [p for p in files if p.endswith((".cpp", ".h", ".hpp", ".inl"))]
    # Two strategies, because both git calls are slow on the Cowork mount:
    # for a handful of explicit files, `git show` per file beats a repo-wide
    # `git diff`; for a big sweep the single diff wins.
    if len(cand) > 20:
        changed = set(git_changed())
        cand = [p for p in cand if p in changed]
    for p in cand:
        rel = os.path.relpath(p, REPO_ROOT).replace(os.sep, "/")
        try:
            head = subprocess.check_output(
                ["git", "show", "HEAD:" + rel], cwd=REPO_ROOT,
                stderr=subprocess.PIPE, timeout=20)
        except (subprocess.CalledProcessError, OSError):
            continue  # new file, or no git -- nothing to compare against
        def bal(txt):
            s = strip_code(txt)
            return (s.count("{") - s.count("}"),
                    s.count("(") - s.count(")"),
                    s.count("[") - s.count("]"))
        a = bal(head.decode("utf-8", errors="replace"))
        b = bal(ctx.sources[p])
        if a != b:
            issues.append(Issue("FAIL", p, 0,
                "bracket balance changed vs HEAD: {} ( ) [ ] delta %s -- an "
                "edit dropped or added a bracket" %
                (tuple(y - x for x, y in zip(a, b)),)))
    return issues


def check_line_endings(files, ctx):
    """Mixed line endings. This repo is CRLF; a stray LF-only edit shows as a
    whole-file rewrite in diffs and can confuse the game's parsers."""
    issues = []
    for p in files:
        raw = open(p, "rb").read()
        lf, crlf = raw.count(b"\n"), raw.count(b"\r\n")
        if lf and crlf and lf != crlf:
            issues.append(Issue("WARN", p, 0,
                "mixed line endings (%d LF, %d CRLF) -- this tree is CRLF" %
                (lf - crlf, crlf)))
    return issues


# cpplint is a Google *style* checker: line-by-line regexes, no symbol table.
# It is complementary to the checks above, not a replacement -- it cannot see
# an undeclared identifier, a Read/Write asymmetry, or any repo-specific
# convention. It is also opt-in (--cpplint) because this tree is tab-indented
# legacy Firaxis/LEKMOD code that was never written to Google style, so an
# unfiltered run buries real findings under thousands of whitespace complaints.
CPPLINT_FILTER = (
    "-whitespace,-legal,-build/include_order,-build/include_subdir,"
    "-build/header_guard,-readability/casting,-runtime/references,"
    "-runtime/int,-readability/todo,-build/c++11")

CPPLINT_LINE_RE = re.compile(r"^(?P<file>.+?):(?P<line>\d+):\s+(?P<msg>.*?)\s+\[(?P<cat>[\w/+-]+)\]\s+\[(?P<conf>\d)\]\s*$")


def find_cpplint():
    """Locate cpplint however it is installed. Returns an argv prefix or None.

    Honours $CPPLINT_CMD so an unusual install (uvx, a venv, WSL) can be used
    without editing this file.
    """
    override = os.environ.get("CPPLINT_CMD")
    if override:
        return override.split()
    import shutil
    if shutil.which("cpplint"):
        return ["cpplint"]
    try:
        subprocess.check_output([sys.executable, "-m", "cpplint", "--version"],
                                stderr=subprocess.STDOUT, timeout=20)
        return [sys.executable, "-m", "cpplint"]
    except Exception:
        return None


def check_cpplint(files, ctx):
    """Run cpplint if available and surface its findings as WARNs."""
    if not getattr(ctx, "run_cpplint", False):
        return []
    cmd = find_cpplint()
    if cmd is None:
        return [Issue("WARN", files[0] if files else REPO_ROOT, 0,
                      "--cpplint requested but cpplint was not found; set "
                      "$CPPLINT_CMD or install it in this environment")]
    issues = []
    batch = [f for f in files if f.endswith((".cpp", ".h", ".hpp", ".inl"))]
    if not batch:
        return []
    try:
        proc = subprocess.run(cmd + ["--filter=" + CPPLINT_FILTER] + batch,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                              timeout=600)
        out = proc.stdout.decode("utf-8", errors="replace")
    except Exception as e:
        return [Issue("WARN", batch[0], 0, "cpplint failed to run: %s" % e)]
    for line in out.split("\n"):
        m = CPPLINT_LINE_RE.match(line.strip())
        if not m:
            continue
        issues.append(Issue("WARN", m.group("file"), int(m.group("line")),
                            "cpplint [%s] %s" % (m.group("cat"), m.group("msg"))))
    return issues


CHECKS = [
    check_undeclared_identifiers,
    check_serialization_symmetry,
    check_variant_master_toggle,
    check_variant_options_registered,
    check_bracket_balance,
    check_line_endings,
    check_cpplint,
]


# --------------------------------------------------------------------------
# self test -- every check must demonstrably fire
# --------------------------------------------------------------------------

def self_test():
    print("self-test: each check must fire on a known-bad fixture")
    ok = True

    # 1. undeclared identifier
    good = "void CvPlayer::Read(FDataStream& kStream)\n{\n uint uiVersion;\n kStream >> uiVersion;\n if(uiVersion >= 17) { }\n}\n"
    bad = "void CvPlayer::Read(FDataStream& kStream)\n{\n uint uiVersion;\n kStream >> uiVersion;\n if(nVersion >= 17) { }\n}\n"
    for label, src, expect in (("good", good, 0), ("bad", bad, 1)):
        ctx = Context({"x.cpp": src})
        n = len(check_undeclared_identifiers(["x.cpp"], ctx))
        got = "ok" if (n > 0) == (expect > 0) else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   undeclared_identifiers/%-4s found=%d  %s" % (label, n, got))

    # 2. serialization symmetry
    sym = ("void CvP::Read(FDataStream& kStream)\n{\n kStream >> m_iA;\n kStream >> m_iB;\n}\n"
           "void CvP::Write(FDataStream& kStream) const\n{\n kStream << m_iA;\n kStream << m_iB;\n}\n")
    asym = ("void CvP::Read(FDataStream& kStream)\n{\n kStream >> m_iA;\n}\n"
            "void CvP::Write(FDataStream& kStream) const\n{\n kStream << m_iA;\n kStream << m_iB;\n}\n")
    for label, src, expect in (("good", sym, 0), ("bad", asym, 1)):
        ctx = Context({"y.cpp": src})
        n = len(check_serialization_symmetry(["y.cpp"], ctx))
        got = "ok" if (n > 0) == (expect > 0) else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   serialization_symmetry/%-4s found=%d  %s" % (label, n, got))

    # 3. variant master toggle
    gv = 'if(GC.getGame().isVariantOption("GAMEOPTION_VARIANT_SPRAWL")) { }\n'
    bv = 'if(GC.getGame().isOption("GAMEOPTION_VARIANT_SPRAWL")) { }\n'
    for label, src, expect in (("good", gv, 0), ("bad", bv, 1)):
        ctx = Context({"z.cpp": src})
        n = len(check_variant_master_toggle(["z.cpp"], ctx))
        got = "ok" if (n > 0) == (expect > 0) else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   variant_master_toggle/%-5s found=%d  %s" % (label, n, got))

    # 4. unregistered variant option
    ctx = Context({"w.cpp": 'isVariantOption("GAMEOPTION_VARIANT_MADEUP");\n'},
                  xml_variant_options={"GAMEOPTION_VARIANT_SPRAWL"})
    n = len(check_variant_options_registered(["w.cpp"], ctx))
    got = "ok" if n > 0 else "MISFIRE"
    if got == "MISFIRE": ok = False
    print("   variant_options_registered/bad found=%d  %s" % (n, got))

    ctx = Context({"w.cpp": 'isVariantOption("GAMEOPTION_VARIANT_SPRAWL");\n'},
                  xml_variant_options={"GAMEOPTION_VARIANT_SPRAWL"})
    n = len(check_variant_options_registered(["w.cpp"], ctx))
    got = "ok" if n == 0 else "MISFIRE"
    if got == "MISFIRE": ok = False
    print("   variant_options_registered/good found=%d  %s" % (n, got))

    # 5. comments and strings must not create findings
    ctx = Context({"c.cpp": '// if(nVersion >= 17)\nconst char* s = "nVersion";\n'})
    n = len(check_undeclared_identifiers(["c.cpp"], ctx))
    got = "ok" if n == 0 else "MISFIRE (comment/string not scrubbed)"
    if got.startswith("MISFIRE"): ok = False
    print("   scrubbing/comments+strings found=%d  %s" % (n, got))

    # 6. cpplint output parsing, exercised through a stub so this path is
    #    verified even where cpplint itself is not installed.
    import tempfile, stat
    stub_dir = tempfile.mkdtemp()
    stub = os.path.join(stub_dir, "fake_cpplint.py")
    with open(stub, "w") as fh:
        fh.write("#!/usr/bin/env python3\n"
                 "import sys\n"
                 "if '--version' in sys.argv:\n"
                 "    print('cpplint 1.0.0'); sys.exit(0)\n"
                 "print('CvUnit.cpp:120:  Missing space before {  [whitespace/braces] [5]')\n")
    os.chmod(stub, os.stat(stub).st_mode | stat.S_IEXEC)
    os.environ["CPPLINT_CMD"] = "%s %s" % (sys.executable, stub)
    ctx = Context({"CvUnit.cpp": "int x;\n"})
    ctx.run_cpplint = True
    found = check_cpplint(["CvUnit.cpp"], ctx)
    parsed = len(found) == 1 and "whitespace/braces" in found[0].message
    if not parsed: ok = False
    print("   cpplint/parse-stub          found=%d  %s"
          % (len(found), "ok" if parsed else "MISFIRE"))
    del os.environ["CPPLINT_CMD"]

    # and that it degrades cleanly when cpplint is absent
    os.environ["CPPLINT_CMD"] = os.path.join(stub_dir, "does_not_exist")
    ctx2 = Context({"CvUnit.cpp": "int x;\n"}); ctx2.run_cpplint = True
    graceful = len(check_cpplint(["CvUnit.cpp"], ctx2)) == 1
    if not graceful: ok = False
    print("   cpplint/missing-binary      %s" % ("ok" if graceful else "MISFIRE"))
    del os.environ["CPPLINT_CMD"]

    print("self-test:", "PASSED" if ok else "FAILED")
    return 0 if ok else 1


# --------------------------------------------------------------------------

def git_changed():
    try:
        out = subprocess.check_output(
            ["git", "diff", "--name-only", "HEAD"], cwd=REPO_ROOT,
            stderr=subprocess.PIPE).decode()
    except (subprocess.CalledProcessError, OSError):
        return []
    files = []
    for rel in out.split("\n"):
        rel = rel.strip()
        if rel.endswith((".cpp", ".h", ".hpp", ".inl")):
            p = os.path.join(REPO_ROOT, rel)
            if os.path.exists(p):
                files.append(p)
    return files


def main(argv):
    if "--self-test" in argv:
        return self_test()

    ctx = build_context()
    ctx.run_cpplint = "--cpplint" in argv

    if "--changed" in argv:
        targets = git_changed()
        if not targets:
            print("no changed C++ files")
            return 0
    else:
        explicit = [a for a in argv if not a.startswith("-")]
        if explicit:
            targets = [os.path.abspath(a) for a in explicit]
        else:
            targets = sorted(ctx.sources.keys())

    print("Scanning %d DLL source file(s) (reporting on %d)..." %
          (len(ctx.sources), len(targets)))

    issues = []
    for chk in CHECKS:
        issues.extend(chk(targets, ctx))

    fails = [i for i in issues if i.level == "FAIL"]
    warns = [i for i in issues if i.level == "WARN"]
    for i in fails + warns:
        rel = os.path.relpath(i.file, REPO_ROOT).replace(os.sep, "/")
        loc = "%s:%d" % (rel, i.line) if i.line else rel
        print("%s %s: %s" % (i.level, loc, i.message))

    print("\n%d file(s) checked, %d FAIL, %d WARN" % (len(targets), len(fails), len(warns)))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
