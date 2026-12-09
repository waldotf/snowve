#!/usr/bin/env python3
"""
verify_xml.py -- structural / load-safety checks for the mod's XML.
Taken from megawac1/snowve (snowve-dev, tests/verify_xml.py); the Snowve-only checks (omitted
true booleans, civ drafter list) are left out: the skirm DLL stores the declared defaults.

Civ5 imports these files as a database: <Table name="X"> declares a schema,
then a sibling <X> element holds <Row> inserts (plus <Delete>/<Update>/<Replace>
directives). A file can be perfectly well-formed XML and STILL break the game,
because things like "a <Row> nested inside another <Row>" or "a row meant for
one table ending up inserted into a different table" are syntactically legal
XML but semantically wrong for this import format. `xml.etree`/`lxml` alone
will not catch those -- that's what this script is for.

It grew directly out of two real incidents (see Claude.md, "Anchor-based Row
insertion" and "Game Variants system"):
  1. Nan Madol / Maragheh: a Row got inserted *inside* the previous row's
     closing tag because the edit anchored on trailing field text instead of
     `</Row>`. Well-formed XML, broken Civilopedia.
  2. Game Variants (commit 9c1c3f88, reverted): an insertion anchored on a
     generic, non-unique string (`<ID>55</ID>`, a bare `<!-- -->` comment) and
     sprayed the same row into ~20 unrelated tables across the file.

Usage:
    python3 tests/verify_xml.py                 # check every .xml in the repo
    python3 tests/verify_xml.py path/to/a.xml b.xml   # check specific files
    python3 tests/verify_xml.py --changed        # check files git reports as changed
    python3 tests/verify_xml.py --self-test      # each check with a fixture must fire on it

Exit code is 0 if there are no FAILs (WARNs are fine -- they usually mean "this
references base-game content we can't verify offline"). Non-zero if any FAIL.

Extending this file: as you (Claude) discover a new way the XML can silently
break the game, add a new `def check_*(files, ctx) -> list[Issue]` function
and register it in CHECKS below, rather than bolting special cases onto an
existing check. Keep each check narrowly named after the failure it catches.
"""

import os
import re
import sys
import subprocess
from collections import defaultdict, namedtuple

try:
    from lxml import etree as LET
    HAVE_LXML = True
except ImportError:
    HAVE_LXML = False

import xml.etree.ElementTree as ET

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

Issue = namedtuple("Issue", ["level", "file", "line", "message"])  # level: "FAIL" | "WARN"

# A "Type"-shaped value: ALL_CAPS_WITH_UNDERSCORES, e.g. COLOR_PLAYER_MACEDON_ICON.
# Used to recognize likely cross-table pointers even in columns that don't
# formally declare reference="Table(Col)" -- this schema doesn't always
# declare it for genuine pointers (e.g. PlayerColors.PrimaryColor -> Colors
# (Type) has no reference= attribute at all, confirmed while investigating
# the Macedon Colors finding below).
TYPE_LIKE_RE = re.compile(r"^[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+$")

# ModBuddy-generated scaffold files: never loaded in-game (not wired into any
# ActionGroup/.modinfo), full of intentional blank Tag="" / Text placeholders
# for translators to fill in later. Excluded by exact relative path rather
# than a "template" name heuristic, since a real gameplay file could
# legitimately have "template" in its name.
# (The one such file, No Quitters' xml_localization_template.xml, was deleted with the rest
# of Mods/' unloaded gameplay data; the set is kept for the next one.)
# Workshop source files use their own mod schemas. They are retained for
# provenance, outside the installed pack. The imported rows in Override/ are
# still checked against the pack schema.
EXCLUDED_RELATIVE_PATHS = {
    os.path.normpath("tools/civart/warhammer/workshop/ogres/XML/Buildings/Workshop_Civ5Buildings.xml"),
    os.path.normpath("tools/civart/warhammer/workshop/ogres/XML/Improvements/Workshop_Civ5Improvements.xml"),
}


# ---------------------------------------------------------------------------
# File discovery
# ---------------------------------------------------------------------------

def is_excluded(path):
    rel = os.path.normpath(os.path.relpath(path, REPO_ROOT))
    return rel in EXCLUDED_RELATIVE_PATHS


def find_all_xml_files():
    out = []
    for dirpath, dirnames, filenames in os.walk(REPO_ROOT):
        dirnames[:] = [d for d in dirnames if d != ".git"]
        for fn in filenames:
            if fn.lower().endswith(".xml"):
                full = os.path.join(dirpath, fn)
                if not is_excluded(full):
                    out.append(full)
    return sorted(out)


def find_changed_xml_files():
    try:
        out = subprocess.run(
            ["git", "diff", "--name-only", "HEAD"],
            cwd=REPO_ROOT, capture_output=True, text=True, timeout=30,
        ).stdout
        out += subprocess.run(
            ["git", "diff", "--name-only", "--cached"],
            cwd=REPO_ROOT, capture_output=True, text=True, timeout=30,
        ).stdout
    except Exception as e:
        print("warning: could not run git to find changed files: %s" % e, file=sys.stderr)
        return []
    files = set()
    for line in out.splitlines():
        line = line.strip()
        if line.lower().endswith(".xml"):
            full = os.path.join(REPO_ROOT, line)
            if os.path.exists(full):
                files.add(full)
    return sorted(files)


# ---------------------------------------------------------------------------
# Parsing helpers
# ---------------------------------------------------------------------------

def parse_file(path):
    """Returns (tree_root, parse_error_or_None). Prefers lxml (gives line
    numbers); falls back to stdlib ElementTree (no line numbers) if lxml is
    unavailable, so this script has no hard third-party dependency.

    A genuinely 0-byte file is treated as intentionally empty, not broken:
    this mod's Override/ folder deliberately ships hundreds of empty files
    that shadow base-game DLC XML files by name to suppress their content
    (confirmed by pattern: ~500 zero-byte files, all named after real
    Firaxis DLC XML files, same timestamp -- a deliberate convention, not
    damage). We skip these silently rather than flag Document-is-empty."""
    with open(path, "rb") as f:
        data = f.read()
    if len(data.strip()) == 0:
        return None, None
    if HAVE_LXML:
        try:
            parser = LET.XMLParser(recover=False, huge_tree=True)
            root = LET.fromstring(data, parser=parser)
            return root, None
        except LET.XMLSyntaxError as e:
            return None, str(e)
    else:
        try:
            root = ET.fromstring(data)
            return root, None
        except ET.ParseError as e:
            return None, str(e)


