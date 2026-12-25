//! The entry conditions of the four pages P4 rules (al-runner PR 7807 review): each rule runs only on the scenario its corpus
//! pin has, with every fact of that scenario required; every neighbor ends exactly as it did before the rules.
//!
//! `pages_p4_allowlists.al` holds the scenarios (the reviewers' probes of rounds 2 and 3 and more neighbors); each test ends
//! with `Error(<what it saw>)`. Two lists say how each must end, one line per test, `name<TAB>ran|refused<TAB>text`:
//! - `pages_p4_main.txt`: how the test ended before the rules, read with the runner of main at ca0c74808 (one codeunit per
//!   test). A test that is not in the second list must still end like this.
//! - `pages_p4_pinned.txt`: the tests that reach a rule on its pinned scenario, and how they end:
//!   - `Last` past a full window reads to the end of the view (`long_view.rs`, corpus:"PNL Last On Long List"/OpenView_41Rows_Last, corpus:"PNL Last On Long List"/OpenView_61Rows_Last, corpus:"PNL Last On Long List"/OpenView_100Rows_Last, corpus:"PNL Last On Long List"/OpenEdit_100Rows_Last, corpus:"PNL Last On Long List"/LookupVariableLast, corpus:"PNL Last On Long List"/LookupVariable_41Rows_Last_GetRecord, corpus:"PNL Last On Long List"/LookupVariable_61Rows_Last_GetRecord, corpus:"PNL Last On Long List"/LookupVariable_100Rows_Last_GetRecord, corpus:"PNL Last On Long List"/StaticRunModal_100Rows_Last_RecAfter): the pin's page,
//!     opened by OpenView or as a lookup variable with 41 to 100 rows, by OpenEdit or the static RunModal with 100, `Last`
//!     the first move (View45_T, View61_T, NView41_T, NView100_T, NLastTwice45_T, Edit100_T, LookupVar45_T, StaticModal100_T).
//!   - The open of the 60-row tree reads on (corpus:"PNL Last On Long List"/Tree_TempSource_60Rows_OpenView_Walk: Tree60View_T, Tree60Last_T).
//!   - The preloaded temporary Worksheet (`temp_ws_preloaded.rs`, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_Run, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_RunModal, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_LastInsertedIsFirstOfView_Run) opens on Rec with 2 to 4 rows
//!     (CWs2Rows2_T, CWs2Pin_T, CWs2MPin_T, CWs2NoteNext_T); its first typed value with `Update(false)` on the first row
//!     drops the edit and reads the view again; on another row that is refused (CWs2SecondRow_T, WsUpdOffFirstRow_T); a row
//!     that was dirty before, and a second value, keep the earlier behavior (CWs2DirtyThenUpd_T, CWs2MDirtyThenUpd_T,
//!     CWs2MDirtyThenUpdNext_T, CWs2EditTwice_T, CWs2EditThenWalk_T).
//!   - A key assigned (`Value :=`) on a `CurrPage.Run()` list is dropped (`currpage_run_typed_key.rs`, corpus:"PNL Page Var Open Row"/TempPick_TwoRowsPreloaded_CurrPageRun_HandlerTypesRow: PinKeyNext_T,
//!     NPick2Pin_T); a later call of the test is refused (NPick2After_T). `SetValue` on the key is another route
//!     (`stored_key_write.rs`), which ignores it before any save.
//!
//! `Last` past a full window on any list that starts from the state of `long_view.rs` `last_walks_to_end` (assumption
//! `last-long-list-code`, corpus PR 2357: the walk does not read the row count, the page's code, parts, extensions,
//! actions, subscribers or properties) also runs: View40_T, ExtPage45View_T, SubPage45View_T, View101_T, NSub45_T, NMan45_T,
//! NPart45_T, NView101_T, Act45View_T, Cap45View_T, LookupVar101_T, LookupVarEditable45_T, StaticModal45_T.
//! An action since the open and a table the platform computes (a virtual table) run, as the walk reads only the state it
//! starts from (neighbor rows `Part_OpenView_41Rows_ActionThenLast`, `Virtual_OpenView_Last` in
//! tests/neighbors/6924-long-list-last).
//! GoToKey past the first window and then `Last` reads on from the row moved to (NGoToKey45_T, assumption
//! `last-long-list-code`; this case measured on BC 28.5, corpus PR 2632).
//!
//! A function column on a page without parts runs in the walk of `Last`:
//! - with OnAfterGetCurrRecord: NFnC41_T, NFnFind41_T, NFnCLookup41_T; NFnCPrevious41_T runs the Previous after it, read from
//!   the values the walk noted;
//! - with OnAfterGetRecord alone, after every row the walk reads but the first: NFn45_T, NFn25_T (corpus PR 2406,
//!   LastOnLongListAfterLastMatrix.al: Shape_NoCurrFn_25Rows_View_LL `s1Log` = `R20;R21;F21;..;R25;F25`).
//!
//! `Last` keeps main's refusal after a row trigger that changes a row of the first window (it shows another value than
//! stored), on a page with a control with StyleExpr, and after a move on a page with a function column or a part.
//!
//! Everything else keeps main's outcome: a filter, a descending view, a table with triggers, a Rec OnOpenPage moved, three
//! tree levels, a non-modal Page.Run, a blank key, another typing order.

