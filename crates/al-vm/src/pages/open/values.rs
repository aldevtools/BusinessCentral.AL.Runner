use super::*;

/// A stored request page value that shares nothing with the page it came from or goes to: a data item's record is copied, so
/// filters the report body sets after the page closed do not change what is stored, and an edit on a later page does not change
/// it before an OK (al-runner issue 6065). Other values are copied as they are.
fn detached(v: &Value) -> Value {
    match v {
        Value::Record(r) => Value::Record(Rc::new(RefCell::new(r.borrow().clone()))),
        v => v.clone(),
    }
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
    /// corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun). The close by `close` (OK, an error) is not pinned, except
    /// the OK close when every control of a run-changing extension is one al-sema `ext_mirror` marks `EXT_MIRROR_SAVED_OK`.
    pub(in crate::pages) fn refuse_ext_save_values_close(&self, st: &St, close: &str) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let changing = o.report.as_ref().map_or(&[][..], |r| r.extensions.as_slice());
        let ok_measured = |c: &ir::Control| {
            close == "OK"
                && matches!(c.prop(ir::EXT_MIRROR_SAVED_PROPERTY), Some(ir::PropVal::Lit(v)) if v == ir::EXT_MIRROR_SAVED_OK)
        };
        let extended = o.page.as_ref().is_some_and(|p| {
            p.controls
                .iter()
                .any(|c| c.owner.is_some_and(|e| changing.contains(&e)) && !ok_measured(c))
        });
        if extended && self.save_values(st) {
            return unsupported(format!(
                "a SaveValues request page that a reportextension changing the run extends, closed by {close} (not pinned)"
            ));
        }
        Ok(())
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
        if !by_ok && !self.is_request_page(st) {
            self.pages.saved_values_not_by_ok = true;
        }
        self.pages.saved_values.insert(object, saved);
        Ok(())
    }

    /// A Function-isolation checkpoint is taken (al-testrun `isolation::Checkpoint`): gives whether no SaveValues page has
    /// stored values, the state [`Session::forget_page_values`] needs, and starts counting the closes other than OK and the
    /// pages taken back anew.
    pub fn begin_page_values_checkpoint(&mut self) -> bool {
        self.pages.saved_values_not_by_ok = false;
        self.pages.saved_values_forgotten.clear();
        self.pages.saved_values.is_empty() && self.pages.saved_values_committed.is_empty()
    }

    /// The end of a test under TestIsolation = Function (al-runner's own runner, BC's TestRunnerHub with
    /// RequiredTestIsolation = Function) takes back what the pages stored: the next test opens them without the values
    /// (assumption `page-save-values-function-isolation`). The caller checked that the checkpoint held none
    /// ([`Session::begin_page_values_checkpoint`]). A request page's values stay (their rows are in the database, which the
    /// checkpoint restores). Once a page closed by something other than OK stored values since the checkpoint, nothing is taken
    /// back: that store is not measured, so main's result stands.
    pub fn forget_page_values(&mut self) {
        if self.pages.saved_values_not_by_ok {
            return;
        }
        let objects = &self.engine.program.objects;
        // The shape measured: a page without a source table (a report's request page is not one).
        let pages = |o: &u32| {
            let object = &objects[*o as usize];
            object.report.is_none()
                && !object
                    .properties
                    .iter()
                    .any(|(k, _)| k.eq_ignore_ascii_case("SourceTable"))
        };
        self.pages
            .saved_values_forgotten
            .extend(self.pages.saved_values.keys().filter(|o| pages(o)));
        self.pages
            .saved_values_forgotten
            .extend(self.pages.saved_values_committed.keys().filter(|o| pages(o)));
        self.pages.saved_values.retain(|o, _| !pages(o));
        self.pages.saved_values_committed.retain(|o, _| !pages(o));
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
        let Some(saved) = saved else {
            // Without the end of an earlier test taking its stored values back, main would show them.
            if self.pages.saved_values_forgotten.contains(&object) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageSaveValuesFunctionIsolation);
            }
            return Ok(());
        };
        let Some(inst) = st.borrow().instance.clone() else {
            return Ok(());
        };
        // A request page's variables that the caller set before the run (`SetParameters`) keep those values: corpus
        // corpus:"RXP Precompiled DataItems" (Base Application's "Get Demand To Reserve"
        // has SaveValues and an earlier run confirmed another demand type; the later run still goes by the one
        // `SetParameters` gave, `All` included). Which one wins in BC is assumed.
        let caller_set = self.is_request_page(st)
            && self
                .report
                .prepared
                .iter()
                .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, &inst)));
        let caller_written = self
            .report
            .caller_writes
            .iter()
            .find(|(w, _)| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, &inst)))
            .map(|(_, slots)| slots.clone())
            .unwrap_or_default();
        for (owner, slot, v) in saved {
            // A page extension's variable, or the page's protected one an extension binds: restored as the page's own
            // (corpus:"LT PnF SV Test"/Prepare, corpus:"LT PnF SV Test"/SaveValues_Ext_OkThenReopen, corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen).
            if owner.is_some() {
                let ext = self.owner_instance(st, owner);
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
                    let stored = s.borrow().clone();
                    *c.borrow_mut() = stored;
                }
                _ => inst.borrow_mut().globals[slot] = detached(&v),
            }
        }
        Ok(())
    }
}
