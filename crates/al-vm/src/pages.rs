//! The test client for pages (ADR-012): the part of BC's test framework that
//! opens a page, moves on its rows, reads and writes its controls and closes
//! it again. The page itself runs as ordinary AL (triggers, procedures,
//! property routines) on an `Instance` in this session.
//!
//! Every rule below cites the corpus test that pins it; behaviour no test
//! pins raises `Signal::Unsupported`.
//!
//! The page test client (ADR-012): shared helpers, page triggers and events, the handle to a control.
//! The rest is split by topic into `pages/`.

use crate::{Engine, Session, UiKind};
use al_builtins::describe::Describe;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::pagefmt::{self, Blank, ControlFormat};
use al_builtins::value::{RecordState, RtType, Value};
use al_data::Store as _;
use al_ir as ir;
use rust_decimal::prelude::ToPrimitive;
use state::row_block::{LoadRows, exceeds_a_load, fills_a_load, is_a_load, load_size, step_back_fills_a_load};
use std::cell::RefCell;
use std::rc::Rc;
use std::sync::Arc;

type St = Rc<RefCell<PageState>>;
type Rec = Rc<RefCell<RecordState>>;

/// corpus testpage/lifecycle/TestPageTeardown.al:227, testpage/lifecycle/TestPageClosingActions.al:338
const NOT_OPEN: &str = "The TestPage is not open.";
/// corpus testpage/lifecycle/TestPageClosingActions.al:339
const ALREADY_OPEN: &str = "The TestPage is already open.";

enum Left {
    Go,
    Stay,
}

fn error(message: impl Into<String>) -> Signal {
    Signal::Error(Box::new(AlError {
        message: message.into(),
        code: String::new(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// Whether `name` (a page's name or id as a table property writes it) is a page of a dependency app
/// that was not compiled.
fn names_uncompiled_page(engine: &Engine, name: &str) -> bool {
    engine.program.objects.heads().iter().any(|o| {
        o.is_shell_of(al_ir::ObjKind::Page)
            && (o.name.eq_ignore_ascii_case(name) || o.id.is_some_and(|i| i.to_string() == name))
    })
}

/// The TestPage has no row for the step: `The row does not exist on the TestPage.` (TestRowNotFound).
fn row_not_found() -> Signal {
    error_code("The row does not exist on the TestPage.", "TestRowNotFound")
}

fn error_code(message: impl Into<String>, code: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message: message.into(),
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The id a TestPage error names a control by: FNV-1a over the UTF-16 text of the declaring
/// object's id followed by the control name, read as a signed 32-bit number and made positive.
/// It reproduces every id the corpus pins: part `Hidden` of page 60344 (1318487454), `Name` of
/// page 329 (301776846), `User Defined` of page 5361 (104384132) and the extension control
/// `Ignore Status on Service Docs.` of page extension 6478 (1790009997).
pub(crate) fn control_id(object_id: u32, name: &str) -> i64 {
    request::action_id(object_id, name)
}

/// A host move whose parts are reading again (`Session::host_move_running`, set in `pageops.rs`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct HostMove {
    pub(crate) method: al_builtins::page_op::PageMethod,
    /// The move stayed on the row and its parts read again through `sync_parts_stayed` (a GoToKey or GoToRecord to the row the
    /// host stands on). False for every other move, a GoToRecord the `pageops.rs` last branch syncs included.
    pub(crate) stayed: bool,
    /// The host passes this row on its way to the row a GoToRecord finds (`walk_parts.rs`).
    pub(crate) passing: bool,
}

impl HostMove {
    /// A move whose parts read again outside `sync_parts_stayed`.
    pub(crate) fn moved(method: al_builtins::page_op::PageMethod) -> Self {
        HostMove {
            method,
            stayed: false,
            passing: false,
        }
    }

    /// A GoToKey or GoToRecord that stayed on the row; its parts read again through `sync_parts_stayed`.
    pub(crate) fn stayed(method: al_builtins::page_op::PageMethod) -> Self {
        HostMove {
            method,
            stayed: true,
            passing: false,
        }
    }

    /// A row a GoToRecord passes on its way to the row it finds; the parts read again there (`walk_parts.rs`).
    pub(crate) fn passing(method: al_builtins::page_op::PageMethod) -> Self {
        HostMove {
            method,
            stayed: false,
            passing: true,
        }
    }
}

pub(crate) fn page_of<'a>(engine: &'a Engine, st: &St) -> &'a ir::Page {
    let object = st.borrow().object as usize;
    engine.program.objects[object]
        .page
        .as_ref()
        .expect("a TestPage is typed by a page object")
}

/// A property of a page as the page and its extensions leave it: an extension's value wins over the base
/// page's (corpus pages/extensions/ZPageExtProps.al:629, 685-1110). Two extensions that set the
/// same property are not pinned. The value is trimmed.
fn effective_prop(engine: &Engine, object: usize, name: &str) -> Result<Option<String>, Signal> {
    let prop = |o: usize| {
        engine.program.objects[o]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case(name))
            .map(|(_, v)| v.trim().to_string())
    };
    let exts: Vec<String> = engine.program.objects[object]
        .page
        .as_ref()
        .map(|p| p.extensions.iter().filter_map(|&e| prop(e)).collect())
        .unwrap_or_default();
    match exts.len() {
        0 => Ok(prop(object)),
        1 => Ok(exts.into_iter().next()),
        _ => unsupported(format!(
            "several page extensions set {name} (which one wins is not pinned)"
        )),
    }
}

/// Whether the page says `Editable = false`, its extensions included: the one owner of that reading. On a Card, Document, List,
/// ListPlus, Worksheet, StandardDialog or NavigatePage one extension's value wins over the page's own (assumption
/// page-extension-editable-wins). Elsewhere, and when several extensions set it, the page's own value.
fn editable_says_false(engine: &Engine, object: usize) -> bool {
    use al_ir::PageType as T;
    let is_false = |v: &str| v.trim().eq_ignore_ascii_case("false");
    let own = engine.program.objects[object]
        .properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("Editable") && is_false(v));
    let effective = match effective_prop(engine, object, "Editable") {
        Ok(v) => v.is_some_and(|v| is_false(&v)),
        Err(_) => own,
    };
    let measured = matches!(
        engine.object_facts[object].page_type,
        Some(T::Card | T::Document | T::List | T::ListPlus | T::Worksheet | T::StandardDialog | T::NavigatePage)
    );
    if effective == own || !measured {
        return own;
    }
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageExtensionEditableWins);
    effective
}

/// Whether the page declares InsertAllowed or ModifyAllowed as false, extensions counted
/// (ZInsertAllowed_1 to _4, ZModifyAllowed_1 to _4 in the same file). An extension's value other than a
/// literal true or false is not pinned.
fn flag_denied(engine: &Engine, object: usize, name: &str) -> Result<bool, Signal> {
    let in_extension = engine.program.objects[object].page.as_ref().is_some_and(|p| {
        p.extensions.iter().any(|&e| {
            engine.program.objects[e]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case(name))
        })
    });
    match effective_prop(engine, object, name)?.map(|v| v.to_ascii_lowercase()) {
        None => Ok(false),
        Some(v) if v == "false" => Ok(true),
        Some(v) if v == "true" || !in_extension => Ok(false),
        Some(_) => unsupported(format!(
            "a page extension sets {name} to something other than a literal true or false (not pinned)"
        )),
    }
}

