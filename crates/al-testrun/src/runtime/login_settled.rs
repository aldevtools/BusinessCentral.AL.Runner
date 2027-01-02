//! Whether what the logins leave depends on how many logins ran, for the login of a partner dependency app that changes
//! isolated storage (al-runner issue 12677, assumption `partner-login-isolated-storage`). BC logs in once per company at
//! each publish of an app and then once in the test session, so other sessions logged in before the test session did, and
//! how many depends on the tool.
//!
//! A login does what its code does with the data it finds and with its own session (id, time, client, Guids). So the data
//! is settled where a login leaves the same after another login as without it. The logins of two other sessions, [`FIRST`]
//! and [`SECOND`], and of the test session run aside, on a replay of the install run (`login_points.rs`):
//! - After each partner app, SECOND after FIRST leaves what SECOND leaves alone. Then each login takes back what the one
//!   before it did, so by induction any number of logins there leaves that data. No number is measured or assumed.
//! - The test session's login after all of them leaves what its own login left without them.
//!
//! Compared is the whole data ([`Data`]), whoever wrote it: every row of every table with its system fields, the
//! AutoIncrement counters, the number sequences and isolated storage. The two logins compared are of the same session, so
//! what one stores of its own id, clock or Guids is alike. A login that counts logins anywhere, or moves a row version at
//! each login, is not settled.
//!
//! Then the codeunit runs and what the earlier logins left is unsure (al-runner issue 10624): a read of an isolated storage
//! key the codeunit has not written itself is refused (al-vm `login_left_storage.rs`), the tables that differ, here or
//! between the logins of a point, refuse their readers, and every test takes the assumption. That holds only where isolated
//! storage is all that can differ with the number of logins. The codeunit is not run where the partner login code can change
//! more, which its code says and not these few logins (`partner_login::PartnerLogin::made_from_unsure_storage`), where
//! install code after the first of these logins or session-open code read isolated storage (a copy may be anywhere), where
//! other data than tables and storage differs, or where a login did not end.
//!
//! One difference is none: an isolated storage key only the further logins left whose name holds the session id of one of
//! them ([`holds_number`]). BC keeps one such key per login
//! (corpus-pr3147:"LUT Iso First"/Isolated_LoginKeys_ReadInTheFirstTest, key `o-<id>`), but AL cannot list the keys, so
//! only code that knows that id reads it. An id a login keeps where a test reads it (a row, the value of another key) is a
//! difference by itself, and the ids of [`FIRST`] and [`SECOND`] are in no name by chance.
//!
//! Session state, of the test session's own login and its login aside: SingleInstance globals start new in each session, and
//! a read of one that differs is refused. Manual bindings, the group 1 filters, the session language and WorkDate must be
//! alike. A login that raises an error did not end, and one that changes the session language or WorkDate is refused by
//! `partner_login::raise`: the codeunit is not run.
//!
//! Any of these logins that reads or changes other state of the session or the server (the row version counter, scheduled
//! tasks, the encryption key, the media store, a DotNet member, ...) is not settled either, but unsure as above: that state
//! is neither compared nor handed on to the next login. What may be touched is an allowlist (al-vm `login_touched.rs`).
//!
//! Nor is a login that met an object or a declaration of an app installed after its own, which an earlier login did not
//! find (`login_later_apps.rs`).
//!
//! Not seen: a login that compares its own session id, clock, client, company or user with a constant none of the logins
//! here meets; code that computes the id of an earlier session, or reads it from the platform table Session Event, and
//! asks for the key with that id; a copy made before the first test by a test runner event subscriber, in a codeunit whose
//! own reach does not use isolated storage (main's answer).
//!
//! The codeunits of a run that start from the same data run these logins once ([`RunLogins`], found by [`Key`]).
//!
//! Entry points: [`Before::of`], [`Before::settle`].

use crate::install::{CompanyOpenWrites, NotOpened};
use crate::login_replay::{LinesDigest, store_table_digests};
use al_builtins::assumptions::{Assumption, HitBits};
use al_sema::lower::Lowered;
use al_vm::{AutoIncrementCounters, Baseline, COUNTS_LOGINS, Engine, LeftStamp, Session, TextsRead, TimeAt};
use std::collections::{BTreeMap, BTreeSet};
use std::sync::{Arc, Mutex, PoisonError};

