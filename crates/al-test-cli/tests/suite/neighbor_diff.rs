//! The table of `tools/neighbor-diff.sh` (tests/neighbors/README.md): `tools/compare_junit.py --entries FILE MAIN.xml
//! HEAD.xml` prints every test whose outcome differs between a main binary and the head binary, with the entry the
//! author wrote for it (PINNED file:line, ASSUMED id, or REFUSED text). An entry counts only when it states the head
//! result and its evidence exists. It exits 1 while a difference has no such entry, or an entry has no difference, so
//! an implementer cannot hand back a neighbor that changed without saying why. The rule: `neighbor_rule.rs`.

use std::path::{Path, PathBuf};
use std::process::Output;

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

/// One JUnit file of `al-runner --junit`, from `(name, body)` test cases (`body` is the inside of `<testcase>`).
fn junit(dir: &Path, file: &str, cases: &[(&str, &str)]) -> PathBuf {
    let mut s = String::from("<testsuites>\n  <testsuite name=\"P\" tests=\"1\">\n");
    for (name, body) in cases {
        s.push_str(&format!(
            "    <testcase classname=\"P\" name=\"{name}\" time=\"0.001\">{body}</testcase>\n"
        ));
    }
    s.push_str("  </testsuite>\n</testsuites>\n");
    let p = dir.join(file);
    std::fs::write(&p, s).unwrap();
    p
}

/// A repository root with one corpus file of 200 lines and one assumption entry, the evidence the entries cite.
fn evidence(dir: &Path) -> PathBuf {
    let root = dir.join("root");
    let corpus = root.join("corpus/tests/al-language/pages");
    std::fs::create_dir_all(&corpus).unwrap();
    std::fs::write(corpus.join("PartRefill.al"), "x\n".repeat(200)).unwrap();
    let registry = root.join("crates/al-builtins/src/assumptions");
    std::fs::create_dir_all(&registry).unwrap();
    std::fs::write(registry.join("left-view-filter.rs"), "").unwrap();
    std::fs::write(registry.join("other-id.rs"), "").unwrap();
    root
}

fn compare(dir: &Path, main: &Path, head: &Path, entries: &str) -> (i32, String) {
    compare_on(dir, main, head, entries, &[])
}

fn compare_on(dir: &Path, main: &Path, head: &Path, entries: &str, extra: &[&str]) -> (i32, String) {
    let e = dir.join("entries.tsv");
    std::fs::write(&e, entries).unwrap();
    let o: Output = std::process::Command::new("python3")
        .arg(root().join("tools/compare_junit.py"))
        .arg("--root")
        .arg(evidence(dir))
        .args(extra)
        .arg("--entries")
        .arg(&e)
        .arg(main)
        .arg(head)
        .output()
        .expect("python3 runs");
    let text = format!(
        "{}{}",
        String::from_utf8_lossy(&o.stdout),
        String::from_utf8_lossy(&o.stderr)
    );
    (o.status.code().unwrap_or(-1), text)
}

/// Like [`junit`], with the suite-level `baseline_assumptions` property of the Runner dialect.
fn junit_baseline(dir: &Path, file: &str, ids: &str, cases: &[(&str, &str)]) -> PathBuf {
    let p = junit(dir, file, cases);
    let s = std::fs::read_to_string(&p).unwrap().replace(
        "<testsuites>",
        &format!("<testsuites>\n  <properties><property name=\"baseline_assumptions\" value=\"{ids}\" /></properties>"),
    );
    std::fs::write(&p, s).unwrap();
    p
}

const REFUSED: &str = "<skipped message=\"First() on a part whose view is not pinned\" />";
const FLAGGED: &str = "<properties><property name=\"assumptions\" value=\"left-view-filter\" /></properties>";

#[test]
fn a_difference_without_an_entry_fails_and_shows_an_empty_entry() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("N1", REFUSED), ("Same", "")]);
    let head = junit(d.path(), "h.xml", &[("N1", ""), ("Same", "")]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("| test | main | head | entry |"), "{out}");
    assert!(
        out.contains("| P::N1 | not run: First() on a part whose view is not pinned | pass | MISSING |"),
        "{out}"
    );
    assert!(!out.contains("P::Same"), "{out}");
    assert!(out.contains("1 of 2 tests differ, 1 without an entry"), "{out}");
}

#[test]
fn each_kind_of_entry_lets_its_difference_through() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED), ("B", REFUSED), ("C", "")]);
    let head = junit(d.path(), "h.xml", &[("A", ""), ("B", FLAGGED), ("C", REFUSED)]);
    let entries = "# a comment\n\
        P::A\tPINNED tests/al-language/pages/PartRefill.al:120\n\
        P::B\tASSUMED left-view-filter (corpus PR 1450)\n\
        P::C\tREFUSED First() on a part whose view is not pinned\n";
    let (code, out) = compare(d.path(), &main, &head, entries);
    assert_eq!(code, 0, "{out}");
    assert!(
        out.contains("| pass | PINNED tests/al-language/pages/PartRefill.al:120 |"),
        "{out}"
    );
    assert!(
        out.contains("| pass, flagged (left-view-filter) | ASSUMED left-view-filter (corpus PR 1450) |"),
        "{out}"
    );
    assert!(out.contains("3 of 3 tests differ, 0 without an entry"), "{out}");
}

