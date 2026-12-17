//! Old citation ratchet (corpus-detach step 3). The old path-and-line corpus citations
//! (`al_test_cli::citation_scan::old_form_counts`) of each area (`crates/<name>`, `docs`) may not
//! pass the area's cap in `metrics/old-citations.toml`; an area without a row holds none. A cap only
//! goes down: cite by name (a citation token, ADR-065 amendment 2; `al-test-cli --root . --convert-citations
//! <path>`) and lower or delete the row. A cap above its count fails too, so each conversion lowers it in
//! the same change. Raising a cap needs the owner.
//!
//! The first test compares the table with the tree, so a change that adds a citation and raises its cap by one passes
//! it. The second one compares the table with the one of the base commit (on a pull request CI sets
//! `OLD_CITATION_BASE_TABLE` to a file that holds it, or to `absent` when the base has no table yet; a pull request
//! run without it fails): a cap above the base cap, or a row the base has not, fails. The cases of that rule are
//! unit-tested below.
//!
//! Only citations in prose are counted: the comments of a Rust file, a comment line of a data file, a Markdown
//! file (`citation_old.rs`). A path in a string literal is code (`include_str!`, gate evidence) or a registry
//! text, and stays; `awaiting.rs` parses the citations of the registry texts.

mod rust_scan;

use std::collections::BTreeMap;
use std::path::Path;

const TABLE: &str = "metrics/old-citations.toml";

#[test]
fn no_area_gains_old_form_citations() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap();
    let caps = rust_scan::parse_table(TABLE, &std::fs::read_to_string(root.join(TABLE)).unwrap());
    let counts = al_test_cli::citation_scan::old_form_counts(&root).unwrap();
    let mut out = Vec::new();
    for (area, n) in &counts {
        let cap = caps.get(area).copied().unwrap_or(0);
        if *n > cap {
            out.push(format!(
                "{area}: {n} old `File.al:line` citations, cap {cap}. Cite by name \
                 (`corpus:\"Codeunit\"/Test`; `al-test-cli --root . --convert-citations <path>`); \
                 raising a cap needs the owner."
            ));
        } else if *n < cap {
            out.push(format!("lower the cap for {area} to {n}"));
        }
    }
    for area in caps.keys().filter(|a| !counts.contains_key(*a)) {
        out.push(format!(
            "{area}: listed in {TABLE} but holds no old citation; delete the row."
        ));
    }
    assert!(out.is_empty(), "{}", out.join("\n"));
}

/// What the table `head` raises against the table `base`: a cap above the one of the base, and an area the base
/// has no row for. A lower cap and a deleted row are the ratchet working.
fn raises(base: &BTreeMap<String, usize>, head: &BTreeMap<String, usize>) -> Vec<String> {
    let mut out = Vec::new();
    for (area, cap) in head {
        match base.get(area) {
            None => out.push(format!(
                "{area}: a new row in {TABLE} (cap {cap}); an area without a row holds no old citation."
            )),
            Some(b) if cap > b => out.push(format!(
                "{area}: the cap goes from {b} up to {cap}; a cap only goes down."
            )),
            Some(_) => {}
        }
    }
    out
}

/// Where the table of the base comes from. CI sets `OLD_CITATION_BASE_TABLE` on a pull request to the file that holds
/// the table at the base commit, or to `absent` once it has verified (HTTP 404) that the base has none yet.
#[derive(Debug, PartialEq)]
enum Base {
    /// A local run: nothing to compare.
    Local,
    /// The base commit has no table (the pull request adds it).
    Absent,
    Table(String),
}

/// A pull request run without the variable is a CI step that failed: that must not pass the comparison.
fn base_source(var: Option<&str>, event: Option<&str>) -> Result<Base, String> {
    match (var, event) {
        (Some("absent"), _) => Ok(Base::Absent),
        (Some(path), _) => Ok(Base::Table(path.to_string())),
        (None, Some("pull_request")) => Err(
            "OLD_CITATION_BASE_TABLE is not set on a pull request: the CI step that reads the base table failed".into(),
        ),
        (None, _) => Ok(Base::Local),
    }
}

#[test]
fn no_cap_goes_up_against_the_base_branch() {
    let var = std::env::var("OLD_CITATION_BASE_TABLE").ok();
    let event = std::env::var("GITHUB_EVENT_NAME").ok();
    let base = match base_source(var.as_deref(), event.as_deref()).unwrap() {
        Base::Local | Base::Absent => return,
        Base::Table(path) => path,
    };
    let root = rust_scan::root();
    let base = rust_scan::parse_table(TABLE, &std::fs::read_to_string(base).unwrap());
    let head = rust_scan::parse_table(TABLE, &std::fs::read_to_string(root.join(TABLE)).unwrap());
    let out = raises(&base, &head);
    assert!(out.is_empty(), "{}", out.join("\n"));
}

#[cfg(test)]
mod tests {
    use super::*;

    fn table(rows: &[(&str, usize)]) -> BTreeMap<String, usize> {
        rows.iter().map(|(a, n)| (a.to_string(), *n)).collect()
    }

    #[test]
    fn a_cap_increase_with_a_matching_count_fails() {
        let out = raises(&table(&[("docs", 10)]), &table(&[("docs", 11)]));
        assert_eq!(out.len(), 1, "{out:?}");
        assert!(out[0].starts_with("docs: the cap goes from 10 up to 11"), "{out:?}");
    }

    #[test]
    fn an_unset_variable_fails_on_a_pull_request_only() {
        assert!(base_source(None, Some("pull_request")).is_err());
        assert_eq!(base_source(None, Some("push")), Ok(Base::Local));
        assert_eq!(base_source(None, None), Ok(Base::Local));
        assert_eq!(base_source(Some("absent"), Some("pull_request")), Ok(Base::Absent));
        assert_eq!(
            base_source(Some("/t/x.toml"), Some("pull_request")),
            Ok(Base::Table("/t/x.toml".into()))
        );
    }

    #[test]
    fn a_new_row_fails() {
        let out = raises(&table(&[("docs", 10)]), &table(&[("docs", 10), ("crates/al-ir", 1)]));
        assert_eq!(out.len(), 1, "{out:?}");
        assert!(out[0].starts_with("crates/al-ir: a new row"), "{out:?}");
    }

    #[test]
    fn a_lower_cap_and_a_deleted_row_pass() {
        assert!(raises(&table(&[("docs", 10), ("crates/al-ir", 1)]), &table(&[("docs", 7)])).is_empty());
        assert!(raises(&table(&[("docs", 10)]), &table(&[("docs", 10)])).is_empty());
    }
}
