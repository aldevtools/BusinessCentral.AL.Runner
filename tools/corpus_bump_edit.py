#!/usr/bin/env python3
"""The oracle.toml and oracle/README.md edit of tools/corpus_bump.sh (issue 44).

    corpus_bump_edit.py ROOT SHA RUN [MAJOR ORACLE_ID ONPREM_ID CASES ONPREM_CASES]...

Writes the new pin, the run and the artifact ids of each leg (the version's own oracle, its onprem suite and the suites
SUITE_IDS names; other suites, such as the isolation probe from another run, are left alone), and the README's pin and
leg rows.
PROVENANCE=FILE (written by tools/corpus_bump_provenance.py files) gives per major the fields of ADR-077 decision 7:
they replace the version's own; a major the file does not name (a run without a results manifest) loses them.
RELEASED_MINORS=FILE (written by tools/corpus_bump_symbols.py, a JSON list) gives the released minors of the results
manifest (ADR-078 point 3): they replace the top-level `released_minors`; without the file the list stays.
"""
import json, os, re, sys
root, sha, run, rest = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I drops the script's directory
from corpus_bump_suites import BY_SUITE, suite_table  # noqa: E402

# SUITE_IDS="<suite>:<major>=<id> ...": the artifact ids of the suites' files (tools/corpus_bump_suites.py). A suite
# moves to the run with its artifact; a version that lacks a suite whose row has a table gets it (the suite cannot be in
# oracle.toml before the pinned corpus holds its app). The onprem suite's id is the leg's positional ONPREM_ID.
suite_ids = {}
for x in os.environ.get("SUITE_IDS", "").split():
    name, _, value = x.partition(":")
    major, _, artifact = value.partition("=")
    if name not in BY_SUITE or not major or not artifact:
        sys.exit("corpus_bump_edit.py: SUITE_IDS entry %r is not <suite>:<major>=<id> of a known suite" % x)
    if artifact != "0":
        suite_ids.setdefault(name, {})[major] = artifact
# PROVENANCE: {major: {mode, fresh, reused, oldest_source_run, ci_bc_build}}; None when unset (the file is left alone).
provenance = json.load(open(os.environ["PROVENANCE"])) if os.environ.get("PROVENANCE") else None
PROVENANCE_FIELDS = ("mode", "fresh", "reused", "oldest_source_run", "ci_bc_build")
legs = [rest[i:i + 5] for i in range(0, len(rest), 5)]
# oracle.toml: the pin, then per [[version]] table its run and artifact, and those of its suites this run has.
p = root + "/oracle/oracle.toml"
t = open(p).read()
blocks = re.split(r'(?m)^(?=\[\[version\]\])', t)
# The pin is the top-level corpus_commit only; a suite with its own corpus_commit (the isolation probe,
# from another run) keeps it.
blocks[0] = re.sub(r'^corpus_commit = "[0-9a-f]+"', f'corpus_commit = "{sha}"', blocks[0], count=1, flags=re.M)
# ADR-078 point 3: the corpus's list of released minors, after the pin; a second bump replaces the line.
if os.environ.get("RELEASED_MINORS"):
    line = "released_minors = %s\n" % json.dumps(json.load(open(os.environ["RELEASED_MINORS"])))
    if re.search(r'(?m)^released_minors = ', blocks[0]):
        blocks[0] = re.sub(r'(?m)^released_minors = .*\n', lambda m: line, blocks[0], count=1)
    else:
        note = "# ADR-078 point 3: the corpus's list of released minors, from the results manifest of the run (the bump\n" \
               "# writes it; al_version::corpus_symbols derives the minor preprocessor symbols from it).\n"
        blocks[0] = re.sub(r'(?m)^(corpus_commit = .*\n)', lambda m: m.group(1) + note + line, blocks[0], count=1)
out = [blocks[0]]

def leg_fields(part, artifact):
    part = re.sub(r'^workflow_run = \d+', f'workflow_run = {run}', part, count=1, flags=re.M)
    return re.sub(r'^artifact_id = \d+', f'artifact_id = {artifact}', part, count=1, flags=re.M)


def provenance_fields(part, major):
    """The version's own table with the fields of ADR-077 decision 7 replaced, after its artifact_id."""
    part = re.sub(r'(?m)^(%s) = .*\n' % "|".join(PROVENANCE_FIELDS), '', part)
    p = provenance.get(major)
    if not p:
        return part
    lines = "".join(f'{k} = {json.dumps(p[k])}\n' for k in PROVENANCE_FIELDS)
    return re.sub(r'(?m)^(artifact_id = \d+\n)', lambda m: m.group(1) + lines, part, count=1)

for b in blocks[1:]:
    major = re.search(r'^major = (\d+)', b, re.M).group(1)
    leg = next((l for l in legs if l[0] == major), None)
    if leg:
        _, oracle, onprem, _, _ = leg
        ids = {name: per.get(major) for name, per in suite_ids.items()}
        ids["onprem"] = onprem
        parts = re.split(r'(?m)^(?=\[\[version\.suite\]\])', b)
        # The version's own oracle, then the suites this run has a file of; other suites come from other runs.
        head = leg_fields(parts[0], oracle)
        parts[0] = provenance_fields(head, major) if provenance is not None else head
        present = set()
        for i, s in enumerate(parts[1:], 1):
            name = re.search(r'^name = "([^"]+)"', s, re.M)
            name = name and name.group(1)
            present.add(name)
            if ids.get(name):
                parts[i] = leg_fields(s, ids[name])
        for name, artifact in ids.items():
            role = BY_SUITE[name]
            if artifact and name not in present and role.add:
                parts[-1] = parts[-1].rstrip("\n") + "\n\n"
                parts.append(suite_table(role, major, run, artifact) + "\n")
        b = "".join(parts)
    out.append(b)
open(p, "w").write("".join(out))
# README.md: the pin, and the leg table rows (run, artifact id, cases).
p = root + "/oracle/README.md"
t = open(p).read()
t = re.sub(r'(\| Corpus pin \| `)[0-9a-f]{40}(`)', rf'\g<1>{sha}\2', t)
for major, oracle, onprem, n, n_onprem in legs:
    t = re.sub(
        rf'^\| {major} \| ([0-9.]+) \| `[0-9a-f]+` \([^)]*\) \| \d+ \| (`[^`]+`) \| \d+ \| \d+',
        rf'| {major} | \1 | `{sha[:7]}` (the pin) | {run} | \2 | {oracle} | {n}',
        t, flags=re.M)
# A bump from a master run replaces every file: the record of PR-results bumps (tools/corpus_bump_pr.py) goes.
t = re.sub(r'\n*<!-- pr-results-bump:start -->.*?<!-- pr-results-bump:end -->\n?', '\n', t, flags=re.S)
open(p, "w").write(t)
