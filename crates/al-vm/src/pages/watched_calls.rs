//! The calls BC's client answers (dialogs, page methods, report runs) that the triggers of a ListPart with a page extension's
//! OnAfterGetRecord make while the part reads its rows again after its host asked `CurrPage.Update(false)`
//! (`part_refill_from_host.rs`): recorded while such a read runs, each sorted by what it is, and checked against the calls
//! the cells measure there. Entry points: `Session::watching_client_calls`, `Session::note_dialog_call`,
//! `Session::note_dialog_handled`, `Session::note_page_method_call`, `Session::note_report_call`, `Session::note_report_run_start`.
use super::*;
use al_builtins::page_op::PageOp;

/// The calls recorded while a refilled part with an extension's OnAfterGetRecord reads (`PageClients::watched_calls`).
pub(crate) struct WatchedCalls {
    /// The part that reads: a page method counts as the part's own only on it.
    part: *const RefCell<PageState>,
    calls: Vec<ClientCall>,
}

/// A call BC's client answers, as the watch records it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ClientCall {
    /// A dialog of `kind`; `handled` once a handler function of the test took it (`ui.rs` `dispatch_ui_returning`).
    Dialog { kind: UiKind, handled: bool },
    /// A page method on a page, the reading part (`on_part`) or another, with its arguments: `arg` the first when it is a
    /// Boolean, `count` how many.
    Page {
        op: PageOp,
        on_part: bool,
        arg: Option<bool>,
        count: usize,
    },
    /// A report run (`reports/transaction_world.rs` `report_enter_world`): `plain` for a report without a TransactionType that
    /// is processing-only or renders by an RDLC or Word layout (the cells' reports 89361, 89362 and 89363),
    /// `static_run` once it started as `Report.Run(Id, false)` (`note_report_run_start`).
    Report { plain: bool, static_run: bool },
}

impl ClientCall {
    /// Whether the cells measure this call in the triggers of the reading part, served as the runner runs it anywhere:
    /// - a Message a handler takes: probe PR 2155 `WD_DayEffectHost_{OpenEdit,Trap,RunModal}_MessageOnce_At{Refill,Close}_*`
    ///   `R30;M(WD effect message on day 30);XE;`;
    /// - the part's `CurrPage.Update(false)`: `..._UpdateOnce_At{Refill,Close}_*` (no read more);
    /// - the part's `CurrPage.Editable()` read: `..._EditableReadOnce_At{Refill,Close}_*` `R30;XG0;XE;`;
    /// - `Report.Run(Id, false)` of a report without a TransactionType: processing-only (`..._ReportOnce_At{Refill,Close}_*`
    ///   `R30;XP;XE;`), or one that renders by an RDLC or Word layout, run without output as anywhere (assumption
    ///   `report-run-without-output`; `..._{Rdlc,Word}ReportOnce_At{Refill,Close}_*` `R30;XPR;XE;`, `R30;XPW;XE;`).
    ///
    /// Each kind is measured at every read the part makes: the refill, the close read, and the close read after either exit of a
    /// modal handler (2155 `..._{Update,EditableRead,Report,RdlcReport,WordReport}Once_AtClose_By{Cancel,HandlerError}` and
    /// `..._MessageOnce_AtClose_ByCancel`; probe PR 2185 `..._RunModal_MessageOnce_AtClose_ByHandlerError`
    /// `R30;M(WD effect message on day 30);XE;`).
    fn measured(self) -> bool {
        match self {
            ClientCall::Dialog { kind, handled } => kind == UiKind::Message && handled,
            ClientCall::Page {
                op,
                on_part,
                arg,
                count,
            } => {
                on_part
                    && match op {
                        PageOp::PageUpdate => count == 1 && arg == Some(false),
                        PageOp::PageEditable => count == 0,
                        _ => false,
                    }
            }
            ClientCall::Report { plain, static_run } => plain && static_run,
        }
    }

