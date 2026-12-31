//! What the login of a partner dependency app left that does not depend on the logins before it (al-runner issue 12677,
//! assumption `partner-login-isolated-storage`). BC logs in once per company at each publish of an app and then once in the
//! test session, so other sessions logged in before the test session did, and how many depends on the tool. Here the test
//! session's login runs twice more, aside, on the data from before it ([`Before`]): once after one other login, once after
//! two. What those two leave alike is served, the rest is refused.
//!
//! The logins differ in what tells two sessions apart, so that a value made from it differs too ([`OTHERS`]): the session
//! id, the time, the client. The first other login of both runs draws the same Guids: a Guid stored once is some Guid.
//! Not seen: a value that changes only after more logins, or only when the others are more than two days old, or that
//! depends on the company or the user (the others have the test session's); a copy made before the first test by a test
//! runner event subscriber, in a codeunit whose own reach does not use isolated storage (main's answer).
//!
//! The codeunits of a run that start from the same data run these logins once ([`RunLogins`], found by [`Key`]).
//!
//! Entry points: [`Before::of`], [`Before::settle`].

use crate::install::NotOpened;
use al_sema::lower::Lowered;
use al_vm::{Baseline, COUNTS_LOGINS, Engine, LeftStamp, Session, TextsRead, TimeAt};
use std::sync::{Arc, Mutex, PoisonError};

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

/// What the other logins leave depends on this and on the resource texts they read ([`Others::read`]).
#[derive(PartialEq)]
pub(super) struct Key {
    /// The baseline whose data the session holds (al-vm `Session::baseline_origin`).
    pub(super) data: u64,
    pub(super) at: TimeAt,
    pub(super) made: super::install_once::Key,
    pub(super) own: Option<al_vm::OwnLogin>,
    /// The codeunit's isolation, and whether the hub runs it.
    pub(super) isolation: (crate::isolation::TestIsolation, bool),
    pub(super) login: crate::login::Login,
    pub(super) skipped: Vec<al_vm::SkippedInstall>,
    pub(super) after_refusal: bool,
    /// `Scratch::numbers_unmeasured`: a login that calls a NumberSequence does not end.
    pub(super) numbers_unmeasured: Option<Arc<str>>,
}

/// What a test session's login leaves after one and after two other logins.
struct Others {
    after_one: LeftStamp,
    after_two: LeftStamp,
    /// The resource texts each of these logins read.
    read: Vec<TextsRead>,
}

/// What the other logins of a run left, so that the codeunits that start alike run them once. `None`: they did not end,
/// or read which test codeunit runs, so each codeunit runs its own.
#[derive(Default)]
pub(crate) struct RunLogins(Mutex<Vec<(Key, Option<Arc<Others>>)>>);

impl RunLogins {
    /// The kept ones of `key`, or those of `run`: `None` when a login did not end, else what they left and whether
    /// another codeunit may take it. The other threads wait while the first runs them.
    fn get(&self, key: Key, engine: &Engine, run: impl Fn() -> Option<(Others, bool)>) -> Option<Arc<Others>> {
        let mut kept = self.0.lock().unwrap_or_else(PoisonError::into_inner);
        let same_texts = |others: &Arc<Others>| others.read.iter().all(|read| read.same_now(engine));
        let known = kept
            .iter()
            .find(|(k, others)| *k == key && others.as_ref().is_none_or(same_texts))
            .map(|(_, others)| others.clone());
        match known {
            Some(Some(others)) => Some(others),
            Some(None) => {
                drop(kept);
                run().map(|(others, _)| Arc::new(others))
            }
            None => {
                let ran = run().map(|(others, shared)| (Arc::new(others), shared));
                let share = ran.as_ref().filter(|(_, shared)| *shared);
                kept.push((key, share.map(|(others, _)| others.clone())));
                ran.map(|(others, _)| others)
            }
        }
    }
}

/// The data the test session's login is about to run on.
pub(super) enum Before {
    /// No partner app subscribes to the login.
    NoPartner,
    /// What the install left: no login of a test session ran on it.
    Installed(Box<(Baseline, TimeAt, Option<Key>)>),
    /// What an earlier codeunit left, its login's writes among it: what was there before that login is not kept.
    AfterACodeunit,
}