/// A login of another session before the test session's, without a client, as one that installs an app (al-vm
/// `Session::set_install_without_client`).
pub(super) struct OtherLogin {
    session_id: i32,
    /// How long before the test session, in milliseconds.
    earlier_ms: i64,
    guid_seed: i32,
}

/// A day before [`SECOND`], which is of the test session's day: a login may count the logins of one day, or the days. The
/// ids are far from those of install sessions (al-vm `install_session.rs`) and of the session runner 130450 runs its
/// codeunits in.
pub(super) const FIRST: OtherLogin = OtherLogin {
    session_id: 900_001_000,
    earlier_ms: 86_400_000,
    guid_seed: 900_001,
};
pub(super) const SECOND: OtherLogin = OtherLogin {
    session_id: 900_002_000,
    earlier_ms: 1_000,
    guid_seed: 900_002,
};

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
    /// The apps not installed yet where the login runs (`login_points.rs`).
    hidden: Option<std::collections::BTreeSet<u32>>,
}

impl LoginAs {
    pub(super) fn new(
        other: Option<&'static OtherLogin>,
        at: TimeAt,
        hidden: Option<std::collections::BTreeSet<u32>>,
    ) -> Self {
        LoginAs { other, at, hidden }
    }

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

    /// Before the login of `session`, which has its data: the data of a login before it holds later stamps and Guid draws,
    /// which would move the clock and the Guids on.
    pub(super) fn begin(&self, session: &mut Session) {
        session.set_apps_not_installed(self.hidden.clone());
        session.set_install_without_client(self.other.is_some());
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

/// What a login leaves: its session state, and the whole data.
pub(super) struct Data {
    /// Also the number sequences and isolated storage.
    stamp: LeftStamp,
    /// Every table that holds a row, by all its fields.
    rows: BTreeMap<(String, u32), LinesDigest>,
    /// What `rows` leaves out: the tables emptied, the companies copied and deleted.
    marks: al_data::memory::CommittedMarks,
    auto_increment: AutoIncrementCounters,
}

impl Data {
    /// `None`: a row has no form to compare.
    pub(super) fn of(session: &mut Session) -> Option<Data> {
        let engine = session.engine.clone();
        let store = session.store_mut();
        Some(Data {
            rows: store_table_digests(&engine, store).ok()?,
            marks: store.committed_marks(),
            stamp: session.left_stamp(),
            auto_increment: session.auto_increment_counters(),
        })
    }

    /// Whether the data is the same as `other`, which the logins `extra` ran before, the session state apart. A key named by
    /// the session id of one of these is no difference (module header).
    pub(super) fn same(&self, other: &Data, extra: &[&OtherLogin]) -> bool {
        let named = |key: &&str| extra.iter().any(|login| holds_number(key, login.session_id));
        let keys = self.stamp.isolated_storage_added(&other.stamp);
        keys.is_some_and(|added| added.iter().all(named))
            && !self.stamp.changed(&other.stamp).number_sequences
            && self.rows == other.rows
            && self.marks == other.marks
            && self.auto_increment.tables_differing(&other.auto_increment).is_empty()
    }

    /// The tables whose rows or AutoIncrement counter differ from `other`'s. `None`: other data than tables and isolated
    /// storage differs.
    pub(super) fn tables_differing(&self, other: &Data) -> Option<BTreeSet<u32>> {
        if self.stamp.changed(&other.stamp).number_sequences || self.marks != other.marks {
            return None;
        }
        let rows = (self
            .rows
            .iter()
            .filter(|(table, rows)| other.rows.get(*table) != Some(*rows)))
        .chain(other.rows.iter().filter(|(table, _)| !self.rows.contains_key(*table)));
        let mut tables = self.auto_increment.tables_differing(&other.auto_increment);
        tables.extend(rows.map(|((_, table), _)| *table));
        Some(tables)
    }
}

/// Whether `text` holds `number` in its decimal digits, not as a part of a longer number.
fn holds_number(text: &str, number: i32) -> bool {
    let digits = number.to_string();
    text.split(|c: char| !c.is_ascii_digit()).any(|part| part == digits)
}

/// The logins that ran aside.
pub(super) struct Others {
    /// What the test session's leaves after the others; `None`: one of these logins did not end.
    pub(super) last: Option<Data>,
    /// At a point the second leaves otherwise after the first, or one met what the comparison cannot show.
    pub(super) unsure: bool,
    /// The tables that differ there.
    pub(super) tables: BTreeSet<u32>,
    /// Install code read isolated storage after one of these logins: what it then wrote may be made from it.
    pub(super) installs_read: bool,
    pub(super) hits: HitBits,
    /// The resource texts each of these logins read.
    pub(super) read: Vec<TextsRead>,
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
    Installed(Box<(TimeAt, Option<Key>)>),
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
            session.forget_install_storage_reads();
            Before::Installed(Box::new((session.time_stands_at(), key(session))))
        }
    }

