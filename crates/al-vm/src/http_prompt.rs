//! The outbound-request approval prompt. BC reads the sending app's "NAV App Setting" row and, with none, asks the test's
//! `[StrMenuHandler]` before a request that no `[HttpClientHandler]` answers goes out; an "Always" answer writes that row.
//! The row is an ordinary transactional write, so rollback, Commit and later tests follow from the store. The texts and what
//! each answer leaves are `al_builtins::http`'s. Entry point: `Session::prompted_request`.
//!
//! Unpinned: corpus PRs 1958 and 2565 (assumption `http-outbound-prompt`).

use crate::Session;
use crate::http::{failed_response, real_request};
use crate::platform::{blank, pos};
use crate::ui::UiKind;
use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_builtins::http::{PROMPT_OPTIONS, blocked, failed_after_allow, failure_without_connection, prompt_instruction};
use al_builtins::native::Signal;
use al_builtins::value::{TestHttpResponseState, Value};
use al_data::Store;

/// The platform table that holds the answer per app, and its fields "App ID" and "Allow HttpClient Requests"
/// (corpus:"LT PT Services Content"/NavAppSetting_Content#'columns').
const NAV_APP_SETTING: u32 = 2_000_000_201;
const F_APP_ID: u32 = 1;
const F_ALLOW: u32 = 2;

impl Session {
    /// A request to `url` that would go out: no `[HttpClientHandler]` answers it, under no `TestHttpRequestPolicy` property
    /// or `AllowAllOutboundRequests`. The setting and the prompt apply where they are measured: in a test method, outside a
    /// handler and a page background task, and a target that fails before any connection. The prompt also needs a bound
    /// `[StrMenuHandler]`. Anywhere else the request goes out with no prompt, as the pinned tests have it.
    pub(crate) fn prompted_request(&mut self, url: &str) -> Result<TestHttpResponseState, Signal> {
        let in_test = self.ui_state.scope.as_ref().is_some_and(|s| !s.in_handler) && self.pages.bg_worker.is_none();
        if !in_test || failure_without_connection(url).is_none() {
            return real_request(url);
        }
        let sender = self.engine.program.apps.get(self.calling_app() as usize);
        let Some((app_id, name, publisher)) = sender.and_then(|a| {
            al_builtins::ops::parse_guid(&a.id).map(|id| (Value::Guid(id), a.name.clone(), a.publisher.clone()))
        }) else {
            return real_request(url);
        };
        let Some(setting) = self.table_def(NAV_APP_SETTING) else {
            return real_request(url);
        };
        let cx = self.cx.clone();
        let stored = self.store.get(&cx, &setting, std::slice::from_ref(&app_id))?;
        if let Some(row) = stored {
            assume(Assumption::HttpOutboundPrompt);
            return match row[pos(&setting, F_ALLOW)] {
                Value::Boolean(true) => match failed_after_allow(url, false, false) {
                    Some(failed) => Ok(failed_response(failed)),
                    None => real_request(url),
                },
                _ => Ok(failed_response(blocked())),
            };
        }
        if !self.has_ui_handler(UiKind::StrMenu) {
            return real_request(url);
        }
        assume(Assumption::HttpOutboundPrompt);
        let ran_before = self.ui_handler_ran(UiKind::StrMenu);
        // The handler gets 1, "Allow Always", so a handler that sets nothing answers that. A number that names no option
        // is "Block Once" (corpus PR 1958).
        let choice = self.ui_str_menu(PROMPT_OPTIONS.into(), 1, prompt_instruction(&name, &publisher))?;
        let (allow, always) = match choice {
            1 => (true, true),
            2 => (true, false),
            3 => (false, true),
            _ => (false, false),
        };
        // An "Always" answer inside a TryFunction is not served: on BC "Allow Always" is a lock timeout there, and "Block Always"
        // gave that in one run and wrote the row in another (corpus PR 2565).
        let served = if always && self.tx.try_depth > 0 {
            None
        } else if allow {
            let target = self.engine.target.as_ref();
            let connection = al_version::prompt_allow_once_connection_error(target);
            failed_after_allow(url, !always, inherited_in(target, connection))
        } else {
            Some(blocked())
        };
        let Some(failed) = served else {
            if !ran_before {
                self.ui_handler_not_run(UiKind::StrMenu);
            }
            return real_request(url);
        };
        if always {
            let mut row = blank(&setting);
            row[pos(&setting, F_APP_ID)] = app_id;
            row[pos(&setting, F_ALLOW)] = Value::Boolean(allow);
            self.store.insert(&cx, &setting, row)?;
        }
        Ok(failed_response(failed))
    }
}