impl Before {
    /// Takes it from `session` before its login; `key`: `None` when the run cannot keep what the others leave.
    pub(super) fn of(lowered: &Lowered, session: &mut Session, key: impl Fn(&Session) -> Option<Key>) -> Before {
        if crate::partner_login::subscribers(lowered, &session.engine.events, false, None).is_empty() {
            Before::NoPartner
        } else if session.starts_from_what_a_codeunit_left() || session.login_held().is_some() {
            Before::AfterACodeunit
        } else {
            let (key, at) = (key(session), session.time_stands_at());
            Before::Installed(Box::new((session.capture_baseline(), at, key)))
        }
    }

    /// Settles `session`, whose login just ran, where its codeunit can read the isolated storage the login changed
    /// (`partner_login::login_storage_unsettled`): the storage (al-vm `Session::settle_login_storage`), and the
    /// SingleInstance codeunits, whose reads are refused where one of the two runs left other globals than the session's.
    /// `login`: a new session on the data given, after its login, as the session given; `None`: the login did not end.
    /// `kept`: what the run knows of these logins. `Err`, main's answer: the codeunit is not run.
    pub(super) fn settle(
        self,
        lowered: &Lowered,
        session: &mut Session,
        kept: &RunLogins,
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
        let Before::Installed(installed) = self else {
            return Err(not_run());
        };
        let (installed, at, key) = *installed;
        let run = || {
            let (mut read, mut shared) = (Vec::new(), true);
            let mut after = |others: &'static [OtherLogin]| {
                let mut last: Option<Session> = None;
                for other in others.iter().map(Some).chain([None]) {
                    let data = last.as_mut().map(Session::capture_baseline);
                    let ran = login(data.as_ref().unwrap_or(&installed), &LoginAs { other, at })?;
                    read.push(TextsRead::now(ran.resource_reads(), &ran.engine));
                    shared &= !ran.test_object_was_read();
                    last = Some(ran);
                }
                last.map(|mut session| session.left_stamp())
            };
            let (one, two) = OTHERS.split_at(1);
            let (after_one, after_two) = (after(one)?, after(two)?);
            let others = Others {
                after_one,
                after_two,
                read,
            };
            Some((others, shared))
        };
        let others = match key {
            Some(key) => kept.get(key, &session.engine.clone(), run),
            None => run().map(|(others, _)| Arc::new(others)),
        }
        .ok_or_else(not_run)?;
        let mut differ = session.left_stamp().changed(&others.after_two).singles;
        differ.extend(others.after_one.changed(&others.after_two).singles);
        for object in differ.into_keys() {
            let name = &lowered.program.objects[object].name;
            let why = format!("a read of a global of SingleInstance codeunit {name} {COUNTS_LOGINS}");
            if !session.mark_single_unmeasured(object, why.clone().into()) {
                return Err(NotOpened::from(format!(
                    "a later login made its instance, the test session's did not: {why}"
                )));
            }
        }
        session.settle_login_storage(&others.after_one, &others.after_two);
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::{Key, Others, RunLogins};
    use crate::isolation::TestIsolation;
    use al_vm::{Engine, Session};

    /// Codeunits that start from equal data run the other logins once; other data runs them again, and so does a
    /// result another codeunit may not take.
    #[test]
    fn the_other_logins_are_kept_for_equal_data_only() {
        let engine = Engine::new(al_ir::Program::default(), Vec::new());
        let scratch = super::super::Scratch::new(crate::host::RunClock::At(1_792_101_623_000));
        let at = Session::new(engine.clone()).time_stands_at();
        let key = |data| Key {
            data,
            at,
            made: super::super::install_once::Key::of(&engine, &scratch),
            own: None,
            isolation: (TestIsolation::Codeunit, false),
            login: crate::login::Login::None,
            skipped: Vec::new(),
            after_refusal: false,
            numbers_unmeasured: None,
        };
        let kept = RunLogins::default();
        let runs = std::cell::Cell::new(0);
        let get = |data, shared| {
            let run = || {
                runs.set(runs.get() + 1);
                let mut session = Session::new(engine.clone());
                let others = Others {
                    after_one: session.left_stamp(),
                    after_two: session.left_stamp(),
                    read: Vec::new(),
                };
                Some((others, shared))
            };
            assert!(kept.get(key(data), &engine, run).is_some());
            runs.get()
        };
        assert_eq!(get(1, true), 1);
        assert_eq!(get(1, true), 1, "equal data: kept");
        assert_eq!(get(2, true), 2, "other data: run");
        assert_eq!(get(3, false), 3);
        assert_eq!(get(3, false), 4, "not to be shared: each runs its own");
    }
}
