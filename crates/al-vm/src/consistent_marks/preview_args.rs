//! How a guarded `Codeunit.Run` ends while `Record.Consistent(false)` marks are held, in the shapes of the posting preview
//! and of a document's Post action: the cells of corpus PR 1709 (errors/ConsistentGuardedRunPreviewArgs.al, codeunit 88466
//! "GRV Tests"; not yet in the pinned corpus), run through the assumption `guarded-run-consistent-preview`. Every cell
//! returns false with the inner error, and the marks set inside the run are gone. Every other shape gets `false`, and the
//! caller keeps main's result.
//!
//! Entry point: `Session::preview_run_end` (by `Session::guarded_run_end_marks`).

use super::page_args::ArgFields;
use super::page_view::PageRecFacts;
use super::{ArgFacts, ArgTable, ConsistentMark, MarkState, RunArg, RunEnd, RunStart};
use crate::Session;
use crate::transactions::CommitBehavior;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::value::{PageViewOpen, RecordState, RtType, Value};
use std::rc::Weak;

/// The record argument shapes of the cells. Each is a database record in filter group 0, without marked rows or MarkedOnly.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum PreviewArg {
    /// The filters of the Rec of a Document page on a table whose primary key is an Enum field then a Code field (`GRV D`,
    /// :120-:154; the page itself `preview_run_end` reads from the page's view mark, `PageRecFacts`): in filter group 2 the
    /// page's SourceTableView `where("Doc Kind" = filter(<member>))`, an equality on the Enum key field
    /// to the member with this ordinal; in filter group 0 the page's OnOpenPage `SetRange("Date Filter", 0D, WorkDate())`,
    /// on a field of FieldClass FlowFilter, then (`no_filter`) the TestPage filter `"No." = 1`, an equality on the Code key
    /// field (the InvoiceTpFilter cells). `date_end` is the date the range ends at, compared with the WorkDate.
    DocView {
        ordinal: i32,
        no_filter: bool,
        date_end: i32,
    },
    /// A record of a table whose primary key is an Enum, a Code and an Integer field (`GRV A3`), with `SetRange("Source
    /// Type", 39)` on an Integer field outside the key, `SetRange("Source No.", 'S1')` on a Code field outside the key, then
    /// `SetRange("Activity Type", <member>)` on the Enum key field, the member with this ordinal (`RecThenEnd` 'ThreeKey'
    /// and 'ThreeKeyInvt').
    ThreeKey { ordinal: i32 },
    /// A record of a table whose primary key is a Code then an Integer field (`GRV S2`), with `SetRange("No.", '1')` on the
    /// Code key field (`RecThenEnd` 'KeyFirst').
    CodeKeyFirst,
    /// A record without a filter (`RecThenEnd` 'NoFilter').
    NoFilter,
}

