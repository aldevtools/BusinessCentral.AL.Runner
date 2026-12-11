//! Writes `crates/al-sema/src/alcodes/keyword_recovery.tsv` from the must-not-compile corpus. Ignored: run it after a
//! corpus bump that adds or changes the cases 3222 to 3742, with the table emptied first (so that each case gives its
//! first diagnostic alone):
//!
//! `: > crates/al-sema/src/alcodes/keyword_recovery.tsv && AL_WRITE_RECOVERY_TABLE=1 cargo test -p al-test-cli --lib
//! write_keyword_recovery_table -- --ignored`
//!
//! A case becomes a row when we give exactly one diagnostic for it and alc's list holds that code and more: the row's
//! shape is the file with the word masked ([`al_sema::alcodes::keyword_recovery::shape_of`]), its list the expected
//! diagnostics but that first one. Words of one shape with one list share a row. Two lists for one shape and word stop
//! the run.

use crate::mnc;
use std::collections::BTreeMap;

type List = Vec<(String, String)>;

#[test]
#[ignore = "writes the table from the corpus; see the module header"]
fn write_keyword_recovery_table() {
    if std::env::var_os("AL_WRITE_RECOVERY_TABLE").is_none() {
        return;
    }
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../corpus/tests/must-not-compile");
    // shape -> word -> (list, cases)
    let mut table: BTreeMap<String, BTreeMap<String, (List, Vec<String>)>> = BTreeMap::new();
    for case in mnc::read_cases(&root).expect("corpus cases") {
        let number: u32 = case.name.split('-').next().and_then(|n| n.parse().ok()).unwrap_or(0);
        if !(3222..=3742).contains(&number) || case.from.is_some() || case.until.is_some() {
            continue;
        }
        let (ws, _, mut diags) = mnc::compile(&case, 29);
        diags.sort_by(|a, b| a.site().cmp(&b.site()));
        diags.dedup_by(|a, b| a.site() == b.site());
        let [first] = diags.as_slice() else { continue };
        let Some((shape, word)) = al_sema::alcodes::keyword_recovery::shape_of(&ws, first) else {
            continue;
        };
        let mut list = case.expect.clone();
        let Some(at) = list.iter().position(|(c, _)| c == first.code) else {
            continue;
        };
        list.remove(at);
        if list.is_empty() {
            continue;
        }
        let entry = table.entry(shape).or_default().entry(word.clone()).or_default();
        assert!(
            entry.1.is_empty() || entry.0 == list,
            "two lists for {word}: {} and {}",
            entry.1.join(","),
            case.name
        );
        entry.0 = list;
        entry.1.push(case.name.clone());
    }
    let mut out = String::from(
        "# shape\twords\tdiagnostics behind the first one (code: text, separated by \" \u{a6} \")\tcases\n\
         # Written by `write_keyword_recovery_table` (al-test-cli, mnc_recovery_table.rs); see keyword_recovery.rs.\n",
    );
    for (shape, words) in &table {
        let mut by_list: BTreeMap<&List, (Vec<&str>, Vec<&str>)> = BTreeMap::new();
        for (word, (list, cases)) in words {
            let e = by_list.entry(list).or_default();
            e.0.push(word);
            e.1.extend(cases.iter().map(|c| c.split('-').next().unwrap_or("")));
        }
        for (list, (words, cases)) in by_list {
            let list: Vec<String> = list.iter().map(|(c, t)| format!("{c}: {t}")).collect();
            out.push_str(&format!(
                "{shape}\t{}\t{}\t{}\n",
                words.join(","),
                list.join(" \u{a6} "),
                cases.join(",")
            ));
        }
    }
    let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../al-sema/src/alcodes/keyword_recovery.tsv");
    std::fs::write(path, out).expect("write the table");
}
