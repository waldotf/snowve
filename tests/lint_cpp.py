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
  4. `!bFromPlotIsWater` in a new live `#if defined(SNOWVE_...)` branch of
     PathCost (7cd1e8d2). The local is only declared under an `#if defined(...)
     || defined(AUI_UNIT_MOVEMENT_FIX_BAD_ALLOWS_WATER_WALK_CHECK)` block, and
     that flag's #define in _Defines.h sits inside a /* ... */ comment. The
     declaration-anywhere check passed it; the build failed. Declarations now
     only count where the code is live, and _Defines.h is read the way the
     compiler reads it.
  5. `pLoopPlot->getOwningCity()` in CvCity::UpdateBorderFlags. CvPlot.h
     declares getOwningCity (and getOwningCityID, updateOwningCity,
     getOwningCityOverride, setOwningCityOverride) but nothing in the tree
     ever defines them -- they are dead declarations left over from an
     upstream merge. The call compiled and failed at link, which is the one
     class of error that gets past both a reading of the header and every
     check above.
  6. Game.GetAvailablePantheonBeliefs() (and the other five
     GetAvailable*Beliefs bindings) in 9.2.0 pushed its result table, then
     read an optional player with luaL_optint(L, 1, ...). Called with no
     argument, as every caller does, index 1 was that table: "bad argument #1
     (number expected, got table)", so the pantheon and religion popups could
     not list beliefs and EUI's plot tooltips raised the error every frame.

Usage:
    python3 tests/lint_cpp.py                  # whole DLL
    python3 tests/lint_cpp.py a.cpp b.cpp      # specific files
    python3 tests/lint_cpp.py --changed        # files git reports as changed
    python3 tests/lint_cpp.py --staged         # staged files, findings on staged lines only
                                               # (what the pre-commit hook runs)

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
# The Civ V SDK dependency trees committed inside DLL_DIR for the CI build (headers for the
# prebuilt Firaxis .lib files, copied from Lekmod). Not snowve code: never linted, and kept
# out of the context, since their declarations are defined in .lib files the checks cannot
# see and Lekmod's FirePlace headers test flags (AUI_WARNING_FIXES) snowve never defines.
VENDORED_SDK_DIRS = ("CvWorldBuilderMap", "CvGameCoreDLLUtil", "CvLocalization",
                     "CvGameDatabase", "FirePlace", "ThirdPartyLibs")


def is_vendored(path):
    rel = os.path.relpath(os.path.abspath(path), DLL_DIR).replace(os.sep, "/")
    return rel.split("/", 1)[0] in VENDORED_SDK_DIRS

# `const` is not here: `char* const kFoo = ...` declares kFoo after a const.
_KEYWORDS = (r"return|if|while|for|switch|case|else|sizeof|delete|new|throw|do"
             r"|and|or|not|typedef|struct|class|union|namespace")

# Defines files, in the order CvGameCoreDLLPCH.h includes them.
DEFINES_FILES = ("_Defines.h",)

# This tree's own feature-flag prefixes (AUI_ from Delnar's AI mod, NQ_/NQM_
# from NQMod, SNOWVE_/WEEVEE_ from this mod, ...). An #ifdef on one of these is
# judged live or dead from the defines files. Any other name (_DEBUG, WIN32,
# FINAL_RELEASE, include guards) is set by the compiler or another header, so
# it is never judged -- its block is treated as live.
PROJECT_FLAG_RE = re.compile(r"^(?:AUI|NQ|NQM|SNOWVE|WEEVEE|FRUITY|MOD|SKIRM|WLKTD)_\w+$")

# Feature flags the source tests that no defines file mentions, so they are
# always off. Listing a flag here says "off on purpose"; an unlisted one is
# reported by check_unknown_feature_flags as a probable typo.
KNOWN_OFF_FLAGS = set("""
    AUI_BUILDING_PRODUCTION_AI_LUA_FLAVOR_WEIGHTS
    AUI_CACHE_DOUBLE
    AUI_CITIZENS_UNHARDCODE_SPECIALIST_VALUE_GREAT_PERSON_POINTS
    AUI_DANGER_PLOTS_REMADE
    AUI_DIPLOMACY_AI_LEADERHEAD_DEALS_IN_MULTIPLAYER
    AUI_DIPLOMACY_GET_RANDOM_PERSONALITY_WEIGHT_USE_REROLLS
    AUI_FAST_COMP
    AUI_GAME_FIX_SYNC_CHECKSUM_USE_UNSIGNED
    AUI_GS_PRIORITY_RATIO
    AUI_MINIDUMPS
    AUI_PER_CITY_WONDER_PRODUCTION_AI
    AUI_PLAYER_CACHE_UNIQUE_IMPROVEMENTS
    AUI_PLOT_CALCULATE_NATURE_YIELD_USE_POTENTIAL_FUTURE_OWNER_IF_UNOWNED
    AUI_PLOT_CALCULATE_STRATEGIC_VALUE
    AUI_PROCESS_PRODUCTION_AI_LUA_FLAVOR_WEIGHTS
    AUI_PROJECT_PRODUCTION_AI_LUA_FLAVOR_WEIGHTS
    AUI_RELIGION_SCORE_BELIEF_AT_CITY_REMADE
    AUI_RELIGION_SCORE_BELIEF_AT_PLOT_REMADE
    AUI_RELIGION_USE_DOUBLES
    AUI_SITE_EVALUATION_COMPUTE_YIELD_VALUE_RECOGNIZE_CITY_PLOT
    AUI_SITE_EVALUATION_PLOT_FOUND_VALUE_CONSIDER_CULTURE
    AUI_SITE_EVALUATION_YIELD_MULTIPLIER_DISTANCE_DECAY
    AUI_UNIT_EXTRA_IN_OTHER_PLOT_HELPERS
    AUI_UNIT_PRODUCTION_AI_LUA_FLAVOR_WEIGHTS
    AUI_USE_OPENMP
    AUI_USE_SFMT_RNG
    AUI_WORKER_SCORE_PLOT_EFFECT_FROM_CITY_FOCUS
    MOD_API_EXTENSIONS
    MOD_BUGFIX_UNIT_POWER_CALC
    NQ_CLEARING_CAMPS_GIVES_INFLUENCE_NEARBY
""".split())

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


