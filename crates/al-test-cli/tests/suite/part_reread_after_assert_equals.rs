//! al-runner issue 11748: after the host step, a further read of the part after a first `AssertEquals` or `AsInteger()` is served
//! (`part_update_left_view.rs` `read_right_after_host_step`). The corpus probe (tests/al-language/pages/parts/
//! PartRefillReread.al, corpus pull request 2795) measures it on BC 27.5, 28.5 and 29.0; the tests here are its GoToRecord
//! cells, which main refused, with direct reads, and the shapes next to them that stay refused. When the probe is pinned,
//! delete this file and its fixtures and read the cells from the corpus.

use super::outside_fb_repros::assert_stub_outcomes as outcomes;
use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const OBJECTS: &str = include_str!("../fixtures/10407-trapped-run-part-refill/PfuObjects.al");
const PROBE: &str = include_str!("../fixtures/11748-reread/Probe.al");
const NEIGHBORS: &str = include_str!("../fixtures/11748-reread/Neighbors.al");

#[test]
fn issue_11748_further_reads_after_a_first_typed_read_show_the_refilled_row() {
    let list = outcomes(&format!("{OBJECTS}\n{PROBE}"), "LT PFU Reread Tests");
    assert_eq!(list.len(), 16);
    for (name, outcome, marks) in &list {
        assert!(
            *outcome == Outcome::Pass && marks.as_slice() == [Assumption::PartLeftViewTestFilter],
            "{name}: {outcome:?} {marks:?}"
        );
    }
}

#[test]
fn issue_11748_calls_no_cell_made_between_the_reads_stay_refused() {
    let list = outcomes(&format!("{OBJECTS}\n{NEIGHBORS}"), "LT PFU Reread Neighbors");
    assert_eq!(list.len(), 6);
    for (name, outcome, _) in &list {
        assert!(
            matches!(outcome, Outcome::NotRun(why) if why.contains("a part whose view no longer started with the rows it holds")),
            "{name}: {outcome:?}"
        );
    }
}
