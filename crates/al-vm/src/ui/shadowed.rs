//! Two handlers of one kind bound to one test: the first one listed in `[HandlerFunctions]` takes every call of its kind,
//! and the other one is reported as not executed when the test ends.
//!
//! Not in the pinned corpus. Assumption `shadowed-ui-handler` (al-runner issue 9712), from the probe of corpus PR 1710,
//! tests/al-language-isolation-probe/src/RpP9TwoHandlers.al, measured on BC 29.0 and, in the probe's review, on 27.5, 28.5
//! and 29.0: `'MsgH1,MsgH2'` and `'MsgH2,MsgH1'` with one and with two Messages (:57-83), neither handler called, in both
//! orders (:85-90, :113-118), `'CfmYes,CfmNo'` and `'CfmNo,CfmYes'` (:92-104). The Messages of the cells are raised by a
//! local procedure of the test codeunit that the test method calls (:46-55), the Confirms by the test method itself (:96,
//! :103). Which pair reaches here
//! is decided before the test starts (al-testrun `runtime/handlers.rs` `shadowed_pair`). Entry points:
//! `Session::check_shadowed_caller`, [`Unexecuted`].

use crate::Session;
use crate::ui::UiKind;
use al_builtins::native::Signal;

/// The handlers bound to a test that never ran, when the test ends (`Session::end_ui_scope`).
#[derive(Debug, Default)]
pub struct Unexecuted {
    names: Vec<String>,
    /// The test bound a shadowed pair ([`Session::begin_ui_scope`]).
    shadowed: bool,
}

impl Unexecuted {
    pub(crate) fn new(names: Vec<String>, shadowed: bool) -> Self {
        Unexecuted { names, shadowed }
    }

    /// Every bound handler ran.
    pub fn is_empty(&self) -> bool {
        self.names.is_empty()
    }

    /// The test bound a shadowed pair: the runner serves it only for a test that ends without an error under the default
    /// TransactionModel and TestIsolation (the cells of RpP9TwoHandlers.al; al-testrun `refuse_unmeasured_shadowed_end`, which
    /// marks the assumption).
    pub fn shadowed(&self) -> bool {
        self.shadowed
    }

    /// The failure of a test that ended without an error while a bound handler never ran. The prefix is pinned
    /// (corpus:"QCM Query Close Msg Tests"/NoErrorInQueryClosePage_ClosesNormallyAndKeepsThePagesWrite); for a shadowed pair the whole text is the probe's reading,
    /// the names in list order and joined by a comma alone (RpP9TwoHandlers.al:244 `MsgH1,MsgH2`, :268 `MsgH2,MsgH1`).
    /// What follows the prefix for any other test is not pinned (docs/probes-needed.md, "Handlers"): main's `: ` and the
    /// names joined by `, `.
    pub fn failure_text(&self) -> String {
        let separator = if self.shadowed { "," } else { ", " };
        format!(
            "The following UI handlers were not executed: {}",
            self.names.join(separator)
        )
    }
}

impl Session {
    /// Whether a dialog of `kind` may go to the first handler of the test's shadowed pair: the measured caller of each kind
    /// only. A Confirm from the test method itself (RpP9TwoHandlers.al:96, :103); a Message from a local procedure without
    /// attributes of the test codeunit that the test method calls on its own instance (:46-55, :61). A dialog of any other
    /// kind keeps main's way. Any other caller, the crossed ones included, is refused, as main refuses the whole test. A test served this way ends through al-testrun
    /// `refuse_unmeasured_shadowed_end`, which marks the assumption.
    pub(crate) fn check_shadowed_caller(&self, kind: UiKind) -> Result<(), Signal> {
        let Some(scope) = self.ui_state.scope.as_ref() else {
            return Ok(());
        };
        if scope.shadowed != Some(kind) {
            return Ok(());
        }
        let Some(first) = scope.first_of(kind) else {
            return Ok(());
        };
        let (object, instance) = first;
        let base = self.test_frame_base();
        let ours = |i: usize| {
            self.frames.get(i) == Some(&object)
                && self
                    .call_stack
                    .get(i)
                    .is_some_and(|f| !f.event && std::ptr::eq(f.instance, instance))
        };
        let program = &self.engine.program;
        let measured = match (kind, self.frames.len().checked_sub(base)) {
            (UiKind::Confirm, Some(1)) => ours(base),
            (UiKind::Message, Some(2)) => {
                ours(base)
                    && ours(base + 1)
                    && self.call_stack.get(base + 1).is_some_and(|f| {
                        let r = &program.objects[object].routines[f.routine];
                        r.local && r.attributes.is_empty()
                    })
            }
            _ => false,
        };
        if measured {
            return Ok(());
        }
        Err(Signal::unsupported(format!(
            "a {} while two {} handlers are bound, raised other than from the caller the probe measures (a Confirm from the test method, a Message from a local procedure of the test codeunit it calls): which handler BC binds is not measured there",
            kind.label(),
            kind.label()
        )))
    }
}