def line_of(elem):
    return getattr(elem, "sourceline", None) or "?"


def local_tag(elem):
    tag = elem.tag
    if not isinstance(tag, str):
        return ""
    return tag


def child_text(elem, name):
    for c in elem:
        if local_tag(c) == name:
            return (c.text or "").strip()
    return None


def row_identity(elem):
    """Best-effort human-readable label for a <Row>, for error messages."""
    for key in ("Type", "BuildingType", "ID", "Tag"):
        if key == "Tag":
            val = elem.get("Tag")
        else:
            val = child_text(elem, key)
        if val:
            return "%s=%s" % (key, val)
    # No common identity field (e.g. a composite-key junction row like
    # Resource_UnitCombatProductionCostModifiersLocal) -- fall back to the
    # first couple of child fields so the message is still useful.
    parts = []
    for c in elem:
        name = local_tag(c)
        if not name:
            continue
        parts.append("%s=%s" % (name, (c.text or "").strip()))
        if len(parts) >= 2:
            break
    return ", ".join(parts) if parts else "<unlabeled row>"


# ---------------------------------------------------------------------------
# Schema extraction: <Table name="X"><Column .../></Table> followed by <X>...
# ---------------------------------------------------------------------------

ColumnInfo = namedtuple("ColumnInfo", ["name", "type", "notnull", "unique", "primarykey", "autoincrement", "ref_table", "ref_column", "default"])


def parse_reference(ref):
    # reference="Buildings(Type)" -> ("Buildings", "Type")
    if not ref:
        return None, None
    m = re.match(r"^\s*([A-Za-z0-9_]+)\s*\(\s*([A-Za-z0-9_]+)\s*\)\s*$", ref)
    if not m:
        return None, None
    return m.group(1), m.group(2)


def extract_table_schemas(root):
    """Walk the direct children of root in order, matching each <Table
    name="X"> header to the following <X> data sibling. Returns a dict
    table_name -> {"columns": [ColumnInfo, ...], "data_elem": Element or None}.
    Tables with no matching data sibling in this file (declared but populated
    elsewhere, or vice versa) are still returned with data_elem=None."""
    schemas = {}
    pending_name = None
    pending_columns = None
    for child in root:
        tag = local_tag(child)
        if tag == "Table":
            name = child.get("name")
            columns = []
            for col in child:
                if local_tag(col) != "Column":
                    continue
                ref_table, ref_column = parse_reference(col.get("reference"))
                columns.append(ColumnInfo(
                    name=col.get("name"),
                    type=col.get("type"),
                    notnull=(col.get("notnull") == "true"),
                    unique=(col.get("unique") == "true"),
                    primarykey=(col.get("primarykey") == "true"),
                    autoincrement=(col.get("autoincrement") == "true"),
                    ref_table=ref_table,
                    ref_column=ref_column,
                    default=col.get("default"),
                ))
            if name:
                schemas.setdefault(name, {"columns": columns, "data_elem": None})
                pending_name, pending_columns = name, columns
            continue
        if pending_name is not None and tag == pending_name:
            schemas[pending_name]["data_elem"] = child
            pending_name, pending_columns = None, None
    return schemas


def key_column_of(columns):
    """Pick the column that identifies a row for humans/other tables: a
    unique text column, else a primary-key text column, else None."""
    for c in columns:
        if c.type == "text" and c.unique:
            return c
    for c in columns:
        if c.type == "text" and c.primarykey:
            return c
    return None


def required_columns_of(columns):
    # An autoincrement primary key (e.g. GameOptions.ID) is assigned by the
    # importer -- rows legitimately omit it, so it is NOT required on insert.
    # A plain reference="Table(Col)" column is NOT by itself a not-null
    # constraint (e.g. Resource_UnitCombatProductionCostModifiersLocal.
    # ObsoleteEra references Eras(Type) but is routinely left unset) --
    # only notnull/primarykey make a column mandatory. Reference *values*,
    # when present, are still validated by check_references_exist.
    return [c for c in columns if (c.notnull or c.primarykey) and not c.autoincrement]


# ---------------------------------------------------------------------------
# Checks
# ---------------------------------------------------------------------------

class Context(object):
    """Shared state across checks: parsed roots, per-table schemas, and a
    global registry of "table name -> set of key-column values seen anywhere
    in the repo", used to sanity-check cross-file references."""

    def __init__(self, files):
        self.files = files
        self.roots = {}          # path -> root element (or None if parse failed)
        self.parse_errors = {}   # path -> error string
        self.schemas = {}        # path -> {table_name: {...}}
        self.registry = defaultdict(set)  # table_name -> set of key values defined anywhere
        self.referenced = defaultdict(set)  # table_name -> set of values something references it by
        self.referenced_any = set()  # Type-like values seen in a non-key column with no declared reference=


