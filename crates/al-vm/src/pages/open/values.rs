use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::value::{Instance, RecordState, RtType};

use std::rc::Weak;

/// A request page that closed with stored values of a reportextension in play, and how.
pub(crate) struct ExtClose {
    pub(crate) inst: Weak<RefCell<Instance>>,
    /// The handler raised, in a RunModal.
    raised_modal: bool,
}

/// A report variable that took the stored request page values at its first use (`Session::take_stored_values`).
pub(crate) struct Taken {
    pub(crate) inst: Weak<RefCell<Instance>>,
    /// What was stored then.
    stored: Saved,
    /// Until the variable is started: its variables (owner, slot) that still hold a stored value other than their first one.
    changed: Vec<(Option<usize>, usize)>,
    /// It was started while `changed` named a variable. A later start of the same instance, possible after a failed RunModal,
    /// runs on the same values.
    started_on_stored: bool,
}

/// What a SaveValues page stored when it closed (`PageClients::saved_values`).
#[derive(Clone, Default)]
pub(crate) struct Saved {
    /// (owner, global slot, value) of each variable-bound control, the owner being the extension whose variable it is.
    values: Vec<Stored>,
    /// The page showed other values when this was stored: a reader sees whether the store ran.
    moved: bool,
    /// A close that only assumption `report-ext-save-values` serves decided what is stored, and a reader sees it: whoever takes
    /// the values passes through the assumption, in a later test too.
    assumed: bool,
}

impl std::ops::Deref for Saved {
    type Target = Vec<Stored>;
    fn deref(&self) -> &Self::Target {
        &self.values
    }
}

/// How the end of a request page is served for one control of a reportextension.
#[derive(Clone, Copy, PartialEq)]
enum CloseServed {
    Refused,
    Pinned,
    Assumed,
}

/// A variable of a page and the value stored for it: (owner, global slot, value).
type Stored = (Option<usize>, usize, Value);

/// The filters on the record of a data item that are not those of its `DataItemTableView`.
fn user_filters(r: &RecordState) -> Vec<FieldFilter> {
    (r.filters.iter())
        .filter(|f| f.group != crate::reports::ITEM_VIEW_GROUP)
        .cloned()
        .collect()
}

/// Whether a run or page sees no difference between the stored values `a` and `b`. The record of a data item counts by what BC
/// keeps of it: the user's filters, the sort key, also one no key of the table starts with, and the direction (corpus pull
/// request 2736, "RPT SVS Kept Order Tests").
fn same_kept(a: &Value, b: &Value) -> bool {
    match (a, b) {
        (Value::Record(a), Value::Record(b)) => {
            let (a, b) = (a.borrow(), b.borrow());
            crate::records::same_filters(&user_filters(&a), &user_filters(&b))
                && (a.key, &a.adhoc, a.ascending) == (b.key, &b.adhoc, b.ascending)
        }
        _ => Session::same_value(a, b),
    }
}

/// Whether the record of a data item holds what BC does not keep: marks, `MarkedOnly`, or `SetAscending(Field, false)` ("RPT SVS Kept
/// Order Tests" MM_*, MK_*, SP_*).
fn holds_unkept(v: &Value) -> bool {
    matches!(v, Value::Record(r) if {
        let r = r.borrow();
        r.marked_only || !r.marks.is_empty() || r.field_descending != 0
    })
}

/// A stored request page value that shares nothing with the page it came from or goes to: a data item's record is copied, so
/// filters the report body sets after the page closed do not change what is stored, and an edit on a later page does not change
/// it before an OK (al-runner issue 6065). The copy is a value of an earlier run, so it holds no CRM table connection: a record that takes
/// it over belongs to the default connection from its first use (not measured). Other values are copied as they are.
fn detached(v: &Value) -> Value {
    match v {
        Value::Record(r) => {
            let mut copy = r.borrow().clone();
            copy.crm_opened = Default::default();
            Value::Record(Rc::new(RefCell::new(copy)))
        }
        v => v.clone(),
    }
}

/// The value types of a reportextension's request page variable whose stored values are measured (corpus pull request 2736,
/// "RPT SVX Types Tests" and "RPT SVX Close Tests"; assumption `report-ext-save-values`).
fn ext_type_measured(ty: &RtType) -> bool {
    matches!(
        ty,
        RtType::Boolean
            | RtType::Text(_)
            | RtType::Integer
            | RtType::Decimal
            | RtType::Date
            | RtType::DateTime
            | RtType::Option(_)
            | RtType::Enum(_)
            | RtType::Code(_)
            | RtType::Guid
    )
}