#[test]
fn an_entry_without_its_evidence_counts_as_missing() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED), ("B", REFUSED), ("C", REFUSED)]);
    let head = junit(d.path(), "h.xml", &[("A", ""), ("B", ""), ("C", "")]);
    // A PINNED entry needs a file:line, ASSUMED an id, REFUSED a text; free words are no entry.
    let entries = "P::A\tPINNED by the corpus\nP::B\tASSUMED\nP::C\tlooks right\n";
    let (code, out) = compare(d.path(), &main, &head, entries);
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("3 of 3 tests differ, 3 without an entry"), "{out}");
}

#[test]
fn a_clean_pass_that_becomes_flagged_is_a_difference() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", "")]);
    let head = junit(d.path(), "h.xml", &[("A", FLAGGED)]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("| P::A | pass | pass, flagged (left-view-filter) | MISSING |"),
        "{out}"
    );
}

#[test]
fn a_new_failure_text_differs_but_a_new_refusal_text_does_not() {
    let d = tempfile::tempdir().unwrap();
    let fail = |m: &str| format!("<failure message=\"{m}\" />");
    let (f1, f2) = (fail("Expected 1"), fail("Expected 2"));
    let main = junit(d.path(), "m.xml", &[("F", &f1), ("R", REFUSED)]);
    let head = junit(
        d.path(),
        "h.xml",
        &[("F", &f2), ("R", "<skipped message=\"another refusal\" />")],
    );
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("| P::F | fail: Expected 1 | fail: Expected 2 | MISSING |"),
        "{out}"
    );
    assert!(!out.contains("P::R"), "{out}");
}

#[test]
fn a_test_on_one_side_only_is_a_difference() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", "")]);
    let head = junit(d.path(), "h.xml", &[("A", ""), ("New", "")]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("| P::New | missing | pass | MISSING |"), "{out}");
}

#[test]
fn a_bar_in_a_reason_does_not_break_the_table() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", "<skipped message=\"a | b\" />")]);
    let head = junit(d.path(), "h.xml", &[("A", "")]);
    let (_, out) = compare(d.path(), &main, &head, "");
    assert!(out.contains("| not run: a \\| b |"), "{out}");
}

#[test]
fn files_without_a_test_fail_instead_of_showing_no_difference() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[]);
    let head = junit(d.path(), "h.xml", &[]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("neither file has a test"), "{out}");
}

#[test]
fn a_refused_entry_needs_a_head_refusal_that_starts_with_its_text() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED), ("B", ""), ("C", "")]);
    let head = junit(d.path(), "h.xml", &[("A", ""), ("B", REFUSED), ("C", REFUSED)]);
    let entries = "P::A\tREFUSED First() on a part\n\
        P::B\tREFUSED another refusal\n\
        P::C\tREFUSED First() on a part\n";
    let (code, out) = compare(d.path(), &main, &head, entries);
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("| P::A | not run: First() on a part whose view is not pinned | pass | MISSING |"),
        "{out}"
    );
    assert!(out.contains("3 of 3 tests differ, 2 without an entry"), "{out}");
}

/// The `--output-json` document of a side, from `(method, status)` rows of codeunit `P`.
fn json_doc(dir: &Path, file: &str, rows: &[(&str, &str)]) -> PathBuf {
    let tests: Vec<String> = rows
        .iter()
        .map(|(m, s)| format!("{{\"codeunitName\": \"P\", \"method\": \"{m}\", \"status\": \"{s}\"}}"))
        .collect();
    let p = dir.join(file);
    std::fs::write(&p, format!("{{\"tests\": [{}]}}", tests.join(", "))).unwrap();
    p
}

/// A test the test runner skipped (`status: skipped` in `--output-json`; JUnit has `<skipped>` for it and for a refusal)
/// is `skipped`: only a SKIPPED entry states it, and a SKIPPED entry does not state a refusal with the same text, so a
/// skip that turns into a refusal fails the check (review of PR 9898, MED-2). A flagged skip needs
/// `SKIPPED ASSUMED id[,id] text`, with the ids as an ASSUMED entry names them.
#[test]
fn a_skipped_entry_needs_a_head_the_test_runner_skipped() {
    let d = tempfile::tempdir().unwrap();
    const SKIP: &str = "<skipped message=\"skipped by the test runner: its OnBeforeTestRun answered false\" />";
    let flagged_skip = format!("{FLAGGED}{SKIP}");
    let main = junit(
        d.path(),
        "m.xml",
        &[
            ("A", ""),
            ("B", ""),
            ("C", ""),
            ("D", ""),
            ("E", ""),
            ("F", ""),
            ("G", ""),
        ],
    );
    let head = junit(
        d.path(),
        "h.xml",
        &[
            ("A", SKIP),
            ("B", SKIP),
            ("C", SKIP),
            ("D", SKIP),
            ("E", &flagged_skip),
            ("F", &flagged_skip),
            ("G", &flagged_skip),
        ],
    );
    let mj = json_doc(
        d.path(),
        "m.json",
        &[("A", "passed"), ("B", "passed"), ("C", "passed"), ("D", "passed")],
    );
    let hj = json_doc(
        d.path(),
        "h.json",
        &[
            ("A", "skipped"),
            ("B", "notRun"),
            ("C", "skipped"),
            ("D", "skipped"),
            ("E", "skipped"),
            ("F", "skipped"),
            ("G", "notRun"),
        ],
    );
    let entries = "P::A\tSKIPPED skipped by the test runner\n\
        P::B\tSKIPPED skipped by the test runner\n\
        P::C\tREFUSED skipped by the test runner\n\
        P::D\tSKIPPED another text\n\
        P::E\tSKIPPED ASSUMED left-view-filter skipped by the test runner\n\
        P::F\tSKIPPED skipped by the test runner\n\
        P::G\tSKIPPED ASSUMED left-view-filter skipped by the test runner\n";
    let json = ["--json", mj.to_str().unwrap(), hj.to_str().unwrap()];
    let (code, out) = compare_on(d.path(), &main, &head, entries, &json);
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("| P::A | pass | skipped: skipped by the test runner: its OnBeforeTestRun answered false | SKIPPED skipped by the test runner |"),
        "{out}"
    );
    assert!(
        out.contains(
            "| P::B | pass | not run: skipped by the test runner: its OnBeforeTestRun answered false | MISSING |"
        ),
        "{out}"
    );
    assert!(
        out.contains("| P::E | pass | skipped, flagged (left-view-filter)"),
        "{out}"
    );
    assert!(
        out.contains("SKIPPED ASSUMED left-view-filter skipped by the test runner |"),
        "{out}"
    );
    // F: a flagged skip with a clean SKIPPED entry; G: a flagged refusal with a SKIPPED ASSUMED entry.
    assert!(out.contains("7 of 7 tests differ, 5 without an entry"), "{out}");
}