def build_context(files):
    ctx = Context(files)
    for path in files:
        root, err = parse_file(path)
        ctx.roots[path] = root
        if err:
            ctx.parse_errors[path] = err
            continue
        if root is None:
            continue  # intentionally-empty file (see parse_file docstring)
        schemas = extract_table_schemas(root)
        ctx.schemas[path] = schemas
        for table_name, info in schemas.items():
            columns = info["columns"]
            data_elem = info["data_elem"]
            if data_elem is None:
                continue
            key_col = key_column_of(columns)
            if key_col is not None:
                for row in data_elem:
                    if local_tag(row) != "Row":
                        continue
                    val = child_text(row, key_col.name)
                    if val:
                        ctx.registry[table_name].add(val)

            # Record every Type-like value found in a non-key column,
            # independent of whether this table has a text key column at all.
            # A value that is genuinely pointed at from elsewhere (e.g.
            # PlayerColors.PrimaryColor holding a Colors row's own Type,
            # PLAYERCOLOR_X_ICON instead of the usual COLOR_PLAYER_X_ICON) is
            # corroborated as intentional, even though its own Type looks like
            # a naming outlier to check_misplaced_rows. Columns that declare
            # reference="Table(Col)" go in the table-scoped bucket; columns
            # that don't (this schema doesn't always declare real pointers,
            # see TYPE_LIKE_RE above) fall back to the wildcard bucket.
            for row in data_elem:
                if local_tag(row) != "Row":
                    continue
                for col in columns:
                    if key_col is not None and col.name == key_col.name:
                        continue  # this row's own identity, not a pointer to something else
                    val = child_text(row, col.name)
                    if not val or not TYPE_LIKE_RE.match(val):
                        continue
                    if col.ref_table:
                        ctx.referenced[col.ref_table].add(val)
                    else:
                        ctx.referenced_any.add(val)
        # Language-style rows (<Row Tag="X">...</Row>) define their own
        # registry under a synthetic "__LanguageTag__" table, since these
        # files don't declare a <Table> header for the Language tables.
        for elem in root.iter():
            if local_tag(elem) == "Row" and elem.get("Tag"):
                ctx.registry["__LanguageTag__"].add(elem.get("Tag"))
    return ctx


def check_well_formed(files, ctx):
    issues = []
    for path in files:
        if path in ctx.parse_errors:
            issues.append(Issue("FAIL", path, None, "not well-formed XML: %s" % ctx.parse_errors[path]))
    return issues


def check_row_nesting(files, ctx):
    """A <Row> whose parent is also a <Row> is syntactically legal XML but
    always a bug in this format (see module docstring, incident #1)."""
    issues = []
    for path in files:
        root = ctx.roots.get(path)
        if root is None:
            continue
        parent_map = {c: p for p in root.iter() for c in p}
        for elem in root.iter():
            if local_tag(elem) != "Row":
                continue
            parent = parent_map.get(elem)
            if parent is not None and local_tag(parent) == "Row":
                issues.append(Issue(
                    "FAIL", path, line_of(elem),
                    "<Row> (%s) is nested inside another <Row> (%s) -- almost certainly an "
                    "anchor-based insertion bug (inserted before a row's closing tag instead of after it)"
                    % (row_identity(elem), row_identity(parent)),
                ))
    return issues


def check_required_fields(files, ctx):
    """Every insert <Row> under a table must have a non-empty value for each
    notnull / primarykey / reference column that table declares."""
    issues = []
    for path in files:
        schemas = ctx.schemas.get(path)
        if not schemas:
            continue
        for table_name, info in schemas.items():
            data_elem = info["data_elem"]
            if data_elem is None:
                continue
            required = required_columns_of(info["columns"])
            if not required:
                continue
            for row in data_elem:
                if local_tag(row) != "Row":
                    continue  # <Delete>/<Update>/etc. have different rules
                for col in required:
                    val = child_text(row, col.name)
                    if not val:
                        issues.append(Issue(
                            "FAIL", path, line_of(row),
                            "<%s> row (%s) is missing required field <%s>"
                            % (table_name, row_identity(row), col.name),
                        ))
    return issues


def check_language_rows(files, ctx):
    """<Row Tag="X"> / <Replace Tag="X"> localization rows must have a
    non-empty Tag and a non-empty <Text>."""
    issues = []
    for path in files:
        root = ctx.roots.get(path)
        if root is None:
            continue
        for elem in root.iter():
            tag_name = local_tag(elem)
            if tag_name not in ("Row", "Replace", "Update"):
                continue
            tag_attr = elem.get("Tag")
            if tag_attr is None:
                continue
            if not tag_attr.strip():
                issues.append(Issue("FAIL", path, line_of(elem), "localization row has an empty Tag attribute"))
                continue
            text_val = child_text(elem, "Text")
            if text_val is None:
                issues.append(Issue(
                    "FAIL", path, line_of(elem),
                    "localization row Tag=%s has no <Text> child" % tag_attr,
                ))
    return issues


def check_language_tables_in_gameplay_files(files, ctx):
    """A file that fills gameplay tables must not also fill Language_* tables.
    The game loads such a file into the gameplay database, where the
    Language_* tables do not exist ("no such table: Language_en_US"), and
    refuses the whole file -- for Override/CIV5Units.xml that leaves an empty
    database and the game crashes when a game is set up. Texts go into the
    localization files (Override/CIV5Units_Mongol.xml). Only Override/ is
    checked: mods loaded through a .modinfo (e.g. the Workshop sources under
    tools/) may mix both."""
    issues = []
    for path in files:
        rel = os.path.normpath(os.path.relpath(path, REPO_ROOT))
        if not rel.startswith("Override" + os.sep):
            continue
        root = ctx.roots.get(path)
        if root is None or local_tag(root) != "GameData":
            continue
        tables = [local_tag(child) for child in root if isinstance(child.tag, str)]
        language = sorted(set(t for t in tables if t.startswith("Language_")))
        gameplay = sorted(set(t for t in tables if not t.startswith("Language_") and t != "Table"))
        if language and gameplay:
            issues.append(Issue(
                "FAIL", path, None,
                "fills %s and gameplay tables (%s, ...) in one file: the game refuses the whole file; "
                "move the texts to a localization file" % (", ".join(language), gameplay[0]),
            ))
    return issues


