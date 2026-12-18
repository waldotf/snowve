#!/usr/bin/env python3
"""
verify_xml.py -- structural / load-safety checks for the snowve Civ5 mod's XML.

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
EXCLUDED_RELATIVE_PATHS = set()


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
    table_name -> {"columns": [ColumnInfo, ...], "data_elem": list or None}.
    Tables with no matching data sibling in this file (declared but populated
    elsewhere, or vice versa) are still returned with data_elem=None.
    Otherwise data_elem is the list of rows from every data block of that
    table in the file."""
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
        # Every data block of a table declared in this file counts, not just
        # the one right after its <Table> header: split files repeat a table's
        # block (e.g. five <Buildings> blocks in CIV5Buildings.xml), and rows in
        # the later blocks were skipped by every row check. data_elem is the
        # list of all those blocks' children, in file order.
        if tag in schemas:
            if schemas[tag]["data_elem"] is None:
                schemas[tag]["data_elem"] = []
            schemas[tag]["data_elem"].extend(list(child))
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
    refuses the whole file -- for CIV5Units.xml that leaves an empty
    database and the game crashes when a game is set up. Texts go into the
    localization files (CIV5Units_Mongol.xml). Happened in skirm's Isengard merge."""
    issues = []
    for path in files:
        if ("%sOverride%s" % (os.sep, os.sep)) not in os.path.abspath(path):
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
    for path in files:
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


def check_omitted_true_booleans(files, ctx):
    """A <Row> in Override/ that leaves out a boolean column declared with a true default
    (default="1" or "true") gets false in the game's database, whatever the declaration
    says. Incident: UNIT_SHAHED_DRONE and UNIT_CHAMPLAIN left out ShowInPedia (declared
    default="1" in CIV5Controls.xml and CIV5Units.xml) and came out ShowInPedia 0 in
    Civ5DebugDatabase.db, so Iran's and Quebec's unique units were missing from the
    loading screen (PopulateUniques skips ShowInPedia 0) and the Civilopedia. Every boolean
    column with a "1" default compiled to a 0 default there. So write the value out in
    Override/ rows."""
    issues = []
    loaded = [p for p in ctx.roots if os.sep + "Override" + os.sep in os.path.abspath(p)]
    true_cols = defaultdict(set)   # table -> boolean columns declared with a true default
    for path in loaded:
        for table_name, info in (ctx.schemas.get(path) or {}).items():
            for col in info["columns"]:
                if col.type == "boolean" and (col.default or "").strip().lower() in ("1", "true"):
                    true_cols[table_name].add(col.name)
    if not true_cols:
        return issues
    for path in files:
        if os.sep + "Override" + os.sep not in os.path.abspath(path):
            continue
        root = ctx.roots.get(path)
        if root is None:
            continue
        for block in root:
            cols = true_cols.get(local_tag(block))
            if not cols:
                continue
            for row in block:
                if local_tag(row) != "Row":
                    continue
                given = set(row.attrib) | set(local_tag(f) for f in row if isinstance(f.tag, str))
                for name in sorted(cols - given):
                    issues.append(Issue(
                        "FAIL", path, line_of(row),
                        "<%s> row (%s) leaves out %s, declared with a true default: in Override/ the game "
                        "stores false for it (UNIT_SHAHED_DRONE fell off the loading screen and Civilopedia "
                        "that way) -- write <%s>true</%s> (or false) in the row"
                        % (local_tag(block), row_identity(row), name, name, name),
                    ))
    return issues


DRAFT_CIVS_LUA = os.path.join(REPO_ROOT, "UI", "SnowveDraftCivs.lua")
DRAFT_TIERS = ("S", "A", "B", "C", "D")
DRAFT_LINE_RE = re.compile(r'Type\s*=\s*"(\w+)"\s*,\s*Tier\s*=\s*"(\w*)"\s*,\s*Rating\s*=\s*([0-9.]+)')
NOT_DRAFTED_LINE_RE = re.compile(r'Type\s*=\s*"(\w+)"\s*\}')
NOT_DRAFTED_DOC = "**Drafter tier**: not drafted"


