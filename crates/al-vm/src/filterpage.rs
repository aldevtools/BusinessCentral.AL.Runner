//! `FilterPageBuilder`: an ordered, keyed set of filter controls, each holding a record buffer.
//! Everything up to `RunModal` is an object-graph operation (corpus
//! corpus:"Test Filter Page Builder"); `RunModal` goes to a bound `[FilterPageHandler]`
//! (`Session::ui_filter_page`), and the control keeps the RecordRef as the handler leaves it.
//!
//! Entry points: `filter_page_builder_op`.

use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::ids;
use al_builtins::describe::Describe;
use al_builtins::filter::FieldFilter;
use al_builtins::filter_page::HeldRecord;
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{FilterControl, FilterPageState, LibraryValue, RecordState, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Lib = Rc<RefCell<LibraryValue>>;

/// An argument error: code `Argument` (corpus:"W3 FilterPage Probe", BC 27.5 and 29.0).
fn arg_error(message: String) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: "Argument".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The index error of `Name`, code ArgumentOutOfRange (corpus:"LT PlT FilterPageBuilder"/Name_IndexErrors).
fn al_error(message: String) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: "ArgumentOutOfRange".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The caption of a builder nobody assigned one to: the platform's localized default, which the
/// corpus only knows to be non-empty (corpus:"Test Filter Page Builder":
/// FilterPageBuilder_PageCaption_FreshBuilder_IsNonEmptyDefault). docs/probes-needed.md.
const DEFAULT_CAPTION: &str = "Filter Page";

fn text(args: &[Value], i: usize) -> Result<String, Signal> {
    match args.get(i).and_then(al_builtins::native::text_of) {
        Some(t) => Ok(t.to_string()),
        None => unsupported(format!("FilterPageBuilder argument {i}: {}", args.get(i).describe())),
    }
}

/// The state behind `cell`; an untouched builder becomes an empty one on first use.
fn state_of(cell: &Lib) -> Result<std::cell::RefMut<'_, FilterPageState>, Signal> {
    let mut lib = cell.borrow_mut();
    if matches!(&*lib, LibraryValue::Empty) {
        *lib = LibraryValue::FilterPageBuilder(FilterPageState::default());
    }
    std::cell::RefMut::filter_map(lib, |l| match l {
        LibraryValue::FilterPageBuilder(s) => Some(s),
        _ => None,
    })
    .map_err(|_| Signal::Unsupported("FilterPageBuilder method on another kind of value".into()))
}

/// The builder a write stores in a variable. The control collection is copied, the record behind each control is shared
/// (corpus pages/filterpagebuilder/TestFilterPageBuilder.al:FilterPageBuilder_Assignment_*). That a run answered true belongs to
/// the variable: `:=` gives the value `replaced` of the variable, not the source's (R_AssignFresh_*, R_AssignIntoAnswered_*,
/// R_CopyAfter_TwoRuns_* of the assumption `filter-page-handler-record-ref`). The write-back of a `var` parameter keeps a run
/// inside the procedure, also after `Clear` or `:=` gave the parameter a builder of its own there. A write-back into a variable
/// that already holds this builder leaves it there (S_Param_BothThenAdd). A builtin's write-back (`None`) hands a variable its own builder back.
pub(crate) fn stored_copy(cell: &Lib, replaced: Option<Replaced>, by_assignment: bool) -> Lib {
    if (replaced.as_ref().and_then(|r| r.cell.as_ref())).is_some_and(|c| Rc::ptr_eq(c, cell)) {
        // In place: two `var` parameters that got the same variable are one builder (W_Self_ByVar_*).
        if by_assignment {
            let mut held = cell.borrow_mut();
            if let LibraryValue::FilterPageBuilder(s) = &*held {
                *held = LibraryValue::FilterPageBuilder(s.assigned_to_itself());
            }
        }
        return cell.clone();
    }
    let answered = replaced.map(|r| r.answered);
    let copy = match &*cell.borrow() {
        LibraryValue::FilterPageBuilder(s) => {
            let mut copy = FilterPageState {
                answered: match answered {
                    // A `var` parameter is the variable: a run of either counts for both.
                    Some(answered) => answered || !by_assignment && s.answered,
                    None => s.answered,
                },
                ..s.clone()
            };
            // `:=` alone: not a `var` parameter's write-back, and not a by-value argument (V_ByValueRunTwice_*).
            for control in &mut copy.controls {
                control.copied |= by_assignment;
            }
            LibraryValue::FilterPageBuilder(copy)
        }
        _ if answered == Some(true) => LibraryValue::FilterPageBuilder(FilterPageState {
            answered: true,
            ..Default::default()
        }),
        _ => LibraryValue::Empty,
    };
    Rc::new(RefCell::new(copy))
}

