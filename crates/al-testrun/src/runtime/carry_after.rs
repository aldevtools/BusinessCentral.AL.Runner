//! A codeunit that comes after a carry-chain member: what it watches, when what it found is refused, and where it
//! starts again. One owner for the walk (`chain_walk.rs`) and the re-run after the parallel part (`corpus.rs`).
//!
//! A later codeunit sees what a codeunit under Disabled isolation committed (QuCommitIsolation.al:711-760
//! QU_D11_NextCodeunitSees, corpus:"LT RQ Disabled B" RQ_D11_NextCodeunitSees). What a member left when a test of it
//! did not pass or was not run, or when it changed isolated storage or a number sequence, is not known or not followed
//! (`run.rs` `carry_disabled`, [`Carried::unfinished`], [`Carried::storage_why`]): a later codeunit that reads it is
//! refused. It reads a table whose rows are not known when its run read or wrote it (`Scratch::leak_hits`,
//! [`Carried::unknown`]), and number sequences and isolated storage when its run made a NumberSequence or IsolatedStorage
//! call ([`After::read_storage`]). What a member left after a test of it ran after a refused step is not BC's
//! ([`Carried::after_refused`]): a later codeunit that reads it runs flagged (ADR-083 decision 7, `After::mark`).
//!
//! A codeunit that comes after a carry-chain member, one rule for the walk (`chain_walk.rs`) and the re-run after the
//! parallel part (`corpus.rs`): `After` (whether a run read what the carry left, `read`; the refusal when that is not
//! known or not followed, `refusal`, and for a codeunit outside the chain `outside_refusal`, with handlers after a hub
//! member, `handlers_unpinned`; the keys not followed for a codeunit whose OnRun BC runs twice, `After::onrun_known`),
//! `leak` (the tables to watch, `Unit::leak`), `has_handlers`, and `place_unpinned`: the
//! refusal text of a runner 130450 codeunit of the `--strict-order` walk that read what a hub-leg writer of unknown
//! place left, naming that writer (`strict_walk.rs` `Unpinned`, `HubLeft`). Entry points: `After::new`,
//! `place_unpinned`.

use super::run::Carried;
use super::*;
use std::collections::BTreeSet;

/// What a carry left, for `Unit::leak`.
#[derive(Debug, Default)]
pub(super) struct Left {
    /// The tables it left rows in: a run notes in `leak_hits` the ones it reads.
    pub(super) tables: BTreeSet<u32>,
    /// What of it is not known: a test that reads it is refused ([`After::refused`]).
    pub(super) unknown: al_vm::started_open::UnknownState,
}

pub(super) type Leak = Option<Arc<Left>>;

/// What of a run after a carry is refused ([`After::refused`]).
pub(super) enum Refused<'a> {
    /// Every test, for this reason.
    All(&'a String),
    /// The test at this index of the run's outcomes and every test after it, for this reason.
    From(usize, &'a String),
}

impl<'a> Refused<'a> {
    /// The reason.
    pub(super) fn why(&self) -> &'a String {
        match self {
            Refused::All(why) | Refused::From(_, why) => why,
        }
    }

    /// `by_test` with a reason that holds for the whole run: every test is refused, with the text of what the run read when
    /// it read something (as before the per test refusal), else the whole run's.
    pub(super) fn with_whole(by_test: Option<Refused<'a>>, whole: Option<&'a String>) -> Option<Refused<'a>> {
        match whole {
            None => by_test,
            Some(whole) => Some(Refused::All(by_test.map_or(whole, |b| b.why()))),
        }
    }

    /// The index of the first test refused.
    pub(super) fn first(&self) -> usize {
        match self {
            Refused::All(_) => 0,
            Refused::From(first, _) => *first,
        }
    }

    /// Refuses these tests of `done`.
    pub(super) fn apply(&self, done: &mut [(String, crate::Outcome)]) {
        super::corpus::refuse_from(done, self.first(), self.why());
    }
}

/// A codeunit that comes after the chain member that left a carry (with what the members before it left): what of the
/// carry its run looks at and why that can be refused.
pub(super) struct After<'c> {
    /// The stores the carry changed, number sequences and isolated storage apart: a run that made a call of one of these
    /// kinds counts as reading what the carry left ([`After::read_storage`]). The two stores are separate in the runner and
    /// a call reads only its own, so a run of the other kind reads nothing of the carry (`al_vm::StorageKinds`).
    storage: al_vm::StorageSet,
    /// The part of `storage` that `storage_why` covers (`Carried::unpinned`): a run that read only the rest is not refused
    /// for it.
    unpinned: &'c al_vm::StorageSet,
    /// For a codeunit whose OnRun BC runs twice (`onrun.rs` `runs_twice`): the isolated storage a run with one OnRun does
    /// not answer for ([`changed_isolated`]). `None` for every other codeunit.
    one_run: Option<al_vm::StorageSet>,
    /// A discovery pass that did not run to its end left the carry, and the codeunit's static reach can touch number
    /// sequences or isolated storage (`Carried::storage_by_reach`): it counts as reading them whatever its run called.
    storage_by_reach: bool,
    /// The tables of the carry whose rows are not known (`Carried::unknown`; all of them when it is unbounded,
    /// `Carried::unbounded`).
    unknown: &'c BTreeSet<u32>,
    storage_why: Option<String>,
    unfinished: Option<String>,
    after_refused: Option<super::after_refused::Step>,
    /// What isolated storage holds rests on the first of two runs of an earlier OnRun (`Carried::onrun_named_changed`).
    onrun_named_changed: bool,
    /// A codeunit outside the chain with handlers after a member on the TestRunnerHub ([`handlers_unpinned`]).
    handlers: Option<String>,
    /// The codeunit is the shape measured after Disabled hub writers ([`after_disabled_measured`]): `handlers` then applies
    /// only to a run that read a table other than the login's ([`After::outside_login`]).
    served: bool,
}

impl<'c> After<'c> {
    /// Codeunit `oi` after `carry`, which a member of hub leg `leg` left (`carry.hub_disabled`: every hub writer of it ran
    /// under Disabled isolation).
    pub(super) fn new(engine: &Arc<al_vm::Engine>, lowered: &Lowered, carry: &'c Carried, oi: usize, leg: u8) -> Self {
        After {
            storage: carry.storage.clone(),
            unpinned: &carry.unpinned,
            one_run: super::onrun::runs_twice(lowered, oi).then(|| changed_isolated(carry)),
            storage_by_reach: carry.storage_by_reach && super::discovery::reach_reads_storage(engine, lowered, oi),
            unknown: unknown_tables(carry),
            storage_why: carry.storage_why.clone(),
            unfinished: carry.unfinished.clone(),
            after_refused: carry.after_refused.clone(),
            onrun_named_changed: carry.onrun_named_changed,
            handlers: handlers_unpinned(lowered, oi, leg),
            served: after_disabled_measured(lowered, oi, carry.hub_disabled),
        }
    }

