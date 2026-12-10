//! Which lookup pages of a TableRelation the lookup from a List serves with code of their own, and what the open reads
//! there (assumption relation-lookup-close-list: corpus-pr2059:"CEM Lookup Trigger Tests" at c8978ca9, and
//! corpus-pr2059:"CEM Lookup Page Code Tests"). Owner of: the shapes of lookup page code that cells measure (`relation_page_shape`), the
//! start the lookup begins from (`LookupStart`: blank, the held value is the middle row of three, or no row), the reads of
//! the row the page stands on that a lookup from a List leaves out at the open and does at the close instead
//! (`LookupReads`, `relation_current_read_at_close`), and OnOpenPage code that moves Rec (`relation_open_ignores_moved_rec`).
//! The close, the write-back and the errors are `relation_lookup_close.rs`.

use super::pinned_shape::code_stmts;
use super::relation_lookup_close::{RelationClose, RelationOrigin};
use super::*;
use al_builtins::builtin_id::ids;

const AGCR: &str = "onaftergetcurrrecord";
const AGR: &str = "onaftergetrecord";
const CLOSE: &str = "onclosepage";
const OPEN: &str = "onopenpage";
const QUERY: &str = "onqueryclosepage";
const AGCR_EVENT: &str = "onaftergetcurrrecordevent";
const AGR_EVENT: &str = "onaftergetrecordevent";
const CLOSE_EVENT: &str = "onclosepageevent";
const OPEN_EVENT: &str = "onopenpageevent";

/// The related table of the lookup: three rows hold every cell of corpus-pr2059:"CEM Lookup Trigger Tests" that logs the reads of rows.
const MEASURED_ROWS: usize = 3;

/// What the field held when the lookup started, from a List (corpus-pr2059:"CEM Lookup Tests" `ListFieldHolds_*` C2 of three
/// rows, `ListFieldHoldsNoRow_*` C9, CemLookupPageCodeTests.al `ListFieldActionOnOpenHolds_*` A2 of two rows,
/// CemLookupPageTriggerTests.al `ListFieldGetRecord_Lookup_Holds*` D2 of three rows, D9).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LookupStart {
    /// A blank field.
    Blank,
    /// A value that is row `index` (from 0) of the `of` related rows.
    HeldRow { index: usize, of: usize },
    /// A value that is no row of the `of` related rows.
    HeldNoRow { of: usize },
}

/// What the open of a relation lookup page does with the reads of the row the page stands on.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum LookupReads {
    /// The reads of the page's open as they are (Card, ListPart and pages without row triggers).
    #[default]
    Main,
    /// A lookup from a List over a page with OnAfterGetRecord and OnAfterGetCurrRecord (on the page, in its extension or as
    /// event subscribers): the open reads the rows of its window and no OnAfterGetCurrRecord; the row the page stands on is
    /// read once when the lookup closes, unless the last row read is that row, and a Cancel reads it again with
    /// OnAfterGetCurrRecord (corpus-pr2059:"CEM Lookup Trigger Tests":227-483 `R:D1; R:D2; R:D3; R:D1;`, Cancel `...R:D1;
    /// C:D1;`, with GoToKey `...R:D3; R:D2;`, held D2 `R:D2; R:D2; R:D3; R:D2; R:D1; R:D2;`). With a held value the open keeps
    /// the read of the held row between the window and the rows above it, and a blank field does not (held D9 `...R:D3;
    /// R:D1;`, then `R:D2;` after GoToKey).
    Deferred(LookupStart),
}

/// Where the row triggers of the lookup page are declared (both or none: OnAfterGetRecord and OnAfterGetCurrRecord).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum RowCode {
    None,
    Own,
    Extension,
    Subscribers,
}

/// The facts of a lookup page whose code cells measure.
#[derive(Debug, Clone, Copy)]
pub(super) struct LookupPage {
    pub(super) rows: RowCode,
    /// The page's code is what a Card origin cell measures too (A and D of corpus-pr2059:"CEM Lookup Trigger Tests":499-643).
    pub(super) card_ok: bool,
    /// A held value is measured over this shape (plain, A, D).
    held_ok: bool,
}

