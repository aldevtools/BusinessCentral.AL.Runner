//! How a start trigger of a report instance ended when a rule ran it and then leaves the answer to the save
//! (`save_record_argument.rs`): OnInitReport or the request page's OnInit. The next step that would run the trigger on that instance
//! takes this end and does not run it a second time. Entry points: `keep_end` (the rule), `take_init_end` (`report_init`) and
//! `take_page_init_end` (`request_page_init_unshown`).

use super::*;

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
    pub inst: std::rc::Weak<RefCell<Instance>>,
    end: End,
}

impl Session {
    pub(super) fn keep_end(&mut self, inst: &Inst, end: End) {
        self.report.kept_ends.retain(|k| k.inst.strong_count() > 0);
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

    /// Whether the request page's OnInit ran on `inst` and its end still waits for the step that would run it.
    pub(super) fn page_init_end_is_kept(&self, inst: &Inst) -> bool {
        (self.report.kept_ends.iter()).any(|k| k.inst.as_ptr() == Rc::as_ptr(inst) && matches!(k.end, End::PageInit(_)))
    }

    fn take_end(&mut self, inst: &Inst, of: fn(&End) -> bool) -> Option<End> {
        let kept = &mut self.report.kept_ends;
        let at = (kept.iter()).position(|k| k.inst.as_ptr() == Rc::as_ptr(inst) && of(&k.end))?;
        Some(kept.remove(at).end)
    }
}