    /// Whether run `r` read the storage or numbers the carry changed: its OnRun, tests or their handlers made a
    /// NumberSequence or IsolatedStorage call of a kind the carry changed (`Scratch::storage_calls`), the only calls that read what a number sequence
    /// or isolated storage holds (al-vm `Session::storage_calls`). The other runner steps are left out, as main's static
    /// reach left them out. After an OnRun that named a changed key any isolated storage call reads it: which key that OnRun
    /// wrote, and which it did not, rests on the run BC keeps (`Carried::onrun_named_changed`).
    pub(super) fn read_storage(&self, r: &UnitResult) -> bool {
        let by_onrun = self.onrun_named_changed
            && (r.result.as_ref()).is_ok_and(|done| done.5.calls.kinds.contains(al_vm::StorageKind::IsolatedStorage));
        by_onrun || !self.storage.is_empty() && (self.storage_by_reach || self.read_by(&self.storage, r))
    }

    /// Whether run `r` made a call that read what `set` holds: a NumberSequence call reads only the sequence it names, an
    /// IsolatedStorage call the isolated storage (`al_vm::StorageSet::read_by`).
    fn read_by(&self, set: &al_vm::StorageSet, r: &UnitResult) -> bool {
        r.result.as_ref().is_ok_and(|done| done.5.calls.read(set))
    }

    /// Whether run `r` read what the carry left: a table it left rows in, or the storage it changed.
    pub(super) fn read(&self, r: &UnitResult) -> bool {
        self.read_storage(r) || r.result.as_ref().is_ok_and(|done| !done.5.leak_hits.is_empty())
    }

    /// Why what run `r` of a chain member found is refused: the storage the carry changed is not followed (when the run
    /// read it), or what the carry left is not known (when the run read that storage or a table whose rows are not
    /// known). The run as a whole: [`After::refused`] is the per test one.
    pub(super) fn refusal(&self, r: &UnitResult) -> Option<&String> {
        match r.result.as_ref() {
            Ok(done) => self.why(&done.5.calls, &done.5.leak_hits),
            Err(_) => self.why(&Default::default(), &Default::default()),
        }
    }

    /// Why what a stretch of a run that made `calls` and read the tables `tables` of the carry found is refused ([`After::refusal`]).
    fn why(&self, calls: &al_vm::StorageCalls, tables: &BTreeSet<u32>) -> Option<&String> {
        // The reason covers only what the link that gave it changed (`Carried::unpinned`); a run that read what another link
        // changed, pinned, has no reason of its own, and a link that did not pass has set its own (`Carried::storage_why`).
        let by_reach = self.storage_by_reach && !self.storage.is_empty();
        // A followed key named after an undone company open counts as unpinned (`al_vm::StorageCalls::unknown_key`).
        if by_reach || calls.unknown_key || calls.read(self.unpinned) {
            return self.storage_why.as_ref().or(self.unfinished.as_ref());
        }
        if tables.iter().any(|t| self.unknown.contains(t)) {
            self.unfinished.as_ref()
        } else {
            None
        }
    }

    /// Whether what run `r` did before its first test (its OnRun) is known. Then a later codeunit finds what it did, also
    /// when its own tests are refused.
    pub(super) fn onrun_known(&self, r: &UnitResult) -> bool {
        r.result.as_ref().is_ok_and(|done| {
            let before = done.5.per_test.before();
            self.why(&before.calls, &before.tables).is_none()
        })
    }

    /// Whether a run of this codeunit can need BC's second OnRun ([`After::one_run`]), before it ran.
    pub(super) fn may_need_second(&self) -> bool {
        self.after_refused.is_none() && self.one_run.as_ref().is_some_and(|set| !set.is_empty())
    }

    /// The tests of run `r` that a run with one OnRun does not answer for: an earlier codeunit changed isolated storage they
    /// or their OnRun look at, and BC runs the OnRun of this codeunit twice. A `Contains` and a `Delete` look at every key
    /// here, as they did before a call counted for the key it names.
    pub(super) fn one_run(&self, r: &UnitResult) -> Option<Refused<'_>> {
        self.refused_by(r, |calls, _| {
            (self.look_at_change(calls))
                .then(|| self.storage_why.as_ref().or(self.unfinished.as_ref()))
                .flatten()
        })
    }

    /// Whether `calls` look at isolated storage that an earlier codeunit changed, as [`After::one_run`] counts them.
    pub(super) fn look_at_change(&self, calls: &al_vm::StorageCalls) -> bool {
        (self.one_run.as_ref()).is_some_and(|set| !set.is_empty() && (calls.isolated_looked || calls.read(set)))
    }

    /// Whether run `r` named isolated storage that an earlier codeunit changed. When it did not, its `Contains`, `Delete` and
    /// SetEncrypted calls were on keys of its own, and both runs of its OnRun are known.
    pub(super) fn named_changed(&self, r: &UnitResult) -> bool {
        self.one_run.as_ref().is_some_and(|set| self.read_by(set, r))
    }

    /// What of run `r` of a chain member is refused ([`After::refusal`], per test): a run that read what the carry left
    /// before its first test (its OnRun) is refused whole. Otherwise each test is judged by what it read itself
    /// (`Scratch::per_test`), and a test that comes after a refused one in the same run is refused with it: what the
    /// refused test left of tables, single instances and globals is not BC's, and an earlier test of a run that ran
    /// from the carry as main did gives later tests only what it wrote. A run without per test reads (it did not end)
    /// is judged whole, and so are the calls no test owns (`PerTest::note_loose`). A named call reads only the key it names
    /// (corpus:"LT AC IsoStorage IsoLevel"/AC_IsoGet_DataScope_Text, session-system/ACIsolatedStorageIsolation.al:51-52 and :72:
    /// the Get of the key ac_missing, which the test never set, finds nothing); a test that makes no call reads none.
    pub(super) fn refused(&self, r: &UnitResult) -> Option<Refused<'_>> {
        if r.result.is_err() {
            return self.refusal(r).map(Refused::All);
        }
        self.refused_by(r, |calls, tables| self.why(calls, tables))
    }

    /// [`After::refused`] with `why` as the judge of one stretch of the run. `None` for a run without a result.
    fn refused_by<'s>(
        &self,
        r: &UnitResult,
        why: impl Fn(&al_vm::StorageCalls, &BTreeSet<u32>) -> Option<&'s String>,
    ) -> Option<Refused<'s>> {
        let done = r.result.as_ref().ok()?;
        let per_test = &done.5.per_test;
        if let Some(why) = why(&per_test.before().calls, &per_test.before().tables) {
            return Some(Refused::All(why));
        }
        done.0.iter().enumerate().find_map(|(at, (name, _))| {
            let mut of_test = per_test.tests().iter().filter(|(n, _)| n == name);
            let why = of_test.find_map(|(_, reads)| why(&reads.calls, &reads.tables))?;
            Some(Refused::From(at, why))
        })
    }

    /// Marks the tests of run `r` when it read what the carry left ([`After::read`]) and a test of a member ran after a
    /// refused step (ADR-083): each runs flagged with that step. Call it for a run that is not refused.
    pub(super) fn mark(&self, r: &mut UnitResult) {
        if self.read(r) {
            self.mark_read(r);
        }
    }

    /// [`After::mark`] for run `r` of a codeunit an earlier run of which read what the carry left: the run again from
    /// the carry (`corpus.rs`) watches no table, so its own `read` is not known.
    pub(super) fn mark_read(&self, r: &mut UnitResult) {
        if let Some(step) = &self.after_refused {
            super::after_refused::mark_unit(r, step);
        }
        if self.onrun_named_changed {
            mark_isolated_readers(r);
        }
    }

    /// [`After::refusal`] for a codeunit outside the chain whose run `r` read what the carry left; such a codeunit with
    /// handlers is refused after a hub member too ([`handlers_unpinned`]).
    pub(super) fn outside_refusal(&self, r: &UnitResult) -> Option<Refused<'_>> {
        Refused::with_whole(self.refused(r), self.outside_whole(r))
    }

    /// The refusals of a codeunit outside the chain that hold for its whole run: handlers after a hub member
    /// ([`handlers_unpinned`]), a table other than the login's ([`After::login_only`]).
    fn outside_whole(&self, r: &UnitResult) -> Option<&String> {
        self.handlers
            .as_ref()
            .filter(|_| !self.served)
            .or_else(|| self.login_only(r))
    }

    /// The refusal of a codeunit that is the measured shape ([`after_disabled_measured`]) when run `r` read a table the
    /// carry left that is not one the held login wrote ([`After::outside_login`]): the probe read the login rows only.
    pub(super) fn login_only(&self, r: &UnitResult) -> Option<&String> {
        self.handlers.as_ref().filter(|_| self.served && self.outside_login(r))
    }

    /// Whether run `r` read a table the carry left that is not one the held login wrote: the probe read the login rows
    /// only (corpus:"LGN RS After Writers Handler"/RS_ReadH_Rows 'LOGIN rows of the hub session' 1).
    fn outside_login(&self, r: &UnitResult) -> bool {
        r.result
            .as_ref()
            .is_ok_and(|done| !done.5.leak_hits.is_subset(&done.5.login_tables))
    }
}

