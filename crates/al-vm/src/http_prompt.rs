//! The outbound-request approval prompt. BC reads the sending app's "NAV App Setting" row and, with none, asks the test's
//! `[StrMenuHandler]` before a request that no `[HttpClientHandler]` answers goes out; an "Always" answer writes that row.
//! The row is an ordinary transactional write, so rollback, Commit and later tests follow from the store. The texts and what
//! each answer leaves are `al_builtins::http`'s. Entry point: `Session::prompted_request`.
//!
//! Unpinned: corpus PRs 1958 and 2565 (assumption `http-outbound-prompt`).

use crate::Session;
use crate::http::{failed_response, real_request};
use crate::platform::set;
use crate::platform::{blank, pos};
use crate::ui::UiKind;
use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_builtins::http::{PROMPT_OPTIONS, allowed_failure, blocked, failure_without_connection, prompt_instruction};
use al_builtins::native::Signal;
use al_builtins::value::{TestHttpResponseState, Value};
use al_data::Store;

/// The platform table that holds the answer per app, and its fields "App ID" and "Allow HttpClient Requests"
/// (corpus:"LT PT Services Content"/NavAppSetting_Content#'columns').
pub(crate) const NAV_APP_SETTING: u32 = 2_000_000_201;
const F_APP_ID: u32 = 1;
const F_ALLOW: u32 = 2;

impl Session {
    /// A request to `url` that goes out for real (the callers in `http.rs` name the policies). The setting and the prompt
    /// apply where they are measured: in a test method, outside a handler and a page background task, and a target that
    /// fails before any connection. Anywhere else the request goes out with no prompt, as the pinned tests have it. A row
    /// that says false blocks every such request; a row that says true serves what `allowed_failure` measured.
    ///
    /// Whether the prompt is served is decided before the `[StrMenuHandler]` runs, from facts no answer changes, so that
    /// handler is called only for a prompt whose four answers are all served:
    /// - what an allowed request to `url` leaves is measured (`allowed_failure`);
    /// - the call is outside a TryFunction: an Always answer there gave a lock timeout in one run and wrote the row in
    ///   another (corpus PR 2565), and which answer comes is known only after the handler ran.
    pub(crate) fn prompted_request(&mut self, url: &str) -> Result<TestHttpResponseState, Signal> {
        let in_test = self.ui_state.scope.as_ref().is_some_and(|s| !s.in_handler) && self.pages.bg_worker.is_none();
        // `unprompted`: the message the request fails with when it goes out with no prompt.
        let Some((unprompted, _)) = failure_without_connection(url).filter(|_| in_test) else {
            return real_request(url);
        };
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
        let row = self.store.get(&cx, &setting, std::slice::from_ref(&app_id))?;
        let allows = |row: al_data::Row| Ok::<_, Signal>(matches!(row[pos(&setting, F_ALLOW)?], Value::Boolean(true)));
        let stored = row.map(allows).transpose()?;
        if stored == Some(false) {
            assume(Assumption::HttpOutboundPrompt);
            return Ok(failed_response(blocked()));
        }
        let ask = stored.is_none();
        if ask && !(self.tx.try_depth == 0 && self.has_ui_handler(UiKind::StrMenu)) {
            return real_request(url);
        }
        let target = self.engine.target.as_ref();
        let connection_error = || inherited_in(target, al_version::prompt_allow_connection_error(target));
        let Some(failed) = allowed_failure(url, connection_error) else {
            return real_request(url);
        };
        // A true row whose request fails as with no prompt leaves main's answer, so sending it assumes nothing. Only reading
        // its `GetLastErrorText(true)` marks the assumption (`answer_failed`): measured on a row an "Always" answer wrote
        // (corpus PR 1958, `Send_Unresolvable_AllowAlways`, the second send).
        if ask || failed.message != unprompted {
            assume(Assumption::HttpOutboundPrompt);
        }
        if ask {
            // The handler gets 1, "Allow Always", so a handler that sets nothing answers that. 3 is "Block Always"; a number
            // that names no option is "Block Once" (corpus PR 1958).
            let choice = self.ui_str_menu(PROMPT_OPTIONS.into(), 1, prompt_instruction(&name, &publisher))?;
            if matches!(choice, 1 | 3) {
                let mut row = blank(&setting);
                set!(row, &setting, F_APP_ID, app_id);
                set!(row, &setting, F_ALLOW, Value::Boolean(choice == 1));
                self.store.insert(&cx, &setting, row)?;
            }
            if !matches!(choice, 1 | 2) {
                return Ok(failed_response(blocked()));
            }
        }
        Ok(failed_response(failed))
    }
}
