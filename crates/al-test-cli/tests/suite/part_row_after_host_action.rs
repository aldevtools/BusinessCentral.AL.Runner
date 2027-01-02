//! The host's control set again after a host action, the part's `Rec` left on the client's row: the shapes no cell measured
//! keep main's answer (al-runner issue 12572). The measured shape is pinned by corpus PR 3317.

use crate::user_reports::{all_pass, run_with_deps};

#[test]
fn unmeasured_shapes_keep_the_previous_answer() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/12572-part-row/Narrowings.al"),
    ));
}
