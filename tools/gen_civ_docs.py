#!/usr/bin/env python3
"""Writes docs/Civilizations.md: every playable civilization with its leader, drafter tier, unique
ability and unique units, buildings and improvements, as the game loads them.

Reads the gameplay and text rows of Override/*.xml (the only place the game loads gameplay data from)
and the drafter's tier lists in UI/StagingRoom/SkirmCivTiers.lua. Run it after changing a civ or a tier:

    python tools/gen_civ_docs.py          # rewrite docs/Civilizations.md
    python tools/gen_civ_docs.py --check  # exit 1 if docs/Civilizations.md is out of date
"""
import argparse
import os
import re
import sys
import xml.etree.ElementTree as ET
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OVERRIDE = os.path.join(ROOT, "Override")
TIERS_LUA = os.path.join(ROOT, "UI", "StagingRoom", "SkirmCivTiers.lua")
OUT = os.path.join(ROOT, "docs", "Civilizations.md")

TABLES = {
    "Civilizations", "Civilization_Leaders", "Civilization_UnitClassOverrides",
    "Civilization_BuildingClassOverrides", "Leaders", "Leader_Traits", "Traits", "Units", "UnitClasses",
    "Buildings", "BuildingClasses", "Improvements", "Technologies", "Language_en_US",
}

TIER_NAMES = {"S": "S", "A": "A", "B": "B", "C": "C", "D": "D", "F": "F"}


def local(tag):
    return tag.rsplit("}", 1)[-1]


def is_true(value):
    return (value or "").strip().lower() in ("true", "1")


def load_rows():
    """table -> list of row dicts, after the Delete/Row/Update/Replace operations of every Override
    file in name order. Text rows are keyed by Tag; the first definition of a Tag is kept (the game
    refuses a second Row with the same Tag) unless a later Replace or Update changes it."""
    rows = defaultdict(list)
    texts = {}
    for name in sorted(os.listdir(OVERRIDE), key=str.lower):
        if not name.lower().endswith(".xml"):
            continue
        path = os.path.join(OVERRIDE, name)
        try:
            root = ET.parse(path).getroot()
        except ET.ParseError:
            continue
        for table in root:
            tname = local(table.tag)
            if tname not in TABLES:
                continue
            for op in table:
                kind = local(op.tag)
                if tname == "Language_en_US":
                    tag = op.get("Tag")
                    text = op.findtext("Text")
                    if tag is None or text is None:
                        continue
                    if kind == "Row" and tag in texts:
                        continue
                    if kind in ("Row", "Replace", "Update"):
                        texts[tag] = text
                    continue
                if kind == "Delete":
                    cond = dict(op.attrib)
                    if not cond and len(op) == 0:
                        rows[tname] = []
                    else:
                        cond.update((local(c.tag), (c.text or "").strip()) for c in op)
                        rows[tname] = [r for r in rows[tname]
                                       if not all(r.get(k) == v for k, v in cond.items())]
                elif kind in ("Row", "Replace"):
                    values = dict(op.attrib)
                    values.update((local(c.tag), (c.text or "").strip()) for c in op)
                    rows[tname].append(values)
                elif kind == "Update":
                    where = next((c for c in op if local(c.tag) == "Where"), None)
                    setv = next((c for c in op if local(c.tag) == "Set"), None)
                    if where is None or setv is None:
                        continue
                    cond = dict(where.attrib)
                    cond.update((local(c.tag), (c.text or "").strip()) for c in where)
                    new = dict(setv.attrib)
                    new.update((local(c.tag), (c.text or "").strip()) for c in setv)
                    for r in rows[tname]:
                        if all(r.get(k) == v for k, v in cond.items()):
                            r.update(new)
    return rows, texts


def load_tiers():
    """civ type -> tier letter, and the tier lists' display names."""
    with open(TIERS_LUA, encoding="utf-8") as f:
        lua = f.read()
    lua = re.sub(r"--[^\n]*", "", lua)
    civ_types = dict(re.findall(r'\["([^"]+)"\]\s*=\s*"([^"]+)"', lua))
    tiers = {}
    for letter, body in re.findall(r"M\.([SABCDF])\s*=\s*\{(.*?)\}", lua, re.S):
        for name in re.findall(r'"([^"]+)"', body):
            if name in civ_types:
                tiers[civ_types[name]] = letter
    return tiers