_DEFINED_RE = re.compile(r"\bdefined\s*\(\s*(\w+)\s*\)|\bdefined\s+(\w+)")


def eval_condition(expr, judge):
    """Evaluate an #if/#elif expression built from defined(X), !, &&, ||,
    parentheses and 0/1. Returns True, False, or None when it cannot be judged
    -- a name `judge` returns None for, or anything else (`_MSC_VER >= 1400`).
    Three-valued, so `defined(OFF) && defined(UNKNOWN)` is still False."""
    sym = {True: " <T> ", False: " <F> ", None: " <U> "}
    expr = _DEFINED_RE.sub(lambda m: sym[judge(m.group(1) or m.group(2))], expr)
    toks = re.findall(r"<[TFU]>|&&|\|\||[!()]|\w+|\S", expr)
    vals = {"<T>": True, "1": True, "<F>": False, "0": False, "<U>": None}
    if not toks or any(t not in vals and t not in ("!", "&&", "||", "(", ")") for t in toks):
        return None
    pos = [0]

    def atom():
        t = toks[pos[0]]; pos[0] += 1
        if t == "!":
            v = atom()
            return None if v is None else not v
        if t == "(":
            v = either()
            if toks[pos[0]] != ")":
                raise ValueError
            pos[0] += 1
            return v
        if t in vals:
            return vals[t]
        raise ValueError

    def both():
        v = atom()
        while pos[0] < len(toks) and toks[pos[0]] == "&&":
            pos[0] += 1; w = atom()
            v = False if False in (v, w) else (None if None in (v, w) else True)
        return v

    def either():
        v = both()
        while pos[0] < len(toks) and toks[pos[0]] == "||":
            pos[0] += 1; w = both()
            v = True if True in (v, w) else (None if None in (v, w) else False)
        return v

    try:
        v = either()
    except (ValueError, IndexError):
        return None
    return v if pos[0] == len(toks) else None


def track_conditional(st, stack, judge):
    """Advance the #if stack over one (comment-stripped, stripped) line.

    Each level is [dead, taken]: dead -- this branch cannot be compiled;
    taken -- whether an earlier branch at this level was compiled (True/False,
    or None when unknown). A branch whose condition cannot be judged is live,
    so we never call compiled code dead."""
    m = re.match(r"#\s*(ifdef|ifndef|if|elif|else|endif)\b(.*)", st)
    if not m:
        return
    kw, rest = m.group(1), m.group(2).strip()
    if kw in ("ifdef", "ifndef"):
        v = judge(rest.split()[0]) if rest else None
        if kw == "ifndef" and v is not None:
            v = not v
        stack.append([v is False, v])
    elif kw == "if":
        v = eval_condition(rest, judge)
        stack.append([v is False, v])
    elif not stack:
        return
    elif kw == "elif":
        taken, v = stack[-1][1], eval_condition(rest, judge)
        stack[-1][0] = taken is True or v is False
        stack[-1][1] = True if True in (taken, v) else (False if taken is False and v is False else None)
    elif kw == "else":
        stack[-1][0] = stack[-1][1] is True
    else:
        stack.pop()


def parse_defines(texts):
    """(live, known) for the defines files' source texts, in include order.

    live  -- flags the compiler actually sees #define'd. Comments are stripped
             first, so a #define inside a /* ... */ block is off, and the
             files' own #if blocks are honoured (all of _FruityDefines.h sits
             inside #ifdef FRUITY_DEFINES_LIST, which nothing defines).
    known -- every name with a #define line in them, commented out or not.

    This tree switches large blocks of code on and off with AUI_*/NQM_* flags,
    most of which are commented out. Code inside a disabled block never reaches
    the compiler, so a broken identifier in there is latent, not fatal -- the
    difference between "the DLL will not build" and "do not enable this flag".
    """
    live, known = set(), set()
    for text in texts:
        known.update(re.findall(r"#\s*define\s+(\w+)", text))
        stack = []
        for line in strip_code(text).split("\n"):
            st = line.strip()
            track_conditional(st, stack, lambda n: n in live)
            if any(level[0] for level in stack):
                continue
            m = re.match(r"#\s*(define|undef)\s+(\w+)", st)
            if m and m.group(1) == "define":
                live.add(m.group(2))
            elif m:
                live.discard(m.group(2))
    return live, known


def read_defines(root):
    texts = []
    for name in DEFINES_FILES:
        path = os.path.join(root, "CvGameCoreDLL_Expansion2", name)
        if os.path.exists(path):
            texts.append(open(path, "rb").read().decode("utf-8", errors="replace"))
    return parse_defines(texts)


def dead_regions(text, judge):
    """Line numbers (1-based) of comment-stripped `text` that sit inside a
    preprocessor branch that cannot be compiled. `judge(name)` says whether a
    flag is defined: True, False, or None for "cannot tell" (treated as live)."""
    dead = set()
    stack = []
    for idx, line in enumerate(text.split("\n"), start=1):
        track_conditional(line.strip(), stack, judge)
        if any(level[0] for level in stack):
            dead.add(idx)
    return dead


