//! The install view a session reads (`Session::apps_not_installed`), the clock as install code reads it
//! (`Session::clock_now_millis`), and the session state a rewind of install code needs (`InstallSessionState`).

use crate::Session;

impl Session {
    /// The clock now, in milliseconds since the Unix epoch, without moving it on.
    pub fn clock_now_millis(&self) -> i64 {
        self.now_millis()
    }
}

/// The session state an install may change that a [`Baseline`] capture does not hold: the encryption key and the values
/// encrypted with it ([`Session::install_session_state`]).
pub struct InstallSessionState {
    encryption_key: crate::EncryptionKey,
    encrypted: std::collections::HashMap<String, String>,
}

impl Session {
    /// The session state of [`InstallSessionState`] now, for a rewind between two install runs.
    pub fn install_session_state(&self) -> InstallSessionState {
        InstallSessionState {
            encryption_key: self.encryption_key,
            encrypted: self.encrypted.clone(),
        }
    }

    /// Puts back the state `s` that [`Session::install_session_state`] took.
    pub fn set_install_session_state(&mut self, s: &InstallSessionState) {
        self.encryption_key = s.encryption_key;
        self.encrypted = s.encrypted.clone();
    }
}

impl Session {
    /// The apps not installed yet (`Session::set_apps_not_installed`).
    pub fn apps_not_installed(&self) -> Option<&std::collections::BTreeSet<u32>> {
        self.events.not_installed_apps.as_ref()
    }
}