use al_testrun::Outcome;
use std::collections::BTreeMap;

const SRC: &str = include_str!("pages_p4_allowlists.al");
const MAIN: &str = include_str!("pages_p4_main.txt");
// View20_T: `Last` over 20 rows reads nothing more (`last=Yes on 20 []`), measured on BC 28.5: cell GPl_View_20R_Open_LastR1
// (`Last Yes @20 0:`, corpus PR 2632).
const PINNED: &str = include_str!("pages_p4_pinned.txt");
const CODEUNITS: [&str; 4] = ["RV Tests", "RV Tests 2", "RV Tests 3", "RV Tests 4"];

/// `name -> (ran, text)` of a list.
fn list(text: &'static str) -> BTreeMap<&'static str, (bool, &'static str)> {
    text.lines()
        .map(|l| {
            let mut parts = l.splitn(3, '\t');
            let (name, kind, text) = (parts.next().unwrap(), parts.next().unwrap(), parts.next().unwrap());
            assert!(kind == "ran" || kind == "refused", "{l}");
            (name, (kind == "ran", text))
        })
        .collect()
}

#[test]
fn each_new_page_path_runs_only_on_its_pinned_scenario() {
    let main = list(MAIN);
    let pinned = list(PINNED);
    assert!(
        pinned.keys().all(|k| main.contains_key(k)),
        "a pinned test main's list does not have"
    );
    let mut out = Vec::new();
    for codeunit in CODEUNITS {
        out.extend(al_testkit::outcomes_in(SRC, codeunit));
    }
    assert_eq!(out.len(), main.len(), "every test has a line in pages_p4_main.txt");
    let mut wrong = Vec::new();
    for (name, got) in &out {
        let Some((ran, text)) = pinned.get(name.as_str()).or_else(|| main.get(name.as_str())) else {
            wrong.push(format!("{name}: no line in pages_p4_main.txt"));
            continue;
        };
        let ok = match got {
            // A test after a refused one of its codeunit is reported as not run, with what it ended with.
            Outcome::Fail(s) | Outcome::NotRun(s) if *ran => s.contains(text),
            Outcome::NotRun(s) => s.contains(text) && !s.contains("earlier test of this codeunit"),
            _ => false,
        };
        if !ok {
            let rule = if pinned.contains_key(name.as_str()) {
                "pinned"
            } else {
                "as on main"
            };
            let kind = if *ran { "ran" } else { "refused" };
            wrong.push(format!("{name} ({rule})\n  want {kind}: {text}\n  got  {got:?}"));
        }
    }
    assert!(
        wrong.is_empty(),
        "{} of {} wrong\n{}",
        wrong.len(),
        out.len(),
        wrong.join("\n")
    );
}