def read_not_drafted(lines):
    """{civ type: (line number, name in the line's comment)} of SnowveNotDraftedCivs in UI/SnowveDraftCivs.lua:
    playable civs the drafter leaves out on purpose (one `{ Type = "CIVILIZATION_X" },\t-- Name` per line)."""
    civs = {}
    inside = False
    for number, line in enumerate(lines, 1):
        code, _, comment = line.partition("--")
        if code.strip().startswith("SnowveNotDraftedCivs"):
            inside = True
            continue
        if inside and code.strip().startswith("}"):
            inside = False
            continue
        match = NOT_DRAFTED_LINE_RE.search(code) if inside else None
        if match:
            civs[match.group(1)] = (number, comment.strip())
    return civs


def playable_civs(ctx):
    """{civilization type: (path, row element)} of the playable civs the parsed XML leaves, applying
    Civilizations <Row>s, <Update>s of Playable and <Delete>s in file order. A row without Playable
    counts as playable."""
    civs = {}
    for path in sorted(ctx.roots):
        root = ctx.roots.get(path)
        if root is None:
            continue
        for block in root:
            if local_tag(block) != "Civilizations":
                continue
            for item in block:
                tag = local_tag(item)
                if tag == "Row":
                    civ_type = child_text(item, "Type")
                    if civ_type:
                        playable = (child_text(item, "Playable") or "true").strip().lower() not in ("false", "0")
                        civs[civ_type] = (path, item, playable)
                elif tag in ("Update", "Delete"):
                    where = item.find("Where") if tag == "Update" else item
                    civ_type = where.get("Type") if where is not None else None
                    if civ_type is None or civ_type not in civs:
                        continue
                    if tag == "Delete":
                        del civs[civ_type]
                        continue
                    values = item.find("Set")
                    if values is not None and values.get("Playable") is not None:
                        p, row, _ = civs[civ_type]
                        civs[civ_type] = (p, row, values.get("Playable").strip().lower() not in ("false", "0"))
    return {t: (p, row) for t, (p, row, playable) in civs.items() if playable}


def check_draft_civs(files, ctx, lua_path=None):
    """The lobby's civ drafter (UI/SnowveDrafter.lua) draws from UI/SnowveDraftCivs.lua, a hand-kept
    tier (S-D) and rating for every playable civ. A civ missing from it is never drafted, so a new civ
    must get a line (ask the author for its tier and rating), or a line in SnowveNotDraftedCivs when the
    author wants it left out; a line for a civ that is gone or not playable, a civ in both lists, a
    repeated civ, or a tier or rating out of range is a FAIL too. Runs on every invocation, whatever
    files were named: the list and the civs live in different files."""
    lua_path = lua_path or DRAFT_CIVS_LUA
    issues = []
    try:
        with open(lua_path, encoding="utf-8") as f:
            lines = f.read().splitlines()
    except OSError:
        return [Issue("FAIL", lua_path, None, "drafter civ list missing")]
    playable = playable_civs(ctx)
    listed = {}
    for number, line in enumerate(lines, 1):
        match = DRAFT_LINE_RE.search(line.split("--", 1)[0])
        if not match:
            continue
        civ_type, tier, rating = match.group(1), match.group(2), float(match.group(3))
        if civ_type in listed:
            issues.append(Issue("FAIL", lua_path, number, "%s is listed twice (also line %d)" % (civ_type, listed[civ_type])))
        listed[civ_type] = number
        if civ_type not in playable:
            issues.append(Issue("FAIL", lua_path, number, "%s is not a playable civilization in the XML" % civ_type))
        if tier not in DRAFT_TIERS:
            issues.append(Issue("FAIL", lua_path, number, "%s has tier %r, not one of %s" % (civ_type, tier, "/".join(DRAFT_TIERS))))
        if not 0 < rating <= 10:
            issues.append(Issue("FAIL", lua_path, number, "%s has rating %s" % (civ_type, match.group(3))))
    not_drafted = read_not_drafted(lines)
    for civ_type, (number, _) in sorted(not_drafted.items()):
        if civ_type in listed:
            issues.append(Issue("FAIL", lua_path, number, "%s is in SnowveNotDraftedCivs and also has a tier (line %d)"
                                % (civ_type, listed[civ_type])))
        if civ_type not in playable:
            issues.append(Issue("FAIL", lua_path, number, "%s is not a playable civilization in the XML" % civ_type))
    for civ_type, (path, row) in sorted(playable.items()):
        if civ_type not in listed and civ_type not in not_drafted:
            issues.append(Issue(
                "FAIL", path, line_of(row),
                "playable %s has no line in UI/SnowveDraftCivs.lua, so the lobby drafter never offers it -- "
                "ask the author for its tier and rating and add it (or list it in SnowveNotDraftedCivs)" % civ_type,
            ))
    return issues


