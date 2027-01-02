//! How a start trigger of a report instance ended when a rule ran it and then leaves the answer to the save
//! (`save_record_argument.rs`): OnInitReport or the request page's OnInit. The step of the same SaveAs that would run the trigger takes
//! this end instead. No end outlives its SaveAs: a later start of the report variable runs the trigger as if that save had not run it.
//! Entry points: `with_kept_ends` (a SaveAs to a stream), `keep_end` (the rule), `take_init_end` (`report_init`) and
//! `take_page_init_end` (`request_page_init_unshown`).

use super::*;
use al_builtins::assumptions::{self, Assumption};

/// The trigger and its end.
#[derive(Debug)]
pub(crate) enum End {
    /// OnInitReport: whether it quit the report, or what it raised.
    Init(Result<bool, Signal>),
    /// The request page's OnInit, which raised this.
    PageInit(Signal),
}

/// An end and the report instance it belongs to.
#[derive(Debug)]
pub(crate) struct KeptEnd {
    inst: std::rc::Weak<RefCell<Instance>>,
    end: End,
}

impl Session {
    /// Runs one SaveAs with ends of its own, also inside a trigger of another. An OnInitReport whose end no step took is one the save
    /// without the rule does not run, so the pass is marked.
    pub(super) fn with_kept_ends<T>(&mut self, save: impl FnOnce(&mut Self) -> T) -> T {
        let outer = std::mem::take(&mut self.report.kept_ends);
        let result = save(self);
        let left = std::mem::replace(&mut self.report.kept_ends, outer);
        if left.iter().any(|k| matches!(k.end, End::Init(_))) {
            assumptions::assume(Assumption::SaveasRecordArgument);
        }
        result
    }

    pub(super) fn keep_end(&mut self, inst: &Inst, end: End) {
        let inst = Rc::downgrade(inst);
        self.report.kept_ends.push(KeptEnd { inst, end });
    }

    pub(super) fn take_init_end(&mut self, inst: &Inst) -> Option<Result<bool, Signal>> {
        match self.take_end(inst, |e| matches!(e, End::Init(_)))? {
            End::Init(r) => Some(r),
            End::PageInit(_) => None,
        }
    }

    pub(super) fn take_page_init_end(&mut self, inst: &Inst) -> Option<Signal> {
        match self.take_end(inst, |e| matches!(e, End::PageInit(_)))? {
            End::PageInit(s) => Some(s),
            End::Init(_) => None,
        }
    }

    fn take_end(&mut self, inst: &Inst, of: fn(&End) -> bool) -> Option<End> {
        let kept = &mut self.report.kept_ends;
        let at = (kept.iter()).position(|k| k.inst.as_ptr() == Rc::as_ptr(inst) && of(&k.end))?;
        Some(kept.remove(at).end)
    }
}