# --------------------------------------------------------------------------
# context shared by all checks
# --------------------------------------------------------------------------

class Context(object):
    def __init__(self, all_sources, xml_variant_options=None, macros=None,
                 known_flags=None):
        # all_sources: {path: raw text}
        self.sources = all_sources
        self.stripped = {p: strip_code(t) for p, t in all_sources.items()}
        # comments removed, string literals intact
        self.nocomments = {p: strip_comments_only(t) for p, t in all_sources.items()}
        self.xml_variant_options = xml_variant_options or set()
        self.macros = macros if macros is not None else set()          # live flags
        self.known_flags = known_flags if known_flags is not None else set(self.macros)
        self._dead_cache = {}

        # Every identifier that appears in a declaration-shaped position:
        # "<word> [*&] <ident>" followed by ; , = ) [ or newline.
        # Deliberately loose -- a false *declaration* only costs a missed
        # finding, whereas a false *use* would be a bogus FAIL.
        #   declared     -- in live code; what a live use must match
        #   declared_any -- anywhere, disabled #ifdefs included; what a use
        #                   inside a disabled block is held to
        self.declared = self._declarations(
            {p: self._live_text(p) for p in self.stripped})
        self.declared_any = self._declarations(self.stripped)

    def judge_flag(self, name):
        """True/False if `name` is a feature flag we can judge, else None."""
        if name in self.macros:
            return True
        if (name in self.known_flags or name in KNOWN_OFF_FLAGS
                or PROJECT_FLAG_RE.match(name)):
            return False
        return None

    def _live_text(self, path):
        dead = self.dead_lines(path)
        lines = self.stripped[path].split("\n")
        return "\n".join("" if i in dead else l for i, l in enumerate(lines, start=1))

    @staticmethod
    def _declarations(texts):
        declared = set()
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
        # function-like macro parameters: `#define SetAtGrow(kArray, iIdx, kValue)`
        macro_re = re.compile(r"#\s*define\s+\w+\(([^)]*)\)")
        for t in texts.values():
            for m in decl_re.finditer(t):
                declared.add(m.group(1))
            for m in decl2_re.finditer(t):
                declared.add(m.group(1))
            for m in enum_re.finditer(t):
                if m.group(1):
                    declared.add(m.group(1))
                for part in m.group(2).split(","):
                    w = re.match(r"\s*([A-Za-z_]\w*)", part)
                    if w:
                        declared.add(w.group(1))
            for m in tmpl_re.finditer(t):
                for w in re.findall(r"([A-Za-z_]\w*)\s*(?:,|$)", m.group(1)):
                    declared.add(w)
            for m in macro_re.finditer(t):
                declared.update(re.findall(r"[A-Za-z_]\w*", m.group(1)))
            # for-loop and catch declarations, e.g. "for(int iI = 0; ...)"
            for m in re.finditer(r"\bfor\s*\(\s*[A-Za-z_][\w:<>,\s*&]*?\b(\w+)\s*[=:]", t):
                declared.add(m.group(1))
        return declared

    def dead_lines(self, path):
        """Line numbers in `path` that a disabled #ifdef makes unreachable."""
        if path not in self._dead_cache:
            src = self.stripped.get(path, "")
            self._dead_cache[path] = dead_regions(src, self.judge_flag)
        return self._dead_cache[path]


def build_context(paths_for_xml=True):
    sources = {}
    for root, dirs, files in os.walk(DLL_DIR):
        if root == DLL_DIR:
            dirs[:] = [d for d in dirs if d not in VENDORED_SDK_DIRS]
        for f in files:
            if f.endswith((".cpp", ".h", ".hpp", ".inl")):
                p = os.path.join(root, f)
                try:
                    sources[p] = open(p, "rb").read().decode("utf-8", errors="replace")
                except IOError:
                    pass
    xml_opts = set()
    if paths_for_xml:
        override_dir = os.path.join(REPO_ROOT, "Override")
        for name in sorted(os.listdir(override_dir)) if os.path.isdir(override_dir) else []:
            if not name.lower().endswith(".xml"):
                continue
            data = open(os.path.join(override_dir, name), "rb").read().decode("utf-8", errors="replace")
            xml_opts |= set(re.findall(r"GAMEOPTION_VARIANT_[A-Z0-9_]+", data))
    live, known = read_defines(REPO_ROOT)
    return Context(sources, xml_opts, live, known)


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
      FAIL -- live code; the DLL will not build. This includes a live use of
              a name that is only declared inside a disabled #ifdef (the
              bFromPlotIsWater bug).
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
            if ln in dead and name in ctx.declared_any:
                continue
            if ln in dead:
                issues.append(Issue("WARN", p, ln,
                    "identifier `%s` is declared nowhere in the DLL source tree, "
                    "but sits inside a disabled #ifdef -- latent, would break if "
                    "that flag is ever enabled" % name))
            elif name in ctx.declared_any:
                issues.append(Issue("FAIL", p, ln,
                    "identifier `%s` is used in live code but only declared "
                    "inside a disabled #ifdef/#if block (compile error -- check "
                    "which flags in _Defines.h are really on, including ones "
                    "inside /* */ comments)" % name))
            else:
                issues.append(Issue("FAIL", p, ln,
                    "identifier `%s` is used but declared nowhere in the DLL "
                    "source tree (compile error -- likely a typo for a nearby "
                    "local)" % name))
    return issues