/// `'text'` → `text`; anything else as written.
pub(crate) fn unquote(s: &str) -> String {
    let t = s.trim();
    match t.strip_prefix('\'').and_then(|x| x.strip_suffix('\'')) {
        Some(inner) => inner.replace("''", "'"),
        None => t.to_string(),
    }
}

/// Whether a property value as written is one Text literal (`'..'`, with `''` for a quote inside), not an expression.
pub(crate) fn is_text_literal(s: &str) -> bool {
    let t = s.trim();
    t.len() >= 2 && t.starts_with('\'') && t.ends_with('\'') && !t[1..t.len() - 1].replace("''", "").contains('\'')
}

fn is_true(s: &str) -> bool {
    s.trim().eq_ignore_ascii_case("true")
}

/// A boolean control property as written: `true` or `false`. Anything else is an expression the compile keeps as text
/// (only Visible, Editable, Enabled and HideValue are evaluated, `al_sema::pages::dynamic_type`); reading it as false would
/// be silently wrong (corpus:"LT P119 HideValue Tests"/P119_HideValue: `HideValue = <variable>` hides the
/// value), so it is refused.
fn lit_bool(name: &str, s: &str) -> Result<bool, Signal> {
    let t = unquote(s);
    if t.eq_ignore_ascii_case("true") {
        Ok(true)
    } else if t.eq_ignore_ascii_case("false") {
        Ok(false)
    } else {
        unsupported(format!(
            "control property {name} = {}: an expression the test client does not evaluate",
            s.trim()
        ))
    }
}

pub(crate) type Handler = (usize, usize, Rc<RefCell<al_builtins::value::Instance>>);

mod action_enabled_row;
mod areas;
mod array_element_editable;
use array_element_editable::{ArrayElementEditable, NewLineEntry};
mod auto_format_writer_cell;
mod background;
mod builtin_mode_action;
mod card_action_body;
mod card_action_landing;
mod early_stored_host;
mod end_move_no_read;
mod flowfield_hidden;
pub(crate) use background::BgWorker;
mod choice_entry;
pub(crate) mod client_part_filters;
mod closed_on_no_row;
mod document_handler_error;
mod event_raise_sites;
mod filter;
mod filter_enum;
mod filter_enum_text;
mod filter_eq_text;
mod filter_link_numbers;
mod filter_new_line;
mod filter_option_ne;
mod filter_reading;
mod find_field;
mod first_last_stays;
mod first_stay_cells;
mod hand_on_cells;
mod hand_on_page_shape;
mod hand_on_route;
mod host_moves_quiet_parts;
mod line_breaks;
mod modal_close_outside_lookup;
mod modal_handler_error;
mod page_run_close;
mod request_binding;
mod typed_date_entry;
pub(crate) use page_run_close::PageRunCall;
pub(crate) mod action_tally;
mod blank_enum_rows;
mod empty_list_one_row;
mod grow_block;
mod held_above;
mod held_above_close;
mod held_above_quiet_close;
mod param_read;
mod part_close_order;
mod part_tree_typed;
mod part_unsettled;
mod part_view_host_new;
mod parts;
mod platform_close;
mod qualified_name;
mod read_backwards;
mod read_only_host_part;
mod relation_lookup;
pub(crate) mod relation_lookup_close;
mod relation_lookup_close_only;
mod relation_lookup_variable;
pub(crate) use relation_lookup_close_only::LookupCall;
mod relation_text_entry;
mod row_var_outside_call;
mod split_key_view;
mod text_control_value;
use text_control_value::TextConv;
pub(crate) mod request;
mod request_expr_params;
mod request_ext_triggers;
mod request_ok_only;
pub(crate) mod request_options;
mod request_preview_print;
mod request_query_close;
mod request_source_table;
pub(crate) use request::{ParamsCall, RequestClosed};
mod access_by_permission;
mod action_blob_change;
mod action_save;
mod actions;
mod blank_key_retyped;
mod caption_class;
mod caption_expr_list;
mod caption_relation;
mod caption_runs;
mod card_insert_xrec;
mod part_held_row;
mod part_insert_xrec;
pub(crate) use caption_runs::{CaptionDialogs, CaptionWriteGuard};
mod caption_translation;
mod clear_test_page;
mod close_save_failed;
mod close_without_row;
mod code_close_veto;
mod code_inserted_coded;
mod code_inserted_extra;
mod code_inserted_joined_beside;
mod code_inserted_joined_visible;
mod code_inserted_literal_relation;
mod code_inserted_literal_slots;
mod code_inserted_new_line;
mod code_inserted_pinned;
mod modal_close_save_error;
mod oninit_view;
mod own_area_caption;
mod triggerless_action;
pub(crate) use code_close_veto::{CodeCloseVeto, PageTrigger, TriggerKind};
mod client_arithmetic;
mod client_xor;
mod computed_hide_value;
mod controls;
mod cue_part_visible;
mod cue_value;
mod currpage_run_typed_key;
mod data_caption_get_body;
mod data_caption_get_open;
mod data_caption_kept_open;
mod data_caption_open;
mod data_caption_run;
mod delayed_blank_key_save;
mod dev_endpoint;
mod dialog_open;
mod dirty_step;
mod draft;
mod open_mode;
use open_mode::{OpenOn, OpenRoute};
mod empty_after_action;
mod empty_table_error;
mod empty_view_update;
mod report_preview_open;
use empty_view_update::EmptyViewMove;
mod blank_record;
mod blank_record_filters;
mod blank_record_held;
mod close_in_action;
mod control_as;
mod expr_set_value;
mod ext_column_visible;
mod ext_validate_part_reads;
mod factbox_part_editable;
mod failed_step_blank;
mod fn_controls;
mod format;
mod format_procedure;
mod format_type11;
mod get_field;
mod get_field_cells;
mod get_record_only_list;
mod get_record_only_walk;
mod gone_after_action;
mod gone_new_line;
mod gone_read_only_list;
mod goto_record_same_link;
mod gotokey_find;
pub(crate) mod handler_statements;
mod held_page_part;
mod host_follows;
mod inserted_rows;
mod leave_new_line;
mod list_factbox_new_line;
mod list_refresh;
mod list_view_switch;
pub(crate) mod listpart_own_caption;
mod long_view;
mod lookup_editable;
mod new_document_insert;
mod rendered_field;
mod show_mandatory;
mod stored_key_write;
use lookup_editable::LookupLock;
mod forced_close_events;
mod given_row_at_close;
pub(crate) mod key_spelling;
mod lookup_next;
mod lookup_ok_assigned;
mod lookup_refresh;
mod lookup_start;
mod lookup_trigger;
mod marked_only_action;
mod marked_refill_goto;
mod modal_after_action;
mod modal_answer;
mod modify_code_reports;
mod modify_denied;
pub(crate) mod modify_record_xrec;
mod moved_onto_deleted;
mod never_run_update;
mod new_denied_caption;
mod next_held_row_read;
mod no_source_events;
use no_source_events::NoSourceNew;
mod open;
pub(crate) use open::PageOpenDenial;
pub(crate) mod pinned_shape;
pub(crate) mod trace_boolean;
mod trapped_card_blank_part;
use trapped_card_blank_part::blank_part_host_refusal;
mod ui_caption_translate;
mod update_refresh_card;
pub(crate) mod validate_xrec;
mod validation_text;
pub(crate) use open::{ExtClose, Saved, SavedRow, Taken, TestEndValues, written_by_routine};
pub use open::{FunctionRunner, PageValuesCheckpoint};
mod action_body;
mod card_part_new_host;
mod client_row;
mod empty_open_refill;
mod empty_part_rec;
mod empty_part_rec_list;
mod empty_part_rec_list_triggers;
mod go_to_key_read_up;
pub(crate) mod header_refill;
mod hidden_part_journal;
mod hidden_part_journal_code;
pub(crate) mod hidden_part_update;
mod host_moved_part_rec;
mod list_card_action;
mod moved_rec_actions;
mod moved_rec_linked;
mod moved_rec_parts;
mod moved_rec_walk;
mod new_host_part_access;
mod new_host_part_bodies;
mod new_row_focus;
mod no_row_part_cells;
mod no_row_part_served;
mod no_source_part_pins;
mod no_source_part_row_triggers;
mod other_record_no_row;
mod page_get_record;
mod page_var_modeless_temp;
mod page_var_view;
mod pageops;
mod part_assist_edit;
mod part_call_stores_pending;
mod part_caption;
mod part_field_gate;
mod part_filled_before_read;
mod part_filter_find;
mod part_filter_unsaved_host;
mod part_find_again_at_open;
mod part_host_state;
mod part_host_update;
mod part_kept_view;
mod part_kept_view_pins;
mod part_new_row_others;
mod part_new_row_update;
mod part_open_pins;
mod part_reads_again;
mod part_refill_at_open;
pub(crate) mod part_refill_from_host;
mod part_refill_pins;
mod part_refresh_find_forward;
mod part_reload_reads;
mod part_reload_two_parts;
mod part_reread_after_host_rebuild;
mod part_save_swallowed;
pub(crate) mod part_shown_vars;
mod part_update_left_view;
mod part_visible_gate;
pub(crate) mod pinned_body;
mod post_left_new_line;
mod provider_hidden;
mod provider_update_reread;
mod read_page_again;
pub(crate) use modify_code_reports::ModifyCode;
pub(crate) use read_page_again::ShownStoredRow;
mod record_trigger_answer;
mod refill;
mod refresh_new_line;
mod rows;
mod rows_above;
mod rows_client;
mod runobject;
mod server_row_lag;
mod shown;
mod sourceless_host_filter;
pub(crate) mod state;
mod table_values_allowed;
mod temp_list_gone_row;
mod temp_list_refill;
mod temp_sheet_parts;
mod test_end;
pub(crate) mod tree_gap;
mod typed_handler_temp;
mod validate_left_row;
mod validate_view_cells;
mod validate_view_refresh;
mod validation_left;
mod walk_parts;
pub(crate) mod watched_calls;
pub(crate) mod ws_trigger_order;
pub(crate) use early_stored_host::EarlyStoredHost;
pub(crate) use shown::ShownNote;
pub(crate) use state::{
    ActionSaveCaptions, ById, CellRoute, ChainRefill, ClosedBy, ControlRef, ControlTarget, Cursor, EarlierRecord,
    HeldAbove, LiteralClassesAtOpen, LookupKind, MainClose, ModalRun, OpenEditable, OwnSetRecord, PageMode, PageState,
    ReadBackwards, ReadUpFromLast, ShownRow, SwallowedSave, UnreadEdges, WindowRow, control_of, into_st, page_value,
    st_of, test_control, test_control_by_id,
};

