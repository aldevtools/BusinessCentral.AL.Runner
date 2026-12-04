//! `''` on an Enum without a blank member, evaluated into a TableFilter field (al-builtins `evaluate.rs` `into_table_filter`,
//! assumption `tablefilter-quoted-blank-kept`, corpus PR 1947 TableFilterBlankAndQuoted.al:179-193): rejected with the
//! measured error under GlobalLanguage 1033, refused under another language. The AL is the neighbor app's
//! (tests/neighbors/fix-sshadows-tablefilter), one copy. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/fix-sshadows-tablefilter/src/TfqNeighbors.al");

#[test]
fn an_enum_without_a_blank_member_rejects_the_quoted_blank_in_1033_and_refuses_it_in_another_language() {
    let l = al_testkit::compile_apps(vec![al_testkit::app(NEIGHBORS)]);
    let engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "NB TFQ Tests")
        .expect("the codeunit");
    let mut hits = Vec::new();
    let o = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    let outcome = |name: &str| {
        &o.iter()
            .find(|(n, _)| n == name)
            .unwrap_or_else(|| panic!("{name}: {o:?}"))
            .1
    };
    let flags = |name: &str| {
        hits.iter()
            .find(|(h, _)| h == name)
            .map(|(_, m)| m.clone())
            .unwrap_or_default()
    };
    for name in [
        "EnumNoBlank_ResultUsed",
        "EnumNoBlank_LastError",
        "EnumNoBlank_FilledHolder",
        "EnumNoBlank_Statement",
        "EnumNoBlank_Captions",
        "EnumNoBlank_SecondCondition",
    ] {
        assert_eq!(*outcome(name), Outcome::Pass, "{name}");
        assert!(flags(name).contains(&Assumption::TablefilterQuotedBlankKept), "{name}");
    }
    assert!(
        matches!(outcome("EnumNoBlank_OtherLanguage"),
            Outcome::NotRun(w) if w.contains("`''` on an Enum without a blank member under another language than 1033")),
        "{:?}",
        outcome("EnumNoBlank_OtherLanguage")
    );
}