impl PreviewArg {
    /// The shape of `r`, whose table has the field facts `fields`; `None` for any other record.
    fn of(r: &RecordState, fields: &ArgFields) -> Option<PreviewArg> {
        let plain = !r.temporary && r.filter_group == 0 && !r.marked_only && r.marks.is_empty();
        if !plain {
            return None;
        }
        let group = |g: i32| r.filters.iter().filter(move |f| f.group == g).collect::<Vec<_>>();
        let (group0, group2) = (group(0), group(2));
        if group0.len() + group2.len() != r.filters.len() {
            return None;
        }
        let key: Vec<&RtType> = fields.primary_key_types()?;
        match (key.as_slice(), group0.as_slice(), group2.as_slice()) {
            (_, [], []) => Some(PreviewArg::NoFilter),
            ([RtType::Enum(_), RtType::Code(_)], [date, rest @ ..], [view]) => {
                let (k1, k2) = fields.enum_code_key()?;
                let ordinal = match &view.expr {
                    FilterExpr::Eq(Value::Enum(_, o)) if view.field == k1 && fields.normal(view) => *o,
                    _ => return None,
                };
                let date_end = fields.date_range_end(date)?;
                let no_filter = match rest {
                    [] => false,
                    [no] if no.field == k2
                        && fields.normal(no)
                        && matches!(no.expr, FilterExpr::Eq(Value::Code(_))) =>
                    {
                        true
                    }
                    _ => return None,
                };
                Some(PreviewArg::DocView {
                    ordinal,
                    no_filter,
                    date_end,
                })
            }
            ([RtType::Enum(_), RtType::Code(_), RtType::Integer], [source_type, source_no, kind], []) => {
                let k1 = fields.key_field_at(0)?;
                let outside = |f: &FieldFilter| fields.one_value(f) && fields.key_position(f).is_none();
                let type_39 =
                    outside(source_type) && matches!(&source_type.expr, FilterExpr::Range(Some(Value::Integer(39)), _));
                let code = outside(source_no) && matches!(&source_no.expr, FilterExpr::Range(Some(Value::Code(_)), _));
                let ordinal = match &kind.expr {
                    FilterExpr::Range(Some(Value::Enum(_, o)), _) if kind.field == k1 && fields.one_value(kind) => *o,
                    _ => return None,
                };
                (type_39 && code).then_some(PreviewArg::ThreeKey { ordinal })
            }
            ([RtType::Code(_), RtType::Integer], [no], []) => {
                let code = matches!(&no.expr, FilterExpr::Range(Some(Value::Code(_)), _));
                (fields.key_field_at(0) == Some(no.field) && fields.one_value(no) && code)
                    .then_some(PreviewArg::CodeKeyFirst)
            }
            _ => None,
        }
    }
}

/// The marks a `Consistent(true)` lifted while the run ran (`RunStart::lifted`), by the cells' steps. One variable (`WA`
/// of `GRV Steps.DoSteps`) sets and lifts every lifted mark, and in the Post cells it also sets the mark held at the end.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Lifted {
    /// None.
    None,
    /// Two marks of one table no mark at the end names, both set by one database variable and each lifted by it (the
    /// `_AgainLifted` cells, steps `fwa,twa,fwa,twa`).
    TwiceOtherTable,
    /// One mark of the table of the one mark at the end, set by a database variable and lifted by it, and the end mark set by
    /// that variable (the Post cells, steps `fwa,twa,fwa`), the lifted mark set after this many Commits of the run.
    OnceEndTable { commits_before: u64 },
}

impl Lifted {
    /// `end` are the marks as the run ends; `start_commits` is the session's commit count as the run started.
    fn of(lifted: &[ConsistentMark], end: &[ConsistentMark], start_commits: u64) -> Option<Lifted> {
        let by_setter = |m: &ConsistentMark| m.by_database && m.state == MarkState::Marked;
        let same_setter = |a: &ConsistentMark, b: &ConsistentMark| Weak::ptr_eq(&a.by, &b.by);
        let named_at_end = |table: u32| end.iter().any(|m| m.table == table);
        match (lifted, end) {
            ([], _) => Some(Lifted::None),
            ([a, b], _)
                if a.table == b.table
                    && by_setter(a)
                    && by_setter(b)
                    && same_setter(a, b)
                    && !named_at_end(a.table) =>
            {
                Some(Lifted::TwiceOtherTable)
            }
            ([a], [m]) if a.table == m.table && by_setter(a) && same_setter(a, m) => Some(Lifted::OnceEndTable {
                commits_before: a.commits_at_set.checked_sub(start_commits)?,
            }),
            _ => None,
        }
    }
}

/// Who called `Codeunit.Run`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum RunCaller {
    /// An event subscriber, called by its publisher's frame (the preview cells: `GRV YesNo.OnRunPreview`).
    Subscriber,
    /// A procedure of a table, not a trigger, called by a routine other than an event publisher (the Post cell:
    /// `GRV D.SendToPosting`).
    TableProcedure,
}