/// The builder variable a `:=` writes to.
pub(crate) struct Replaced {
    cell: Option<Lib>,
    /// A run of it answered true.
    answered: bool,
}

impl Replaced {
    fn new(held: Option<&Value>) -> Self {
        let cell = match held {
            Some(Value::Library(LibraryKind::FilterPageBuilder, l)) => Some(l.clone()),
            _ => None,
        };
        let answered =
            (cell.as_ref()).is_some_and(|l| matches!(&*l.borrow(), LibraryValue::FilterPageBuilder(s) if s.answered));
        Replaced { cell, answered }
    }
}

/// The state of the builder `v` holds, when `ClearAll()` and `Clear` leave something of it.
fn outlives_clear(v: &Value) -> Option<FilterPageState> {
    let Value::Library(LibraryKind::FilterPageBuilder, l) = v else {
        return None;
    };
    match &*l.borrow() {
        LibraryValue::FilterPageBuilder(s) if s.answered || s.caption.is_some() => Some(s.cleared_with_its_holder()),
        _ => None,
    }
}

/// Puts into `fresh`, the new value of a global that held `old`, what `ClearAll()` in its object and `Clear` of a record variable
/// leave of a builder: the page caption, and that a run of it answered true, as `Clear` of the builder does (U_ClearAll_*,
/// U_HolderCodeunit_ClearAll, U_HolderTable_ClearVar, E_*_ClearAll, E_Table_ClearVar of the assumption
/// `filter-page-handler-record-ref`).
pub(crate) fn left_by_clear(old: &Value, fresh: &Value) {
    if let Some(left) = outlives_clear(old)
        && let Value::Library(LibraryKind::FilterPageBuilder, l) = fresh
    {
        *l.borrow_mut() = LibraryValue::FilterPageBuilder(left);
    }
}

impl Session {
    /// `ClearAll()` replaces the global record variable `old` by `fresh`: the builders among the globals of its table keep what
    /// [`left_by_clear`] says (E_GlobalTable_ClearAll of the assumption `filter-page-handler-record-ref`).
    pub(crate) fn keep_table_builders(&mut self, old: &Value, fresh: &Value) {
        let (Value::Record(old), Value::Record(fresh)) = (old, fresh) else {
            return;
        };
        for (object, was) in old.borrow().globals.instances() {
            let was = was.borrow();
            if was.globals.iter().all(|v| outlives_clear(v).is_none()) {
                continue;
            }
            let now = self.table_instance(object as usize);
            for (old, fresh) in was.globals.iter().zip(&now.borrow().globals) {
                left_by_clear(old, fresh);
            }
            fresh.borrow().globals.set_instance(object, now);
        }
    }

    /// The builder variable at `p`, which `:=` writes to.
    pub(crate) fn replaced_builder(&mut self, p: &al_ir::Place, f: &mut crate::Frame) -> Replaced {
        match p {
            // `:=` replaces what an earlier test codeunit left in a SingleInstance global, it reads nothing of it (as
            // `write_as_general` does for a record).
            al_ir::Place::Global(i) => Replaced::new(f.instance.borrow().globals.get(*i)),
            _ => Replaced::new(self.read(p, f).ok().as_ref()),
        }
    }

