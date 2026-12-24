use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::RtType;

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

/// Whether the OK close of a request page stores an own variable of type `ty` of a reportextension that changes the run, and the
/// next run's page and triggers read it: Boolean and Text (corpus:"LT CH Report Leads"/SaveValues_ExtensionFields_SecondRun).
fn ext_ok_stores(ty: &RtType) -> bool {
    matches!(ty, RtType::Boolean | RtType::Text(_))
}

/// The value types of a reportextension's variable whose SaveValues closes are measured (assumption `report-ext-save-values`).
fn ext_close_measured(ty: &RtType) -> bool {
    ext_ok_stores(ty)
        || matches!(
            ty,
            RtType::Integer
                | RtType::Decimal
                | RtType::Date
                | RtType::DateTime
                | RtType::Option(_)
                | RtType::Enum(_)
                | RtType::Code(_)
                | RtType::Guid
        )
}

/// The value types for which a value a reportextension's procedure sets before the run is measured to win over the stored one.
fn ext_caller_measured(ty: &RtType) -> bool {
    matches!(ty, RtType::Boolean | RtType::Text(_))
}

impl Session {
    pub(in crate::pages) fn save_values(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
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

    /// A SaveValues request page that a reportextension changing the run extends: the close by SaveAsXml stores the values of the
    /// base and the extension, and the close by Cancel stores nothing (al-language-onprem/reports/layouts-saveas/
    /// corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun). The close by `close` (OK, an error, a page left open)
    /// is served where every control of such an extension has a pinned OK close (`ext_ok_stores`), shows a value whose store
    /// nothing can see (`ext_store_unseen`), or has a measured type on the measured shape (`ext_save_values_measured`: OK stores,
    /// an error and a page left open store nothing). A control without a variable (a group, a label, an expression) holds nothing
    /// to store.
    pub(in crate::pages) fn refuse_ext_save_values_close(&mut self, st: &St, close: &str) -> Result<(), Signal> {
        if !self.save_values(st) {
            return Ok(());
        }
        let engine = self.engine();
        let o = &engine.program.objects[st.borrow().object as usize];
        let changing = o.report.as_ref().map_or(&[][..], |r| r.extensions.as_slice());
        for c in o.page.iter().flat_map(|p| &p.controls) {
            let Some(e) = c.owner.filter(|e| changing.contains(e)) else {
                continue;
            };
            let served = match c.binding {
                ir::Binding::None => c.kind != ir::ControlKind::Field,
                ir::Binding::Caption | ir::Binding::Expr(_) => true,
                ir::Binding::Var(slot) => {
                    let ty = &engine.program.objects[e].globals[slot].ty;
                    if close == "OK" && ext_ok_stores(ty) || self.ext_store_unseen(st, e, slot) {
                        true
                    } else if self.ext_save_values_measured(st, e) && ext_close_measured(ty) {
                        assume(Assumption::ReportExtSaveValues);
                        true
                    } else {
                        false
                    }
                }
                ir::Binding::BaseVar(_) => {
                    close == "OK"
                        && matches!(c.prop(ir::EXT_MIRROR_SAVED_PROPERTY), Some(ir::PropVal::Lit(v)) if v == ir::EXT_MIRROR_SAVED_OK)
                }
                ir::Binding::Field(_) => false,
            };
            if !served {
                return unsupported(format!(
                    "a SaveValues request page that a reportextension changing the run extends, closed by {close} (not pinned)"
                ));
            }
        }
        Ok(())
    }

    /// The extension shape corpus pull request 2736 measured: `ext` is the one reportextension that changes the run, and it
    /// belongs to the report's own app.
    fn ext_save_values_measured(&self, st: &St, ext: usize) -> bool {
        let engine = self.engine();
        let report = &engine.program.objects[st.borrow().object as usize];
        report.report.as_ref().is_some_and(|r| r.extensions == [ext]) && engine.program.objects[ext].app == report.app
    }

    /// Whether the next request page shows the same value of the variable `slot` of extension `ext` if this close stores it and
    /// if it does not: the variable holds what is stored, or its first value where nothing is stored. `saved_values_committed` is
    /// what a rollback after an error goes back to, so both must agree.
    fn ext_store_unseen(&mut self, st: &St, ext: usize, slot: usize) -> bool {
        let engine = self.engine();
        let first = self.slot_default(&engine.program.objects[ext].globals[slot]);
        let held = self.owner_instance(st, Some(ext)).borrow().globals[slot].clone();
        let object = st.borrow().object;
        [&self.pages.saved_values, &self.pages.saved_values_committed]
            .into_iter()
            .all(|stored| {
                let next = stored
                    .get(&object)
                    .and_then(|values| values.iter().find(|(o, s, _)| (*o, *s) == (Some(ext), slot)))
                    .map_or(&first, |(_, _, v)| v);
                Self::same_values(std::slice::from_ref(&held), std::slice::from_ref(next))
            })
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
        self.pages.saved_values.insert(object, saved);
        Ok(())
    }

    pub(in crate::pages) fn restore_page_values(&mut self, st: &St) -> Result<(), Signal> {
        // The page `RunRequestPage` opens shows the defaults, not what an earlier OK stored
        // (corpus:"LT Y42 Rq Left Open"/RqOpen_RunRequestPage_SetValue `rrp log` `rp open text=init` after a
        // run that stored `prime`).
        if st.borrow().parameters_wanted {
            return Ok(());
        }
        let object = st.borrow().object;
        let mut saved = self.pages.saved_values.get(&object).cloned();
        if self.is_request_page(st) {
            saved = self.saved_through_row(st, saved)?;
        }
        self.note_put_back_open(object);
        let Some(saved) = saved else {
            return Ok(());
        };
        let Some(inst) = st.borrow().instance.clone() else {
            return Ok(());
        };
        // A request page's variables that the caller set before the run (`SetParameters`) keep those values: corpus
        // corpus:"RXP Precompiled DataItems" (Base Application's "Get Demand To Reserve"
        // has SaveValues and an earlier run confirmed another demand type; the later run still goes by the one
        // `SetParameters` gave, `All` included).
        let caller_set = self.is_request_page(st)
            && self
                .report
                .prepared
                .iter()
                .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, &inst)));
        let caller_written = self.caller_written(&inst);
        for (owner, slot, v) in saved {
            // A page extension's variable, or the page's protected one an extension binds: restored as the page's own
            // (corpus:"LT PnF SV Test"/Prepare, corpus:"LT PnF SV Test"/SaveValues_Ext_OkThenReopen, corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen).
            if let Some(e) = owner {
                let ext = self.owner_instance(st, owner);
                let written = self.caller_written(&ext);
                if self.is_request_page(st) && written.contains(&slot) {
                    // The caller's value stays over the stored one, as for the report's own variables.
                    if !written.contains(&crate::caller_writes::UNFOLLOWED)
                        && self.ext_save_values_measured(st, e)
                        && ext_caller_measured(&self.engine().program.objects[e].globals[slot].ty)
                    {
                        assume(Assumption::ReportExtSaveValues);
                        continue;
                    }
                    return unsupported(
                        "a stored request page value of a reportextension's variable that a procedure of the extension, called before the run, writes (not measured)",
                    );
                }
                ext.borrow_mut().globals[slot] = detached(&v);
                continue;
            }
            // A data item the caller gave a view (`SetTableView`, or the record of `Report.Run`/`RunModal`) keeps that view over the
            // filters stored from an earlier run. The view wins on the page and an OK stores it (corpus:"LT Y86 Filter Tests" Y86_StoredFilter_*;
            // corpus:"LT P147 SaveValues Filter"/P147_Filter_SetTableViewVsStored).
            // Microsoft's "Suggest Fin. Charge Memo Lines" (SaveValues) is run once per memo with that memo as the record.
            if self.is_request_page(st) && matches!(&v, Value::Record(_)) {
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