/// The `close` of `refuse_ext_save_values_close` for a handler that raised.
pub(in crate::pages) const HANDLER_ERROR: &str = "a handler error";

type Exts = Vec<(usize, Rc<RefCell<Instance>>)>;

/// Who takes stored values: a page, a request page, or a run of a report that shows none.
#[derive(Clone, Copy, PartialEq)]
enum Reader {
    Page,
    RequestPage,
    /// The page `RunRequestPage` of a report variable opens.
    ParametersPage,
    Unshown,
}

/// The instance that holds the variables of `owner`: `inst`, or that of one of its extensions.
fn held_by(inst: &Rc<RefCell<Instance>>, exts: &Exts, owner: Option<usize>) -> Rc<RefCell<Instance>> {
    match owner {
        None => inst.clone(),
        Some(e) => (exts.iter().find(|(o, _)| *o == e))
            .map(|(_, i)| i.clone())
            .expect("an extension of the page has an instance"),
    }
}

impl Session {
    /// Whether a run without its request page puts the stored `v` into variable `slot` of `inst`: another value of a measured type
    /// (corpus pull request 2736, "RPT SVX Types Tests" RunWithoutPage_AfterOk_AllTypes, "RPT SVX Writer Tests" RunWithoutPage), or a
    /// stored filter or sort order of a data item of the report's own (`own`; "RPT SVX Writer Tests" StoredFilter_WithoutPage, "RPT SVS
    /// Kept Order Tests" *_NoPage). A variable of the report's own takes any type, as on the page. Another type, and a filter of a data
    /// item, of an extension are refused; an order of such an item alone is not taken (not measured).
    fn unshown_takes(&self, inst: &Rc<RefCell<Instance>>, own: bool, slot: usize, v: &Value) -> Result<bool, Signal> {
        let i = inst.borrow();
        if same_kept(&i.globals[slot], v) {
            return Ok(false);
        }
        if !own && matches!(v, Value::Record(r) if user_filters(&r.borrow()).is_empty()) {
            return Ok(false);
        }
        if !own && !ext_type_measured(&self.engine.program.objects[i.object as usize].globals[slot].ty) {
            return unsupported(
                "a run without its request page, where an earlier run stored another value of a request page field of an unmeasured type, or a filter of a data item of a reportextension (not pinned)",
            );
        }
        Ok(true)
    }

    pub(in crate::pages) fn save_values(&self, st: &St) -> bool {
        self.object_saves_values(st.borrow().object as usize)
    }