    pub(crate) fn filter_page_builder_op(
        &mut self,
        id: al_ir::BuiltinId,
        recv: Option<Value>,
        args: &[Value],
        ret_used: bool,
    ) -> Result<Value, Signal> {
        let Some(Value::Library(_, cell)) = recv else {
            return unsupported(format!("{id} without a FilterPageBuilder"));
        };
        // `FPB := FPB` emptied the controls: every call reads them, except the page caption, which stays (W_Self_*). A caption that
        // `ClearAll` or `Clear` of the holder kept is marked where it is read (E_*).
        let reads_what_stayed = match &*cell.borrow() {
            LibraryValue::FilterPageBuilder(s) if id == ids::FILTERPAGEBUILDER_PAGECAPTION_1 => {
                s.caption_kept && args.is_empty()
            }
            LibraryValue::FilterPageBuilder(s) => s.emptied,
            _ => false,
        };
        if reads_what_stayed {
            assume(Assumption::FilterPageHandlerRecordRef);
        }
        // The calls that fail answer `fallback` when their result is used and raise otherwise
        // (corpus:"Test Filter Page Builder": the trappable-return convention, header item 4).
        let fail = |message: String, fallback: Value| {
            if ret_used {
                Ok(fallback)
            } else {
                Err(arg_error(message))
            }
        };
        match id {
            ids::FILTERPAGEBUILDER_COUNT_1 => Ok(Value::Integer(state_of(&cell)?.controls.len() as i32)),
            ids::FILTERPAGEBUILDER_NAME_1 => {
                let Some(Value::Integer(i)) = args.first() else {
                    return unsupported("FilterPageBuilder.Name without an integer index");
                };
                let s = state_of(&cell)?;
                let n = s.controls.len() as i32;
                // :FilterPageBuilder_Name_IndexZero_Throws, :Name_IndexPastEnd_Throws
                match usize::try_from(i - 1).ok().and_then(|k| s.controls.get(k)) {
                    Some(c) => Ok(Value::Text(c.name.clone().into())),
                    None => Err(al_error(format!(
                        "The filter control index value {i} is out of range. The value must be greater than or equal to 1 and less than or equal to {n}."
                    ))),
                }
            }
            ids::FILTERPAGEBUILDER_PAGECAPTION_1 => match args.first() {
                Some(v) => {
                    // The empty caption reads as the default again (corpus:"LT PlT FilterPageBuilder"/PageCaption_SetAndRead `empty`).
                    let caption = text(std::slice::from_ref(v), 0)?;
                    let mut state = state_of(&cell)?;
                    state.caption = (!caption.is_empty()).then_some(caption);
                    state.caption_kept = false;
                    Ok(Value::Null)
                }
                None => Ok(Value::Text(
                    state_of(&cell)?
                        .caption
                        .clone()
                        .unwrap_or_else(|| DEFAULT_CAPTION.to_string())
                        .into(),
                )),
            },
            ids::FILTERPAGEBUILDER_ADDTABLE_1
            | ids::FILTERPAGEBUILDER_ADDRECORD_1
            | ids::FILTERPAGEBUILDER_ADDRECORDREF_1 => {
                let name = text(args, 0)?;
                let mut caller = None;
                let (table, record) = match id {
                    ids::FILTERPAGEBUILDER_ADDTABLE_1 => {
                        let Some(Value::Integer(no)) = args.get(1) else {
                            return unsupported("FilterPageBuilder.AddTable without an integer table id");
                        };
                        if *no < 1 {
                            // :FilterPageBuilder_AddTable_ZeroTableId_Throws
                            return fail(
                                "The filter page table ID must be a positive number greater than zero.".into(),
                                Value::Text(String::new().into()),
                            );
                        }
                        let Some(table) = self.table_object(i64::from(*no)) else {
                            // The missing-object error (corpus:"LT PlT FilterPageBuilder"/AddTable_Errors
                            // AddTable_Errors, the caller scrubbed).
                            return Err(self.missing_object("Table", i64::from(*no)));
                        };
                        let Value::Record(rec) = self.default_value(&RtType::Record(table as u32, false)) else {
                            return unsupported("a record buffer for FilterPageBuilder.AddTable");
                        };
                        (table as u32, rec)
                    }
                    ids::FILTERPAGEBUILDER_ADDRECORD_1 => match args.get(1) {
                        Some(Value::Record(r)) => {
                            self.by_value_view_handed(r, || "FilterPageBuilder.AddRecord of a record".into())?;
                            let view = Rc::new(RefCell::new(r.borrow().clone()));
                            view.borrow_mut().crm_opened.into_new_record();
                            (r.borrow().table, view)
                        }
                        other => return unsupported(format!("FilterPageBuilder.AddRecord with {}", other.describe())),
                    },
                    _ => match args.get(1) {
                        Some(Value::Library(_, l)) => match &*l.borrow() {
                            // The builder keeps the RecordRef's own buffer: a filter set on the RecordRef afterwards shows in the
                            // builder's view, where AddRecord copies a Record (corpus:"W3 FilterPage Probe":
                            // AddRecord_CopiesTheFiltersOfTheRecord, BC 27.5 and 29.0).
                            LibraryValue::RecordRef(r) => {
                                self.variant_refs.filter_page_left_read(l);
                                self.by_value_view_handed(r, || {
                                    "FilterPageBuilder.AddRecordRef of a RecordRef".into()
                                })?;
                                caller = Some(l.clone());
                                (r.borrow().table, r.clone())
                            }
                            other => {
                                return unsupported(format!(
                                    "FilterPageBuilder.AddRecordRef with a RecordRef that is not open ({other})",
                                    other = other.describe()
                                ));
                            }
                        },
                        other => {
                            return unsupported(format!("FilterPageBuilder.AddRecordRef with {}", other.describe()));
                        }
                    },
                };
                let same_name = self.filter_control(&cell, &name)?;
                match same_name.as_ref().map(held_record) {
                    // :AddTable_SameNameSameTable_IsIdempotent. After a move the table is the one the handler left
                    // (A_Fewer_AddTableA, A_Fewer_AddTableB), and a control that is not open has none (R_Closed_AddTable).
                    Some(Some(r)) if r.borrow().table == table => Ok(Value::Text(name.into())),
                    // :AddTable_SameNameDifferentTable_Throws pins only that the text names the
                    // control; the rest of the sentence is docs/probes-needed.md.
                    Some(_) => fail(
                        format!("A table that has the name {name} already exists with a different ID."),
                        Value::Text(String::new().into()),
                    ),
                    None => {
                        state_of(&cell)?
                            .controls
                            .push(FilterControl::new(name.clone(), table, record, caller));
                        Ok(Value::Text(name.into()))
                    }
                }
            }
            // AddFieldNo: the field by its number, as AddField with that field (corpus:"LT PlT FilterPageBuilder"/AddFieldNo_Variants
            // AddFieldNo_Variants: without a filter, with a filter, the view after). An unknown control or field number
            // is not pinned.
            ids::FILTERPAGEBUILDER_ADDFIELDNO_1 => {
                let name = text(args, 0)?;
                let Some(control) = self.filter_control(&cell, &name)? else {
                    return unsupported("FilterPageBuilder.AddFieldNo of an unknown control (not pinned)");
                };
                let Some(Value::Integer(no)) = args.get(1) else {
                    return unsupported(format!("FilterPageBuilder.AddFieldNo with {}", args.get(1).describe()));
                };
                self.add_filter_page_field(&control, i64::from(*no), args.get(2))
            }
            ids::FILTERPAGEBUILDER_ADDFIELD_1 | ids::FILTERPAGEBUILDER_ADDFIELD_2 => {
                let name = text(args, 0)?;
                let Some(control) = self.filter_control(&cell, &name)? else {
                    // The unknown-name answer is pinned for a used result only
                    // (:AddField_UnknownControl_ReturnsFalse).
                    return fail(
                        format!("Filter control {name} is not defined in the FilterPageBuilder variable."),
                        Value::Boolean(false),
                    );
                };
                // `Rec."Field"` comes as the record and the field's position (the lowering of AddField); a FieldRef as itself.
                let (of, pos, filter_at) = match args.get(1) {
                    Some(Value::Record(r)) => {
                        let Some(Value::Integer(pos)) = args.get(2) else {
                            return unsupported(format!("FilterPageBuilder.AddField with {}", args.get(2).describe()));
                        };
                        (r.clone(), *pos as usize, 3)
                    }
                    Some(Value::Library(_, l)) => match &*l.borrow() {
                        LibraryValue::FieldRef(r, pos) => (r.clone(), *pos, 2),
                        other => return unsupported(format!("FilterPageBuilder.AddField with {}", other.describe())),
                    },
                    other => return unsupported(format!("FilterPageBuilder.AddField with {}", other.describe())),
                };
                // After a move the fields of both tables are taken, by their number (A_More_AddFieldOfA4, A_More_AddFieldOfB).
                let held = held_record(&control).map(|r| r.borrow().table);
                if ![Some(control.table), held].contains(&Some(of.borrow().table)) {
                    return unsupported("FilterPageBuilder.AddField with a field of another table");
                }
                let no = i64::from(self.table(&of)?.fields[pos].id);
                self.add_filter_page_field(&control, no, args.get(filter_at))
            }
            ids::FILTERPAGEBUILDER_GETVIEW_1 => {
                let name = text(args, 0)?;
                let use_names = match args.get(1) {
                    Some(v) => ops::truthy(v)?,
                    None => true,
                };
                match self.filter_control(&cell, &name)? {
                    // :GetView_UnknownControl_ReturnsEmpty
                    None => Ok(Value::Text(String::new().into())),
                    Some(c) => {
                        // A handler that closed or cleared its RecordRef (corpus PR 2773, codeunit "PAG FPH RecordRef
                        // Tests"/Table_CloseOnly_Yes_GetViewRaises).
                        let record = open_record(&c)?;
                        let t = self.table(&record)?;
                        // :GetView_CaptionsFlag_RendersAnOptionFilterDifferently
                        // The view starts with `VERSION(1) ` like a Record's (corpus:"W3 FilterPage Probe":
                        // AddRecord_CopiesTheFiltersOfTheRecord, BC 27.5 and 29.0).
                        // Without names the view takes the numeric form of a record's: `Field1=1(1..3)`, `ORDER(1)`
                        // (corpus:"LT PlT FilterPageBuilder"/GetSetView_RoundTrip, corpus:"LT PlT FilterPageBuilder"/AddRecord_WithFilters
                        // AddRecord_WithFilters; corpus:"LT AZ Handler Tests"/FilterPageBuilder_NoHandler).
                        self.get_view(&record, &t, use_names).map(|v| Value::Text(v.into()))
                    }
                }
            }
            ids::FILTERPAGEBUILDER_SETVIEW_1 => {
                let name = text(args, 0)?;
                let view = text(args, 1)?;
                let Some(control) = self.filter_control(&cell, &name)? else {
                    // :SetView_UnknownControl_Throws names the control; the rest is
                    // docs/probes-needed.md. :SetView_ReturnCaptured_UnknownControl_ReturnsFalse
                    return fail(
                        format!("Filter control {name} is not defined in the FilterPageBuilder variable."),
                        Value::Boolean(false),
                    );
                };
                if view.is_empty() {
                    // :SetView_EmptyView_ReturnsFalse pins the used result only.
                    return fail("The filter page view cannot be empty.".into(), Value::Boolean(false));
                }
                let record = open_record(&control)?;
                let t = self.table(&record)?;
                self.set_view(&record, &t, &view)?;
                // No cell measures `@` alone or `<>@` alone on a Code field in a filter page's view (al-builtins `filter_at_sign`).
                let named = al_builtins::filter::code_at_sign_alone_named(&record.borrow().filters);
                if let Some(named) = named {
                    return unsupported(format!(
                        "FilterPageBuilder.SetView with {named} on a Code field (not measured)"
                    ));
                }
                Ok(Value::Boolean(true))
            }
            ids::FILTERPAGEBUILDER_RUNMODAL_1 => {
                let state = state_of(&cell)?.clone();
                match state.controls.as_slice() {
                    [control] => self.run_filter_control(&cell, control, ret_used).map(Value::Boolean),
                    // Without a control the answer is false, and no handler runs or is needed: never filled, after `Clear`, after
                    // `FPB := FPB` (S_*, W_Self_* of the assumption `filter-page-handler-record-ref`).
                    [] => {
                        assume(Assumption::FilterPageHandlerRecordRef);
                        Ok(Value::Boolean(false))
                    }
                    // Every pin runs a builder of one table (see `ui_filter_page`); what a handler gets for several is not
                    // pinned.
                    controls => unsupported(format!(
                        "FilterPageBuilder.RunModal of a builder with {} filter controls (only one is pinned)",
                        controls.len()
                    )),
                }
            }
            _ => unsupported(format!("FilterPageBuilder.{}", id.method())),
        }
    }

