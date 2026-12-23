#!/usr/bin/env python3
"""Writes the measured cells of Field.RelationFieldNo for a TableRelation that names a table and no field (al-runner issue
10396), one tuple of facts per cell, to crates/al-vm/src/platform/field_relation/cells.tsv.

Usage: python3 -I tools/relation_field_no_cells.py <corpus git dir> [<output>]
       python3 -I tools/relation_field_no_cells.py --families [<cells tsv>]

The second form prints a proposal for `MEASURED_FAMILIES` (crates/al-vm/src/platform/field_relation/families.rs) from the cells
file: per pull request, the largest groups of cells that differ in one fact only (the 17 x 16 type pairs of corpus PR 2324 in two),
then every cell left as a family of its own. Each family lists the lines of its cells.

The corpus git dir is a checkout of aldevtools/BusinessCentral.AL.Language.Tests with `origin/master` and, for each open pull request
in SOURCES, the ref `refs/remotes/openpr/<N>`. The script only reads it (`git show`, `git grep`).

A cell is one call of the probe's reader (`ObserveRelation`, `FieldRow`, ...) on a source table and field, together with the reading
the probe expects for it. Only the cells whose relation names a table and no field, has no `if`, and reads RelationFieldNo 0 are
written; the facts are those `facts` (crates/al-vm/src/platform/field_relation/families.rs) reads, in the same tokens.
A fact the script cannot read from the corpus (a field or table of Microsoft's apps, whose source is not in the corpus) is `?`; no
family can hold such a cell. MICROSOFT_TABLES lists the keys of Microsoft's tables as the probe comments state them.
"""

import re
import subprocess
import sys

# (corpus PR, git ref of the file the CI measured, path). The PRs are all merged and are read at origin/master: their files have not
# changed since the merge commit (239edfcf for 2287, 300c9ef3 for 2274, 1fb99dba for 1999, 04418cda for 2291, 2dcdc955 for 2324,
# 9db9355d for 2396, 3c2760d2 for 2456).
SOURCES = [
    (1999, "origin/master", "tests/al-language/metadata/platform-tables/FieldRelationFieldNoKeyShapes.al"),
    (2274, "origin/master", "tests/al-language/metadata/platform-tables/FieldRelationFieldNoOtherApp.al"),
    (2287, "origin/master", "tests/al-language/metadata/platform-tables/FieldRelationFieldNoMoreShapes.al"),
    (2291, "origin/master", "tests/al-language/metadata/platform-tables/FieldRelationFieldNoAppCombinations.al"),
    (2324, "origin/master", "tests/al-language/metadata/platform-tables/FieldRelationFieldNoTypePairs.al"),
    (2396, "origin/master", "tests/al-language/metadata/platform-tables/FieldRelationFieldNoFamilies.al"),
    (2456, "origin/master", "tests/al-language/metadata/platform-tables/FieldRelationFieldNoFlowFields.al"),
]

# The apps whose objects a probe names, by the folder of the corpus that builds them. The probe's own file is in `al-language`.
APP_DIRS = ["tests/al-language", "tests/al-language-support", "tests/al-language-xapp-a", "tests/al-language-xapp-b"]