def check_references_exist(files, ctx):
    """Columns declared reference="Table(Col)" should point at a value that
    exists SOMEWHERE in the repo's own registry for that table, OR be a
    plausible base-game value we can't verify offline. We only WARN here,
    never FAIL: the base game's own tables aren't in this repo, so a real
    positive match confirms nothing is broken, but a miss is not proof of
    breakage -- just something worth a human glance."""
    issues = []
    for path in files:
        schemas = ctx.schemas.get(path)
        if not schemas:
            continue
        for table_name, info in schemas.items():
            data_elem = info["data_elem"]
            if data_elem is None:
                continue
            ref_columns = [c for c in info["columns"] if c.ref_table]
            if not ref_columns:
                continue
            for row in data_elem:
                if local_tag(row) != "Row":
                    continue
                for col in ref_columns:
                    val = child_text(row, col.name)
                    if not val:
                        continue  # already reported by check_required_fields
                    known = ctx.registry.get(col.ref_table)
                    if known is not None and val not in known:
                        issues.append(Issue(
                            "WARN", path, line_of(row),
                            "<%s> row (%s): <%s>%s</%s> references %s(%s), which this repo never "
                            "defines -- likely fine if it's base-game content, worth a glance if not"
                            % (table_name, row_identity(row), col.name, val, col.name,
                               col.ref_table, col.ref_column),
                        ))
    return issues


def check_misplaced_rows(files, ctx):
    """Incident #2 (Game Variants) produced rows that were perfectly valid in
    isolation but sprayed into the WRONG table -- e.g. a GAMEOPTION_* row
    sitting inside the Beliefs data. Rows in a table overwhelmingly tend to
    share a Type-prefix convention (BUILDING_, CIVILIZATION_, GAMEOPTION_,
    ...); a row whose prefix doesn't match the table's dominant prefix is
    exactly the shape that bug produced.

    Before flagging an outlier we check ctx.referenced: if something else in
    the repo has a reference="ThisTable(Col)" column whose value matches this
    exact row, the row is corroborated as intentionally used and NOT flagged
    -- a real anchor-spray row is an accidental orphan duplicate that nothing
    else in the database points at, whereas e.g. Colors rows named
    PLAYERCOLOR_X_ICON instead of COLOR_PLAYER_X_ICON are unconventional but
    legitimate when PlayerColors.PrimaryColor references them by that exact
    name (found via this exact check on this exact repo -- see Claude.md)."""
    issues = []
    for path in files:
        schemas = ctx.schemas.get(path)
        if not schemas:
            continue
        for table_name, info in schemas.items():
            data_elem = info["data_elem"]
            if data_elem is None:
                continue
            key_col = key_column_of(info["columns"])
            if key_col is None:
                continue
            prefixes = defaultdict(int)
            row_values = []
            for row in data_elem:
                if local_tag(row) != "Row":
                    continue
                val = child_text(row, key_col.name)
                if not val:
                    continue
                m = re.match(r"^([A-Z0-9]+)_", val)
                prefix = m.group(1) if m else None
                row_values.append((row, val, prefix))
                if prefix:
                    prefixes[prefix] += 1
            if len(row_values) < 5 or not prefixes:
                continue  # too few rows, or no prefix convention, to say anything useful
            dominant_prefix, dominant_count = max(prefixes.items(), key=lambda kv: kv[1])
            if dominant_count / float(len(row_values)) < 0.7:
                continue  # this table doesn't actually follow a single-prefix convention
            referenced_here = ctx.referenced.get(table_name, ())
            for row, val, prefix in row_values:
                if prefix == dominant_prefix:
                    continue
                if val in referenced_here or val in ctx.referenced_any:
                    continue  # corroborated: something else references it by this exact name
                issues.append(Issue(
                    "FAIL", path, line_of(row),
                    "<%s> row has %s=%s, which doesn't match this table's dominant "
                    "%s_* naming convention -- looks like a row meant for a different "
                    "table (the exact shape of the Game Variants anchor-spray bug)"
                    % (table_name, key_col.name, val, dominant_prefix),
                ))
    return issues



def check_duplicate_ids(files, ctx):
    """Two rows of a table ending up with the same ID make SQLite refuse the
    second ("PRIMARY KEY must be unique"), and the game then loads no tables at
    all: a blank Civilopedia full of "text goes here" (incident: the Han civ took
    Units 271, Builds 69 and Improvements 49, the next numbers after the highest
    explicit IDs, but rows elsewhere with no <ID> had already been auto-numbered
    onto them).

    An ID column declared primarykey + autoincrement gives an ID-less row the
    highest ID used so far + 1, so this replays every row in load order and
    reports the first row that lands on an ID already taken. Only Override/ is
    loaded into the database, and the game reads its files in name order
    (CIV5Controls.xml before CIV5Units.xml, confirmed in Database.log). A bare
    <Delete /> empties the table but not the counter."""
    issues = []
    target = set(os.path.abspath(f) for f in files)
    loaded = sorted(p for p in ctx.roots if os.sep + "Override" + os.sep in os.path.abspath(p))

    id_tables = set()
    for path in loaded:
        for table_name, info in (ctx.schemas.get(path) or {}).items():
            for col in info["columns"]:
                if col.name == "ID" and col.primarykey and col.autoincrement:
                    id_tables.add(table_name)

    taken = defaultdict(dict)   # table -> {id: (path, line, label)}
    highest = defaultdict(lambda: -1)
    for path in loaded:
        root = ctx.roots.get(path)
        if root is None:
            continue
        for block in root:
            table_name = local_tag(block)
            if table_name not in id_tables:
                continue
            for row in block:
                tag = local_tag(row)
                if tag == "Delete" and not row.attrib:
                    taken[table_name].clear()
                    continue
                if tag != "Row":
                    continue
                text = child_text(row, "ID")
                if text:
                    try:
                        row_id = int(text)
                    except ValueError:
                        continue
                else:
                    row_id = highest[table_name] + 1
                label = row_identity(row)
                if row_id in taken[table_name]:
                    other_path, other_line, other_label = taken[table_name][row_id]
                    if os.path.abspath(path) in target or os.path.abspath(other_path) in target:
                        issues.append(Issue(
                            "FAIL", path, line_of(row),
                            "<%s> row (%s) gets ID %d, already taken by (%s) at %s:%s%s -- the game refuses the row "
                            "and then loads no tables at all; use an ID above every row's, ID-less rows included"
                            % (table_name, label, row_id, other_label, os.path.relpath(other_path, REPO_ROOT),
                               other_line, "" if text else " (this row has no <ID>, so it was auto-numbered)"),
                        ))
                else:
                    taken[table_name][row_id] = (path, line_of(row), label)
                highest[table_name] = max(highest[table_name], row_id)
    return issues