    /// The call, for a refusal.
    fn describe(self) -> String {
        match self {
            ClientCall::Dialog { kind, handled: true } => format!("a {}", kind.label()),
            ClientCall::Dialog { kind, handled: false } => format!("a {} no handler took", kind.label()),
            ClientCall::Page { op, on_part, count, .. } => {
                let on = if on_part { "the part" } else { "another page" };
                format!("the page method {} with {count} argument(s) on {on}", op.name())
            }
            ClientCall::Report { .. } => {
                "a report run other than Report.Run(Id, false) of a processing-only, RDLC or Word report without a TransactionType"
                    .into()
            }
        }
    }
}

impl Session {
    /// Runs `reads` of `part` with its calls of the client recorded, and answers the first call no cell measures there. A
    /// read inside it records into its own list, kept for the outer read too.
    pub(super) fn watching_client_calls(
        &mut self,
        part: &St,
        reads: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> (Result<(), Signal>, Option<String>) {
        let mine = WatchedCalls {
            part: Rc::as_ptr(part),
            calls: Vec::new(),
        };
        let outer = self.pages.watched_calls.replace(mine);
        let r = reads(self);
        let mine = std::mem::replace(&mut self.pages.watched_calls, outer).map_or_else(Vec::new, |w| w.calls);
        if let Some(outer) = self.pages.watched_calls.as_mut() {
            outer.calls.extend(mine.iter().copied());
        }
        let unmeasured = mine.into_iter().find(|c| !c.measured()).map(ClientCall::describe);
        (r, unmeasured)
    }

    fn note_client_call(&mut self, call: ClientCall) {
        if let Some(w) = self.pages.watched_calls.as_mut() {
            w.calls.push(call);
        }
    }

    /// A dialog of `kind` starts (`ui.rs` `dispatch_ui_returning`).
    pub(crate) fn note_dialog_call(&mut self, kind: UiKind) {
        self.note_client_call(ClientCall::Dialog { kind, handled: false });
    }

    /// A handler function of the test takes the dialog `note_dialog_call` recorded last.
    pub(crate) fn note_dialog_handled(&mut self) {
        if let Some(ClientCall::Dialog { handled, .. }) =
            self.pages.watched_calls.as_mut().and_then(|w| w.calls.last_mut())
        {
            *handled = true;
        }
    }

    /// A page method `op` starts on `recv` with `args` (`pageops.rs` `page_op`).
    pub(crate) fn note_page_method_call(&mut self, op: PageOp, recv: Option<&Value>, args: &[Value]) {
        let Some(w) = self.pages.watched_calls.as_ref() else {
            return;
        };
        let on_part = matches!(recv, Some(Value::TestPage(h)) if std::ptr::eq(Rc::as_ptr(st_of(h)), w.part));
        let arg = match args.first() {
            Some(Value::Boolean(b)) => Some(*b),
            _ => None,
        };
        self.note_client_call(ClientCall::Page {
            op,
            on_part,
            arg,
            count: args.len(),
        });
    }

    /// A report run starts (`reports/transaction_world.rs` `report_enter_world`); `plain` for a report without a TransactionType
    /// that is processing-only or renders by an RDLC or Word layout.
    pub(crate) fn note_report_call(&mut self, plain: bool) {
        self.note_client_call(ClientCall::Report {
            plain,
            static_run: false,
        });
    }

    /// The report `note_report_call` recorded last starts its triggers (`action_tally.rs` `note_report_start`): `run` for
    /// `Run` or `RunModal`, `window` when its request page opens. A static `Report.Run(Id, false)` is its own kind.
    pub(crate) fn note_report_run_start(&mut self, run: bool, window: bool) {
        let r = &self.report;
        let static_run = run && !window && !r.run_modal && !r.run_by_variable && !r.run_bare;
        if let Some(ClientCall::Report { static_run: s, .. }) =
            self.pages.watched_calls.as_mut().and_then(|w| w.calls.last_mut())
        {
            *s = static_run;
        }
    }
}