# Tables of Microsoft's apps and of the platform whose app and primary key a probe comment states, at the line given (corpus PR 2274
# at origin/master): (app, number, primary key types). Read as TableType Normal, ObsoleteState No and Access Public. Any other
# Microsoft table has `?` for its facts.
MICROSOFT_TABLES = {
    "vendor": ("BaseApp", 23, ["Code[20]"]),  # FieldRelationFieldNoOtherApp.al:403
    "currency": ("BaseApp", 4, ["Code[10]"]),  # FieldRelationFieldNoOtherApp.al:417
    "dimension set entry": ("BaseApp", 480, ["Integer", "Code[20]"]),  # FieldRelationFieldNoOtherApp.al:431
    "g/l entry": ("BaseApp", 17, ["Integer"]),  # FieldRelationFieldNoOtherApp.al:879
    "dimension value": ("BaseApp", 349, ["Code[20]", "Code[20]"]),  # FieldRelationFieldNoOtherApp.al:907
    "post code": ("BaseApp", 225, ["Code[20]", "Text[30]"]),  # FieldRelationFieldNoOtherApp.al:921
    "default dimension": ("BaseApp", 352, ["Integer", "Code[20]", "Code[20]"]),  # FieldRelationFieldNoOtherApp.al:935
    "sales line": ("BaseApp", 37, ["Enum", "Code[20]", "Integer"]),  # FieldRelationFieldNoOtherApp.al:963
    "sales comment line": ("BaseApp", 44, ["Enum", "Code[20]", "Integer", "Integer"]),  # FieldRelationFieldNoOtherApp.al:977
    "salutation": ("BaseApp", 5068, ["Code[10]"]),  # FieldRelationFieldNoOtherApp.al:31
    "no. series": ("BusinessFoundation", 308, ["Code[20]"]),  # FieldRelationFieldNoOtherApp.al:767
    "language": ("SystemApp", 8, ["Code[10]"]),  # FieldRelationFieldNoOtherApp.al:781
    "company": ("Platform", 2000000006, ["Text[30]"]),  # FieldRelationFieldNoOtherApp.al:795
    "windows language": ("Platform", 2000000045, ["Integer"]),  # FieldRelationFieldNoOtherApp.al:809
}

# Tables of Microsoft's apps that the probes extend, whose app a probe comment states and whose key the probes do not: read only
# as the source table of a field of a table extension.
MICROSOFT_SOURCES = {
    "no. series relationship": "BusinessFoundation",  # FieldRelationFieldNoAppCombinations.al:186 (corpus PR 2291)
    "retention policy setup": "SystemApp",  # FieldRelationFieldNoAppCombinations.al:214
    "standard text": "BaseApp",  # FieldRelationFieldNoAppCombinations.al:326
    "item category": "BaseApp",  # FieldRelationFieldNoTypePairs.al:20 (corpus PR 2324)
    "business relation": "BaseApp",  # FieldRelationFieldNoMoreShapes.al:19 (corpus PR 2287)
}

TOKEN_TYPES = {
    "integer": "Integer", "biginteger": "BigInteger", "decimal": "Decimal", "boolean": "Boolean", "char": "Char", "byte": "Byte",
    "date": "Date", "time": "Time", "datetime": "DateTime", "duration": "Duration", "dateformula": "DateFormula", "guid": "Guid",
    "option": "Option", "recordid": "RecordId", "media": "Media", "mediaset": "MediaSet",
}

FIELD_PROPS = {  # name -> default, the five properties of the fact `props`
    "notblank": "false",
    "validatetablerelation": "true",
    "testtablerelation": "true",
    "enabled": "true",
    "obsoletestate": "no",
}
PROP_NAMES = {"notblank": "NotBlank", "validatetablerelation": "ValidateTableRelation", "testtablerelation": "TestTableRelation",
              "enabled": "Enabled", "obsoletestate": "ObsoleteState"}

COLUMNS = ["pr", "line", "test", "cell", "src", "class", "place", "props", "where", "rkey", "stype", "rtype", "sobs", "robs",
           "raccess", "apps", "own", "setby", "decl"]


def git(corpus, *args):
    return subprocess.run(["git", "-C", corpus, *args], check=True, capture_output=True, text=True).stdout


