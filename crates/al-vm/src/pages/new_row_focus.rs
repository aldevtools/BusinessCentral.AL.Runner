//! Where the focus stands after a TestPage `New()` on a page that shows one row (a ListPlus, Card or Document host): on the
//! control that had it, now a control of the new row, so the next SetValue on another control outside the key inserts the new
//! row with that field still blank (al-runner issue 10822).
//!
//! The client inserts a new row when the focus moves from a control of the row to a control outside the key
//! (`Session::activate`, corpus:"TPBK Tests" Card_BlankKey_NonKeyWrite_InsertsTheRowBeforeClose). On a List, New() leaves the
//! focus on the control of the row the cursor left, so the first move does not insert (corpus:"TPBK Tests"
//! List_NewRow_FocusStaysOnTheOldRowUntilTwoControlsOfTheNewRowTakeIt; `start_draft` keeps that rule). On a page without a
//! repeater the same control stands in the new row: corpus PR 2241, testpage/new-setvalue-insert/NewSetValueInsertShapes.al,
//! codeunit 62928 "NSI Tests", measured the same on 27.5, 28.5 and 29.0:
//! - `{ListPlus,Card,Document}_{NoPart,Linked,FactBox}_{OpenNew_New,OpenEdit_HostRow_New,OpenEdit_Empty_New}`:
//!   `typed_log` = `[H.OnInsert:///0;]`, Close `[H.OnModify:/N1//0;]`; the part (none, a SubPageLink on the host key, no
//!   link in the FactBoxes) and the route make no difference, and neither do the field type (`*_Code2Typed`, `*_QtyTyped`)
//!   or a second New() (`*_NoPart_OpenNew_NewTwice`); a part with no link in the content area is corpus PR 2213,
//!   pages/parts/NewHostTypedPartCallShapes.al, codeunit 59350 "LT NTC Tests",
//!   `Save_{ListPlus,Card,Document}_{OpenNew_New,OpenEdit_HostRow_New,OpenEdit_Empty_New}`, with the same values;
//! - the focus stays where the test left it: after an edit of the stored row in Code2, Name inserts
//!   (`*_NoPart_OpenEdit_HostRow_Code2ThenNew`), after an edit in Name, Name does not (`*_NoPart_OpenEdit_HostRow_NameThenNew`,
//!   `typed_log` = `[]`, Close `[H.OnInsert:/N1//0;]`), nor does the key after OpenNew (`*_NoPart_OpenNew_New_KeyTyped`);
//! - a page that OpenEdit opened has no focus yet; the cells above that type Name after OpenEdit + New() insert. In every cell
//!   the first field control is the key's, so the focus is taken to stand on it only when it is (`first_control_is_key`).
//!
//! Every fact the cells keep fixed is required by equality (`page_facts_measured`, `host_table_measured`); any other page keeps
//! main's rule (the focus stays on the old row):
//! - the open: the test's own OpenNew or OpenEdit, still as opened (not Page.Run under Trap, RunModal or a mode action);
//! - before New(): no call on a part, no move or other page call, and at most one SetValue, outside the key, on the stored
//!   row and before any earlier New() (`BeforeNew`);
//! - the page: a ListPlus, Card or Document whose only properties are PageType, SourceTable and UsageCategory (no
//!   DelayedInsert, SourceTableTemporary, SourceTableView, Editable or InsertAllowed), no trigger (the `*_Traced_*` cells
//!   measure only logging OnNewRecord, OnInsertRecord and OnModifyRecord bodies), no action, no page extension;
//! - its controls: groups, fields of Rec whose only property is ApplicationArea and that have no trigger (no variable
//!   control), the first of them on the single key field, and at most one part, with no link or a `field()` link (in the content, not the FactBoxes) to the
//!   host key, no Provider and no SubPageView, that shows a plain ListPart over a table with no code (`part_page_measured`);
//! - its Rec at New(): no filter, no marks, not temporary;
//! - the host table: Text, Code and Integer fields over a Code key, DataClassification only, on the table and its fields, one key, no table extension, no subscriber, no
//!   field trigger, and the cells' code exactly: OnInsert, OnModify and OnRename each one log call, and one procedure that
//!   returns its fields as text (al-runner PR 10826 review, round 2);
//! - no stored row has the new row's blank key.
//!
//! After New() only host field reads and a SetValue outside the key that the field takes keep the focus in the new row
//! (`before_call_after_new`); any other call brings main's state back before it runs.
//!
//! The row that SetValue inserts is `TypedRow`, which `parts.rs` `first_part_access` reads: corpus PRs 2241, 2584 and 2610 `*_PartValue`.
//!
//! Entry points: `new_row_takes_focus`, called by `start_draft`; `before_call_after_new`, by the held test calls.

