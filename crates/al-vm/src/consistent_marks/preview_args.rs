//! How a guarded `Codeunit.Run` ends while `Record.Consistent(false)` marks are held, in the shapes of the posting preview
//! and of a document's Post action: the cells of corpus PR 1709 (errors/ConsistentGuardedRunPreviewArgs.al, codeunit 88466
//! "GRV Tests"; not yet in the pinned corpus), run through the assumption `guarded-run-consistent-preview`. Every cell
//! returns false with the inner error, and the marks set inside the run are gone. Every other shape gets `false`, and the
//! caller keeps main's result.
//!
//! Entry point: `Session::preview_run_end` (by `Session::guarded_run_end_marks`).

use super::page_args::ArgFields;
use super::page_view::PageRecFacts;
use super::posting_entry::PostingEntry;
use super::set_site::{MarkerUse, Setters};
use super::{ArgFacts, ArgTable, ConsistentMark, MarkState, MarkerUses, OtherUse, RunArg, RunEnd, RunStart};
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
    /// :187-:244; the page itself `preview_run_end` reads from the page's view mark, `PageRecFacts`): in filter group 2 the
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
    /// Type", <source_type>)` on an Integer field outside the key, `SetRange("Source No.", 'S1')` on a Code field outside
    /// the key, then `SetRange("Activity Type", <member>)` on the Enum key field, the member with this ordinal (`RecThenEnd`
    /// 'ThreeKey', 'ThreeKeyInvt' and the pick shapes of corpus PR 1748; `THREE_KEY_CELLS` names the measured pairs).
    ThreeKey { source_type: i32, ordinal: i32 },
    /// A record of a table whose primary key is a Code then an Integer field (`GRV S2`), with `SetRange("No.", '1')` on the
    /// Code key field (`RecThenEnd` 'KeyFirst').
    CodeKeyFirst,
    /// A record without a filter (`RecThenEnd` 'NoFilter').
    NoFilter,
}

/// The ThreeKey cells (marks R M at the end, the run fails with code Dialog, no lift, no use of another variable) by
/// (Source Type, Activity Type ordinal), each with the assumption that serves it. Corpus PR 1709 at 9f6ebb6c3: Source Type
/// 39 with Put-away (A3_ThreeKey_ReleasedThenHeld :2341) and Invt. Put-away (A3_ThreeKeyInvt_ReleasedThenHeld :2356).
/// Corpus PR 1748 at 36087bb10: Source Type 37 with Invt. Pick (A3_ThreeKeyInvtPick_ReleasedThenHeld :2410), 39 with Invt.
/// Pick (A3_ThreeKeyInvtPickPurch_ReleasedThenHeld :2425), 37 with Invt. Put-away (A3_ThreeKeyInvtSales_ReleasedThenHeld
/// :2440) and 37 with Pick (A3_ThreeKeyPickSales_ReleasedThenHeld :2455). Every other pair keeps main's result.
const THREE_KEY_CELLS: [((i32, i32), Assumption); 6] = [
    ((39, 1), Assumption::GuardedRunConsistentPreview),
    ((39, 4), Assumption::GuardedRunConsistentPreview),
    ((37, 5), Assumption::GuardedRunConsistentPreviewInvtPick),
    ((39, 5), Assumption::GuardedRunConsistentPreviewInvtPick),
    ((37, 4), Assumption::GuardedRunConsistentPreviewInvtPick),
    ((37, 2), Assumption::GuardedRunConsistentPreviewInvtPick),
];

/// The assumption that serves the ThreeKey cell of this pair (`THREE_KEY_CELLS`); `None` for a pair no cell measures.
fn three_key_cell(source_type: i32, ordinal: i32) -> Option<Assumption> {
    THREE_KEY_CELLS
        .iter()
        .find(|(pair, _)| *pair == (source_type, ordinal))
        .map(|&(_, cell)| cell)
}