impl Session {
    /// `TP.Ctl`: a handle on control `control` of the test page `page`.
    pub(crate) fn page_control(&mut self, page: Value, control: usize, runtime: bool) -> Result<Value, Signal> {
        match page {
            Value::TestPage(p) => {
                let p = into_st(p);
                self.request_ok_only_control(&p)?;
                // A part control reads as the page it shows (a `TestPart`).
                let is_part = {
                    let engine = self.engine();
                    page_of(&engine, &p).controls[control].kind == ir::ControlKind::Part
                };
                if is_part {
                    let part = self.part_page(&p, control, runtime)?;
                    if runtime {
                        let mut p = part.borrow_mut();
                        p.part_reached_by_code = true;
                        p.code_reaches += 1;
                        drop(p);
                    }
                    return Ok(page_value(&part));
                }
                Ok(test_control(p, ControlTarget::Control(control)))
            }
            other => Err(Signal::unsupported(format!("control of {}", other.describe()))),
        }
    }

    fn engine(&self) -> Arc<Engine> {
        self.engine.clone()
    }

    /// Whether every page whose `Rec` is `rc` passes `measured`; true for the record of no page. The pages are those with an
    /// instance (`Session::page_states_with_instance`). False when the state of one of them cannot be read now (code is
    /// changing it).
    pub(crate) fn every_page_holding_rec(&self, rc: &Rec, measured: impl Fn(&PageState) -> bool) -> bool {
        self.every_page_holding_image(rc, false, measured)
    }

    /// The same check for TransferFields also considers the page's previous record.
    pub(crate) fn every_page_holding_image(
        &self,
        rc: &Rec,
        include_previous: bool,
        measured: impl Fn(&PageState) -> bool,
    ) -> bool {
        let objects = &self.engine.program.objects;
        self.page_states_with_instance().all(|st| {
            let Ok(s) = st.try_borrow() else {
                return false;
            };
            let (Some(inst), Some(slot)) = (s.instance.as_ref(), objects[s.object as usize].rec_slot) else {
                return true;
            };
            let Ok(inst) = inst.try_borrow() else {
                return false;
            };
            let same = |i| matches!(inst.globals.get(i), Some(Value::Record(r)) if Rc::ptr_eq(r, rc));
            let holds = same(slot) || (include_previous && objects[s.object as usize].xrec_slot.is_some_and(same));
            !holds || measured(&s)
        })
    }

    /// The page's `Rec`.
    fn page_rec(&self, st: &St) -> Rec {
        let object = st.borrow().object as usize;
        let slot = self.engine.program.objects[object]
            .rec_slot
            .expect("page with a source table");
        let inst = st.borrow().instance.clone().expect("open page");
        let v = inst.borrow().globals[slot].clone();
        match v {
            Value::Record(r) => r,
            other => panic!("Rec is {}", other.describe()),
        }
    }

    /// The page's `Rec` and `xRec`, those it has: none without a source table or before it opens.
    fn page_records(&self, st: &St) -> Vec<Rec> {
        let s = st.borrow();
        match s.instance.as_ref() {
            Some(inst) => self.instance_records(s.object as usize, inst),
            None => Vec::new(),
        }
    }

    /// The `Rec` and `xRec` of the instance `inst` of page `object` (a report for its request page), those it has.
    pub(crate) fn instance_records(&self, object: usize, inst: &Rc<RefCell<al_builtins::value::Instance>>) -> Vec<Rec> {
        let object = &self.engine.program.objects[object];
        let globals = &inst.borrow().globals;
        [object.rec_slot, object.xrec_slot]
            .into_iter()
            .flatten()
            .filter_map(|slot| match globals.get(slot) {
                Some(Value::Record(r)) => Some(r.clone()),
                _ => None,
            })
            .collect()
    }