use super::pinned_shape::{code_stmts, field_of, log_call, log_text};
use super::*;
use al_builtins::page_op::PageMethod;

/// What the test's calls on a host page did before `New()`, against what the cells do there: nothing, or one SetValue outside
/// the key on the stored row (`*_Code2ThenNew`, `*_NameThenNew`). Each open starts `Untouched`.
#[derive(Clone, Copy, Default, PartialEq, Debug)]
pub(crate) enum BeforeNew {
    #[default]
    Untouched,
    Edited,
    /// `New()` was called: another `New()` may follow (`*_NewTwice`), but no SetValue before one.
    AfterNew,
    Unmeasured,
}

/// The row the SetValue after `New()` inserted, which main has not stored: what a first field read on a part may do with
/// its edit, where the first call on the part did not store it already (`part_call_stores_pending.rs`, any state but
/// `Dropped`; `parts.rs` `first_part_access`).
#[derive(Clone, Copy, Default, PartialEq, Debug)]
pub(crate) enum TypedRow {
    /// No such row, or a later call inserts it on main too.
    #[default]
    None,
    /// Nothing but host field reads since that SetValue.
    Typed,
    /// Also the calls the cells put before the part read since that SetValue (corpus PRs 2584 and 2610).
    Measured,
    /// A part write, a blank to the typed Code control, a zero to the typed Integer control or a stored first part call
    /// followed: a later part read keeps main's answer, nothing is saved or refused while main has not inserted the row, main's
    /// own path afterwards. The first call on a part stores the edit after a blank or a zero too
    /// (New_CodeRestored_LinesValue, New_IntegerRestored_LinesValue). Stays until the row is left.
    AsMain,
    /// A write dropped the pending edit (corpus PR 2610): the cells then read a part and close, and nothing else.
    Dropped,
    /// Another call that inserts nothing on main followed. The first call on a part stores the edit as after no call
    /// (New_Enabled_LinesValue); a read that comes to `first_part_access` with it is in no cell and is refused.
    Unmeasured,
}

/// The typed row and the focused control of the top page before a control call.
pub(crate) type TypedBefore = (TypedRow, Option<usize>);

/// The page properties every page of the cells declares, and nothing else.
const PAGE_PROPERTIES: [&str; 3] = ["pagetype", "sourcetable", "usagecategory"];

/// Whether `v` is a value the cells type into a field of type `ty` and the field takes as it is.
fn taken_as_is(ty: &RtType, v: &Value) -> bool {
    match (ty, v) {
        (RtType::Text(n) | RtType::Code(n), Value::Text(s) | Value::Code(s)) => {
            !s.trim().is_empty() && n.is_some_and(|n| s.chars().count() <= n as usize)
        }
        (RtType::Integer, Value::Integer(i)) => *i != 0,
        _ => false,
    }
}

