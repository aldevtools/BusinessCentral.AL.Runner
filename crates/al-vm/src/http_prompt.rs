//! The outbound-request approval prompt: BC asks the test's `[StrMenuHandler]` before a request that no
//! `[HttpClientHandler]` answers goes out. The texts and what each answer leaves are `al_builtins::http`'s. Entry point:
//! `Session::prompted_request`; the stored "Always" answer also passes `Session::begin_test_model`.
//!
//! Unpinned: corpus PR 1958 (assumption `http-outbound-prompt`).

use crate::Session;
use crate::http::{failed_response, real_request};
use crate::transactions::TxModel;
use crate::ui::UiKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::http::{PROMPT_OPTIONS, blocked, in_prompt_cells, prompt_instruction};
use al_builtins::native::Signal;
use al_builtins::value::TestHttpResponseState;

/// An "Allow Always" or "Block Always" answer. BC keeps it in the database.
#[derive(Clone, Debug)]
pub(crate) struct StoredAnswer {
    app: u32,
    url: String,
    allow: bool,
    /// A test method other than the running one gave it.
    earlier_test: bool,
    /// Given under TransactionModel::AutoRollback: gone with that test (corpus PR 1958, the Always tests).
    rolls_back: bool,
}

impl StoredAnswer {
    /// What is left of `answer` when the next test method begins.
    pub(crate) fn after_test(answer: Option<StoredAnswer>) -> Option<StoredAnswer> {
        answer.filter(|a| !a.rolls_back).map(|a| StoredAnswer {
            earlier_test: true,
            ..a
        })
    }
}

impl Session {
    /// A request to `url` under no `TestHttpRequestPolicy` property and with no `[HttpClientHandler]`. The prompt is asked
    /// where it is measured: a test method that binds a `[StrMenuHandler]`, outside a handler and a page background task,
    /// and a target of `in_prompt_cells`. Anywhere else the request goes out with no prompt, as the pinned tests have it
    /// (they run where the client answers the prompt itself).
    pub(crate) fn prompted_request(&mut self, url: &str) -> Result<TestHttpResponseState, Signal> {
        let asked = self.has_ui_handler(UiKind::StrMenu)
            && self.ui_state.scope.as_ref().is_some_and(|s| !s.in_handler)
            && self.pages.bg_worker.is_none()
            && in_prompt_cells(url);
        if !asked {
            return real_request(url, false);
        }
        let app = self.calling_app();
        match &self.http_outbound_answer {
            None => {}
            Some(a) if !a.earlier_test && a.app == app && a.url == url => {
                return answered(url, a.allow);
            }
            // Whether a stored answer covers another target or app, or reaches a later test, is not measured.
            Some(_) => return real_request(url, false),
        }
        assume(Assumption::HttpOutboundPrompt);
        let (name, publisher) = self
            .engine
            .program
            .apps
            .get(app as usize)
            .map_or_else(Default::default, |a| (a.name.clone(), a.publisher.clone()));
        let choice = self.ui_str_menu(PROMPT_OPTIONS.into(), 0, prompt_instruction(&name, &publisher))?;
        let (allow, always) = match choice {
            1 => (true, true),
            2 => (true, false),
            3 => (false, true),
            4 => (false, false),
            // Not measured: the request goes out as with no prompt, which is main's answer (no interim refusal).
            _ => return real_request(url, false),
        };
        if always {
            self.http_outbound_answer = Some(StoredAnswer {
                app,
                url: url.to_string(),
                allow,
                earlier_test: false,
                rolls_back: self.tx_model == TxModel::AutoRollback,
            });
        }
        answered(url, allow)
    }
}

/// What an answered prompt does with the request: it goes out, or it is blocked.
fn answered(url: &str, allow: bool) -> Result<TestHttpResponseState, Signal> {
    if allow {
        real_request(url, true)
    } else {
        Ok(failed_response(blocked()))
    }
}
