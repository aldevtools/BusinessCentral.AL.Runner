//! The handlers bound to a test that never ran, and the failure the test ends with.
//!
//! Not in the pinned corpus for a list of several handlers (assumption `shadowed-ui-handler`, al-runner issues 9712, 9864 and
//! 10705). Corpus PR 2124, tests/al-language-isolation-probe/src/RpP9HandlerLists.al (91 cells, the same on a local BC 27.5,
//! 28.5 and 29.0; the earlier cells of corpus PR 1710, RpP9TwoHandlers.al:57-157), measured for a list of two or three
//! Message or Confirm handlers that the first handler listed of a kind takes every dialog of that kind, whoever raises it, and
//! the text of the failure: each unused name in list order, a `,` after it when a name follows it in the list (even a used
//! one), no space. Which lists reach here is decided before the test starts (al-testrun `runtime/handlers.rs`
//! `measured_list`). Entry points: [`Unexecuted`], `Session::end_ui_scope`.

use al_builtins::native::AlError;

/// The handlers bound to a test that never ran, when the test ends (`Session::end_ui_scope`).
#[derive(Debug, Default)]
pub struct Unexecuted {
    /// Each unused handler's name, and whether another handler follows it in the test's list.
    names: Vec<(String, bool)>,
    /// The test's list is a measured one ([`Session::begin_ui_scope`]).
    listed: bool,
}

impl Unexecuted {
    pub(crate) fn new(names: Vec<(String, bool)>, listed: bool) -> Self {
        Unexecuted { names, listed }
    }

    /// Every bound handler ran.
    pub fn is_empty(&self) -> bool {
        self.names.is_empty()
    }

    /// The test's list is a measured one: its failure text and its last error are the probe's.
    pub fn listed(&self) -> bool {
        self.listed
    }

    /// The failure of a test that ended without an error while a bound handler never ran. The prefix is pinned
    /// (corpus:"QCM Query Close Msg Tests"/NoErrorInQueryClosePage_ClosesNormallyAndKeepsThePagesWrite). For a measured list
    /// the rest is the probe's reading: RpP9HandlerLists.al `Read_F_L3_TwoMsg` `MsgH2,MsgH3`, `Read_F_MC_OneConfirm` `MsgH1,`
    /// (a `,` after an unused name that a name follows, though that handler ran), `Read_F_MCM_TwoEach` `MsgH1`. What follows
    /// the prefix for any other test is not pinned (docs/probes-needed.md, "Handlers"): main's names joined by `, `.
    pub fn failure_text(&self) -> String {
        let names = if self.listed {
            self.names
                .iter()
                .map(|(n, more)| if *more { format!("{n},") } else { n.clone() })
                .collect::<String>()
        } else {
            self.names
                .iter()
                .map(|(n, _)| n.as_str())
                .collect::<Vec<_>>()
                .join(", ")
        };
        format!("The following UI handlers were not executed: {names}")
    }

    /// The last error a runner codeunit's OnAfterTestRun reads after that failure, for a measured list: the failure text and
    /// the code `UnexecutedUIHandler`, with a call stack that is not empty and does not name the test
    /// (RpP9HandlerLists.al `Read_F_L3_TwoMsg`: `code=[UnexecutedUIHandler] stack=[empty=No hasTest=No]`). The call stack
    /// is the caller's: the runner's frames below a test, which name no test function.
    pub fn last_error(&self) -> Option<AlError> {
        self.listed.then(|| AlError {
            message: self.failure_text(),
            code: "UnexecutedUIHandler".into(),
            ..Default::default()
        })
    }
}