def check_unknown_columns(files, ctx):
    """A <Row> child whose name is not a column of that table takes the WHOLE
    database down: SQLite rejects the INSERT, the XMLSerializer gives up on the
    file, and the game starts with no tables at all (incident: a building row
    carried over from another branch kept its <BeliefType>, a column this repo's
    Buildings table does not have, and every Civilopedia page came up blank).

    Column declarations are pooled across every file, since a table is declared
    once and written to from several, and rows are checked wherever they appear
    rather than only in the block the schema was found next to."""
    issues = []

    declared = {}
    # Every parsed file, not only the ones reported on: the pre-commit hook names just the staged
    # files, and the <Table> declarations are usually in another one.
    for path in ctx.schemas:
        for table_name, info in (ctx.schemas.get(path) or {}).items():
            declared.setdefault(table_name, set()).update(col.name for col in info["columns"])

    for path in files:
        root = ctx.roots.get(path)
        if root is None:
            continue
        for elem in root.iter():
            columns = declared.get(local_tag(elem))
            if not columns:
                continue
            for row in elem:
                if local_tag(row) != "Row":
                    continue
                for field in row:
                    name = local_tag(field)
                    # comments and processing instructions are not fields
                    if not isinstance(field.tag, str) or not name or name in columns:
                        continue
                    issues.append(Issue(
                        "FAIL", path, line_of(field),
                        "<%s> row (%s): <%s> is not a column of %s -- the game refuses the row with "
                        "\"table %s has no column named %s\" and then loads no tables at all"
                        % (local_tag(elem), row_identity(row), name, local_tag(elem),
                           local_tag(elem), name),
                    ))
    return issues

def check_line_endings(files, ctx):
    """This repo's XML is CRLF throughout; a stray bare LF is a common sign
    an edit was made with a line-based tool instead of a byte-exact one and
    is worth flagging, though it doesn't by itself break the game."""
    issues = []
    for path in files:
        try:
            with open(path, "rb") as f:
                data = f.read()
        except OSError:
            continue
        crlf = data.count(b"\r\n")
        bare_lf = len(re.findall(rb"(?<!\r)\n", data))
        if crlf > 0 and bare_lf > 0:
            issues.append(Issue(
                "WARN", path, None,
                "%d bare LF line ending(s) found in an otherwise-CRLF file "
                "(%d CRLF) -- check for accidental line-based edits" % (bare_lf, crlf),
            ))
    return issues


def skin_directories(root=None):
    """The GameplaySkin <Directory> entries of MPModsPack.Civ5Pkg, as absolute paths."""
    root = root or REPO_ROOT
    try:
        with open(os.path.join(root, "MPModsPack.Civ5Pkg"), "rb") as f:
            text = f.read().decode("utf-8", "replace")
    except OSError:
        return []
    return [os.path.join(root, d.strip().replace("\\", os.sep))
            for d in re.findall(r"<Directory>([^<]+)</Directory>", text)]


TEXT_EXTENSIONS = (".lua", ".xml", ".sql", ".txt", ".ini", ".fxsxml", ".ggxml", ".fsmxml")


def check_skin_files(files, ctx, root=None):
    """UI/, Mods/ and CultureOverview/ (the GameplaySkin directories of MPModsPack.Civ5Pkg) are
    searched by file name, so two files with one name (case ignored) anywhere in them leave it to
    chance which one the game loads. Incidents: No Quitters' CultureOverview.lua indexed controls
    CultureOverview/CultureOverview.xml does not have; Maurya's 512px Fast_Worker_256.dds beside the
    256px one the atlas row asks for. Different files with one name are a FAIL, byte-identical copies
    a WARN. The game also never loads gameplay data from these folders (only Override/), so a
    <GameData> XML or a .sql there is a FAIL: ~350 such files under Mods/ were edited to no effect
    for years. Runs on every invocation, whatever files were named."""
    import hashlib
    issues = []
    by_name = defaultdict(list)
    for d in skin_directories(root):
        for dirpath, dirnames, filenames in os.walk(d):
            dirnames[:] = [x for x in dirnames if not x.startswith(".")]
            for fn in filenames:
                full = os.path.join(dirpath, fn)
                low = fn.lower()
                by_name[low].append(full)
                if low.endswith(".sql"):
                    issues.append(Issue("FAIL", full, None, "SQL in a GameplaySkin folder is never run; "
                                        "gameplay data goes in Override/"))
                elif low.endswith(".xml"):
                    with open(full, "rb") as f:
                        head = f.read(4096)
                    if re.search(rb"<GameData[\s>]", head):
                        issues.append(Issue("FAIL", full, None, "<GameData> in a GameplaySkin folder is never "
                                            "loaded; gameplay data goes in Override/"))
    for name, paths in sorted(by_name.items()):
        if len(paths) < 2:
            continue
        # Same order on every system (os.walk order differs between Windows and Linux CI), so the
        # file reported first, and KNOWN_ISSUES, stay the same.
        paths = sorted(paths, key=lambda p: os.path.relpath(p, root or REPO_ROOT).replace(os.sep, "/").lower())
        digests = set()
        for p in paths:
            with open(p, "rb") as f:
                data = f.read()
            # Text files may be stored with LF in git and CRLF in a Windows checkout; the game
            # reads both the same, so CR does not make two copies different.
            if os.path.splitext(p)[1].lower() in TEXT_EXTENSIONS:
                data = data.replace(bytes([13]), b"")  # CR
            digests.add(hashlib.sha1(data).hexdigest())
        others = ", ".join(os.path.relpath(p, root or REPO_ROOT) for p in paths[1:])
        if len(digests) > 1:
            issues.append(Issue("FAIL", paths[0], None, "file name also used by %s, with different contents: "
                                "which one the game loads is undefined; keep one" % others))
        else:
            issues.append(Issue("WARN", paths[0], None, "identical copy at %s; one is enough" % others))
    return issues


