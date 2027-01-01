//! What can differ here from Business Central when a codeunit of a session starts ([`Uncertain`], [`Before`]), for the one
//! question that main does not ask: whether the `Global Triggers` setup raises an event for what a partial codeunit wrote
//! (`not_run_link.rs` `asks_all_off`). The ask counts only when it reads nothing of it; else the full reach stays, which is
//! main's answer. It refuses no reader (those take `unnamed.rs` `unknown_tables`).
//!
//! One transfer, `chain_walk.rs` `walk` after every link ([`after_link`]):
//! - A codeunit that was not run, was refused or stopped early adds its full reach.
//! - One that ran to its end and read an uncertain item adds its full reach too: it can have taken another branch in BC.
//! - One that read none adds no table and no store: from the same state the same code makes the same writes.
//!
//! The setup is asked on new SingleInstance instances, and BC's session keeps them (corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft).
//! So each SingleInstance global that an earlier codeunit of the session can write is uncertain, also after one that passed,
//! whatever its isolation is ([`Before::may_hold`]). The same for WorkDate, the session language, the manual event bindings
//! and the `Random` sequence (al-vm `session_settings.rs`).

use super::super::run::Carried;
use super::super::*;
use super::{Unnamed, unknown_tables};
use al_vm::StorageKinds;
use al_vm::session_settings::SessionSettings;
use al_vm::single_track::GlobalKey;
use std::collections::BTreeSet;
use std::sync::Mutex;

/// The tables and stores whose content can differ from BC's.
#[derive(Debug, Clone, Default)]
pub(crate) struct Uncertain {
    pub tables: Unnamed,
    pub storage: StorageKinds,
}

impl Uncertain {
    pub(crate) fn merge(&mut self, other: &Uncertain) {
        self.tables.merge(&other.tables);
        self.storage |= other.storage;
    }

    /// Anything.
    pub(crate) fn all() -> Self {
        Uncertain {
            tables: Unnamed::Any,
            storage: StorageKinds::ALL,
        }
    }

    fn is_all(&self) -> bool {
        self.tables == Unnamed::Any && self.storage == StorageKinds::ALL
    }
}

/// The session state the codeunits `by` can write. It grows with the chain: each codeunit's reach is walked once.
#[derive(Debug, Default)]
pub(crate) struct Written {
    by: BTreeSet<usize>,
    /// Anything: a part of a reach is not known.
    any: bool,
    singles: BTreeSet<GlobalKey>,
    settings: SessionSettings,
}

pub(crate) type SharedWritten = Arc<Mutex<Written>>;

impl Written {
    /// Makes it what `earlier` can write.
    fn grow(&mut self, engine: &Arc<al_vm::Engine>, lowered: &Lowered, earlier: &BTreeSet<usize>) {
        if !self.by.is_subset(earlier) {
            *self = Written::default();
        }
        let new: Vec<usize> = earlier.difference(&self.by).copied().collect();
        if !self.any && !new.is_empty() {
            match super::super::not_run_link::session_written(engine, lowered, &new) {
                Some((singles, settings)) => {
                    self.singles.extend(singles);
                    self.settings = self.settings.with_if(settings, true);
                }
                None => self.any = true,
            }
        }
        self.by.extend(new);
    }
}

/// What is uncertain when a codeunit starts.
#[derive(Debug, Default)]
pub(crate) struct Before {
    left: Uncertain,
    /// The codeunits BC runs before it in its session.
    earlier: BTreeSet<usize>,
    written: SharedWritten,
}

impl Before {
    pub(crate) fn new(carry: Option<&Carried>, earlier: BTreeSet<usize>, written: SharedWritten) -> Self {
        Before {
            left: carry.map(|c| c.uncertain.clone()).unwrap_or_default(),
            earlier,
            written,
        }
    }