def check_unknown_feature_flags(files, ctx):
    """#ifdef / #if defined() on a project feature flag that is neither live,
    nor #define'd (even commented out) in a defines file, nor in KNOWN_OFF_FLAGS.

    The compiler treats an unknown name as undefined, so a typo such as
    `#ifdef SNOWVE_HOVERING_UNIT_NEVER_EMBARK` silently compiles the feature
    out (or compiles in the #else branch) with no error anywhere.
    """
    issues = []
    for p in files:
        t = ctx.stripped.get(p)
        if t is None:
            continue
        for idx, line in enumerate(t.split("\n"), start=1):
            m = re.match(r"\s*#\s*(ifdef|ifndef|if|elif)\b(.*)", line)
            if not m:
                continue
            if m.group(1) in ("ifdef", "ifndef"):
                names = m.group(2).split()[:1]
            else:
                names = [a or b for a, b in _DEFINED_RE.findall(m.group(2))]
            for name in names:
                if (PROJECT_FLAG_RE.match(name) and name not in ctx.macros
                        and name not in ctx.known_flags
                        and name not in KNOWN_OFF_FLAGS):
                    issues.append(Issue("FAIL", p, idx,
                        "feature flag `%s` is tested here but no defines file "
                        "mentions it, so it is always off -- a typo? Add it to "
                        "_Defines.h, or to KNOWN_OFF_FLAGS in tests/lint_cpp.py "
                        "if it is meant to stay off" % name))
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
                    "Override/ GameOptions -- it can never be "
                    "enabled" % opt))
    return issues


def live_bracket_balance(text, judge):
    """{} ( ) [ ] balance of the code the compiler sees: comments, strings and
    disabled #ifdef branches are left out. Disabled branches have to go, or
    deleting one that opens a brace its #else closes (tests/unifdef.py does
    that) reads as a dropped bracket."""
    s = strip_code(text)
    dead = dead_regions(s, judge)
    s = "\n".join("" if i in dead else l for i, l in enumerate(s.split("\n"), start=1))
    return (s.count("{") - s.count("}"),
            s.count("(") - s.count(")"),
            s.count("[") - s.count("]"))


