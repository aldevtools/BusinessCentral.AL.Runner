use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{Instance, RtType};

use crate::caller_writes::{ExtWrite, ExtWrites};
use std::rc::Weak;

/// A request page that closed with stored values of a reportextension in play, and how.
pub(crate) struct ExtClose {
    pub(crate) inst: Weak<RefCell<Instance>>,
    /// The handler raised, in a RunModal.
    raised_modal: bool,
}

/// What a SaveValues page stored when it closed (`PageClients::saved_values`).
#[derive(Clone, Default)]
pub(crate) struct Saved {
    /// (owner, global slot, value) of each variable-bound control, the owner being the extension whose variable it is.
    values: Vec<(Option<usize>, usize, Value)>,
    /// The page showed other values when this was stored: a reader sees whether the store ran.
    moved: bool,
    /// A close that only assumption `report-ext-save-values` serves decided what is stored, and a reader sees it: whoever takes
    /// the values passes through the assumption, in a later test too.
    assumed: bool,
}

impl std::ops::Deref for Saved {
    type Target = Vec<(Option<usize>, usize, Value)>;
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

/// Whether a run or page sees no difference between the stored values `a` and `b`. A data item's record counts by its filters.
fn unseen_change(a: &Value, b: &Value) -> bool {
    match (a, b) {
        (Value::Record(a), Value::Record(b)) => [a, b]
            .into_iter()
            .all(|r| (r.borrow().filters.iter()).all(|f| f.group == crate::reports::ITEM_VIEW_GROUP)),
        _ => Session::same_value(a, b),
    }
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

/// What `writes` says of variable `slot` of extension `ext`.
fn ext_write_of(writes: &[(usize, Option<ExtWrites>)], ext: usize, slot: usize) -> ExtWrite {
    writes
        .iter()
        .find(|(e, _)| *e == ext)
        .and_then(|(_, w)| w.as_ref())
        .map_or(ExtWrite::Nothing, |w| w.of(slot))
}

type Exts = Vec<(usize, Rc<RefCell<Instance>>)>;

/// Who takes stored values: a page, a request page, or a run of a report that shows none.
#[derive(Clone, Copy, PartialEq)]
enum Reader {
    Page,
    RequestPage,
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
    /// stored filter of a data item of the report's own (`own`; "RPT SVX Writer Tests" StoredFilter_WithoutPage). Another type, and a
    /// filter of a data item of an extension, are refused.
    fn unshown_takes(&self, inst: &Rc<RefCell<Instance>>, own: bool, slot: usize, v: &Value) -> Result<bool, Signal> {
        let i = inst.borrow();
        if Self::unshown_same(&i, slot, v) {
            return Ok(false);
        }
        let item_filter = own && matches!(v, Value::Record(_));
        if !item_filter && !ext_type_measured(&self.engine.program.objects[i.object as usize].globals[slot].ty) {
            return unsupported(
                "a run without its request page, where an earlier run stored another value of a request page field of an unmeasured type, or a filter of a data item of a reportextension (not pinned)",
            );
        }
        assume(Assumption::ReportExtSaveValues);
        Ok(true)
    }

    /// Whether variable `slot` of `i` holds what the stored `v` would give it; a stored record without a filter of the user's own
    /// gives none.
    fn unshown_same(i: &Instance, slot: usize, v: &Value) -> bool {
        match v {
            Value::Record(_) => unseen_change(v, v),
            _ => Self::same_value(&i.globals[slot], v),
        }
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

    /// The stored values in a run of `inst` without its request page and without parameters, after that page's OnInit. A Run or
    /// RunModal, static or of a variable, and an Execute or SaveAs on a variable start from them as a RunModal with the page does
    /// (`restore_values`): corpus pull request 2736, "RPT SVX Writer Tests" RunWithoutPage, Write_RunWithoutPage, StaticRunWithoutPage,
    /// BuiltinReads_SaveAs and ExecuteWithoutParameters. A static SaveAs or Execute starts from the first values (StaticSaveAs,
    /// ExecuteWithoutParameters). A report without a stored value of an extension keeps what the variables hold (al-runner issue
    /// 11667).
    pub(crate) fn restore_values_unshown(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        start: crate::reports::UnshownStart,
    ) -> Result<(), Signal> {
        let object = inst.borrow().object;
        let exts: Exts = (inst.borrow().exts.iter())
            .map(|(e, i)| (*e as usize, i.clone()))
            .collect();
        let writes = self.ext_written(&exts);
        let Some(stored) = self.pages.saved_values.get(&object).cloned() else {
            return Ok(());
        };
        let engine = self.engine();
        let changing =
            (engine.program.objects[object as usize].report.as_ref()).map_or(&[][..], |r| r.extensions.as_slice());
        if !stored
            .iter()
            .any(|(owner, ..)| owner.is_some_and(|e| changing.contains(&e)))
        {
            return Ok(());
        }
        if start == crate::reports::UnshownStart::First {
            let differs = |(owner, slot, v): &(Option<usize>, usize, Value)| {
                !Self::unshown_same(&held_by(inst, &exts, *owner).borrow(), *slot, v)
            };
            if stored.iter().any(differs) {
                assume(Assumption::ReportExtSaveValues);
            }
            return Ok(());
        }
        let Some(stored) = self.saved_through_row(object, Some(stored))? else {
            return Ok(());
        };
        self.note_put_back_open(object);
        self.restore_values(inst, &exts, stored, &writes, Reader::Unshown)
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
            Some((_, _, stored)) => unseen_change(stored, v),
            None => {
                let engine = self.engine();
                let first = self.slot_default(&engine.program.objects[owner.unwrap_or(object as usize)].globals[slot]);
                unseen_change(&first, v)
            }
        }
    }

    /// The variables of `exts` that were written before the run; their writes are not noted any more.
    fn ext_written(&mut self, exts: &Exts) -> Vec<(usize, Option<ExtWrites>)> {
        exts.iter().map(|(e, inst)| (*e, self.take_ext_writes(inst))).collect()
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
        let saved: Vec<(Option<usize>, usize, Value)> = self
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
        let moved = before.assumed
            || !(saved.iter()).all(|(owner, slot, v)| self.shows_already(object, &before, *owner, *slot, v));
        let saved = Saved {
            values: saved,
            moved,
            assumed: false,
        };
        self.pages.saved_values.insert(object, saved);
        Ok(())
    }

    pub(in crate::pages) fn restore_page_values(&mut self, st: &St) -> Result<(), Signal> {
        let exts = st.borrow().ext_instances.clone();
        let ext_written = self.ext_written(&exts);
        // The page `RunRequestPage` opens shows the defaults, not what an earlier OK stored
        // (corpus:"LT Y42 Rq Left Open"/RqOpen_RunRequestPage_SetValue `rrp log` `rp open text=init` after a
        // run that stored `prime`).
        if st.borrow().parameters_wanted {
            return Ok(());
        }
        let object = st.borrow().object;
        let mut saved = self.pages.saved_values.get(&object).cloned();
        let reader = if self.is_request_page(st) {
            saved = self.saved_through_row(object, saved)?;
            Reader::RequestPage
        } else {
            Reader::Page
        };
        self.note_put_back_open(object);
        let Some(saved) = saved else {
            return Ok(());
        };
        let Some(inst) = st.borrow().instance.clone() else {
            return Ok(());
        };
        self.restore_values(&inst, &exts, saved, &ext_written, reader)
    }

    /// Puts the stored values `saved` into the variables of `inst` and of its extensions `exts`, except those the caller wrote.
    fn restore_values(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        exts: &Exts,
        saved: Saved,
        ext_written: &[(usize, Option<ExtWrites>)],
        reader: Reader,
    ) -> Result<(), Signal> {
        // A request page's variables that the caller set before the run (`SetParameters`) keep those values: corpus
        // corpus:"RXP Precompiled DataItems" (Base Application's "Get Demand To Reserve"
        // has SaveValues and an earlier run confirmed another demand type; the later run still goes by the one
        // `SetParameters` gave, `All` included). Which one wins in BC is assumed.
        let caller_set = reader != Reader::Page
            && self
                .report
                .prepared
                .iter()
                .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)));
        let caller_written = self
            .report
            .caller_writes
            .iter()
            .find(|(w, _)| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
            .map(|(_, slots)| slots.clone())
            .unwrap_or_default();
        if saved.assumed {
            assume(Assumption::ReportExtSaveValues);
        }
        for (owner, slot, v) in saved.values {
            // A page extension's variable, or the page's protected one an extension binds: restored as the page's own
            // (corpus:"LT PnF SV Test"/Prepare, corpus:"LT PnF SV Test"/SaveValues_Ext_OkThenReopen, corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen).
            if let Some(e) = owner {
                // What was really written before the run stays over the stored value, a default value too (corpus pull request
                // 2736, "RPT SVX Types Tests" Caller_RunModal_AfterOk_AllTypes, _TypeDefaults and _OneType).
                let ext = held_by(inst, exts, owner);
                if ext_type_measured(&self.engine().program.objects[e].globals[slot].ty) {
                    let held = ext.borrow().globals[slot].clone();
                    match ext_write_of(ext_written, e, slot) {
                        ExtWrite::Written => {
                            if !Self::same_value(&held, &v) {
                                assume(Assumption::ReportExtSaveValues);
                            }
                            continue;
                        }
                        ExtWrite::Unsure if !Self::same_value(&held, &v) => {
                            return unsupported(
                                "a reportextension's request page variable that a builtin gave the value it held, before a run with another stored value (not pinned)",
                            );
                        }
                        ExtWrite::HandedBack if !Self::same_value(&held, &v) => {
                            assume(Assumption::ReportExtSaveValues);
                        }
                        ExtWrite::HandedBack | ExtWrite::Unsure | ExtWrite::Nothing => {}
                    }
                }
                if reader != Reader::Unshown || self.unshown_takes(&ext, false, slot, &v)? {
                    ext.borrow_mut().globals[slot] = detached(&v);
                }
                continue;
            }
            // A data item the caller gave a view (`SetTableView`, or the record of `Report.Run`/`RunModal`) keeps that view over the
            // filters stored from an earlier run. The view wins on the page and an OK stores it (corpus:"LT Y86 Filter Tests" Y86_StoredFilter_*;
            // corpus:"LT P147 SaveValues Filter"/P147_Filter_SetTableViewVsStored).
            // Microsoft's "Suggest Fin. Charge Memo Lines" (SaveValues) is run once per memo with that memo as the record.
            if reader != Reader::Page && matches!(&v, Value::Record(_)) {
                if let Value::Record(cur) = &inst.borrow().globals[slot] {
                    if !cur.borrow().filters.is_empty() && self.report.view_filters_of(cur).is_some() {
                        continue;
                    }
                }
            }
            if caller_set && !matches!(v, Value::Record(_)) && caller_written.contains(&slot) {
                // The caller's value stays over the stored one (corpus:"LT P147 SaveValues Tests":
                // P147_Text_StoredVsCaller_Ok, P147_Boolean_CallerFalseOverStoredTrue, P147_Option_CallerSelectedOverStoredAll).
                // A control whose variable no procedure of the report writes keeps the stored value, and the stored values are restored
                // before the request page's OnOpenPage (corpus:"LT SVO Tests":
                // SaveValues_OpenPageRecompute_SecondRunOrder, SaveValues_CallerProcedureOnly_EditableFalse_SecondRun `other=[o1]`).
                // Only the writes of the procedures the caller ran count (`Session::note_caller_writes`; corpus:"LT SVO Tests" case 2, `run3 no SetLoc`).
                continue;
            }
            if reader == Reader::Unshown && !self.unshown_takes(inst, true, slot, &v)? {
                continue;
            }
            // A stored data item record is copied into the record the instance holds: a reportextension's triggers reach the base
            // data item through it (corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun, `ext line 1` in a run after a
            // saved one).
            let cur = inst.borrow().globals[slot].clone();
            match (&cur, &v) {
                (Value::Record(c), Value::Record(s)) => {
                    let mut stored = s.borrow().clone();
                    // The record of this run keeps the connection it was opened under in this run.
                    stored.crm_opened = c.borrow().crm_opened.clone();
                    *c.borrow_mut() = stored;
                }
                _ => inst.borrow_mut().globals[slot] = detached(&v),
            }
        }
        Ok(())
    }
}
