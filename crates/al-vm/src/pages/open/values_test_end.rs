//! What the end of a test under TestIsolation = Function does to the values the SaveValues pages stored during it
//! (al-runner issue 10450, assumption `page-save-values-function-isolation`, corpus PR 2030): they go back to what the
//! codeunit's checkpoint held, so the next test opens the page as the checkpoint left it. Only the shapes the probe
//! measures ([`Session::test_end_measured`]); every other page keeps what it stored, main's result.
//!
//! Entry points: `Session::begin_page_values` (al-testrun `start_isolation`), `Session::put_back_page_values`
//! (al-testrun `isolation::after_test`), `Session::note_put_back_open` (`values.rs` `restore_page_values`).

use super::*;
use crate::storage_checkpoint::TestEnd;
use al_builtins::assumptions::{Assumption, assume};
use std::collections::{HashMap, HashSet};

type StoredValue = (Option<usize>, usize, Value);
type Stored = Vec<StoredValue>;

/// The stored values of the SaveValues pages when a codeunit's Function-isolation checkpoint was taken.
pub struct PageValuesCheckpoint(HashMap<u32, Stored>);

/// Which runner ends the test: al-runner's own runner with TestIsolation = Function, or BC's TestRunnerHub with
/// RequiredTestIsolation = Function.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FunctionRunner {
    Own,
    Hub,
}

/// The state of the put-back between the tests of one codeunit (`PageClients::test_end_values`).
#[derive(Default)]
pub(crate) struct TestEndValues {
    /// The pages that stored values since the checkpoint or the last test end (`Session::store_page_values`).
    stored: HashSet<u32>,
    /// The pages a test end put back: a later open of one shows what main would not, and passes through the assumption.
    put_back: HashSet<u32>,
    /// A put-back ran on a BC version that inherits the measured ones (al-version
    /// `page_save_values_function_measured`): the open takes that mark too.
    inherited: bool,
    /// The pages whose stored values an earlier test of the codeunit left (`Session::start_test_method`): the page a test opens
    /// shows them, as it does for every SaveValues page on main.
    carried: HashSet<u32>,
}

impl TestEndValues {
    pub(crate) fn is_as_new(&self) -> bool {
        let TestEndValues {
            stored,
            put_back,
            inherited,
            carried,
        } = self;
        stored.is_empty() && put_back.is_empty() && !inherited && carried.is_empty()
    }

    /// A test method starts: the pages that already hold stored values carry them into it.
    pub(crate) fn begin_test(&mut self, stored_before: impl Iterator<Item = u32>) {
        self.carried = stored_before.collect();
    }

    /// An earlier test of the codeunit stored values of `object`.
    pub(in crate::pages) fn is_carried(&self, object: u32) -> bool {
        self.carried.contains(&object)
    }

    pub(in crate::pages) fn note_stored(&mut self, object: u32) {
        self.stored.insert(object);
    }
}

/// The page types of the cells (corpus PR 2030, `SdSaveValuesPages.Page.al` and `SdSaveValuesKinds.Page.al`).
const MEASURED_PAGE_TYPES: [&str; 8] = [
    "Card",
    "StandardDialog",
    "List",
    "Worksheet",
    "NavigatePage",
    "ConfirmationDialog",
    "Document",
    "ListPlus",
];

/// The types of the stored variables of the cells' pages (`SdSaveValuesKinds.Page.al`, "LT SD SV Types").
fn measured_page_value(v: &Value) -> bool {
    matches!(
        v,
        Value::Text(_)
            | Value::Code(_)
            | Value::Integer(_)
            | Value::Decimal(_)
            | Value::Boolean(_)
            | Value::Date(..)
            | Value::Option(..)
            | Value::Enum(..)
    )
}

/// How the test ended, by equality with the cells of corpus PR 2030 (`SdSaveValuesFailed.Codeunit.al`: a Card that a test
/// stored, a test that stored it, committed and ended with an unhandled error, `Error()` after `Commit()`, and the tests
/// after it, local BC 27.5, 28.5 and 29.0 under a runner codeunit with TestIsolation = Function and 28.5 and 29.0 under
/// the hub): under either runner a passed test and a test that ended with an error its body raised (trusted) put the
/// checkpoint's values back, so every later test opens blank, also after a `Commit()` of the failed test. A test that ended
/// any other way (refused, or an error the runner does not trust) puts nothing back at its own end; the tests after it are
/// served by their own end.
fn test_end_served(end: TestEnd) -> bool {
    matches!(end, TestEnd::Passed | TestEnd::FailedTrusted)
}

impl Session {
    /// The tests of a codeunit begin: the marks and notes of an earlier codeunit end. `checkpoint`: the codeunit runs under
    /// TestIsolation = Function and is no scratch run; gives what the pages have stored now.
    pub fn begin_page_values(&mut self, checkpoint: bool) -> Option<PageValuesCheckpoint> {
        self.pages.test_end_values = TestEndValues::default();
        checkpoint.then(|| PageValuesCheckpoint(self.pages.saved_values.clone()))
    }

