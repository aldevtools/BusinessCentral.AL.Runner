//! Several handlers of one kind bound to one test: the first one listed in `[HandlerFunctions]` takes every call of its kind,
//! and the others are reported as not executed when the test ends.
//!
//! Not in the pinned corpus. Assumption `shadowed-ui-handler` (al-runner issue 9712 and 9864), from the probe of corpus PR 1710,
//! tests/al-language-isolation-probe/src/RpP9TwoHandlers.al, measured on BC 29.0 and, in the probe's review, on 27.5, 28.5
//! and 29.0: `'MsgH1,MsgH2'` and `'MsgH2,MsgH1'` with one and with two Messages (:57-83), neither handler called, in both
//! orders (:85-90, :113-118), `'CfmYes,CfmNo'` and `'CfmNo,CfmYes'` with one and with two Confirms (:92-104, :120-125),
//! `'MsgH1,MsgH2,MsgH3'` with one Message (:142-147), `'MsgH1,CfmYes'` with neither (:127-132), `'MsgH2,CfmYes,MsgH1'` with one
//! Message and one Confirm (:149-157), and a pair whose test ends with its own `Error('boom')` after one Message (:134-140).
//! The Messages of the cells are raised by a local procedure of the test codeunit that the test method calls (:46-55), the
//! Confirms by the test method itself (:96, :103, :124, :156). Which shape reaches here is decided before the test starts
//! (al-testrun `runtime/handlers.rs` `measured_shape`). Entry points: `Session::check_shadowed_caller`, [`ShadowShape`],
//! [`End`], [`Unexecuted`].

use crate::Session;
use crate::ui::UiKind;
use al_builtins::native::{AlError, ExceptionKind, Signal};

/// The shapes of a `[HandlerFunctions]` list the cells of RpP9TwoHandlers.al measure. Which one a test has is decided before
/// the test starts (al-testrun `runtime/handlers.rs` `measured_shape`); the names are written as the procedures are declared,
/// joined by a comma alone, in the test's only `[HandlerFunctions]` attribute.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ShadowShape {
    /// Two handlers of `kind` (Message or Confirm): :57-104, :113-125.
    Pair(UiKind),
    /// `'MsgH1,MsgH2,MsgH3'`, the three declared in that order, one Message: :142-147, :292.
    ThreeMessages,
    /// `'MsgH1,CfmYes'`, declared in that order, neither a Message nor a Confirm raised: :127-132, :280.
    MessageConfirm,
    /// `'MsgH2,CfmYes,MsgH1'`, declared MsgH1, MsgH2, CfmYes, one Message and then one Confirm: :149-157, :296.
    MessageConfirmMessage,
}

impl ShadowShape {
    /// The kind of which the list binds more than one handler: the first listed takes every call of it.
    pub fn doubled(self) -> Option<UiKind> {
        match self {
            ShadowShape::Pair(kind) => Some(kind),
            ShadowShape::ThreeMessages | ShadowShape::MessageConfirmMessage => Some(UiKind::Message),
            ShadowShape::MessageConfirm => None,
        }
    }

    /// Whether a dialog of `kind` is raised only from the caller the cells measure ([`Session::check_shadowed_caller`]).
    fn checks(self, kind: UiKind) -> bool {
        match self {
            ShadowShape::Pair(k) => k == kind,
            ShadowShape::ThreeMessages => kind == UiKind::Message,
            ShadowShape::MessageConfirm => false,
            ShadowShape::MessageConfirmMessage => matches!(kind, UiKind::Message | UiKind::Confirm),
        }
    }
}

/// How a test whose list has a [`ShadowShape`] ended.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum End {
    /// Without an error.
    Clean,
    /// With the error of an `Error('text')` statement of the test method itself (`P9_MessageThenError`, :134-140).
    OwnError,
    /// Any other way.
    Other,
}

impl End {
    /// The end of a test that ended with `result`: the test method's own error is a text-constant `Error` statement whose
    /// stack holds the test method's frame alone (the error is raised there, not in a procedure it calls, a handler, or by a
    /// runtime error), with one literal text and no format argument (`Error('boom')`, the cell; an Error with arguments is not measured).
    pub fn of<T>(result: &Result<T, Signal>) -> End {
        match result {
            Ok(_) => End::Clean,
            Err(Signal::Error(e)) if Self::raised_by_the_test_method(e) => End::OwnError,
            Err(_) => End::Other,
        }
    }