ICON_WORDS = {
    "GOLD": "Gold", "PRODUCTION": "Production", "CULTURE": "Culture", "FOOD": "Food",
    "RESEARCH": "Science", "PEACE": "Faith", "HAPPINESS_1": "Happiness", "HAPPINESS_4": "Unhappiness",
    "TOURISM": "Tourism", "GOLDEN_AGE": "Golden Age", "GREAT_PEOPLE": "Great People",
    "STRENGTH": "Combat Strength", "RANGE_STRENGTH": "Ranged Combat Strength", "MOVES": "Movement",
    "INFLUENCE": "Influence", "CITIZEN": "Citizen", "CAPITAL": "Capital",
}


class Texts:
    def __init__(self, texts):
        self.texts = texts

    def raw(self, key, depth=0):
        text = self.texts.get(key)
        if text is None:
            return None
        if depth < 5:
            text = re.sub(r"\{(TXT_KEY_[A-Z0-9_]+)\}",
                          lambda m: self.raw(m.group(1), depth + 1) or m.group(0), text)
        return text

    def get(self, key, block=False):
        """The English text of key, with the game's markup turned into plain Markdown."""
        if not key or key == "NULL":
            return ""
        text = self.raw(key)
        if text is None:
            # The game shows a key without a text row as it is; some rows name things in plain text.
            if key.startswith("TXT_KEY_"):
                return ""
            text = key
        return clean(text, block)

    def name(self, key):
        """A unit's, building's or civ's name, without the asterisk that marks national wonders."""
        return self.get(key).replace("\*", "").strip()