def strip_comments(text):
    """`text` with comments and `#pragma` lines blanked, strings kept, line breaks kept."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == "'":
            j = i + 1
            while j < n:
                if text[j] == "'" and j + 1 < n and text[j + 1] == "'":
                    j += 2
                    continue
                if text[j] == "'":
                    break
                j += 1
            out.append(text[i:j + 1])
            i = j + 1
        elif text.startswith("//", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i))
            i = j
        elif text.startswith("/*", i):
            j = text.find("*/", i)
            j = n if j < 0 else j + 2
            out.append(re.sub(r"[^\n]", " ", text[i:j]))
            i = j
        elif c == "#" and (i == 0 or text[i - 1] == "\n" or text[:i].rsplit("\n", 1)[-1].strip() == ""):
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i))
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)


def block(text, start):
    """The index after the `}` that closes the `{` at or after `start`, strings skipped."""
    i = text.index("{", start)
    depth = 0
    while i < len(text):
        c = text[i]
        if c == "'":
            i = text.index("'", i + 1) + 1
            continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    raise ValueError("unclosed block")


def split_top(text, sep):
    """`text` split at `sep` outside strings and parentheses."""
    parts, cur, depth, i = [], [], 0, 0
    while i < len(text):
        c = text[i]
        if c == "'":
            j = i + 1
            while j < len(text) and not (text[j] == "'" and (j + 1 >= len(text) or text[j + 1] != "'")):
                j += 2 if text[j] == "'" else 1
            cur.append(text[i:j + 1])
            i = j + 1
            continue
        if c in "([":
            depth += 1
        elif c in ")]":
            depth -= 1
        if c == sep and depth == 0:
            parts.append("".join(cur))
            cur = []
        else:
            cur.append(c)
        i += 1
    parts.append("".join(cur))
    return parts


def unquote(name):
    name = name.strip()
    return name[1:-1] if name.startswith('"') and name.endswith('"') else name


def properties(body):
    """The `Name = value;` properties at the top level of a `{ }` body, nested blocks left out."""
    flat, depth = [], 0
    for c in body:
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
        elif depth == 0:
            flat.append(c)
    props = []
    for part in split_top("".join(flat), ";"):
        m = re.match(r"\s*(\w+)\s*=\s*(.*\S)\s*$", part, re.S)
        if m:
            props.append((m.group(1).lower(), " ".join(m.group(2).split())))
    return props


def parse_objects(text, app, path):
    """Tables and table extensions of one file."""
    clean = strip_comments(text)
    objs = []
    head = re.compile(r'^\s*(table|tableextension)\s+(\d+)\s+("[^"]+"|\w+)(?:\s+extends\s+("[^"]+"|[\w.]+))?', re.I | re.M)
    for m in head.finditer(clean):
        end = block(clean, m.end())
        body = clean[clean.index("{", m.end()) + 1:end - 1]
        o = {"kind": m.group(1).lower(), "id": int(m.group(2)), "name": unquote(m.group(3)),
             "extends": unquote(m.group(4)) if m.group(4) else None, "app": app, "path": path,
             "line": clean.count("\n", 0, m.start()) + 1, "props": dict(properties(body)), "fields": [], "modifies": [], "key": None}
        for fm in re.finditer(r"\bfield\s*\(\s*(\d+)\s*;\s*(\"[^\"]+\"|[\w]+)\s*;\s*([^)]*)\)\s*\{", body):
            fb = body[fm.end():block(body, fm.end() - 1) - 1]
            ty = fm.group(3).strip()
            o["fields"].append({"id": int(fm.group(1)), "name": unquote(fm.group(2)), "type": ty, "props": properties(fb)})
        for mm in re.finditer(r"\bmodify\s*\(\s*(\"[^\"]+\"|[\w]+)\s*\)\s*\{", body):
            mb = body[mm.end():block(body, mm.end() - 1) - 1]
            o["modifies"].append({"name": unquote(mm.group(1)), "props": properties(mb)})
        km = re.search(r"\bkey\s*\(\s*\w+\s*;\s*([^)]*)\)", body)
        if km:
            o["key"] = [unquote(x) for x in split_top(km.group(1), ",")]
        objs.append(o)
    return objs


def type_token(ty):
    t = ty.strip()
    m = re.match(r"(code|text)\s*\[\s*(\d+)\s*\]$", t, re.I)
    if m:
        return ("Code" if m.group(1).lower() == "code" else "Text") + "[" + m.group(2) + "]"
    if re.match(r"enum\b", t, re.I):
        return "Enum"
    return TOKEN_TYPES.get(t.lower(), "?")


class Catalog:
    def __init__(self, corpus):
        self.corpus = corpus
        self.files = {}
        self.objects = []
        self.matched = set()

    def load(self, ref, path):
        key = (ref, path)
        if key not in self.files:
            app = next((d for d in sorted(APP_DIRS, key=len, reverse=True) if path.startswith(d + "/")), "?")
            text = git(self.corpus, "show", f"{ref}:{path}")
            self.files[key] = text
            self.objects += [dict(o, ref=ref) for o in parse_objects(text, app, path)]
        return self.files[key]

    def load_named(self, ref, name):
        """Loads the files of `ref` in APP_DIRS that declare a table named `name`."""
        self.load_matching(ref, r'^\s*table\s+[0-9]+\s+"?' + re.escape(name) + r'"?\s*$')

    def load_extensions(self, ref, name):
        """Loads the files of `ref` in APP_DIRS that extend the table named `name`: a probe's reader names the table, and the
        field it reads may be one that another app's table extension adds."""
        self.load_matching(ref, r'^\s*tableextension\s+[0-9]+\s.*\sextends\s+"?' + re.escape(name) + r'"?\s*$')

    def load_matching(self, ref, pat):
        if (ref, pat) in self.matched:
            return
        self.matched.add((ref, pat))
        try:
            hits = git(self.corpus, "grep", "-l", "-i", "-E", pat, ref, "--", *APP_DIRS)
        except subprocess.CalledProcessError:
            return
        for line in hits.split():
            self.load(ref, line.split(":", 1)[1])

    def table(self, ref, name, own_app="tests/al-language"):
        """The table named `name` as written, quoted or not, a namespace before it dropped: (object or None, Microsoft entry or
        None)."""
        short = unquote(re.search(r'("[^"]+"|[^."\s]+)\s*$', name.strip()).group(1))
        cands = [o for o in self.objects if o["kind"] == "table" and o["name"].lower() == short.lower() and o["ref"] == ref]
        if not cands:
            self.load_named(ref, short)
            cands = [o for o in self.objects if o["kind"] == "table" and o["name"].lower() == short.lower() and o["ref"] == ref]
        cands.sort(key=lambda o: (o["app"] != own_app, APP_DIRS.index(o["app"]) if o["app"] in APP_DIRS else 99))
        if cands:
            return cands[0], None
        ms = MICROSOFT_TABLES.get(short.lower())
        if ms is None and short.lower() in MICROSOFT_SOURCES:
            ms = (MICROSOFT_SOURCES[short.lower()], None, None)
        if ms is None:
            return None, None
        pseudo = {"kind": "table", "id": ms[1], "name": short, "extends": None, "app": ms[0], "path": None, "line": 0,
                  "props": {}, "fields": [], "modifies": [], "key": None, "ms_key": ms[2], "microsoft": True, "ref": ref}
        return pseudo, ms

    def table_by_id(self, ref, number):
        hits = [o for o in self.objects if o["kind"] == "table" and o["id"] == number and o["ref"] == ref]
        return hits[0] if hits else None