impl PreviewArg {
    /// The posting entry point from which this arm is served with uses of variables that never mark (`posting_entry.rs`):
    /// the shape the Microsoft tests of that entry reach; `None` for every other shape. ThreeKey: Source Type 39 with Invt.
    /// Put-away (ordinal 4; the put-away previews of codeunit 134779 and `OVP_A3Invt_*` of corpus PR 1709 :6154-:7946) and
    /// Source Type 37 with Invt. Pick (ordinal 5; the inventory pick previews of codeunit 134778 and `OVP_A3InvtPick_*` of
    /// corpus PR 1748 :8117-:9909); every other pair keeps only its no-use cell (`THREE_KEY_CELLS`).
    fn posting_entry(self) -> Option<PostingEntry> {
        match self {
            PreviewArg::ThreeKey {
                source_type: 39,
                ordinal: 4,
            }
            | PreviewArg::ThreeKey {
                source_type: 37,
                ordinal: 5,
            } => Some(PostingEntry::WhseActivity),
            PreviewArg::CodeKeyFirst => Some(PostingEntry::WhseShipment),
            PreviewArg::NoFilter => Some(PostingEntry::Sales),
            PreviewArg::DocView { .. } => Some(PostingEntry::Purchase),
            PreviewArg::ThreeKey { .. } => None,
        }
    }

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
                let source_type = match &source_type.expr {
                    FilterExpr::Range(Some(Value::Integer(t)), _) if outside(source_type) => *t,
                    _ => return None,
                };
                let code = outside(source_no) && matches!(&source_no.expr, FilterExpr::Range(Some(Value::Code(_)), _));
                let ordinal = match &kind.expr {
                    FilterExpr::Range(Some(Value::Enum(_, o)), _) if kind.field == k1 && fields.one_value(kind) => *o,
                    _ => return None,
                };
                code.then_some(PreviewArg::ThreeKey { source_type, ordinal })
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

/// The marks a `Consistent(true)` lifted while the run ran (`RunStart::lifted`), by the cells' steps, and how the variables
/// that set and lifted them relate (`Setters`: one local `WA` of `GRV Steps.DoSteps`, two locals `WA`, `WB`, or the globals
/// of two `GRV W Holder` instances `HA`, `HB`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Lifted {
    /// None.
    None,
    /// Two marks of one table no mark at the end names, each lifted by the variable that set it, in the frame the cells
    /// measure (`_AgainLifted` steps `fwa,twa,fwa,twa`; `_AgainLiftedTwoVars` `fwa,twa,fwb,twb`; `_AgainLiftedTwoHolders`
    /// `hfa,hta,hfb,htb`; `_AgainLiftedTwoVarsTwoRows` `iwa1,iwb2,fwa,twa,fwb,twb`).
    TwiceOtherTable(Setters),
    /// One mark of the table of the one mark at the end, lifted by the variable that set it, and the end mark set by that
    /// variable or by the related one (the Post cells, steps `fwa,twa,fwa`, `fwa,twa,fwb`, `hfa,hta,hfb`), the lifted mark
    /// set after this many Commits of the run.
    OnceEndTable { commits_before: u64, setters: Setters },
    /// No lift as the runtime keeps marks, and the end mark at index `at`, of a table no other end mark names, set by one
    /// holder's global, marked again by another's, then lifted by the setter and by the other in that order
    /// (`_AgainLiftedTwoHoldersInterleaved` steps `hfa,hfb,hta,htb`): BC ends the run as when both lifted.
    Interleaved { at: usize },
    /// One or more marks of one table, each set by a database variable and lifted by it from the routine of the same
    /// codeunit instance it set it from, one after the other (a table holds one mark at a time), and that table named by
    /// no end mark (`end_table` false) or by the one end mark, set by a database variable (`end_table` true): the deep
    /// cells' holders A and B (steps `deferred,blf,bl`, `deferred,blf`; GRV GL Post.FinishPosting :1037-:1349) and the
    /// purchase posting of the Microsoft tests of assumption `guarded-run-consistent-preview-purchase`. Read only from the
    /// purchase entries.
    EachBySetter { end_table: bool },
}