/// Flags each test of run `r` that made an IsolatedStorage call, itself or before the first test, after an OnRun that named a
/// key an earlier codeunit changed: later codeunits find what the first of BC's two runs of it left (local BC, the 28 series,
/// minor 5: the same app, cell "PW Branches Reader"; assumption `test-codeunit-onrun-second-run`).
fn mark_isolated_readers(r: &mut UnitResult) {
    let Ok(done) = &mut r.result else { return };
    let calls = |reads: &super::test_reads::Reads| reads.calls.kinds.contains(al_vm::StorageKind::IsolatedStorage);
    let per_test = &done.5.per_test;
    let all = calls(per_test.before());
    for (test, outcome) in &done.0 {
        let own = || {
            per_test
                .tests()
                .iter()
                .any(|(name, reads)| name == test && calls(reads))
        };
        if !matches!(outcome, Outcome::NotRun(_)) && (all || own()) {
            super::after_refused::add_hit(&mut done.3, test, Assumption::TestCodeunitOnrunSecondRun);
        }
    }
}

/// The isolated storage keys `carry` follows by key (`Carried::followed_keys`).
fn followed_isolated(carry: &Carried) -> al_vm::StorageSet {
    let kinds = match carry.followed_keys.is_empty() {
        true => al_vm::StorageKinds::NONE,
        false => al_vm::StorageKinds::only(al_vm::StorageKind::IsolatedStorage),
    };
    let keys = al_vm::SeqScope::Keys(carry.followed_keys.clone());
    al_vm::StorageSet::new(kinds, Default::default(), keys)
}

/// The isolated storage a run with one OnRun does not answer for after `carry` ([`After::one_run`]): the keys not followed,
/// the keys followed, the keys that rest on an assumption (`Baseline::isolated_from_disabled`), and every key when a link of
/// the carry has no complete result and something is changed.
fn changed_isolated(carry: &Carried) -> al_vm::StorageSet {
    let isolated = al_vm::StorageKinds::only(al_vm::StorageKind::IsolatedStorage);
    let mut set = carry.unpinned.clone();
    set.merge(&followed_isolated(carry));
    let assumed = (carry.baseline.as_ref()).map_or_else(Default::default, |b| b.isolated_from_disabled.clone());
    if assumed != Default::default() {
        set.merge(&al_vm::StorageSet::new(isolated, Default::default(), assumed));
    }
    if carry.partial() && carry.changed_a_store() {
        set.widen(isolated);
    }
    set.kinds = set.kinds.without(al_vm::StorageKind::Sequences);
    set.seq = Default::default();
    set
}

/// How a link ran, for what it carries on ([`follow`]).
#[derive(Clone, Copy)]
pub(super) enum Ran {
    /// To a result, and it read nothing the links before it left unknown ([`After::refusal`]).
    Known,
    /// Any other way: BC's run of it may have made other writes.
    NotKnown {
        /// The stores that run can have changed (`not_run_link::changeable_storage`); it leaves the others as it found them.
        can_change: al_vm::StorageKinds,
        /// It can have taken a number of a sequence of `Carried::followed` (`not_run_link::can_change_sequences`).
        takes_numbers: bool,
    },
}

/// What a link that left `left` carries on to the later links after `before`, what the links before it in its suite
/// left. What it changed after links whose rows are not known (`Carried::unfinished`) is not known either, unless it is a
/// known run (`ran`); what the links before them left stays known (`Carried::unknown`). An unbounded carry stays unbounded
/// (`Carried::unbounded`): every table it names counts as not known ([`After::new`]).
pub(super) fn follow(left: &mut Carried, before: &Carried, ran: Ran) {
    let (known_run, can_change, takes_numbers) = match ran {
        Ran::Known => (true, al_vm::StorageKinds::NONE, false),
        Ran::NotKnown {
            can_change,
            takes_numbers,
        } => (false, can_change, takes_numbers),
    };
    if before.unfinished.is_some() && !known_run {
        left.unknown.extend(left.tables.iter().copied());
    }
    left.unknown.extend(before.unknown.iter().copied());
    left.tables.extend(before.tables.iter().copied());
    left.unbounded |= before.unbounded;
    left.unfinished = left.unfinished.take().or_else(|| before.unfinished.clone());
    left.after_refused = left.after_refused.take().or_else(|| before.after_refused.clone());
    left.storage_why = left.storage_why.take().or_else(|| before.storage_why.clone());
    left.storage_only_by_rest = !left.changed_a_store() && !before.changed_a_store();
    left.storage.merge(&before.storage);
    left.unpinned.merge(&before.unpinned);
    // A link that is not a known run took its numbers from a state BC may not have had. What it leaves of any sequence is
    // not known when a link before it changed one that is not followed by name (main's rule: it refused every later
    // reader of any sequence there, `numbers_taken.rs` named all of them) and the link can change one itself. A link that
    // can change none left them as it found them, whatever branch BC's run of it took.
    let sequences = al_vm::StorageKinds::only(al_vm::StorageKind::Sequences);
    let changes = |kind| can_change.contains(kind);
    if changes(al_vm::StorageKind::Sequences) && before.unpinned.kinds.contains(al_vm::StorageKind::Sequences) {
        left.unpinned.widen(sequences);
        left.followed.clear();
    } else if takes_numbers && !before.followed.is_empty() {
        // The sequences an earlier link inserted and `unpinned` leaves out (`Carried::followed`): BC's run of this link
        // started from another state and may have taken another branch, and with it a number of one of them
        // (`takes_numbers`: `not_run_link::can_change_sequences`). They are unpinned again, as on main, and no other:
        // with none followed, main's rule above stands alone.
        // A link that cannot take one leaves them as they were: corpus:"LT RQ Handlers Function A" is refused as a whole in
        // BC's order and reaches no NumberSequence call, and the sequence tests after it hold (corpus:"LT Y56 D1 Deletes"/D1_Report).
        left.unpinned.merge(&al_vm::StorageSet::new(
            sequences,
            al_vm::SeqScope::Keys(before.followed.clone()),
            Default::default(),
        ));
    } else {
        left.followed.extend(before.followed.iter().cloned());
    }
    // A link that is not a known run and can change isolated storage, or one whose undone company open can have, may have
    // changed a followed key differently on BC: main's answer.
    if changes(al_vm::StorageKind::IsolatedStorage) || left.open_may_have_set_keys {
        left.unpinned.merge(&followed_isolated(before));
    } else {
        left.followed_keys.extend(before.followed_keys.iter().cloned());
    }
    // After the merge: a partial link anywhere in the chain, the earlier one included, widens what the chain changed.
    left.changeable |= before.changeable;
    if left.partial() && left.changed_a_store() {
        left.storage.widen(left.changeable);
        left.unpinned.widen(left.changeable);
        if left.changeable.contains(al_vm::StorageKind::Sequences) {
            left.followed.clear();
        }
        if left.changeable.contains(al_vm::StorageKind::IsolatedStorage) {
            left.followed_keys.clear();
        }
    }
    left.storage_by_reach |= before.storage_by_reach;
    left.onrun_named_changed |= before.onrun_named_changed;
    left.guard
        .follow(&before.guard, before.unfinished.is_some() && !known_run);
    left.tables.extend(left.guard.met(&left.guard.named));
    left.unknown.extend(left.guard.met(&left.guard.unknown));
    if left.baseline.is_none() {
        left.baseline = before.baseline.clone();
    }
}

