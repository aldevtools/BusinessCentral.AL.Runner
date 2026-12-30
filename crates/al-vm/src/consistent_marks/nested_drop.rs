//! A guarded `Codeunit.Run` nested in another guarded run that fails and drops the `Consistent(false)` marks it set, in the
//! shapes of corpus PR 2340 (merged, pin pending; tests/al-language/datatypes/record/consistent/GRNMode.Codeunit.al, test
//! codeunit 82143 "GRN Tests", 36 cells identical on BC 27.5, 28.5 and 29.0; assumption guarded-run-nested-drop-cells).
//! The cells: an outer check codeunit (SingleInstance, TableNo of the document header) is run guarded with the header,
//! `Ok := Check.Run(Header)`; a local procedure of it runs the posting codeunit guarded, with no argument or with the
//! header, `Valid := Post.Run(Header)`, under CommitBehavior Ignore, Error or none; the posting codeunit inserts a row in
//! each table it marks, marks it (one table: the header's own through another variable or another table; two tables: other
//! tables), and ends with `Error('')`. The nested run returns No with code Dialog and its marks go with it; the outer run
//! then ends with `Error('')`, `Error('check failed')` or normally, and a Commit in the caller does not raise. The outer run
//! then Insert, Modify or Delete a row after the nested drop (corpus PR 2345 GRIInsertAfter.Codeunit.al "CGI Tests": the
//! nested kinds NoArg_Other, Rec_DocTable and Rec_Other under Ignore, none and Error, the three outer ends: no error on the
//! write, rolled back with an error end, kept and durable by a normal end). Not measured: a Commit in the outer codeunit, a
//! ModifyAll, DeleteAll, Rename, Truncate or RecordRef write after the nested drop (`note_write_after_drop` keeps main's
//! answer for these), a nested run that ends normally with a mark held.
//!
//! Entry points: [`cells`] (by `Session::guarded_run_end_marks` at the end of the nested run) and
//! `Session::outer_end_by_nested_cells` (at the end of the outer run).

use super::{ArgFacts, ArgFilter, ArgMarks, ArgTable, RunArg, RunEnd, RunStart};
use crate::Session;
use crate::transactions::CommitBehavior;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;

/// How the cells of corpus PR 2340 serve the drop of a nested run (`GuardedBody::drop_cells`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum DropCells {
    /// The drop is no cell of 2340 or no nested drop.
    No,
    /// The drop `guarded_run_end_marks` served before the cells (no argument, CommitBehavior Error) and that is a cell.
    Shared,
    /// The drop only the cells serve (`cells` and not `drop_scope_measured`).
    New,
    /// A `New` drop after which the outer run wrote a row by a write 2345 does not measure (`Session::note_write_after_drop`: a
    /// ModifyAll, DeleteAll, Rename, Truncate or RecordRef write), so the outer end refuses as main does.
    NewRefused,
}

/// Whether a failed nested run that left `marks` held marks, started inside an outer run that began under the
/// CommitBehavior `outer_start`, is a cell of corpus PR 2340: the outer run began with no CommitBehavior scope
/// (`Codeunit.Run` from the test), the nested run has no argument or a database record argument with no filter, and no
/// variable but the nested codeunit's own marked, released or lifted a mark. A record argument whose table a mark names
/// is the `Rec_DocTable` cell: one mark, the argument's table, set through another variable. The CommitBehavior of the
/// procedure that holds the nested call is any of the three the cells hold, so it is not read.
pub(super) fn cells(outer_start: CommitBehavior, facts: &ArgFacts, marks: usize) -> bool {
    let arg_ok = match facts.arg {
        RunArg::None => true,
        RunArg::Record {
            temporary: false,
            filter: ArgFilter::None,
            ..
        } => facts.table == ArgTable::Unmarked || facts.table == ArgTable::First && marks == 1,
        RunArg::Record { .. } | RunArg::Other => false,
    };
    outer_start == CommitBehavior::Allow
        && arg_ok
        && facts.kept
        && facts.database_set
        && !facts.releases
        && !facts.lifted_by_arg
        && facts.sets == ArgMarks::None
}

impl Session {
    /// A write of `kind` went to the log (`push_write`): in an outer run whose nested drop the cells serve, an Insert, Modify
    /// or Delete of a row through a Record variable is measured (corpus PR 2345, GRIInsertAfter.Codeunit.al: Insert :733 to
    /// :1328, Modify and Delete :1416 to :2215, CommitBehavior Error :2232 to :2533, for every nested kind and behavior; same
    /// on 27.5, 28.5, 29.0). A ModifyAll, DeleteAll, Rename, Truncate or a write through a RecordRef takes the run back to
    /// main's answer.
    pub(crate) fn note_write_after_drop(&mut self, kind: crate::state::TxWriteKind) {
        use crate::state::TxWriteKind as K;
        let measured = matches!(kind, K::Insert | K::Modify | K::Delete) && !self.through_recordref;
        for body in &mut self.tx.guarded_bodies {
            body.drop_cells = match (body.drop_cells, measured) {
                (DropCells::New, true) => DropCells::New,
                (DropCells::Shared, true) => DropCells::Shared,
                (DropCells::New | DropCells::NewRefused, _) => DropCells::NewRefused,
                (DropCells::Shared | DropCells::No, _) => DropCells::No,
            };
        }
    }

    /// The end of an outer run inside which a nested run dropped its marks in a cell of corpus PR 2340 (`start.drop_cells`),
    /// top level, no Commit since the outer run started and no mark before or after: `Ok` for the ends the cells measure,
    /// `Error('')`, `Error('check failed')` (code Dialog) or a normal end, of a SingleInstance codeunit with a TableNo that
    /// the caller ran with a database record argument that has no filter.
    pub(super) fn outer_end_by_nested_cells(&self, start: &RunStart, end: RunEnd) -> Result<(), Signal> {
        let object = start.run_object;
        if start.drop_cells == DropCells::NewRefused {
            return Err(Signal::unsupported(
                "A guarded Codeunit.Run ends after a guarded run inside it dropped its Consistent(false) marks and the run \
                 wrote a row after it by a ModifyAll, DeleteAll, Rename or RecordRef: no probe measured that",
            ));
        }
        let measured = self.engine.object_facts[object].single_instance
            && self.engine.program.objects[object].rec_slot.is_some()
            && matches!(
                start.arg,
                RunArg::Record {
                    temporary: false,
                    filter: ArgFilter::None,
                    ..
                }
            )
            && matches!(end, RunEnd::Failed("Dialog") | RunEnd::Succeeded);
        if measured {
            assume(Assumption::GuardedRunNestedDropCells);
            return Ok(());
        }
        Err(Signal::unsupported(
            "A guarded Codeunit.Run ends after a guarded run inside it dropped its Consistent(false) marks, in a shape no \
             probe measured (outcome, Commit, marks, nesting, the outer codeunit or its argument)",
        ))
    }
}