impl Lifted {
    /// `end` are the marks as the run ends; `start_commits` the session's commit count and `caller_frame` the frames below
    /// the run as it started.
    fn of(
        lifted: &[ConsistentMark],
        end: &[ConsistentMark],
        start_commits: u64,
        caller_frame: usize,
    ) -> Option<Lifted> {
        let by_setter = |m: &ConsistentMark| m.by_database && m.state == MarkState::Marked;
        let setters = |a: &ConsistentMark, b: &ConsistentMark| {
            Setters::of(&a.site, &b.site, Weak::ptr_eq(&a.by, &b.by), caller_frame)
        };
        let lifted_there =
            |s: Setters, m: &ConsistentMark| m.lift_site.as_ref().is_some_and(|l| s.lifted_there(&m.site, l));
        let named_at_end = |table: u32| end.iter().filter(|m| m.table == table).count();
        let named = match (lifted, end) {
            ([], _) => {
                let interleaved = |m: &ConsistentMark| {
                    let (Some(again), [(true, by_setter), (false, by_again)]) =
                        (&m.again_site, m.after_again.as_slice())
                    else {
                        return false;
                    };
                    let s = Setters::of(&m.site, again, false, caller_frame);
                    s == Some(Setters::TwoHolders)
                        && Setters::TwoHolders.lifted_there(&m.site, by_setter)
                        && Setters::TwoHolders.lifted_there(again, by_again)
                        && m.by_database
                        && m.state == MarkState::MarkedAgainByAnother
                        && named_at_end(m.table) == 1
                };
                let at: Vec<usize> = end
                    .iter()
                    .enumerate()
                    .filter(|(_, m)| interleaved(m))
                    .map(|(i, _)| i)
                    .collect();
                match at.as_slice() {
                    [] => Some(Lifted::None),
                    [at] => Some(Lifted::Interleaved { at: *at }),
                    _ => None,
                }
            }
            ([a, b], _) if a.table == b.table && by_setter(a) && by_setter(b) && named_at_end(a.table) == 0 => {
                setters(a, b)
                    .filter(|&s| lifted_there(s, a) && lifted_there(s, b))
                    .map(Lifted::TwiceOtherTable)
            }
            ([a], [m]) if a.table == m.table && by_setter(a) && by_setter(m) => setters(a, m).and_then(|s| {
                lifted_there(s, a).then_some(Lifted::OnceEndTable {
                    commits_before: a.commits_at_set.checked_sub(start_commits)?,
                    setters: s,
                })
            }),
            _ => None,
        };
        named.or_else(|| {
            let [first, ..] = lifted else {
                return None;
            };
            let each = |m: &ConsistentMark| {
                m.table == first.table
                    && by_setter(m)
                    && m.lift_site.as_ref().is_some_and(|l| m.site.same_routine_of_instance(l))
            };
            let end_table = match end
                .iter()
                .filter(|m| m.table == first.table)
                .collect::<Vec<_>>()
                .as_slice()
            {
                [] => false,
                [m] if by_setter(m) => true,
                _ => return None,
            };
            lifted.iter().all(each).then_some(Lifted::EachBySetter { end_table })
        })
    }
}

/// Whether the DocView arm serves a run whose other variables did `other_use`, on the arm's `path` (the cells measure
/// `OtherUse::Measured` on that path only; `OtherUse::Unmeasured` and `OtherUse::Unnamed` nowhere). The purchase entries
/// serve the record methods and field writes of the variables that never mark (`Measured`, `Unmeasured`) with the lifts of
/// their evidence only (`EachBySetter`, the deep cells); every other lift shape keeps main's answer. A use of a kind the
/// text does not name (`Unnamed`: stream write, record assignment, SetTable, Evaluate, write-back, a
/// setter's use before its own mark) is refused on every path. Every `OtherUse` has its own arm: a kind the text refuses
/// cannot be served by an arm of another.
fn other_uses_served(other_use: OtherUse, path: bool, purchase: bool, each_by_setter: bool) -> bool {
    match other_use {
        OtherUse::None => true,
        OtherUse::Measured if path => true,
        OtherUse::Measured | OtherUse::Unmeasured => purchase && each_by_setter,
        OtherUse::Unnamed => false,
    }
}

/// The two DocView arms the purchase entries serve.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum PurchaseArm {
    Preview,
    Post,
}