def relation_parts(text):
    """(table name, named field or None, where conditions text or None) of a relation with one arm; None when it has an `if`."""
    t = text.strip()
    if re.match(r"if\b", t, re.I):
        return None
    m = re.match(r'((?:[\w]+\.)*(?:"[^"]+"|\w+))(?:\s*\.\s*("[^"]+"|\w+))?\s*(?:where\s*\((.*)\))?\s*$', t, re.I | re.S)
    if not m:
        return None
    name, field, where = m.group(1), m.group(2), m.group(3)
    # A dotted name without quotes is a namespace when the last part is a table: `Microsoft.Purchases.Vendor.Vendor`.
    return name, (unquote(field) if field else None), where


def where_token(where):
    """`0`, or the count bucket (1, 2, many) and the sorted kinds (const, filter, field) of a where()."""
    if where is None:
        return "0"
    kinds = []
    for cond in split_top(where, ","):
        m = re.match(r'\s*("[^"]+"|\w+)\s*=\s*(const|filter|field)\s*\(', cond, re.I)
        if not m:
            return "?"
        kinds.append(m.group(2).lower())
    bucket = {1: "1", 2: "2"}.get(len(kinds), "many")
    return bucket + ":" + ",".join(sorted(set(kinds)))


def field_props_token(props):
    vals = {}
    for k, v in props:
        if k in FIELD_PROPS:
            vals.setdefault(k, set()).add(v.lower())
    out = []
    for k in sorted(vals, key=lambda k: PROP_NAMES[k]):
        if len(vals[k]) != 1:
            return "?"
        v = next(iter(vals[k]))
        if v != FIELD_PROPS[k]:
            out.append(f"{PROP_NAMES[k]}={v}")
    return ";".join(out) if out else "-"