/// The body of an OnOpenPage the cells measure.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum OpenBody {
    /// Calls of a codeunit variable's procedure only (the log).
    Log,
    /// `FilterGroup(2); SetFilter(..); FilterGroup(0)` after the log (corpus-pr2059:"CEM Lookup Trigger Tests" page CEM Codes E).
    Filter,
    /// `FindLast()` after the log (page "CEM Codes F").
    FindLast,
}

/// `e` calls a procedure of a codeunit variable (global of `object` or local of routine `r`), not as a try call.
fn codeunit_call(program: &ir::Program, object: usize, r: usize, e: &ir::Expr) -> bool {
    let ir::Expr::Call {
        instance: Some(inst),
        try_call: false,
        ..
    } = e.unconverted()
    else {
        return false;
    };
    let o = &program.objects[object];
    match &**inst {
        ir::Expr::Load(ir::Place::Global(g)) => o.globals.get(*g).is_some_and(|s| matches!(s.ty, RtType::Codeunit(_))),
        ir::Expr::Load(ir::Place::Local(l)) => o.routines[r]
            .locals
            .get(*l)
            .is_some_and(|s| matches!(s.ty, RtType::Codeunit(_))),
        _ => false,
    }
}

/// Routine `r` of `object` is calls of a codeunit variable's procedures and nothing else (the log of the cells).
fn log_only(program: &ir::Program, object: usize, r: usize) -> bool {
    let stmts = code_stmts(program, object, r);
    !stmts.is_empty()
        && stmts
            .iter()
            .all(|s| matches!(s, ir::Stmt::Expr(e) if codeunit_call(program, object, r, e)))
}

/// The OnOpenPage of page `object` (routine `r`) as one of the bodies of `OpenBody`.
fn open_body(program: &ir::Program, object: usize, r: usize) -> Option<OpenBody> {
    let rec = program.objects[object].rec_slot?;
    let on_rec = |e: &ir::Expr, want| {
        matches!(e.unconverted(), ir::Expr::Builtin { id, receiver: Some(receiver), .. } if id.written_base() == want
            && matches!(&**receiver, ir::Arg::Value(ir::Expr::Load(ir::Place::Global(g))) | ir::Arg::Ref(ir::Place::Global(g))
                if *g == rec))
    };
    let group = |s: &ir::Stmt, n: i32| {
        matches!(s, ir::Stmt::Expr(e) if on_rec(e, ids::RECORD_FILTERGROUP_1)
            && matches!(e.unconverted(), ir::Expr::Builtin { args, .. }
                if matches!(args.as_slice(), [ir::Arg::Value(a)] if matches!(a.unconverted(), ir::Expr::Const(ir::Const::Integer(m)) if *m == n))))
    };
    let call = |s: &ir::Stmt, want| matches!(s, ir::Stmt::Expr(e) if on_rec(e, want));
    let log = |s: &ir::Stmt| matches!(s, ir::Stmt::Expr(e) if codeunit_call(program, object, r, e));
    match code_stmts(program, object, r).as_slice() {
        [first, ..] if !log(first) => None,
        stmts if stmts.iter().all(|s| log(s)) => Some(OpenBody::Log),
        [_, g2, filter, g0] if group(g2, 2) && call(filter, ids::RECORD_SETFILTER_1) && group(g0, 0) => {
            Some(OpenBody::Filter)
        }
        [_, find_last] if call(find_last, ids::RECORD_FINDLAST_1) => Some(OpenBody::FindLast),
        _ => None,
    }
}