#[test]
fn an_assumed_entry_needs_its_id_in_the_head_flags_and_in_the_registry() {
    let d = tempfile::tempdir().unwrap();
    let flagged = |id: &str| format!("<properties><property name=\"assumptions\" value=\"{id}\" /></properties>");
    let (nowhere, two) = (flagged("nowhere-id"), flagged("other-id,left-view-filter"));
    let main = junit(
        d.path(),
        "m.xml",
        &[("A", REFUSED), ("B", REFUSED), ("C", REFUSED), ("D", REFUSED)],
    );
    let head = junit(
        d.path(),
        "h.xml",
        &[("A", ""), ("B", FLAGGED), ("C", &nowhere), ("D", &two)],
    );
    let entries = "P::A\tASSUMED left-view-filter\n\
        P::B\tASSUMED other-id\n\
        P::C\tASSUMED nowhere-id\n\
        P::D\tASSUMED left-view-filter\n";
    let (code, out) = compare(d.path(), &main, &head, entries);
    assert_eq!(code, 1, "{out}");
    // D carries a second id the entry does not name.
    assert!(out.contains("| P::D |"), "{out}");
    assert!(out.contains("4 of 4 tests differ, 4 without an entry"), "{out}");
}

#[test]
fn a_pinned_entry_needs_a_clean_head_result_and_an_existing_corpus_line() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(
        d.path(),
        "m.xml",
        &[
            ("A", REFUSED),
            ("B", REFUSED),
            ("C", REFUSED),
            ("D", ""),
            ("E", REFUSED),
        ],
    );
    let head = junit(
        d.path(),
        "h.xml",
        &[("A", FLAGGED), ("B", ""), ("C", ""), ("D", REFUSED), ("E", "")],
    );
    let entries = "P::A\tPINNED tests/al-language/pages/PartRefill.al:1\n\
        P::B\tPINNED nowhere.al:1\n\
        P::C\tPINNED tests/al-language/pages/PartRefill.al:201\n\
        P::D\tPINNED tests/al-language/pages/PartRefill.al:1\n\
        P::E\tPINNED tests/al-language/pages/PartRefill.al:200\n";
    let (code, out) = compare(d.path(), &main, &head, entries);
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("| P::E | not run"), "{out}");
    assert!(out.contains("5 of 5 tests differ, 4 without an entry"), "{out}");
}

/// Corpus-detach step 4: a PINNED entry may name its case by a pinned citation token, which `--check-citations`
/// resolves at the pin and a corpus bump rewrites (al-test-cli `citation_scan.rs` reads every `differences.tsv`). A
/// pending token or a bare prefix is no entry, and the head result must be clean.
#[test]
fn a_pinned_entry_may_name_its_case_by_a_pinned_citation_token() {
    let d = tempfile::tempdir().unwrap();
    // Entries that are no pinned citation token (review r1 of PR 9588, MED 1): the citation check reads none of them
    // (`citation::find` skips each without an error), so the gate refuses them.
    const NOT_A_TOKEN: &[&str] = &[
        "corpus:foo",
        "corpus:\"<any>\"",
        "corpus:tests/al-language/x.al:12",
        "corpus: \"LT X\"",
        "corpus:Codeunit \"LT X\"",
        // A member with a non-ASCII letter: the check reads member `T` only (review r2 of PR 9588, LOW 1).
        "corpus:\"LT X\"/T\u{e4}",
    ];
    let mut m: Vec<(String, &str)> = ["A", "B", "C", "D", "E"]
        .iter()
        .map(|n| (n.to_string(), REFUSED))
        .collect();
    m[4].1 = "";
    let mut h: Vec<(String, &str)> = vec![
        ("A".into(), ""),
        ("B".into(), FLAGGED),
        ("C".into(), ""),
        ("D".into(), ""),
        ("E".into(), REFUSED),
    ];
    for i in 0..NOT_A_TOKEN.len() {
        m.push((format!("N{i}"), REFUSED));
        h.push((format!("N{i}"), ""));
    }
    let m: Vec<(&str, &str)> = m.iter().map(|(n, o)| (n.as_str(), *o)).collect();
    let h: Vec<(&str, &str)> = h.iter().map(|(n, o)| (n.as_str(), *o)).collect();
    let main = junit(d.path(), "m.xml", &m);
    let head = junit(d.path(), "h.xml", &h);
    // Built, so the citation check of this file does not read the pending token or the bare prefix as a citation.
    let pending = format!("{}-pr12:", "corpus");
    let bare = format!("{}:", "corpus");
    let mut entries = format!(
        "P::A\tPINNED corpus:\"LT PR Tests\"/First (the head's clean pass)\n\
        P::B\tPINNED corpus:\"LT PR Tests\"/First\n\
        P::C\tPINNED {pending}\"LT PR Tests\"/First\n\
        P::D\tPINNED {bare}\n\
        P::E\tPINNED corpus:\"LT PR Tests\"/First\n"
    );
    for (i, e) in NOT_A_TOKEN.iter().enumerate() {
        entries.push_str(&format!("P::N{i}\tPINNED {e}\n"));
    }
    let (code, out) = compare(d.path(), &main, &head, &entries);
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains(
            "| P::A | not run: First() on a part whose view is not pinned | pass | PINNED corpus:\"LT PR Tests\"/First"
        ),
        "{out}"
    );
    assert!(out.contains("11 of 11 tests differ, 10 without an entry"), "{out}");
}