    /// AddField and AddFieldNo: the filter goes on the field with the number `no` of the table the control is on. A number
    /// that table lacks raises after a move (A_Fewer_AddFieldNo4, A_Fewer_AddFieldOfA4); before one it is not pinned.
    fn add_filter_page_field(
        &mut self,
        control: &FilterControl,
        no: i64,
        filter: Option<&Value>,
    ) -> Result<Value, Signal> {
        // A control that is not open raises only when there is a filter to set (R_Closed_AddFieldNo, R_Closed_AddField,
        // R_Closed_AddFieldNoNoFilter).
        let record = match held_record(control) {
            None if filter.is_none() => return Ok(Value::Boolean(true)),
            _ => open_record(control)?,
        };
        let t = self.table(&record)?;
        let Some(pos) = t.fields.iter().position(|f| i64::from(f.id) == no) else {
            if record.borrow().table != control.table {
                return Err(self.field_not_found(&t, &no.to_string()));
            }
            return unsupported(format!(
                "FilterPageBuilder.AddFieldNo of field {no}, which the table lacks (not pinned)"
            ));
        };
        let Some(filter) = filter else {
            return Ok(Value::Boolean(true));
        };
        let filter = text(std::slice::from_ref(filter), 0)?;
        let expr = self
            .parse_filter_text(&filter, &t.fields[pos].ty)
            .map_err(|e| Signal::unsupported(format!("FilterPageBuilder.AddField: {e}")))?;
        let mut r = record.borrow_mut();
        let group = r.filter_group;
        r.filters.retain(|f| !(f.field == pos && f.group == group));
        r.filters.push(FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: pos,
            expr,
            group,
        });
        Ok(Value::Boolean(true))
    }

    fn filter_control(&self, cell: &Lib, name: &str) -> Result<Option<FilterControl>, Signal> {
        Ok(state_of(cell)?.controls.iter().find(|c| c.name == name).cloned())
    }

    /// `RunModal` of a builder's one control: the handler gets the control's RecordRef by var, and the control keeps what
    /// the handler leaves in it, another record or table included, or nothing after `Close` or `Clear`, whatever the
    /// handler answers and also when it raises. With `AddRecordRef` that is the caller's RecordRef (assumption
    /// `filter-page-handler-record-ref`, which lists the probes).
    ///
    /// Once a run of the variable answered true, a control that is not open answers false without a handler, and an open one
    /// starts again as it was added ([`Self::restart_filter_control`]).
    fn run_filter_control(&mut self, cell: &Lib, control: &FilterControl, ret_used: bool) -> Result<bool, Signal> {
        if !self.has_ui_handler(crate::ui::UiKind::FilterPage) {
            self.ui_filter_page(Value::Null)?;
            if ret_used && state_of(cell)?.answered {
                self.leave_not_open_error(control);
            }
            return Ok(false);
        }
        let answered = state_of(cell)?.answered;
        let record = held_record(control);
        let not_open = || Value::Library(LibraryKind::RecordRef, Rc::new(RefCell::new(LibraryValue::Empty)));
        let handed = match &record {
            Some(r) => {
                if answered {
                    self.restart_filter_control(control, r)?;
                }
                // A copy whose own run closed its RecordRef (V_CopyRunsClose_*, V_CopyRunsClear_*): the run still starts the
                // shared record again (W_Third_Answered_Table, W_Back_Answered_Table).
                if control.handle_closed {
                    not_open()
                } else {
                    // The caller's RecordRef is the handler's while it still is on the control's record.
                    // A copy gets a RecordRef of its own: closing it leaves the caller's open (V_CopyRunsClose_RecRef).
                    match control.caller.as_ref().filter(|c| !control.copied && is_on(c, r)) {
                        Some(c) => Value::Library(LibraryKind::RecordRef, c.clone()),
                        None => crate::refs::record_ref_shared(r),
                    }
                }
            }
            None if answered => return Ok(false),
            // The caller's RecordRef that a handler left not open is still the control's (W_CallerOpens_RecRef).
            None => match control.caller.as_ref().filter(|_| !control.copied) {
                Some(c) => Value::Library(LibraryKind::RecordRef, c.clone()),
                None => not_open(),
            },
        };
        let Value::Library(_, given) = &handed else {
            return unsupported("a RecordRef for a [FilterPageHandler]");
        };
        let given = given.clone();
        self.error_finals = None;
        self.variant_refs.note_filter_page_record(record.as_ref(), Some(&given));
        let dispatched = self.ui_filter_page(handed);
        self.variant_refs.note_filter_page_record(None, None);
        let (outcome, left) = match dispatched {
            Ok(None) => return Ok(false),
            Ok(Some((answer, left))) => (Ok(answer), left),
            // The handler's variables as they were when it raised (H_Table_MoveChild, H_Table_Close).
            Err(Signal::Error(e)) => match self.error_finals.take().and_then(|f| f.into_iter().next()) {
                Some(left) => (Err(e), Some(left)),
                None => return Err(Signal::Error(e)),
            },
            Err(other) => return Err(other),
        };
        let Some(Value::Library(_, left)) = left else {
            return unsupported("a [FilterPageHandler] without its RecordRef");
        };
        self.keep_what_the_handler_left(cell, control, &given, &left)?;
        match outcome {
            Ok(answer) => {
                state_of(cell)?.answered |= answer;
                Ok(answer)
            }
            // The error is the last error and what the handler wrote stays (H_Direct_Result, H_Direct_Statement,
            // R_RaiseInsertResult).
            Err(e) if ret_used => {
                assume(Assumption::FilterPageHandlerRecordRef);
                self.set_last_error_of_builtin(*e);
                Ok(false)
            }
            Err(e) => Err(Signal::Error(e)),
        }
    }

    /// Without a handler, after a run that answered true: a control that is not open leaves "The record is not open." as the
    /// last error, not that of the missing handler (assumption `filter-page-handler-record-ref`, "PAG FPH Cells S"/S_Closed_*).
    fn leave_not_open_error(&mut self, control: &FilterControl) {
        if held_record(control).is_some() {
            return;
        }
        assume(Assumption::FilterPageHandlerRecordRef);
        if let Signal::Error(e) = crate::unopened_refs::record_not_open() {
            self.set_last_error_of_builtin(*e);
        }
    }

    /// The control of the builder in `cell` keeps the RecordRef `left` of a handler that was given `given`. A move to another
    /// record reaches the copies of the builder; a closed control, and one a later handler opened again, is this builder's
    /// alone (R_CopyRunsMove_*, R_CopyRunsClose_*, R_CopyBefore_CloseThenOpen_*).
    fn keep_what_the_handler_left(
        &mut self,
        cell: &Lib,
        control: &FilterControl,
        given: &Lib,
        left: &Lib,
    ) -> Result<(), Signal> {
        let after = match &*left.borrow() {
            LibraryValue::RecordRef(r) => Some(r.clone()),
            _ => None,
        };
        if let Some(c) = control.caller.as_ref() {
            if control.copied && control.held.is_none() && after.is_some() {
                return unsupported(
                    "a [FilterPageHandler] that opens the closed RecordRef of a copied builder with AddRecordRef (not measured)",
                );
            }
            if Rc::ptr_eq(c, given) && !Rc::ptr_eq(c, left) {
                let value = match &*left.borrow() {
                    LibraryValue::RecordRef(r) => LibraryValue::RecordRef(r.clone()),
                    LibraryValue::ClosedRecordRef(by) => LibraryValue::ClosedRecordRef(*by),
                    _ => LibraryValue::Empty,
                };
                *c.borrow_mut() = value;
            }
            // What the handler left there: another record than the control's, or not open.
            let was = control.held.as_ref().map(|h| h.borrow().record.clone());
            if !control.copied && !matches!((&was, &after), (Some(a), Some(b)) if Rc::ptr_eq(a, b)) {
                self.variant_refs.note_filter_page_left(c);
            }
        }
        let mut handle_closed = control.handle_closed;
        let held = match (after, &control.held) {
            (Some(_), _) if control.handle_closed => {
                return unsupported(
                    "a [FilterPageHandler] that opens the closed RecordRef of a copied builder (not served)",
                );
            }
            (Some(after), Some(held)) if control.copied && control.caller.is_some() => {
                if !Rc::ptr_eq(&held.borrow().record, &after) {
                    return unsupported(
                        "a [FilterPageHandler] that moves the RecordRef of a copied builder with AddRecordRef (not served)",
                    );
                }
                Some(held.clone())
            }
            // The copy's own handle is closed, its control stays open (V_CopyRunsClose_*, V_CopyRunsClear_*).
            (None, Some(held)) if control.copied => {
                handle_closed = true;
                held.borrow_mut().assumed = true;
                Some(held.clone())
            }
            (Some(after), Some(held)) => {
                if !Rc::ptr_eq(&held.borrow().record, &after) {
                    *held.borrow_mut() = HeldRecord {
                        record: after,
                        assumed: true,
                    };
                }
                Some(held.clone())
            }
            (Some(after), None) => HeldRecord::shared(after, true),
            (None, _) => None,
        };
        // A moved or closed control marks the run that made it so as every later reader.
        let kept = FilterControl {
            held,
            handle_closed,
            ..control.clone()
        };
        held_record(&kept);
        if let Some(c) = state_of(cell)?.controls.iter_mut().find(|c| c.name == control.name) {
            *c = kept;
        }
        Ok(())
    }

    /// A run after an answer of true starts with `SetView` of the view the control was added with, field names included, on the
    /// record the control is on now: the current filter group of that record, fields matched by name after a move to another
    /// table, and no change of direction from a view without an ORDER. BC writes it into the record the control shares, so the
    /// caller's RecordRef shows it (B_Set7_Untouched, C_SameFieldBetween, D_Table_OtherView, A_Fewer_NoCall,
    /// A_CodeId_Restart, Z_Record_IdSecond, R_RecRef_Group2AtRun, R_MoveRowDesc_*, R_Record_SortedAtAdd*).
    fn restart_filter_control(&mut self, control: &FilterControl, record: &Rec) -> Result<(), Signal> {
        let of = self.table(&control.added)?;
        let added = self.get_view(&control.added, &of, true)?;
        let on = self.table(record)?;
        if self.get_view(record, &on, true)? == added {
            return Ok(());
        }
        if let Some(held) = &control.held {
            held.borrow_mut().assumed = true;
        }
        const ID: Assumption = Assumption::FilterPageHandlerRecordRef;
        assume(ID);
        let order = |r: &RecordState| (r.key, r.ascending);
        let (sorted, filters, ends) = {
            let r = record.borrow();
            let ends = !r.view_assumptions.contains(&ID) || r.filters.restart_noted();
            (order(&r), r.filters.clone(), ends)
        };
        self.set_view(record, &on, &added)?;
        // The caller's RecordRef is on this record: a later test that reads its view carries the mark (`ref_reads_view`), until
        // AL code has written each filter this changed (`ref_wrote_filter`).
        let mut r = record.borrow_mut();
        let ends = ends && order(&r) == sorted;
        r.filters.note_restart(&filters, ends);
        r.view_assumptions.insert(ID);
        Ok(())
    }
}