impl Session {
    /// Before a test call, on a page whose New() kept the focus in the new row: a host field read changes nothing, and a
    /// SetValue of a host field outside the key that the field takes is the cells' insert (the flag is set here, where the
    /// focus moves). Any other call is in no cell, so main's state comes back first: the focus of before New(), on the old
    /// row. `target` is the control and arguments of a control call.
    pub(super) fn before_call_after_new(&mut self, st: &St, target: Option<(&ControlTarget, &[Value])>, m: PageMethod) {
        let host = Self::top_page(st);
        let control = match target {
            Some((&ControlTarget::Control(i), args)) if Rc::ptr_eq(&host, st) => Some((i, args)),
            _ => None,
        };
        let read = control.is_some_and(|(_, args)| args.is_empty()) && Self::field_read(m);
        let after = host.borrow().typed_new_row;
        // After the insert only the cells' calls keep the part read's save (corpus PRs 2584 and 2610): an AssertEquals, a
        // control's Caption, Visible() or Editable(), and an Activate, a SetValue or a Value write of a field outside the
        // key store nothing. The `TestFilter` calls are judged by their page method (`note_page_call_before_new`).
        let filter = matches!(target, Some((ControlTarget::Filter, _)));
        // Main has not inserted the row yet: it does when the focus moves to another control outside the key.
        let moves = |args: &[Value]| {
            m == PageMethod::Activate || m == PageMethod::SetValue || m == PageMethod::Value && !args.is_empty()
        };
        if let Some((i, args)) = control {
            let elsewhere = host.borrow().focus != Some(i);
            if after != TypedRow::None && moves(args) && elsewhere && self.control_outside_key(&host, i) {
                host.borrow_mut().typed_row_inserted_on_main = true;
            }
        }
        let pending = matches!(after, TypedRow::Typed | TypedRow::Measured);
        if target.is_some() && !filter && Rc::ptr_eq(&host, st) && !read && pending {
            // The cells ask the control the insert typed into, and assert it or the key.
            let typed = host.borrow().typed_new_control;
            let measured = control.is_some_and(|(i, args)| match m {
                PageMethod::AssertEquals => typed == Some(i) || !self.control_outside_key(&host, i),
                PageMethod::Caption | PageMethod::Visible | PageMethod::Editable => args.is_empty() && typed == Some(i),
                // Activate() of another control than the typed one, as in the cells.
                PageMethod::Activate => typed != Some(i) && self.control_outside_key(&host, i),
                PageMethod::SetValue | PageMethod::Value => {
                    self.control_outside_key(&host, i) && self.written_as_in_cells(&host, i, m, args, typed)
                }
                _ => false,
            });
            let restores = control.is_some_and(|(i, args)| {
                (m == PageMethod::SetValue || m == PageMethod::Value)
                    && typed == Some(i)
                    && self.restores_blank(&host, i, args)
            });
            host.borrow_mut().typed_new_row = if measured {
                TypedRow::Measured
            } else if restores {
                TypedRow::AsMain
            } else {
                TypedRow::Unmeasured
            };
        }
        let Some(was) = host.borrow().new_row_focus_was else {
            return;
        };
        if read {
            return;
        }
        let typed = control.filter(|_| m == PageMethod::SetValue).filter(|&(i, args)| {
            if !self.control_outside_key(&host, i) {
                return false;
            }
            let rec = self.page_rec(&host);
            let ir::Binding::Field(f) = page_of(&self.engine(), &host).controls[i].binding else {
                return false;
            };
            self.table(&rec)
                .is_ok_and(|t| matches!(args, [v] if taken_as_is(&t.fields[f].ty, v)))
        });
        let mut s = host.borrow_mut();
        s.new_row_focus_was = None;
        s.typed_new_control = typed.map(|(i, _)| i);
        s.typed_row_inserted_on_main = false;
        s.typed_new_row = match typed {
            Some((i, _)) if s.focus != Some(i) => TypedRow::Typed,
            _ => TypedRow::None,
        };
        match typed {
            Some((i, _)) if s.focus != Some(i) => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRowFocusStaysInRow)
            }
            // Also a SetValue on the focused control itself (`*_NameThenNew`), which inserts nothing: main's state.
            _ => {
                s.focus = was;
                s.focus_in_row = false;
            }
        }
    }

    /// Whether a write after the typed insert is one the cells make: a value the field takes as it is; a SetValue of ''
    /// to the typed Text control (`*_NameBlank`), of '' to another Code control (`*_Code2Blank`, `*_Code2Cleared`) or of 0
    /// to another Integer control (`*_QtyZero`). `typed` is the control the insert's SetValue typed into.
    fn written_as_in_cells(
        &mut self,
        host: &St,
        i: usize,
        m: PageMethod,
        args: &[Value],
        typed: Option<usize>,
    ) -> bool {
        let ir::Binding::Field(f) = page_of(&self.engine(), host).controls[i].binding else {
            return false;
        };
        let rec = self.page_rec(host);
        let Ok(t) = self.table(&rec) else {
            return false;
        };
        let ([v], ty) = (args, &t.fields[f].ty) else {
            return false;
        };
        taken_as_is(ty, v)
            || m == PageMethod::SetValue
                && match (ty, v) {
                    (RtType::Text(_), Value::Text(s)) => s.is_empty() && typed == Some(i),
                    (RtType::Code(_), Value::Text(s) | Value::Code(s)) => s.is_empty() && typed != Some(i),
                    (RtType::Integer, Value::Integer(n)) => *n == 0 && typed != Some(i),
                    _ => false,
                }
    }

    /// Whether `args` blanks a Code control or zeroes an Integer control.
    fn restores_blank(&mut self, host: &St, i: usize, args: &[Value]) -> bool {
        let ir::Binding::Field(f) = page_of(&self.engine(), host).controls[i].binding else {
            return false;
        };
        let rec = self.page_rec(host);
        self.table(&rec).is_ok_and(|t| match (&t.fields[f].ty, args) {
            (RtType::Code(_), [Value::Text(s) | Value::Code(s)]) => s.trim().is_empty(),
            (RtType::Integer, [Value::Integer(n)]) => *n == 0,
            (RtType::Integer, [Value::Text(s)]) => s.trim().parse() == Ok(0),
            _ => false,
        })
    }

    /// A write into a part: the part read keeps main's answer from then on.
    pub(super) fn note_new_row_part_write(st: &St) {
        let mut s = st.borrow_mut();
        if !matches!(s.typed_new_row, TypedRow::None | TypedRow::Dropped) {
            s.typed_new_row = TypedRow::AsMain;
        }
    }

    /// Before a control call, after `before_call_after_new`; `was` is the typed row before the call. After the typed
    /// insert, a SetValue of a text longer than the typed Text field, with nothing between, raises no error and drops the
    /// pending edit: neither the part read nor Close stores anything (corpus PR 2610 "NSI Tests"/*_NameTooLong_PartValue).
    /// `true` when this call is that one; the caller then runs nothing. A host control call after a dropped edit is in no
    /// cell.
    pub(super) fn dropped_by_new_row(
        &mut self,
        c: &ControlRef,
        m: PageMethod,
        args: &[Value],
        was: TypedBefore,
    ) -> Result<bool, Signal> {
        let st = &c.page;
        let (was, focus) = was;
        if was == TypedRow::Dropped && st.borrow().host.is_none() {
            return unsupported("a call on a control after a write that dropped the new row's edit (not pinned)");
        }
        // The focus and the pending edit are the host's: a part's control at the same position is another one.
        if st.borrow().host.is_some() {
            return Ok(false);
        }
        let (ControlTarget::Control(i), [Value::Text(v)]) = (&c.target, args) else {
            return Ok(false);
        };
        if m != PageMethod::SetValue || was != TypedRow::Typed || focus != Some(*i) {
            return Ok(false);
        }
        let ir::Binding::Field(f) = page_of(&self.engine(), st).controls[*i].binding else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let too_long = self
            .table(&rec)
            .is_ok_and(|t| matches!(t.fields[f].ty, RtType::Text(Some(n)) if Value::text_len(v) > n as usize));
        if too_long {
            let mut s = st.borrow_mut();
            s.dirty = false;
            s.typed_new_row = TypedRow::Dropped;
        }
        Ok(too_long)
    }

    /// A SetValue the typed insert's page refuses: of a non-number into an Integer field, with nothing between, it drops the
    /// pending edit (corpus PR 2610 "NSI Tests"/*_QtyRefusedCommitted_PartValue); every other refused write is in no cell.
    fn note_refused_write_after_new(
        &mut self,
        c: &ControlRef,
        m: PageMethod,
        args: &[Value],
        not_a_number: bool,
        was: TypedBefore,
    ) {
        let st = &c.page;
        let (was, focus) = was;
        if !matches!(was, TypedRow::Typed | TypedRow::Measured)
            || !matches!(m, PageMethod::SetValue | PageMethod::Value)
        {
            return;
        }
        let number = not_a_number
            && was == TypedRow::Typed
            && m == PageMethod::SetValue
            && matches!(args, [Value::Text(v)] if v.trim().parse::<i128>().is_err())
            && matches!(c.target, ControlTarget::Control(i)
                if focus != Some(i) && matches!(page_of(&self.engine(), st).controls[i].binding, ir::Binding::Field(f)
                    if self.table(&self.page_rec(st)).is_ok_and(|t| t.fields[f].ty == RtType::Integer)));
        let mut s = st.borrow_mut();
        if number {
            s.dirty = false;
            s.typed_new_row = TypedRow::Dropped;
        } else {
            s.typed_new_row = TypedRow::Unmeasured;
        }
    }

    /// A call no cell makes between the SetValue after `New()` and a part read.
    pub(super) fn note_new_row_call_unmeasured(st: &St) {
        let mut s = st.borrow_mut();
        if !matches!(s.typed_new_row, TypedRow::None | TypedRow::Dropped | TypedRow::AsMain) {
            s.typed_new_row = TypedRow::Unmeasured;
        }
    }

    /// Notes a test call on a page itself: any but the open, New() and Close (a move, a search, a mode action) is in no cell.
    pub(super) fn note_page_call_before_new(st: &St, m: PageMethod) {
        let after = st.borrow().typed_new_row;
        // A dropped edit stays dropped until the page opens again.
        if after == TypedRow::Dropped {
            return;
        }
        st.borrow_mut().typed_new_row = match m {
            // Close, and the reads the cells put before the part read (corpus PRs 2584 and 2610; `Filter` is the handle
            // alone, and setting Ascending is judged in `filter.rs`).
            PageMethod::Close => after,
            PageMethod::Ascending
            | PageMethod::CurrentKey
            | PageMethod::Editable
            | PageMethod::GetValidationError
            | PageMethod::Caption
            | PageMethod::Filter
            | PageMethod::GetFilter
            | PageMethod::ValidationErrorCount => match after {
                TypedRow::Typed => TypedRow::Measured,
                other => other,
            },
            PageMethod::GetField | PageMethod::IsExpanded => match after {
                TypedRow::None | TypedRow::AsMain => after,
                _ => TypedRow::Unmeasured,
            },
            // Another page call leaves the row the SetValue after New() inserted.
            _ => TypedRow::None,
        };
        if !matches!(
            m,
            PageMethod::OpenNew | PageMethod::OpenEdit | PageMethod::New | PageMethod::Close
        ) {
            st.borrow_mut().before_new = BeforeNew::Unmeasured;
        }
    }

    /// Notes a test call on a control of `c`'s page, once it ran: a value read changes nothing; the first SetValue outside
    /// the key on a stored row, taken without an error, is the cells' edit; any other call is in none. A part's calls are seen by its `part_accessed`.
    pub(super) fn note_control_call_before_new(
        &mut self,
        c: &ControlRef,
        m: PageMethod,
        args: &[Value],
        read: bool,
        refused: Option<&Signal>,
        was: TypedBefore,
    ) {
        let st = &c.page;
        if read || st.borrow().host.is_some() {
            return;
        }
        let taken = refused.is_none();
        if let Some(refused) = refused {
            let not_a_number =
                matches!(refused, Signal::Error(e) if e.message.contains("can't be evaluated into type Integer"));
            self.note_refused_write_after_new(c, m, args, not_a_number, was);
        }
        let edit = taken && m == PageMethod::SetValue && self.has_source(st) && {
            let s = st.borrow();
            s.before_new == BeforeNew::Untouched && s.mode == PageMode::Edit && !s.draft && s.cursor == Cursor::Row
        };
        let outside_key = edit && matches!(c.target, ControlTarget::Control(i) if self.control_outside_key(st, i));
        st.borrow_mut().before_new = if outside_key {
            BeforeNew::Edited
        } else {
            BeforeNew::Unmeasured
        };
    }

    /// For a `New()` on `st`: whether the control that has the focus (or, when none has it, the first field control, which
    /// is the key's) stands in the new row, on the facts the module header lists, each by equality with corpus PRs 2241 and 2213.
    pub(super) fn new_row_takes_focus(&mut self, st: &St) -> bool {
        // A SetValue after this New() is no edit of the stored row (`note_control_call_before_new`).
        let earlier = st.borrow().before_new;
        if earlier != BeforeNew::Unmeasured {
            st.borrow_mut().before_new = BeforeNew::AfterNew;
        }
        let s = st.borrow();
        let opened = s.host.is_none()
            && s.opened_by_test
            && !s.modal
            && s.still_as_opened()
            // No cell calls a part or moves before New().
            && earlier != BeforeNew::Unmeasured
            && s.parts.iter().all(|(_, part)| !part.borrow().part_accessed)
            && matches!(s.mode, PageMode::New | PageMode::Edit);
        let object = s.object as usize;
        drop(s);
        if !opened
            || !matches!(
                self.engine.object_facts[object].page_type,
                Some(al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document)
            )
        {
            return false;
        }
        let hrec = self.page_rec(st);
        let Ok(table) = self.table(&hrec) else {
            return false;
        };
        {
            let r = hrec.borrow();
            if r.temporary || !r.filters.is_empty() || !r.marks.is_empty() || r.marked_only {
                return false;
            }
        }
        let code_key = matches!(&table.keys[0][..], [k] if matches!(table.fields[*k].ty, RtType::Code(_)));
        // No cell has a stored row with the blank key the new row is inserted with.
        if !matches!(self.stored_row(&hrec), Ok(None)) {
            return false;
        }
        let engine = self.engine();
        code_key
            && page_facts_measured(&engine, object, &table.keys[0])
            && host_table_measured(&engine, table.object as usize)
    }
}