    pub(crate) fn object_saves_values(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("SaveValues") && v.trim().eq_ignore_ascii_case("true"))
    }

    /// The variables a SaveValues page stores: (owner, global slot) of every control bound to a variable. On a page that
    /// includes the variables of its page extensions, their own and the base page's protected ones they bind
    /// (corpus:"LT PnF SV Test"/Prepare, corpus:"LT PnF SV Test"/SaveValues_Ext_OkThenReopen, corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen, SaveValues_Ext_OkThenReopen `second_B`, `second_D`,
    /// `second_E`); a request page keeps its own, and the own ones of a reportextension that changes the run
    /// (corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun:
    /// `basis=Details showall=Yes`); another report extension's is not pinned.
    pub(in crate::pages) fn var_slots(&self, st: &St) -> Vec<(Option<usize>, usize)> {
        let engine = self.engine();
        let request = self.is_request_page(st);
        let object = st.borrow().object as usize;
        let changing = engine.program.objects[object]
            .report
            .as_ref()
            .map_or(&[][..], |r| r.extensions.as_slice());
        let mut slots: Vec<(Option<usize>, usize)> = page_of(&engine, st)
            .controls
            .iter()
            .filter_map(|c| {
                if request {
                    return match (&c.binding, c.owner) {
                        (ir::Binding::Var(slot), None) => Some((None, *slot)),
                        (ir::Binding::Var(slot), Some(e)) if changing.contains(&e) => Some((Some(e), *slot)),
                        // A control of an extension on a variable of the base that al-sema `ext_mirror` says a SaveValues
                        // close stores: stored with the base's variables.
                        (ir::Binding::BaseVar(slot), Some(_)) if c.prop(ir::EXT_MIRROR_SAVED_PROPERTY).is_some() => {
                            Some((None, *slot))
                        }
                        _ => None,
                    };
                }
                if !matches!(c.binding, ir::Binding::Var(_) | ir::Binding::BaseVar(_)) {
                    return None;
                }
                c.binding.var_slot(c.owner).map(|(slot, owner)| (owner, slot))
            })
            .collect();
        slots.sort_unstable();
        slots.dedup();
        slots
    }

    /// A SaveValues request page that reportextensions changing the run extend. SaveAsXml stores the values of the base and the
    /// extension, Cancel stores nothing (al-language-onprem/reports/layouts-saveas/
    /// corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun). `close` is another end of the page: "OK" stores, a
    /// handler error and a page left open store nothing. Served where each control of such an extension is served
    /// (`ext_close_served`); a control without a variable (a group, a label, an expression) holds nothing to store.
    pub(in crate::pages) fn refuse_ext_save_values_close(&mut self, st: &St, close: &str) -> Result<(), Signal> {
        if !self.save_values(st) {
            return Ok(());
        }
        let engine = self.engine();
        let o = &engine.program.objects[st.borrow().object as usize];
        let changing = o.report.as_ref().map_or(&[][..], |r| r.extensions.as_slice());
        let controls = || o.page.iter().flat_map(|p| &p.controls);
        let app_of = |e: usize| engine.program.objects[e].app;
        let fielded: Vec<usize> = controls()
            .filter(|c| matches!(c.binding, ir::Binding::Var(_)))
            .filter_map(|c| c.owner.filter(|e| changing.contains(e)))
            .collect();
        let one_app = fielded.iter().all(|e| app_of(*e) == app_of(fielded[0]));
        let by_ok = close == "OK";
        let mut assumed = false;
        for c in controls() {
            let Some(ext) = c.owner.filter(|e| changing.contains(e)) else {
                continue;
            };
            let served = match c.binding {
                ir::Binding::Var(slot) if one_app => self.ext_close_served(st, changing, (ext, slot), by_ok),
                ir::Binding::BaseVar(_)
                    if by_ok
                        && matches!(c.prop(ir::EXT_MIRROR_SAVED_PROPERTY), Some(ir::PropVal::Lit(v)) if v == ir::EXT_MIRROR_SAVED_OK) =>
                {
                    CloseServed::Pinned
                }
                // A control without a variable holds nothing to store (corpus pull request 2736, "RPT SVX Writer Tests" NoVariable_*).
                ir::Binding::Caption | ir::Binding::Expr(_) => CloseServed::Assumed,
                ir::Binding::None if c.kind != ir::ControlKind::Field => CloseServed::Assumed,
                _ => CloseServed::Refused,
            };
            if served == CloseServed::Refused {
                return unsupported(format!(
                    "a SaveValues request page that a reportextension changing the run extends, closed by {close} (not pinned)"
                ));
            }
            assumed |= served == CloseServed::Assumed;
        }
        if assumed {
            assume(Assumption::ReportExtSaveValues);
            self.mark_assumed_close(st, by_ok);
        }
        if let Some(inst) = st.borrow().instance.as_ref().filter(|_| !fielded.is_empty()) {
            self.report.ext_closes.push(ExtClose {
                inst: Rc::downgrade(inst),
                raised_modal: close == HANDLER_ERROR && self.report.run_modal,
            });
        }
        Ok(())
    }

    /// The assumption served the close of `st`: marks what is stored where a reader sees that the close stored it (`by_ok`, after
    /// `store_page_values`) or stored nothing. An error can roll back to the committed values, so that mark goes on both.
    fn mark_assumed_close(&mut self, st: &St, by_ok: bool) {
        let object = st.borrow().object;
        if by_ok {
            if let Some(saved) = self.pages.saved_values.get_mut(&object) {
                saved.assumed = saved.moved;
            }
            return;
        }
        let unseen = (self.var_slots(st).into_iter()).all(|(owner, slot)| self.ext_store_unseen(st, owner, slot));
        if !unseen {
            for stored in [&mut self.pages.saved_values, &mut self.pages.saved_values_committed] {
                stored.entry(object).or_default().assumed = true;
            }
        }
    }

    /// The run of `inst` ended with `ran`. A RunModal whose handler raised leaves the variable fresh: the next RunModal shows the
    /// stored values, and what the caller writes between the two stays (assumption `report-ext-save-values`, corpus pull request
    /// 2736, "RPT SVX Matrix Tests" SameVariable_AfterError_*).
    pub(crate) fn ext_close_run_ended<T>(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        ran: &Result<T, Signal>,
    ) -> Result<(), Signal> {
        let of = Rc::as_ptr(inst);
        let failed = matches!(ran, Err(Signal::Error(_)));
        self.report.ext_closes.retain(|c| failed || c.inst.as_ptr() != of);
        if failed
            && self
                .report
                .ext_closes
                .iter()
                .any(|c| c.inst.as_ptr() == of && c.raised_modal)
        {
            assume(Assumption::ReportExtSaveValues);
            self.report_clear(inst)?;
        }
        Ok(())
    }

    /// A start of report variable `inst` after a run that failed when its page had closed, refused except for a RunModal after a
    /// RunModal whose handler raised (`ext_close_run_ended`): nobody measured what the request page variables hold there.
    pub(crate) fn refuse_ext_saved_values_start(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        shows_page: bool,
    ) -> Result<(), Signal> {
        let of = Rc::as_ptr(inst);
        self.report.ext_closes.retain(|c| c.inst.strong_count() > 0);
        if let Some(at) = self.report.ext_closes.iter().position(|c| c.inst.as_ptr() == of) {
            let last = self.report.ext_closes.swap_remove(at);
            if !(last.raised_modal && self.report.run_modal && shows_page) {
                return unsupported(
                    "a second run of a report variable after an error in its run, with stored request page values of a reportextension (not pinned)",
                );
            }
        }
        Ok(())
    }

    /// The first use of report variable `inst` that does not start it, after OnInitReport and the request page's OnInit: the
    /// variables take the stored values, once. No later use and no run loads them again, so what the caller writes stands over
    /// them, a default or the same value too, and a store of another run in between is not seen (corpus pull request 2736,
    /// "RPT SVX First Use Tests" Own_*, Ext_*). The caller's value over the stored one: corpus:"LT P147 SaveValues Tests"
    /// P147_Text_StoredVsCaller_Ok, P147_Boolean_CallerFalseOverStoredTrue, P147_Option_CallerSelectedOverStoredAll; a variable the
    /// caller leaves alone keeps the stored value: corpus:"LT SVO Tests" SaveValues_CallerProcedureOnly_EditableFalse_SecondRun.
    /// The filters of the data items are taken here too and go on the records at the run (`with_taken_items`). An extension that does not
    /// change the run gets its instance, and its stored values, when the page opens.
    pub(crate) fn take_stored_values(&mut self, inst: &Rc<RefCell<Instance>>) -> Result<(), Signal> {
        let object = inst.borrow().object;
        if !self.object_saves_values(object as usize) {
            return Ok(());
        }
        let stored = self.pages.saved_values.get(&object).cloned();
        let stored = self.saved_through_row(object, stored, false)?.unwrap_or_default();
        self.note_put_back_open(object);
        if stored.assumed {
            self.rests_on_stored(inst);
        }
        let mut changed = Vec::new();
        for (owner, slot, v) in stored.iter() {
            if matches!(v, Value::Record(_)) || !self.changes_run(object, *owner) {
                continue;
            }
            let holder = match owner {
                None => inst.clone(),
                Some(e) => self.report_extension_state(inst, *e),
            };
            if !Self::same_value(&holder.borrow().globals[*slot], v) {
                holder.borrow_mut().globals[*slot] = detached(v);
                changed.push((*owner, *slot));
            }
        }
        self.report.stored_taken.push(Taken {
            inst: Rc::downgrade(inst),
            stored,
            changed,
            started_on_stored: false,
        });
        Ok(())
    }

    /// Whether `owner` is report `object` itself (`None`) or an extension that changes its run.
    fn changes_run(&self, object: u32, owner: Option<usize>) -> bool {
        let report = self.engine.program.objects[object as usize].report.as_ref();
        owner.is_none_or(|e| report.is_some_and(|r| r.extensions.contains(&e)))
    }

    /// What report variable `inst` holds or its run shows rests on assumption `report-ext-save-values`. So does each procedure that
    /// runs on it from here on, in a later test too (`note_taken_shown`): the run may have put the values into any variable.
    fn rests_on_stored(&mut self, inst: &Rc<RefCell<Instance>>) {
        assume(Assumption::ReportExtSaveValues);
        let of = Rc::as_ptr(inst);
        if !self.report.rests_on_stored.iter().any(|w| w.as_ptr() == of) {
            self.report.rests_on_stored.push(Rc::downgrade(inst));
        }
    }

    /// A procedure runs on report variable `inst`, or on one of its extensions. It rests on assumption `report-ext-save-values` where
    /// the variable does (`rests_on_stored`), and before the start where it can show a stored value the variable took at its first
    /// use; one that only sets variables then does not (`take_stored_values`, P147).
    #[inline]
    pub(crate) fn note_taken_shown(&mut self, inst: &Rc<RefCell<Instance>>, object: usize, routine: usize) {
        if !self.report.stored_taken.is_empty() || !self.report.rests_on_stored.is_empty() {
            self.note_taken_shown_slow(inst, object, routine);
        }
    }

    #[cold]
    #[inline(never)]
    fn note_taken_shown_slow(&mut self, inst: &Rc<RefCell<Instance>>, object: usize, routine: usize) {
        let engine = self.engine();
        let routines = &engine.program.objects[object].routines;
        if routines[routine].is_trigger {
            return;
        }
        let is_ext_of = |base: &Rc<RefCell<Instance>>| base.borrow().exts.iter().any(|(_, i)| Rc::ptr_eq(i, inst));
        self.report.rests_on_stored.retain(|w| w.strong_count() > 0);
        if (self.report.rests_on_stored.iter().filter_map(Weak::upgrade))
            .any(|base| Rc::ptr_eq(&base, inst) || is_ext_of(&base))
        {
            assume(Assumption::ReportExtSaveValues);
        }
        for t in self.report.stored_taken.iter_mut().filter(|t| !t.changed.is_empty()) {
            let Some(base) = t.inst.upgrade() else { continue };
            if !Rc::ptr_eq(&base, inst) {
                if is_ext_of(&base) {
                    assume(Assumption::ReportExtSaveValues);
                }
                continue;
            }
            let own = t.changed.iter().filter(|(o, _)| o.is_none()).map(|(_, s)| *s).collect();
            match super::caller_slots::held_after(routines, object, routine, own) {
                Some(held) => t.changed.retain(|(o, s)| o.is_some() || held.contains(s)),
                None => assume(Assumption::ReportExtSaveValues),
            }
        }
    }

    fn taken_of(&self, inst: &Rc<RefCell<Instance>>) -> Option<&Taken> {
        let of = Rc::as_ptr(inst);
        self.report.stored_taken.iter().find(|t| t.inst.as_ptr() == of)
    }

    /// `RunRequestPage` starts for `inst`. A report variable (`variable`) shows the stored values it holds since its first use, or
    /// takes them as its page opens (corpus pull request 2736, "RPT SVX First Use Tests" Own_GetterBeforeTheRun). The static form
    /// starts from the first values and takes none (`restore_page_values`).
    pub(crate) fn parameters_page_starts(&mut self, inst: &Rc<RefCell<Instance>>, variable: bool) {
        if !variable {
            self.report.stored_taken.push(Taken {
                inst: Rc::downgrade(inst),
                stored: Saved::default(),
                changed: Vec::new(),
                started_on_stored: false,
            });
        } else {
            self.taken_starts(inst, false);
        }
    }

    /// Report variable `inst` starts, with the request page of a run (`run_page`), the page of `RunRequestPage`, or no page. Without
    /// the page of a run, one that holds a stored value since its first use, also one an earlier start already ran on, rests on
    /// assumption `report-ext-save-values`.
    pub(crate) fn taken_starts(&mut self, inst: &Rc<RefCell<Instance>>, run_page: bool) {
        let of = Rc::as_ptr(inst);
        let Some(t) = self.report.stored_taken.iter_mut().find(|t| t.inst.as_ptr() == of) else {
            return;
        };
        t.started_on_stored |= !std::mem::take(&mut t.changed).is_empty();
        if t.started_on_stored && !run_page {
            self.rests_on_stored(inst);
        }
    }

    /// The stored values in a run of `inst` without its request page and without parameters, after that page's OnInit. A Run or
    /// RunModal, static or of a variable, and an Execute or SaveAs on a variable start from them as a RunModal with the page does
    /// (`restore_values`): corpus pull request 2736, "RPT SVX Writer Tests" RunWithoutPage, Write_RunWithoutPage, StaticRunWithoutPage,
    /// BuiltinReads_SaveAs and ExecuteWithoutParameters; a report without an extension: "RPT SVX First Use Tests"
    /// Own_RunWithoutPageNeverUsed. A static SaveAs or Execute starts from the first values (StaticSaveAs, ExecuteWithoutParameters).
    pub(crate) fn restore_values_unshown(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        start: crate::reports::UnshownStart,
    ) -> Result<(), Signal> {
        let object = inst.borrow().object;
        let stored = self.pages.saved_values.get(&object).cloned();
        let exts: Exts = (inst.borrow().exts.iter())
            .map(|(e, i)| (*e as usize, i.clone()))
            .collect();
        if start == crate::reports::UnshownStart::First {
            let Some(stored) = stored else {
                return Ok(());
            };
            let differs =
                |(owner, slot, v): &Stored| !same_kept(&held_by(inst, &exts, *owner).borrow().globals[*slot], v);
            let by_ext = |(owner, ..): &Stored| owner.is_some() && self.changes_run(object, *owner);
            if stored.iter().any(by_ext) && stored.iter().any(differs) {
                assume(Assumption::ReportExtSaveValues);
            }
            return Ok(());
        }
        let stored = self.saved_through_row(object, stored, false)?;
        let Some(stored) = self.with_taken_items(inst, &exts, stored, Reader::Unshown) else {
            return Ok(());
        };
        self.note_put_back_open(object);
        self.restore_values(inst, &exts, stored, Reader::Unshown)
    }

    /// Whether the end of the page is served for variable `slot` of extension `ext`, one of the extensions `changing` the run.
    /// Pinned: OK stores a Boolean and a Text of one extension of the report's own app
    /// (corpus:"LT CH Report Leads"/SaveValues_ExtensionFields_SecondRun). Assumption `report-ext-save-values` (corpus pull request 2736,
    /// "RPT SVX Matrix Tests" Matrix_*): the ten measured types, extensions of one app, the report's own or one that depends on
    /// it. A Boolean closed by a handler error or left open has no cell: served only where nobody can see whether it was stored.
    fn ext_close_served(
        &mut self,
        st: &St,
        changing: &[usize],
        (ext, slot): (usize, usize),
        by_ok: bool,
    ) -> CloseServed {
        let engine = self.engine();
        let objects = &engine.program.objects;
        let ty = &objects[ext].globals[slot].ty;
        let app = objects[ext].app;
        if !ext_type_measured(ty) {
            return CloseServed::Refused;
        }
        let boolean = matches!(ty, RtType::Boolean);
        let own_app = objects[st.borrow().object as usize].app == app;
        if by_ok && (boolean || matches!(ty, RtType::Text(_))) && own_app && changing == [ext] {
            return CloseServed::Pinned;
        }
        if !by_ok && boolean && !self.ext_store_unseen(st, Some(ext), slot) {
            return CloseServed::Refused;
        }
        CloseServed::Assumed
    }

    /// Whether the next request page shows the same value of the variable `slot` of `owner` (an extension, or the page) if this close stores it and
    /// if it does not: the variable holds what is stored, or its first value where nothing is stored. `saved_values_committed` is
    /// what a rollback after an error goes back to, so both must agree.
    fn ext_store_unseen(&mut self, st: &St, owner: Option<usize>, slot: usize) -> bool {
        let held = self.owner_instance(st, owner).borrow().globals[slot].clone();
        let object = st.borrow().object;
        let stored = [&self.pages.saved_values, &self.pages.saved_values_committed]
            .map(|stored| stored.get(&object).cloned().unwrap_or_default());
        (stored.iter()).all(|before| self.shows_already(object, before, owner, slot, &held))
    }

    /// Whether a page of `object` with `before` stored shows `v` in variable `slot` of `owner`: the stored value, or the
    /// variable's first value where none is stored.
    fn shows_already(&mut self, object: u32, before: &Saved, owner: Option<usize>, slot: usize, v: &Value) -> bool {
        match before.iter().find(|(o, s, _)| (*o, *s) == (owner, slot)) {
            Some((_, _, stored)) => same_kept(stored, v),
            None => {
                let engine = self.engine();
                let holder = owner.unwrap_or(object as usize);
                let first = self.slot_default(&engine.program.objects[holder].globals[slot]);
                let prepared = match &first {
                    Value::Record(r) => self.first_item_record(holder, slot, r).is_ok(),
                    _ => true,
                };
                prepared && same_kept(&first, v)
            }
        }
    }

    /// Stores what the page's variable-bound controls hold; a request page also asks for or notes its Object Options row
    /// (`saved_row.rs`). `by_ok`: the OK action closed the page.
    pub(in crate::pages) fn store_page_values(&mut self, st: &St, by_ok: bool) -> Result<(), Signal> {
        if !self.save_values(st) {
            return Ok(());
        }
        if st.borrow().instance.is_none() {
            return Ok(());
        }
        let saved: Vec<Stored> = self
            .var_slots(st)
            .into_iter()
            .map(|(owner, slot)| {
                let inst = self.owner_instance(st, owner);
                let v = detached(&inst.borrow().globals[slot]);
                (owner, slot, v)
            })
            .collect();
        let object = st.borrow().object;
        if self.is_request_page(st) {
            self.mirror_saved_row(st, &saved, by_ok);
        }
        self.pages.test_end_values.note_stored(object);
        let before = self.pages.saved_values.get(&object).cloned().unwrap_or_default();
        // A value the page did not change keeps the mark of the assumed close it comes from.
        let assumed = before.assumed
            && (saved.iter()).any(|(owner, slot, v)| self.shows_already(object, &before, *owner, *slot, v));
        let moved = before.assumed
            || !(saved.iter()).all(|(owner, slot, v)| self.shows_already(object, &before, *owner, *slot, v));
        let saved = Saved {
            values: saved,
            moved,
            assumed,
        };
        self.pages.saved_values.insert(object, saved);
        Ok(())
    }

    /// The stored values as the page of `st` opens, after its OnInit. The page of a static `RunRequestPage` shows the first values,
    /// not what an earlier OK stored (corpus:"LT Y42 Rq Left Open"/RqOpen_RunRequestPage_SetValue `rrp log` `rp open text=init`
    /// after a run that stored `prime`); that of a report variable shows the stored ones (`Reader::ParametersPage`).
    pub(in crate::pages) fn restore_page_values(&mut self, st: &St) -> Result<(), Signal> {
        let exts = st.borrow().ext_instances.clone();
        let reader = match self.is_request_page(st) {
            true if st.borrow().parameters_wanted => Reader::ParametersPage,
            true => Reader::RequestPage,
            false => Reader::Page,
        };
        let object = st.borrow().object;
        if reader == Reader::ParametersPage {
            let inst = st.borrow().instance.clone();
            if inst.is_some_and(|i| self.taken_of(&i).is_some()) {
                return Ok(());
            }
        }
        let mut saved = self.pages.saved_values.get(&object).cloned();
        if reader != Reader::Page {
            saved = self.saved_through_row(object, saved, true)?;
        }
        self.note_put_back_open(object);
        let Some(inst) = st.borrow().instance.clone() else {
            return Ok(());
        };
        let Some(saved) = self.with_taken_items(&inst, &exts, saved, reader) else {
            self.assume_kept(&inst, &exts, &Saved::default());
            return Ok(());
        };
        self.restore_values(&inst, &exts, saved, reader)
    }

    /// What a start of report `inst` restores where `now` is stored. A variable that took the stored values at its first use
    /// takes the data items of that moment, whatever is stored since, also after a DeleteAll (corpus pull request 2736,
    /// "RPT SVS Kept Filter Tests", "RPT SVS Kept Order Tests"). A request page rests on assumption `report-ext-save-values` where an item
    /// then differs from what is stored now, marks and SetAscending with it; a run without the page where it differs from what the
    /// item holds (`restore_values`).
    fn with_taken_items(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        exts: &Exts,
        now: Option<Saved>,
        reader: Reader,
    ) -> Option<Saved> {
        let is_item = |(.., v): &Stored| matches!(v, Value::Record(_));
        let items = |s: &Saved| s.iter().filter(|e| is_item(e)).cloned().collect::<Vec<_>>();
        let stored = now.as_ref().map(items).unwrap_or_default();
        let taken = self.taken_of(inst).map(|t| (items(&t.stored), t.stored.assumed));
        let then = taken.as_ref().map_or(&stored, |(then, _)| then);
        if reader == Reader::RequestPage && self.items_differ(inst, exts, then, &stored) {
            self.rests_on_stored(inst);
        }
        let Some((then, assumed)) = taken.filter(|(then, _)| !then.is_empty() || !stored.is_empty()) else {
            return now;
        };
        let mut restored = now.unwrap_or_default();
        restored.values.retain(|e| !is_item(e));
        restored.values.extend(then);
        restored.assumed |= assumed;
        Some(restored)
    }

    /// Whether the request page of `inst` shows a data item otherwise with `then` restored than with all of `now`, marks included. An
    /// item neither list holds keeps what it has.
    fn items_differ(&self, inst: &Rc<RefCell<Instance>>, exts: &Exts, then: &[Stored], now: &[Stored]) -> bool {
        then.iter().chain(now).any(|(owner, slot, _)| {
            let held = held_by(inst, exts, *owner).borrow().globals[*slot].clone();
            let of = |list: &[Stored]| {
                (list.iter().find(|(o, s, _)| (o, s) == (owner, slot))).map_or(held.clone(), |(.., v)| v.clone())
            };
            let (then, now) = (of(then), of(now));
            !(owner.is_none() && self.callers_view_wins(&held, Reader::RequestPage))
                && (!same_kept(&then, &now) || owner.is_none() && holds_unkept(&now))
        })
    }

    /// Whether the data item `held` keeps the view the caller gave it (`SetTableView`, or the record of `Report.Run`/`RunModal`) over
    /// what an earlier run stored. The view wins on the page and an OK stores it (corpus:"LT Y86 Filter Tests" Y86_StoredFilter_*;
    /// corpus:"LT P147 SaveValues Filter"/P147_Filter_SetTableViewVsStored).
    /// Microsoft's "Suggest Fin. Charge Memo Lines" (SaveValues) is run once per memo with that memo as the record.
    /// Without a shown page an empty view wins too (corpus PR 2736 "RPT SVX Dataset Tests"/SaveAs_AfterSetTableViewUnfiltered);
    /// the request page route is not measured for an empty view.
    fn callers_view_wins(&self, held: &Value, reader: Reader) -> bool {
        matches!(held, Value::Record(r) if (reader == Reader::Unshown || !r.borrow().filters.is_empty())
            && self.report.view_filters_of(r).is_some())
    }

    /// The report variable of a run took stored values at its first use and goes on with what it holds, whatever is stored `now`.
    /// That rests on assumption `report-ext-save-values` where it shows: another run stored in between, the variable is one of an
    /// extension, or a DeleteAll took the stored value. The caller's value over a stored one is pinned (`take_stored_values`, P147).
    fn assume_kept(&mut self, inst: &Rc<RefCell<Instance>>, exts: &Exts, now: &Saved) {
        let Some(then) = self.taken_of(inst).map(|t| t.stored.clone()) else {
            return;
        };
        let object = inst.borrow().object;
        let holds = |owner: Option<usize>, slot: usize, v: &Value| {
            Self::same_value(&held_by(inst, exts, owner).borrow().globals[slot], v)
        };
        let shows = |(owner, slot, v): &Stored| {
            !matches!(v, Value::Record(_))
                && self.changes_run(object, *owner)
                && !holds(*owner, *slot, v)
                && (owner.is_some()
                    || !(then.iter()).any(|(o, s, t)| (*o, *s) == (*owner, *slot) && Self::same_value(t, v)))
        };
        let mut shown = now.iter().any(shows);
        for (owner, slot, v) in then.iter() {
            let gone = !matches!(v, Value::Record(_))
                && self.changes_run(object, *owner)
                && !(now.iter()).any(|(o, s, _)| (o, s) == (owner, slot));
            // A variable that holds its first value shows the same as one that never took a stored value.
            shown |=
                gone && holds(*owner, *slot, v) && !self.shows_already(object, &Saved::default(), *owner, *slot, v);
        }
        if shown {
            self.rests_on_stored(inst);
        }
    }

    /// Puts the stored values `saved` into the variables of `inst` and of its extensions `exts`. A report variable that took them
    /// at its first use takes only the filters of its data items here.
    fn restore_values(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        exts: &Exts,
        saved: Saved,
        reader: Reader,
    ) -> Result<(), Signal> {
        let object = inst.borrow().object;
        self.assume_kept(inst, exts, &saved);
        let taken = self.taken_of(inst).is_some();
        if saved.assumed {
            self.rests_on_stored(inst);
        }
        for (owner, slot, v) in saved.values {
            let filters = matches!(v, Value::Record(_));
            if taken && !filters && self.changes_run(object, owner) {
                continue;
            }
            let holder = held_by(inst, exts, owner);
            if reader == Reader::ParametersPage {
                // The filters stay as before: no cell shows them there.
                if filters || Self::same_value(&holder.borrow().globals[slot], &v) {
                    continue;
                }
                self.rests_on_stored(inst);
            }
            let held = holder.borrow().globals[slot].clone();
            if owner.is_none() && reader != Reader::Page && filters && self.callers_view_wins(&held, reader) {
                continue;
            }
            if reader == Reader::Unshown {
                if !self.unshown_takes(&holder, owner.is_none(), slot, &v)? {
                    continue;
                }
                self.rests_on_stored(inst);
            }
            // A page extension's variable, or the page's protected one an extension binds: restored as the page's own
            // (corpus:"LT PnF SV Test"/Prepare, corpus:"LT PnF SV Test"/SaveValues_Ext_OkThenReopen, corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen).
            // A stored data item record is copied into the record the instance holds: a reportextension's triggers reach the base
            // data item through it (corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun, `ext line 1` in a run after a
            // saved one). What BC does not keep of it (`holds_unkept`) stays out.
            match (&held, &v) {
                (Value::Record(c), Value::Record(s)) if owner.is_none() => {
                    let mut stored = s.borrow().clone();
                    (stored.marks, stored.marked_only, stored.field_descending) = (Vec::new(), false, 0);
                    // The record of this run keeps the connection it was opened under in this run.
                    stored.crm_opened = c.borrow().crm_opened.clone();
                    *c.borrow_mut() = stored;
                }
                _ => holder.borrow_mut().globals[slot] = detached(&v),
            }
        }
        Ok(())
    }
}