/// The gate's token grammar (`compare_junit.py`) and the citation check's (`citation::find`) are one: every shape the
/// gate accepts is a token the check reads, so the check resolves every `PINNED corpus:` entry it lets through.
#[test]
fn every_pinned_token_the_gate_accepts_is_a_citation_the_check_reads() {
    const ACCEPTED: &[&str] = &[
        "corpus:\"LT X\"",
        "corpus:\"LT X\"/T",
        "corpus:\"LT X\"/\"A B\"",
        "corpus:table:\"T X\"",
        "corpus:\"LT X\"/T#'it''s'",
        "corpus:\"LT X\"/T (a note after a space)",
    ];
    let d = tempfile::tempdir().unwrap();
    let names: Vec<String> = (0..ACCEPTED.len()).map(|i| format!("A{i}")).collect();
    let m: Vec<(&str, &str)> = names.iter().map(|n| (n.as_str(), REFUSED)).collect();
    let h: Vec<(&str, &str)> = names.iter().map(|n| (n.as_str(), "")).collect();
    let main = junit(d.path(), "m.xml", &m);
    let head = junit(d.path(), "h.xml", &h);
    let entries: String = ACCEPTED
        .iter()
        .enumerate()
        .map(|(i, e)| format!("P::A{i}\tPINNED {e}\n"))
        .collect();
    let (code, out) = compare(d.path(), &main, &head, &entries);
    assert_eq!(code, 0, "{out}");
    for e in ACCEPTED {
        assert_pinned_token(e, "ACCEPTED");
    }
    // And every such entry of the neighbor folders of this checkout.
    for dir in std::fs::read_dir(root().join("tests/neighbors")).unwrap() {
        let tsv = dir.unwrap().path().join("differences.tsv");
        let Ok(text) = std::fs::read_to_string(&tsv) else {
            continue;
        };
        for line in text.lines() {
            if let Some((_, entry)) = line.split_once('\t')
                && let Some(rest) = entry.strip_prefix("PINNED ")
                && rest
                    .strip_prefix(al_test_cli::citation::PREFIX)
                    .is_some_and(|r| r.starts_with(':'))
            {
                assert_pinned_token(rest, &tsv.display().to_string());
            }
        }
    }
}

/// `entry` starts with a pinned citation that `citation::find` reads, and the token ends at the end of the entry or
/// before white space, so the check resolves the case the entry names (not a shorter member).
fn assert_pinned_token(entry: &str, from: &str) {
    let found = al_test_cli::citation::find(entry);
    let ok = matches!(found.first(), Some(f) if f.at.start == 0
        && entry[f.at.end..].chars().next().is_none_or(char::is_whitespace)
        && matches!(&f.citation, Ok(c) if c.status == al_test_cli::citation::Status::Pinned));
    assert!(ok, "{from}: `{entry}` is no pinned citation the check reads: {found:?}");
}

#[test]
fn an_entry_whose_test_shows_no_difference_is_stale_and_fails() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", "")]);
    let head = junit(d.path(), "h.xml", &[("A", "")]);
    let (code, out) = compare(d.path(), &main, &head, "P::A\tREFUSED x\nP::Gone\tREFUSED y\n");
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("stale entry, no difference: P::A"), "{out}");
    assert!(out.contains("stale entry, no difference: P::Gone"), "{out}");
}

/// A folder the pull request does not change (`--stale-note`, set by `tools/neighbor-diff.sh`) already has its
/// change on main: its stale entries print as a note and exit 0; an unexplained difference still fails.
#[test]
fn a_stale_entry_of_an_unchanged_folder_is_a_note_and_a_changed_folder_fails() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", "")]);
    let head = junit(d.path(), "h.xml", &[("A", "")]);
    let (code, out) = compare_on(d.path(), &main, &head, "P::A\tREFUSED x\n", &["--stale-note"]);
    assert_eq!(code, 0, "{out}");
    assert!(out.contains("note: stale entry, no difference: P::A"), "{out}");
    let (code, out) = compare(d.path(), &main, &head, "P::A\tREFUSED x\n");
    assert_eq!(code, 1, "{out}");
    let head = junit(d.path(), "h2.xml", &[("A", "<failure message=\"boom\"/>")]);
    let (code, out) = compare_on(d.path(), &main, &head, "", &["--stale-note"]);
    assert_eq!(code, 1, "{out}");
}

