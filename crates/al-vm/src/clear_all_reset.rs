//! The one owner of "`ClearAll()` stores the defaults into the global slots of an instance". Every route of ClearAll
//! (the running object's own instance, the page extensions of a page, the base page of a page extension, the other
//! instances of a table and its extension) stores through `Session::clear_all_store`, and that takes an [`Unwatched`]:
//! the proof that no running call holds one of the instance's globals as a parameter (`Session::watch_covers`). Only
//! `Session::clear_all_unwatched` makes one, so a route cannot reset an instance without asking the alias watch.

use super::*;

/// An instance whose globals no running call watches, as `Session::clear_all_unwatched` found it. The field is private:
/// no other module can make one.
pub(crate) struct Unwatched<'a>(&'a Rc<RefCell<Instance>>);

/// What `clear_all_store` does with a global that holds a temporary record.
#[derive(Clone, Copy)]
pub(crate) enum TempRecords<'a> {
    /// The running object's own instance: the fresh value keeps the temporary table (`keep_temp_table`); of an array
    /// only in these slots.
    KeepTables(&'a [usize]),
    /// Another instance: not pinned, refused with this text.
    Refuse(&'static str),
}

impl Session {
    /// `instance` as the target of a ClearAll in frame `f`, which resets all its globals: refused while a running
    /// procedure got one of them by var (`watch_covers`; not pinned).
    pub(crate) fn clear_all_unwatched<'a>(
        &self,
        instance: &'a Rc<RefCell<Instance>>,
        f: &Frame,
    ) -> Result<Unwatched<'a>, Signal> {
        self.unwatched(instance, Some(f), "(ClearAll of it is not pinned)")
    }

    /// Before any other reset of all globals of `instance` (the instance a codeunit variable of a ClearAll owner holds,
    /// a report variable cleared after its run, the table globals of a record): no code names the globals, so a pinned
    /// scalar keeps main's answer; refused while a running procedure holds one as a MockGraphQuery parameter (not
    /// measured, `dotnet/mock_param.rs`).
    pub(crate) fn reset_unwatched(&self, instance: &Rc<RefCell<Instance>>) -> Result<(), Signal> {
        self.unwatched(instance, None, "(a reset of its instance is not pinned)")
            .map(|_| ())
    }

    /// A report variable goes back to a fresh instance's globals (the citations are at the callers, `reports.rs` and
    /// `reports/running.rs`).
    pub(crate) fn report_clear(&mut self, inst: &Rc<RefCell<Instance>>) -> Result<(), Signal> {
        self.reset_unwatched(inst)?;
        let object = inst.borrow().object as usize;
        let fresh = self.instance(object);
        let globals = std::mem::take(&mut fresh.borrow_mut().globals);
        inst.borrow_mut().globals = globals;
        inst.borrow_mut().rerun = true;
        inst.borrow_mut().exts.clear();
        // A cleared variable no longer rests on what a raised RunModal left.
        self.report
            .report_started
            .retain(|(w, h)| *h != crate::reports::running::Started::Raised || w.as_ptr() != Rc::as_ptr(inst));
        // A new instance has no Language and no FormatRegion.
        self.report
            .variable_culture
            .retain(|c| c.inst.as_ptr() != Rc::as_ptr(inst));
        self.report
            .request_captions
            .retain(|(w, ..)| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst)));
        Ok(())
    }

    fn unwatched<'a>(
        &self,
        instance: &'a Rc<RefCell<Instance>>,
        by: Option<&Frame>,
        why: &str,
    ) -> Result<Unwatched<'a>, Signal> {
        match (self.var_alias_watch.iter()).find(|w| self.watch_covers(w, instance, by)) {
            Some(w) => Err(self.alias_refusal(w.global, instance, why)),
            None => Ok(Unwatched(instance)),
        }
    }

    /// Stores the default of every global of `target` that is not in `keep`. The citations are at the callers.
    pub(crate) fn clear_all_store(
        &mut self,
        target: Unwatched<'_>,
        keep: &[usize],
        temp: TempRecords<'_>,
    ) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let object = target.0.borrow().object as usize;
        let o = &engine.program.objects[object];
        let fresh = self.cleared_slot_defaults(&o.globals);
        self.note_request_page_source(object, &fresh);
        // The running instance is in `seen` first: it can hold itself.
        let mut seen = vec![Rc::as_ptr(target.0)];
        for (i, mut v) in fresh.into_iter().enumerate() {
            // `xRec` gets a new record, as before; the globals its table has stay with the record variable
            // (corpus-pr2811:"COL ASO Twice Tests"/XRecGlobals_AfterClearAllInOnModify).
            if !keep.contains(&i) && Some(i) != o.xrec_slot {
                let old = target.0.borrow().globals[i].clone();
                self.reset_held(&o.globals[i].ty, &old, &mut v, &mut seen)?;
            }
            let mut inst = target.0.borrow_mut();
            if keep.contains(&i) || crate::shared_elements::reset_keeps(o, i, &inst.globals[i]) {
                continue;
            }
            match temp {
                TempRecords::KeepTables(arrays) => {
                    if !matches!(v, Value::Array(_)) || arrays.contains(&i) {
                        crate::interp::keep_temp_table(&inst.globals[i], &v);
                    }
                }
                TempRecords::Refuse(text) => {
                    if matches!(&inst.globals[i], Value::Record(r) if r.borrow().temporary) {
                        return Err(Signal::Unsupported(text.into()));
                    }
                }
            }
            al_builtins::stream_cleared::keep_through_clear_all(&inst.globals[i], &v);
            inst.globals[i] = v;
        }
        Ok(())
    }
}