/// The uses of the variables that mark, after their `Consistent`, that the evidence of `guarded-run-consistent-preview-purchase`
/// measures, each list exactly as a run made it:
/// - the deep cells (both arms): the holders' `FinishPosting` runs `Init`, field assignments and `Insert()` on its global
///   entry record (codeunit 88470 GRV GL Post, within :1037-:1349; Doc_*_DeepHolders, Post_InvoiceCard_DeepHoldersCommitsThenFieldError);
/// - the Microsoft previews of codeunit 134762 (preview arm) and DeleteNonPostedInvoice of codeunit 134328 (Post arm), on
///   their G/L Entry record: `Insert(true)`, `TestField(Field)`, `RecordId`, `CopyLinks(Rec)`, field and record
///   assignments, and in the previews `IsTemporary`.
const PURCHASE_MARKER_USES: [(PurchaseArm, MarkerUses); 4] = {
    use MarkerUse::*;
    [
        (PurchaseArm::Preview, MarkerUses::of(&[Init, Insert, FieldAssign])),
        (PurchaseArm::Post, MarkerUses::of(&[Init, Insert, FieldAssign])),
        (
            PurchaseArm::Preview,
            MarkerUses::of(&[
                InsertRunTrigger,
                IsTemporary,
                RecordId,
                TestField,
                CopyLinks,
                FieldAssign,
                RecordAssign,
            ]),
        ),
        (
            PurchaseArm::Post,
            MarkerUses::of(&[
                InsertRunTrigger,
                RecordId,
                TestField,
                CopyLinks,
                FieldAssign,
                RecordAssign,
            ]),
        ),
    ]
};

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
    /// The frames as the run `start` ended are the frames below it as it started, each with its call.
    pub(super) fn caller_frames_on_top(&self, start: &RunStart) -> bool {
        self.call_stack.len() == self.frames.len() && self.frames.len() == start.caller_frame
    }

    /// The caller of the run that `start` describes; `None` for any other caller.
    fn run_caller(&self, start: &RunStart) -> Option<RunCaller> {
        let at = start.caller_frame.checked_sub(1)?;
        let below = at.checked_sub(1)?;
        if !self.caller_frames_on_top(start) {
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
    /// and whose marks were each set, released and marked again only by database variables other than the argument, none of
    /// which ran a record method other than `Consistent` or had its buffer written after its first `Consistent` on a mark
    /// (`marker_used`). The cells (marks at the end in the order set: M held by the setter, R released by another variable,
    /// A marked again by another), with no Commit since the start unless noted:
    /// - DocView with the member Order, Invoice, Credit Memo or Return Order, and without the No. filter, on a Record.Copy of
    ///   the Rec of a Document page that AL code ran with a record and a Trap caught, or Invoice with the No. filter of one
    ///   TestPage filter on such a page the test opened with OpenEdit; M A; fails with code Dialog; no lift, or two lifts of
    ///   another table, each by the variable that set it: one local of the step procedure, two of its locals, or the
    ///   globals of two holder instances that are its locals (Doc_Order_Again :2191 to Doc_InvoiceTpFilter_AgainLifted
    ///   :2326, Doc_Order_AgainLiftedTwoVars :2461 to Doc_InvoiceTpFilter_AgainLiftedTwoHolders :2596); on the Invoice
    ///   page under Trap also two locals each on the row it inserted (:2626) and two holders interleaved (:2611);
    /// - ThreeKey with Source Type 39 and Put-away or Invt. Put-away, R M, fails with code Dialog (A3_ThreeKey_ReleasedThenHeld
    ///   :2341, A3_ThreeKeyInvt_ReleasedThenHeld :2356); the pick pairs of corpus PR 1748 the same (`THREE_KEY_CELLS`);
    /// - CodeKeyFirst, A M, fails with code Dialog (S2_KeyFirst_AgainThenHeld :2371, _StartAgainThenHeld :2386);
    /// - NoFilter, M M, fails with code DB:Ok, the error of a Commit under CommitBehavior Error
    ///   (D_NoFilter_CommitProhibited :2401);
    ///
    /// each from an event subscriber under CommitBehavior Error, without a lift unless noted; and
    /// - DocView with Invoice and without the No. filter, on the Rec itself of a Document page the test opened with OpenEdit,
    ///   M, fails with code NCLCSRTS:TableErrorStr (a FieldError), one lift of the end mark's table by the variable that set
    ///   it, the end mark set by that variable, by another local of the step procedure or by another holder (:2641-:2716),
    ///   from a table procedure under CommitBehavior Allow, with one Commit since the start,
    ///   before the lifted mark was set (Post_InvoiceCard_CommitThenFieldError :2416), or two, both before it
    ///   (_TwoCommitsThenFieldError :2431) or one before and one after the lift (_CommitAfterLiftThenFieldError :2446).
    ///
    /// The two DocView arms opened from a purchase entry (`posting_entry.rs`), when only Microsoft's code made the run's
    /// marks and uses (`RunStart::microsoft_code_only`), are served also with the lift shape `Lifted::EachBySetter` (the
    /// Post arm then with two Commits, both before the first mark of the run was set), the sets of uses of the variables that mark in `PURCHASE_MARKER_USES` and any use
    /// of other variables (the deep cells and the Microsoft tests, assumption `guarded-run-consistent-preview-purchase`).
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
        let (Some(arg), Some(caller)) = (PreviewArg::of(&r, &fields), self.run_caller(start)) else {
            return false;
        };
        drop(r);
        // The purchase entries (`posting_entry.rs`) serve the DocView arms also with the lifts, the uses of the variables
        // that mark and the uses of other variables of their evidence, when only Microsoft's code made the run's marks and
        // uses (`RunStart::microsoft_code_only`): the preview arm from `PostingEntry::Purchase`, the Post arm from
        // `purchase_post_entry`.
        let purchase = start.microsoft_code_only
            && match (arg, caller) {
                (PreviewArg::DocView { .. }, RunCaller::Subscriber) => arg.posting_entry() == self.posting_entry(start),
                (PreviewArg::DocView { .. }, RunCaller::TableProcedure) => self.purchase_post_entry(start),
                _ => false,
            };
        let Some(lifted) = Lifted::of(
            start.lifted,
            &self.tx.open.inconsistent,
            start.commits,
            start.caller_frame,
        ) else {
            return false;
        };
        // Uses of the variables that mark: none, or with the purchase entries' lifts the kinds of `PURCHASE_MARKER_USES`.
        let no_marker_use = start.marker_uses == MarkerUses::NONE;
        let marker_uses_of = |arm: PurchaseArm| match lifted {
            Lifted::EachBySetter { .. } => {
                purchase
                    && PURCHASE_MARKER_USES
                        .iter()
                        .any(|&(of, uses)| of == arm && uses == start.marker_uses)
            }
            _ => no_marker_use,
        };
        // The DocView argument is the Rec of a Document page, or a Record.Copy of a Variant parameter's copy of it
        // (`PageRecFacts`), with the view and the group-0 filters the page's open and the TestPage filter left, run while an
        // action of that page runs.
        let page = self.page_rec_facts(&record.rec);
        let page_measured = |open: PageViewOpen, (page_rec, through_variant): (bool, bool), test_filters: &[usize]| {
            page.as_ref()
                == Some(&PageRecFacts {
                    open,
                    page_rec,
                    through_variant,
                    document: true,
                    kept: true,
                    test_filters: test_filters.to_vec(),
                    action: true,
                })
        };
        // The interleaved holders' mark, which BC lifted, is not one of the marks the run ends with.
        let kept = |i: &usize| lifted != Lifted::Interleaved { at: *i };
        let states: Vec<MarkState> = after
            .iter()
            .enumerate()
            .filter(|(i, _)| kept(i))
            .map(|(_, (_, s))| *s)
            .collect();
        let commits = self.commits - start.commits;
        let behavior = self.tx.commit_behavior;
        let preview = caller == RunCaller::Subscriber && behavior == CommitBehavior::Error && commits == 0;
        let doc_view = |date_end: i32| date_end == self.work_date();
        // Record methods and field writes on variables that never mark, after the run's first mark (`other_vars.rs`): the
        // OV cells measure them on the Order card's Preview path and the Invoice card's Post path only
        // (OV_Preview_* :3082-:4601, OV_Post_* :4618-:6138).
        // The marks this run ends with: the lifted ones and the open ones, all set inside the run (`start.marks` is empty).
        let run_marks = || start.lifted.iter().chain(self.tx.open.inconsistent.iter());
        // The two locals of `_AgainLiftedTwoVarsTwoRows` (:2626) each insert their row before they mark (steps `iwa1,iwb2`);
        // `Setters::of` judged what the setters of the lifted marks did before their first mark, so those uses are not
        // uses of other variables.
        let judged: Vec<_> = match lifted {
            Lifted::TwiceOtherTable(_) => start.lifted.iter().map(|m| m.by.as_ptr()).collect(),
            Lifted::EachBySetter { .. } => run_marks().flat_map(ConsistentMark::markers).collect(),
            Lifted::None | Lifted::OnceEndTable { .. } | Lifted::Interleaved { .. } => Vec::new(),
        };
        let mut other_use = start.other_uses.map_or(OtherUse::None, |u| u.except(&judged));
        // Each variable that set or marked again a mark this run ends with ran no use of its own before its own
        // `Consistent(false)` in the evidence, but `Init()` of those of a table other than the lifted one (GRV Y of the
        // deep cells: the local of each of the two `PreventCommit` instances, the first sets Y's mark and the second marks
        // it again, each after `Y.Init()` while X's mark is held, codeunit 88469 :1045; the Microsoft tests' G/L Entry
        // global runs its uses after its mark, `PURCHASE_MARKER_USES`): `other_uses` holds what such a variable ran
        // before its mark. No cell releases a mark the run ends with by another variable (`kept_unreleased`), and none
        // writes the run's own argument with a kind the text does not name (`OtherUses::argument_unnamed`).
        if let (Lifted::EachBySetter { .. }, Some(first)) = (lifted, start.lifted.first()) {
            let (lifted_table, other_tables): (Vec<_>, Vec<_>) = run_marks().partition(|m| m.table == first.table);
            let vars = |ms: Vec<&ConsistentMark>| ms.into_iter().flat_map(ConsistentMark::markers).collect::<Vec<_>>();
            let uses_measured = start.other_uses.is_none_or(|u| {
                u.of(&vars(lifted_table)) == OtherUse::None && u.only_init(&vars(other_tables)) && !u.argument_unnamed()
            });
            if !(uses_measured && run_marks().all(ConsistentMark::kept_unreleased)) {
                other_use = other_use.max(OtherUse::Unnamed);
            }
        }
        // Whether the purchase entry served what the cells do not measure: the flag of its assumption.
        let purchase_used = std::cell::Cell::new(matches!(lifted, Lifted::EachBySetter { .. }));
        let others_measured_on = |path: bool| {
            let served = other_uses_served(other_use, path, purchase, matches!(lifted, Lifted::EachBySetter { .. }));
            if served && other_use != OtherUse::None && !(other_use == OtherUse::Measured && path) {
                purchase_used.set(true);
            }
            served
        };
        // The ThreeKey, CodeKeyFirst and NoFilter cells use no other variable; with such uses these arms are served only from
        // the posting entry point of the Microsoft tests that reach the arm (`posting_entry.rs`).
        let posting_used = std::cell::Cell::new(false);
        // The assumption of the measured cell: the inventory pick shapes of corpus PR 1748 have their own (`THREE_KEY_CELLS`).
        let mut served_by = Assumption::GuardedRunConsistentPreview;
        let posting_others = || match other_use {
            OtherUse::None => true,
            OtherUse::Measured | OtherUse::Unmeasured | OtherUse::Unnamed => {
                let from_entry = arg
                    .posting_entry()
                    .is_some_and(|entry| self.posting_entry(start) == Some(entry));
                posting_used.set(from_entry);
                from_entry
            }
        };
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
                // The subscriber's `D.Copy(RecVar)` of the Variant parameter's copy of the page's Rec: Page.Run under Trap,
                // view member Order, Invoice, Credit Memo or Return Order (Doc_Order_Again :2191 to Doc_ReturnOrder_AgainLifted
                // :2296); OpenEdit and the TestPage filter No. = 1, member Invoice (Doc_InvoiceTpFilter_Again :2311,
                // _AgainLifted :2326).
                let no_field = fields.enum_code_key().map(|(_, k2)| k2);
                let (trapped, tp_filter) = match (ordinal, no_filter, no_field) {
                    (1 | 2 | 3 | 5, false, _) => (page_measured(PageViewOpen::RunTrapped, (false, true), &[]), false),
                    (2, true, Some(k2)) => (false, page_measured(PageViewOpen::TestOpenEdit, (false, true), &[k2])),
                    _ => (false, false),
                };
                // Every such page: one variable, two locals or two holders, each lifting its own mark (Doc_*_AgainLifted
                // :2206-:2326, Doc_*_AgainLiftedTwoVars and _TwoHolders :2461-:2596); the Invoice page under Trap only: two
                // locals on two rows (Doc_Invoice_AgainLiftedTwoVarsTwoRows :2626), two holders interleaved
                // (Doc_Invoice_AgainLiftedTwoHoldersInterleaved :2611).
                let invoice_trapped = trapped && ordinal == 2;
                let lifts = match lifted {
                    Lifted::None | Lifted::TwiceOtherTable(Setters::One | Setters::TwoLocals | Setters::TwoHolders) => {
                        trapped || tp_filter
                    }
                    Lifted::TwiceOtherTable(Setters::TwoLocalsTwoRows) | Lifted::Interleaved { .. } => invoice_trapped,
                    Lifted::OnceEndTable { .. } | Lifted::EachBySetter { end_table: true } => false,
                    // The purchase preview entry: the deep cells' holders (Doc_*_DeepHolders), the Microsoft previews.
                    Lifted::EachBySetter { end_table: false } => purchase && (trapped || tp_filter),
                };
                // The Order card's Preview action: the page run with a record under Trap, member Order.
                let order_path = trapped && ordinal == 1;
                preview
                    && lifts
                    && marker_uses_of(PurchaseArm::Preview)
                    && doc_view(date_end)
                    && others_measured_on(order_path)
            }
            (PreviewArg::ThreeKey { source_type, ordinal }, [R, M], RunEnd::Failed("Dialog")) => {
                let Some(cell) = three_key_cell(source_type, ordinal) else {
                    return false;
                };
                served_by = cell;
                preview && lifted == Lifted::None && no_marker_use && posting_others()
            }
            (PreviewArg::CodeKeyFirst, [A, M], RunEnd::Failed("Dialog")) => {
                preview && lifted == Lifted::None && no_marker_use && posting_others()
            }
            (PreviewArg::NoFilter, [M, M], RunEnd::Failed("DB:Ok")) => {
                preview && lifted == Lifted::None && no_marker_use && posting_others()
            }
            (
                PreviewArg::DocView {
                    ordinal: 2,
                    no_filter: false,
                    date_end,
                },
                [M],
                RunEnd::Failed("NCLCSRTS:TableErrorStr"),
            ) => {
                // The end mark set by the variable that set the lifted one, by another local or by another holder
                // (Post_InvoiceCard_* :2416-:2446, *OtherVariable and *OtherHolder :2641-:2716).
                // Commits since the start, and before the lifted mark was set: (1, 1) commit,fwa,twa,fwa; (2, 2)
                // commit,commit,fwa,twa,fwa; (2, 1) commit,fwa,twa,commit,fwa. The purchase Post entry: two Commits, both
                // before every mark of the run was set (every lifted mark and the end mark: `commits_at_set` is the count
                // of the two), as the deep Post cell (Post_InvoiceCard_DeepHoldersCommitsThenFieldError, steps seqstop,
                // commit,commit,deferred,blf,ferr), its lifts `Lifted::EachBySetter` with the end table. A holder that
                // marked, inserted and lifted before a Commit (assumption guarded-run-consistent-preview-purchase): no cell.
                let after_both_commits = |m: &ConsistentMark| m.commits_at_set.checked_sub(start.commits) == Some(2);
                let commits_measured = match lifted {
                    Lifted::OnceEndTable {
                        commits_before,
                        setters: Setters::One | Setters::TwoLocals | Setters::TwoHolders,
                    } => matches!((commits, commits_before), (1, 1) | (2, 2) | (2, 1)),
                    Lifted::EachBySetter { end_table: true } => {
                        purchase
                            && commits == 2
                            && start
                                .lifted
                                .iter()
                                .chain(&self.tx.open.inconsistent)
                                .all(after_both_commits)
                    }
                    _ => false,
                };
                // The page's Rec itself, the page opened by OpenEdit and GoToRecord (Post_InvoiceCard_* :2416-:2446).
                caller == RunCaller::TableProcedure
                    && marker_uses_of(PurchaseArm::Post)
                    && others_measured_on(true)
                    && page_measured(PageViewOpen::TestOpenEdit, (true, false), &[])
                    && behavior == CommitBehavior::Allow
                    && commits_measured
                    && doc_view(date_end)
            }
            (
                PreviewArg::DocView {
                    ordinal: 2,
                    no_filter: false,
                    date_end,
                },
                [M],
                RunEnd::Failed("Dialog"),
            ) => {
                // The Post action's guarded run that fails with Error() while the one mark is held (corpus PR 2125,
                // ConsistentGuardedRunWriteDb.al, WM_Post_<kind>_<holder><table>_HeldErr): a table procedure under
                // CommitBehavior Allow, one Commit before the mark was set, no lift, no use of the variable that marks, and
                // after the first mark only record methods (`probed_method`) and field writes of other variables.
                // The outcome follows the arm, not the write kind or the holder, so every such run ends as the None cell.
                served_by = Assumption::GuardedRunConsistentWriteDb;
                let after_commit = |m: &ConsistentMark| m.commits_at_set.checked_sub(start.commits) == Some(1);
                caller == RunCaller::TableProcedure
                    && behavior == CommitBehavior::Allow
                    && commits == 1
                    && lifted == Lifted::None
                    && no_marker_use
                    && self.tx.open.inconsistent.iter().all(after_commit)
                    && matches!(other_use, OtherUse::None | OtherUse::Measured | OtherUse::Unmeasured)
                    && start.other_uses.is_none_or(|u| !u.unprobed())
                    && page_measured(PageViewOpen::TestOpenEdit, (true, false), &[])
                    && doc_view(date_end)
            }
            _ => false,
        };
        if measured {
            // The pick entry covers its no-use cells and its 7323 entry with other uses (`OVP_A3InvtPick_*`).
            assume(served_by);
            if served_by == Assumption::GuardedRunConsistentPreview && posting_used.get() {
                assume(Assumption::GuardedRunConsistentPreviewPosting);
            }
            if purchase_used.get() {
                assume(Assumption::GuardedRunConsistentPreviewPurchase);
            }
        }
        measured
    }
}

