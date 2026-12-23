#!/usr/bin/env python3
"""ci-digest.py: the deciding lines of a red CI run, instead of the raw log (often 5 MB and 30,000 lines).

  ci-digest.py N                 a pull request: its failed checks, one digest per failed job
  ci-digest.py RUN_ID            a workflow run (a number of 7 digits or more: tried as a run, then as a job)
  ci-digest.py --job JOB_ID      one job
  ci-digest.py --file LOG        a saved log (`gh run view --job ID --log-failed > LOG`), or - for stdin
  Options: --repo OWNER/NAME (default aldevtools/BusinessCentral.AL.Runner), --corpus (the corpus repository
           aldevtools/BusinessCentral.AL.Language.Tests), --max-lines N (per job, default 60), --max-jobs N (default 6)

Per failed job it prints a header, a one-line class guess (infra / test failure / conflict / unknown), the names of
failing tests, and at most --max-lines lines: ##[error], panicked, FAILED, expected/actual, HTTP 4xx/5xx, timeout,
cancelled, compiler errors and the last error. Timestamps, job columns, colors, the echo of the step's script and
environment, compiler warnings and container chatter are dropped; a repeated line is shown once with a count.
Over the cap it keeps the first 2/3 and the last 1/3 of the lines, so the last error is always there.
While the run is still going, `gh run view` gives no log: the log of a finished job then comes from the API.
Needs Python 3 and the gh CLI. Exit 0 when it printed a digest, 2 when it could not read the input.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gh_util  # noqa: E402

BAD = {"failure", "timed_out", "cancelled", "startup_failure", "action_required"}
TS = re.compile(r"^﻿?\d{4}-\d\d-\d\dT[\d:.]+Z ?")
STRONG = re.compile(
    r"##\[error\]|panicked at|test result: FAILED|\bFAILED\b|^FAIL\b|error(\[E\d+\])?:|: error [A-Z]+\d+|"
    r"\bHTTP [45]\d\d\b|timed? ?out|exceeded|cancel+ed|assertion .*failed|^\s*(left|right):|\b(expected|actual)\b|"
    r"No space left|rate limit|Traceback|CONFLICT|Automatic merge failed|SAME AL OBJECT ID|stale line|"
    r"without an entry|Could not resolve host|connection (reset|refused)|shutdown signal|lost communication|"
    r"^E: |no installation candidate|exit code (1|2|101|124|137|143)\b", re.I)
BLOCK = {re.compile(r"^---- .* stdout ----$|panicked at"): 3,  # the next lines carry the message
         re.compile(r"SAME AL OBJECT ID"): 8}
NOISE = re.compile(r": warning |##\[warning\]|DeprecationWarning|already deployed|Dev endpoint ready|entryType:|"
                   r"Severity|^\s*(shell|env):|^\[command\]|write error: Broken pipe|"
                   r"^\s+(?!expected|actual|left|right)[a-z][a-z_-]*: \S*$")  # the last: `with:` inputs of a step
CONTAINER = re.compile(r"^\d*-?[\w.-]+\s+\| ")  # `docker compose logs` prefix: repeats what the runner step reports
SKIP_GROUP = re.compile(r"^##\[group\](Run |Runner Image|GITHUB_TOKEN|Operating System|Job defined at)")
CLASSES = [  # first match wins; patterns are looked for in the kept lines
    ("conflict", re.compile(r"CONFLICT|Automatic merge failed|SAME AL OBJECT ID|merge conflict", re.I)),
    ("infra", re.compile(r"\bHTTP 5\d\d\b|\bHTTP 429\b|rate limit|No space left|Could not resolve host|connection (reset|refused)|"
                         r"shutdown signal|lost communication|^E: |no installation candidate|exit code (137|143)\b|exceeded the maximum execution time|"
                         r"timed? ?out|operation was cancel", re.I)),
    ("test failure", re.compile(r"test result: FAILED|panicked at|\bFAILED\b|^FAIL\b|assertion|\b(expected|actual)\b|"
                                r": error [A-Z]+\d+|error\[E\d+\]|\bHTTP 4\d\d\b|stale line|without an entry", re.I)),
]
TEST_NAME = re.compile(r"^test (\S+) \.\.\. FAILED|^---- (\S+) stdout ----$|^FAIL[: ]+(\S+)")


def clean(raw):
    """One log line without its job/step columns, timestamp and colors; None for a line of a step's script echo."""
    text = raw.split("\t", 2)[-1] if raw.count("\t") >= 2 else raw
    if "[36;1m" in text:  # the shell source a `run:` step echoes
        return None
    return TS.sub("", gh_util.ANSI.sub("", text)).rstrip()