def table_facts(obj):
    """(TableType, ObsoleteState, Access, app) of a table, lowercase; a table of Microsoft's apps has no properties here."""
    if obj is None:
        return "?", "?", "?", "?"
    p = obj["props"]
    return p.get("tabletype", "Normal").lower(), p.get("obsoletestate", "No").lower(), p.get("access", "Public").lower(), obj["app"]


def key_types(cat, ref, obj):
    if obj is not None and obj.get("ms_key"):
        return list(obj["ms_key"])
    if obj is None or obj["key"] is None:
        return None
    by_name = {f["name"].lower(): f for f in all_fields(cat, ref, obj)}
    out = []
    for k in obj["key"]:
        f = by_name.get(k.lower())
        if f is None:
            return None
        out.append(type_token(f["type"]))
    return out


def all_fields(cat, ref, table):
    cat.load_extensions(ref, table["name"])
    exts = [o for o in cat.objects if o["kind"] == "tableextension" and o["ref"] == ref
            and (o["extends"] or "").lower() == table["name"].lower()]
    return table["fields"] + [f for e in exts for f in e["fields"]]


def pattern_more(s, r, d, m):
    """The letter of app `m` after the pattern of (s, r, d)."""
    seen = []
    for a in (s, r, d):
        if a not in seen:
            seen.append(a)
    return "abcd"[seen.index(m)] if m in seen else "abcd"[len(seen)]


def pattern(apps):
    letters, out = {}, []
    for a in apps:
        if a == "?":
            return "?"
        letters.setdefault(a, "abc"[len(letters)])
        out.append(letters[a])
    return "".join(out)


def cell_facts(cat, ref, table_ref, field_ref):
    """The facts of one cell, or None when its relation is not a table without a field."""
    if isinstance(table_ref, int):
        src = cat.table_by_id(ref, table_ref)
    else:
        src, _ = cat.table(ref, table_ref)
    if src is None:
        return {"src": "?"}, None
    fields = all_fields(cat, ref, src)
    if isinstance(field_ref, int):
        f = next((x for x in fields if x["id"] == field_ref), None)
    else:
        f = next((x for x in fields if x["name"].lower() == field_ref.lower()), None)
    if f is None:
        return {"src": "?"}, None
    declaring = next(o for o in cat.objects if o["ref"] == ref and any(x is f for x in o["fields"]))
    mods = [(o, m) for o in cat.objects if o["kind"] == "tableextension" and o["ref"] == ref
            and (o["extends"] or "").lower() == src["name"].lower() for m in o["modifies"] if m["name"].lower() == f["name"].lower()]
    own = [v for k, v in f["props"] if k == "tablerelation"]
    added = [v for _, m in mods for k, v in m["props"] if k == "tablerelation"]
    texts = own + added
    if not texts:
        return None, None
    base = texts[0]
    parts = relation_parts(base)
    if parts is None or parts[1] is not None:
        return None, None
    if len(added) > 1:
        setby = "several"
    elif not added:
        setby = "decl"
    elif not own:
        setby = "gives"
    else:
        ext = added[0]
        cond = re.match(r"\s*if\b", ext, re.I) is not None and not ends_unconditional(ext)
        setby = ("adds-cond" if cond else "adds") + ("-where" if "where" in ext.lower() else "")
    rel, _ = cat.table(ref, parts[0], src["app"])
    rtype, robs, racc, rapp = table_facts(rel)
    stype, sobs, _, sapp = table_facts(src)
    rkey = key_types(cat, ref, rel)
    if src.get("microsoft"):
        place = "-"  # a field of a table extension is never in the base table's primary key
    elif src["key"] is None:
        place = "?"
    elif f["name"].lower() not in [k.lower() for k in src["key"]]:
        place = "-"
    else:
        skey = key_types(cat, ref, src)
        at = [k.lower() for k in src["key"]].index(f["name"].lower())
        place = f"{at}:{','.join(skey)}" if skey else "?"
    fclass = {"flowfilter": "FlowFilter", "flowfield": "FlowField", "normal": "Normal"}.get(
        dict(f["props"]).get("fieldclass", "normal").lower(), "?")
    props = f["props"] + [(k, v) for _, m in mods for k, v in m["props"] if k != "tablerelation"]
    own_table = rel is not None and rel["name"].lower() == src["name"].lower() and rel["app"] == src["app"]
    facts = {
        "src": type_token(f["type"]), "class": fclass, "place": place,
        "props": field_props_token(props), "where": where_token(parts[2]), "rkey": ",".join(rkey) if rkey else "?",
        "stype": stype, "rtype": rtype, "sobs": sobs, "robs": robs, "raccess": racc,
        "apps": pattern([sapp, rapp, declaring["app"]])
        + (pattern_more(sapp, rapp, declaring["app"], mods[0][0]["app"]) if mods else "-"),
        "own": "yes" if own_table else "no", "setby": setby,
        "decl": "ext" if declaring["kind"] == "tableextension" else "table",
    }
    return facts, (rel["id"] if rel is not None else None)