/// A third column names the BC version a row applies to: a major (`27`) or a major.minor (`29.1`), matched against the
/// build of the run. A row for another version neither counts nor is stale.
#[test]
fn an_entry_with_a_version_counts_only_on_runs_of_that_version() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED), ("B", "")]);
    let head = junit(d.path(), "h.xml", &[("A", ""), ("B", "")]);
    let same = junit(d.path(), "s.xml", &[("A", REFUSED), ("B", "")]);
    let pinned = "PINNED tests/al-language/pages/PartRefill.al:1";
    for (version, applies, other) in [
        ("27", "27.5.1234.0", "29.0.54011.56262"),
        ("29.1", "29.1.100.0", "29.0.54011.56262"),
        ("29.1", "29.1.100.0", "29.10.1.0"),
    ] {
        let entries = format!("P::A\t{pinned}\t{version}\n");
        let (code, out) = compare_on(d.path(), &main, &head, &entries, &["--build", applies]);
        assert_eq!(code, 0, "{version} on {applies}: {out}");
        // On another version the row neither applies nor is stale: the difference has no entry.
        let (code, out) = compare_on(d.path(), &main, &head, &entries, &["--build", other]);
        assert_eq!(code, 1, "{out}");
        assert!(
            out.contains("| P::A | not run: First() on a part whose view is not pinned | pass | MISSING |"),
            "{out}"
        );
        assert!(!out.contains("stale"), "{out}");
        // Where nothing differs on another version, its row is not stale either.
        let (code, out) = compare_on(d.path(), &main, &same, &entries, &["--build", other]);
        assert_eq!(code, 0, "{out}");
        let (code, out) = compare_on(d.path(), &main, &same, &entries, &["--build", applies]);
        assert_eq!(code, 1, "{out}");
        assert!(
            out.contains(&format!("stale entry, no difference: P::A ({version})")),
            "{out}"
        );
    }
}

#[test]
fn a_side_whose_tests_hit_a_resource_limit_fails_with_the_reason() {
    for reason in [
        "memory limit (--max-memory 3072 MB)",
        "the test used more than the time limit of 60 s",
    ] {
        let d = tempfile::tempdir().unwrap();
        let limit = format!("<skipped message=\"{reason}\" />");
        let main = junit(d.path(), "m.xml", &[("A", ""), ("B", "")]);
        let head = junit(d.path(), "h.xml", &[("A", ""), ("B", &limit)]);
        let entries = "P::B\tREFUSED memory limit\n";
        let (code, out) = compare(d.path(), &main, &head, entries);
        assert_eq!(code, 1, "{out}");
        assert!(
            out.contains(&format!(
                "head: 1 test not run for a resource limit, first P::B: {reason}"
            )),
            "{out}"
        );
    }
}

#[test]
fn a_run_where_no_test_ran_on_either_side_fails() {
    let d = tempfile::tempdir().unwrap();
    let other = "<skipped message=\"codeunit 50100 does not compile\" />";
    let main = junit(d.path(), "m.xml", &[("A", other), ("B", other)]);
    let head = junit(d.path(), "h.xml", &[("A", other), ("B", other)]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("no test ran on either side, first P::A: codeunit 50100 does not compile"),
        "{out}"
    );
}

/// The resource reasons `compare_junit.py` knows are the ones the runtime writes; a changed text fails here.
#[test]
fn the_resource_reasons_match_the_runtime_texts() {
    let text = |p: &str| std::fs::read_to_string(root().join(p)).unwrap();
    let memory = text("crates/al-testrun/src/runtime/memory.rs");
    let run = text("crates/al-testrun/src/runtime/run.rs");
    let script = text("tools/compare_junit.py");
    assert!(memory.contains("pub const REASON: &str = \"memory limit (\";"));
    assert!(run.contains("const TIME_LIMIT_REASON: &str = \"the test used more than the time limit of \";"));
    for r in ["\"memory limit (\"", "\"the test used more than the time limit of \""] {
        assert!(script.contains(r), "{r}");
    }
}

#[test]
fn a_pinned_path_must_stay_under_the_corpus() {
    let d = tempfile::tempdir().unwrap();
    let abs = d.path().join("elsewhere.al");
    std::fs::write(&abs, "x\n").unwrap();
    let main = junit(
        d.path(),
        "m.xml",
        &[("A", REFUSED), ("B", REFUSED), ("C", REFUSED), ("Z", "")],
    );
    let head = junit(d.path(), "h.xml", &[("A", ""), ("B", ""), ("C", ""), ("Z", "")]);
    let entries = format!(
        "P::A\tPINNED {}:1\nP::B\tPINNED /etc/hostname:1\nP::C\tPINNED tests//al-language/pages/PartRefill.al:1\n",
        abs.display()
    );
    let (code, out) = compare(d.path(), &main, &head, &entries);
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("3 of 4 tests differ, 3 without an entry"), "{out}");
}

