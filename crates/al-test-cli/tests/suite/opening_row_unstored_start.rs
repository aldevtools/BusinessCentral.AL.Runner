//! al-runner issue 10012: which starts without a stored row the assumption `opening-row-no-stored-row` serves
//! (`al-vm` `pages/open/unstored_start.rs`). The measured cells of corpus PR 1902 pass flagged, also when the test only opens
//! the page; a start that differs from every cell in one fact keeps main's refusal at the open. The objects are the neighbor
//! app of the same pull request (one copy for this test and the neighbor check).
use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const APP: &str = concat!(
    include_str!("../../../../tests/neighbors/10012-opening-row-review-r8/src/Objects.al"),
    include_str!("../../../../tests/neighbors/10012-opening-row-review-r8/src/Tests.al")
);

fn outcomes() -> Vec<(String, Outcome, Vec<Assumption>)> {
    al_testkit::outcomes_and_marks_alone_in(APP, "ORE Tests")
}

fn assert_each(
    list: &[(String, Outcome, Vec<Assumption>)],
    tests: &[&str],
    check: impl Fn(&Outcome, &[Assumption]) -> bool,
) {
    for name in tests {
        let (_, o, marks) = list
            .iter()
            .find(|(n, _, _)| n == name)
            .unwrap_or_else(|| panic!("no test {name}"));
        assert!(check(o, marks), "{name}: {o:?} {marks:?}");
    }
}

fn flagged_pass(o: &Outcome, marks: &[Assumption]) -> bool {
    *o == Outcome::Pass && marks == [Assumption::OpeningRowNoStoredRow]
}

fn refused_at_the_open(o: &Outcome, _: &[Assumption]) -> bool {
    matches!(o, Outcome::NotRun(why) if why.contains("OnOpenPage"))
}

#[test]
fn a_measured_cell_passes_flagged() {
    assert_each(
        &outcomes(),
        &["ListMissingKey_RunModal_First", "ReqInsideFilter_FirstThenOK"],
        flagged_pass,
    );
}

#[test]
fn an_open_without_a_move_is_flagged() {
    assert_each(
        &outcomes(),
        &["ListMissingKey_HelperOpensAndDropsTheHandle"],
        flagged_pass,
    );
}

#[test]
fn a_modal_list_on_unsaved_values_is_refused_at_the_open() {
    assert_each(
        &outcomes(),
        &[
            "ListUnsaved_RunModal_First",
            "ListUnsaved_RunModal_Last",
            "TempListUnsaved_RunModal_First",
            "TempListUnsaved_RunModal_Last",
        ],
        refused_at_the_open,
    );
}

#[test]
fn a_request_page_starting_outside_its_filter_is_refused_at_the_open() {
    assert_each(
        &outcomes(),
        &["ReqOutsideFilter_FirstThenOK", "ReqOutsideFilter_LastThenOK"],
        refused_at_the_open,
    );
}

#[test]
fn a_missing_key_left_by_an_extension_trigger_is_refused_at_the_open() {
    assert_each(
        &outcomes(),
        &[
            "ListExtOnly_OpenEdit_First",
            "CardExtOnly_OpenView_Last",
            "ListBaseAndExt_OpenEdit_First",
            "ListExtOnly_RunModal_First",
        ],
        refused_at_the_open,
    );
}