# Findings this repo already had when the checks were taken over from megawac1/snowve
# (2026-11-18, skirm bbb82df2), most of them inherited from Malros. They are reported as WARN
# ("known") so the hook and CI stay usable; anything new still FAILs. Each entry is the reported
# file (repo-relative, '/'-separated) and a piece of the message. Fix one, then drop its entry.
KNOWN_ISSUES = [
    # An empty override of the base game's TechPopup.xml (38 bytes, since Malros 8.3.5).
    ("UI/TechTree/TechPopup.xml", "not well-formed XML"),
    # Same file name, different contents: which copy the game loads is undefined.
    ("UI/FrontEnd/FrontEnd.lua", "file name also used by"),
    ("UI/Improvements/SocialPolicyPopup.lua", "file name also used by"),
    ("Mods/Lek Mod/Civilization Art/Maori/Art/Models/Pa/PaBase01.dds", "file name also used by"),
    ("Mods/Lek Mod/Civilization Art/Maori/Art/Models/Pa/pa_01.gr2", "file name also used by"),
    ("Mods/Skirmish Mod/Civilization Art/Feline Empire/lion/black_4x4.dds", "file name also used by"),
    # Never run (SQL in a GameplaySkin folder).
    ("Mods/Lek Mod/Civilization Art/Wales/Art/Unit/US_Longbowman.sql", "SQL in a GameplaySkin folder"),
]


def collect_override_rows(ctx):
    """table name -> [(path, row element, {column: text})] for every <Row> in Override/ gameplay files."""
    rows = defaultdict(list)
    for path, root in ctx.roots.items():
        if root is None or ("%sOverride%s" % (os.sep, os.sep)) not in os.path.normpath(path):
            continue
        for table in root:
            name = local_tag(table)
            if name == "Table":
                continue
            for row in table:
                if local_tag(row) == "Row":
                    values = dict((local_tag(c), (c.text or "").strip()) for c in row)
                    rows[name].append((path, row, values))
    return rows


def check_civ_setup(files, ctx):
    """Every playable civilization needs the rows the game needs to start it: a free Settler, a free
    Palace, a free tech, a leader with a trait, city names, a player color and its icon atlases, and
    its unique units/buildings must exist. A civ without its Settler row starts without units and
    loses on the first turn (Tokugawa, 2026-12-07); an undefined AlphaIconAtlas leaves its emblem
    blank (Maori, Bolivia)."""
    rows = collect_override_rows(ctx)
    if not rows.get("Civilizations"):
        return []
    targets = set(os.path.normpath(f) for f in files)

    def types(table, column="Type"):
        return set(v.get(column) for _, _, v in rows.get(table, ()))

    def by_civ(table, column="CivilizationType"):
        out = defaultdict(list)
        for _, _, v in rows.get(table, ()):
            out[v.get(column)].append(v)
        return out

    units, buildings, leaders, traits = types("Units"), types("Buildings"), types("Leaders"), types("Traits")
    colors, atlases = types("PlayerColors"), types("IconTextureAtlases", "Atlas")
    free_units, free_buildings = by_civ("Civilization_FreeUnits"), by_civ("Civilization_FreeBuildingClasses")
    free_techs, civ_leaders = by_civ("Civilization_FreeTechs"), by_civ("Civilization_Leaders")
    city_names = by_civ("Civilization_CityNames")
    unit_overrides, building_overrides = by_civ("Civilization_UnitClassOverrides"), by_civ("Civilization_BuildingClassOverrides")
    leader_traits = by_civ("Leader_Traits", "LeaderType")

    issues = []
    for path, row, civ in rows["Civilizations"]:
        if os.path.normpath(path) not in targets or civ.get("Playable", "").lower() not in ("true", "1"):
            continue
        name = civ.get("Type")
        problems = []
        # a settling start unit may come from its own class (Golden State starts with a Pioneer)
        if not any(r.get("UnitClassType") == "UNITCLASS_SETTLER" or r.get("UnitAIType") == "UNITAI_SETTLE"
                   for r in free_units[name]):
            problems.append("no Civilization_FreeUnits Settler row (the player starts without units)")
        if not any(r.get("BuildingClassType") == "BUILDINGCLASS_PALACE" for r in free_buildings[name]):
            problems.append("no Civilization_FreeBuildingClasses Palace row")
        if not free_techs[name]:
            problems.append("no Civilization_FreeTechs row")
        if not city_names[name]:
            problems.append("no Civilization_CityNames rows")
        if not civ_leaders[name]:
            problems.append("no Civilization_Leaders row")
        for r in civ_leaders[name]:
            leader = r.get("LeaderheadType")
            if leader not in leaders:
                problems.append("leader %s is not defined" % leader)
            if not leader_traits[leader]:
                problems.append("leader %s has no Leader_Traits row" % leader)
            for t in leader_traits[leader]:
                if t.get("TraitType") not in traits:
                    problems.append("trait %s is not defined" % t.get("TraitType"))
        for r in unit_overrides[name]:
            if r.get("UnitType") not in ("", "NULL", None) and r.get("UnitType") not in units:
                problems.append("unique unit %s is not defined" % r.get("UnitType"))
        for r in building_overrides[name]:
            if r.get("BuildingType") not in ("", "NULL", None) and r.get("BuildingType") not in buildings:
                problems.append("unique building %s is not defined" % r.get("BuildingType"))
        if civ.get("DefaultPlayerColor") not in colors:
            problems.append("player color %s is not defined" % civ.get("DefaultPlayerColor"))
        for column in ("IconAtlas", "AlphaIconAtlas"):
            if civ.get(column) and civ.get(column) not in atlases:
                problems.append("%s %s has no IconTextureAtlases rows" % (column, civ.get(column)))
        for problem in problems:
            issues.append(Issue("FAIL", path, line_of(row), "%s: %s" % (name, problem)))
    return issues