CIV_DOCS_MD = os.path.join(REPO_ROOT, "docs", "Civilizations.md")
# docs/Civilizations.md headings that differ from the civ's name in the drafter list's line comment
CIV_DOCS_NAME_ALIASES = {"People's Republic of China": "PRC"}
DOC_TIER_RE = re.compile(r"^\*\*Drafter tier\*\*: (\w) \(rating ([0-9.]+)\)\s*$")
DOC_TOTAL_RE = re.compile(r"^- \*\*Total Civilizations\*\*: (\d+) playable civilizations")


def check_doc_draft_tiers(files, ctx, lua_path=None, md_path=None):
    """docs/Civilizations.md gives each civ's drafter tier and rating ("**Drafter tier**: S (rating
    4.00)" under its Leader line), copied from UI/SnowveDraftCivs.lua, or "**Drafter tier**: not drafted"
    for a civ in SnowveNotDraftedCivs. A civ section without that line,
    or with a tier or rating that differs from the list, or a civ in the list with no section, is a FAIL,
    so a tier move updates the docs in the same commit. So is a "**Total Civilizations**: N" in the Notes
    that is not the number of civs in the two lists. Sections are matched to list lines by the civ's
    name in the line's trailing comment (CIV_DOCS_NAME_ALIASES where the heading differs). Runs on every
    invocation, whatever files were named."""
    lua_path = lua_path or DRAFT_CIVS_LUA
    md_path = md_path or CIV_DOCS_MD
    try:
        with open(lua_path, encoding="utf-8") as f:
            lua_lines = f.read().splitlines()
        with open(md_path, encoding="utf-8") as f:
            md_lines = f.read().splitlines()
    except OSError as e:
        return [Issue("FAIL", md_path, None, "cannot read %s" % e.filename)]
    listed = {}
    for line in lua_lines:
        code, _, comment = line.partition("--")
        match = DRAFT_LINE_RE.search(code)
        if match and comment.strip():
            listed[comment.strip()] = (match.group(2), match.group(3))
    not_drafted = set(name for _, name in read_not_drafted(lua_lines).values() if name)
    issues = []
    documented = set()
    for number, line in enumerate(md_lines, 1):
        if not line.startswith("## ") or number >= len(md_lines) or not md_lines[number].startswith("**Leader**"):
            continue
        heading = line[3:].strip()
        name = CIV_DOCS_NAME_ALIASES.get(heading, heading)
        documented.add(name)
        if name in not_drafted:
            found = next((n for n in range(number + 1, min(number + 4, len(md_lines) + 1))
                          if md_lines[n - 1].startswith("**Drafter tier**")), None)
            if found is None or md_lines[found - 1].strip() != NOT_DRAFTED_DOC:
                issues.append(Issue("FAIL", md_path, found or number,
                                    "%s is in SnowveNotDraftedCivs; its section needs %s" % (heading, NOT_DRAFTED_DOC)))
            continue
        if name not in listed:
            issues.append(Issue("FAIL", md_path, number, "%s has no line in UI/SnowveDraftCivs.lua (by its comment)" % heading))
            continue
        tier, rating = listed[name]
        want = "**Drafter tier**: %s (rating %s)" % (tier, rating)
        found = next((n for n in range(number + 1, min(number + 4, len(md_lines) + 1))
                      if DOC_TIER_RE.match(md_lines[n - 1])), None)
        if found is None:
            issues.append(Issue("FAIL", md_path, number, "%s has no \"**Drafter tier**\" line; add %s under its Leader line" % (heading, want)))
        elif md_lines[found - 1].strip() != want:
            issues.append(Issue("FAIL", md_path, found, "%s says %r but UI/SnowveDraftCivs.lua has %s" % (heading, md_lines[found - 1].strip(), want)))
    totals = [(n, int(m.group(1))) for n, m in ((n, DOC_TOTAL_RE.match(l)) for n, l in enumerate(md_lines, 1)) if m]
    for number, total in totals:
        if total != len(listed) + len(not_drafted):
            issues.append(Issue("FAIL", md_path, number, "Total Civilizations says %d but UI/SnowveDraftCivs.lua lists %d"
                                % (total, len(listed) + len(not_drafted))))
    for name in sorted((set(listed) | not_drafted) - documented):
        issues.append(Issue("FAIL", md_path, None, "%s is in UI/SnowveDraftCivs.lua but has no section in docs/Civilizations.md" % name))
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
        digests = set()
        for p in paths:
            with open(p, "rb") as f:
                digests.add(hashlib.sha1(f.read()).hexdigest())
        others = ", ".join(os.path.relpath(p, root or REPO_ROOT) for p in paths[1:])
        if len(digests) > 1:
            issues.append(Issue("FAIL", paths[0], None, "file name also used by %s, with different contents: "
                                "which one the game loads is undefined; keep one" % others))
        else:
            issues.append(Issue("WARN", paths[0], None, "identical copy at %s; one is enough" % others))
    return issues


