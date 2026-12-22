use super::*;

/// What a SaveValues page stored: (owner, global slot, value).
type Stored = Vec<(Option<usize>, usize, Value)>;
use al_builtins::value::Instance;

type Inst = Rc<RefCell<Instance>>;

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
    /// `basis=Details showall=Yes`), and those of another report extension (corpus:"OBV Var Run
    /// Tests"/VarRunModal_NoDelete_NextVarRunShowsTheValues `Ext Note`; other types than Text await corpus-pr2464:"SRR Saved Row
    /// Tests"/SRR_ExtensionThatOnlyAddsFields_NextRunShowsThem, `Assumption::SavedRequestValuesRow`).
    pub(in crate::pages) fn var_slots(&self, st: &St) -> Vec<(Option<usize>, usize)> {
        let engine = self.engine();
        let request = self.is_request_page(st);
        let mut slots: Vec<(Option<usize>, usize)> = page_of(&engine, st)
            .controls
            .iter()
            .filter_map(|c| {
                if request {
                    return match (&c.binding, c.owner) {
                        (ir::Binding::Var(slot), None) => Some((None, *slot)),
                        (ir::Binding::Var(slot), Some(e)) => Some((Some(e), *slot)),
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
    /// the OK close when every control of a run-changing extension is one al-sema `ext_mirror` marks `EXT_MIRROR_SAVED_OK`,
    /// or, on the page of a run, one bound to the extension's own variable (awaits corpus-pr2464:"SRR Saved Row
    /// Tests"/SRR_ExtensionThatChangesTheRun_OkWritesRow).
    pub(in crate::pages) fn refuse_ext_save_values_close(&self, st: &St, close: &str) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let changing = o.report.as_ref().map_or(&[][..], |r| r.extensions.as_slice());
        let ok_measured = |c: &ir::Control| {
            close == "OK"
                && matches!(c.prop(ir::EXT_MIRROR_SAVED_PROPERTY), Some(ir::PropVal::Lit(v)) if v == ir::EXT_MIRROR_SAVED_OK)
        };
        let of_run = self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run);
        let ok_own_variable = |c: &ir::Control| {
            close == "OK"
                && of_run
                && matches!(c.binding, ir::Binding::Var(_))
                && c.prop(ir::EXT_MIRROR_SAVED_PROPERTY).is_none()
        };
        let extending: Vec<&ir::Control> = o.page.as_ref().map_or_else(Vec::new, |p| {
            p.controls
                .iter()
                .filter(|c| c.owner.is_some_and(|e| changing.contains(&e)) && !ok_measured(c))
                .collect()
        });
        if !extending.is_empty() && self.save_values(st) {
            if extending.iter().all(|c| ok_own_variable(c)) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SavedRequestValuesRow);
                return Ok(());
            }
            return unsupported(format!(
                "a SaveValues request page that a reportextension changing the run extends, closed by {close} (not pinned)"
            ));
        }
        Ok(())
    }

    /// Stores what the page's variable-bound controls hold; the OK of a request page also writes its Object Options row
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
        let main_wrote = self.main_wrote_row(object as usize, &saved);
        // Before the row is written: its commit keeps these values, so they stand with it after the run fails.
        self.pages.test_end_values.note_stored(object);
        self.pages.saved_values.insert(object, saved);
        if by_ok && self.is_request_page(st) {
            self.write_saved_row(st, true, main_wrote)?;
        }
        Ok(())
    }

    pub(in crate::pages) fn restore_page_values(&mut self, st: &St) -> Result<(), Signal> {
        // The page `Report.RunRequestPage` opens shows the defaults, not what an earlier OK stored
        // (corpus:"LT Y42 Rq Left Open"/RqOpen_RunRequestPage_SetValue `rrp log` `rp open text=init` after a
        // run that stored `prime`); a variable's shows the values of the standing row (`run_request_page.rs`).
        let wanted = st.borrow().parameters_wanted;
        if wanted
            && self.report.report_preview_pinned.last() != Some(&crate::state::ReportStart::RequestOnlyShowingSaved)
        {
            return Ok(());
        }
        let object = st.borrow().object;
        let Some(inst) = st.borrow().instance.clone() else {
            return Ok(());
        };
        let saved = if wanted {
            match self.caller_touched(&inst) {
                true => None,
                false => self.values_of_standing_row(object)?,
            }
        } else {
            let saved = self.pages.saved_values.get(&object).cloned();
            match self.is_request_page(st) {
                true => self.saved_through_row(st, saved)?,
                false => saved,
            }
        };
        self.note_put_back_open(object);
        let Some(saved) = saved else {
            return Ok(());
        };
        let exts = st.borrow().ext_instances.clone();
        self.apply_saved_values(&inst, &exts, self.is_request_page(st), saved);
        Ok(())
    }

    /// A run without a request page that reads the saved values (`reports.rs`, `unshown_reads_saved`): those of the standing
    /// row, on a report variable no procedure ran on and no `SetTableView` filtered (not measured with them).
    pub(crate) fn apply_saved_without_page(&mut self, base: &Inst, exts: &[(Inst, usize)]) -> Result<(), Signal> {
        if self.caller_touched(base) {
            return Ok(());
        }
        let object = base.borrow().object;
        let Some(mut saved) = self.values_of_standing_row(object)? else {
            return Ok(());
        };
        let exts: Vec<(usize, Inst)> = exts.iter().map(|(i, e)| (*e, i.clone())).collect();
        // An extension that does not change the run has no instance without a page, and the run cannot read its variables.
        saved.retain(|(owner, ..)| owner.is_none_or(|e| exts.iter().any(|(x, _)| *x == e)));
        self.apply_saved_values(base, &exts, true, saved);
        Ok(())
    }

    /// A procedure ran on the report instance before the run, or a `SetTableView` filtered one of its records.
    pub(super) fn caller_touched(&self, inst: &Inst) -> bool {
        let same = |w: &std::rc::Weak<RefCell<Instance>>| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst));
        self.report.prepared.iter().any(same)
            || inst
                .borrow()
                .globals
                .iter()
                .any(|v| matches!(v, Value::Record(r) if self.report.view_filters_of(r).is_some()))
    }

    /// Puts `saved` into the variables of `inst` and its extensions' instances `exts`. `request`: a report's request page.
    fn apply_saved_values(&mut self, inst: &Inst, exts: &[(usize, Inst)], request: bool, saved: Stored) {
        // A request page's variables that the caller set before the run (`SetParameters`) keep those values: corpus
        // corpus:"RXP Precompiled DataItems" (Base Application's "Get Demand To Reserve"
        // has SaveValues and an earlier run confirmed another demand type; the later run still goes by the one
        // `SetParameters` gave, `All` included). Which one wins in BC is assumed.
        let caller_set = request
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
        for (owner, slot, v) in saved {
            // A page extension's variable, or the page's protected one an extension binds: restored as the page's own
            // (corpus:"LT PnF SV Test"/Prepare, corpus:"LT PnF SV Test"/SaveValues_Ext_OkThenReopen, corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen).
            if let Some(e) = owner {
                let (_, ext) = exts
                    .iter()
                    .find(|(x, _)| *x == e)
                    .expect("an extension of the page has an instance");
                ext.borrow_mut().globals[slot] = detached(&v);
                continue;
            }
            // A data item the caller gave a view (`SetTableView`, or the record of `Report.Run`/`RunModal`) keeps that view over the
            // filters stored from an earlier run. The view wins on the page and an OK stores it (corpus:"LT Y86 Filter Tests" Y86_StoredFilter_*;
            // corpus:"LT P147 SaveValues Filter"/P147_Filter_SetTableViewVsStored).
            // Microsoft's "Suggest Fin. Charge Memo Lines" (SaveValues) is run once per memo with that memo as the record.
            if request && matches!(&v, Value::Record(_)) {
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
    }
}
