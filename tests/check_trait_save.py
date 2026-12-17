#!/usr/bin/env python3
"""
check_trait_save.py -- every trait value the DLL keeps per player must survive a load.

CvPlayer::Read resets a player before it reads the save, so a member of CvPlayerTraits that Write/Read leave out
is back at its default after every load (also after a resync or a rejoin). Nothing reports that: the bonus is
silently gone until the team's next tech rebuilds the traits. Six civs lost a bonus this way (Moors, Ethiopia,
Commonwealth, Bengal, California, Bolivia) before this check existed.

A member of CvPlayerTraits passes if one of these is true:
  - Write saves it and Read loads it,
  - a CvPlayerTraits function that Read calls fills it (RefreshTraitDataNotInSave and the other Refresh... functions),
  - it is in NOT_SAVED below, with the reason.
A member that only Write or only Read handles fails too: the rest of the save would be read at the wrong place.

It reads the C++ as text, without a compiler: #ifdef lines are ignored (all branches count), and it does not check
the order of the values in Read and Write.

Usage:
    python3 tests/check_trait_save.py               # check the DLL source in the repo
    python3 tests/check_trait_save.py --self-test   # the check must fire on its fixtures

Exit code 0 = fine, 1 = a member is lost on load (or NOT_SAVED is out of date).
"""
import os
import re
import sys

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE_DIR = os.path.join(REPO_ROOT, "tools", "dll", "source", "CvGameCoreDLL_Expansion2")
CLASS = "CvPlayerTraits"

MAYA = "recomputed by ComputeMayaDate before each use"
UNUSED = "never used: its getter asks the XML entries of the player's traits directly"
ITERATOR = "only used between GetFirstFreeUnit and GetNextFreeUnit"
NOT_SAVED = {
    "m_pTraits": "pointer, set in Init",
    "m_pPlayer": "pointer, set in Init",
    "m_vLeaderHasTrait": "Read rebuilds it from the leader",
    "m_vPotentiallyActiveLeaderTraits": "Read rebuilds it from the leader",
    "m_bRandomUAStartStateProcessed": "Read derives it from the number of cities",
    "m_iBaktun": MAYA,
    "m_iKatun": MAYA,
    "m_iTun": MAYA,
    "m_iWinal": MAYA,
    "m_iKin": MAYA,
    "m_uiFreeUnitIndex": ITERATOR,
    "m_eFreeUnitPrereqTech": ITERATOR,
    "m_iInternalTradeGoldYieldChange": UNUSED,
    "m_iInternalTradeCultureYieldChange": UNUSED,
    "m_eYieldSettleUnit": UNUSED,
    "m_eFreeBuilding": UNUSED,
    "m_eFreeCapitalBuilding": UNUSED,
    "m_eFreeBuildingOnConquest": UNUSED,
}

# A statement that only puts a member back to its default does not restore anything.
DEFAULT_ONLY = re.compile(
    r"^(?:m_\w+\s*(?:\[[^\]]*\]\s*)*=\s*(?:0|0\.0f?|-1|false|NULL|yields?|NO_\w+|\(\w+\)\s*NO_\w+)"
    r"|m_\w+\s*(?:\[[^\]]*\]\s*)*\.\s*(?:clear|resize|reserve)\s*\(.*\))$", re.S)


def strip_cpp(text):
    """Blank out comments, strings and preprocessor lines."""
    text = re.sub(r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\\n])*"', " ", text, flags=re.S)
    return re.sub(r"(?m)^[ \t]*#(?:[^\n]*\\\r?\n)*[^\n]*", "", text)


def block(text, start):
    """The text between the first { at or after start and its }."""
    i = text.index("{", start)
    depth = 0
    for j in range(i, len(text)):
        if text[j] == "{":
            depth += 1
        elif text[j] == "}":
            depth -= 1
            if depth == 0:
                return text[i + 1:j]
    raise ValueError("no closing brace")


def class_members(header):
    """The m_ members declared in the class, in order. Inline function bodies and nested types don't count."""
    body = block(header, re.search(r"\bclass\s+%s\s*\{" % CLASS, header).start())
    flat, depth = [], 0
    for c in body:
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            flat.append(";")
        elif depth == 0:
            flat.append(c)
    members = []
    for declaration in "".join(flat).split(";"):
        found = re.search(r"\b(m_\w+)\s*(?:\[[^\]]*\]\s*)*$", declaration)
        if found and "(" not in declaration and found.group(1) not in members:
            members.append(found.group(1))
    return members


def function_body(source, name):
    found = re.search(r"\b%s::%s\s*\([^)]*\)\s*(?:const\s*)?\{" % (CLASS, name), source)
    return block(source, found.start()) if found else None


def filled(body):
    """The members a function body gives a value that is more than the default."""
    members = set()
    for statement in re.split(r"[;{}]", body):
        statement = statement.strip()
        if not DEFAULT_ONLY.match(statement):
            members.update(re.findall(r"\bm_\w+", statement))
    return members


