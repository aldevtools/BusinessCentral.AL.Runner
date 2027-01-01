//! What the login of a partner dependency app left that does not depend on the logins before it (al-runner issue 12677,
//! assumption `partner-login-isolated-storage`). BC logs in once per company at each publish of an app and then once in the
//! test session, so other sessions logged in before the test session did, and how many depends on the tool.
//!
//! A login does what its code does with the state it finds and with its own session (id, time, client, Guids). So the
//! logins of [`OTHERS`] and then the test session's run aside, one after the other, on the data from before the test
//! session's login ([`Before`]). Where all of these and the test session's own login find alike what login code reads,
//! the next login of either kind finds it alike too and does the same, and so on for any number of logins. No number is
//! measured or assumed. What that covers:
//! - Read: an isolated storage entry a login did not write itself before (al-vm `LoginReads`; any DataScope, any app), a
//!   table a partner subscriber touched, by its rows without the system fields, and the number sequences. One that
//!   differs: the codeunit is not run, as a later login may do anything, also write what no login here wrote.
//! - An entry nobody reads and that the test session's login leaves otherwise without the others: its read is refused. One
//!   it writes from its own session or clock is alike in both, and served.
//! - A login that raises an error did not end, and one that changes the session language or WorkDate is refused by
//!   `partner_login::raise`: the codeunit is not run. A deleted entry is one that is not there.
//! - SingleInstance globals start new in each session: a read of one that differs is refused. Manual bindings must be alike.
//!   Tables and group 1 filters the other logins wrote are refused as those the test session's login wrote.
//!
//! Not seen: a login that compares its own session id, clock, client, company or user with a constant neither kind of
//! login here meets; a copy made before the first test by a test runner event subscriber, in a codeunit whose own reach
//! does not use isolated storage (main's answer).
//!
//! The codeunits of a run that start from the same data run these logins once ([`RunLogins`], found by [`Key`]).
//!
//! Entry points: [`Before::of`], [`Before::settle`].

use crate::install::{CompanyOpenWrites, NotOpened};
use al_builtins::assumptions::HitBits;
use al_sema::lower::Lowered;
use al_vm::{Baseline, COUNTS_LOGINS, Engine, LeftStamp, LoginReads, Session, TextsRead, TimeAt};
use std::collections::BTreeSet;
use std::sync::{Arc, Mutex, PoisonError};

const DAY_MS: i64 = 86_400_000;

/// A login of another session before the test session's, without a client, as one that installs an app (al-vm
/// `Session::set_install_without_client`).
struct OtherLogin {
    session_id: i32,
    /// How long before the test session, in milliseconds.
    earlier_ms: i64,
    guid_seed: i32,
}