#[cfg(unix)] // makes a symlink
#[test]
fn a_pinned_symlink_out_of_the_corpus_is_missing() {
    let d = tempfile::tempdir().unwrap();
    let outside = d.path().join("outside.al");
    std::fs::write(&outside, "x\n").unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED), ("Z", "")]);
    let head = junit(d.path(), "h.xml", &[("A", ""), ("Z", "")]);
    // evidence() is built by compare(); build the link after it in a second root run.
    let root = evidence(d.path());
    std::os::unix::fs::symlink(&outside, root.join("corpus/link.al")).unwrap();
    let (code, out) = compare(d.path(), &main, &head, "P::A\tPINNED link.al:1\n");
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("1 of 2 tests differ, 1 without an entry"), "{out}");
}

#[test]
fn a_baseline_that_newly_runs_through_an_assumption_is_a_difference() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", "")]);
    let head = junit_baseline(d.path(), "h.xml", "left-view-filter", &[("A", "")]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("| <baseline> | missing | pass, flagged (left-view-filter) | MISSING |"),
        "{out}"
    );
    let (code, out) = compare(
        d.path(),
        &main,
        &head,
        "<baseline>\tASSUMED left-view-filter (corpus PR 1)\n",
    );
    assert_eq!(code, 0, "{out}");
    let same = junit_baseline(d.path(), "s.xml", "left-view-filter", &[("A", "")]);
    let (code, out) = compare(d.path(), &head, &same, "");
    assert_eq!(code, 0, "{out}");
}

#[test]
fn a_malformed_entry_row_is_an_error() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED)]);
    let head = junit(d.path(), "h.xml", &[("A", "")]);
    for rows in [
        "P::A\tREFUSED x\t29\textra\n",
        "P::A\tREFUSED x\t92x\n",
        "P::A\tREFUSED x\t30\n",
        "P::A\n",
    ] {
        let (code, out) = compare(d.path(), &main, &head, rows);
        assert_eq!(code, 1, "{rows}: {out}");
        assert!(out.contains("error in the entries file"), "{rows}: {out}");
    }
}

#[test]
fn a_duplicate_entry_key_is_an_error() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED)]);
    let head = junit(d.path(), "h.xml", &[("A", "")]);
    let pinned = "PINNED tests/al-language/pages/PartRefill.al:1";
    let rows = format!("P::A\t{pinned}\t29\nP::A\t{pinned}\n");
    let (code, out) = compare_on(d.path(), &main, &head, &rows, &["--build", "29.0.1.0"]);
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("error in the entries file: duplicate key P::A"), "{out}");
    // Rows for different versions are not duplicates.
    let rows = format!("P::A\t{pinned}\t29\nP::A\t{pinned}\t28\n");
    let (code, out) = compare_on(d.path(), &main, &head, &rows, &["--build", "29.0.1.0"]);
    assert_eq!(code, 0, "{out}");
}

#[test]
fn an_assumed_entry_names_every_new_id_of_the_head() {
    let d = tempfile::tempdir().unwrap();
    let two = "<properties><property name=\"assumptions\" value=\"left-view-filter,other-id\" /></properties>";
    let main = junit(d.path(), "m.xml", &[("A", REFUSED), ("B", FLAGGED), ("Z", "")]);
    let head = junit(d.path(), "h.xml", &[("A", two), ("B", two), ("Z", "")]);
    let (code, out) = compare(
        d.path(),
        &main,
        &head,
        "P::A\tASSUMED left-view-filter\nP::B\tASSUMED other-id\n",
    );
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("2 of 3 tests differ, 1 without an entry"), "{out}");
    let (code, out) = compare(
        d.path(),
        &main,
        &head,
        "P::A\tASSUMED left-view-filter,other-id\nP::B\tASSUMED other-id\n",
    );
    assert_eq!(code, 0, "{out}");
}

#[test]
fn a_run_where_nothing_passed_on_either_side_fails() {
    let d = tempfile::tempdir().unwrap();
    let f = "<failure message=\"the app does not install\" />";
    let main = junit(d.path(), "m.xml", &[("A", f), ("B", f)]);
    let head = junit(d.path(), "h.xml", &[("A", f), ("B", f)]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("nothing passed on either side, first P::A: the app does not install"),
        "{out}"
    );
}

/// `deps/<name>/` of a neighbor app is packed at run time into `<publisher>_<name>_<version>.Source.zip` with
/// `app.json` at the archive root, so no binary is committed (README, "Dependency apps").
#[test]
fn a_dependency_folder_is_packed_into_a_source_package() {
    let d = tempfile::tempdir().unwrap();
    let dep = d.path().join("app/deps/Lib");
    std::fs::create_dir_all(dep.join("src")).unwrap();
    std::fs::write(
        dep.join("app.json"),
        "{\"id\":\"1\",\"name\":\"Lib\",\"publisher\":\"Me Inc\",\"version\":\"1.0.0.0\"}",
    )
    .unwrap();
    std::fs::write(dep.join("src/a.al"), "codeunit 50100 X { }\n").unwrap();
    let out = d.path().join("out");
    let o = std::process::Command::new("python3")
        .arg(root().join("tools/pack_deps.py"))
        .arg(d.path().join("app"))
        .arg(&out)
        .output()
        .unwrap();
    assert!(o.status.success(), "{}", String::from_utf8_lossy(&o.stderr));
    assert_eq!(String::from_utf8_lossy(&o.stdout).trim(), "1");
    let list = std::process::Command::new("python3")
        .args(["-m", "zipfile", "-l"])
        .arg(out.join("Me_Inc_Lib_1.0.0.0.Source.zip"))
        .output()
        .unwrap();
    let list = String::from_utf8_lossy(&list.stdout);
    assert!(list.contains("app.json") && list.contains("src/a.al"), "{list}");
    let script = std::fs::read_to_string(root().join("tools/neighbor-diff.sh")).unwrap();
    assert!(
        script.contains("--dep \"$out/$name.packages\""),
        "the script passes the packages to both runs"
    );
}