def clean(text, block=False):
    text = text.replace("\r", "")
    text = re.sub(r"\[COLOR_[A-Z_0-9]*\]|\[ENDCOLOR\]", "", text)
    text = text.replace("[ICON_BULLET]", "\n- " if block else "; ")
    text = text.replace("[TAB]", " ")
    text = re.sub(r"(\[NEWLINE\]\s*)+", "\n\n" if block else " ", text)
    # An icon in front of its own word ("[ICON_GOLD] Gold") is dropped; an icon on its own becomes the word.
    def icon(m):
        name, rest = m.group(1), m.group(2)
        word = ICON_WORDS.get(name)
        if name.startswith("RES_"):
            word = name[4:].replace("_", " ").title()
        if word is None:
            return rest
        if rest.lstrip().lower().startswith(word.split()[0].lower()):
            return rest
        return word + rest
    text = re.sub(r"\[ICON_([A-Z0-9_]+)\]( ?[^\[\s]*)", icon, text)
    text = re.sub(r"\[[A-Z_0-9]+\]", "", text)
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r" +([.,;:])", r"\1", text)
    text = re.sub(r"(?<!\n)\n- ", "\n\n- ", text) if block else text
    text = "\n".join(line.strip() for line in text.split("\n"))
    # "* National Wonder (...)": the asterisk the game puts after a national wonder's name.
    text = re.sub(r"(?m)^\* ", "", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    text = text.strip(" ;\n")
    text = re.sub(r"([*_])", r"\\\1", text) if "*" in text or "_" in text else text
    return text


def anchor(title):
    """GitLab's heading anchor."""
    a = title.strip().lower()
    a = re.sub(r"[^\w\- ]", "", a)
    return a.replace(" ", "-")


def build():
    rows, texts = load_rows()
    t = Texts(texts)
    tiers = load_tiers()

    def index(table, key="Type"):
        return dict((r.get(key), r) for r in rows[table])

    def group(table, key="CivilizationType"):
        out = defaultdict(list)
        for r in rows[table]:
            out[r.get(key)].append(r)
        return out

    units, unit_classes = index("Units"), index("UnitClasses")
    buildings, building_classes = index("Buildings"), index("BuildingClasses")
    leaders, traits, techs = index("Leaders"), index("Traits"), index("Technologies")
    civ_leaders, leader_traits = group("Civilization_Leaders"), group("Leader_Traits", "LeaderType")
    unit_over, building_over = group("Civilization_UnitClassOverrides"), group("Civilization_BuildingClassOverrides")
    improvements = defaultdict(list)
    for r in rows["Improvements"]:
        if is_true(r.get("SpecificCivRequired")) and r.get("CivilizationType"):
            improvements[r["CivilizationType"]].append(r)

    def default_name(classes, objects, class_type):
        c = classes.get(class_type) or {}
        default = objects.get(c.get("DefaultUnit") or c.get("DefaultBuilding") or "")
        if default:
            return t.name(default.get("Description"))
        return t.name(c.get("Description")) or class_type

    def tech_name(type_):
        tech = techs.get(type_)
        return t.name(tech.get("Description")) if tech else ""

    def unit_stats(u, base):
        parts = []
        for col, label in (("Combat", "Combat Strength"), ("RangedCombat", "Ranged Strength"),
                           ("Moves", "Moves"), ("Cost", "Cost")):
            v = u.get(col)
            if v in (None, "", "0") or v.startswith("-"):
                continue
            b = base.get(col) if base else None
            if b not in (None, "", "0") and b != v:
                parts.append("%s %s (%s)" % (label, v, b))
            else:
                parts.append("%s %s" % (label, v))
        tech = tech_name(u.get("PrereqTech"))
        if tech:
            parts.append("needs %s" % tech)
        return ", ".join(parts)

    def help_text(obj):
        for col in ("Help", "Strategy"):
            text = t.get(obj.get(col), block=True)
            if text:
                return text
        return ""

    civs = []
    for civ in rows["Civilizations"]:
        if not is_true(civ.get("Playable")):
            continue
        name = t.name(civ.get("ShortDescription")) or civ.get("Type")
        civs.append((name, civ))
    civs.sort(key=lambda x: x[0].lower())
    # zz civs: unused civs, renamed "zz..." so they sort last in the lobby and left out of the tier lists.
    unused = [name[2:] for name, _ in civs if name.startswith("zz")]
    civs = [(name, civ) for name, civ in civs if not name.startswith("zz")]

    out = []
    out.append("# Skirmish Mod - Civilizations\n")
    out.append("Every civilization you can play in the Skirmish Mod: its leader, unique ability, unique units, "
               "buildings and improvements, and its tier in the lobby's civ drafter.\n")
    out.append("**This page is generated** from the game's data (`Override/*.xml`) and the drafter's tier lists "
               "(`UI/StagingRoom/SkirmCivTiers.lua`) by `tools/gen_civ_docs.py`. Do not edit it by hand; run "
               "`python tools/gen_civ_docs.py` after changing a civ or a tier.\n")
    out.append("**Drafter tier** is the list the drafter draws the civ from: S strongest, then A, B, C, D and F. "
               "A civ that is in none of them can still be picked by hand, but the drafter never offers it.\n")
    out.append("**Unit stats** show the unique unit's values, with the unit it replaces in brackets where they differ. "
               "Costs are before game speed.\n")

    counts = defaultdict(int)
    for _, civ in civs:
        counts[tiers.get(civ["Type"], "-")] += 1
    summary = ", ".join("%s: %d" % (k, counts[k]) for k in "SABCDF" if counts[k])
    if counts["-"]:
        summary += ", not drafted: %d" % counts["-"]
    out.append("**%d civilizations** (%s).\n" % (len(civs), summary))

    out.append("## Table of Contents\n")
    for i, (name, civ) in enumerate(civs, 1):
        tier = tiers.get(civ["Type"])
        out.append("%d. [%s](#%s)%s" % (i, name, anchor(name), " (%s)" % tier if tier else ""))
    out.append("")

    for name, civ in civs:
        ctype = civ["Type"]
        out.append("---\n")
        out.append("## %s\n" % name)
        leader_rows = [leaders.get(r.get("LeaderheadType")) for r in civ_leaders[ctype]]
        leader_rows = [l for l in leader_rows if l]
        out.append("**Leader**: %s  " % (", ".join(t.name(l.get("Description")) for l in leader_rows) or "?"))
        tier = tiers.get(ctype)
        out.append("**Drafter tier**: %s\n" % (tier if tier else "not drafted"))

        for l in leader_rows:
            for lt in leader_traits[l["Type"]]:
                trait = traits.get(lt.get("TraitType"))
                if not trait:
                    continue
                out.append("### Unique Ability: %s\n" % (t.get(trait.get("ShortDescription")) or trait["Type"]))
                out.append(t.get(trait.get("Description"), block=True) + "\n")

        ubs = [r for r in building_over[ctype] if r.get("BuildingType") not in (None, "", "NULL")]
        blocked = [r for r in building_over[ctype] if r.get("BuildingType") in (None, "", "NULL")]
        uus = [r for r in unit_over[ctype] if r.get("UnitType") not in (None, "", "NULL")]
        uis = improvements[ctype]

        if uus:
            out.append("### Unique Unit%s\n" % ("s" if len(uus) > 1 else ""))
            for r in uus:
                u = units.get(r["UnitType"])
                if not u:
                    continue
                cls = unit_classes.get(r.get("UnitClassType")) or {}
                base = units.get(cls.get("DefaultUnit") or "")
                base_name = t.name(base.get("Description")) if base else default_name(unit_classes, units, r.get("UnitClassType"))
                out.append("#### %s (replaces %s)\n" % (t.name(u.get("Description")) or u["Type"], base_name))
                stats = unit_stats(u, base)
                if stats:
                    out.append("*%s*\n" % stats)
                text = help_text(u)
                if text:
                    out.append(text + "\n")

        if ubs:
            out.append("### Unique Building%s\n" % ("s" if len(ubs) > 1 else ""))
            for r in ubs:
                b = buildings.get(r["BuildingType"])
                if not b:
                    continue
                base_name = default_name(building_classes, buildings, r.get("BuildingClassType"))
                out.append("#### %s (replaces %s)\n" % (t.name(b.get("Description")) or b["Type"], base_name))
                cls = building_classes.get(r.get("BuildingClassType")) or {}
                base = buildings.get(cls.get("DefaultBuilding") or "")
                stats = []
                if b.get("Cost") not in (None, "", "0", "-1"):
                    if base and base.get("Cost") not in (None, "", b.get("Cost")):
                        stats.append("Cost %s (%s)" % (b["Cost"], base["Cost"]))
                    else:
                        stats.append("Cost %s" % b["Cost"])
                tech = tech_name(b.get("PrereqTech"))
                if tech:
                    stats.append("needs %s" % tech)
                if stats:
                    out.append("*%s*\n" % ", ".join(stats))
                text = help_text(b)
                if text:
                    out.append(text + "\n")

        if uis:
            out.append("### Unique Improvement%s\n" % ("s" if len(uis) > 1 else ""))
            for imp in uis:
                out.append("#### %s\n" % (t.name(imp.get("Description")) or imp["Type"]))
                text = help_text(imp)
                if text:
                    out.append(text + "\n")

        if blocked:
            names = ", ".join(default_name(building_classes, buildings, r.get("BuildingClassType")) for r in blocked)
            out.append("**Cannot build**: %s\n" % names)

    if unused:
        out.append("---\n")
        out.append("## Unused civilizations\n")
        out.append("Still in the game's data, but named \"zz...\" (listed last in the lobby) and never drafted: %s.\n"
                   % ", ".join(sorted(unused, key=str.lower)))

    return "\n".join(out).rstrip() + "\n"


def main():
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--check", action="store_true", help="exit 1 if the page is out of date")
    args = p.parse_args()
    text = build()
    if args.check:
        try:
            with open(OUT, encoding="utf-8") as f:
                current = f.read().replace("\r", "")
        except OSError:
            current = ""
        if current != text:
            print("docs/Civilizations.md is out of date: run python tools/gen_civ_docs.py")
            return 1
        return 0
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("wrote %s" % os.path.relpath(OUT, ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
