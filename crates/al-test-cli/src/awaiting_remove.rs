//! The edits that remove an awaited assumption whose pinned tests all pass (ADR-081 decision 3, `Verdict::Remove` of
//! `awaiting.rs`). Deleting the entry is not safe to do alone: a gate on `assume(...)` may hold clauses the pin does
//! not measure, and those must refuse after the bump (recurring finding 24). So `--awaiting-assumptions` prints the
//! exact edits and the bump pull request applies them: the entry file, every line that names the registry variant,
//! and every line that names one of the entry's corpus pull requests, with the pinned citation of each awaited case.
//! Entry points: `edits` (pure), `texts` (reads the repository).

use crate::awaiting::{self, Awaited, Entry};
use crate::citation::{Citation, Status};
use std::path::{Path, PathBuf};

/// The folder of the registry's entry files, one `<id>.rs` each.
pub const ENTRY_DIR: &str = "crates/al-builtins/src/assumptions";
/// The folders whose texts may name an assumption or cite its probe.
const SEARCHED: &[&str] = &["crates", "docs", "tests/neighbors"];

/// The registry variant an entry file declares: the name before ` =>` on its first line.
pub fn variant(entry_file: &str) -> Option<&str> {
    let first = entry_file.lines().find(|l| !l.trim().is_empty())?;
    let v = first.split(" =>").next()?.trim();
    (!v.is_empty() && v.chars().all(|c| c.is_ascii_alphanumeric())).then_some(v)
}

/// The corpus pull requests of `e`'s awaited citations.
fn prs(e: &Entry) -> Vec<u32> {
    let mut v: Vec<u32> = e
        .awaiting
        .cases
        .iter()
        .filter_map(|c| match awaiting::parse(c) {
            Ok(Awaited::Citation(Citation {
                status: Status::Pending(n),
                ..
            })) => Some(n),
            _ => None,
        })
        .collect();
    v.sort();
    v.dedup();
    v
}

/// The edits that remove `e` (registry variant `variant`), over the repository texts `texts` (path, text).
pub fn edits(e: &Entry, variant: &str, texts: &[(PathBuf, String)]) -> Vec<String> {
    let mut out = vec![format!("delete {ENTRY_DIR}/{}.rs (registry variant {variant})", e.id)];
    for &case in e.awaiting.cases {
        if let Ok(Awaited::Citation(c)) = awaiting::parse(case) {
            let pinned = Citation {
                status: Status::Pinned,
                ..c
            };
            out.push(format!("cite `{pinned}` where the code cites `{case}`"));
        }
    }
    let named = format!("Assumption::{variant}");
    let prs = prs(e);
    let cites_probe = |l: &str| {
        let low = l.to_lowercase();
        let number = |pat: String| ends_word(&low, &pat, |c| c.is_ascii_digit());
        prs.iter()
            .any(|n| number(format!("-pr{n}")) || number(format!("pr {n}")))
    };
    for (path, text) in texts {
        if path.ends_with(format!("{}.rs", e.id)) {
            continue;
        }
        for (i, l) in text.lines().enumerate() {
            let names = ends_word(l, &named, |c| c.is_ascii_alphanumeric());
            let what = match (names, cites_probe(l)) {
                (true, _) => "names the assumption: remove the gate or keep its unmeasured clauses refused",
                (false, true) => "cites the probe: cite the pin",
                (false, false) => continue,
            };
            out.push(format!("{}:{}: {what}: {}", path.display(), i + 1, l.trim()));
        }
    }
    out.push(
        "then: every shape the entry lists beyond the pin refuses (recurring finding 24); `al-test-cli --assumptions-doc`"
            .into(),
    );
    out
}

/// Whether `pat` occurs in `l` with no `more` character right after it (`Assumption::Logo` is not
/// `Assumption::LogoSizes`, PR 1594 is not PR 15940).
fn ends_word(l: &str, pat: &str, more: fn(char) -> bool) -> bool {
    l.match_indices(pat)
        .any(|(at, _)| !l[at + pat.len()..].starts_with(more))
}

/// The UTF-8 files of `SEARCHED` under `root` (paths relative to `root`).
pub fn texts(root: &Path) -> Result<Vec<(PathBuf, String)>, String> {
    let mut files = Vec::new();
    for dir in SEARCHED {
        let d = root.join(dir);
        if d.is_dir() {
            crate::citation_scan::walk(&d, &mut files)?;
        }
    }
    Ok(files
        .into_iter()
        .filter_map(|f| {
            let text = std::fs::read_to_string(&f).ok()?;
            Some((f.strip_prefix(root).unwrap_or(&f).to_path_buf(), text))
        })
        .collect())
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_testrun::assumptions::Awaiting;

    #[test]
    fn the_variant_is_the_name_before_the_arrow() {
        assert_eq!(
            variant("AppLogoJpegSizes => {\n    id: \"x\",\n"),
            Some("AppLogoJpegSizes")
        );
        assert_eq!(variant("// no\n"), None);
    }

    #[test]
    fn the_edits_name_the_file_the_gates_and_the_citations() {
        let e = Entry {
            id: "logo-sizes",
            awaiting: Awaiting {
                issues: &[1],
                cases: &[concat!("corpus", r#"-pr1594:"LT Logo""#)],
                since: "2026-11-28",
            },
        };
        let texts = vec![
            (
                PathBuf::from("crates/a.rs"),
                "x\n  if assume(Assumption::Logo) {\nAssumption::LogoSizes2\n".into(),
            ),
            (
                PathBuf::from("docs/b.md"),
                "open corpus PR 1594 (Us.al)\nPR 15940\n".into(),
            ),
            (
                PathBuf::from("crates/al-builtins/src/assumptions/logo-sizes.rs"),
                "Logo => {\n".into(),
            ),
        ];
        let got = edits(&e, "Logo", &texts);
        assert_eq!(
            got[..5],
            [
                "delete crates/al-builtins/src/assumptions/logo-sizes.rs (registry variant Logo)".to_string(),
                concat!("cite `", "corpus", r#":"LT Logo"` where the code cites `"#, "corpus", r#"-pr1594:"LT Logo"`"#)
                    .to_string(),
                "crates/a.rs:2: names the assumption: remove the gate or keep its unmeasured clauses refused: if assume(Assumption::Logo) {"
                    .to_string(),
                "docs/b.md:1: cites the probe: cite the pin: open corpus PR 1594 (Us.al)".to_string(),
                "then: every shape the entry lists beyond the pin refuses (recurring finding 24); `al-test-cli --assumptions-doc`"
                    .to_string(),
            ]
        );
        assert_eq!(got.len(), 5);
    }
}