fn git(repo: &Path, args: &[&str]) {
    let o = std::process::Command::new("git")
        .args(args)
        .current_dir(repo)
        .output()
        .unwrap();
    assert!(
        o.status.success(),
        "git {args:?}: {}",
        String::from_utf8_lossy(&o.stderr)
    );
}

/// A new git repository that holds copies of `scripts` under tools/, so an answer of the script does not depend on
/// this checkout's files or history.
fn script_repo(scripts: &[&str]) -> tempfile::TempDir {
    let d = tempfile::tempdir().unwrap();
    std::fs::create_dir_all(d.path().join("tools")).unwrap();
    for f in scripts {
        std::fs::copy(root().join("tools").join(f), d.path().join("tools").join(f)).unwrap();
    }
    git(d.path(), &["init", "-q"]);
    d
}

/// Commits every file of `repo`.
fn commit_all(repo: &Path) {
    git(repo, &["add", "."]);
    git(
        repo,
        &[
            "-c",
            "user.name=t",
            "-c",
            "user.email=t@t",
            "commit",
            "-q",
            "-m",
            "base",
        ],
    );
}

/// `neighbor-diff.sh --stale-mode APP` says "note" only for a folder inside the repository (physical path) that git
/// reports unchanged; an app outside the repository, or one reached through a symlink, is judged by its real path.
#[cfg(unix)] // makes a symlink
#[test]
fn the_stale_note_needs_a_folder_inside_the_repository_that_git_reports_unchanged() {
    // A repository of its own: the neighbor folders of this checkout are deleted once their fixes merge.
    let repo = script_repo(&["neighbor-diff.sh", "binary-inputs.txt", "citations_only.py"]);
    let inside = repo.path().join("tests/neighbors/topic");
    std::fs::create_dir_all(&inside).unwrap();
    std::fs::write(inside.join("differences.tsv"), "P::A\tREFUSED x\n").unwrap();
    commit_all(repo.path());
    let mode = |app: &Path| -> String {
        let o = std::process::Command::new("bash")
            .arg(repo.path().join("tools/neighbor-diff.sh"))
            .args(["--base", "HEAD", "--stale-mode"])
            .arg(app)
            .current_dir(repo.path())
            .output()
            .unwrap();
        assert!(o.status.success(), "{}", String::from_utf8_lossy(&o.stderr));
        String::from_utf8(o.stdout).unwrap().trim().to_string()
    };
    let d = tempfile::tempdir().unwrap();
    let outside = d.path().join("probe");
    std::fs::create_dir_all(&outside).unwrap();
    std::fs::write(outside.join("differences.tsv"), "P::A\tREFUSED x\n").unwrap();
    assert_eq!(mode(&outside), "strict");
    assert_eq!(mode(&inside), "note");
    let link = d.path().join("link");
    std::os::unix::fs::symlink(&inside, &link).unwrap();
    // The symlink resolves to the same folder, so both get the same answer, never a path git cannot place.
    assert_eq!(mode(&link), "note");
}

/// A corpus bump rewrites the citation tokens of a neighbor folder's `differences.tsv` (review r1 of PR 9588, MED 2).
/// Its rows are already on main, so a folder whose only change against BASE is such a rewrite stays "note"; any other
/// change of the file, or of another file of the folder, is "strict".
#[test]
fn a_folder_whose_only_change_is_a_citation_rewrite_keeps_the_stale_note() {
    let d = script_repo(&["neighbor-diff.sh", "binary-inputs.txt", "citations_only.py"]);
    let repo = d.path();
    let app = repo.join("tests/neighbors/topic");
    std::fs::create_dir_all(app.join("src")).unwrap();
    let token = |name: &str| format!("{}:\"{name}\"/T", "corpus");
    let tsv = app.join("differences.tsv");
    std::fs::write(&tsv, format!("P::A\tPINNED {}\n", token("LT Old"))).unwrap();
    std::fs::write(app.join("src/a.al"), "codeunit 50100 X { }\n").unwrap();
    commit_all(repo);
    let mode = || -> String {
        let o = std::process::Command::new("bash")
            .arg(repo.join("tools/neighbor-diff.sh"))
            .args(["--base", "HEAD", "--stale-mode"])
            .arg(&app)
            .current_dir(repo)
            .output()
            .unwrap();
        assert!(o.status.success(), "{}", String::from_utf8_lossy(&o.stderr));
        String::from_utf8(o.stdout).unwrap().trim().to_string()
    };
    assert_eq!(mode(), "note");
    std::fs::write(&tsv, format!("P::A\tPINNED {}\n", token("LT New"))).unwrap();
    assert_eq!(mode(), "note", "a citation rewrite only");
    std::fs::write(&tsv, format!("P::A\tPINNED {}\nP::B\tREFUSED x\n", token("LT New"))).unwrap();
    assert_eq!(mode(), "strict", "a row added");
    std::fs::write(&tsv, format!("P::A\tPINNED {}\n", token("LT New"))).unwrap();
    std::fs::write(app.join("src/a.al"), "codeunit 50100 Y { }\n").unwrap();
    assert_eq!(mode(), "strict", "a rewrite and a source change");
}

