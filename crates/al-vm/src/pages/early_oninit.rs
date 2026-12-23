//! OnInit at a setting that is the first use of a new Page variable: which settings a corpus case pins, and where the time
//! OnInit ran at can be seen. Entry points: `page_var_setting`, `settle_early_oninit`, `count_call`.

use super::page_var_view::global_root;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// OnInit of a Page variable ran at a setting no case pins, and nothing ran since that could see it.
#[derive(Debug)]
pub(crate) struct EarlyOnInit {
    page: std::rc::Weak<RefCell<PageState>>,
    /// `MemStore::writes` after OnInit.
    writes: u64,
}

impl Session {
    /// A setting of a Page variable, written or read, is a use of it: the first one builds the page and runs its OnInit, before
    /// the setting applies. `pinned`: `SetRecord` (corpus:"LT PgVar Tests"/PageVar_MethodCallBeforeRun, `afterSetRecord = I`), a read of
    /// `LookupMode` (corpus:"W2 Init Tests"/PageVariable_LookupModeDefault, `log = OnInit;`) and `Editable`, whose OnInit does not see
    /// the value set before it (corpus:"LT PnD Page Editable"/ViewModePage_GivenEditableTrue, `onInit = No`).
    ///
    /// A written `LookupMode`, `SetTableView` and `Caption` are pinned only where the time cannot be seen
    /// (corpus:"ELK Empty Lookup Tests"/Instance_LookupMode_Empty_PkFg0: only settings of the variable stand between the first
    /// one and the run). It is seen, and is assumption `modal-handler-error-close-outside-lookup`, when OnInit raises, names the
    /// page the setting changes or writes a table, and when code runs before the variable's next use ([`Self::count_call`],
    /// [`Self::settle_early_oninit`]).
    pub(super) fn page_var_setting(&mut self, st: &St, pinned: bool) -> Result<(), Signal> {
        if !self.page_var_not_shown(st) {
            return Ok(());
        }
        if st.borrow().inited {
            if pinned {
                self.settle_early_oninit(st);
            }
            return Ok(());
        }
        if pinned || !self.declares_or_ext_declares(st, "oninit") {
            return self.construct_page(st).map(drop);
        }
        let writes = self.store.writes();
        let names_page = self.oninit_names_page(st);
        let built = self.construct_page(st);
        if built.is_err() || names_page || self.store.writes() != writes || self.pages.early_oninit.is_some() {
            assume(Assumption::ModalHandlerErrorCloseOutsideLookup);
        } else {
            self.pages.early_oninit = Some(EarlyOnInit {
                page: Rc::downgrade(st),
                writes,
            });
        }
        built.map(drop)
    }

    /// The variable's next use that runs OnInit in a pinned case: from here on its time cannot be seen. Rows written since the
    /// setting may be what OnInit read.
    pub(crate) fn settle_early_oninit(&mut self, st: &St) {
        let early = &mut self.pages.early_oninit;
        if let Some(e) = early.take_if(|e| std::ptr::eq(e.page.as_ptr(), Rc::as_ptr(st)))
            && self.store.writes() != e.writes
        {
            assume(Assumption::ModalHandlerErrorCloseOutsideLookup);
        }
    }

    /// Counts a routine call. One that runs after an early OnInit, before the variable's next use, can see what OnInit did.
    pub(crate) fn count_call(&mut self) {
        self.calls_made += 1;
        if self.pages.early_oninit.take().is_some() {
            assume(Assumption::ModalHandlerErrorCloseOutsideLookup);
        }
    }

    /// Whether OnInit names `CurrPage` or `Rec`, or calls a routine that may; one of a page extension counts as naming them.
    fn oninit_names_page(&self, st: &St) -> bool {
        let page = page_of(&self.engine, st);
        let own = st.borrow().object as usize;
        let object = &self.engine.program.objects[own];
        let slots = [Some(page.curr_page_slot), object.rec_slot, object.xrec_slot];
        let mut oninit = page.triggers.iter().filter(|(n, _)| n == "oninit");
        page.ext_triggers.iter().any(|(n, _, _)| n == "oninit")
            || oninit.any(|&(_, r)| names_any(object.routines[r].body.stmts(), own, &slots))
    }
}

/// Whether `body` names a global slot of `slots`, or calls a routine of `own` or one it cannot tell.
fn names_any(body: &[al_ir::Stmt], own: usize, slots: &[Option<usize>]) -> bool {
    use al_ir::Expr;
    let mut names = false;
    al_ir::types::for_each_expr_post(body, &mut |e| match e {
        Expr::InterfaceCall { .. } | Expr::ThisInstance | Expr::BaseInstance => names = true,
        Expr::Call { object, .. } if *object == own => names = true,
        _ => {
            let mut note = |p: &al_ir::Place| names |= global_root(p).is_none_or(|g| g.is_some() && slots.contains(&g));
            match e {
                Expr::Load(p) => note(p),
                _ => al_ir::types::expr_refs(e, &mut note),
            }
        }
    });
    names
}