impl Session {
    /// `method` of a RecordRef, FieldRef or KeyRef (`kind`) runs on `rec`: a read of a record that a handler left the caller's
    /// RecordRef on carries the mark (`filter_page_moved_read`), and so does a read of the view that
    /// [`Session::restart_filter_control`] wrote. `Reset` gives the record a view of its own, `SetView` only the current filter
    /// group; a FieldRef's `SetRange` and `SetFilter` only write.
    pub(crate) fn ref_reads_view(&self, kind: &str, method: &str, rec: &Rec) {
        const ID: Assumption = Assumption::FilterPageHandlerRecordRef;
        self.variant_refs.filter_page_moved_read(rec);
        if !rec.borrow().view_assumptions.contains(&ID) {
            return;
        }
        match (kind, method) {
            ("RecordRef", "Reset") => {
                rec.borrow_mut().view_assumptions.remove(&ID);
            }
            ("RecordRef", "SetView") | ("FieldRef", "SetRange" | "SetFilter") | ("KeyRef", _) => {}
            _ if crate::records::ref_reads_no_view(kind, method) => {}
            _ => assume(ID),
        }
    }
}

/// `SetRange` or `SetFilter` of a FieldRef wrote the filter of field `pos` of `rec`: the mark of [`ref_reads_view`] ends when the
/// view holds no other filter that [`Session::restart_filter_control`] changed.
pub(crate) fn ref_wrote_filter(rec: &Rec, pos: usize) {
    let mut r = rec.borrow_mut();
    let group = r.filter_group;
    if r.filters.rewritten(pos, group) {
        r.view_assumptions.remove(&Assumption::FilterPageHandlerRecordRef);
    }
}