    fn require_open(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().open {
            Ok(())
        } else {
            Err(error_code(NOT_OPEN, "TestPageNotOpened"))
        }
    }

    /// Runs `f` and names the trigger of `st`'s page (lower case) whose AL error `f` failed with, if it was one.
    fn traced<T>(
        &mut self,
        st: &St,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> (Result<T, Signal>, Option<String>) {
        self.pages.failed_trigger = None;
        let r = f(self);
        let object = st.borrow().object;
        let origin = match (&r, self.pages.failed_trigger.take()) {
            (Err(Signal::Error(_)), Some((o, name))) if o == object => Some(name),
            _ => None,
        };
        (r, origin)
    }

    /// A mark that changes with every write that stamps a row and every delete (the write clock, al-data `row_writes.rs`).
    fn write_mark(&self) -> (i64, u64) {
        self.writes.mark()
    }

    /// Whether the page is of type Card.
    fn is_card(&self, st: &St) -> bool {
        matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Card)
        )
    }

    /// The error the client raises when a page trigger's AL error forces the page to close: "Page <caption> has to close."
    /// with the code FormAbort:Dialog (corpus:"LT CC Page Leads"/TriggerError_OnFindRecord, corpus:"LT CC Page Leads"/TriggerError_OnAfterGetRecord, corpus:"LT CC Page Leads"/TriggerError_OnAfterGetCurrRecord on open, corpus:"LT CC Page Leads"/TriggerError_OnNextRecord with the
    /// key on Next). Pinned for an AL `Error` (code Dialog) on a page with no caption of its own, where the caption is the
    /// page's name; any other error, or a page with a caption, raises an error whose text and code are not pinned.
    fn has_to_close(&self, st: &St, e: &AlError, caption: String) -> Signal {
        let object = st.borrow().object as usize;
        let named = self.page_caption(st) == self.engine.program.objects[object].name;
        if e.code != "Dialog" || !named {
            return Signal::Error(Box::new(al_builtins::native::unpinned_error()));
        }
        Signal::Error(Box::new(AlError {
            message: format!("Page {caption} has to close."),
            code: "FormAbort:Dialog".into(),
            call_stack: e.call_stack.clone(),
            frames: e.frames.clone(),
            ..Default::default()
        }))
    }

    /// Runs page trigger `name` (lower case) if the page declares it, then the same trigger of
    /// each page extension that declares it. The page's own trigger runs first (assumed, see
    /// docs/probes-needed.md "Page extensions"); the lowering refuses two extensions that
    /// declare one trigger and extension triggers that answer a Boolean. The answer returned
    /// is the page's own.
    fn page_trigger(&mut self, st: &St, name: &str, args: Vec<Value>) -> Result<Option<Value>, Signal> {
        if name == "onfindrecord" && self.declares(st, name) && self.link_without_provider_row(st).is_some() {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderNoRowPartRunsNoFind);
            return Ok(Some(Value::Boolean(false)));
        }
        if name == "onaftergetrecord" {
            self.note_row_read(st)?;
        }
        self.data_caption_before_trigger(st, name)?;
        self.ws_caption_before_trigger(st, name)?;
        let part_marks = match name {
            "onaftergetrecord" => {
                // The part a host's earlier read of this move asked reads before the host reads again
                // (`part_refill_at_open.rs` `reread_moved_rec_parts_pending`).
                self.reread_moved_rec_parts_pending(st, part_refill_at_open::Reread::BeforeHostRead)?;
                self.host_read_part_marks(st)
            }
            _ => Vec::new(),
        };
        let r = self.in_page_trigger(st, name, |s| s.page_trigger_run(st, name, args));
        if name == "onaftergetcurrrecord" && matches!(r, Err(Signal::Error(_))) {
            // `lookup_refresh.rs` `lookup_move_stopped` reads it.
            st.borrow_mut().lookup_left.curr_record_raised();
        }
        // Asked before the trigger's own error goes out: an `asserterror` can go on with the filter the trigger left.
        self.refuse_filtered_variable_lookup(st, name)?;
        let r = r?;
        self.data_caption_after_trigger(st, name);
        self.ws_caption_after_trigger(st, name)?;
        self.show_ext_columns_after_first_open_row(st, name)?;
        if name == "onaftergetrecord" {
            // The Update of a part it asked lands now, after the second read at the open (`part_refill_from_host.rs`).
            self.refill_part_after_host_read(st, &part_marks)?;
        }
        Ok(r)
    }

    fn page_trigger_run(&mut self, st: &St, name: &str, args: Vec<Value>) -> Result<Option<Value>, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        // The request page of a report never runs OnAfterGetRecord, whatever the report's data items do
        // (corpus:"LT RP GetRec": no `rp OnAfterGetRecord` in any of the three runs).
        // With a source table it runs, before OnAfterGetCurrRecord (corpus:"LT AB Tests"/ReqPageBaseReportOk,
        // corpus:"LT Y80 RX Tests" Y80_RX_ReadOnly_OK `handler start`).
        if name == "onaftergetrecord"
            && engine.program.objects[object].is_kind(al_ir::ObjKind::Report)
            && !self.has_source(st)
        {
            return Ok(None);
        }
        let mut answer = None;
        let mut result = Ok(());
        let declared =
            page.triggers.iter().any(|(n, _)| n == name) || page.ext_triggers.iter().any(|(n, _, _)| n == name);
        if declared {
            st.borrow_mut().triggers_run += 1;
        }
        // In OnAfterGetRecord xRec is the row the page fetched before (a blank row first); in OnAfterGetCurrRecord on a stored
        // row it is the row OnAfterGetCurrRecord ran with before (a blank row with the part link first). Every other trigger
        // keeps the xRec the page holds (corpus:"LT QI SP Tests"/QI_HostSaveRecord_ChangedValue, corpus:"LT QI SP Tests"/QI_HostSaveRecord_PartMovedToSecondRow, corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSaveRecord).
        // On a new row OnAfterGetCurrRecord sees the xRec the page holds, the new row as it was set up (misc/lt-probes-needed-7/
        // corpus:"LT PnG New Record"/HandedRecordNoFilters `List.OnNewRecord;List.AGCR(,)` after `List.AGCR(N1,)`; corpus:"LT PnG Show Row"
        // ListLosesOnlyRowDeleteNoUpdate `List.OnNewRecord;List.AGCR(,)` after `List.AGR(U1,Upd 1)`), and so does the next one on a
        // stored row (`agcr_after_new`).
        let stored_row = {
            let s = st.borrow();
            !s.draft && s.cursor == Cursor::Row
        };
        let fetch =
            (name == "onaftergetrecord" || (name == "onaftergetcurrrecord" && stored_row)) && self.has_source(st);
        let after_new = if name == "onaftergetcurrrecord" && self.has_source(st) {
            let mut s = st.borrow_mut();
            let was = s.agcr_after_new;
            s.agcr_after_new = !stored_row;
            was
        } else {
            false
        };
        let held_xrec = if fetch && declared && !after_new {
            let before = {
                let s = st.borrow();
                if name == "onaftergetrecord" {
                    s.agr_xrec.clone()
                } else {
                    s.agcr_xrec.clone()
                }
            };
            let before = match before {
                Some(f) => f,
                None => self.blank_fetch_xrec(st, name == "onaftergetcurrrecord")?,
            };
            let held = self.page_xrec_fields(st);
            self.set_xrec_fields(st, before);
            Some(held)
        } else {
            None
        };
        if declared && name == "onaftergetcurrrecord" && stored_row && self.has_source(st) {
            let started = self.page_rec(st).borrow().fields.clone();
            let mut s = st.borrow_mut();
            s.agcr_started = Some(started.into_vec());
            s.agcr_saw_xrec = s.agcr_xrec.clone();
        }
        let apart = self.shared_views.page_trigger_starts(name, &self.page_records(st));
        // OnAfterGetCurrRecord changes what the current row shows only for the variables it sets.
        let vars_before = (declared && name == "onaftergetcurrrecord" && stored_row).then(|| self.row_var_values(st));
        if let Some(r) = page.triggers.iter().find(|(n, _)| n == name).map(|(_, r)| *r) {
            let inst = st.borrow().instance.clone().expect("open page");
            match self.page_call(st, object, r, inst, args.clone()) {
                Ok((v, _)) => {
                    self.pages.own_exited = self.exited_with_value;
                    answer = Some(v)
                }
                Err(e) => {
                    if matches!(e, Signal::Error(_)) {
                        self.pages.failed_trigger = Some((object as u32, name.to_string()));
                    }
                    result = Err(e)
                }
            }
        }
        self.pages.ext_answers.clear();
        if result.is_ok() {
            for (n, e, r) in &page.ext_triggers {
                if n == name && self.request_ext_trigger_runs(st, name) {
                    let inst = self.owner_instance(st, Some(*e));
                    match self.page_call(st, *e, *r, inst, args.clone()) {
                        Ok((Value::Boolean(b), _)) if has_value_exit(&engine.program.objects[*e].routines[*r].body) => {
                            self.pages.ext_answers.push(b)
                        }
                        Ok(_) => {}
                        Err(err) => {
                            self.pages.failed_trigger = None;
                            result = Err(err);
                            break;
                        }
                    }
                }
            }
        }
        self.shared_views.page_trigger_ends(name, apart);
        if fetch {
            if let Some(held) = held_xrec {
                self.set_xrec_fields(st, held);
            }
            let now = self.page_rec(st).borrow().fields.clone();
            let mut s = st.borrow_mut();
            if name == "onaftergetrecord" {
                s.agr_xrec = Some(now.into_vec());
            } else {
                s.agcr_xrec = Some(now.into_vec());
            }
        }
        self.end_page_call(st);
        if name == "onaftergetrecord" && result.is_ok() && self.has_source(st) {
            let rec = self.page_rec(st);
            let key = self.row_key(&rec)?;
            let mut s = st.borrow_mut();
            s.agr_rows.insert(key.clone(), ());
            s.agr_row = Some(key);
        }
        // What the repeater's page-variable controls show for the row: what the variables hold after its OnAfterGetRecord, and for
        // the current row after OnAfterGetCurrRecord (pages/row-page-variable/QiRowPageVar.al:208 QI_RV_List_Navigation, :312
        // QI_RV_Part_Navigation: every row shows its own `agr N | cur N` after every move).
        if declared && result.is_ok() && (name == "onaftergetrecord" || (name == "onaftergetcurrrecord" && stored_row))
        {
            self.note_row_vars(
                st,
                if name == "onaftergetcurrrecord" {
                    vars_before.as_deref()
                } else {
                    None
                },
            )?;
        }
        if result.is_ok() && declared && (name == "onaftergetrecord" || (name == "onaftergetcurrrecord" && stored_row))
        {
            self.run_fn_controls(st, name == "onaftergetrecord")?;
        }
        // What the Editable and Enabled expressions of the repeater's controls read for the row: the variables as its
        // OnAfterGetRecord left them (`row_prop_vars`).
        if name == "onaftergetrecord" && declared && result.is_ok() {
            self.note_row_prop_vars(st)?;
        }
        // The platform's OnAfterGetRecordEvent follows the page's trigger and the extensions' (corpus:"LT CL Event Leads"/PageTriggers_ExtensionsAndSubscribers_Order,
        // PageTriggers_ExtensionsAndSubscribers_Order: `page.OnAfterGetRecord;extA..;extB..;sub.OnAfterGetRecordEvent;`). Raised
        // only where the page declares the trigger: when the client fetches a row of a page without it is not pinned
        // (`check_page_events` refuses such a page).
        if name == "onaftergetrecord" && result.is_ok() && self.declares(st, "onaftergetrecord") {
            self.page_event(st, "onaftergetrecordevent", None, None)?;
        }
        result.map(|()| answer)
    }

    /// The global slots the property `name` (an Editable or Enabled expression) of control `idx` reads, when the control is the
    /// page's own and the expression is made of the page's variables, constants and operators only (`Editable =
    /// SequenceEditable`, `Enabled = not Locked`); `None` for any other expression. A `ShowMandatory` expression may also
    /// read fields of the record, which holds the row asked about (corpus-pr2872:"PGC ShowMand Tests" Worksheet operators).
    pub(crate) fn prop_global_slots(&self, st: &St, idx: usize, name: &str) -> Option<Vec<usize>> {
        fn slots(e: &ir::Expr, fields: bool, out: &mut Vec<usize>) -> bool {
            match e {
                ir::Expr::Const(_) => true,
                ir::Expr::Load(ir::Place::Field(..)) => fields,
                ir::Expr::Load(ir::Place::Global(n)) => {
                    if !out.contains(n) {
                        out.push(*n);
                    }
                    true
                }
                ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => slots(a, fields, out),
                ir::Expr::Binary(_, a, b) => slots(a, fields, out) && slots(b, fields, out),
                _ => false,
            }
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let c = &page.controls[idx];
        if c.owner.is_some() {
            return None;
        }
        let Some(ir::PropVal::Routine(r)) = self.control_expression_prop(st, idx, name) else {
            return None;
        };
        let object = st.borrow().object as usize;
        let body: &[ir::Stmt] = &engine.program.objects[object].routines[r].body;
        let [ir::Stmt::Exit(Some(e))] = body else {
            return None;
        };
        let mut out = Vec::new();
        slots(e, name == "showmandatory", &mut out).then_some(out)
    }

    /// Notes, for the row the page's record holds, the page variables the Editable and Enabled expressions of the repeater's
    /// controls read (see `row_prop_vars`).
    fn note_row_prop_vars(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(());
        }
        let engine = self.engine();
        let n = page_of(&engine, st).controls.len();
        let mut wanted: Vec<usize> = Vec::new();
        for i in 0..n {
            for name in ["editable", "enabled", "showmandatory"] {
                if matches!(self.control_expression_prop(st, i, name), Some(p) if !matches!(p, ir::PropVal::Lit(_)))
                    && self.in_repeater(st, i)
                {
                    for slot in self.prop_global_slots(st, i, name).unwrap_or_default() {
                        if !wanted.contains(&slot) {
                            wanted.push(slot);
                        }
                    }
                }
            }
        }
        for slot in self.action_enabled_row_slots(st)? {
            if !wanted.contains(&slot) {
                wanted.push(slot);
            }
        }
        if wanted.is_empty() {
            return Ok(());
        }
        let inst = self.owner_instance(st, None);
        let values: Vec<(usize, Value)> = wanted
            .into_iter()
            .map(|slot| (slot, inst.borrow().globals[slot].clone()))
            .collect();
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let mut s = st.borrow_mut();
        s.row_prop_vars.insert(key, values);
        Ok(())
    }

    /// What the page variables bound to controls of the repeater hold now: (control index, value).
    fn row_var_values(&self, st: &St) -> Vec<(usize, Value)> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let mut values = Vec::new();
        for i in 0..page.controls.len() {
            let Some((slot, owner, element)) = Self::control_var(page, i) else {
                continue;
            };
            if !self.in_repeater(st, i) {
                continue;
            }
            let inst = self.owner_instance(st, owner);
            values.push((i, Self::var_or_element(&inst.borrow().globals[slot], element)));
        }
        values
    }

    /// Notes what the page-variable controls of the repeater show for the row the page's record holds (see `row_vars`). After
    /// OnAfterGetCurrRecord (`before` holds the values before it ran) only the variables it changed take their new value.
    fn note_row_vars(&mut self, st: &St, before: Option<&[(usize, Value)]>) -> Result<(), Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(());
        }
        let values = self.row_var_values(st);
        if values.is_empty() {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let mut s = st.borrow_mut();
        s.row_vars_behind_outside_call = false;
        match (s.row_vars.get_mut(&key), before) {
            (Some(held), Some(before)) => {
                for ((i, now), (_, was)) in values.into_iter().zip(before) {
                    if !Self::same_values(std::slice::from_ref(&now), std::slice::from_ref(was)) {
                        match held.iter_mut().find(|(c, _)| *c == i) {
                            Some((_, v)) => *v = now,
                            None => held.push((i, now)),
                        }
                    }
                }
            }
            (Some(held), None) => *held = values,
            (None, _) => s.row_vars.insert(key, values),
        }
        Ok(())
    }

    /// xRec of the first OnAfterGetRecord (a blank row) or OnAfterGetCurrRecord (a blank row with each primary-key field
    /// whose filter is a single value on it: the part link) of an open page (corpus:"LT QI SP Tests"/QI_HostSaveRecord_ChangedValue
    /// `L.AGR(D1/10000|d1 l1 x=/0)`, `L.AGCR(D1/10000|d1 l1 x=D1/0)`, `U.AGCR(D1/10000 x=/0)`, `H.AGCR(D1 x=)`).
    fn blank_fetch_xrec(&mut self, st: &St, with_filters: bool) -> Result<Vec<Value>, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let mut fields = self.initial_fields(rec.borrow().table as usize);
        if with_filters {
            let r = rec.borrow();
            for &pos in &table.keys[0] {
                let mut single = r.filters.iter().filter(|f| f.field == pos).map(|f| match &f.expr {
                    al_builtins::filter::FilterExpr::Eq(v) => Some(v.clone()),
                    al_builtins::filter::FilterExpr::Range(Some(a), Some(b))
                        if ops::compare(a, b).is_ok_and(|o| o.is_eq()) =>
                    {
                        Some(a.clone())
                    }
                    _ => None,
                });
                if let (Some(Some(v)), None) = (single.next(), single.next()) {
                    fields[pos] = v;
                }
            }
        }
        Ok(fields.into_vec())
    }

    /// The instance that runs the code of `owner`: the page itself, or one of its extensions.
    fn owner_instance(&self, st: &St, owner: Option<usize>) -> Rc<RefCell<al_builtins::value::Instance>> {
        let s = st.borrow();
        match owner {
            None => s.instance.clone().expect("open page"),
            Some(e) => s
                .ext_instances
                .iter()
                .find(|(o, _)| *o == e)
                .map(|(_, i)| i.clone())
                .expect("an extension of the page has an instance"),
        }
    }

    /// A page-driven call ends: the client takes the page's view back, which carries the key and
    /// `Ascending` but not a per-field `SetAscending` (corpus:"SPR Tests",
    /// Action_SetAscending_ReadInTheSameTrigger_IsDescending against ..._ReadByALaterAction).
    fn end_page_call(&mut self, st: &St) {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        if engine.program.objects[object].rec_slot.is_none() {
            return;
        }
        if st.borrow().instance.is_some() {
            self.page_rec(st).borrow_mut().field_descending = 0;
        }
    }

    /// A page trigger that answers Boolean: `Some(answer)` when the trigger exists and states one, `None` when it is absent
    /// or lets the row be saved (`own_record_trigger_answer`, pages/record_trigger_answer.rs).
    fn page_trigger_answer(&mut self, st: &St, name: &str, args: Vec<Value>) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        let routine = page_of(&engine, st)
            .triggers
            .iter()
            .find(|(n, _)| n == name)
            .map(|(_, r)| *r);
        self.pages.ext_vetoed = false;
        self.pages.own_exited = false;
        self.pages.named_false_insert = false;
        let v = self.page_trigger(st, name, args)?;
        let own = self.own_record_trigger_answer(st, name, routine, v)?;
        // OnInsertRecord and OnModifyRecord of the page extensions: all of them run, the page's first, whatever the others
        // answered, and one false answer of an extension vetoes the insert or the modify (testpage/
        // corpus:"LT UE Trigger Tests" NewRow_FirstExtensionAnswersFalse, ModifyRow_SecondExtensionAnswersFalse; awaiting the corpus pin).
        let exts = std::mem::take(&mut self.pages.ext_answers);
        if exts.is_empty() {
            return Ok(own);
        }
        // Pinned by corpus:"LT UE Trigger Tests" (was assumption `pageext-record-trigger-answers`).
        if exts.contains(&false) {
            self.pages.ext_vetoed = true;
            return Ok(Some(false));
        }
        // The page's own false with every extension answering true is not pinned with extensions present.
        if own == Some(false) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageExtRecordTriggerPageFalse);
        }
        Ok(Some(own.unwrap_or(true)))
    }

    /// `OnQueryClosePage` of a page and of the extensions that declare it: all of them run, the page's first
    /// and then each extension's in application order, whatever the earlier ones answered. The page closes
    /// only when every trigger that states an answer says true (corpus
    /// corpus:"Probe Page Close Selection":
    /// OnQueryClosePage_PageAndExtension_BothRun_AndBothMustAgreeToClose). `Some(false)` vetoes; `None` when
    /// none states an answer.
    fn query_close_answer(&mut self, st: &St, args: Vec<Value>) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let mut answers = Vec::new();
        let mut calls: Vec<(usize, usize, Option<usize>)> = Vec::new();
        if let Some(r) = page
            .triggers
            .iter()
            .find(|(n, _)| n == "onqueryclosepage")
            .map(|(_, r)| *r)
        {
            calls.push((object, r, None));
        }
        for (n, e, r) in &page.ext_triggers {
            if n == "onqueryclosepage" {
                calls.push((*e, *r, Some(*e)));
            }
        }
        let (mut failure, mut plain_exit, mut named_false) = (None, false, false);
        for (obj, routine, owner) in calls {
            let r = &engine.program.objects[obj].routines[routine];
            // A named return value the page's own trigger assigned and did not `exit` with is its answer: `Result := false`
            // and the end of the trigger refuse the close (corpus:page:"LT QCR Named FalseFall"/OnQueryClosePage, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerCancel_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerCancel_Observed; the lowering
            // starts it as Yes). A page extension's does the same; only its false without any `exit(value)` is assumed.
            let exits = has_value_exit(&r.body);
            let states = exits || r.ret_local.is_some();
            let inst = self.owner_instance(st, owner);
            match self.page_call(st, obj, routine, inst, args.clone()) {
                Ok((Value::Boolean(b), _)) if states => {
                    // Left by a plain `exit;`, a trigger without a named return value answers the Yes it started with.
                    let left_plain = r.ret_local.is_none() && !self.exited_with_value;
                    plain_exit |= left_plain;
                    named_false |= !b && !exits && owner.is_some();
                    answers.push(b || left_plain);
                }
                Ok(_) => {}
                Err(e) => {
                    failure = Some(e);
                    break;
                }
            }
        }
        self.end_page_call(st);
        if let Some(e) = failure {
            return Err(e);
        }
        let refused = answers.contains(&false);
        // Where another trigger refuses anyway, the answer of the plain `exit;` changes nothing.
        if named_false || (plain_exit && !refused) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::QueryCloseAnswerStartsYes);
        }
        Ok((!answers.is_empty()).then_some(!refused))
    }

    /// Raises the platform event `event` that BC publishes after the page's own trigger of that name
    /// (corpus:"Test Page Trigger Events"): the page's own trigger runs first, the event is
    /// the platform's last word. `allow` is the `var Allow...` parameter some of them carry; the
    /// returned flag is what the subscribers left in it.
    fn page_event(&mut self, st: &St, event: &str, allow: Option<bool>, below: Option<bool>) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        self.note_event(object, event, None);
        if !engine.events.is_subscribed(object, event) {
            return Ok(allow.unwrap_or(true));
        }
        if engine.program.objects[object].rec_slot.is_none() {
            return self.no_source_page_event(st, event, allow);
        }
        let rec = Value::Record(self.page_rec(st));
        let xobj = &engine.program.objects[object];
        let xrec = {
            let inst = st.borrow().instance.clone().expect("open page");
            let v = xobj.xrec_slot.map(|x| inst.borrow().globals[x].clone());
            v.unwrap_or(Value::Null)
        };
        let mut names = vec!["Rec".to_string()];
        let mut args = vec![rec];
        match event {
            "onopenpageevent" | "onclosepageevent" | "onaftergetcurrrecordevent" | "onaftergetrecordevent" => {}
            "onqueryclosepageevent" => {
                names.push("AllowClose".into());
                args.push(Value::Boolean(true));
            }
            "onnewrecordevent" => {
                names.extend(["BelowxRec".into(), "xRec".into()]);
                args.extend([Value::Boolean(below.unwrap_or(false)), xrec]);
            }
            "oninsertrecordevent" => {
                names.extend(["BelowxRec".into(), "xRec".into(), "AllowInsert".into()]);
                args.extend([Value::Boolean(below.unwrap_or(false)), xrec, Value::Boolean(true)]);
            }
            "onmodifyrecordevent" => {
                names.extend(["xRec".into(), "AllowModify".into()]);
                args.extend([xrec, Value::Boolean(true)]);
            }
            other => return unsupported(format!("page event {other}")),
        }
        let call = crate::dispatch::EventCall {
            object,
            event,
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise_page_event(st, &call, &mut args)?;
        Ok(match (allow, args.last()) {
            (Some(_), Some(Value::Boolean(b))) => *b,
            _ => true,
        })
    }

    /// How many platform page events run now (`raise_page_event`): 0 at rest, and after a call that raised any, with or
    /// without an error.
    pub fn page_events_running(&self) -> u32 {
        self.pages.page_events_running
    }

    /// Raises a platform event of a page whose subscribers get the page's Rec: the one place that says a page event runs
    /// (`PageClients::page_events_running`). No cell validates from a subscriber, which has no page frame below it
    /// (`Session::validate_rec_measured`).
    fn raise_page_event(
        &mut self,
        st: &St,
        call: &crate::dispatch::EventCall,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        self.pages.page_events_running += 1;
        let heard = self.engine().events.is_subscribed(call.object, call.event);
        let link = self.hide_link_without_provider_row(st, heard);
        let raised = self.with_released_row(st, |s| s.raise(call, args));
        self.restore_link_without_provider_row(st, link);
        self.pages.page_events_running -= 1;
        raised
    }

    /// `OnBeforeValidateEvent` / `OnAfterValidateEvent` of the control `element` of the page: raised around the control's own
    /// OnValidate after the table field's events and trigger have run (corpus
    /// corpus:"LT P81 Page Validate": `T.Name.After > P.Name.Before > P.Name.OnValidate >
    /// P.Name.After`). The parameters are `Rec` and `xRec` (the corpus subscribers take `Rec` only).
    pub(crate) fn page_validate_event(&mut self, st: &St, event: &str, element: &str) -> Result<(), Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        self.note_event(object, event, Some(element));
        if !engine.events.is_subscribed(object, event) {
            return Ok(());
        }
        let rec = Value::Record(self.page_rec(st));
        let xrec = {
            let inst = st.borrow().instance.clone().expect("open page");
            let v = engine.program.objects[object]
                .xrec_slot
                .map(|x| inst.borrow().globals[x].clone());
            v.unwrap_or(Value::Null)
        };
        let names = vec!["Rec".to_string(), "xRec".to_string()];
        let mut args = vec![rec, xrec];
        let call = crate::dispatch::EventCall {
            object,
            event,
            element: Some(element),
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise_page_event(st, &call, &mut args)
    }

    /// `OnBeforeActionEvent` / `OnAfterActionEvent` of the action `element` of the page: raised by `TestAction.Invoke` before
    /// the action's OnAction trigger and after it when it did not fail (corpus
    /// corpus:"LT P114 Page Events": P114_ActionOrder, P114_ActionRaisesError,
    /// P114_BeforeEventChangesRecord). The subscribers take `Rec` or nothing. A page without a source table,
    /// and a subscriber that is declared and not compiled are refused: none is pinned.
    pub(crate) fn page_action_event(&mut self, st: &St, event: &str, element: &str) -> Result<(), Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        self.note_event(object, event, Some(element));
        if engine.events.missing_for(object, event, Some(element)).is_some() {
            return unsupported(format!(
                "page event {event} of action {element}: a subscriber listens, and its app is not compiled"
            ));
        }
        if !engine.events.is_subscribed(object, event) {
            return Ok(());
        }
        if engine.program.objects[object].rec_slot.is_none() {
            return unsupported(format!("page event {event} on a page without a source table"));
        }
        let names = vec!["Rec".to_string()];
        let mut args = vec![Value::Record(self.page_rec(st))];
        let call = crate::dispatch::EventCall {
            object,
            event,
            element: Some(element),
            isolated: false,
            names: &names,
            sender: None,
        };
        // An error a subscriber raises stops the action (before) or comes after its OnAction (after) and reaches Invoke
        // with its own text (corpus:"LT Page Action Sub Errors": Act_BeforeSubscriberRaises,
        // Act_AfterSubscriberRaises, Act_BothSubscribersRaise).
        self.raise_page_event(st, &call, &mut args)
    }

    /// Refuses a page some subscriber listens to for an event the client does not raise yet.
    fn check_page_events(&self, st: &St, handled: bool) -> Result<(), Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        // Subscribers that are compiled and subscribers that are declared and not (both would run
        // in BC).
        let declared = engine
            .events
            .subscribers
            .iter()
            .filter(|(_, subs)| !subs.is_empty())
            .map(|((o, ev), _)| (o, ev))
            .chain(engine.events.missing.keys().map(|(o, ev)| (o, ev)))
            .filter(|(o, _)| **o == object);
        // Hash order must not pick which refusal reason is reported (`outcomes_do_not_depend_on_threads_or_home`).
        let mut declared: Vec<_> = declared.collect();
        declared.sort();
        for (o, ev) in &declared {
            if let Some(why) = self.no_source_event_refusal(&engine, st, **o, ev, handled) {
                return unsupported(why);
            }
        }
        for (o, ev) in declared {
            // The action events are checked when an action is invoked (`refuse_unpinned_action_subscribers`): a page that
            // nothing invokes opens (corpus:"LT PAN Action Events":
            // ActionEvents_OpenWithoutInvoke_SubscribersOfTriggerlessActions).
            // A page over no table of a pinned page type never raises OnAfterGetRecordEvent, nor OnDeleteRecordEvent
            // (`no_source_events`).
            let no_source_pinned = !self.has_source(st) && self.no_source_type_pinned(st);
            if *o == object
                && ev == "onaftergetrecordevent"
                && !self.declares(st, "onaftergetrecord")
                && !no_source_pinned
            {
                return unsupported(
                    "page event onaftergetrecordevent on a page that does not declare OnAfterGetRecord: when the test client \
                     raises it is not pinned"
                        .to_string(),
                );
            }
            if *o == object
                && ev.starts_with("on")
                && ev.ends_with("event")
                && !al_ir::RAISED_PAGE_EVENTS.contains(&ev.as_str())
                // The field events of a page are raised when the client writes the field, so they are refused there
                // (`control_set_value`), not for a page that is merely opened.
                && !matches!(ev.as_str(), "onaftervalidateevent" | "onbeforevalidateevent")
                // The client has no operation that deletes the page's row (an action without code of ours is not on the
                // runtime page, `action_without_behaviour`); a page that is merely
                // opened never raises this event. Base
                // Application subscribes to it on General Journal and the other journals (88 tests of
                // Tests-General Journal were refused at the open).
                && !(ev == "ondeleterecordevent"
                    && (no_source_pinned || al_builtins::assumptions::hit(al_builtins::assumptions::Assumption::PageRowDeleteEventNotRaised)))
            {
                // Events a page publishes itself (IntegrationEvent) are ordinary routines.
                let published = engine
                    .events
                    .publishers
                    .values()
                    .any(|p| p.object == object && p.event == *ev);
                if !published {
                    return unsupported(format!("page event {ev} is not raised by the test client yet"));
                }
            }
        }
        Ok(())
    }

    /// Calls routine `r` of `object` (the page or one of its extensions) on `inst`. A tree page's cut is off Rec while the code runs:
    /// the page's AL code sees every row (`apply_tree_cut`).
    fn page_call(
        &mut self,
        st: &St,
        object: usize,
        r: usize,
        inst: Rc<RefCell<al_builtins::value::Instance>>,
        args: Vec<Value>,
    ) -> Result<(Value, Vec<Value>), Signal> {
        let hidden = self.hide_tree_cut(st);
        // A routine the page runs reads its row from the server again (`server_row_lag`).
        st.borrow_mut().server_lag = None;
        let records = self.page_records(st);
        self.assumed_value_put_back(&records);
        // Page code has one view for its Rec and xRec (`xrec-rec-one-view`).
        if let [rec, x] = records.as_slice() {
            self.share_view_now(rec, x);
        }
        let link = self.hide_link_without_provider_row(st, true);
        let result = self.with_released_row(st, |s| s.call_as(crate::EffectRole::Trigger, object, r, inst, args));
        self.restore_link_without_provider_row(st, link);
        if let Some(saved) = hidden
            && st.borrow().instance.is_some()
        {
            self.show_tree_cut(st, saved)?;
        }
        result
    }

    /// Calls routine `r` of `owner` (the page, or one of its extensions) on its instance.
    fn owner_routine(&mut self, st: &St, owner: Option<usize>, r: usize) -> Result<Value, Signal> {
        let object = owner.unwrap_or(st.borrow().object as usize);
        let inst = self.owner_instance(st, owner);
        let result = self.page_call(st, object, r, inst, vec![]).map(|(v, _)| v);
        self.end_page_call(st);
        result
    }

    /// Calls routine `r` of `owner` with arguments.
    fn owner_routine_with(
        &mut self,
        st: &St,
        owner: Option<usize>,
        r: usize,
        args: Vec<Value>,
    ) -> Result<Value, Signal> {
        let object = owner.unwrap_or(st.borrow().object as usize);
        let inst = self.owner_instance(st, owner);
        let result = self.page_call(st, object, r, inst, args).map(|(v, _)| v);
        self.end_page_call(st);
        result
    }

    /// Calls routine `r` written in control `idx`: in the extension that declares the control, else the page.
    fn control_routine(&mut self, st: &St, idx: usize, r: usize) -> Result<Value, Signal> {
        let engine = self.engine();
        let owner = page_of(&engine, st).controls[idx].owner;
        self.owner_routine(st, owner, r)
    }

    /// The value of the routine behind property value `v` of control `idx`; `None` for a literal.
    fn prop_routine_value(&mut self, st: &St, idx: usize, v: &ir::PropVal) -> Result<Option<Value>, Signal> {
        let r = match v {
            ir::PropVal::Lit(_) => Ok(None),
            ir::PropVal::Routine(r) => self.control_routine(st, idx, *r).map(Some),
            ir::PropVal::Ext(e, r) => self.owner_routine(st, Some(*e), *r).map(Some),
        };
        self.refuse_raised_arithmetic(st, idx, v, r)
    }
}

/// Whether any statement of `body` executes `exit(value)`.
pub(super) fn has_value_exit(body: &[ir::Stmt]) -> bool {
    any_exit(body, true)
}

/// Whether any statement of `body`, nested ones included, executes `exit`, with a value or without.
pub(super) fn has_exit(body: &[ir::Stmt]) -> bool {
    any_exit(body, false)
}

fn any_exit(body: &[ir::Stmt], with_value: bool) -> bool {
    use ir::Stmt;
    body.iter().any(|s| match s {
        Stmt::Exit(v) => v.is_some() || !with_value,
        Stmt::If(_, a, b) => any_exit(a, with_value) || any_exit(b, with_value),
        Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::AssertError(b) => any_exit(b, with_value),
        Stmt::For { body, .. } | Stmt::Foreach { body, .. } => any_exit(body, with_value),
        Stmt::Case {
            branches, otherwise, ..
        } => branches.iter().any(|(_, b)| any_exit(b, with_value)) || any_exit(otherwise, with_value),
        _ => false,
    })
}
