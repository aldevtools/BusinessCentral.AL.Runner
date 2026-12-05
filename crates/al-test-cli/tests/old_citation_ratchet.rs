//! Old citation ratchet (corpus-detach step 3). The old path-and-line corpus citations
//! (`al_test_cli::citation_scan::old_form_counts`) of each area (`crates/<name>`, `docs`) may not
//! pass the area's cap in `metrics/old-citations.toml`; an area without a row holds none. A cap only
//! goes down: cite by name (a citation token, ADR-065 amendment 2; `al-test-cli --root . --convert-citations
//! <path>`) and lower or delete the row. A cap above its count fails too, so each conversion lowers it in
//! the same change. Raising a cap needs the owner.

mod rust_scan;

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