/// The record of a control, `None` after a handler left its RecordRef not open. With `AddRecordRef` such a control follows the
/// caller's RecordRef once that is open again (W_CallerOpens_RecRef, W_CallerReopened_RecRef). Every reader comes through here, so a state
/// only the assumption gives marks each test that reads it, also a later one of the same builder (G_MoveChild_2).
fn held_record(control: &FilterControl) -> Option<Rec> {
    let held = control.held.as_ref().map(|h| h.borrow());
    if held.as_ref().is_none_or(|h| h.assumed) {
        assume(Assumption::FilterPageHandlerRecordRef);
    }
    if let Some(held) = held {
        return Some(held.record.clone());
    }
    match &*control.caller.as_ref().filter(|_| !control.copied)?.borrow() {
        LibraryValue::RecordRef(r) => Some(r.clone()),
        _ => None,
    }
}

/// [`held_record`] for a call that needs it open: the error of a control that is not (corpus PR 2773, codeunit
/// "PAG FPH RecordRef Tests"/Table_CloseOnly_Yes_GetViewRaises; R_Closed_AddFieldNo, R_Closed_AddField, R_Closed_SetView).
fn open_record(control: &FilterControl) -> Result<Rec, Signal> {
    held_record(control).ok_or_else(crate::unopened_refs::record_not_open)
}

fn is_on(var: &Lib, record: &Rec) -> bool {
    matches!(&*var.borrow(), LibraryValue::RecordRef(r) if Rc::ptr_eq(r, record))
}