/// The table properties every table of the cells declares, on the table and on each field, and nothing else.
const TABLE_PROPERTIES: [&str; 1] = ["dataclassification"];

/// Page `object` declares only `PAGE_PROPERTIES`, and no trigger, extension, action, subscriber, procedure or refused part.
fn page_code_plain(engine: &crate::Engine, object: usize, o: &ir::Object, page: &ir::Page) -> bool {
    o.properties
        .iter()
        .all(|(k, _)| PAGE_PROPERTIES.iter().any(|p| k.eq_ignore_ascii_case(p)))
        && o.written_routines().next().is_none()
        && page.triggers.is_empty()
        && page.ext_triggers.is_empty()
        && page.extensions.is_empty()
        && page.unsupported.is_empty()
        && page.action_areas.is_empty()
        && !engine.events.any_subscriber_of(object)
}

/// A field control of Rec whose only property is ApplicationArea and that has no trigger.
fn plain_field(c: &ir::Control) -> bool {
    matches!(c.binding, ir::Binding::Field(_))
        && c.triggers.is_empty()
        && c.ext_triggers.is_empty()
        && c.props.iter().all(|(k, _)| k.eq_ignore_ascii_case("applicationarea"))
}

/// Page `object` (object index) has the page facts of every page of the cells; `key` is its source table's primary key.
fn page_facts_measured(engine: &crate::Engine, object: usize, key: &[usize]) -> bool {
    let o = &engine.program.objects[object];
    let Some(page) = o.page.as_ref() else {
        return false;
    };
    if !page_code_plain(engine, object, o, page) {
        return false;
    }
    let plain_part = |c: &ir::Control| {
        c.binding == ir::Binding::None
            && c.triggers.is_empty()
            && c.ext_triggers.is_empty()
            && c.props.iter().all(|(k, _)| {
                ["applicationarea", "subpagelink"]
                    .iter()
                    .any(|p| k.eq_ignore_ascii_case(p))
            })
            && c.part_page.is_some_and(|p| part_page_measured(engine, p))
            // The cells link a part only in the content.
            && !(c.factbox && c.part_link.as_ref().is_some_and(|l| !l.entries.is_empty()))
            && c.part_link.as_ref().is_none_or(|l| {
                l.provider.is_none()
                    && l.view.is_none()
                    && l.consts.is_empty()
                    && match l.entries.as_slice() {
                        [] => true,
                        [ir::LinkEntry::Field(_, hf)] => key == [*hf],
                        _ => false,
                    }
            })
    };
    let controls_plain = page.controls.iter().all(|c| match c.kind {
        ir::ControlKind::Group => {
            c.binding == ir::Binding::None && c.triggers.is_empty() && c.ext_triggers.is_empty() && c.props.is_empty()
        }
        ir::ControlKind::Field => plain_field(c),
        ir::ControlKind::Part => plain_part(c),
        _ => false,
    });
    let first_control_is_key = page
        .controls
        .iter()
        .find(|c| c.kind == ir::ControlKind::Field)
        .is_some_and(|c| matches!(c.binding, ir::Binding::Field(f) if key == [f]));
    controls_plain
        && first_control_is_key
        && page.controls.iter().filter(|c| c.kind == ir::ControlKind::Part).count() <= 1
}

