//! Which state of the session, beside rows, stores and SingleInstance globals, code read: WorkDate, the session language,
//! the manual event bindings and the `Random` sequence. BC keeps it from test codeunit to test codeunit; al-runner starts
//! each on a new session, so al-testrun `carry_after/uncertain.rs` asks what a run read of it.
//!
//! Entry points: [`SessionSettings`], [`Session::settings_read`].

use crate::Session;
use std::cell::Cell;

/// Kinds of session state.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct SessionSettings(u8);

impl SessionSettings {
    pub const WORK_DATE: SessionSettings = SessionSettings(1);
    pub const LANGUAGE: SessionSettings = SessionSettings(2);
    pub const BINDINGS: SessionSettings = SessionSettings(4);
    pub const RANDOM: SessionSettings = SessionSettings(8);
    /// Files, .NET objects and HTTP servers. No read of one is noted here: al-testrun asks the static reach.
    pub const OUTSIDE: SessionSettings = SessionSettings(16);

    /// These kinds and, when `on`, those of `other`.
    pub fn with_if(self, other: SessionSettings, on: bool) -> SessionSettings {
        SessionSettings(self.0 | if on { other.0 } else { 0 })
    }

    pub fn intersects(self, other: SessionSettings) -> bool {
        self.0 & other.0 != 0
    }

    pub fn is_empty(self) -> bool {
        self.0 == 0
    }
}

/// The reads noted since [`Session::note_settings_from_here`].
#[derive(Debug, Default)]
pub(crate) struct Noted {
    read: Cell<SessionSettings>,
    /// [`Session::calls_made`] there.
    calls: u64,
}

impl Noted {
    pub(crate) fn note(&self, kind: SessionSettings) {
        self.read.set(self.read.get().with_if(kind, true));
    }
}

impl Session {
    /// Starts the notes of [`Session::settings_read`].
    pub fn note_settings_from_here(&mut self) {
        self.access_notes.settings = Noted {
            read: Default::default(),
            calls: self.calls_made,
        };
    }

    /// What code read since [`Session::note_settings_from_here`]. The language counts as read once any AL routine was
    /// called: every conversion of a text, filter or caption can read it, through copies that take no note.
    pub fn settings_read(&self) -> SessionSettings {
        let noted = &self.access_notes.settings;
        (noted.read.get()).with_if(SessionSettings::LANGUAGE, self.calls_made != noted.calls)
    }
}