impl Session {
    /// The shape of the lookup page `related` of a List, when every fact of a cell with page code holds; `None` for every other
    /// page (the lookup keeps the path it had). Each fact by equality with the cells of corpus-pr2059:"CEM Lookup Trigger Tests":
    /// - the page's own triggers, its extensions' triggers (the same app as the page, each extension's names exactly) and the
    ///   events it has subscribers for are exactly one of: none, OnQueryClosePage and OnClosePage (CemLookupTests.al: CEM Codes);
    ///   OnOpenPage, OnQueryClosePage and OnClosePage (CemLookupPageCodeFixtures.al: A, with E: a filter in group 2 then
    ///   group 0, and F: FindLast, as OnOpenPage bodies); with OnAfterGetRecord and OnAfterGetCurrRecord (D); or those two
    ///   in one page extension (G) or as the events of one subscriber (H); one extension with OnOpenPage and OnClosePage (B);
    ///   OnOpenPageEvent and OnClosePageEvent (C); two extensions with OnOpenPage and OnClosePage (I);
    /// - every trigger of an extension or subscriber is calls of a codeunit variable's procedures (the log);
    /// - the page declares no property but the plain ones, `Editable` and `CardPageID` (K), has no part, no trigger on a control
    ///   but an action's, and no OnQueryClosePage of an extension or subscriber, and every subscriber was compiled.
    pub(super) fn relation_page_shape(&self, related: &St) -> Option<LookupPage> {
        let engine = self.engine();
        let object = related.borrow().object as usize;
        let program = &engine.program;
        let page = page_of(&engine, related);
        fn sorted(mut v: Vec<&str>) -> Vec<&str> {
            v.sort_unstable();
            v
        }
        let own = sorted(page.triggers.iter().map(|(n, _)| n.as_str()).collect());
        let mut ext_objects: Vec<usize> = page.ext_triggers.iter().map(|(_, e, _)| *e).collect();
        ext_objects.sort_unstable();
        ext_objects.dedup();
        let ext_names: Vec<Vec<&str>> = ext_objects
            .iter()
            .map(|e| {
                sorted(
                    page.ext_triggers
                        .iter()
                        .filter(|(_, o, _)| o == e)
                        .map(|(n, _, _)| n.as_str())
                        .collect(),
                )
            })
            .collect();
        let exts: Vec<&[&str]> = ext_names.iter().map(Vec::as_slice).collect();
        let mut events: Vec<(&str, &Vec<crate::events::Subscriber>)> = engine
            .events
            .subscribers
            .iter()
            .filter(|((o, _), subs)| *o == object && !subs.is_empty())
            .map(|((_, ev), subs)| (ev.as_str(), subs))
            .collect();
        events.sort_unstable_by_key(|(ev, _)| *ev);
        let event_names: Vec<&str> = events.iter().map(|(ev, _)| *ev).collect();
        let subscribers_log = events
            .iter()
            .all(|(_, subs)| subs.len() == 1 && log_only(program, subs[0].object, subs[0].routine));
        let app = program.objects[object].app;
        let ext_ok = page.extensions.len() == ext_objects.len()
            && ext_objects.iter().all(|e| {
                program.objects[*e].app == app
                    && page
                        .ext_triggers
                        .iter()
                        .filter(|(_, o, _)| o == e)
                        .all(|(_, o, r)| log_only(program, *o, *r))
            });
        let open = page
            .triggers
            .iter()
            .find(|(n, _)| n == OPEN)
            .and_then(|(_, r)| open_body(program, object, *r));
        let card_page = program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("cardpageid"));
        let facts_ok = super::pinned_shape::properties_within(&engine, object, &["editable", "cardpageid"])
            && page.controls.iter().all(|c| {
                c.kind != ir::ControlKind::Part
                    && (c.kind == ir::ControlKind::Action || (c.triggers.is_empty() && c.ext_triggers.is_empty()))
            })
            && page.ext_triggers.iter().all(|(n, _, _)| n != QUERY)
            && !engine.events.is_subscribed(object, "onqueryclosepageevent")
            && !engine.events.any_missing_of(object)
            && ext_ok
            && subscribers_log;
        if !facts_ok {
            return None;
        }
        let (rows, held_ok, card_ok) = match (own.as_slice(), exts.as_slice(), event_names.as_slice()) {
            ([], [], []) | ([CLOSE, QUERY], [], []) => (RowCode::None, true, false),
            ([CLOSE, OPEN, QUERY], [], []) if open.is_some() => {
                let log = open == Some(OpenBody::Log);
                (RowCode::None, log && !card_page, log && !card_page)
            }
            ([AGCR, AGR, CLOSE, OPEN, QUERY], [], []) if open == Some(OpenBody::Log) => (RowCode::Own, true, true),
            ([CLOSE, QUERY], [[CLOSE, OPEN]], []) | ([CLOSE, OPEN, QUERY], [[CLOSE, OPEN], [CLOSE, OPEN]], [])
                if open.is_none_or(|b| b == OpenBody::Log) =>
            {
                (RowCode::None, false, false)
            }
            ([CLOSE, QUERY], [], [CLOSE_EVENT, OPEN_EVENT]) => (RowCode::None, false, false),
            ([CLOSE, OPEN, QUERY], [[AGCR, AGR]], []) if open == Some(OpenBody::Log) => {
                (RowCode::Extension, false, false)
            }
            ([CLOSE, OPEN, QUERY], [], [AGCR_EVENT, AGR_EVENT]) if open == Some(OpenBody::Log) => {
                (RowCode::Subscribers, false, false)
            }
            _ => return None,
        };
        Some(LookupPage { rows, card_ok, held_ok })
    }

    /// The start of the lookup from a List: what the field held, against the related rows of the cells (`rows`: the rows of the
    /// related table; `start`: the row the held value names, `lookup_start_row`).
    pub(super) fn lookup_start_of(holds_value: bool, start: Option<&Vec<Value>>, rows: &[Vec<Value>]) -> LookupStart {
        match (holds_value, start) {
            (false, _) => LookupStart::Blank,
            (true, Some(row)) => rows
                .iter()
                .position(|r| Self::same_values(r, row))
                .map_or(LookupStart::HeldNoRow { of: rows.len() }, |index| {
                    LookupStart::HeldRow { index, of: rows.len() }
                }),
            (true, None) => LookupStart::HeldNoRow { of: rows.len() },
        }
    }

    /// How the open of lookup page `page` reads, from a List that started as `start`: `None` when the shape is not measured.
    /// A held value is measured over the plain page, A and D (corpus-pr2059:"CEM Lookup Tests" `ListFieldHolds_*`,
    /// CemLookupPageCodeTests.al `ListFieldActionOnOpenHolds_*`, CemLookupPageTriggerTests.al `ListFieldGetRecord_Lookup_Holds*`);
    /// a page with row triggers is measured over three related rows.
    pub(super) fn relation_reads_for(page: LookupPage, start: LookupStart, rows: usize) -> Option<LookupReads> {
        let measured = match (page.rows, start) {
            (_, LookupStart::Blank) => page.rows == RowCode::None || rows == MEASURED_ROWS,
            (RowCode::None, LookupStart::HeldRow { index: 1, of: 2 | 3 } | LookupStart::HeldNoRow { of: 3 }) => {
                page.held_ok
            }
            (_, LookupStart::HeldRow { index: 1, of: 3 } | LookupStart::HeldNoRow { of: 3 }) => page.held_ok,
            _ => false,
        };
        (measured).then_some(if page.rows == RowCode::None {
            LookupReads::Main
        } else {
            LookupReads::Deferred(start)
        })
    }

    /// The read of the held row between the window and the rows above it (`again`) is kept; the reads of the row before
    /// OnAfterGetCurrRecord and OnAfterGetCurrRecord itself are left out (`rows.rs` `populate_window_in_view`, `rows_above.rs`,
    /// `current_record_trigger`).
    pub(super) fn deferred_open_read(st: &St, again: bool) -> bool {
        match st.borrow().relation_reads {
            LookupReads::Main => false,
            LookupReads::Deferred(start) => !again || start == LookupStart::Blank,
        }
    }

    /// The lookup page reads OnAfterGetCurrRecord and raises the row events only when it closes (`LookupReads::Deferred`).
    pub(super) fn lookup_reads_deferred(st: &St) -> bool {
        st.borrow().relation_reads != LookupReads::Main
    }

    /// OnOpenPage of the relation lookup page left Rec on another row: the page opens on the first row all the same (corpus-pr2059:"CEM Lookup Trigger Tests"
    /// :707-739 `ListFieldOpenPageFindLast_Lookup_HandlerOkFirstRow_NoError` OK writes F1 after
    /// `FindLast()`); the filters it set stay (:659-691, `SetFilter` in group 2, group 0 current). Only from a List.
    pub(super) fn relation_open_ignores_moved_rec(&mut self, st: &St) {
        let before = st.borrow_mut().relation_rec_before_open.take();
        if let Some(fields) = before {
            self.page_rec(st).borrow_mut().fields = fields;
        }
    }

    /// Keeps the fields of Rec before OnOpenPage runs, for `relation_open_ignores_moved_rec`, when the page is the lookup page
    /// of a List.
    pub(super) fn relation_rec_before_open(&self, st: &St) {
        let from_list = matches!(
            st.borrow().relation_origin,
            Some(RelationOrigin::List | RelationOrigin::ListCode)
        );
        if from_list {
            let fields = self.page_rec(st).borrow().fields.clone();
            st.borrow_mut().relation_rec_before_open = Some(fields);
        }
    }

    /// GoToKey on a relation lookup page whose open deferred its reads: the cursor moves to the row of the window, and the page
    /// reads nothing and runs no trigger (corpus-pr2059:"CEM Lookup Trigger Tests":227-483 `R:D1; R:D2; R:D3; R:D2;` after a
    /// GoToKey to the second row, `R:D1; R:D2; R:D3; R:D1;` after one to the first). `None` for every other page.
    pub(super) fn relation_go_to_key(&mut self, st: &St, want: &[Value]) -> Result<Option<Value>, Signal> {
        if !Self::lookup_reads_deferred(st) {
            return Ok(None);
        }
        let row = st
            .borrow()
            .window
            .iter()
            .find(|w| Self::same_key(&w.key, want))
            .cloned();
        let Some(row) = row else {
            return unsupported(
                "GoToKey on a TableRelation lookup page from a List to a row it did not read at its open (not measured)",
            );
        };
        self.page_rec(st).borrow_mut().fields = row.shown.into();
        self.set_xrec_fields(st, row.stored);
        st.borrow_mut().cursor = Cursor::Row;
        Ok(Some(Value::Boolean(true)))
    }

    /// The close of a relation lookup page whose open deferred its reads: the row the page stands on is read once before
    /// OnQueryClosePage unless the last row read is that row (`R:D1;` after the window, none after GoToKey to the row read last);
    /// a Cancel reads it again with OnAfterGetCurrRecord (corpus-pr2059:"CEM Lookup Trigger Tests":227-483). A call the
    /// cells do not make, a Cancel or Close() over a held value, and GoToKey with OK over a value that is no row, refuse.
    pub(super) fn relation_current_read_at_close(&mut self, st: &St) -> Result<(), Signal> {
        let LookupReads::Deferred(start) = st.borrow().relation_reads else {
            return Ok(());
        };
        let how = st.borrow().relation_close;
        let held = start != LookupStart::Blank;
        let no_row = matches!(start, LookupStart::HeldNoRow { .. });
        let moved_then_ok = how == Some(RelationClose::Ok)
            && matches!(
                Self::test_calls(st).as_deref(),
                Some([
                    super::pinned_shape::TestCall::Page(al_builtins::page_op::PageMethod::GoToKey),
                    ..
                ])
            );
        if Self::pinned_origin(st).is_none()
            || (held && matches!(how, Some(RelationClose::Cancel | RelationClose::TestClose)))
            || (no_row && moved_then_ok)
        {
            return unsupported(
                "a TableRelation lookup from a List whose lookup page has row triggers, closed after a call the cells do not make (not measured)",
            );
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let read_last = st
            .borrow()
            .agr_row
            .as_ref()
            .is_some_and(|read| Self::same_key(read, &key));
        if !read_last {
            self.populate_current(st)?;
        }
        if how == Some(RelationClose::Cancel) {
            self.populate_current(st)?;
            self.page_trigger(st, AGCR, vec![])?;
            self.page_event(st, AGCR_EVENT, None, None)?;
        }
        Ok(())
    }
}
