//! Whether the answer to an ask of the subscribers of `Global Triggers` for a table's setup (globaltriggers.rs
//! `global_setup`) is an effect of the run's one held login: the session that ran a login of its own on the same data
//! (al-testrun runtime/run.rs `fresh_login`) is asked for every table the codeunit's session asks for, in the same order.
//! Of an ask only the answer reaches the test's code, so an ask that session answers alike gives a test nothing of the
//! held login that a later test can read (assumptions `hub-disabled-login-once`, `hub-login-later-runners`).
//!
//! Entry points: [`Session::compare_asks_with`], [`Session::own_ask_starts`], [`Session::own_ask_agrees`].

use crate::setup_ask_left::HELD_IN_A_TEST;
use crate::state_render::Stamps;
use crate::state_stamp::{FreshGlobals, Single, singles_changed};
use crate::stop_left::BeforeCode;
use crate::{LeftChange, Session, ThreadFollows};
use al_builtins::assumptions::{HitBits, add_hit_bits, take_hit_bits};
use al_builtins::value::SingleMark;
use al_data::TableDef;
use std::collections::{BTreeMap, BTreeSet};

/// The session that ran a login of its own, and what the codeunit's own code changed in the codeunit's session since the
/// two were compared, asks apart: that session does not hold it.
pub(crate) struct OwnLoginAsks {
    /// `None`: what it would answer is no longer known. An ask of it raised an error or read what the codeunit's own code
    /// changed, or that code changed session state no ask can be told to leave unread.
    session: Option<Box<Session>>,
    singles: BTreeSet<usize>,
    tables: BTreeSet<u32>,
    /// The codeunit's session after its last ask (at first: when the two were compared), and its store's change counter.
    last: BeforeCode,
    since: u64,
    /// The SingleInstance codeunits' globals then, a record's stamps as the numbers it holds: read against the counts of now
    /// (`LeftChange::singles`), every temporary record a Commit passed would count as changed.
    globals: BTreeMap<usize, Single>,
    fresh: FreshGlobals,
}

impl Session {
    /// `own` ran a login of its own on the data this session took the held login on, and no code of the codeunit ran yet
    /// (al-testrun runtime/held_login.rs `against_fresh`). Each session starts without.
    pub fn compare_asks_with(&mut self, own: Session) {
        let mut fresh = FreshGlobals::new();
        let asks = OwnLoginAsks {
            globals: self.singles_of(None, &mut fresh, Stamps::AsHeld),
            fresh,
            session: Some(Box::new(own)),
            singles: BTreeSet::new(),
            tables: BTreeSet::new(),
            last: self.before_code(),
            since: self.store.change_counter(),
        };
        self.events.event_stats.own_login_asks.replace(Some(Box::new(asks)));
    }

    /// Whether this session's setups were compared with those of a login of its own.
    pub(crate) fn asks_compared(&self) -> bool {
        self.events.event_stats.own_login_asks.borrow().is_some()
    }

    /// An ask starts: notes what the codeunit's own code changed since the last one. `None`: no session to compare with, or
    /// the ask runs inside another, whose answer the caller compares.
    pub(crate) fn own_ask_starts(&mut self) -> Option<Box<OwnLoginAsks>> {
        let mut asks = self.events.event_stats.own_login_asks.take()?;
        if asks.session.is_some() {
            let left = self.code_left(&asks.last, &|_, field| of_the_test(field));
            let globals = self.singles_of(None, &mut asks.fresh, Stamps::AsHeld);
            asks.singles
                .extend(singles_changed(&asks.globals, &globals, None).keys());
            asks.tables.extend(self.store.tables_changed_since(asks.since));
            let others = LeftChange {
                singles: Default::default(),
                random: false,
                number_sequences: false,
                ..left.change
            };
            if others != LeftChange::default() || !left.group1.is_empty() || left.fields.is_some() {
                asks.session = None;
            } else if let Some(own) = &mut asks.session {
                self.hand_seeds_on(own);
            }
        }
        Some(asks)
    }