    /// Settles `session`, whose login just ran, where its codeunit can read the isolated storage the login changed
    /// (`partner_login::login_storage_unsettled`). `login`: a new session on the data given, after its login, as the
    /// session given; `None`: the login did not end. `kept`: what the run knows of these logins. `left`: what the login
    /// left, which gets what is unsure besides isolated storage. Returns the assumptions the other logins took. `Err`: the
    /// codeunit is not run.
    pub(super) fn settle(
        self,
        lowered: &Lowered,
        session: &mut Session,
        left: &mut crate::partner_login::PartnerLogin,
        kept: &RunLogins,
        replay: &super::login_points::Replay,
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
        let (at, key) = *installed;
        let run = || super::login_points::run_others(lowered, at, replay, &login);
        let others = match key {
            Some(key) => kept.get(key, &session.engine.clone(), run),
            None => run().map(|(others, _)| Arc::new(others)),
        }
        .ok_or_else(not_run)?;
        let last = others.last.as_ref().ok_or_else(not_run)?;
        let own = Data::of(session).ok_or_else(not_run)?;
        let differ = own.stamp.changed(&last.stamp);
        if differ.session.is_some() || !own.stamp.group1_changed(&last.stamp).is_empty() {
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
        if others.unsure || not_compared(lowered, session) || !own.same(last, &[&FIRST, &SECOND]) {
            let mut tables = own.tables_differing(last).ok_or_else(not_run)?;
            tables.extend(&others.tables);
            return match others.installs_read || left.made_from_unsure_storage(lowered, session, tables) {
                true => Err(not_run()),
                false => {
                    session.login_storage_is_unsure();
                    // Every test: a row that only an earlier login wrote, in a table no login code names, is not detected.
                    Ok(others.hits.with(Assumption::PartnerLoginIsolatedStorage))
                }
            };
        }
        session.login_storage_is_settled();
        // The replay logged in at the places of the run's install order, which is one of several BC may take.
        Ok(match crate::install_orders::has_independent_partner_apps(lowered) {
            true => others.hits.with(Assumption::PartnerLoginIsolatedStorage),
            false => others.hits,
        })
    }
}

/// Whether the login of `session`, which just ran, met what the comparison cannot show: state that is not compared, or an
/// app installed later.
pub(super) fn not_compared(lowered: &Lowered, session: &Session) -> bool {
    session.login_touched_other() || super::login_later_apps::meets(lowered, session)
}

#[cfg(test)]
mod tests {
    use super::{BTreeSet, Key, Others, RunLogins};
    use crate::isolation::TestIsolation;
    use al_vm::{Engine, Session};

    #[test]
    fn a_number_in_a_name_is_a_whole_one() {
        for name in ["5", "Sid-5", "5-Sid", "a5b", "15-5"] {
            assert!(super::holds_number(name, 5), "{name}");
        }
        for name in ["", "Sid", "15", "Sid-50", "05"] {
            assert!(!super::holds_number(name, 5), "{name}");
        }
    }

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
                    last: None,
                    unsure: false,
                    tables: BTreeSet::new(),
                    installs_read: false,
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