/// Two, so that a login without a client also runs on what one left. The ids are far from those of install sessions
/// (al-vm `install_session.rs`) and of the session runner 130450 runs its codeunits in.
const OTHERS: &[OtherLogin] = &[
    OtherLogin {
        session_id: 900_001_000,
        earlier_ms: 2 * DAY_MS,
        guid_seed: 900_001,
    },
    OtherLogin {
        session_id: 900_002_000,
        earlier_ms: DAY_MS,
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
    /// would move the clock on. Every table is watched, for `PartnerLogin::accessed`.
    pub(super) fn begin(&self, session: &mut Session) {
        session.set_install_without_client(self.other.is_some());
        session.set_time(self.at, self.other.map_or(0, |other| other.earlier_ms));
        let tables = 0..session.engine.program.objects.len() as u32;
        session.store_mut().watch(tables.collect());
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

/// The rows of some tables without the system fields, per company and table that holds one.
type Rows = std::collections::BTreeMap<(String, u32), crate::login_replay::LinesDigest>;

/// What a login leaves.
struct Left {
    stamp: LeftStamp,
    /// The rows of [`Others::accessed`].
    rows: Rows,
}

/// The logins that ran aside.
struct Others {
    /// What each left; the test session's is the last.
    left: Vec<Left>,
    reads: Vec<LoginReads>,
    accessed: BTreeSet<u32>,
    /// The tables whose rows or group 1 filters they wrote.
    tables: BTreeSet<u32>,
    group1: BTreeSet<u32>,
    hits: HitBits,
    /// The resource texts each of these logins read.
    read: Vec<TextsRead>,
}

/// The rows of `tables` in `session`; `None`: one has no form to compare.
fn rows(session: &mut Session, tables: &BTreeSet<u32>) -> Option<Rows> {
    let defs = session.engine.clone();
    let mut out = Rows::new();
    for table in (session.store_mut().committed_rows()).filter(|t| tables.contains(&t.object) && !t.is_empty()) {
        let def = defs.tables[table.object as usize].as_deref()?;
        let own = |row: &al_data::Row| -> al_data::Row {
            (row.iter().zip(&def.fields))
                .filter(|(_, field)| field.id < 2_000_000_000)
                .map(|(value, _)| value.clone())
                .collect()
        };
        let rows: Vec<al_data::Row> = table.rows().map(own).collect();
        let digest = crate::login_replay::table_digest(table.company, table.object, rows.len(), rows.iter()).ok()?;
        out.insert((table.company.to_string(), table.object), digest);
    }
    Some(out)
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

    /// Settles `session`, whose login just ran and noted `wrote`, where its codeunit can read the isolated storage the
    /// login changed (`partner_login::login_storage_unsettled`). `login`: a new session on the data given, after its
    /// login, as the session given; `None`: the login did not end. `kept`: what the run knows of these logins. Returns
    /// the assumptions the other logins took. `Err`, main's answer: the codeunit is not run.
    pub(super) fn settle(
        self,
        lowered: &Lowered,
        session: &mut Session,
        wrote: &mut CompanyOpenWrites,
        kept: &RunLogins,
        login: impl Fn(&Baseline, &LoginAs) -> Option<(Session, CompanyOpenWrites)>,
    ) -> Result<HitBits, NotOpened> {
        if !crate::partner_login::login_storage_unsettled(lowered, session) {
            return Ok(HitBits::default());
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
        let run = || run_others(&installed, at, &login);
        let others = match key {
            Some(key) => kept.get(key, &session.engine.clone(), run),
            None => run().map(|(others, _)| Arc::new(others)),
        }
        .ok_or_else(not_run)?;
        let own = Left {
            stamp: session.left_stamp(),
            rows: rows(session, &others.accessed).ok_or_else(not_run)?,
        };
        let Some(last) = others
            .left
            .last()
            .filter(|_| others.alike_where_read(&own, session.take_login_reads()))
        else {
            return Err(not_run());
        };
        let differ = own.stamp.changed(&last.stamp);
        if differ.session.is_some() {
            return Err(not_run());
        }
        for object in differ.singles.into_keys() {
            let name = &lowered.program.objects[object].name;
            let why = format!("a read of a global of SingleInstance codeunit {name} {COUNTS_LOGINS}");
            if !session.mark_single_unmeasured(object, why.clone().into()) {
                return Err(NotOpened::from(format!(
                    "a later login made its instance, the test session's did not: {why}"
                )));
            }
        }
        wrote.partner_login.tables.extend(&others.tables);
        wrote.partner_login.group1.extend(&others.group1);
        session.settle_login_storage(&last.stamp);
        Ok(others.hits)
    }
}

impl Others {
    /// Whether `own`, which read `reads`, and all of these find alike what one of them read.
    fn alike_where_read(&self, own: &Left, reads: LoginReads) -> bool {
        let stamps: Vec<&LeftStamp> = std::iter::once(own).chain(&self.left).map(|left| &left.stamp).collect();
        let same = |left: &Left| left.rows == own.rows && !own.stamp.changed(&left.stamp).number_sequences;
        self.left.iter().all(same) && !self.reads.iter().chain([&reads]).any(|reads| reads.differ(&stamps))
    }
}

/// Runs the logins of [`OTHERS`] and then the test session's, each on what the one before left, the first on `installed`;
/// also whether another codeunit may take what they left. `None`: one did not end.
fn run_others(
    installed: &Baseline,
    at: TimeAt,
    login: impl Fn(&Baseline, &LoginAs) -> Option<(Session, CompanyOpenWrites)>,
) -> Option<(Others, bool)> {
    let mut ran: Vec<(Session, CompanyOpenWrites)> = Vec::new();
    for other in OTHERS.iter().map(Some).chain([None]) {
        let data = ran.last_mut().map(|(session, _)| session.capture_baseline());
        ran.push(login(data.as_ref().unwrap_or(installed), &LoginAs { other, at })?);
    }
    let hits = al_builtins::assumptions::hit_bits();
    let of = |tables: fn(&crate::partner_login::PartnerLogin) -> &BTreeSet<u32>| -> BTreeSet<u32> {
        (ran.iter().flat_map(|(_, wrote)| tables(&wrote.partner_login)).copied()).collect()
    };
    let (accessed, tables, group1) = (of(|l| &l.accessed), of(|l| &l.tables), of(|l| &l.group1));
    let mut others = Others {
        left: Vec::new(),
        reads: Vec::new(),
        accessed,
        tables,
        group1,
        hits,
        read: Vec::new(),
    };
    let mut shared = true;
    for (session, _) in &mut ran {
        others.reads.push(session.take_login_reads());
        others
            .read
            .push(TextsRead::now(session.resource_reads(), &session.engine));
        shared &= !session.test_object_was_read();
        others.left.push(Left {
            rows: rows(session, &others.accessed)?,
            stamp: session.left_stamp(),
        });
    }
    Some((others, shared))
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
                let others = Others {
                    left: Vec::new(),
                    reads: Vec::new(),
                    accessed: Default::default(),
                    tables: Default::default(),
                    group1: Default::default(),
                    hits: Default::default(),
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