def check_bracket_balance(files, ctx):
    """Brace/paren/bracket balance changed relative to git HEAD.

    Absolute balance is NOT zero in these files -- they contain #ifdef/#else
    blocks with intentionally unbalanced braces -- so only the delta against
    HEAD is meaningful. Only live code is counted (live_bracket_balance).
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
        a = live_bracket_balance(head.decode("utf-8", errors="replace"), ctx.judge_flag)
        b = live_bracket_balance(ctx.sources[p], ctx.judge_flag)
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



# A member function declaration inside a class body: one line, ends in `;`,
# has a return type, and takes an argument list with no nested parens. Both
# limits only cost findings. `(?!keyword)` keeps `return Foo(x);` inside an
# inline body from reading as a declaration of Foo.
MEMBER_DECL_RE = re.compile(
    r"^[ \t]*(?:(?:virtual|static|explicit|inline|const|unsigned|signed)\s+)*"
    r"(?!(?:" + _KEYWORDS + r")\b)"
    r"[A-Za-z_][\w:]*(?:\s*<[^<>;{}]*>)?[\s*&]+"
    r"(\w+)\s*\(([^;{}()]*)\)\s*(?:const\s*)?(=\s*0)?\s*;[ \t\r]*$",
    re.M)

# Not function names: `void operator delete(void*);` and friends.
MEMBER_DECL_SKIP = frozenset(("operator", "delete", "new"))


def _class_bodies(text):
    """Yield (class name, body text, body start offset) for each `class CvX {`."""
    for cm in re.finditer(r"\bclass\s+(Cv\w+)[^;{]*\{", text):
        open_at = text.find("{", cm.start())
        if open_at == -1:
            continue
        depth = 0
        i = open_at
        while i < len(text):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        yield cm.group(1), text[open_at:i], open_at


def _opens_a_body(text, paren_at):
    """True if the `(` at paren_at belongs to a definition rather than a call.

    `CvPlot::getOwningCity()` can appear as an explicitly qualified *call*,
    which must not be mistaken for the definition it is missing. A definition
    reaches `{` before `;`, across a trailing `const` or a constructor's
    initializer list.
    """
    depth = 0
    i = paren_at
    end = min(len(text), paren_at + 4000)
    while i < end:
        c = text[i]
        if c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                i += 1
                break
        i += 1
    else:
        return False
    while i < end:
        c = text[i]
        if c == "{":
            return True
        if c == ";":
            return False
        i += 1
    return False


def _undefined_members(ctx):
    """{name: (class, header, line)} for member functions nothing defines.

    Only names declared in exactly one class in the whole tree are kept. A
    name that several classes declare cannot be judged from a call site,
    because `p->Reset()` says nothing about p's type, and a wrong FAIL is
    worse than a missed one.
    """
    cached = getattr(ctx, "_undefined_members", None)
    if cached is not None:
        return cached

    defined = set()
    for text in ctx.stripped.values():
        for m in re.finditer(r"\b\w+\s*::\s*(~?\w+)\s*\(", text):
            if _opens_a_body(text, m.end() - 1):
                defined.add(m.group(1))

    owners = {}
    site = {}
    for path, text in ctx.stripped.items():
        if not path.endswith((".h", ".hpp", ".inl")):
            continue
        for cls, body, offset in _class_bodies(text):
            for m in MEMBER_DECL_RE.finditer(body):
                name = m.group(1)
                # A name starting with Cv is a type the regex mistook for a name.
                if name in MEMBER_DECL_SKIP or name.startswith("Cv"):
                    continue
                # Pure virtuals are called through the base on purpose.
                owners.setdefault(name, set()).add(
                    "<pure>" if m.group(3) else cls)
                site.setdefault(name, (path, line_of(text, offset + m.start())))

    out = {}
    for name, cls_set in owners.items():
        if "<pure>" in cls_set or len(cls_set) != 1 or name in defined:
            continue
        path, line = site[name]
        out[name] = (next(iter(cls_set)), path, line)
    ctx._undefined_members = out
    return out


def check_undefined_member_calls(files, ctx):
    """A call to a member function that is declared but never defined.

    This is the `getOwningCity` bug: CvPlot.h declares it, nothing defines it,
    so the call compiles and the DLL fails to link. Nothing else here catches
    that -- the name resolves, the types are right, and the header reads as if
    the function exists.

    The fix is almost always a different name that does exist
    (`getWorkingCity`), so the finding names the dead declaration's own line.
    """
    undefined = _undefined_members(ctx)
    if not undefined:
        return []
    call_re = re.compile(r"(?:->|\.|::)\s*(%s)\s*\("
                         % "|".join(re.escape(n) for n in sorted(undefined)))
    issues = []
    for path in files:
        text = ctx.stripped.get(path)
        if text is None:
            continue
        for m in call_re.finditer(text):
            name = m.group(1)
            cls, decl_path, decl_line = undefined[name]
            issues.append(Issue("FAIL", path, line_of(text, m.start()),
                "`%s` is declared in %s:%d (%s) but defined nowhere in the "
                "tree -- this call compiles and fails at link"
                % (name, os.path.relpath(decl_path, REPO_ROOT).replace("\\", "/"),
                   decl_line, cls)))
    return issues


def _private_static_members(ctx):
    """{class: ({private or protected member names}, {friend class names})} from the headers.

    A `class` body starts private; `public:`, `protected:` and `private:` at the
    body's own depth switch it. Only declarations at that depth count, so a
    `return Foo();` inside an inline body is not mistaken for one. A name with
    any public overload is left out (CvUnitCombat::ApplyNuclearExplosionDamage
    has one of each), and so are constructors and destructors.
    """
    cached = getattr(ctx, "_private_members", None)
    if cached is not None:
        return cached
    out = {}
    label_re = re.compile(r"\b(public|protected|private)\s*:(?!:)")
    for path, text in ctx.stripped.items():
        if not path.endswith((".h", ".hpp", ".inl")):
            continue
        for cls, body, offset in _class_bodies(text):
            hidden, friends = out.setdefault(cls, (set(), set()))
            for fm in re.finditer(r"\bfriend\s+(?:class\s+)?(\w+)", body):
                friends.add(fm.group(1))
            # access in force at each depth-1 position
            events = []
            depth = 0
            for i, ch in enumerate(body):
                if ch == "{":
                    depth += 1
                elif ch == "}":
                    depth -= 1
                events.append(depth)
            sections = [(m.start(), m.group(1)) for m in label_re.finditer(body) if events[m.start()] == 1]
            public = set()
            for m in MEMBER_DECL_RE.finditer(body):
                if events[m.start()] != 1 or m.group(1) == cls:
                    continue
                access = "private"
                for pos, label in sections:
                    if pos < m.start():
                        access = label
                if access == "public":
                    public.add(m.group(1))
                else:
                    hidden.add(m.group(1))
            hidden -= public
    ctx._private_members = out
    return out


# Calls through the global accessors, whose class is known: `GC.getDefineINT(...)` is a CvGlobals call
# (CvTradeClasses.cpp did that, and getDefineINT is protected: C2248 in CI). Longest receiver first.
ACCESSOR_CALL_RES = [
    (re.compile(r"\bGC\s*\.\s*getGame\s*\(\s*\)\s*\.\s*(\w+)\s*\("), "CvGame"),
    (re.compile(r"\bGC\s*\.\s*getMap\s*\(\s*\)\s*\.\s*(\w+)\s*\("), "CvMap"),
    (re.compile(r"\b(?:GC|gGlobals)\s*\.\s*(\w+)\s*\("), "CvGlobals"),
]


def check_private_member_calls(files, ctx):
    """`CvX::Name(...)` called from outside class CvX when Name is private or protected.

    This is the CvBarbarians::DoCampBuiltByPlayer bug: the declaration went in
    next to a private helper, CvPlot.cpp called it, and the DLL failed to
    compile in CI with C2248. Checked: explicitly qualified calls, and calls
    through the global accessors whose class is known (ACCESSOR_CALL_RES:
    `GC.`, `GC.getGame().`, `GC.getMap().`), since `p->Name()` says nothing
    about p's class. A call inside a member function of the same class (or of
    a friend) is fine.
    """
    hidden = _private_static_members(ctx)
    if not hidden:
        return []
    issues = []
    call_re = re.compile(r"\b(Cv\w+)\s*::\s*(\w+)\s*\(")
    def_re = re.compile(r"^[^\s#][^\n;]*?\b(\w+)\s*::\s*~?\w+\s*\(", re.M)
    for path in files:
        text = ctx.stripped.get(path)
        if text is None or not path.endswith((".cpp", ".inl")):
            continue
        defs = [(m.start(), m.group(1)) for m in def_re.finditer(text) if _opens_a_body(text, m.end() - 1)]
        calls = [(m, m.group(1), m.group(2), True) for m in call_re.finditer(text)]
        for accessor_re, accessor_cls in ACCESSOR_CALL_RES:
            calls += [(m, accessor_cls, m.group(1), False) for m in accessor_re.finditer(text)]
        seen = set()
        for m, cls, name, qualified in sorted(calls, key=lambda c: c[0].start()):
            if cls not in hidden or name not in hidden[cls][0] or name == cls:
                continue
            if (m.end(), name) in seen:
                continue  # one report per call, should two patterns ever match the same one
            seen.add((m.end(), name))
            if qualified and _opens_a_body(text, m.end() - 1):
                continue  # its own definition
            owner = None
            for pos, c in defs:
                if pos <= m.start():
                    owner = c
                else:
                    break
            if owner == cls or owner in hidden[cls][1]:
                continue
            issues.append(Issue("FAIL", path, line_of(text, m.start()),
                "`%s::%s` is private or protected in %s, so this call from %s fails to compile "
                "(C2248) -- declare it under public: if other classes need it%s"
                % (cls, name, cls, owner or "outside any member function",
                   "" if qualified else " (or add a public getter, as CvGlobals does for defines)")))
    return issues


def check_lua_optional_arg_after_push(files, ctx):
    """A Lua binding that reads an optional argument after pushing onto the stack.

    `luaL_opt*(L, N, default)` reads argument N or the default when the caller
    passed fewer than N. Once the binding has pushed something (its result
    table, a value), an absent argument's slot holds that pushed value, so the
    read sees it instead of "none": luaL_optint raises "bad argument #N (number
    expected, got table)" and the binding fails whenever it is called without
    the argument. This was Game.GetAvailablePantheonBeliefs() in 9.2.0. Read
    the arguments first, then push.
    """
    issues = []
    fn_re = re.compile(r"^\s*int\s+(CvLua\w+)::(l\w+)\s*\(\s*lua_State\s*\*\s*L\s*\)", re.M)
    push_re = re.compile(r"\b(lua_createtable|lua_newtable|lua_push\w+)\s*\(\s*L\b")
    opt_re = re.compile(r"\b(luaL_opt\w+)\s*\(\s*L\s*,\s*(\d+)")
    for path in files:
        text = ctx.stripped.get(path)
        if text is None or not path.endswith(".cpp"):
            continue
        for m in fn_re.finditer(text):
            body = _function_body(text, m.end())
            if body is None:
                continue
            o = text.find("{", m.end())
            push = push_re.search(body)
            if push is None:
                continue
            for opt in opt_re.finditer(body, push.end()):
                if int(opt.group(2)) <= 0:
                    continue
                issues.append(Issue("FAIL", path, line_of(text, o + opt.start()),
                    "%s::%s reads optional argument %s with %s after %s pushed onto the stack: "
                    "called without it, that index holds the pushed value and the call raises "
                    "\"bad argument\" -- read the arguments before the first push"
                    % (m.group(1), m.group(2), opt.group(2), opt.group(1), push.group(1))))
    return issues


CHECKS = [
    check_undeclared_identifiers,
    check_unknown_feature_flags,
    check_serialization_symmetry,
    check_undefined_member_calls,
    check_private_member_calls,
    check_lua_optional_arg_after_push,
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

    # 7. _Defines.h is read the way the compiler reads it
    defines = ("#ifndef DEFINES_LIST\n#define DEFINES_LIST\n"
               "/*\n#define AUI_UNIT_MOVEMENT_FIX_BAD_ALLOWS_WATER_WALK_CHECK\n*/\n"
               "//#define AUI_ASTAR_MINOR_OPTIMIZATION\n"
               "#define SNOWVE_ALL_TERRAIN_UNITS_END_TURN_ON_WATER\n#endif\n")
    fruity = "#ifdef FRUITY_DEFINES_LIST\n#define FRUITY_DEFINES_LIST\n#define FRUITY_TRADITION_LANDED_ELITE\n#endif\n"
    live, known = parse_defines([defines, fruity])
    want_live = {"DEFINES_LIST", "SNOWVE_ALL_TERRAIN_UNITS_END_TURN_ON_WATER"}
    good = live == want_live and {"AUI_UNIT_MOVEMENT_FIX_BAD_ALLOWS_WATER_WALK_CHECK",
                                  "AUI_ASTAR_MINOR_OPTIMIZATION",
                                  "FRUITY_TRADITION_LANDED_ELITE"} <= known
    if not good: ok = False
    print("   defines/comment+ifdef-aware  live=%s  %s"
          % (sorted(live), "ok" if good else "MISFIRE"))

    # 8. #if expressions are evaluated, not assumed live
    j = {"ON": True, "OFF": False}.get
    cases = (("defined(ON) || defined(OFF)", True), ("defined(OFF) || defined (OFF)", False),
             ("!defined(ON)", False), ("defined OFF && defined(UNKNOWN)", False),
             ("defined(OFF) || defined(UNKNOWN)", None), ("_MSC_VER >= 1400", None),
             ("(defined(ON) && !defined(OFF))", True), ("0", False))
    bad_cases = [(e, w, eval_condition(e, j)) for e, w in cases if eval_condition(e, j) is not w]
    if bad_cases: ok = False
    print("   eval_condition/%d cases       %s" % (len(cases), "ok" if not bad_cases else "MISFIRE %s" % bad_cases))

    # 9. the bFromPlotIsWater bug (7cd1e8d2): a live #if branch uses a local
    #    that is only declared under flags that are all off
    def heli(cond):
        return ("int PathCost(CvPlot* pFromPlot, CvPlot* pToPlot)\n{\n"
                "#if defined(AUI_ASTAR_MINOR_OPTIMIZATION) || defined(AUI_UNIT_MOVEMENT_FIX_BAD_ALLOWS_WATER_WALK_CHECK)\n"
                "\tbool bFromPlotIsWater = !pFromPlot->IsAllowsWalkWater();\n#endif\n"
                "#if defined(SNOWVE_ALL_TERRAIN_UNITS_END_TURN_ON_WATER)\n"
                "\tif(%s) { }\n"
                "#elif defined(AUI_UNIT_MOVEMENT_FIX_BAD_ALLOWS_WATER_WALK_CHECK)\n"
                "\tif(!bFromPlotIsWater) { }\n"
                "#else\n\tif(!pFromPlot->isWater()) { }\n#endif\n\treturn 0;\n}\n" % cond)
    for label, cond, expect in (("good", "!pFromPlot->isWater()", 0), ("bad", "!bFromPlotIsWater", 1)):
        ctx = Context({"CvAStar.cpp": heli(cond)}, macros=live, known_flags=known)
        found = check_undeclared_identifiers(["CvAStar.cpp"], ctx)
        n = len([i for i in found if i.level == "FAIL"])
        got = "ok" if n == expect and len(found) == n else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   live_decls/bFromPlotIsWater-%-4s found=%d  %s" % (label, len(found), got))

    # 10. declarations the regex used to miss: after `const`, macro parameters
    src = ('static const char* const kSentryKey = "x";\nvoid f() { g(kSentryKey); }\n'
           '#define SetAtGrow(kArray, iIdx, kValue)\\\n\tkArray[iIdx] = kValue;\n')
    n = len(check_undeclared_identifiers(["d.cpp"], Context({"d.cpp": src})))
    got = "ok" if n == 0 else "MISFIRE"
    if got == "MISFIRE": ok = False
    print("   decls/const+macro-params     found=%d  %s" % (n, got))

    # 11. unknown feature flags
    src = ("#ifdef SNOWVE_ALL_TERRAIN_UNITS_END_TURN_ON_WATER\n#endif\n"
           "#if defined(AUI_UNIT_MOVEMENT_FIX_BAD_ALLOWS_WATER_WALK_CHECK) || defined(AUI_USE_SFMT_RNG)\n#endif\n"
           "#ifdef _DEBUG\n#endif\n#ifndef CVUNIT_H\n#endif\n")
    for label, extra, expect in (("good", "", 0),
                                 ("bad", "#ifdef SNOWVE_ALL_TERRAIN_UNIT_END_TURN_ON_WATER\n#endif\n", 1),
                                 ("bad-if", "#elif defined (SNOWVE_HOVERING_UNIT_NEVER_EMBARK)\n", 1)):
        ctx = Context({"f.cpp": src + extra}, macros=live, known_flags=known)
        n = len(check_unknown_feature_flags(["f.cpp"], ctx))
        got = "ok" if n == expect else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   unknown_feature_flags/%-6s found=%d  %s" % (label, n, got))

    # 12. --staged keeps only findings on staged lines
    diff = ("diff --git a/x.cpp b/x.cpp\n@@ -10,0 +11,2 @@ void f()\n+a\n+b\n"
            "@@ -40 +42 @@\n-c\n+d\n@@ -50,3 +53,0 @@\n-e\n")
    changed = {"x.cpp": parse_changed_lines(diff)}
    kept = only_changed_lines([Issue("FAIL", "x.cpp", 11, ""), Issue("FAIL", "x.cpp", 13, ""),
                               Issue("FAIL", "x.cpp", 42, ""), Issue("FAIL", "x.cpp", 0, ""),
                               Issue("FAIL", "y.cpp", 11, "")], changed)
    good = changed["x.cpp"] == {11, 12, 42} and [i.line for i in kept] == [11, 42, 0]
    if not good: ok = False
    print("   staged/changed-lines-only    %s" % ("ok" if good else "MISFIRE %s" % changed))

    # 13. bracket balance ignores disabled branches, so resolving an #ifdef
    #     whose branches each hold half of a brace pair is not a dropped bracket
    j = {"AUI_OFF": False}.get
    before = "#ifdef AUI_OFF\n\tif(a) {\n#else\n\tif(b) {\n#endif\n\t}\n"
    after = "\tif(b) {\n\t}\n"
    dropped = "\tif(b)\n\t}\n"
    good = (live_bracket_balance(before, j) == live_bracket_balance(after, j)
            and live_bracket_balance(dropped, j) != live_bracket_balance(after, j))
    if not good: ok = False
    print("   bracket_balance/live-only    %s" % ("ok" if good else "MISFIRE"))

    # 14. a call to a declared-but-never-defined member function
    hdr = ("class CvPlot\n{\npublic:\n\tCvCity* getWorkingCity() const;\n"
           "\tCvCity* getOwningCity() const;\n"
           "\tbool IsCity()\n\t{\n\t\treturn IsFriendlyCity() || IsEnemyCity();\n\t}\n};\n")
    impl = "CvCity* CvPlot::getWorkingCity() const\n{\n\treturn NULL;\n}\n"
    for label, call, expect in (
            ("good", "\tCvCity* p = pPlot->getWorkingCity();\n", 0),
            ("bad", "\tCvCity* p = pPlot->getOwningCity();\n", 1),
            ("bad-qualified", "\tCvCity* p = this->CvPlot::getOwningCity();\n", 1)):
        ctx = Context({"p.h": hdr, "p.cpp": impl + "void f()\n{\n" + call + "}\n"})
        n = len(check_undefined_member_calls(["p.cpp"], ctx))
        got = "ok" if n == expect else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   undefined_member_calls/%-14s found=%d  %s" % (label, n, got))
    # an inline body in the header is a definition, and `return Foo();` inside
    # one is a call, not a declaration -- neither may be reported
    ctx = Context({"q.h": hdr, "q.cpp": impl})
    stray = sorted(_undefined_members(ctx))
    if stray != ["getOwningCity"]:
        ok = False
    print("   undefined_member_calls/index         %s"
          % ("ok" if stray == ["getOwningCity"] else "MISFIRE %s" % stray))

    # 15. a qualified call to a private member from another class (C2248)
    hdr = ("class CvBarbarians\n{\npublic:\n\tstatic void DoCamps();\n"
           "private:\n\tstatic void DoCampBuiltByPlayer(CvPlot* pPlot);\n};\n")
    own = "void CvBarbarians::DoCamps()\n{\n\tCvBarbarians::DoCampBuiltByPlayer(NULL);\n}\n"
    for label, call, expect in (
            ("good", "\tCvBarbarians::DoCamps();\n", 0),
            ("bad", "\tCvBarbarians::DoCampBuiltByPlayer(this);\n", 1)):
        ctx = Context({"b.h": hdr, "b.cpp": own, "p.cpp": "bool CvPlot::changeBuildProgress(int i)\n{\n" + call + "\treturn true;\n}\n"})
        n = len(check_private_member_calls(["b.cpp", "p.cpp"], ctx))
        got = "ok" if n == expect else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   private_member_calls/%-5s found=%d  %s" % (label, n, got))

    # 16. a call to a protected CvGlobals member through GC (C2248 in CvTradeClasses.cpp)
    hdr = ("class CvGlobals\n{\npublic:\n\tinline int getTRADE_ROUTE_DURATION_QUICK()\n\t{\n\t\treturn 25;\n\t}\n"
           "protected:\n\tint getDefineINT(const char* szName, bool bReportErrors = true);\n};\n")
    own = "void CvGlobals::cacheGlobals()\n{\n\tint i = GC.getDefineINT(\"X\");\n}\n"
    for label, call, expect in (
            ("good", "\tint i = GC.getTRADE_ROUTE_DURATION_QUICK();\n", 0),
            ("bad", "\tint i = GC.getDefineINT(\"TRADE_ROUTE_DURATION_QUICK\", false);\n", 1)):
        ctx = Context({"g.h": hdr, "g.cpp": own, "t.cpp": "int CvGameTrade::GetTradeRouteDurationTurns()\n{\n" + call + "\treturn i;\n}\n"})
        n = len(check_private_member_calls(["g.cpp", "t.cpp"], ctx))
        got = "ok" if n == expect else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   private_member_calls/GC-%-5s found=%d  %s" % (label, n, got))

    # 17. a Lua binding reading an optional argument after pushing its result table
    head = "int CvLuaGame::lGetAvailablePantheonBeliefs(lua_State* L)\n{\n"
    read = "\tconst PlayerTypes ePlayer = (PlayerTypes)luaL_optint(L, 1, GC.getGame().getActivePlayer());\n"
    push = "\tlua_createtable(L, 0, 0);\n\tconst int t = lua_gettop(L);\n"
    tail = "\tlua_pushinteger(L, ePlayer);\n\treturn 1;\n}\n"
    for label, body, expect in (("good", read + push, 0), ("bad", push + read, 1)):
        ctx = Context({"l.cpp": head + body + tail})
        n = len(check_lua_optional_arg_after_push(["l.cpp"], ctx))
        got = "ok" if n == expect else "MISFIRE"
        if got == "MISFIRE": ok = False
        print("   lua_optional_arg_after_push/%-4s found=%d  %s" % (label, n, got))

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
    return _cpp_paths(out)


def _cpp_paths(names):
    # normpath: git prints forward slashes, os.walk keys use os.sep on Windows
    files = []
    for rel in names.split("\n"):
        rel = rel.strip()
        if rel.endswith((".cpp", ".h", ".hpp", ".inl")):
            p = os.path.normpath(os.path.join(REPO_ROOT, rel))
            if os.path.exists(p) and not is_vendored(p):
                files.append(p)
    return files


def parse_changed_lines(diff_text):
    """New-side line numbers touched by a `git diff -U0` of one file."""
    lines = set()
    for m in re.finditer(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@", diff_text, re.M):
        start, count = int(m.group(1)), int(m.group(2) or 1)
        lines.update(range(start, start + count))
    return lines


def git_staged():
    """(staged C++ files, {file: staged line numbers})."""
    try:
        out = subprocess.check_output(
            ["git", "diff", "--cached", "--name-only", "--diff-filter=ACMR"],
            cwd=REPO_ROOT, stderr=subprocess.PIPE).decode()
    except (subprocess.CalledProcessError, OSError):
        return [], {}
    files = _cpp_paths(out)
    changed = {}
    for p in files:
        rel = os.path.relpath(p, REPO_ROOT).replace(os.sep, "/")
        diff = subprocess.check_output(
            ["git", "diff", "--cached", "-U0", "--", rel], cwd=REPO_ROOT,
            stderr=subprocess.PIPE).decode("utf-8", errors="replace")
        changed[p] = parse_changed_lines(diff)
    return files, changed


def only_changed_lines(issues, changed):
    """Keep whole-file findings (line 0) and those on a changed line, so a
    commit is only blocked by problems it introduces, not by old ones."""
    return [i for i in issues if not i.line or i.line in changed.get(i.file, ())]


def main(argv):
    if "--self-test" in argv:
        return self_test()

    ctx = build_context()
    ctx.run_cpplint = "--cpplint" in argv

    changed_lines = None
    if "--staged" in argv:
        targets, changed_lines = git_staged()
        if not targets:
            print("no staged C++ files")
            return 0
    elif "--changed" in argv:
        targets = git_changed()
        if not targets:
            print("no changed C++ files")
            return 0
    else:
        explicit = [a for a in argv if not a.startswith("-")]
        if explicit:
            targets = [os.path.abspath(a) for a in explicit if not is_vendored(a)]
        else:
            targets = sorted(ctx.sources.keys())

    print("Scanning %d DLL source file(s) (reporting on %d)..." %
          (len(ctx.sources), len(targets)))

    issues = []
    for chk in CHECKS:
        issues.extend(chk(targets, ctx))
    if changed_lines is not None:
        issues = only_changed_lines(issues, changed_lines)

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