#[cfg(test)]
mod tests {
    use super::{Assumption, OtherUse, PostingEntry, PreviewArg, other_uses_served, three_key_cell};

    /// The purchase entries' allowance for uses of other variables is for the `EachBySetter` lifts of their evidence; the
    /// other lift shapes (no marker use, `Lifted::None`) keep main's answer: `Measured` off the path and `Unmeasured` refused.
    #[test]
    fn other_uses_beyond_the_cells_are_served_for_each_by_setter_only() {
        for use_ in [OtherUse::Measured, OtherUse::Unmeasured] {
            assert!(other_uses_served(use_, false, true, true), "{use_:?}");
            assert!(!other_uses_served(use_, false, true, false), "{use_:?}");
            assert!(!other_uses_served(use_, false, false, true), "{use_:?}");
        }
        assert!(other_uses_served(OtherUse::Measured, true, false, false));
        assert!(other_uses_served(OtherUse::None, false, false, false));
    }

    /// A stream write is neither a record method nor a field write: refused on every path, also where main serves an
    /// `Unmeasured` use (the purchase entries' lifts).
    #[test]
    fn a_use_the_text_does_not_name_is_served_nowhere() {
        for (path, purchase, each_by_setter) in [(true, true, true), (false, true, true), (true, false, false)] {
            assert!(!other_uses_served(OtherUse::Unnamed, path, purchase, each_by_setter));
        }
    }