    /// What a session with a login of its own holds of this session whatever its login did: the seeds, which the runner gives
    /// each test method anew ([`Session::seed_test_method`]), and the number sequences, which are the database's. The two
    /// sessions held the same of both when they were compared ([`Session::left_lines_but_singles`]).
    fn hand_seeds_on(&self, own: &mut Session) {
        own.rng = self.rng.clone();
        (own.randomized_with_seed, own.run_seeded_in_test) = (self.randomized_with_seed, self.run_seeded_in_test);
        (own.unseeded_base, own.unseeded_randomizes) = (self.unseeded_base, self.unseeded_randomizes);
        (own.random_draws, own.reseeded_in_test) = (self.random_draws, self.reseeded_in_test);
        (own.inherited_draws, own.carried_draws) = (self.inherited_draws, self.carried_draws);
        (own.guid_key, own.next_guid) = (self.guid_key, self.next_guid);
        (own.clock_key, own.clock_draws) = (self.clock_key, self.clock_draws);
        own.sequences.clone_from(&self.sequences);
        own.sequences_changed.clone_from(&self.sequences_changed);
    }

    /// The ask of the setup of `t` that `asks` started ended with `answer` (`None`: it raised an error). Whether a login of
    /// the session's own answers alike, and its ask leaves the same number sequences, `Random` sequence, isolated storage,
    /// language and WorkDate.
    pub(crate) fn own_ask_agrees(
        &mut self,
        asks: Option<Box<OwnLoginAsks>>,
        t: &TableDef,
        answer: Option<[bool; 6]>,
    ) -> bool {
        let Some(mut asks) = asks else {
            return false;
        };
        let own = asks.answer(t);
        let left_alike = (asks.session.as_ref())
            .is_some_and(|s| s.state_stamp() == self.state_stamp() && s.random_state() == self.random_state());
        if asks.session.is_some() {
            asks.last = self.before_code();
            asks.globals = self.singles_of(None, &mut asks.fresh, Stamps::AsHeld);
            asks.since = self.store.change_counter();
        }
        self.events.event_stats.own_login_asks.replace(Some(asks));
        left_alike && own.is_some() && own == answer
    }
}

/// The rows of the session field table that a test method's run changes and a subscriber's answer does not read: what the
/// runner sets around a test, its transaction and handler functions, the setups asked, where in the test's code the ask comes
/// (the subscribers, guarded runs and queued writes running); or that both sessions hold ([`Session::hand_seeds_on`]); or
/// that makes the ask of the codeunit's own session raise (`unmeasured`: the number sequences and isolated storage keys the
/// runner refuses), whose answer is compared.
fn of_the_test(field: &str) -> bool {
    let own = [
        "clock_key",
        "guid_key",
        "sequences_changed",
        "unmeasured",
        "events.isolated_subscribers",
        "tx.guarded_bodies",
        "tx.guarded_runs",
        "tx.queue_pending",
        "tx.tx_world",
        "tx.open",
        "ui_state",
        "pages",
        "events.global_setups",
        "events.subscriber_stack",
    ];
    HELD_IN_A_TEST.contains(&field) || own.contains(&field)
}

impl OwnLoginAsks {
    /// What the session with a login of its own answers for `t`; `None`: not known. The marks and the thread-locals of
    /// this thread are as before.
    fn answer(&mut self, t: &TableDef) -> Option<[bool; 6]> {
        let session = self.session.as_mut()?;
        session.store.watch(self.tables.clone());
        let had: BTreeSet<usize> = session.singletons.keys().copied().collect();
        // Only a marked instance has its reads noted. The mark adds no entry.
        for inst in session.singletons.values() {
            (inst.borrow_mut().unmeasured).get_or_insert(SingleMark::Held(HitBits::EMPTY));
        }
        let (marks, follows) = (take_hit_bits(), ThreadFollows::now());
        let (asked, uses) = session.marked_uses_in(|s| s.global_setup(t));
        take_hit_bits();
        add_hit_bits(marks);
        follows.put_back();
        let mut made = session.singletons.keys().filter(|o| !had.contains(o));
        let read_a_change = session.store.watch_hit().is_some()
            || uses.read.iter().any(|o| self.singles.contains(o))
            || made.any(|o| self.singles.contains(o));
        match asked {
            Ok(setup) if !read_a_change => Some(setup.answer()),
            _ => {
                self.session = None;
                None
            }
        }
    }
}