def digest_lines(log, max_lines=60):
    """(kept lines, failing test names, omitted count) of a raw log text."""
    lines, in_skipped_group, step, steps, forced = [], False, "", [], set()
    for raw in log.splitlines():
        text = clean(raw)
        if text is None:
            continue
        if SKIP_GROUP.match(text):
            in_skipped_group = True
            step = text[len("##[group]"):][:100]
            continue
        if text.startswith("##[endgroup]"):
            in_skipped_group = False
            continue
        if in_skipped_group and "##[error]" not in text:
            continue
        if text.strip():
            if "##[error]Process completed" in text:  # the exit code alone says little: the step and 2 lines before it
                forced.update(range(max(len(lines) - 2, 0), len(lines)))
                if step and step not in steps:
                    steps.append(step)
                    lines.append("step: " + step)
                    forced.add(len(lines) - 1)
            lines.append(text)
    kept, tests, count, order, after, cont = {}, [], {}, [], 0, []
    for i, text in enumerate(lines):
        for m in [TEST_NAME.match(text)]:
            name = m and next((g for g in m.groups() if g), None)
            if name and name not in tests:
                tests.append(name)
        block = after > 0
        after = max(after - 1, 0)
        hit = block or i in forced or (STRONG.search(text) and not NOISE.search(text))
        after = max([after] + [n for pat, n in BLOCK.items() if pat.search(text)])
        if not hit:
            continue
        if CONTAINER.match(text) and "##[error]" not in text:
            cont.append(text[:220])
            continue
        key = text if block else re.sub(r"[0-9a-f]{7,}|\d+", "#", text)
        if key in kept:
            count[key] += 1
        else:
            kept[key], count[key] = text[:220], 1
            order.append(key)
    out = [kept[k] + (f"  (x{count[k]})" if count[k] > 1 else "") for k in order] or cont[:10]
    omitted = 0
    if len(out) > max_lines:
        head = max_lines * 2 // 3
        omitted = len(out) - max_lines
        out = out[:head] + [f"... {omitted} lines omitted ..."] + out[len(out) - (max_lines - head):]
    if not out:
        out = [t[:220] for t in lines[-4:]]  # nothing matched: the log's last lines
    return out, tests, omitted


def guess_class(lines, conclusion="", conflicting=False):
    text = "\n".join(lines)
    if conflicting:
        return "conflict", "the pull request does not merge cleanly"
    for name, pat in CLASSES:
        m = pat.search(text)
        if m:
            return name, f'matched "{m.group(0)[:40]}"'
    if conclusion == "cancelled":
        return "infra", "the job was cancelled and no error line is in its log"
    return "unknown", "no known pattern; read the lines below"


def render_job(name, job_id, conclusion, log, max_lines, conflicting=False):
    lines, tests, _ = digest_lines(log, max_lines)
    cls, why = guess_class(lines, conclusion, conflicting)
    head = [f"== {name} [{conclusion or '?'}]" + (f" job {job_id}" if job_id else ""),
            f"class (guess): {cls} - {why}"]
    if tests:
        head.append("failing tests: " + ", ".join(tests[:15]) + (f" (+{len(tests) - 15} more)" if len(tests) > 15 else ""))
    body = ["  | " + l for l in lines]
    raw_n, raw_b = len(log.splitlines()), len(log.encode())
    foot = f"raw {raw_n} lines / {raw_b} bytes -> digest {len(head) + len(body)} lines / " \
           f"{sum(len(x) + 1 for x in head + body)} bytes"
    return "\n".join(head + body + [foot])


def job_log(repo, job_id, conclusion):
    try:
        log = gh_util.gh(["run", "view", "--job", str(job_id), "-R", repo, "--log-failed"])
        if not log.strip() and conclusion in ("cancelled", "timed_out"):
            log = "\n".join(gh_util.gh(["run", "view", "--job", str(job_id), "-R", repo, "--log"]).splitlines()[-400:])
    except RuntimeError as e:
        if "still in progress" not in str(e):
            raise
        log = api_job_log(repo, job_id)
    return log