def check_class_references(files, ctx):
    """Every building class and unit class a gameplay row names must be defined in BuildingClasses /
    UnitClasses. A building whose BuildingClass is missing has no class info in the DLL, and the AI's
    flavor setup dereferences it while the players are created: the game crashes while loading
    (Golden State's Silicon Valley bonus buildings with Snowve's BUILDINGCLASS_AKKAD, 2026-12-09)."""
    rows = collect_override_rows(ctx)
    if not rows.get("BuildingClasses") or not rows.get("UnitClasses"):
        return []
    targets = set(os.path.normpath(f) for f in files)
    classes = {
        "BuildingClass": set(v.get("Type") for _, _, v in rows["BuildingClasses"]),
        "UnitClass": set(v.get("Type") for _, _, v in rows["UnitClasses"]),
    }
    checks = [("Buildings", "BuildingClass", "BuildingClass"), ("Units", "Class", "UnitClass")]
    for table in rows:
        if table.startswith(("Trait_", "Building_", "Civilization_", "Unit_", "Policy_", "Belief_")):
            checks.append((table, "BuildingClassType", "BuildingClass"))
            checks.append((table, "UnitClassType", "UnitClass"))
    issues = []
    for table, column, kind in checks:
        for path, row, values in rows.get(table, ()):
            if os.path.normpath(path) not in targets:
                continue
            value = values.get(column)
            if value and value != "NULL" and value not in classes[kind]:
                issues.append(Issue("FAIL", path, line_of(row), "<%s> row (%s): <%s>%s</%s> is not a defined %s"
                                    % (table, row_identity(row), column, value, column, kind)))
    return issues


def check_portrait_index(files, ctx):
    """A row that names an IconAtlas must also give its PortraitIndex when the table's default is -1
    (Buildings, Units ...): -1 means "no icon", and the game shows an empty frame. Rows ported from a
    mod whose schema defaults it to 0 lose it when that 0 is left out (Canterbury Cathedral, Mark IV,
    Type 59, Silicon Valley, King Arthur, 2026-12-09)."""
    defaults = {}
    for path in ctx.schemas:
        for table_name, info in (ctx.schemas.get(path) or {}).items():
            for col in info["columns"]:
                if col.name == "PortraitIndex" and col.default is not None:
                    defaults[table_name] = col.default.strip()
    issues = []
    for path in files:
        root = ctx.roots.get(path)
        if root is None:
            continue
        for elem in root.iter():
            table = local_tag(elem)
            if defaults.get(table) != "-1":
                continue
            for row in elem:
                if local_tag(row) != "Row":
                    continue
                names = set(local_tag(f) for f in row if isinstance(f.tag, str))
                if "IconAtlas" in names and "PortraitIndex" not in names:
                    issues.append(Issue("FAIL", path, line_of(row),
                                        "<%s> row (%s): <IconAtlas> without <PortraitIndex>; the default -1 "
                                        "shows no icon" % (table, row_identity(row))))
    return issues


def downgrade_known(issues):
    """FAILs listed in KNOWN_ISSUES become WARNs marked as known."""
    out = []
    for issue in issues:
        rel = os.path.relpath(issue.file, REPO_ROOT).replace(os.sep, "/")
        message = issue.message.replace("\\", "/")
        # A file name used twice is reported on one of the copies and names the others in the
        # message, so an entry matches either.
        if issue.level == "FAIL" and any((rel == f or f in message) and part in issue.message
                                         for f, part in KNOWN_ISSUES):
            issue = issue._replace(level="WARN", message="(known, see KNOWN_ISSUES) " + issue.message)
        out.append(issue)
    return out


CHECKS = [
    check_well_formed,
    check_row_nesting,
    check_required_fields,
    check_language_rows,
    check_language_tables_in_gameplay_files,
    check_misplaced_rows,
    check_references_exist,
    check_unknown_columns,
    check_line_endings,
    check_duplicate_ids,
    check_skin_files,
    check_civ_setup,
    check_class_references,
    check_portrait_index,
]


# ---------------------------------------------------------------------------
# Runner
# ---------------------------------------------------------------------------

