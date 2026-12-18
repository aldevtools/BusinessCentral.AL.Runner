//! `FilterPageBuilder`: an ordered, keyed set of filter controls, each holding a record buffer.
//! Everything up to `RunModal` is an object-graph operation (corpus
//! corpus:"Test Filter Page Builder"); `RunModal` goes to a bound `[FilterPageHandler]`
//! (`Session::ui_filter_page`).
//!
//! Entry points: `filter_page_builder_op`.

use crate::Session;
use crate::records::Rec;
use al_builtins::builtin_id::ids;
use al_builtins::describe::Describe;
use al_builtins::filter::FieldFilter;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{FilterControl, FilterPageState, LibraryValue, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Lib = Rc<RefCell<LibraryValue>>;

/// A filter page builder that takes the buffer of a shared xRec (assumption `xrec-var-param-alias`) other than through
/// `AddRecord` (corpus PR 2360 `Fpb` and `FpbNamed`) while the buffer holds a value that main answers differently
/// (`SharedXrecWatch::handle_differs`): `AddRecordRef` and `AddField` are not measured there, so they refuse. With no such
/// value the buffer is what main's copy holds and main's answer stands.
fn refuse_shared_xrec(r: &Rec, what: &str) -> Result<(), Signal> {
    let rs = r.borrow();
    if rs.alias_watch.handle_differs(&rs) {
        return unsupported(format!(
            "{what} of the xRec a procedure on Rec shares with its trigger, after a write by name (not measured)"
        ));
    }
    Ok(())
}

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

/// A copy of a builder for `:=`: the control collection is copied, the record behind each control
/// is shared (corpus pages/filterpagebuilder/TestFilterPageBuilder.al:FilterPageBuilder_Assignment_*).
pub(crate) fn copy_for_assignment(cell: &Lib) -> Lib {
    let copy = match &*cell.borrow() {
        LibraryValue::FilterPageBuilder(s) => LibraryValue::FilterPageBuilder(s.clone()),
        _ => LibraryValue::Empty,
    };
    Rc::new(RefCell::new(copy))
}

impl Session {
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
                    state_of(&cell)?.caption = (!caption.is_empty()).then_some(caption);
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
                            let copy = Rc::new(RefCell::new(r.borrow().clone()));
                            copy.borrow_mut().alias_watch = r.borrow().alias_copied();
                            (r.borrow().table, copy)
                        }
                        other => return unsupported(format!("FilterPageBuilder.AddRecord with {}", other.describe())),
                    },
                    _ => match args.get(1) {
                        Some(Value::Library(_, l)) => match &*l.borrow() {
                            // The builder keeps the RecordRef's own buffer: a filter set on the RecordRef afterwards shows in the
                            // builder's view, where AddRecord copies a Record (corpus:"W3 FilterPage Probe":
                            // AddRecord_CopiesTheFiltersOfTheRecord, BC 27.5 and 29.0).
                            LibraryValue::RecordRef(r) => {
                                refuse_shared_xrec(r, "FilterPageBuilder.AddRecordRef")?;
                                self.by_value_view_handed(r, || {
                                    "FilterPageBuilder.AddRecordRef of a RecordRef".into()
                                })?;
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
                let mut s = state_of(&cell)?;
                match s.controls.iter().find(|c| c.name == name) {
                    // :AddTable_SameNameSameTable_IsIdempotent
                    Some(c) if c.table == table => Ok(Value::Text(name.into())),
                    // :AddTable_SameNameDifferentTable_Throws pins only that the text names the
                    // control; the rest of the sentence is docs/probes-needed.md.
                    Some(_) => {
                        drop(s);
                        fail(
                            format!("A table that has the name {name} already exists with a different ID."),
                            Value::Text(String::new().into()),
                        )
                    }
                    None => {
                        s.controls.push(FilterControl {
                            name: name.clone(),
                            table,
                            record,
                        });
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
                let t = self.table(&control.record)?;
                let Some(pos) = t.fields.iter().position(|f| i64::from(f.id) == i64::from(*no)) else {
                    return unsupported(format!(
                        "FilterPageBuilder.AddFieldNo of field {no}, which the table lacks (not pinned)"
                    ));
                };
                if let Some(filter) = args.get(2) {
                    let filter = text(std::slice::from_ref(filter), 0)?;
                    self.add_filter_page_field_filter(&control, pos, &filter)?;
                }
                Ok(Value::Boolean(true))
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
                let (pos, filter_at) = match args.get(1) {
                    Some(Value::Record(r)) => {
                        let Some(Value::Integer(pos)) = args.get(2) else {
                            return unsupported(format!("FilterPageBuilder.AddField with {}", args.get(2).describe()));
                        };
                        if r.borrow().table != control.table {
                            return unsupported("FilterPageBuilder.AddField with a field of another table");
                        }
                        refuse_shared_xrec(r, "FilterPageBuilder.AddField")?;
                        (*pos as usize, 3)
                    }
                    Some(Value::Library(_, l)) => match &*l.borrow() {
                        LibraryValue::FieldRef(r, pos) if r.borrow().table == control.table => {
                            refuse_shared_xrec(r, "FilterPageBuilder.AddField")?;
                            (*pos, 2)
                        }
                        LibraryValue::FieldRef(..) => {
                            return unsupported("FilterPageBuilder.AddField with a field of another table");
                        }
                        other => return unsupported(format!("FilterPageBuilder.AddField with {}", other.describe())),
                    },
                    other => return unsupported(format!("FilterPageBuilder.AddField with {}", other.describe())),
                };
                if let Some(filter) = args.get(filter_at) {
                    let filter = text(std::slice::from_ref(filter), 0)?;
                    self.add_filter_page_field_filter(&control, pos, &filter)?;
                }
                Ok(Value::Boolean(true))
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
                        let t = self.table(&c.record)?;
                        // :GetView_CaptionsFlag_RendersAnOptionFilterDifferently
                        // The view starts with `VERSION(1) ` like a Record's (corpus:"W3 FilterPage Probe":
                        // AddRecord_CopiesTheFiltersOfTheRecord, BC 27.5 and 29.0).
                        // Without names the view takes the numeric form of a record's: `Field1=1(1..3)`, `ORDER(1)`
                        // (corpus:"LT PlT FilterPageBuilder"/GetSetView_RoundTrip, corpus:"LT PlT FilterPageBuilder"/AddRecord_WithFilters
                        // AddRecord_WithFilters; corpus:"LT AZ Handler Tests"/FilterPageBuilder_NoHandler).
                        self.get_view_with(&c.record, &t, use_names, !use_names, true)
                            .map(|v| Value::Text(format!("VERSION(1) {v}").into()))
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
                let t = self.table(&control.record)?;
                self.set_view(&control.record, &t, &view)?;
                // No cell measures `@` alone or `<>@` alone on a Code field in a filter page's view (al-builtins `filter_at_sign`).
                let named = al_builtins::filter::code_at_sign_alone_named(&control.record.borrow().filters);
                if let Some(named) = named {
                    return unsupported(format!(
                        "FilterPageBuilder.SetView with {named} on a Code field (not measured)"
                    ));
                }
                Ok(Value::Boolean(true))
            }
            ids::FILTERPAGEBUILDER_RUNMODAL_1 => {
                let controls = state_of(&cell)?.controls.clone();
                // Every pin runs a builder of one table (see `ui_filter_page`); what a handler gets for several is not pinned.
                let [control] = controls.as_slice() else {
                    return unsupported(format!(
                        "FilterPageBuilder.RunModal of a builder with {} filter controls (only one is pinned)",
                        controls.len()
                    ));
                };
                self.ui_filter_page(&control.record).map(Value::Boolean)
            }
            _ => unsupported(format!("FilterPageBuilder.{}", id.method())),
        }
    }

    /// The filter AddField or AddFieldNo sets on the control's field at `pos`.
    fn add_filter_page_field_filter(
        &mut self,
        control: &FilterControl,
        pos: usize,
        filter: &str,
    ) -> Result<(), Signal> {
        let t = self.table(&control.record)?;
        let ty = t.fields[pos].ty.clone();
        let expr = self
            .parse_filter_text(filter, &ty)
            .map_err(|e| Signal::unsupported(format!("FilterPageBuilder.AddField: {e}")))?;
        let mut r = control.record.borrow_mut();
        let group = r.filter_group;
        r.filters.retain(|f| !(f.field == pos && f.group == group));
        r.filters.push(FieldFilter {
            typed_equal_ends: false,
            lang: al_builtins::filter::filter_language(),
            field: pos,
            expr,
            group,
        });
        Ok(())
    }

    fn filter_control(&self, cell: &Lib, name: &str) -> Result<Option<FilterControl>, Signal> {
        Ok(state_of(cell)?.controls.iter().find(|c| c.name == name).cloned())
    }
}