/// The storage a link that changed `set` carries on. `changeable`: the stores it may have changed otherwise than BC's run
/// of it (`Carried::changeable`). When it changed one, nothing is known of these, and a store it can not change stays as the
/// links before it left it.
pub(super) fn widen_changed(changeable: al_vm::StorageKinds, mut set: al_vm::StorageSet) -> al_vm::StorageSet {
    if !set.is_empty() {
        set.widen(changeable);
    }
    set
}

/// The stores a codeunit under Disabled isolation that ran in part can have left otherwise than BC (`run.rs` `carry_disabled`).
pub(super) struct PartStores {
    /// The calls of the rest change them (`not_run_link::stores_by_calls`).
    pub by_calls: al_vm::StorageKinds,
    /// The reach of the rest can change them (`not_run_link::CanLeave::changeable`).
    pub by_rest: al_vm::StorageKinds,
    /// `by_rest`, with the subscribers of the related rows and the company opens it can start.
    pub can_change: al_vm::StorageKinds,
    /// BC takes back what its tests do to isolated storage (`onrun::OnRunEnd`).
    pub tests_taken_back: bool,
}

impl PartStores {
    /// The storage it leaves when its run here changed `changed`. Where it changed a store, nothing is known of any it can
    /// change, the opens included (measured on the 28 series, tests/neighbors/bump-partial-bound-undone-first). Where it
    /// changed none, only a store that the calls of the rest change holds readers back, with those the rest itself can change:
    /// one that only an event, an open or code that is not known can reach leaves both as they were.
    pub(super) fn left(&self, mut changed: al_vm::StorageSet) -> al_vm::StorageSet {
        if !changed.is_empty() {
            changed.widen(self.by_calls | self.can_change);
            return changed;
        }
        let kept = |kinds: al_vm::StorageKinds| match self.tests_taken_back {
            true => kinds.without(al_vm::StorageKind::IsolatedStorage),
            false => kinds,
        };
        widen_changed(kept(self.by_rest), al_vm::StorageSet::any_of(kept(self.by_calls)))
    }
}

/// The tables of `carry` whose rows are not known.
fn unknown_tables(carry: &Carried) -> &BTreeSet<u32> {
    if carry.unbounded { &carry.tables } else { &carry.unknown }
}

/// What `carry` left, for `Unit::leak`.
pub(super) fn leak(carry: Option<&Carried>) -> Leak {
    carry.map(|c| {
        let unknown = al_vm::started_open::UnknownState {
            tables: unknown_tables(c).clone(),
            storage: c.unpinned.clone(),
        };
        Arc::new(Left {
            tables: c.tables.clone(),
            unknown,
        })
    })
}

/// The tables of `left` the run of a codeunit watches. The sessions its tests start must not read, when they open their company,
/// what refuses a test: what is not known of `left`, and what the code that opened the test session's company wrote
/// ([`crate::install::CompanyOpenWrites::refusing`]).
pub(super) fn watch_left(
    session: &mut Session,
    left: &Leak,
    open: &crate::install::CompanyOpenWrites,
) -> BTreeSet<u32> {
    let mut unknown = left.as_ref().map(|l| l.unknown.clone()).unwrap_or_default();
    unknown.tables.extend(open.refusing());
    session.set_started_open_unknown(unknown);
    left.as_ref().map(|l| l.tables.clone()).unwrap_or_default()
}

/// Why a codeunit outside the chain with handlers is refused after a member on the TestRunnerHub
/// (`leg` 0): the CI runs it through another runner than the TestRunnerHub (the file header of corpus:"LT QU Codeunit A"), so
/// whether it runs before or after the member is not pinned.
fn handlers_unpinned(lowered: &Lowered, oi: usize, leg: u8) -> Option<String> {
    (leg == 0 && has_handlers(lowered, oi)).then(|| HANDLERS_UNPINNED.to_string())
}

/// Whether codeunit `oi`, with handlers, is the shape corpus PR 1657 measured after hub codeunits that all ran under
/// RequiredTestIsolation = Disabled (`writers_disabled`; the one rule for `After::new` and `strict_walk.rs` `groups`: a
/// writer that was refused or runs under another isolation is not measured): a test codeunit with TestPermissions =
/// Disabled whose handlers are all MessageHandlers runs under runner 130450 after it and reads the login rows it committed
/// (corpus:"LGN RS Runner Handler"/RS_RunH_Session 'hub snapshot found' Yes, corpus:"LGN RS After Writers Handler"/RS_ReadH_Rows
/// 'LOGIN rows of the hub session' 1; `After::outside_login` keeps the read to those tables). Another handler kind or another
/// TestPermissions stays unpinned (main's refusal).
pub(super) fn after_disabled_measured(lowered: &Lowered, oi: usize, writers_disabled: bool) -> bool {
    writers_disabled
        && super::handlers::only_message_handlers(lowered, oi)
        && lowered.program.objects[oi]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("TestPermissions") && v.trim().eq_ignore_ascii_case("Disabled"))
}

/// Whether a hub-leg writer `u` is the one the probe measured: RequiredTestIsolation = Disabled (corpus:"LGN RS Hub",
/// LgnRunnerSessions.al:345-349). The one rule for `chain_walk.rs` (`Carried::hub_disabled`) and `strict_walk.rs` `groups`.
pub(super) fn writer_disabled(u: &Unit) -> bool {
    u.hub_leg && u.isolation == TestIsolation::Disabled
}

const HANDLERS_UNPINNED: &str = "an earlier codeunit with RequiredTestIsolation = Disabled wrote a table this test reads, \
     and whether BC runs this codeunit, which has handlers, before or after it is not pinned";

