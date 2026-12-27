//! What a test codeunit under runner 130450 leaves for the later codeunits besides what its OnRun trigger wrote: the numbers
//! its tests took from older number sequences. The codeunit's rollback does not give them back, while it drops the tests'
//! new sequences and their isolated storage writes (testlibraries the file header of corpus:"LT Y35 A0 Prepare",
//! C302_B2_TestWritesStorage corpus:"LT Y35 B2 Reads Test"/C302_B2_TestWritesStorage).

use super::run::{CARRIED, Carried};

/// What the `OnRun` trigger of a codeunit under runner 130450 left, right after it ran (`run.rs`): `start` is the state
/// captured before it, `baseline` the one the codeunit's session started from, and `changes_from` the store's change
/// counter before OnRun. OnRun ran outside the codeunit isolation: the later codeunits start from what it left, committed
/// and open, whatever the tests do (corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees #else).
pub(super) fn onrun_left(
    session: &mut al_vm::Session,
    start: &al_vm::Baseline,
    baseline: Option<&al_vm::Baseline>,
    skipped_installs: &[al_vm::SkippedInstall],
    changes_from: u64,
) -> Carried {
    let storage = session.storage_set_differ(start);
    let as_started = baseline.is_some_and(|b| {
        b.workspace_installs.as_deref() == Some(skipped_installs) && session.holds_what_it_started_from(b)
    });
    let mut left = session.capture_baseline();
    left.workspace_installs = Some(skipped_installs.to_vec());
    // The rows OnRun wrote are in the session company only.
    left.install_rows = Some(session.install_rows());
    Carried {
        baseline: Some(left),
        tables: session.store_mut().tables_changed_since(changes_from),
        unfinished: None,
        unknown: Default::default(),
        unbounded: false,
        storage_by_reach: false,
        // Isolated storage and number sequences carry as the rows do, committed and open
        // (corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunCommittedStorage,
        // corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunSequences, corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunOpenWrites): a later codeunit whose reach can touch them
        // starts from this baseline (`corpus.rs`, `Carried::storage`).
        storage_why: None,
        storage,
        unpinned: Default::default(),
        after_refused: None,
        as_started,
        hub_disabled: false,
        followed: Default::default(),
        followed_keys: Default::default(),
        changeable: Default::default(),
    }
}

/// Sets [`CARRIED`] to what the codeunit leaves ([`left_after_tests`]), when it leaves something known.
pub(super) fn carry_left(
    session: &al_vm::Session,
    obj: &al_ir::Object,
    onrun_left: Option<Carried>,
    start: Option<al_vm::Baseline>,
    skipped_installs: &[al_vm::SkippedInstall],
) {
    if let Some(left) = left_after_tests(session, obj, onrun_left, start, skipped_installs) {
        CARRIED.with(|c| *c.borrow_mut() = Some(left));
    }
}