/// The page every part of the cells shows (corpus PR 2241 page 62907 "NSI Lines", NewSetValueInsertShapes.al:124; corpus
/// PR 2213 page 59310 "LT NTC Lines"): a ListPart with `page_code_plain`, one repeater of plain fields of Rec, over a table
/// with `table_plain` and no code at all.
fn part_page_measured(engine: &crate::Engine, object: usize) -> bool {
    let o = &engine.program.objects[object];
    let Some(page) = o.page.as_ref() else {
        return false;
    };
    let table = match o.rec_slot.and_then(|r| o.globals.get(r)).map(|g| &g.ty) {
        Some(RtType::Record(t, _)) => *t as usize,
        _ => return false,
    };
    matches!(&engine.object_facts[object].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart")
        && page_code_plain(engine, object, o, page)
        && page.controls.iter().all(|c| match c.kind {
            ir::ControlKind::Repeater => {
                c.binding == ir::Binding::None
                    && c.triggers.is_empty()
                    && c.ext_triggers.is_empty()
                    && c.props.is_empty()
            }
            ir::ControlKind::Field => plain_field(c),
            _ => false,
        })
        && page
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Repeater)
            .count()
            == 1
        && table_plain(engine, table).is_some_and(|t| t.routines.is_empty())
}

/// Whether every declared field of `table` is a stored one with no property, code or default of its own that changes a
/// new row.
pub(super) fn fields_plain(engine: &crate::Engine, table: usize) -> bool {
    let Some(t) = engine.program.objects[table].table.as_ref() else {
        return false;
    };
    t.fields.iter().filter(|f| f.id < 2_000_000_000).all(|f| {
        f.stored
            && !f.auto_increment
            && !f.relation
            && f.init.is_none()
            && f.init_text.is_none()
            && f.on_validate.is_none()
            && f.on_lookup.is_none()
            && f.ext_before_validate.is_empty()
            && f.ext_after_validate.is_empty()
            && only_table_properties(&f.properties)
    })
}