/// Whether codeunit `oi` has a method with handler functions: BC's CI runs it under runner 130450, not on the
/// TestRunnerHub (the file header of corpus:"LT QU Codeunit A").
pub(super) fn has_handlers(lowered: &Lowered, oi: usize) -> bool {
    lowered.program.objects[oi].routines.iter().any(|r| {
        r.attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("HandlerFunctions"))
    })
}

/// The sequential strict walk (`strict_walk.rs` `Unpinned`): codeunit `oi` runs under runner 130450, hub-leg codeunit
/// `writer` left rows in a table its run read, and whether BC runs `oi` before or after `writer` is not pinned (corpus
/// issue #1559).
pub(super) fn place_unpinned(lowered: &Lowered, oi: usize, writer: usize) -> String {
    let name = &lowered.program.objects[writer].name;
    if has_handlers(lowered, oi) {
        format!(
            "\"{name}\", a codeunit on the TestRunnerHub, wrote a table this test reads, and whether BC runs this codeunit, \
             which has handlers, before or after it is not pinned"
        )
    } else {
        format!(
            "\"{name}\", a codeunit on the TestRunnerHub that comes after this codeunit in its suite, wrote a table this test \
             reads, and whether BC runs this codeunit before or after it is not pinned"
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_vm::{StorageKind, StorageKinds};

    const SRC: &str = r#"
        table 50100 T { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        codeunit 50101 NamesASequence { Subtype = Test; [Test] procedure A() var Calls: Boolean; begin if Calls then if NumberSequence.Exists('S') then; end; }
        codeunit 50102 ReadsATable { Subtype = Test; [Test] procedure B() var R: Record T; begin if R.Get(1) then; end; }
        codeunit 50103 Nothing { Subtype = Test; [Test] procedure C() begin end; }
        codeunit 50104 MsgDisabled { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('M')] procedure D() begin end; [MessageHandler] procedure M(T: Text[1024]) begin end; }
        codeunit 50105 ConfirmDisabled { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('Y')] procedure D() begin end; [ConfirmHandler] procedure Y(Q: Text[1024]; var R: Boolean) begin end; }
        codeunit 50106 MixedDisabled { Subtype = Test; TestPermissions = Disabled; [Test] [HandlerFunctions('M,Y')] procedure D() begin end; [MessageHandler] procedure M(T: Text[1024]) begin end; [ConfirmHandler] procedure Y(Q: Text[1024]; var R: Boolean) begin end; }
        codeunit 50107 MsgNonRestrictive { Subtype = Test; TestPermissions = NonRestrictive; [Test] [HandlerFunctions('M')] procedure D() begin end; [MessageHandler] procedure M(T: Text[1024]) begin end; }"#;

    fn compiled() -> (Arc<al_vm::Engine>, Lowered) {
        let l = al_sema::lower::compile(
            vec![al_sema::workspace::AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        )
        .1;
        (al_vm::Engine::new(l.program.clone(), Vec::new()), l)
    }

    fn oi(l: &Lowered, name: &str) -> usize {
        l.program.objects.heads().iter().position(|o| o.name == name).unwrap()
    }

    /// A finished run of codeunit `oi` that made a call of the kinds `storage_calls` and read `read` among the tables
    /// a carry left.
    fn run(oi: usize, storage_calls: StorageKinds, read: Option<u32>) -> UnitResult {
        let mut s = Scratch::new(crate::host::RunClock::At(0));
        s.calls.kinds = storage_calls;
        s.leak_hits.extend(read);
        UnitResult {
            si: 0,
            oi,
            id: 0,
            result: Ok((Vec::new(), Vec::new(), Vec::new(), Vec::new(), Vec::new(), s)),
            took: Default::default(),
            sidecar_start: Default::default(),
        }
    }

    /// A link that is not a known run and whose reach can change either store.
    fn not_known(takes_numbers: bool) -> Ran {
        Ran::NotKnown {
            can_change: StorageKinds::ALL,
            takes_numbers,
        }
    }

    /// The shape corpus PR 1657 measured (`after_disabled_measured`): hub writers all under Disabled, MessageHandlers only,
    /// TestPermissions = Disabled. A writer under another isolation or a refused one (`writers_disabled` false), another
    /// handler kind, a mixed list and another TestPermissions stay unpinned (main's refusal).
    #[test]
    fn only_the_measured_handler_shape_after_disabled_writers_is_served() {
        let (_, l) = compiled();
        let served = |name: &str, writers_disabled: bool| after_disabled_measured(&l, oi(&l, name), writers_disabled);
        assert!(served("MsgDisabled", true));
        assert!(!served("MsgDisabled", false));
        assert!(!served("ConfirmDisabled", true));
        assert!(!served("MixedDisabled", true));
        assert!(!served("MsgNonRestrictive", true));
        assert!(!served("Nothing", true));
    }

    /// The measured codeunit reads the login rows only: a read of another table the carry left is refused, as on main.
    #[test]
    fn the_measured_shape_is_served_for_a_read_of_the_login_tables_only() {
        let (engine, l) = compiled();
        let table = oi(&l, "T") as u32;
        let mut carry = Carried::nothing();
        carry.hub_disabled = true;
        let o = oi(&l, "MsgDisabled");
        let after = After::new(&engine, &l, &carry, o, 0);
        let mut r = run(o, StorageKinds::NONE, Some(table));
        assert!(after.login_only(&r).is_some() && after.outside_refusal(&r).is_some());
        if let Ok(done) = &mut r.result {
            done.5.login_tables.insert(table);
        }
        assert!(after.login_only(&r).is_none() && after.outside_refusal(&r).is_none());
    }

    /// A discovery pass that did not run to its end (`discovery::not_known`) keeps main's answer: a later codeunit is
    /// refused exactly when its static reach can touch number sequences or isolated storage, whatever its run called or
    /// read (main: `corpus.rs` `reaches_session_storage`, deleted by al-runner issue 9980 for every other carry).
    #[test]
    fn after_a_discovery_pass_that_did_not_end_the_refusal_is_mains_static_reach() {
        let (engine, l) = compiled();
        let carry = super::super::discovery::not_known("a panic");
        let table = oi(&l, "T") as u32;
        let refused = |name: &str, called: bool, read: bool| {
            let o = oi(&l, name);
            let calls = if called { StorageKinds::ALL } else { StorageKinds::NONE };
            After::new(&engine, &l, &carry, o, 1)
                .refusal(&run(o, calls, read.then_some(table)))
                .is_some()
        };
        // Main refused it (its reach names a sequence): refused also when its run made no call.
        assert!(refused("NamesASequence", false, false));
        // Main ran these (no storage in their reach): they run, also when they read a table.
        assert!(!refused("ReadsATable", false, true));
        assert!(!refused("Nothing", false, false));
    }

    /// After a discovery pass that did not run to its end, what it left is not bounded by any table (`not_known`,
    /// `Carried::unbounded`): a link that ran after it and read nothing of it still wrote from a state that is not
    /// known, so a later codeunit that reads what that link wrote is refused, as on main (review of al-runner PR 10241,
    /// finding H1). One that reads a table no link wrote runs.
    #[test]
    fn after_a_discovery_pass_that_did_not_end_what_a_known_run_wrote_is_not_known() {
        let (engine, l) = compiled();
        let table = oi(&l, "T") as u32;
        let mut left = Carried::nothing();
        left.tables.insert(table);
        follow(&mut left, &super::super::discovery::not_known("a panic"), Ran::Known);
        let reader = oi(&l, "ReadsATable");
        let after = After::new(&engine, &l, &left, reader, 1);
        assert!(after.refusal(&run(reader, StorageKinds::NONE, Some(table))).is_some());
        assert!(after.refusal(&run(reader, StorageKinds::NONE, None)).is_none());
    }

    /// The carry changed one store: a later codeunit is refused only for a call of that kind. A carry of number sequences
    /// only (corpus SeqCompanyBoundaryFunction.al:4508 "SQFI Setup F P", which creates sequences and commits) does not
    /// refuse a codeunit that only calls IsolatedStorage, and the other way round; a carry of both refuses either. Runner
    /// bookkeeping of two separate stores (`al_vm::StorageKinds`), no AL semantic.
    #[test]
    fn a_carry_of_one_store_refuses_only_a_call_of_that_store() {
        let (engine, l) = compiled();
        let o = oi(&l, "Nothing");
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        let refused = |changed: StorageKinds, called: StorageKinds| {
            let mut carry = Carried::nothing();
            carry.storage = al_vm::StorageSet {
                kinds: changed,
                seq: al_vm::SeqScope::Any,
                iso: al_vm::IsoScope::Any,
            };
            carry.unpinned = carry.storage.clone();
            carry.storage_why = Some("why".into());
            After::new(&engine, &l, &carry, o, 1)
                .refusal(&run(o, called, None))
                .is_some()
        };
        let (only_seq, only_iso) = (StorageKinds::only(seq), StorageKinds::only(iso));
        assert!(!refused(only_seq, only_iso), "sequence carry, IsolatedStorage-only run");
        assert!(refused(only_seq, only_seq), "sequence carry, NumberSequence run");
        assert!(
            refused(only_seq, StorageKinds::ALL),
            "sequence carry, run of both kinds"
        );
        assert!(
            !refused(only_iso, only_seq),
            "isolated storage carry, NumberSequence-only run"
        );
        assert!(
            refused(only_iso, only_iso),
            "isolated storage carry, IsolatedStorage run"
        );
        assert!(
            refused(StorageKinds::ALL, only_iso),
            "carry of both, IsolatedStorage run"
        );
        assert!(
            refused(StorageKinds::ALL, only_seq),
            "carry of both, NumberSequence run"
        );
        assert!(!refused(StorageKinds::ALL, StorageKinds::NONE), "no call at all");
        assert!(!refused(StorageKinds::NONE, StorageKinds::ALL), "nothing changed");
    }

    /// A finished run of codeunit `oi` whose tests `tests` ran in this order and made the calls given; `before` is what
    /// its OnRun made. Every test passed.
    fn run_of(oi: usize, before: al_vm::StorageCalls, tests: &[(&str, al_vm::StorageCalls)]) -> UnitResult {
        let mut r = run(oi, StorageKinds::NONE, None);
        if let Ok(done) = r.result.as_mut() {
            done.5.per_test.note_before(super::super::test_reads::Reads {
                calls: before,
                tables: Default::default(),
            });
            for (name, calls) in tests {
                done.0.push((name.to_string(), Outcome::Pass));
                done.5.per_test.note_test(
                    name,
                    super::super::test_reads::Reads {
                        calls: calls.clone(),
                        tables: Default::default(),
                    },
                );
            }
        }
        r
    }

    /// The codeunit's tests are refused one by one: a test that made no call that reads what the carry left, and runs
    /// before the first test that did, passes; the first reader and every test after it is not run (what the reader left
    /// of tables and globals is not BC's); a read in OnRun refuses all. The tests are the shape of
    /// corpus:"PA Misc Contracts" (TestProbeSessionMiscContracts.al:547 IsolatedStorage_Behaviour reads isolated storage,
    /// the tests before it call nothing) after the probe LT SRB D9 (open probe, not pinned yet; al-runner issue 10496).
    #[test]
    fn a_codeunit_after_a_carry_is_refused_from_its_first_reading_test_on() {
        let (engine, l) = compiled();
        let o = oi(&l, "Nothing");
        let mut carry = Carried::nothing();
        carry.storage = al_vm::StorageSet {
            kinds: StorageKinds::only(StorageKind::Sequences),
            seq: al_vm::SeqScope::Keys([("CRONUS".to_string(), "A".to_string())].into()),
            iso: Default::default(),
        };
        carry.unpinned = carry.storage.clone();
        carry.storage_why = Some("why".into());
        let after = After::new(&engine, &l, &carry, o, 1);
        let seq = |name: &str| al_vm::StorageCalls {
            kinds: StorageKinds::only(StorageKind::Sequences),
            sequences: [("CRONUS".to_string(), name.to_string())].into(),
            ..Default::default()
        };
        let none = || al_vm::StorageCalls::default();
        let outcomes = |mut r: UnitResult| -> Vec<bool> {
            let refused = after.refused(&r);
            let Ok(done) = r.result.as_mut() else {
                panic!("a finished run")
            };
            if let Some(refused) = refused {
                refused.apply(&mut done.0);
            }
            done.0.iter().map(|(_, o)| matches!(o, Outcome::Pass)).collect()
        };
        let reads_a = run_of(
            o,
            none(),
            &[("T1", none()), ("T2", seq("A")), ("T3", none()), ("T4", seq("B"))],
        );
        assert_eq!(
            outcomes(reads_a),
            [true, false, false, false],
            "T2 reads A: it and the tests after it"
        );
        let reads_b = run_of(o, none(), &[("T1", none()), ("T2", seq("B")), ("T3", none())]);
        assert_eq!(
            outcomes(reads_b),
            [true, true, true],
            "no test reads a sequence the carry changed"
        );
        let no_call = run_of(o, none(), &[("T1", none()), ("T2", none())]);
        assert_eq!(outcomes(no_call), [true, true], "no call at all");
        let onrun = run_of(o, seq("A"), &[("T1", none()), ("T2", none())]);
        assert_eq!(outcomes(onrun), [false, false], "OnRun reads A: every test");
        // The calls no test owns (the cases a data-driven source lists, the handlers after the last test) reach every test.
        let mut loose = run_of(o, none(), &[("T1", none()), ("T2", none())]);
        if let Ok(done) = loose.result.as_mut() {
            done.5.per_test.note_loose(&seq("A"));
        }
        assert_eq!(
            outcomes(loose),
            [false, false],
            "a call no test owns reads A: every test"
        );
    }

    /// The carry changed named sequences: a later run is refused only when its calls named one of them (corpus
    /// SeqCompanyBoundaryFunction.al:4508 "SQFI Setup F P" creates SQFI-F* only; a call on another name sees what a
    /// fresh store holds). A company-specific name of another company is another sequence.
    #[test]
    fn a_carry_of_named_sequences_refuses_only_a_call_that_names_one() {
        let (engine, l) = compiled();
        let o = oi(&l, "Nothing");
        let key = |c: &str, n: &str| (c.to_string(), n.to_string());
        let mut carry = Carried::nothing();
        carry.storage = al_vm::StorageSet {
            kinds: StorageKinds::only(StorageKind::Sequences),
            seq: al_vm::SeqScope::Keys([key("CRONUS", "SQFI-FCMCP")].into()),
            iso: Default::default(),
        };
        carry.unpinned = carry.storage.clone();
        carry.storage_why = Some("why".into());
        let after = After::new(&engine, &l, &carry, o, 1);
        let refused = |calls: &[(&str, &str)]| {
            let mut r = run(o, StorageKinds::only(StorageKind::Sequences), None);
            if let Ok(done) = r.result.as_mut() {
                done.5.calls.sequences = calls.iter().map(|(c, n)| key(c, n)).collect();
            }
            after.refusal(&r).is_some()
        };
        assert!(refused(&[("CRONUS", "SQFI-FCMCP")]), "the carried name");
        assert!(
            refused(&[("CRONUS", "Other"), ("CRONUS", "SQFI-FCMCP")]),
            "among others"
        );
        assert!(!refused(&[("CRONUS", "Other")]), "another name");
        assert!(!refused(&[("", "SQFI-FCMCP")]), "same name, not company specific");
        assert!(!refused(&[]), "no named call");
    }

    /// A carry of named isolated storage slots refuses only a run whose call named one of them, or counts as
    /// any slot (corpus:"LT AC IsoStorage IsoLevel", al-vm `storage_kind::iso_named`).
    #[test]
    fn a_carry_of_named_isolated_storage_slots_refuses_only_a_call_that_names_one() {
        let (engine, l) = compiled();
        let o = oi(&l, "Nothing");
        let slot = |s: &str, k: &str| (s.to_string(), k.to_string());
        let mut carry = Carried::nothing();
        carry.storage = al_vm::StorageSet {
            kinds: StorageKinds::only(StorageKind::IsolatedStorage),
            seq: Default::default(),
            iso: al_vm::IsoScope::Keys([slot("app1", "ltdokey1")].into()),
        };
        carry.unpinned = carry.storage.clone();
        carry.storage_why = Some("why".into());
        let after = After::new(&engine, &l, &carry, o, 1);
        let refused = |calls: al_vm::IsoScope| {
            let mut r = run(o, StorageKinds::only(StorageKind::IsolatedStorage), None);
            if let Ok(done) = r.result.as_mut() {
                done.5.calls.isolated = calls;
            }
            after.refusal(&r).is_some()
        };
        let keys = |v: &[(&str, &str)]| al_vm::IsoScope::Keys(v.iter().map(|(s, k)| slot(s, k)).collect());
        assert!(refused(keys(&[("app1", "ltdokey1")])), "the carried slot");
        assert!(
            refused(keys(&[("app1", "other"), ("app1", "ltdokey1")])),
            "among others"
        );
        assert!(refused(al_vm::IsoScope::Any), "a call that counts as any slot");
        assert!(!refused(keys(&[("app1", "other")])), "another key");
        assert!(
            !refused(keys(&[("app1:company:C", "ltdokey1")])),
            "the same key in another scope"
        );
        assert!(!refused(keys(&[])), "no named call");
    }

    /// A link of a carry changed isolated storage, pinned (an OnRun's, no reason), and a later link changed sequences with a
    /// reason: a run that called only IsolatedStorage read what the pinned link left, and is not refused for the reason
    /// of the other (corpus SeqCompanyBoundaryFunction.al:4508 "SQFI Setup F P" after an OnRun that wrote isolated storage).
    #[test]
    fn the_reason_of_one_link_does_not_refuse_a_run_that_read_only_what_another_link_left() {
        let (engine, l) = compiled();
        let o = oi(&l, "Nothing");
        let mut onrun = Carried::nothing();
        onrun.storage.kinds = StorageKinds::only(StorageKind::IsolatedStorage);
        onrun.storage.iso = al_vm::IsoScope::Any;
        let mut setup = Carried::nothing();
        setup.storage = al_vm::StorageSet {
            kinds: StorageKinds::only(StorageKind::Sequences),
            seq: al_vm::SeqScope::Keys([("".to_string(), "SQFI-F".to_string())].into()),
            iso: Default::default(),
        };
        setup.unpinned = setup.storage.clone();
        setup.storage_why = Some("why".into());
        follow(&mut setup, &onrun, Ran::Known);
        let after = After::new(&engine, &l, &setup, o, 1);
        assert!(
            after
                .refusal(&run(o, StorageKinds::only(StorageKind::IsolatedStorage), None))
                .is_none()
        );
    }

    /// A link whose run was refused for reading a sequence an earlier link did not follow leaves no known state of any
    /// sequence (issue 11005, review round 1): a later reader of another name is refused as on main. A known run keeps
    /// the names.
    #[test]
    fn a_refused_link_leaves_every_sequence_unpinned() {
        let key = |n: &str| ("".to_string(), n.to_string());
        let mut before = Carried::nothing();
        before.unpinned = al_vm::StorageSet::new(
            StorageKinds::only(StorageKind::Sequences),
            al_vm::SeqScope::Keys([key("S1")].into()),
            Default::default(),
        );
        let reads = |c: &Carried, n: &str| {
            c.unpinned.read_by(
                StorageKinds::only(StorageKind::Sequences),
                &[key(n)].into(),
                &al_vm::IsoScope::Any,
            )
        };
        let (mut refused, mut known) = (Carried::nothing(), Carried::nothing());
        follow(&mut refused, &before, not_known(false));
        follow(&mut known, &before, Ran::Known);
        assert!(reads(&refused, "S3") && reads(&refused, "S1"));
        assert!(reads(&known, "S1") && !reads(&known, "S3"));
        // After links that left a sequence followed by name (`Carried::followed`), only a link that can take a number itself
        // makes it unknown (review round 3, HIGH 2), and no other sequence; one that cannot hands the name on.
        let mut inserted = Carried::nothing();
        inserted.followed = [key("S1")].into();
        let (mut takes, mut cannot, mut known) = (Carried::nothing(), Carried::nothing(), Carried::nothing());
        follow(&mut takes, &inserted, not_known(true));
        follow(&mut cannot, &inserted, not_known(false));
        follow(&mut known, &inserted, Ran::Known);
        assert!(reads(&takes, "S1") && !reads(&takes, "S3") && takes.followed.is_empty());
        assert!(!reads(&cannot, "S1") && cannot.followed == inserted.followed);
        assert!(!reads(&known, "S1") && known.followed == inserted.followed);
        // With no sequence followed, a link that can take a number changes nothing (review round 4, HIGH 1): main's answer.
        let mut none = Carried::nothing();
        follow(&mut none, &Carried::nothing(), not_known(true));
        assert!(!reads(&none, "S1") && none.unpinned.is_empty());
    }

    /// `follow` keeps the kinds of the links before: two links that changed one store each carry both.
    #[test]
    fn follow_unites_the_stores_of_the_links() {
        let mut left = Carried::nothing();
        left.storage.kinds = StorageKinds::only(StorageKind::Sequences);
        let mut before = Carried::nothing();
        before.storage.kinds = StorageKinds::only(StorageKind::IsolatedStorage);
        follow(&mut left, &before, Ran::Known);
        assert_eq!(left.storage.kinds, StorageKinds::ALL);
        // Named sequences join; an unknown scope absorbs.
        let key = |n: &str| (String::new(), n.to_string());
        left.storage.seq = al_vm::SeqScope::Keys([key("A")].into());
        before.storage.seq = al_vm::SeqScope::Keys([key("B")].into());
        follow(&mut left, &before, Ran::Known);
        assert_eq!(left.storage.seq, al_vm::SeqScope::Keys([key("A"), key("B")].into()));
        before.storage.seq = al_vm::SeqScope::Any;
        follow(&mut left, &before, Ran::Known);
        assert_eq!(left.storage.seq, al_vm::SeqScope::Any);
    }

    /// A link without a complete result that can change one store widens that store only: what an earlier link left in the
    /// other store stays followed by name (corpus-pr2364:"CCK Hub Dis B"/B1_Read reads isolated storage and changes neither
    /// store: the sequences the codeunits after it take are known).
    #[test]
    fn a_partial_link_widens_only_the_stores_it_can_change() {
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        let slot = |n: &str| al_vm::SeqScope::Keys([("app".to_string(), n.to_string())].into());
        let before = || {
            let mut c = Carried::nothing();
            c.storage = al_vm::StorageSet::new(StorageKinds::only(iso), Default::default(), slot("k"));
            c.unpinned = c.storage.clone();
            c.followed = [("".to_string(), "S".to_string())].into();
            c.followed_keys = [("app".to_string(), "f".to_string())].into();
            c
        };
        let after = |changeable| {
            let mut c = Carried::nothing();
            c.unfinished = Some("failed".into());
            c.changeable = changeable;
            follow(&mut c, &before(), Ran::Known);
            c
        };
        let none = after(StorageKinds::NONE);
        assert_eq!((&none.storage, &none.unpinned), (&before().storage, &before().unpinned));
        assert!(!none.followed.is_empty() && !none.followed_keys.is_empty());
        let sequences = after(StorageKinds::only(seq));
        assert_eq!(sequences.storage.seq, al_vm::SeqScope::Any);
        assert_eq!(sequences.storage.iso, slot("k"));
        assert_eq!(sequences.unpinned, sequences.storage);
        assert!(sequences.followed.is_empty() && !sequences.followed_keys.is_empty());
        let isolated = after(StorageKinds::only(iso));
        assert_eq!(isolated.storage, al_vm::StorageSet::any_of(StorageKinds::only(iso)));
        assert!(!isolated.followed.is_empty() && isolated.followed_keys.is_empty());
        // A link after it hands on what the partial one can have changed.
        let mut later = Carried::nothing();
        follow(&mut later, &sequences, Ran::Known);
        assert_eq!(later.changeable, StorageKinds::only(seq));
        assert_eq!(later.storage, sequences.storage);
    }

    /// A refused link that can change neither store leaves both as the links before it left them; one that can change a
    /// store makes that store unknown and no other (corpus-pr2364:"CCK Hub Dis B" with an earlier link that left a sequence
    /// unpinned: a codeunit that only reads isolated storage takes no number).
    #[test]
    fn a_refused_link_makes_only_the_stores_it_can_change_unknown() {
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        let slots = |a: &str, n: &str| al_vm::SeqScope::Keys([(a.to_string(), n.to_string())].into());
        let before = || {
            let mut c = Carried::nothing();
            c.unpinned = al_vm::StorageSet::new(StorageKinds::only(seq), slots("", "S1"), Default::default());
            c.storage = c.unpinned.clone();
            c.followed = [("".to_string(), "S2".to_string())].into();
            c.followed_keys = [("app".to_string(), "k".to_string())].into();
            c
        };
        let after = |can_change| {
            let mut c = Carried::nothing();
            let takes_numbers = false;
            follow(
                &mut c,
                &before(),
                Ran::NotKnown {
                    can_change,
                    takes_numbers,
                },
            );
            c
        };
        let none = after(StorageKinds::NONE);
        assert_eq!(none.unpinned, before().unpinned);
        assert_eq!(none.followed, before().followed);
        assert_eq!(none.followed_keys, before().followed_keys);
        let sequences = after(StorageKinds::only(seq));
        assert_eq!(sequences.unpinned.seq, al_vm::SeqScope::Any);
        assert!(sequences.followed.is_empty() && !sequences.followed_keys.is_empty());
        let isolated = after(StorageKinds::only(iso));
        assert_eq!(isolated.unpinned.seq, slots("", "S1"));
        assert_eq!(isolated.unpinned.iso, slots("app", "k"));
        assert!(!isolated.followed.is_empty() && isolated.followed_keys.is_empty());
    }

    /// A link that did not run to its end, or ran after a refused step, may have made other store writes than BC's: of the
    /// stores it can change (here both) nothing is known once a link changed one, so a later reader of either store is
    /// refused (review of al-runner PR 10707, HIGH 1 and MED 1). A link that ran clean keeps its kind.
    #[test]
    fn a_link_that_may_have_made_other_writes_than_bc_carries_both_stores() {
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        let set = |k| al_vm::StorageSet::new(StorageKinds::only(k), Default::default(), Default::default());
        let (only_seq, only_iso) = (set(seq), set(iso));
        let (all, none) = (al_vm::StorageSet::all(), al_vm::StorageSet::default());
        assert_eq!(widen_changed(StorageKinds::ALL, only_seq.clone()), all);
        assert_eq!(widen_changed(StorageKinds::ALL, none.clone()), none);
        assert_eq!(widen_changed(StorageKinds::NONE, only_seq.clone()), only_seq);
        // Across two links: the second stopped before its IsolatedStorage.Set and has an empty diff of its own.
        let mut before = Carried::nothing();
        before.storage = only_seq.clone();
        let mut stopped = Carried::nothing();
        stopped.unfinished = Some("stopped".into());
        stopped.changeable = StorageKinds::ALL;
        follow(&mut stopped, &before, not_known(false));
        assert_eq!(stopped.storage, all);
        let mut after_refused = Carried::nothing();
        after_refused.after_refused = Some(super::super::after_refused::Step::new("refused install code", "why"));
        after_refused.changeable = StorageKinds::ALL;
        before.storage = only_iso.clone();
        follow(&mut after_refused, &before, Ran::Known);
        assert_eq!(after_refused.storage, all);
        // A clean link after a clean link keeps the united kinds; a partial link with nothing before it changed nothing.
        let mut clean = Carried::nothing();
        follow(&mut clean, &before, Ran::Known);
        assert_eq!(clean.storage, only_iso);
        let mut empty = Carried::nothing();
        empty.unfinished = Some("stopped".into());
        empty.changeable = StorageKinds::ALL;
        follow(&mut empty, &Carried::nothing(), not_known(false));
        assert_eq!(empty.storage, none);
        // The partial link first, a clean link after it (round 2 HIGH 1): the first link's diff is empty, the second changes
        // one store, a later reader of the other store may not be served.
        let mut stopped_first = Carried::nothing();
        stopped_first.unfinished = Some("stopped".into());
        stopped_first.changeable = StorageKinds::ALL;
        let mut clean_after = Carried::nothing();
        clean_after.storage = only_seq.clone();
        follow(&mut clean_after, &stopped_first, Ran::Known);
        assert_eq!(clean_after.storage, all);
        let mut refused_first = Carried::nothing();
        refused_first.after_refused = Some(super::super::after_refused::Step::new("refused install code", "why"));
        refused_first.changeable = StorageKinds::ALL;
        let mut clean_after = Carried::nothing();
        clean_after.storage = only_iso.clone();
        follow(&mut clean_after, &refused_first, Ran::Known);
        assert_eq!(clean_after.storage, all);
    }
}