/// What the codeunit leaves: `onrun_left`, or for a codeunit without an OnRun trigger the state it started from (`start`),
/// with the numbers its tests took. `None`: it leaves nothing known (its OnRun did not run to its end).
fn left_after_tests(
    session: &al_vm::Session,
    obj: &al_ir::Object,
    onrun_left: Option<Carried>,
    start: Option<al_vm::Baseline>,
    skipped_installs: &[al_vm::SkippedInstall],
) -> Option<Carried> {
    let has_onrun = obj
        .routines
        .iter()
        .any(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"));
    let onrun_left_was_none = onrun_left.is_none();
    let mut left = match onrun_left {
        Some(left) => left,
        None if !has_onrun => {
            // The install code already ran for this state, as for what an OnRun left (`run.rs`).
            let mut baseline = start.clone()?;
            baseline.workspace_installs = Some(skipped_installs.to_vec());
            baseline.install_rows = Some(session.install_rows());
            Carried {
                baseline: Some(baseline),
                tables: Default::default(),
                unfinished: None,
                unknown: Default::default(),
                unbounded: false,
                storage_why: None,
                storage: Default::default(),
                unpinned: Default::default(),
                storage_by_reach: false,
                after_refused: None,
                as_started: false,
                hub_disabled: false,
                followed: Default::default(),
                followed_keys: Default::default(),
                changeable: Default::default(),
            }
        }
        None => return None,
    };
    let Some(b) = left.baseline.as_mut() else {
        return Some(left);
    };
    let taken = session.carry_numbers_taken(b, start.as_ref());
    // A step the tests' rollback undid leaves no number to carry, only its mark, and the mark is in `b` alone.
    let new_mark = start.as_ref().is_some_and(|s| b.marks_more_than(s));
    let sequences = al_vm::StorageKinds::only(al_vm::StorageKind::Sequences);
    match taken {
        // No number taken and no new mark: a codeunit without an OnRun trigger, or with an OnRun that left exactly the
        // state the codeunit started from (`Carried::as_started`), leaves the state it was given (`baseline: None`,
        // which the chain fills with that state, `corpus.rs`), not its session's. A codeunit the baseline rule check
        // runs on an empty store would otherwise hand that store to the later codeunits. A session started from the
        // given state starts as one started from what such an OnRun left (`Session::holds_what_it_started_from`), so
        // the carry chain can tell that it left nothing (`chain.rs`).
        None if !new_mark && (onrun_left_was_none || left.as_started) => left.baseline = None,
        None => {}
        Some(Ok(())) => left.storage.widen(sequences),
        // Only the sequences the session changed otherwise are not followed: a later codeunit that names none of them
        // finds what `b` holds, as the sequences of `b` it left alone. No corpus cell reads a sequence untouched after such a
        // codeunit; SeqCarry.al:206-277 ("LT Y56 D2 Reads" later_d) reads one it deleted without taking numbers at `b`'s state,
        // and a sequence outside `names` is `b`'s here too. A later link that read one of `names` is refused and widens the
        // set (`carry_after.rs` `follow`).
        Some(Err(names)) => {
            left.storage.widen(sequences);
            left.unpinned.merge(&al_vm::StorageSet::new(
                sequences,
                al_vm::SeqScope::Keys(names),
                Default::default(),
            ));
            left.storage_why.get_or_insert_with(|| {
                format!(
                    "an earlier codeunit under runner 130450, {}, deleted a number sequence it had taken numbers from \
                     or restarted: what the later codeunits see of it is not pinned",
                    obj.name
                )
            });
        }
    }
    Some(left)
}

/// What a codeunit under Disabled isolation leaves of the stores it changed ([`disabled_unpinned`]).
#[derive(Default)]
pub(super) struct DisabledLeft {
    /// What a later codeunit does not find as BC leaves it (`Carried::unpinned`).
    pub unpinned: al_vm::StorageSet,
    /// The sequences followed by name (`Carried::followed`).
    pub followed: SequenceKeys,
    /// Those of `followed` that run on assumption `disabled-test-sequence-next-codeunit` (`Baseline::sequences_from_tests`).
    pub from_tests: SequenceKeys,
    /// The isolated storage keys followed by key (`Carried::followed_keys`, `Session::isolated_keys_followed`).
    pub followed_keys: SequenceKeys,
}

/// The isolated storage keys of a codeunit under Disabled isolation that later codeunits find as it left them.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum IsolatedKeys {
    /// None: a reader of a key it changed is not run.
    None,
    /// Those its OnRun changed, and no test.
    OnRun,
    /// Those of a test method too.
    All,
}

impl IsolatedKeys {
    /// The keys a later codeunit finds as they were although a test of the codeunit that did not run to its end could
    /// change them. Only for [`IsolatedKeys::OnRun`]: `storage`, what the codeunit can have changed, and `changeable`, what
    /// it can have changed otherwise than BC, keep of isolated storage what it changed here (`seen`).
    pub(super) fn flagged(
        self,
        storage: &mut al_vm::StorageSet,
        changeable: &mut al_vm::StorageKinds,
        seen: &al_vm::StorageSet,
    ) -> al_vm::IsoScope {
        if self != IsolatedKeys::OnRun {
            return Default::default();
        }
        let isolated = al_vm::StorageKind::IsolatedStorage;
        *changeable = changeable.without(isolated);
        if !seen.kinds.contains(isolated) {
            storage.kinds = storage.kinds.without(isolated);
        }
        match std::mem::replace(&mut storage.iso, seen.iso.clone()) {
            al_vm::IsoScope::Any => al_vm::IsoScope::Any,
            al_vm::IsoScope::Keys(_) => Default::default(),
        }
    }
}

