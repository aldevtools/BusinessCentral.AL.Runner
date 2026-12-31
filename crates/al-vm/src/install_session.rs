//! The session id an install session answers. BC installs each app in a session of its own, which is not the test session
//! (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder,
//! corpus:"LT BF Install Tests"/FixtureLog_RowsOfTheDependencyApp_InIdOrder; ADR-046 amendment 1, A4 item 1). The install
//! of an app under test and of a partner dependency app has its own id; Microsoft's apps answer the host's id (not
//! measured).
//!
//! In the install session of a dependency app the Session and Active Session tables show that id too
//! (`EventStats::dependency_install`), so that `SessionId()` finds its row as in any session. An install session of an app
//! under test finds none (not measured).
//!
//! Entry point: `Session::session_id`.

use crate::Session;

/// The id of the first dependency app's install session. Far from the test session's id and from the ids counted up from
/// it: the installs of the apps under test (al-testrun `install.rs`), background sessions (`bgsession.rs`) and the session
/// runner 130450 runs its codeunits in (held_login.rs `OWN_SESSION_STRIDE`).
const DEPENDENCY_INSTALLS: i32 = 100_000;

/// How far the ids of two dependency installs are apart: the background sessions one starts count up from its id.
const PER_DEPENDENCY: i32 = 1_000;

impl Session {
    /// The `SessionId()` this session answers: an install session's own id, else the host's.
    pub fn session_id(&self) -> i32 {
        self.session_id_override
            .unwrap_or_else(|| self.host.identity.session_id())
    }

    /// The session runs as the install session of an app under test, with id `id`, or again as the host's session (`None`).
    pub fn set_install_session_id(&mut self, id: Option<i32>) {
        self.session_id_override = id;
    }

    /// The session runs as the install session of partner dependency app `app` (index in `Program::apps`), or again as the
    /// host's session (`None`).
    pub fn set_dependency_install_session(&mut self, app: Option<u32>) {
        let id = app.map(|app| DEPENDENCY_INSTALLS + PER_DEPENDENCY * app as i32);
        self.session_id_override = id;
        self.events.event_stats.dependency_install.set(id);
    }

    /// The session is the host's or the install session of a dependency app: not that of an app under test, not a
    /// background session, not the session runner 130450 runs its codeunits in.
    pub(crate) fn in_host_or_dependency_install_session(&self) -> bool {
        self.session_id_override == self.events.event_stats.dependency_install.get()
    }
}