def self_test():
    """Each check that has a fixture must fire on it, and stay quiet on the fixed version."""
    import tempfile
    head = ('<?xml version="1.0" encoding="utf-8"?>\r\n<GameData>\r\n'
            '<Table name="Units">\r\n<Column name="ID" type="integer" primarykey="true" autoincrement="true" />\r\n'
            '<Column name="Type" type="text" unique="true" notnull="true" />\r\n</Table>\r\n')
    cases = [
        # explicit 3 after an ID-less row that was auto-numbered to 3
        ("check_duplicate_ids", check_duplicate_ids, True,
         head + '<Units>\r\n<Row><ID>2</ID><Type>UNIT_A</Type></Row>\r\n<Row><Type>UNIT_B</Type></Row>\r\n'
                '<Row><ID>3</ID><Type>UNIT_C</Type></Row>\r\n</Units>\r\n</GameData>\r\n'),
        ("check_duplicate_ids", check_duplicate_ids, False,
         head + '<Units>\r\n<Row><ID>2</ID><Type>UNIT_A</Type></Row>\r\n<Row><Type>UNIT_B</Type></Row>\r\n'
                '<Row><ID>4</ID><Type>UNIT_C</Type></Row>\r\n</Units>\r\n</GameData>\r\n'),
    ]
    ok = True
    for name, check, should_fire, text in cases:
        tmp = tempfile.mkdtemp()
        os.mkdir(os.path.join(tmp, "Override"))
        path = os.path.join(tmp, "Override", "fixture.xml")
        with open(path, "wb") as f:
            f.write(text.encode("utf-8"))
        ctx = build_context([path])
        fired = any(i.level == "FAIL" for i in check([path], ctx))
        good = fired == should_fire
        ok = ok and good
        print("%-4s %s on %s fixture" % ("ok" if good else "FAIL", name, "bad" if should_fire else "good"))
    # check_civ_setup: a playable civ without its free Settler row; and the complete civ
    civ_rows = ('<Civilizations><Row><Type>CIVILIZATION_X</Type><Playable>true</Playable>'
                '<DefaultPlayerColor>PLAYERCOLOR_X</DefaultPlayerColor><IconAtlas>X_ATLAS</IconAtlas></Row></Civilizations>'
                '<PlayerColors><Row><Type>PLAYERCOLOR_X</Type></Row></PlayerColors>'
                '<IconTextureAtlases><Row><Atlas>X_ATLAS</Atlas></Row></IconTextureAtlases>'
                '<Leaders><Row><Type>LEADER_X</Type></Row></Leaders><Traits><Row><Type>TRAIT_X</Type></Row></Traits>'
                '<Leader_Traits><Row><LeaderType>LEADER_X</LeaderType><TraitType>TRAIT_X</TraitType></Row></Leader_Traits>'
                '<Civilization_Leaders><Row><CivilizationType>CIVILIZATION_X</CivilizationType><LeaderheadType>LEADER_X</LeaderheadType></Row></Civilization_Leaders>'
                '<Civilization_CityNames><Row><CivilizationType>CIVILIZATION_X</CivilizationType><CityName>A</CityName></Row></Civilization_CityNames>'
                '<Civilization_FreeTechs><Row><CivilizationType>CIVILIZATION_X</CivilizationType><TechType>TECH_A</TechType></Row></Civilization_FreeTechs>'
                '<Civilization_FreeBuildingClasses><Row><CivilizationType>CIVILIZATION_X</CivilizationType><BuildingClassType>BUILDINGCLASS_PALACE</BuildingClassType></Row></Civilization_FreeBuildingClasses>')
    settler = ('<Civilization_FreeUnits><Row><CivilizationType>CIVILIZATION_X</CivilizationType>'
               '<UnitClassType>UNITCLASS_SETTLER</UnitClassType></Row></Civilization_FreeUnits>')
    for should_fire, text in ((True, civ_rows), (False, civ_rows + settler)):
        tmp = tempfile.mkdtemp()
        os.mkdir(os.path.join(tmp, "Override"))
        path = os.path.join(tmp, "Override", "fixture.xml")
        with open(path, "wb") as f:
            f.write(('<?xml version="1.0" encoding="utf-8"?>\r\n<GameData>' + text + '</GameData>\r\n').encode("utf-8"))
        ctx = build_context([path])
        fired = any(i.level == "FAIL" for i in check_civ_setup([path], ctx))
        good = fired == should_fire
        ok = ok and good
        print("%-4s %s on %s fixture" % ("ok" if good else "FAIL", "check_civ_setup", "bad" if should_fire else "good"))
    # check_skin_files: two different files with one name in the skin folders, GameData XML and SQL
    # there; and the good case (unique names, art and UI only)
    pkg = b'<Civ5Package><UISkin><GameplaySkin><Directory>UI</Directory><Directory>Mods</Directory>' \
          b'</GameplaySkin></UISkin></Civ5Package>'
    skin_cases = (
        (True, {"UI/a.lua": b"x = 1", "Mods/m/A.lua": b"x = 2"}),
        (True, {"Mods/m/data.xml": b'<?xml version="1.0"?>\r\n<GameData><Units /></GameData>'}),
        (True, {"Mods/m/data.sql": b"UPDATE Units SET Cost = 1;"}),
        (False, {"UI/a.lua": b"x = 1", "Mods/m/b.dds": b"DDS ", "Mods/m/c_scene.xml": b"<LeaderScene />",
                 "Override/data.xml": b"<GameData />"}),
    )
    for should_fire, tree in skin_cases:
        tmp = tempfile.mkdtemp()
        with open(os.path.join(tmp, "MPModsPack.Civ5Pkg"), "wb") as f:
            f.write(pkg)
        for rel, data in tree.items():
            full = os.path.join(tmp, *rel.split("/"))
            os.makedirs(os.path.dirname(full), exist_ok=True)
            with open(full, "wb") as f:
                f.write(data)
        fired = any(i.level == "FAIL" for i in check_skin_files([], None, tmp))
        good = fired == should_fire
        ok = ok and good
        print("%-4s %s on %s fixture" % ("ok" if good else "FAIL", "check_skin_files", "bad" if should_fire else "good"))
    print("self-test passed" if ok else "self-test FAILED")
    return 0 if ok else 1


def main(argv):
    args = argv[1:]
    if "--self-test" in args:
        return self_test()
    if "--changed" in args:
        args.remove("--changed")
        target_files = find_changed_xml_files() if not args else None
    else:
        target_files = None

    if args:
        explicit = [os.path.abspath(a) for a in args]
        missing = [p for p in explicit if not os.path.isfile(p)]
        if missing:
            print("error: file(s) not found: %s" % ", ".join(missing), file=sys.stderr)
            return 2
        target_files = [p for p in explicit if not is_excluded(p)]
    elif target_files is None:
        target_files = find_all_xml_files()

    if not target_files:
        print("No XML files to check.")
        return 0

    # The reference/registry check benefits from scanning the WHOLE repo even
    # when only checking a subset of files, so cross-file references resolve
    # correctly. We always build the registry from all files, but only report
    # issues found in `target_files`.
    all_files = find_all_xml_files()
    scan_files = sorted(set(all_files) | set(target_files))
    print("Parsing %d XML file(s) (reporting on %d)..." % (len(scan_files), len(target_files)))
    ctx = build_context(scan_files)

    all_issues = []
    for check in CHECKS:
        all_issues.extend(check(target_files, ctx))
    all_issues = downgrade_known(all_issues)

    fails = [i for i in all_issues if i.level == "FAIL"]
    warns = [i for i in all_issues if i.level == "WARN"]

    def fmt(issue):
        loc = "%s:%s" % (os.path.relpath(issue.file, REPO_ROOT), issue.line if issue.line else "?")
        return "[%s] %-70s %s" % (issue.level, loc, issue.message)

    for issue in sorted(fails, key=lambda i: (i.file, i.line or 0)):
        print(fmt(issue))
    for issue in sorted(warns, key=lambda i: (i.file, i.line or 0)):
        print(fmt(issue))

    print()
    print("%d file(s) checked, %d FAIL, %d WARN" % (len(target_files), len(fails), len(warns)))
    if not HAVE_LXML:
        print("note: lxml not available -- line numbers are unavailable and checks ran on stdlib ElementTree.")

    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