/// `neighbor-diff.sh --main-sidecar` says "own" when tools/dotnet-sidecar differs from BASE (the main run then drops
/// ALRT_DOTNET_SIDECAR, which names the head's sidecar in CI, and builds the sidecar built into the main binary), else
/// "shared". A sidecar-only change otherwise runs the head sidecar on both sides and shows no difference.
#[test]
fn the_main_run_gets_its_own_sidecar_when_the_sidecar_sources_differ() {
    // A repository of its own with the script, so the answer does not depend on this checkout's history.
    let d = script_repo(&["neighbor-diff.sh", "binary-inputs.txt"]);
    let repo = d.path();
    std::fs::create_dir_all(repo.join("tools/dotnet-sidecar")).unwrap();
    std::fs::write(repo.join("tools/dotnet-sidecar/Dispatch.cs"), "// main\n").unwrap();
    commit_all(repo);
    let answer = || -> String {
        let o = std::process::Command::new("bash")
            .arg(repo.join("tools/neighbor-diff.sh"))
            .args(["--base", "HEAD", "--main-sidecar"])
            .current_dir(repo)
            .output()
            .unwrap();
        assert!(o.status.success(), "{}", String::from_utf8_lossy(&o.stderr));
        String::from_utf8(o.stdout).unwrap().trim().to_string()
    };
    assert_eq!(answer(), "shared");
    std::fs::write(repo.join("tools/dotnet-sidecar/Dispatch.cs"), "// head\n").unwrap();
    assert_eq!(answer(), "own", "a changed sidecar source");
    git(repo, &["checkout", "-q", "--", "tools/dotnet-sidecar"]);
    std::fs::write(repo.join("tools/dotnet-sidecar/New.cs"), "// head\n").unwrap();
    assert_eq!(answer(), "own", "a new, untracked sidecar source");
    let script = std::fs::read_to_string(root().join("tools/neighbor-diff.sh")).unwrap();
    assert!(
        script.contains("main_env=(-u ALRT_DOTNET_SIDECAR)") && script.contains("env \"${side_env[@]}\""),
        "the main run drops ALRT_DOTNET_SIDECAR when its sidecar is its own"
    );
}

/// A test that passes clean on a head whose install baseline ran through an assumption rests on that assumption:
/// its ASSUMED entry may name the baseline ids, and must name every new one.
#[test]
fn an_assumed_entry_of_a_test_counts_the_flagged_baseline_of_its_run() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", REFUSED), ("Z", "")]);
    let head = junit_baseline(d.path(), "h.xml", "left-view-filter", &[("A", ""), ("Z", "")]);
    let baseline = "<baseline>\tASSUMED left-view-filter\n";
    let (code, out) = compare(
        d.path(),
        &main,
        &head,
        &format!("{baseline}P::A\tASSUMED left-view-filter\n"),
    );
    assert_eq!(code, 0, "{out}");
    // An id that is neither the test's nor the baseline's still counts as missing.
    let (code, out) = compare(d.path(), &main, &head, &format!("{baseline}P::A\tASSUMED other-id\n"));
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("2 of 3 tests differ, 1 without an entry"), "{out}");
    // A baseline id the entry leaves out is a new id of the head the entry does not name.
    let two = junit_baseline(d.path(), "h2.xml", "left-view-filter,other-id", &[("A", ""), ("Z", "")]);
    let (code, out) = compare(
        d.path(),
        &main,
        &two,
        "<baseline>\tASSUMED left-view-filter,other-id\nP::A\tASSUMED left-view-filter\n",
    );
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("2 of 3 tests differ, 1 without an entry"), "{out}");
}

/// The flagged baseline of a run covers a test only when the head ran it (pass or fail): a test the head did not run
/// is never covered by an ASSUMED entry, or a whole suite refused after a flagged read would pass the check.
#[test]
fn an_assumed_entry_does_not_cover_a_test_the_head_did_not_run() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", "")]);
    let head = junit_baseline(d.path(), "h.xml", "left-view-filter", &[("A", REFUSED)]);
    let (code, out) = compare(
        d.path(),
        &main,
        &head,
        "<baseline>\tASSUMED left-view-filter\nP::A\tASSUMED left-view-filter\n",
    );
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("MISSING"), "{out}");
}

/// A head that runs no test while main ran them is a difference per test, not a run that cannot be compared.
#[test]
fn a_head_that_runs_nothing_where_main_ran_is_a_difference_per_test() {
    let d = tempfile::tempdir().unwrap();
    let main = junit(d.path(), "m.xml", &[("A", ""), ("B", "")]);
    let head = junit(d.path(), "h.xml", &[("A", REFUSED), ("B", REFUSED)]);
    let (code, out) = compare(d.path(), &main, &head, "");
    assert_eq!(code, 1, "{out}");
    assert!(!out.contains("not compared"), "{out}");
    assert!(out.contains("2 of 2 tests differ, 2 without an entry"), "{out}");
    let refused = "REFUSED First() on a part";
    let (code, out) = compare(d.path(), &main, &head, &format!("P::A\t{refused}\nP::B\t{refused}\n"));
    assert_eq!(code, 0, "{out}");
    // The same holds the other way round: main ran nothing, head runs them.
    let (code, out) = compare(d.path(), &head, &main, "");
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("2 of 2 tests differ, 2 without an entry"), "{out}");
}