    fn three_key(source_type: i32, ordinal: i32) -> PreviewArg {
        PreviewArg::ThreeKey { source_type, ordinal }
    }

    /// With uses of variables that never mark, the ThreeKey arm is served from the 7323 entry only for Source Type 39 with
    /// Invt. Put-away (the put-away previews of codeunit 134779, `OVP_A3Invt_*`) and Source Type 37 with Invt. Pick (the
    /// pick previews of codeunit 134778, `OVP_A3InvtPick_*`); every other pair has no posting entry and keeps main's result.
    #[test]
    fn three_key_posting_entry_is_invt_put_away_or_invt_pick_only() {
        assert_eq!(three_key(39, 4).posting_entry(), Some(PostingEntry::WhseActivity));
        assert_eq!(three_key(37, 5).posting_entry(), Some(PostingEntry::WhseActivity));
        for (source_type, ordinal) in [(39, 1), (39, 5), (37, 4), (37, 2), (37, 1), (39, 2), (38, 5)] {
            assert_eq!(
                three_key(source_type, ordinal).posting_entry(),
                None,
                "({source_type}, {ordinal})"
            );
        }
        assert_eq!(
            PreviewArg::CodeKeyFirst.posting_entry(),
            Some(PostingEntry::WhseShipment)
        );
        assert_eq!(PreviewArg::NoFilter.posting_entry(), Some(PostingEntry::Sales));
        let doc_view = PreviewArg::DocView {
            ordinal: 2,
            no_filter: false,
            date_end: 0,
        };
        assert_eq!(doc_view.posting_entry(), Some(PostingEntry::Purchase));
    }

    /// The ThreeKey cells: the pairs of corpus PR 1709 run through `guarded-run-consistent-preview`, the pick pairs of
    /// corpus PR 1748 through `guarded-run-consistent-preview-invt-pick`; (37, 1), (39, 2) and Source Type 38 are no cell.
    #[test]
    fn three_key_cells_name_the_measured_pairs_and_their_assumption() {
        let cell = |(source_type, ordinal): (i32, i32)| three_key_cell(source_type, ordinal);
        for pair in [(39, 1), (39, 4)] {
            assert_eq!(cell(pair), Some(Assumption::GuardedRunConsistentPreview), "{pair:?}");
        }
        for pair in [(37, 5), (39, 5), (37, 4), (37, 2)] {
            assert_eq!(
                cell(pair),
                Some(Assumption::GuardedRunConsistentPreviewInvtPick),
                "{pair:?}"
            );
        }
        for pair in [(37, 1), (39, 2), (38, 5), (39, 3)] {
            assert_eq!(cell(pair), None, "{pair:?}");
        }
    }
}