    /// The uncertain tables by number, among the tables of `lowered`.
    pub(crate) fn tables(&self, lowered: &Lowered) -> BTreeSet<u32> {
        match &self.left.tables {
            Unnamed::Only(tables) => tables.clone(),
            Unnamed::Any => (0..lowered.program.objects.len() as u32).collect(),
        }
    }

    /// Whether one of the SingleInstance globals `read` or of the session state `settings` can hold what an earlier
    /// codeunit wrote.
    pub(crate) fn may_hold<'g>(
        &self,
        engine: &Arc<al_vm::Engine>,
        lowered: &Lowered,
        read: impl IntoIterator<Item = &'g GlobalKey>,
        settings: SessionSettings,
    ) -> bool {
        let mut read = read.into_iter().peekable();
        if self.earlier.is_empty() || read.peek().is_none() && settings.is_empty() {
            return false;
        }
        let mut written = self.written.lock().expect("no panic while it is held");
        written.grow(engine, lowered, &self.earlier);
        written.any || written.settings.intersects(settings) || read.any(|g| written.singles.contains(g))
    }

    /// Whether run `r` ran to a result and read no uncertain item.
    pub(crate) fn unread(&self, engine: &Arc<al_vm::Engine>, lowered: &Lowered, r: &UnitResult) -> bool {
        r.result.as_ref().is_ok_and(|done| {
            let (reads, calls) = (&done.5.reads, done.5.calls.kinds);
            !(self.left.tables == Unnamed::Any
                || reads.table
                || self.left.storage.intersects(calls)
                || self.may_hold(engine, lowered, &reads.singles, reads.settings))
        })
    }
}

/// What a run read of its [`Before`].
#[derive(Debug, Default)]
pub(crate) struct Reads {
    /// It read or wrote an uncertain table. Not noted when any table is uncertain.
    table: bool,
    /// The SingleInstance globals it read before it wrote them.
    singles: BTreeSet<GlobalKey>,
    settings: SessionSettings,
}

impl Scratch {
    /// `watched` with the uncertain tables. None when any table is: then every run counts as one that read one.
    pub(crate) fn with_uncertain(&self, mut watched: BTreeSet<u32>) -> BTreeSet<u32> {
        if let Some(Unnamed::Only(tables)) = self.leak.as_ref().map(|l| &l.before.left.tables) {
            watched.extend(tables);
        }
        watched
    }

    /// Ends the watch of a stretch of the run: notes whether it read an uncertain table, also through an answer of the
    /// trigger setup that was made from one.
    pub(crate) fn end_watch(&mut self, session: &mut al_vm::Session) {
        if let Some(Unnamed::Only(tables)) = self.leak.as_ref().map(|l| &l.before.left.tables) {
            let (hits, again) = (session.store_mut().watch_hits(), session.store_mut().watch_again());
            self.reads.table |= !(tables.is_disjoint(&hits) && tables.is_disjoint(&again));
        }
        session.store_mut().watch(Default::default());
    }

    /// Notes the SingleInstance globals the run read, from the session's notes `out`, and the other session state.
    pub(crate) fn note_session(&mut self, out: Option<&al_vm::single_track::SingleOut>, settings: SessionSettings) {
        if self.leak.is_some() {
            self.reads.settings = settings;
            self.reads.singles = out.into_iter().flat_map(|o| o.observed.keys().copied()).collect();
        }
    }
}

/// The transfer: what is uncertain after a link that left `left`. `known`: it ran to its end and read no uncertain item
/// ([`Before::unread`]), or it is partial and named its own part where it was made. `reach`: its full reach.
pub(crate) fn after_link(left: &mut Carried, before: &Uncertain, known: bool, reach: impl FnOnce() -> Uncertain) {
    left.uncertain.merge(before);
    if !known && !left.uncertain.is_all() {
        left.uncertain.merge(&reach());
    }
    // What the links changed and is not known to a reader is not known to the ask.
    let unknown = Unnamed::Only(unknown_tables(left));
    left.uncertain.tables.merge(&unknown);
}