/// What of `changed`, the stores a codeunit under Disabled isolation changed since `start`, it leaves. `followed`: the
/// codeunit declares `RequiredTestIsolation = Disabled` (not a runner's `TestIsolation = Disabled`), ran whole and rolled
/// no transaction back. Then a sequence it inserted, kept with a Commit statement and took no number from is there in
/// the next codeunit as inserted. With the Insert and the Commit in its OnRun trigger: "SQFI Setup F" inserts and
/// commits, and the next codeunit's first `Next` returns the seed (corpus:"SQFI F CM C A"/A_DrawThenCommitKind, the value
/// asserted by its Z_Report as `a:seedoff=S+0`). With both in one test method body: corpus-pr2492:"SQDN R W2", assumed. An
/// Insert and a Commit at two sites, an Insert without that Commit, numbers taken (from an older sequence or an inserted
/// one), a Restart and a Delete stay as they are. `keys`: the isolated storage keys that are followed too.
pub(super) fn disabled_unpinned(
    session: &al_vm::Session,
    start: &al_vm::Baseline,
    followed: bool,
    keys: IsolatedKeys,
    changed: &al_vm::StorageSet,
) -> DisabledLeft {
    let mut unpinned = changed.clone();
    // Isolated storage keys with one followed change are followed by key. Set by a test, the next codeunit finds them
    // with no Commit (corpus-pr2364:"CCK Hub Dis B"/B1_Read) and with one (corpus-pr2492:"SQDN X Contains"/X_KeyIsThere);
    // OnRun's sets and deletes reach it too (corpus-pr2941:"LT ISC Hub Reader").
    let followed_keys = match keys {
        IsolatedKeys::None => SequenceKeys::new(),
        IsolatedKeys::OnRun => session.isolated_keys_followed(start, false),
        IsolatedKeys::All => session.isolated_keys_followed(start, true),
    };
    if let al_vm::SeqScope::Keys(slots) = &mut unpinned.iso {
        // On 130450 BC rolls back what a test did to isolated storage, so a key that a test put back to how the codeunit
        // found it is not what BC leaves: it counts as changed (tests/neighbors/bump-disabled-onrun-failed-writer).
        if keys == IsolatedKeys::OnRun {
            slots.extend(session.isolated_keys_touched().cloned());
            if !slots.is_empty() {
                unpinned.kinds = unpinned.kinds.with(al_vm::StorageKind::IsolatedStorage);
            }
        }
        let before = slots.len();
        slots.retain(|k| !followed_keys.contains(k));
        if slots.is_empty() && before > 0 {
            unpinned.kinds = unpinned.kinds.without(al_vm::StorageKind::IsolatedStorage);
        }
    }
    if !followed {
        return DisabledLeft {
            unpinned,
            followed_keys,
            ..Default::default()
        };
    }
    let inserted = session.sequences_inserted_and_committed(start);
    let mut names = session.sequence_keys_differ(start);
    names.retain(|k| !inserted.contains_key(k));
    if names.is_empty() {
        unpinned.kinds = unpinned.kinds.without(al_vm::StorageKind::Sequences);
    }
    unpinned.seq = al_vm::SeqScope::Keys(names);
    let from_tests = (inserted.iter())
        .filter(|(_, site)| **site == al_vm::SequenceSite::TestBody)
        .map(|(k, _)| k.clone())
        .collect();
    DisabledLeft {
        unpinned,
        followed: inserted.into_keys().collect(),
        from_tests,
        followed_keys,
    }
}

/// Number sequences by (company, name).
pub(super) type SequenceKeys = std::collections::BTreeSet<(String, String)>;