def ends_unconditional(text):
    words = re.findall(r"'[^']*'|\"[^\"]*\"|\w+", text.lower())
    words = ["\0" if w[0] in "'\"" else w for w in words]
    idx = max((i for i, w in enumerate(words) if w == "else"), default=None)
    return idx is not None and idx + 1 < len(words) and words[idx + 1] != "if"


CALL = re.compile(
    r"(?:'(?P<cell>[^']*)'\s*,\s*)?(?:Database::(?P<tname>\"[^\"]+\"|\w+)|(?P<tnum>\d{2,}))\s*,\s*"
    r"(?:Row\.FieldNo\((?P<fname>\"[^\"]+\"|[^)]+)\)|(?P<fnum>\d+))")


def tests(text):
    """(name, line, body) of each [Test] procedure."""
    clean = strip_comments(text)
    for m in re.finditer(r"\[Test\]\s*procedure\s+(\w+)\s*\(", clean):
        b = clean.find("begin", m.end())
        e = clean.find("\n    end;", b)
        yield m.group(1), clean.count("\n", 0, m.start(1)) + 1, clean[b:e], clean.count("\n", 0, b) + 1


def expected_field_no(body, cell, table_id):
    """The RelationFieldNo the test expects for `cell`, as text, or None."""
    if cell is not None:
        m = re.search(r"Expect\('" + re.escape(cell) + r"_relfield',\s*'([^']*)'\)", body)
        if m:
            return m.group(1)
        m = re.search(r"Expect\('" + re.escape(cell) + r"',\s*'(\d+)/(\d+)'\)", body)
        if m:
            return m.group(2)
    m = re.search(r"<>\s*'(\d+)/(\d+)'", body)
    return m.group(2) if m else None


BASE = {"src": "Code[20]", "class": "Normal", "place": "-", "props": "-", "where": "0", "rkey": "Code[20]",
        "stype": "normal", "rtype": "normal", "sobs": "no", "robs": "no", "raccess": "public", "apps": "aba-", "own": "no",
        "setby": "decl", "decl": "table"}
RUST_FACT = {"src": "Src", "class": "Class", "place": "Place", "props": "Props", "where": "Where", "rkey": "RKey",
             "stype": "SType", "rtype": "RType", "sobs": "SObs", "robs": "RObs", "raccess": "RAccess", "apps": "Apps", "own": "Own",
             "setby": "SetBy", "decl": "Decl"}
FILES = {pr: path.rsplit("/", 1)[1] for pr, _, path in SOURCES}
# The green CI run a family comment cites, where the run is the evidence of the whole file.
RUNS = {2324: "Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), "}