/// Whether `props` are only those of `TABLE_PROPERTIES`, which change nothing a test sees.
fn only_table_properties(props: &[(String, String)]) -> bool {
    props
        .iter()
        .all(|(k, _)| TABLE_PROPERTIES.iter().any(|p| k.eq_ignore_ascii_case(p)))
}

/// Table `table` (object index) declares what every table of the cells declares: `TABLE_PROPERTIES` only, on the table and
/// on each field (but the platform's own), one key, no field trigger, no table extension and no subscriber. Its own code is
/// the caller's to check.
fn table_plain(engine: &crate::Engine, table: usize) -> Option<&ir::Object> {
    let o = &engine.program.objects[table];
    let t = o.table.as_ref()?;
    let plain = only_table_properties(&o.properties)
        && t.keys.len() == 1
        && t.extensions.is_empty()
        && fields_plain(engine, table)
        && !engine.events.any_subscriber_of(table);
    plain.then_some(o)
}

/// The host table of every cell (corpus PR 2241 table 62904 "NSI Host", NewSetValueInsertShapes.al:41; corpus PR 2213 table
/// 59300 "LT NTC Host"): `table_plain`, and exactly the cells' code. OnInsert and OnModify are each one log call of a text
/// constant and the table's one procedure, which returns text of constants and fields of Rec (`Show`); OnRename is one log
/// call of constants and fields of xRec and Rec (`log_call`). A trigger that writes, raises or calls other code keeps main.
fn host_table_measured(engine: &crate::Engine, table: usize) -> bool {
    let program = &engine.program;
    let Some(o) = table_plain(engine, table) else {
        return false;
    };
    let (Some(rec), Some(xrec)) = (o.rec_slot, o.xrec_slot) else {
        return false;
    };
    let mut procedures = o.routines.iter().enumerate().filter(|(_, r)| !r.is_trigger);
    let (Some((show, _)), None) = (procedures.next(), procedures.next()) else {
        return false;
    };
    let mut triggers: Vec<String> = o
        .routines
        .iter()
        .filter(|r| r.is_trigger)
        .map(|r| r.name.to_ascii_lowercase())
        .collect();
    triggers.sort_unstable();
    let rec_field = |e: &ir::Expr| field_of(e, rec).is_some();
    let rec_or_xrec_field = |e: &ir::Expr| field_of(e, rec).is_some() || field_of(e, xrec).is_some();
    let shows = |e: &ir::Expr| {
        matches!(e, ir::Expr::Call { object, routine, instance: None, args, try_call: false }
            if *object == table && *routine == show && args.is_empty())
    };
    let show_routine = &o.routines[show];
    let mut show_stmts = code_stmts(program, table, show);
    // The lowering ends a routine with a return value by an `exit` of its default, unreachable after an `exit`.
    if let [.., ir::Stmt::Exit(Some(_)), ir::Stmt::Exit(Some(_))] = show_stmts.as_slice() {
        show_stmts.pop();
    }
    let show_measured = show_routine.params == 0
        && show_routine.field.is_none()
        && matches!(show_routine.ret, Some(RtType::Text(_)))
        && matches!(show_stmts.as_slice(), [ir::Stmt::Exit(Some(e))] if log_text(e, &rec_field, &rec_field));
    // The cells' host fields are Text, Code and Integer, over a Code key.
    let types_measured = o.table.as_ref().is_some_and(|t| {
        t.fields
            .iter()
            .filter(|f| f.id < 2_000_000_000)
            .all(|f| matches!(f.ty, RtType::Text(_) | RtType::Code(_) | RtType::Integer))
    });
    types_measured
        && show_measured
        && triggers == ["oninsert", "onmodify", "onrename"]
        && o.routines
            .iter()
            .enumerate()
            .filter(|(_, r)| r.is_trigger)
            .all(|(i, r)| {
                let stmts = code_stmts(program, table, i);
                let [s] = stmts.as_slice() else {
                    return false;
                };
                match r.name.to_ascii_lowercase().as_str() {
                    "oninsert" | "onmodify" => r.field.is_none() && log_call(program, r, s, &rec_field, &shows),
                    "onrename" => r.field.is_none() && log_call(program, r, s, &rec_field, &rec_or_xrec_field),
                    _ => false,
                }
            })
}