impl Session {
    /// The caller of the run that `start` describes; `None` for any other caller.
    fn run_caller(&self, start: &RunStart) -> Option<RunCaller> {
        let at = start.caller_frame.checked_sub(1)?;
        let below = at.checked_sub(1)?;
        if self.call_stack.len() != self.frames.len() || self.frames.len() != start.caller_frame {
            return None;
        }
        let (call, under) = (self.call_stack.get(at)?, self.call_stack.get(below)?);
        let object = &self.engine.program.objects[*self.frames.get(at)?];
        let routine = &object.routines[call.routine];
        match (under.event, object.kind, routine.is_trigger) {
            (true, al_ir::ObjKind::Codeunit, false) => Some(RunCaller::Subscriber),
            (false, al_ir::ObjKind::Table, false) => Some(RunCaller::TableProcedure),
            _ => None,
        }
    }

    /// Whether the guarded run `start` (`facts` its argument, `after` its marks as it ends, `end` how) is a cell of corpus
    /// PR 1709: then the run returns false with the inner error and the marks set inside it are gone (it marks the
    /// assumption). Every cell is a run not nested in another guarded run (`top_level`), started with no mark, with no
    /// guarded run inside it, whose argument is a database record of a table no mark names that the run left as it was,
    /// and whose marks were each set, released and marked again only by database variables other than the argument. The
    /// cells (marks at the end in the order set: M held by the setter, R released by another variable, A marked again by
    /// another), with no Commit since the start unless noted:
    /// - DocView with the member Order, Invoice, Credit Memo or Return Order, and without the No. filter, on a Record.Copy of
    ///   the Rec of a Document page that AL code ran with a record and a Trap caught, or Invoice with the No. filter of one
    ///   TestPage filter on such a page the test opened with OpenEdit; M A; fails with code Dialog; no lift or two lifts of
    ///   another table by one variable (Doc_Order_Again :926 to Doc_InvoiceTpFilter_AgainLifted :1061);
    /// - ThreeKey with Put-away or Invt. Put-away, R M, fails with code Dialog (A3_ThreeKey_ReleasedThenHeld :1076,
    ///   A3_ThreeKeyInvt_ReleasedThenHeld :1091);
    /// - CodeKeyFirst, A M, fails with code Dialog (S2_KeyFirst_AgainThenHeld :1106, _StartAgainThenHeld :1121);
    /// - NoFilter, M M, fails with code DB:Ok, the error of a Commit under CommitBehavior Error
    ///   (D_NoFilter_CommitProhibited :1136);
    ///
    /// each from an event subscriber under CommitBehavior Error, without a lift unless noted; and
    /// - DocView with Invoice and without the No. filter, on the Rec itself of a Document page the test opened with OpenEdit,
    ///   M, fails with code NCLCSRTS:TableErrorStr (a FieldError), one lift of the end mark's table by the variable that set
    ///   the end mark, from a table procedure under CommitBehavior Allow, with one Commit since the start,
    ///   before the lifted mark was set (Post_InvoiceCard_CommitThenFieldError :1151), or two, both before it
    ///   (_TwoCommitsThenFieldError :1166) or one before and one after the lift (_CommitAfterLiftThenFieldError :1181).
    pub(super) fn preview_run_end(
        &self,
        start: &RunStart,
        facts: &ArgFacts,
        after: &[(u32, MarkState)],
        end: RunEnd,
        top_level: bool,
    ) -> bool {
        use MarkState::{Marked as M, MarkedAgainByAnother as A, ReleasedByAnother as R};
        let RunArg::Record { temporary: false, .. } = facts.arg else {
            return false;
        };
        let Some(record) = start.arg_record else {
            return false;
        };
        let run_shape = top_level
            && start.marks.is_empty()
            && !start.runs_inside
            && !start.marks_dropped_inside
            && facts.table == ArgTable::Unmarked
            && facts.kept_and_passive()
            && !facts.lifted_by_arg;
        if !run_shape {
            return false;
        }
        let r = record.rec.borrow();
        let fields = ArgFields::of(r.table, &self.engine.field_facts, &self.engine.tables);
        let (Some(arg), Some(lifted), Some(caller)) = (
            PreviewArg::of(&r, &fields),
            Lifted::of(start.lifted, &self.tx.open.inconsistent, start.commits),
            self.run_caller(start),
        ) else {
            return false;
        };
        drop(r);
        // The DocView argument is the Rec of a Document page, or a Record.Copy of it (`PageRecFacts`), with the view and the
        // group-0 filters the page's open and the TestPage filter left, run while an action of that page runs.
        let page = self.page_rec_facts(&record.rec);
        let page_measured = |open: PageViewOpen, page_rec: bool, test_filters: &[usize]| {
            page.as_ref()
                == Some(&PageRecFacts {
                    open,
                    page_rec,
                    document: true,
                    kept: true,
                    test_filters: test_filters.to_vec(),
                    action: true,
                })
        };
        let states: Vec<MarkState> = after.iter().map(|(_, s)| *s).collect();
        let commits = self.commits - start.commits;
        let behavior = self.tx.commit_behavior;
        let preview = caller == RunCaller::Subscriber && behavior == CommitBehavior::Error && commits == 0;
        let doc_view = |date_end: i32| date_end == self.work_date();
        let measured = match (arg, states.as_slice(), end) {
            (
                PreviewArg::DocView {
                    ordinal,
                    no_filter,
                    date_end,
                },
                [M, A],
                RunEnd::Failed("Dialog"),
            ) => {
                // The subscriber's `D.Copy(RecVar)` of the page's Rec: Page.Run under Trap, view member Order, Invoice,
                // Credit Memo or Return Order (Doc_Order_Again :926 to Doc_ReturnOrder_AgainLifted :1031); OpenEdit and the
                // TestPage filter No. = 1, member Invoice (Doc_InvoiceTpFilter_Again :1046, _AgainLifted :1061).
                let no_field = fields.enum_code_key().map(|(_, k2)| k2);
                let member = match (ordinal, no_filter, no_field) {
                    (1 | 2 | 3 | 5, false, _) => page_measured(PageViewOpen::RunTrapped, false, &[]),
                    (2, true, Some(k2)) => page_measured(PageViewOpen::TestOpenEdit, false, &[k2]),
                    _ => false,
                };
                preview && member && matches!(lifted, Lifted::None | Lifted::TwiceOtherTable) && doc_view(date_end)
            }
            (PreviewArg::ThreeKey { ordinal: 1 | 4 }, [R, M], RunEnd::Failed("Dialog"))
            | (PreviewArg::CodeKeyFirst, [A, M], RunEnd::Failed("Dialog"))
            | (PreviewArg::NoFilter, [M, M], RunEnd::Failed("DB:Ok")) => preview && lifted == Lifted::None,
            (
                PreviewArg::DocView {
                    ordinal: 2,
                    no_filter: false,
                    date_end,
                },
                [M],
                RunEnd::Failed("NCLCSRTS:TableErrorStr"),
            ) => {
                let Lifted::OnceEndTable { commits_before } = lifted else {
                    return false;
                };
                // Commits since the start, and before the lifted mark was set: (1, 1) commit,fwa,twa,fwa; (2, 2)
                // commit,commit,fwa,twa,fwa; (2, 1) commit,fwa,twa,commit,fwa.
                let commits_measured = matches!((commits, commits_before), (1, 1) | (2, 2) | (2, 1));
                // The page's Rec itself, the page opened by OpenEdit and GoToRecord (Post_InvoiceCard_* :1151-:1181).
                caller == RunCaller::TableProcedure
                    && page_measured(PageViewOpen::TestOpenEdit, true, &[])
                    && behavior == CommitBehavior::Allow
                    && commits_measured
                    && doc_view(date_end)
            }
            _ => false,
        };
        if measured {
            assume(Assumption::GuardedRunConsistentPreview);
        }
        measured
    }
}