    fn raised_by_the_test_method(e: &AlError) -> bool {
        e.code == "Dialog"
            && e.exception == ExceptionKind::Dialog
            && e.bare_literal
            && e.call_stack.lines().count() == 1
    }
}

/// The handlers bound to a test that never ran, when the test ends (`Session::end_ui_scope`).
#[derive(Debug, Default)]
pub struct Unexecuted {
    names: Vec<String>,
    /// The list shape the test bound ([`Session::begin_ui_scope`]).
    shape: Option<ShadowShape>,
    /// The kinds of the dialogs a handler took, in order (kept for a test with a [`ShadowShape`] only).
    served: Vec<UiKind>,
    /// The end is one the cells measure: the names are joined by a comma alone ([`Unexecuted::failure_text`]).
    measured: bool,
}

impl Unexecuted {
    pub(crate) fn new(names: Vec<String>, shape: Option<ShadowShape>, served: Vec<UiKind>) -> Self {
        Unexecuted {
            names,
            shape,
            served,
            measured: false,
        }
    }

    /// Every bound handler ran.
    pub fn is_empty(&self) -> bool {
        self.names.is_empty()
    }

    /// The list shape the test bound.
    pub fn shape(&self) -> Option<ShadowShape> {
        self.shape
    }

    /// Whether a test of this list shape that ended as `end`, under TestIsolation = Codeunit and TransactionModel AutoCommit,
    /// is a cell of RpP9TwoHandlers.al: the dialogs the handlers took are the ones the cell raises, and the end is the cell's.
    pub fn is_measured(&self, end: End) -> bool {
        use UiKind::{Confirm, Message};
        match (self.shape, end) {
            // Any number of Messages (or Confirms) of the pair's kind: the cells raise none, one and two (:57-104, :113-125).
            (Some(ShadowShape::Pair(_)), End::Clean) => true,
            (Some(ShadowShape::Pair(Message)), End::OwnError) => self.served == [Message],
            (Some(ShadowShape::ThreeMessages), End::Clean) => self.served == [Message],
            (Some(ShadowShape::MessageConfirm), End::Clean) => self.served.is_empty(),
            (Some(ShadowShape::MessageConfirmMessage), End::Clean) => self.served == [Message, Confirm],
            _ => false,
        }
    }

    /// Records that the end is a measured one (al-testrun `settle_shadowed_end`).
    pub fn set_measured(&mut self) {
        self.measured = true;
    }

    /// The failure of a test that ended without an error while a bound handler never ran. The prefix is pinned
    /// (ui-handlers/TestPageQueryCloseMessageHandler_Tests.al:51); for a measured end the whole text is the probe's reading,
    /// the names in list order and joined by a comma alone (RpP9TwoHandlers.al:244 `MsgH1,MsgH2`, :268 `MsgH2,MsgH1`, :280
    /// `MsgH1,CfmYes`, :292 `MsgH2,MsgH3`). What follows the prefix for any other test is not pinned (docs/probes-needed.md,
    /// "Handlers"): main's `: ` and the names joined by `, `.
    pub fn failure_text(&self) -> String {
        let separator = if self.measured { "," } else { ", " };
        format!(
            "The following UI handlers were not executed: {}",
            self.names.join(separator)
        )
    }
}

impl Session {
    /// Whether a dialog of `kind` may go to the first handler of that kind of the test's [`ShadowShape`]: the measured caller of
    /// each kind only. A Confirm from the test method itself (RpP9TwoHandlers.al:96, :103); a Message from a local procedure without
    /// attributes of the test codeunit that the test method calls on its own instance (:46-55, :61). A dialog of any other
    /// kind keeps main's way. Any other caller, the crossed ones included, is refused, as main refuses the whole test. A test served this way ends through al-testrun
    /// `settle_shadowed_end`, which marks the assumption.
    pub(crate) fn check_shadowed_caller(&self, kind: UiKind) -> Result<(), Signal> {
        let Some(scope) = self.ui_state.scope.as_ref() else {
            return Ok(());
        };
        if !scope.shape.is_some_and(|s| s.checks(kind)) {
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
            "a {} raised other than from the caller the probe measures (a Confirm from the test method, a Message from a local procedure of the test codeunit it calls) while the list binds several handlers of one kind: which handler BC binds is not measured there",
            kind.label()
        )))
    }
}
