//! What the login of a partner dependency app left that does not depend on the logins before it (al-runner issue 12677,
//! assumption `partner-login-isolated-storage`). BC logs in once per company at each publish of an app and then once in the
//! test session, so other sessions logged in before the test session did, and how many depends on the tool. Here the test
//! session's login runs twice more, aside, on the data from before it ([`Before`]): once after one other login, once after
//! two. What those two leave alike is served, the rest is refused.
//!
//! The logins differ in what tells two sessions apart, so that a value made from it differs too ([`OTHERS`]): the session
//! id, the time, the client. The first other login of both runs draws the same Guids: a Guid stored once is some Guid.
//! Not seen: a value that changes only after more logins, or only when the others are more than two days old, or that
//! depends on the company.
//!
//! Entry points: [`Before::of`], [`Before::settle`].

use crate::install::NotOpened;
use al_sema::lower::Lowered;
use al_vm::{Baseline, COUNTS_LOGINS, Session, TimeAt};

const DAY_MS: i64 = 86_400_000;

/// A login of another session before the test session's.
struct OtherLogin {
    session_id: i32,
    /// How long before the test session, in milliseconds.
    earlier_ms: i64,
    /// The session has no client, as one that installs an app (al-vm `Session::set_install_without_client`).
    without_client: bool,
    guid_seed: i32,
}

/// The one other login of the first run, then the two of the second. The ids are far from those of install sessions
/// (al-vm `install_session.rs`) and of the session runner 130450 runs its codeunits in.
static OTHERS: [OtherLogin; 3] = [
    OtherLogin {
        session_id: 900_000_000,
        earlier_ms: 1_000,
        without_client: false,
        guid_seed: 900_001,
    },
    OtherLogin {
        session_id: 900_001_000,
        earlier_ms: 2 * DAY_MS,
        without_client: true,
        guid_seed: 900_001,
    },
    OtherLogin {
        session_id: 900_002_000,
        earlier_ms: DAY_MS,
        without_client: true,
        guid_seed: 900_002,
    },
];

/// A clock that is `by` milliseconds behind another.
struct Behind {
    clock: Box<dyn al_host::Clock>,
    by: i64,
}

impl al_host::Clock for Behind {
    fn now_utc_millis(&self) -> i64 {
        self.clock.now_utc_millis() - self.by
    }
}

/// The session a login that runs aside stands for: the other one, or the test session (`None`).
pub(super) struct LoginAs {
    other: Option<&'static OtherLogin>,
    /// Where the time of the test session stands before its login.
    at: TimeAt,
}

impl LoginAs {
    /// `own`, the codeunit's own login session: another session has its own id ([`LoginAs::host`]).
    pub(super) fn own(&self, own: Option<al_vm::OwnLogin>) -> Option<al_vm::OwnLogin> {
        own.filter(|_| self.other.is_none())
    }

    /// `host`, the test session's, as this session has it.
    pub(super) fn host(&self, host: al_host::Host) -> al_host::Host {
        let Some(other) = self.other else {
            return host;
        };
        let mut host = host.with_identity_overrides(al_host::IdentityOverrides {
            session_id: Some(other.session_id),
            ..Default::default()
        });
        host.guid_seed = Some(other.guid_seed);
        host.clock = Box::new(Behind {
            clock: host.clock,
            by: other.earlier_ms,
        });
        host
    }

    /// Before the login of `session`, which has its data: the data of a login before it holds later stamps, which
    /// would move the clock on.
    pub(super) fn begin(&self, session: &mut Session) {
        session.set_install_without_client(self.other.is_some_and(|other| other.without_client));
        session.set_time(self.at, self.other.map_or(0, |other| other.earlier_ms));
    }
}

/// The data the test session's login is about to run on.
pub(super) enum Before {
    /// No partner app subscribes to the login.
    NoPartner,
    /// What the install left: no login of a test session ran on it.
    Installed(Box<Baseline>, TimeAt),
    /// What an earlier codeunit left, its login's writes among it: what was there before that login is not kept.
    AfterACodeunit,
}

impl Before {
    /// Takes it from `session` before its login.
    pub(super) fn of(lowered: &Lowered, session: &mut Session) -> Before {
        if crate::partner_login::subscribers(lowered, &session.engine.events, false, None).is_empty() {
            Before::NoPartner
        } else if session.starts_from_what_a_codeunit_left() || session.login_held().is_some() {
            Before::AfterACodeunit
        } else {
            Before::Installed(Box::new(session.capture_baseline()), session.time_stands_at())
        }
    }

    /// Settles `session`, whose login just ran, where its codeunit can read the isolated storage the login changed
    /// (`partner_login::login_storage_unsettled`): the storage (al-vm `Session::settle_login_storage`), and the
    /// SingleInstance codeunits, whose reads are refused where one of the two runs left other globals than the session's.
    /// `login`: a new session on the data given, after its login, as the session given; `None`: the login did not end.
    /// `Err`, main's answer: the codeunit is not run.
    pub(super) fn settle(
        &self,
        lowered: &Lowered,
        session: &mut Session,
        login: impl Fn(&Baseline, &LoginAs) -> Option<Session>,
    ) -> Result<(), NotOpened> {
        if !crate::partner_login::login_storage_unsettled(lowered, session) {
            return Ok(());
        }
        let not_run = || {
            NotOpened::from(
                "OnAfterLogin raised to the login subscribers of the partner dependency apps ran before the first test and changed isolated storage, which this test codeunit can read and which is not a row the run can watch: what BC leaves there is not pinned".to_string(),
            )
        };
        let Before::Installed(installed, at) = self else {
            return Err(not_run());
        };
        let after = |others: &'static [OtherLogin]| {
            let mut last: Option<Session> = None;
            for other in others.iter().map(Some).chain([None]) {
                let data = last.as_mut().map(Session::capture_baseline);
                last = Some(login(data.as_ref().unwrap_or(installed), &LoginAs { other, at: *at })?);
            }
            last
        };
        let (one, two) = OTHERS.split_at(1);
        let (Some(mut one), Some(mut two)) = (after(one), after(two)) else {
            return Err(not_run());
        };
        let (own, after_one, after_two) = (session.left_stamp(), one.left_stamp(), two.left_stamp());
        let mut differ = own.changed(&after_two).singles;
        differ.extend(after_one.changed(&after_two).singles);
        for object in differ.into_keys() {
            let name = &lowered.program.objects[object].name;
            let why = format!("a read of a global of SingleInstance codeunit {name} {COUNTS_LOGINS}");
            if !session.mark_single_unmeasured(object, why.clone().into()) {
                return Err(NotOpened::from(format!(
                    "a later login made its instance, the test session's did not: {why}"
                )));
            }
        }
        session.settle_login_storage(&one, &two);
        Ok(())
    }
}