    /// A test ended under TestIsolation = Function: every measured page that stored values during it goes back to what
    /// `cp` held (nothing, or under the hub what the codeunit's OnRun stored), for the endings [`test_end_served`]
    /// serves. On a BC version no cell ran on, the nearest measured one decides (al-version
    /// `page_save_values_function_measured`); a run with no BC version keeps main's result.
    pub fn put_back_page_values(&mut self, cp: &PageValuesCheckpoint, runner: FunctionRunner, end: TestEnd) {
        let stored = std::mem::take(&mut self.pages.test_end_values.stored);
        if !test_end_served(end) {
            return;
        }
        let target = self.engine.target.clone();
        let hub = runner == FunctionRunner::Hub;
        let Some(resolved) = al_version::page_save_values_function_measured(target.as_ref(), hub) else {
            return;
        };
        let mut any = false;
        for object in stored {
            let at_checkpoint = cp.0.get(&object);
            if !self.test_end_measured(object, at_checkpoint, runner) {
                continue;
            }
            let changed = match at_checkpoint {
                Some(values) => {
                    self.pages.saved_values.insert(object, values.clone());
                    self.pages.saved_values_committed.insert(object, values.clone());
                    true
                }
                None => {
                    // A request page's note that its values are kept outside the Object Options rows goes with them.
                    self.pages.saved_rows.remove(&object);
                    let now = self.pages.saved_values.remove(&object).is_some();
                    self.pages.saved_values_committed.remove(&object).is_some() || now
                }
            };
            if changed {
                self.pages.test_end_values.put_back.insert(object);
                any = true;
            }
        }
        if any && al_builtins::assumptions::inherited_noted(target.as_ref(), resolved.source) {
            self.pages.test_end_values.inherited = true;
        }
    }

    /// Whether the cells of corpus PR 2030 measure what a test end leaves of the values `object` stored, every fact by
    /// equality with a cell:
    /// - a page of a measured type ([`MEASURED_PAGE_TYPES`], declared), with or without a source table, a ListPart or a
    ///   page extension's variable, whose stored variables have the measured types ([`measured_page_value`]); it held
    ///   nothing at the checkpoint, or it is a Card under the hub that held what the codeunit's OnRun stored
    ///   ("LT SD SV OnRun Req": under a runner codeunit BC gives no result for such a codeunit);
    /// - under al-runner's own runner, the request page of a report without a report extension's variable that stored
    ///   Text variables only, held nothing at the checkpoint and keeps its values outside the Object Options rows
    ///   (`saved_row.rs`: not the save of a static Report.RunModal that writes the row), with no row changed by AL since,
    ///   at a test end [`test_end_served`] serves ("LT SD SV Request Page": passed; "LT SD SV Failed Request" FQ0..FQ6,
    ///   `SdSaveValuesFailed.Codeunit.al`, commit 1041a6289: after a failed test too, committed or not, every open is blank;
    ///   under the hub FQR0..FQR6 the values survive, so `runner == Own` only). Report.RunModal and report extensions are
    ///   not measured.
    fn test_end_measured(&self, object: u32, at_checkpoint: Option<&Stored>, runner: FunctionRunner) -> bool {
        let o = &self.engine.program.objects[object as usize];
        let all = |measured: &dyn Fn(&StoredValue) -> bool| {
            [
                self.pages.saved_values.get(&object),
                self.pages.saved_values_committed.get(&object),
                at_checkpoint,
            ]
            .into_iter()
            .flatten()
            .all(|values| values.iter().all(measured))
        };
        if o.report.is_some() {
            return runner == FunctionRunner::Own
                && at_checkpoint.is_none()
                && self
                    .pages
                    .saved_rows
                    .get(&object)
                    .is_none_or(SavedRow::kept_outside_rows)
                && self
                    .pages
                    .saved_row_pending
                    .iter()
                    .all(|(report, ..)| *report != object)
                && all(&|(owner, _, v)| owner.is_none() && matches!(v, Value::Text(_)));
        }
        let page_type = o
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("PageType"))
            .map(|(_, v)| v.trim());
        let is = |name: &str| page_type.is_some_and(|t| t.eq_ignore_ascii_case(name));
        MEASURED_PAGE_TYPES.iter().any(|t| is(t))
            && (at_checkpoint.is_none() || (runner == FunctionRunner::Hub && is("Card")))
            && all(&|(_, _, v)| measured_page_value(v))
    }

    /// A page opens and reads what it stored (`restore_page_values`): after a test end put this page back, the open shows
    /// what main would not.
    pub(in crate::pages) fn note_put_back_open(&self, object: u32) {
        let marks = &self.pages.test_end_values;
        if marks.put_back.contains(&object) {
            assume(Assumption::PageSaveValuesFunctionIsolation);
            if marks.inherited {
                assume(Assumption::VersionInheritsNearestMeasured);
            }
        }
    }
}