def check_table_in_one_file(files, ctx):
    """Each table's rows live in exactly one Override/ file (CIV5Units.xml was split that way
    on 2026-11-19). Rows for one table in two files depend on the order the game reads the
    files for their auto-numbered IDs and for which definition wins, so add rows to the file
    that already holds the table. Empty blocks are ignored."""
    issues = []
    loaded = sorted(p for p in ctx.roots if os.sep + "Override" + os.sep in os.path.abspath(p))
    owners = defaultdict(list)   # table -> [(path, block)]
    for path in loaded:
        root = ctx.roots.get(path)
        if root is None or local_tag(root) != "GameData":
            continue
        for block in root:
            if not isinstance(block.tag, str) or local_tag(block) == "Table":
                continue
            if any(isinstance(c.tag, str) for c in block):
                owners[local_tag(block)].append((path, block))
    target = set(os.path.abspath(f) for f in files)
    for table_name, blocks in owners.items():
        paths = []
        for path, _ in blocks:
            if path not in paths:
                paths.append(path)
        if len(paths) < 2:
            continue
        for path, block in blocks:
            if os.path.abspath(path) in target:
                others = ", ".join(os.path.relpath(p, REPO_ROOT) for p in paths if p != path)
                issues.append(Issue(
                    "WARN", path, line_of(block),
                    "<%s> rows are also in %s -- keep each table in one Override/ file"
                    % (table_name, others)))
    return issues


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
    loses on the first turn (skirm's Tokugawa, 2026-12-07); an undefined AlphaIconAtlas leaves its
    emblem blank (skirm's Maori and Bolivia)."""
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


# (table, UnitType, undefined class) -> why check_class_references only warns about it
KNOWN_UNDEFINED_CLASSES = {
    ("Unit_ClassUpgrades", "UNIT_MC_NEW_ZEALAND_MAORI_BATTALION", "UNITCLASS_XCOM"):
        "the Paratrooper's row says UNITCLASS_XCOM_SQUAD; fixing it would let the Maori Battalion upgrade",
}


def check_class_references(files, ctx):
    """Every building class and unit class a gameplay row names must be defined in BuildingClasses /
    UnitClasses. A building whose BuildingClass is missing has no class info in the DLL, and the AI's
    flavor setup dereferences it while the players are created: the game crashes while loading
    (skirm's Golden State, whose Silicon Valley buildings named a class it lacks, 2026-12-09). A row with
    an entry in KNOWN_UNDEFINED_CLASSES is only a WARN."""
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
                known = KNOWN_UNDEFINED_CLASSES.get((table, values.get("UnitType"), value))
                issues.append(Issue("WARN" if known else "FAIL", path, line_of(row),
                                    "<%s> row (%s): <%s>%s</%s> is not a defined %s%s"
                                    % (table, row_identity(row), column, value, column, kind,
                                       " (known: %s)" % known if known else "")))
    return issues


def check_portrait_index(files, ctx):
    """A row that names an IconAtlas must also give its PortraitIndex when the table's default is -1
    (Buildings, Units ...): -1 means "no icon", and the game shows an empty frame. Rows ported from a
    mod whose schema defaults it to 0 lose it when that 0 is left out (five icons in
    skirm's port of Snowve's civs, 2026-12-09)."""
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
    check_table_in_one_file,
    check_omitted_true_booleans,
    check_draft_civs,
    check_doc_draft_tiers,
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
    civ_head = ('<?xml version="1.0" encoding="utf-8"?>\r\n<GameData>'
                '<Civilizations><Row><Type>CIVILIZATION_X</Type><Playable>true</Playable>'
                '<DefaultPlayerColor>PLAYERCOLOR_X</DefaultPlayerColor><IconAtlas>X_ATLAS</IconAtlas></Row></Civilizations>'
                '<PlayerColors><Row><Type>PLAYERCOLOR_X</Type></Row></PlayerColors>'
                '<IconTextureAtlases><Row><Atlas>X_ATLAS</Atlas></Row></IconTextureAtlases>'
                '<Leaders><Row><Type>LEADER_X</Type></Row></Leaders><Traits><Row><Type>TRAIT_X</Type></Row></Traits>'
                '<Leader_Traits><Row><LeaderType>LEADER_X</LeaderType><TraitType>TRAIT_X</TraitType></Row></Leader_Traits>'
                '<Civilization_Leaders><Row><CivilizationType>CIVILIZATION_X</CivilizationType><LeaderheadType>LEADER_X</LeaderheadType></Row></Civilization_Leaders>'
                '<Civilization_CityNames><Row><CivilizationType>CIVILIZATION_X</CivilizationType><CityName>A</CityName></Row></Civilization_CityNames>'
                '<Civilization_FreeTechs><Row><CivilizationType>CIVILIZATION_X</CivilizationType><TechType>TECH_A</TechType></Row></Civilization_FreeTechs>'
                '<Civilization_FreeBuildingClasses><Row><CivilizationType>CIVILIZATION_X</CivilizationType><BuildingClassType>BUILDINGCLASS_PALACE</BuildingClassType></Row></Civilization_FreeBuildingClasses>')
    class_xml = ('<?xml version="1.0" encoding="utf-8"?>\r\n<GameData>'
                 '<BuildingClasses><Row><Type>BUILDINGCLASS_A</Type></Row></BuildingClasses>'
                 '<UnitClasses><Row><Type>UNITCLASS_A</Type></Row></UnitClasses>'
                 '<Buildings><Row><Type>BUILDING_A</Type><BuildingClass>%s</BuildingClass></Row></Buildings></GameData>\r\n')
    portrait_xml = (head.replace('</Table>', '<Column name="PortraitIndex" type="integer" default="-1" />\r\n</Table>')
                    + '<Units>\r\n<Row><ID>1</ID><Type>UNIT_A</Type><IconAtlas>A_ATLAS</IconAtlas>%s</Row>\r\n</Units>\r\n</GameData>\r\n')
    cases = [
        # explicit 3 after an ID-less row that was auto-numbered to 3
        ("check_duplicate_ids", check_duplicate_ids, True,
         head + '<Units>\r\n<Row><ID>2</ID><Type>UNIT_A</Type></Row>\r\n<Row><Type>UNIT_B</Type></Row>\r\n'
                '<Row><ID>3</ID><Type>UNIT_C</Type></Row>\r\n</Units>\r\n</GameData>\r\n'),
        ("check_duplicate_ids", check_duplicate_ids, False,
         head + '<Units>\r\n<Row><ID>2</ID><Type>UNIT_A</Type></Row>\r\n<Row><Type>UNIT_B</Type></Row>\r\n'
                '<Row><ID>4</ID><Type>UNIT_C</Type></Row>\r\n</Units>\r\n</GameData>\r\n'),
        # a boolean declared default="1" left out of a row (UNIT_SHAHED_DRONE's ShowInPedia)
        ("check_omitted_true_booleans", check_omitted_true_booleans, True,
         head.replace('</Table>', '<Column name="ShowInPedia" type="boolean" default="1" />\r\n</Table>')
         + '<Units>\r\n<Row><ID>1</ID><Type>UNIT_A</Type></Row>\r\n</Units>\r\n</GameData>\r\n'),
        ("check_omitted_true_booleans", check_omitted_true_booleans, False,
         head.replace('</Table>', '<Column name="ShowInPedia" type="boolean" default="1" />\r\n</Table>')
         + '<Units>\r\n<Row><ID>1</ID><Type>UNIT_A</Type><ShowInPedia>true</ShowInPedia></Row>\r\n</Units>\r\n</GameData>\r\n'),
        # texts and gameplay rows in one Override/ file
        ("check_language_tables_in_gameplay_files", check_language_tables_in_gameplay_files, True,
         head + '<Units>\r\n<Row><ID>1</ID><Type>UNIT_A</Type></Row>\r\n</Units>\r\n'
                '<Language_en_US>\r\n<Row Tag="TXT_KEY_A"><Text>A</Text></Row>\r\n</Language_en_US>\r\n</GameData>\r\n'),
        ("check_language_tables_in_gameplay_files", check_language_tables_in_gameplay_files, False,
         '<?xml version="1.0" encoding="utf-8"?>\r\n<GameData>\r\n'
         '<Language_en_US>\r\n<Row Tag="TXT_KEY_A"><Text>A</Text></Row>\r\n</Language_en_US>\r\n</GameData>\r\n'),
        # a playable civ without its free Settler row; and the complete civ
        ("check_civ_setup", check_civ_setup, True, civ_head + '</GameData>\r\n'),
        ("check_civ_setup", check_civ_setup, False,
         civ_head + '<Civilization_FreeUnits><Row><CivilizationType>CIVILIZATION_X</CivilizationType>'
                    '<UnitClassType>UNITCLASS_SETTLER</UnitClassType></Row></Civilization_FreeUnits></GameData>\r\n'),
        # a building whose BuildingClass is in no BuildingClasses row
        ("check_class_references", check_class_references, True, class_xml % "BUILDINGCLASS_B"),
        ("check_class_references", check_class_references, False, class_xml % "BUILDINGCLASS_A"),
        # an IconAtlas with the PortraitIndex left out where its default is -1
        ("check_portrait_index", check_portrait_index, True, portrait_xml % ""),
        ("check_portrait_index", check_portrait_index, False, portrait_xml % "<PortraitIndex>0</PortraitIndex>"),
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
    # check_draft_civs: a playable civ with no line in the drafter list, and one with its line
    civ_xml = ('<?xml version="1.0" encoding="utf-8"?>\r\n<GameData>\r\n<Civilizations>\r\n'
               '<Row><Type>CIVILIZATION_A</Type><Playable>true</Playable></Row>\r\n'
               '<Row><Type>CIVILIZATION_HIDDEN</Type><Playable>false</Playable></Row>\r\n'
               '</Civilizations>\r\n</GameData>\r\n')
    for should_fire, lua in ((True, 'SnowveDraftCivs = {\r\n};\r\n'),
                             (True, 'SnowveDraftCivs = {\r\n\t{ Type = "CIVILIZATION_A", Tier = "S", Rating = 4.00 },\r\n'
                                    '\t{ Type = "CIVILIZATION_HIDDEN", Tier = "D", Rating = 1.00 },\r\n};\r\n'),
                             (True, 'SnowveDraftCivs = {\r\n\t{ Type = "CIVILIZATION_A", Tier = "S", Rating = 4.00 },\t-- A\r\n};\r\n'
                                    'SnowveNotDraftedCivs = {\r\n\t{ Type = "CIVILIZATION_A" },\t-- A\r\n};\r\n'),
                             (False, 'SnowveDraftCivs = {\r\n\t{ Type = "CIVILIZATION_A", Tier = "S", Rating = 4.00 },\t-- A\r\n};\r\n'),
                             (False, 'SnowveDraftCivs = {\r\n};\r\n'
                                     'SnowveNotDraftedCivs = {\r\n\t{ Type = "CIVILIZATION_A" },\t-- A\r\n};\r\n')):
        tmp = tempfile.mkdtemp()
        os.mkdir(os.path.join(tmp, "Override"))
        path = os.path.join(tmp, "Override", "fixture.xml")
        lua_path = os.path.join(tmp, "SnowveDraftCivs.lua")
        with open(path, "wb") as f:
            f.write(civ_xml.encode("utf-8"))
        with open(lua_path, "wb") as f:
            f.write(lua.encode("utf-8"))
        fired = any(i.level == "FAIL" for i in check_draft_civs([path], build_context([path]), lua_path))
        good = fired == should_fire
        ok = ok and good
        print("%-4s %s on %s fixture" % ("ok" if good else "FAIL", "check_draft_civs", "bad" if should_fire else "good"))
    # check_doc_draft_tiers: a stale tier, a missing tier line, a listed civ with no section; then in sync
    tier_lua = 'SnowveDraftCivs = {\r\n\t{ Type = "CIVILIZATION_A", Tier = "S", Rating = 4.00 },\t-- Alpha\r\n};\r\n'
    for case in ((True, "## Alpha\r\n**Leader**: X\r\n\r\n**Drafter tier**: A (rating 4.00)\r\n"),
                            (True, "## Alpha\r\n**Leader**: X\r\n\r\n### Unique Ability: Y\r\n"),
                            (True, "## Beta\r\n**Leader**: X\r\n\r\n**Drafter tier**: S (rating 4.00)\r\n"),
                            (True, "## Alpha\r\n**Leader**: X\r\n\r\n**Drafter tier**: S (rating 4.00)\r\n"
                                   "## Notes\r\n- **Total Civilizations**: 2 playable civilizations.\r\n"),
                            (False, "## Alpha\r\n**Leader**: X\r\n\r\n**Drafter tier**: S (rating 4.00)\r\n"
                                    "## Notes\r\n- **Total Civilizations**: 1 playable civilizations.\r\n"),
                            # a civ in SnowveNotDraftedCivs: its section says so, and it counts in the total
                            (True, "## Alpha\r\n**Leader**: X\r\n\r\n**Drafter tier**: S (rating 4.00)\r\n"
                                   "## Gamma\r\n**Leader**: X\r\n\r\n**Drafter tier**: D (rating 1.00)\r\n"
                                   "## Notes\r\n- **Total Civilizations**: 2 playable civilizations.\r\n", True),
                            (True, "## Alpha\r\n**Leader**: X\r\n\r\n**Drafter tier**: S (rating 4.00)\r\n"
                                   "## Gamma\r\n**Leader**: X\r\n\r\n**Drafter tier**: not drafted\r\n"
                                   "## Notes\r\n- **Total Civilizations**: 1 playable civilizations.\r\n", True),
                            (False, "## Alpha\r\n**Leader**: X\r\n\r\n**Drafter tier**: S (rating 4.00)\r\n"
                                    "## Gamma\r\n**Leader**: X\r\n\r\n**Drafter tier**: not drafted\r\n"
                                    "## Notes\r\n- **Total Civilizations**: 2 playable civilizations.\r\n", True)):
        should_fire, md, with_gamma = (case + (False,))[:3]
        tmp = tempfile.mkdtemp()
        lua_path = os.path.join(tmp, "SnowveDraftCivs.lua")
        md_path = os.path.join(tmp, "Civilizations.md")
        with open(lua_path, "wb") as f:
            f.write((tier_lua + ('SnowveNotDraftedCivs = {\r\n\t{ Type = "CIVILIZATION_G" },\t-- Gamma\r\n};\r\n'
                                 if with_gamma else '')).encode("utf-8"))
        with open(md_path, "wb") as f:
            f.write(md.encode("utf-8"))
        fired = any(i.level == "FAIL" for i in check_doc_draft_tiers([], None, lua_path, md_path))
        good = fired == should_fire
        ok = ok and good
        print("%-4s %s on %s fixture" % ("ok" if good else "FAIL", "check_doc_draft_tiers", "bad" if should_fire else "good"))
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
        target_files = explicit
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