def families(path):
    """Prints the proposal for `MEASURED_FAMILIES`."""
    with open(path, encoding="utf-8") as fh:
        rows = [line.rstrip("\n").split("\t") for line in fh if not line.startswith("#")]
    head, rows = rows[0], rows[1:]
    facts = head[4:]
    out = []
    for pr, _, _ in SOURCES:
        cells = [r for r in rows if r[0] == str(pr) and "?" not in r[4:]]
        tuples = {}
        for r in cells:
            tuples.setdefault(tuple(r[4:]), []).append(r)
        left = set(tuples)
        groups = []
        if pr == 2324:
            two = {}
            for t in tuples:
                two.setdefault(tuple(v for f, v in zip(facts, t) if f not in ("src", "rkey")), set()).add(t)
            for ts in two.values():
                srcs = {t[facts.index("src")] for t in ts}
                keys = {t[facts.index("rkey")] for t in ts}
                if len(ts) > 4 and len(srcs) * len(keys) == len(ts):
                    groups.append((ts, ("src", "rkey")))
                    left -= ts
        while left:
            best = None
            for x in facts:
                xi = facts.index(x)
                by_rest = {}
                for t in tuples:
                    by_rest.setdefault(t[:xi] + t[xi + 1:], set()).add(t)
                for ts in by_rest.values():
                    n = len(ts & left)
                    if len(ts) >= 2 and n and (best is None or n > best[0]):
                        best = (n, ts, (x,))
            if best is None:
                groups += [({t}, ()) for t in sorted(left)]
                break
            groups.append((best[1], best[2]))
            left -= best[1]
        for ts, varied in groups:
            t0 = next(iter(ts))
            vary = []
            for i, f in enumerate(facts):
                vals = sorted({t[i] for t in ts}) if f in varied else [t0[i]]
                if f in varied or t0[i] != BASE[f]:
                    vary.append((f, vals))
            members = [r for t in ts for r in tuples[t]]
            lines = sorted({int(r[1]) for r in members})
            tests = sorted({r[2] for r in members})
            named = ", ".join(tests) if len(tests) <= 2 else f"{tests[0]} and {len(tests) - 1} more"
            body = ", ".join(f"({RUST_FACT[f]}, &[{', '.join(chr(34) + v + chr(34) for v in vals)}])" for f, vals in vary)
            out.append(f"    // {RUNS.get(pr, '')}{FILES[pr]}: {named}.\n"
                       f"    Family {{\n        pr: {pr},\n        lines: &[{', '.join(map(str, lines))}],\n"
                       f"        vary: &[{body}],\n    }},")
    print("\n".join(out))


def main():
    if sys.argv[1] == "--families":
        families(sys.argv[2] if len(sys.argv) > 2 else "crates/al-vm/src/platform/field_relation/cells.tsv")
        return
    corpus = sys.argv[1]
    out_path = sys.argv[2] if len(sys.argv) > 2 else "crates/al-vm/src/platform/field_relation/cells.tsv"
    cat = Catalog(corpus)
    rows = []
    for pr, ref, path in SOURCES:
        text = cat.load(ref, path)
        for name, line, body, body_line in tests(text):
            seen = set()
            for cm in CALL.finditer(body):
                tref = int(cm.group("tnum")) if cm.group("tnum") else cm.group("tname")
                fref = int(cm.group("fnum")) if cm.group("fnum") else unquote(cm.group("fname"))
                if (tref, fref) in seen:
                    continue
                seen.add((tref, fref))
                facts, _ = cell_facts(cat, ref, tref, fref)
                if facts is None:
                    continue
                if expected_field_no(body, cm.group("cell"), None) != "0":
                    continue
                call_line = body_line + body.count("\n", 0, cm.start())
                row = {"pr": str(pr), "line": str(call_line), "test": name, "cell": cm.group("cell") or "-"}
                row.update({k: facts.get(k, "?") for k in COLUMNS[4:]})
                rows.append(row)
    with open(out_path, "w", encoding="utf-8") as fh:
        fh.write("# Written by tools/relation_field_no_cells.py; do not edit. One measured cell per row (al-runner issue 10396).\n")
        fh.write("\t".join(COLUMNS) + "\n")
        for r in rows:
            fh.write("\t".join(r[c] for c in COLUMNS) + "\n")
    print(f"{len(rows)} cells", file=sys.stderr)


if __name__ == "__main__":
    main()