def check(header, source, not_saved):
    """List of problems, one line each."""
    header, source = strip_cpp(header), strip_cpp(source)
    members = class_members(header)
    read, write = function_body(source, "Read"), function_body(source, "Write")
    if not members or read is None or write is None:
        return ["%s, its Read or its Write not found: was it renamed or moved? Update this check." % CLASS]

    loaded, saved, rebuilt = filled(read), set(re.findall(r"\bm_\w+", write)), set()
    for name in set(re.findall(r"(?<![\w.>:])([A-Z]\w+)\s*\(", read)):
        body = function_body(source, name)
        if body is not None:
            rebuilt |= filled(body)

    problems = []
    for member in members:
        if member in not_saved or member in rebuilt:
            continue
        if member in saved and member in loaded:
            continue
        if member in saved:
            problems.append("%s: Write saves it, but Read does not load it" % member)
        elif member in loaded:
            problems.append("%s: Read loads it, but Write does not save it" % member)
        else:
            problems.append("%s: lost on load. Save it in Write and Read (raise uiVersion), or if it comes only "
                            "from the XML, fill it in RefreshTraitDataNotInSave" % member)
    for member in sorted(set(not_saved) - set(members)):
        problems.append("%s: listed in NOT_SAVED, but %s has no such member; remove the entry" % (member, CLASS))
    return problems


FIXTURE_HEADER = """
class CvPlayerTraits;
class CvPlayerTraits
{
public:
	bool IsMoors() const { return m_bMoors; }
	void Read(FDataStream& kStream);
private:
	int m_iSaved; // not m_iComment;
	int m_iArray[NUM_YIELD_TYPES];
#ifdef SKIRM_TRAIT_MOORS
	bool m_bMoors;
#endif
	std::vector<int> m_aRebuilt;
	CvPlayer* m_pPlayer;
};
"""
FIXTURE_SOURCE = """
void CvPlayerTraits::Refresh() { m_aRebuilt.clear(); m_aRebuilt.push_back(1); /*MORE*/ }
void CvPlayerTraits::Read(FDataStream& kStream)
{
	if (uiVersion >= 2) { kStream >> m_iSaved; } else { m_iSaved = 0; }
	ArrayWrapper<int> kWrapper(NUM_YIELD_TYPES, m_iArray);
	kStream >> kWrapper;
	/*READ*/
	Refresh();
}
void CvPlayerTraits::Write(FDataStream& kStream)
{
	kStream << m_iSaved;
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iArray);
	/*WRITE*/
}
"""


def self_test():
    allowed = {"m_pPlayer": "pointer"}
    moors_read, moors_write = "kStream >> m_bMoors;", "kStream << m_bMoors;"

    def run(read="", write="", more="", source=FIXTURE_SOURCE, not_saved=allowed):
        source = source.replace("/*READ*/", read).replace("/*WRITE*/", write).replace("/*MORE*/", more)
        return check(FIXTURE_HEADER, source, not_saved)

    cases = [
        ("member neither saved nor rebuilt", run(), ["m_bMoors: lost on load"]),
        ("member only reset in Read", run(read="m_bMoors = false;"), ["m_bMoors: lost on load"]),
        ("member only reset in a refresh function", run(more="m_bMoors = false;"), ["m_bMoors: lost on load"]),
        ("member only written", run(write=moors_write), ["m_bMoors: Write saves it"]),
        ("member only read", run(read=moors_read), ["m_bMoors: Read loads it"]),
        ("refresh function not called by Read", run(read=moors_read, write=moors_write,
         source=FIXTURE_SOURCE.replace("	Refresh();", "")), ["m_aRebuilt: lost on load"]),
        ("outdated NOT_SAVED entry", run(read=moors_read, write=moors_write,
         not_saved=dict(allowed, m_iGone="")), ["m_iGone: listed in NOT_SAVED"]),
        ("saved and loaded", run(read=moors_read, write=moors_write), []),
        ("rebuilt by a refresh function", run(more="if (x) { m_bMoors = true; }"), []),
    ]
    failed = 0
    for name, got, expected in cases:
        ok = len(got) == len(expected) and all(g.startswith(e) for g, e in zip(got, expected))
        failed += not ok
        print("%s  %s%s" % ("ok  " if ok else "FAIL", name, "" if ok else ": got %s" % got))
    return 1 if failed else 0


def main():
    if "--self-test" in sys.argv[1:]:
        return self_test()
    texts = []
    for name in ("CvTraitClasses.h", "CvTraitClasses.cpp"):
        with open(os.path.join(SOURCE_DIR, name), encoding="utf-8", errors="replace") as f:
            texts.append(f.read())
    problems = check(texts[0], texts[1], NOT_SAVED)
    for problem in problems:
        print("FAIL  CvTraitClasses: " + problem)
    if not problems:
        print("ok    CvTraitClasses: all %d %s members survive a load" %
              (len(class_members(strip_cpp(texts[0]))), CLASS))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