def api_job_log(repo, job_id):
    """The log of a finished job of an unfinished run, which `gh run view` refuses: from the API, cut to the lines
    written while a failed step ran (the last 400 lines when no step failed). Step times are whole seconds, so a few
    lines of the neighbor steps can stay."""
    path = f"repos/{repo}/actions/jobs/{job_id}"
    try:
        raw = gh_util.gh(["api", "--allow-escape-sequences", path + "/logs"]).splitlines()
    except RuntimeError as e:
        if "unknown flag" not in str(e):
            raise
        raise RuntimeError("the run is still in progress and this gh is too old for `gh api --allow-escape-sequences`: "
                           "update gh, or wait for the run to finish")
    spans = [(s["started_at"][:19], s["completed_at"][:19]) for s in gh_util.gh_json(["api", path])["steps"]
             if s.get("conclusion") in BAD and s.get("started_at") and s.get("completed_at")]
    kept, at = [], ""
    for line in raw:
        m = TS.match(line)
        if m:
            at = m.group(0).lstrip("\ufeff")[:19]
        if any(start <= at <= end for start, end in spans):
            kept.append(line)
    # The job and step columns of `gh run view`: clean() drops them, and a tab inside the line stays.
    return "\n".join("job\tstep\t" + line for line in (kept if spans else raw[-400:]))


def failed_jobs_of_run(repo, run_id):
    data = gh_util.gh_json(["run", "view", str(run_id), "-R", repo, "--json", "jobs"], ttl=60)
    return [(j["name"], j["databaseId"], (j.get("conclusion") or "").lower()) for j in data["jobs"]
            if (j.get("conclusion") or "").lower() in BAD]


def failed_jobs_of_pr(repo, n):
    """([(name, job id, conclusion)], conflicting, head sha, checks seen) from the check rollup of the PR."""
    d = gh_util.gh_json(["pr", "view", str(n), "-R", repo, "--json", "headRefOid,mergeable,statusCheckRollup"], ttl=60)
    newest = {}
    for c in d["statusCheckRollup"] or []:
        name = c.get("name") or c.get("context")
        if name and c.get("startedAt", "") >= newest.get(name, {}).get("startedAt", ""):
            newest[name] = c
    jobs = []
    for name, c in sorted(newest.items()):
        concl = (c.get("conclusion") or c.get("state") or "").lower()
        if concl in BAD | {"error"}:
            m = re.search(r"/job/(\d+)", c.get("detailsUrl") or "")
            jobs.append((name, int(m.group(1)) if m else None, concl))
    return jobs, d["mergeable"] == "CONFLICTING", d["headRefOid"], len(newest)


def main(argv):
    repo, argv = gh_util.pick_repo(argv)
    opts = {"--max-lines": 60, "--max-jobs": 6}
    for o in opts:
        if o in argv:
            i = argv.index(o)
            opts[o] = int(argv[i + 1])
            del argv[i:i + 2]
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        return 2
    maxl, maxj = opts["--max-lines"], opts["--max-jobs"]
    try:
        if argv[0] == "--file":
            log = sys.stdin.read() if argv[1] == "-" else open(argv[1], encoding="utf-8", errors="replace").read()
            print(render_job(os.path.basename(argv[1]), None, "", log, maxl))
            return 0
        if argv[0] == "--job":
            jobs, conflicting = [("job", int(argv[1]), "failure")], False
            print(render_job("job", argv[1], "failure", job_log(repo, argv[1], "failure"), maxl))
            return 0
        n = int(argv[0])
        conflicting, head = False, ""
        if n < 10**7:
            jobs, conflicting, head, seen = failed_jobs_of_pr(repo, n)
            print(f"PR {repo}#{n} head {head[:12]}: {len(jobs)} failed of {seen} checks"
                  + ("; the PR has a merge conflict" if conflicting else ""))
        else:
            try:
                jobs = failed_jobs_of_run(repo, n)
            except RuntimeError:  # not a run id: a job id
                print(render_job("job", n, "failure", job_log(repo, n, "failure"), maxl))
                return 0
            print(f"run {repo}/{n}: {len(jobs)} failed jobs")
        real = [j for j in jobs if j[2] != "cancelled"] or jobs  # cancelled jobs follow a failed sibling
        for name, job_id, concl in real[:maxj]:
            if job_id is None:
                print(f"== {name} [{concl}]\nno job id in the check (an external status); open its link")
                continue
            print(render_job(name, job_id, concl, job_log(repo, job_id, concl), maxl, conflicting))
        rest = [j[0] for j in jobs if j not in real[:maxj]]
        if rest:
            print(f"not read ({len(rest)}): " + "; ".join(rest[:12]))
        if not jobs and conflicting:
            print("class (guess): conflict - no failed job; the PR does not merge, so CI may not have started")
        return 0
    except (RuntimeError, OSError, ValueError, IndexError, KeyError) as e:
        gh_util.fail(str(e))


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
