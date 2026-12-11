//! Old citation ratchet (corpus-detach step 3). The old path-and-line corpus citations
//! (`al_test_cli::citation_scan::old_form_counts`) of each area (`crates/<name>`, `docs`) may not
//! pass the area's cap in `metrics/old-citations.toml`; an area without a row holds none. A cap only
//! goes down: cite by name (a citation token, ADR-065 amendment 2; `al-test-cli --root . --convert-citations
//! <path>`) and lower or delete the row. A cap above its count fails too, so each conversion lowers it in
//! the same change. Raising a cap needs the owner.
//!
//! The first test compares the table with the tree, so a change that adds a citation and raises its cap by one passes
//! it. The second one compares the table with the one of the base branch (CI sets `OLD_CITATION_BASE_TABLE` to a
//! file that holds it, on a pull request, once main has the table): a cap above the base cap, or a row the base
//! has not, fails. The cases of that rule are unit-tested below.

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

#[test]
fn no_cap_goes_up_against_the_base_branch() {
    let Some(base) = std::env::var_os("OLD_CITATION_BASE_TABLE") else {
        return; // Local run, or main has no table yet: the CI step sets the variable on a pull request.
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
