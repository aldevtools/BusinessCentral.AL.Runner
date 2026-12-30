//! The filters in filter group 1 (the global group) a session holds, per table, what other records of the table see of
//! them, and when they end.
//!
//! In-session: BC keeps a group 1 filter on every record of the table for the rest of the session
//! ([`Session::set_global_group_filter`], [`Session::group1_use`]).
//!
//! Across sessions: an app's install session has a set of its own, gone in the next app's install session
//! (corpus:"LT G1S Install Session Tests"/G1S_B_OtherAppInstallSession, corpus:"LT G1S Install Session Tests"/G1S_Main_InstallSession)
//! and in the test session (corpus:"LT G1S Install Session Tests"/G1S_TestSession, corpus:"LT G1S Install Session Tests"/G1S_PerCompany_AllSessions);
//! an OnAfterLogin subscriber sets it again in each session (corpus:"LT G1S Install Session Tests"/G1S_LoginFilter_ClearedInInstallCode).
//! The same holds for both install triggers, a helper, a subscriber, a table trigger, a FieldRef and a setter that stops
//! (assumption `group-one-filter-forms-other-variable`; corpus-pr2655:"REC FG1 IN Test PC" and its siblings, TT, FR
//! and TRY for the last three; [`Session::end_group1_install_session`]).
//! The set outlives the test codeunit: with `--strict-order` the next one's session takes it over (`single_track.rs`
//! `MovedSingles`); in the default order mode each codeunit starts without it (ADR-070).
//!
//! A page background task's worker (corpus PR 1507, tests/al-language/pages/background-tasks/BgTaskWorkerFilterGroup1.al,
//! assumption `bg-task-worker-filter-group-one`): it runs in a session of its own, which starts with none of the test
//! session's entries (:322-:471) and whose own entries end with it (:489, :506, :556); the test session's entries are back
//! as they were after the task (:489, :521) ([`Group1Filters::enter_worker`], [`Group1Filters::leave_worker`]). What the
//! worker may do on a table whose entry it runs without is in `worker.rs`.
//!
//! `write_group1` is the one write of a set: SetRange and SetFilter reach it by `set_global_group_filter`, every other call
//! that sets a filter in group 1 by `group1_write` in `every_call.rs`.
//!
//! Modules: `every_call` (every other call of a variable that does not hold the set), `forms`(the group 1 filter set as one per table: what a variable that does not hold it reads, and what a
//! second variable's SetFilter or SetRange changes; assumption `group-one-filter-forms-other-variable`), `key_entry` (an
//! entry on a Code key field), `main_rows` (rows read without the set, beside a call only the assumption runs), `running_export` (the set changes while an XmlPort reads the table),
//! `worker` (a page background task's worker). `measured_read` here holds the calls corpus:"REC FG1 Other Variable"
//! measured for the pinned one-Integer entry.
//! Entry points: `Session::set_global_group_filter`, `group1_use`, `with_group1`, `end_group1_install_session`, `Group1Filters::enter_worker`, `leave_worker`, `worker_owns_group1` (the query
//! cache's key of a worker's own group 1 filters).

mod every_call;
mod forms;
mod key_entry;
mod main_rows;
mod running_export;
mod worker;

pub(crate) use every_call::Group1Write;
pub(crate) use main_rows::MovedGroup1;
pub use main_rows::Part;

use super::*;
use crate::globaltriggers::GlobalOp;
use crate::records::Rec;
use al_builtins::assumptions::{HitBits, add_hit_bits};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::unsupported;
use al_builtins::record_op::RecordOp;
use al_data::TableDef;
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Weak;
use worker::WorkerReads;

/// One table's group 1 filters. An entry stays when its last filter is taken back: a variable that still holds an old
/// filter reads the set, not its own ([`Session::forms_read`]).
struct Entry {
    /// The filters, as text to compare ([`group1_signature`]).
    signature: String,
    /// The filters themselves, for the records that see them ([`Session::with_group1`]).
    filters: Vec<FieldFilter>,
    /// The kind of variable that set the filters; `None` for a temporary RecordRef, which no test measured.
    setter: Option<VarKind>,
    /// The readers whose FindSet read the filters and found a row, and whose Next calls since then found one: only such a
    /// reader's Next reads the filters (`Fresh*`, corpus:"REC FG1 Other Variable"/Fresh1).
    find_set_readers: Vec<Weak<RefCell<RecordState>>>,
    /// The temporary Record that set the measured `<>@` sequence still has this many of its two SetRange clears to run
    /// (AtSignAloneMethods.al:507 `ClearKinds`); it remains when the first clear empties the entry.
    temporary_not_at_clears: Option<(Weak<RefCell<RecordState>>, u8)>,
    /// What a page background task's worker may do on the table while it runs without this entry.
    worker: WorkerReads,
    /// What a call that reads the entry marks ([`Filters::mark`]).
    marks: HitBits,
    /// The set holds filters of more than one write, or one a view replaced: a call that reads it is marked
    /// ([`Session::mark_merged_set`]), the write is not.
    merged: bool,
    /// The set replaced one of views that filtered a FlowFilter and has no cell with it ([`Session::set_over_views`]): BC
    /// still stops a Truncate.
    lost_flow_filter: bool,
    /// A second variable changed the set, or an earlier test codeunit left it: every call that reads it runs through the
    /// assumption `group-one-filter-forms-other-variable`.
    by_rule: bool,
    /// The set, or an earlier one of the entry, was written by [`Group1Set::Field`]; a page reads this
    /// ([`Session::group1_refuse_field_written`]).
    field_written: bool,
    /// A record that held no group 1 filter took the last one back ([`Group1Set::ClearByAnother`]).
    cleared_by_another: bool,
    made_in: MadeIn,
}

/// Where a set was made, which decides what the end of an app's install session does to it
/// ([`Session::end_group1_install_session`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum MadeIn {
    /// Not in an app's install session (the test session, the code that builds the company): it stays.
    Session,
    /// In an app's install session, in the shape of [`Session::pinned_install_set`]: it ends.
    PinnedInstall,
    /// Elsewhere in an app's install session: it ends too, through the assumption.
    Install,
    /// By SetView, SetRecFilter or CopyFilter on a table with no set ([`Session::group1_written`]): a call no rule serves
    /// reads its variable's own filters and is not refused, but for a Truncate under a FlowFilter
    /// ([`Session::truncate_refused`]). A SetRange or SetFilter of another variable merges into the set
    /// ([`Session::field_written_over_views`]).
    View,
}

/// The group 1 entries a session image of the login carries (`login_image/session_parts.rs`, [`Group1Filters::image`]),
/// each filter as `F`: the image's own form, or a `FieldFilter` on the way in and out.
/// The second field is what the login left of the two facts of `main_rows`.
pub(crate) struct ImagedEntries<F>(Vec<(u32, ImagedEntry<F>)>, main_rows::Facts);

/// One table's entry in [`ImagedEntries`]: an [`Entry`] with no reader and no pending clear.
struct ImagedEntry<F> {
    signature: String,
    filters: Vec<F>,
    setter: Option<VarKind>,
    worker: WorkerReads,
    by_rule: bool,
    field_written: bool,
    cleared_by_another: bool,
    made_in: MadeIn,
}

impl<F> ImagedEntries<F> {
    /// The entries with each filter through `f`; `None` when `f` gives none for one.
    pub(crate) fn map<G>(&self, f: impl Fn(&F) -> Option<G>) -> Option<ImagedEntries<G>> {
        let mut out = Vec::with_capacity(self.0.len());
        for (t, e) in &self.0 {
            let filters = e.filters.iter().map(&f).collect::<Option<Vec<G>>>()?;
            let (signature, setter, worker) = (e.signature.clone(), e.setter, e.worker);
            let (by_rule, field_written, made_in) = (e.by_rule, e.field_written, e.made_in);
            let cleared_by_another = e.cleared_by_another;
            out.push((
                *t,
                ImagedEntry {
                    signature,
                    filters,
                    setter,
                    worker,
                    by_rule,
                    field_written,
                    cleared_by_another,
                    made_in,
                },
            ));
        }
        Some(ImagedEntries(out, self.1))
    }
}

/// The kinds of variable corpus:"REC FG1 Other Variable" set a group 1 filter with and read it through, each with its own
/// readers ([`measured_read`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum VarKind {
    /// A Record variable of a database table.
    Record,
    /// A temporary Record variable.
    TemporaryRecord,
    /// A RecordRef of a database table.
    RecordRef,
}

impl VarKind {
    /// The kind of a Record variable (`record`) or a RecordRef, of a temporary table or not; `None` for a temporary
    /// RecordRef.
    fn of(record: bool, temporary: bool) -> Option<VarKind> {
        match (record, temporary) {
            (true, false) => Some(VarKind::Record),
            (true, true) => Some(VarKind::TemporaryRecord),
            (false, false) => Some(VarKind::RecordRef),
            (false, true) => None,
        }
    }
}

/// The group 1 filters of one session; StartSession and a page background task's worker park them (bgsession.rs,
/// [`Group1Filters::enter_worker`]).
#[derive(Default)]
pub(crate) struct Filters {
    by_table: HashMap<u32, Entry>,
    /// The XmlPort passes that run in the session, the one begun last at the end.
    exports: Vec<running_export::RunningExport>,
}

impl Filters {
    /// Every call that reads an entry held now carries `marks`: the company open of a started session set it (`started_open.rs`).
    pub(crate) fn mark(&mut self, marks: HitBits) {
        for e in self.by_table.values_mut() {
            e.marks = marks;
        }
    }

    /// The entry of `table`, for a call that reads it: the call carries the entry's marks.
    fn read(&self, table: u32) -> Option<&Entry> {
        let entry = self.by_table.get(&table)?;
        add_hit_bits(entry.marks);
        Some(entry)
    }
}

/// The session's group 1 filters (`Session::global_group1`) and what a worker does to them.
#[derive(Default)]
pub(crate) struct Group1Filters {
    pub(crate) filters: Filters,
    /// The tables of the test session's entries a page background task's worker runs without, with what it may do on each
    /// (`enter_worker`).
    worker_kept_aside: Vec<(u32, WorkerReads)>,
    /// Of those, the tables on which the worker set or took back a filter in group 1 (`note_worker_filter`).
    worker_filtered: Vec<u32>,
    /// The tables whose group 1 filter a page background task's worker set or took back, ended with the worker
    /// (`leave_worker`).
    worker_ended: Vec<u32>,
    /// While a worker runs: the tables the test session held a group 1 entry on when it started (`enter_worker`). What is in
    /// group 1 now on any other table is the worker's.
    worker_parked: Option<Vec<u32>>,
    /// A record reads with group 1 filters another record set (`Session::with_group1`), not its own.
    sharing: bool,
    main_rows: main_rows::MainRows,
}

impl Entry {
    /// Emptied by the variables that held it: every variable without an old filter reads as with no entry.
    fn idle(&self) -> bool {
        self.signature.is_empty() && !self.by_rule
    }

    /// See [`MadeIn::View`].
    fn by_view(&self) -> bool {
        self.made_in == MadeIn::View
    }

    /// The set lost its last filter, with no clear of the `<>@` sequence left.
    fn taken_back(&self) -> bool {
        self.signature.is_empty() && self.temporary_not_at_clears.is_none()
    }
}

impl Group1Filters {
    /// No table holds a group 1 filter.
    pub(crate) fn is_empty(&self) -> bool {
        self.filters.by_table.values().all(|e| e.signature.is_empty())
    }

    /// What a new session holds, every field: no table entry (not even one another record took back, which refuses the
    /// records that still hold filters), no worker state (a table whose filter a worker ended still runs
    /// through the assumption) and no read with another record's filters. Stricter than [`Self::is_empty`], which install
    /// code is held to; what a thaw's target holds (`Session::thaw_target_why`): the thaw writes the entries only.
    pub(crate) fn as_new(&self) -> bool {
        let Group1Filters {
            filters,
            worker_kept_aside,
            worker_filtered,
            worker_ended,
            worker_parked,
            sharing,
            main_rows,
        } = self;
        main_rows.as_new()
            && filters.by_table.is_empty()
            && filters.exports.is_empty()
            && worker_kept_aside.is_empty()
            && worker_filtered.is_empty()
            && worker_ended.is_empty()
            && worker_parked.is_none()
            && !sharing
    }

    /// The entries, for a session image of the login: `None` when the state holds more than entries no record refers to (a
    /// worker's notes, a read with another record's filters, a reader whose FindSet loop still lives, a
    /// temporary record's clears still to run), which no image takes. An entry's readers that are gone match no record.
    pub(crate) fn image(&self) -> Option<ImagedEntries<FieldFilter>> {
        let Group1Filters {
            filters,
            worker_kept_aside,
            worker_filtered,
            worker_ended,
            worker_parked,
            sharing,
            main_rows,
        } = self;
        let alone = filters.exports.is_empty()
            && worker_kept_aside.is_empty()
            && worker_filtered.is_empty()
            && worker_ended.is_empty()
            && worker_parked.is_none()
            && !sharing;
        if !alone {
            return None;
        }
        let entry = |(&t, e): (&u32, &Entry)| {
            let unread = e.find_set_readers.iter().all(|w| w.strong_count() == 0)
                && e.temporary_not_at_clears.is_none()
                && !e.merged
                && e.marks == HitBits::EMPTY;
            unread.then(|| {
                let (signature, filters) = (e.signature.clone(), e.filters.clone());
                (
                    t,
                    ImagedEntry {
                        signature,
                        filters,
                        setter: e.setter,
                        worker: e.worker,
                        by_rule: e.by_rule,
                        field_written: e.field_written,
                        cleared_by_another: e.cleared_by_another,
                        made_in: e.made_in,
                    },
                )
            })
        };
        let entries = filters.by_table.iter().map(entry).collect::<Option<Vec<_>>>()?;
        Some(ImagedEntries(entries, main_rows.facts()))
    }

    /// Gives a session that holds a new session's group 1 state (`Session::thaw_target_why`) the entries of `image`.
    pub(crate) fn give(&mut self, image: &ImagedEntries<FieldFilter>) {
        self.filters.by_table = (image.0.iter())
            .map(|(t, e)| {
                let entry = Entry {
                    signature: e.signature.clone(),
                    filters: e.filters.clone(),
                    setter: e.setter,
                    find_set_readers: Vec::new(),
                    temporary_not_at_clears: None,
                    worker: e.worker,
                    marks: HitBits::EMPTY,
                    merged: false,
                    lost_flow_filter: false,
                    by_rule: e.by_rule,
                    field_written: e.field_written,
                    cleared_by_another: e.cleared_by_another,
                    made_in: e.made_in,
                };
                (*t, entry)
            })
            .collect();
        self.main_rows.thaw(image.1);
    }

    /// Some table holds a group 1 filter, or had one another record took back, or a worker runs without the test session's
    /// or set one that ended with it.
    pub(crate) fn has_tables(&self) -> bool {
        !self.filters.by_table.is_empty() || !self.worker_kept_aside.is_empty() || !self.worker_ended.is_empty()
    }

    /// A page background task's worker starts in a session of its own: with none of the test session's group 1 filters,
    /// which it returns for [`Self::leave_worker`] (BgTaskWorkerFilterGroup1.al:322-:471, corpus PR 1507). It notes, per
    /// table whose entry holds a filter, what the cells measured the worker doing there ([`WorkerReads`]); an entry another
    /// record took back holds none, and the worker runs there as on a table with no entry, as main does.
    pub(crate) fn enter_worker(&mut self) -> Filters {
        let parked = std::mem::take(&mut self.filters);
        let held = (parked.by_table.iter()).filter(|(_, e)| !e.filters.is_empty() && !e.by_view());
        self.worker_parked = Some(held.map(|(&t, _)| t).collect());
        self.worker_kept_aside = (parked.by_table.iter())
            .filter(|(_, e)| !e.signature.is_empty() && !e.by_view())
            .map(|(&t, e)| (t, e.worker))
            .collect();
        parked
    }

    /// The worker ended: what it set in group 1 ends with it (:506, :556), and the test session's filters are back as they
    /// were (:489, :521), also where the worker took them back in its session (8670-bg-worker-filter-group1 of runner PR 8676,
    /// "G1N Worker Clears", Business Central 29.1). Later calls on those tables run through the assumption.
    pub(crate) fn leave_worker(&mut self, parked: Filters) {
        self.worker_parked = None;
        self.worker_kept_aside.clear();
        let worker = std::mem::replace(&mut self.filters, parked);
        let filtered = std::mem::take(&mut self.worker_filtered);
        let worker = (worker.by_table.into_iter()).filter(|(_, e)| !e.idle() && !e.by_view());
        for table in worker.map(|(t, _)| t).chain(filtered) {
            if !self.worker_ended.contains(&table) {
                self.worker_ended.push(table);
            }
        }
    }

    /// The read running is a worker's, on a record of table `table` whose group 1 filters it set itself while the test session
    /// held no group 1 entry of that table: the shape BgTaskQueryCache.al:3391 measures (corpus PR 1495, merged, measured by
    /// corpus 4623dffc, next bump), also with filter group 1 among other groups (:4188 7710 filters, :4205 26214, :4226 and
    /// :4771 the key or a FlowField in group 1). In those runs the test session holds the entry an OnAfterLogin subscriber
    /// set on another table (corpus:"LT G1S XA Log"/OnAfterLogin), which the worker starts without
    /// (BgTaskWorkerFilterGroup1.al:322-:471). Not a record that reads another record's filters.
    pub(crate) fn worker_owns_group1(&self, table: u32) -> bool {
        matches!(&self.worker_parked, Some(parked) if !parked.contains(&table)) && !self.sharing
    }

    /// What the worker may do on table `table`, when the worker runs without the test session's entry of it.
    fn kept_aside(&self, table: u32) -> Option<WorkerReads> {
        (self.worker_kept_aside.iter())
            .find(|(t, _)| *t == table)
            .map(|(_, r)| *r)
    }

    /// A worker sets or takes back a filter in group 1 of table `table`: where the test session's entry is kept aside, the
    /// entry it gets back differs from main's ([`Self::leave_worker`]).
    fn note_worker_filter(&mut self, table: u32) {
        if self.kept_aside(table).is_some() && !self.worker_filtered.contains(&table) {
            self.worker_filtered.push(table);
        }
    }

    /// A call on table `table` in group 1 that the worker's session of its own decides: a worker's on a table whose test
    /// session entry it runs without, or a later one on a table whose filter a worker set. It runs through the assumption.
    fn note_worker_session(&self, table: u32) {
        if self.kept_aside(table).is_some() || self.worker_ended.contains(&table) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskWorkerFilterGroupOne);
        }
    }

    /// The group 1 filters of every table that holds some, as text to compare (al-vm `state_stamp.rs`).
    pub(crate) fn signatures(&self) -> std::collections::BTreeMap<u32, String> {
        (self.filters.by_table.iter())
            .filter(|(_, e)| !e.signature.is_empty())
            .map(|(&t, e)| (t, e.signature.clone()))
            .collect()
    }
}

impl Session {
    /// The one write of the group 1 set of table `table`: `rec` ran `method`, which changes the set as `set` says.
    /// `by_record`: a Record variable of AL code ran it. `by_another`: `rec` did not hold the set. Whether the set changed.
    fn write_group1(
        &mut self,
        (table, rec): (u32, &Rec),
        method: RecordOp,
        (by_record, by_another): (bool, bool),
        set: Group1Set,
    ) -> Result<bool, Signal> {
        let held =
            |s: &Self| (s.global_group1.filters.by_table.get(&table)).map_or(String::new(), |e| e.signature.clone());
        let before = held(self);
        let views = (self.global_group1.filters.by_table.get(&table)).is_some_and(|e| e.by_view() && !e.taken_back());
        self.note_group1((table, rec), (by_record, by_another), set)?;
        let changed = held(self) != before;
        let read_on = (self.global_group1.filters).exports_read_on(table, method, !before.is_empty());
        if changed && (views || read_on) {
            self.views_changed_in_export(table);
        } else if changed {
            self.group1_changed_in_export(table, method)?;
        }
        Ok(changed)
    }

    /// Notes what group 1 of the table holds after the set `set` of [`Self::write_group1`], its only caller.
    fn note_group1(
        &mut self,
        (table, rec): (u32, &Rec),
        (by_record, by_another): (bool, bool),
        set: Group1Set,
    ) -> Result<(), Signal> {
        let old = self.global_group1.filters.by_table.get(&table);
        let temporary_not_at_clears = match set {
            Group1Set::TemporaryNotAtSet => Some((Rc::downgrade(rec), 2)),
            Group1Set::TemporaryNotAtClear => old
                .and_then(|e| e.temporary_not_at_clears.as_ref())
                .filter(|(owner, _)| std::ptr::eq(owner.as_ptr(), Rc::as_ptr(rec)))
                .and_then(|(owner, left)| (*left > 1).then(|| (owner.clone(), left - 1))),
            _ => None,
        };
        let own = rec.borrow();
        let own = own.filters.iter().filter(|f| f.group == 1);
        let filters: Vec<FieldFilter> = match set {
            Group1Set::Field(field) => (old.iter().flat_map(|e| &e.filters))
                .filter(|f| f.field != field)
                .chain(own.filter(|f| f.field == field))
                .cloned()
                .collect(),
            Group1Set::View => {
                let own: Vec<FieldFilter> = own.cloned().collect();
                let kept = (old.iter().flat_map(|e| &e.filters)).filter(|f| own.iter().all(|o| o.field != f.field));
                kept.cloned().chain(own.iter().cloned()).collect()
            }
            _ => own.cloned().collect(),
        };
        // A set of views hands no mark to the set that follows it.
        let real = old.filter(|e| !e.by_view());
        let by_rule = by_another || real.is_some_and(|e| e.by_rule);
        let field_written = by_another || real.is_some_and(|e| e.field_written);
        // A set that lost its last filter stays, empty: a variable that still holds an old filter, the holder's copy
        // included, reads it and not its own (assumption `group-one-filter-forms-other-variable`, the stale-copy cells).
        if filters.is_empty() && old.is_none() {
            return Ok(());
        }
        let setter = VarKind::of(by_record, rec.borrow().temporary);
        // A filter call that empties a set of views leaves what a table without a set has, for all but an old holder.
        let views = filters.is_empty() && old.is_some_and(Entry::by_view);
        let marks = real.filter(|_| !filters.is_empty()).map_or(HitBits::EMPTY, |e| e.marks);
        let made_in = match self.install_without_client {
            _ if views => MadeIn::View,
            false => MadeIn::Session,
            true if setter == Some(VarKind::Record) && self.pinned_install_set() => MadeIn::PinnedInstall,
            true => MadeIn::Install,
        };
        let entry = Entry {
            // No cell has a worker over a set a second variable changed.
            worker: if by_rule {
                WorkerReads::None
            } else {
                self.worker_reads(rec, &filters, setter)
            },
            merged: !filters.is_empty() && old.is_some_and(|e| e.merged),
            lost_flow_filter: old.is_some_and(|e| {
                let replaced =
                    matches!(set, Group1Set::Setter) && e.by_view() && e.signature != signature_of(&filters, 1);
                e.lost_flow_filter || replaced && self.filters_flow_filter(rec, &e.filters)
            }),
            signature: signature_of(&filters, 1),
            filters,
            setter,
            find_set_readers: Vec::new(),
            temporary_not_at_clears,
            marks,
            by_rule,
            field_written,
            cleared_by_another: matches!(set, Group1Set::ClearByAnother),
            made_in,
        };
        self.global_group1.filters.by_table.insert(table, entry);
        Ok(())
    }

    /// The routine whose body runs now is one of the two whose sets corpus:"LT G1S Install Session Tests" measured, in the
    /// session company: the runner says which routines those are (`InstallFacts::pinned_group1_sets`).
    fn pinned_install_set(&self) -> bool {
        let innermost = self
            .frames
            .last()
            .zip(self.call_stack.last())
            .map(|(&o, f)| (o, f.routine));
        self.companies.first().is_some_and(|c| **c == *self.cx.company)
            && (innermost.zip(self.engine.install_facts.get()))
                .is_some_and(|(r, facts)| facts.pinned_group1_sets.contains(&r))
    }

    /// An app's install session begins, or the test session follows the install sessions: the sets of the install session
    /// before are gone (module documentation). After a set no pinned test has the end of, the table's calls run through the
    /// assumption. A set made outside an install session stays. A refused call of an install routine ends here too: a
    /// scratch run opens no company, so no other part of its level would end it (`main_rows`).
    pub fn end_group1_install_session(&mut self) {
        self.group1_part_begins(Part::Open);
        self.global_group1.filters.by_table.retain(|_, e| {
            if e.made_in == MadeIn::Session {
                return true;
            }
            if e.filters.is_empty() || e.by_view() || e.made_in == MadeIn::PinnedInstall && !e.by_rule {
                return false;
            }
            *e = Entry {
                signature: String::new(),
                filters: Vec::new(),
                setter: None,
                find_set_readers: Vec::new(),
                temporary_not_at_clears: None,
                worker: WorkerReads::None,
                by_rule: true,
                field_written: false,
                cleared_by_another: false,
                made_in: MadeIn::Session,
                marks: e.marks,
                merged: false,
                lost_flow_filter: e.lost_flow_filter,
            };
            true
        });
    }
}

impl Filters {
    /// The sets the test codeunit before left in the session they share, `earlier`, in place of this session's own login's
    /// (`single_track.rs`): what this codeunit reads of them runs through the assumption.
    pub(crate) fn continue_from(&mut self, earlier: Filters) {
        for (table, mut e) in earlier.by_table {
            // An emptied set no assumption made only matters to a variable that still holds an old filter: it never
            // replaces this login's set, and marks no call.
            if e.idle() {
                self.by_table.entry(table).or_insert(e);
                continue;
            }
            let same = (self.by_table.get(&table)).is_some_and(|own| own.signature == e.signature && !own.by_rule);
            e.by_rule |= !same;
            self.by_table.insert(table, e);
        }
    }
}

/// The table's set is empty: a variable that still holds an old filter of group 1 (a copy made before the take-back) has none,
/// for any call (assumption `group-one-filter-forms-other-variable`, the stale-copy cells).
fn drop_old_group1(rec: &Rec) {
    let mut r = rec.borrow_mut();
    if r.filters.iter().any(|f| f.group == 1) {
        r.filters.retain(|f| f.group != 1);
        r.filters.group1_from_set = None;
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneFilterFormsOtherVariable);
    }
}

/// Who reads rows for the runtime itself ([`Session::group1_view_now`]): the two have cells for different forms of the set.
#[derive(Clone, Copy)]
pub(crate) enum RowReader {
    /// A page as it opens.
    Page,
    /// A report's data item or an XmlPort's table element.
    ItemOrElement,
}

/// Refuses `method`, which sets a filter of a temporary record in group 1 in a way no test measured.
fn temporary_refusal<T>(method: RecordOp) -> Result<T, Signal> {
    unsupported(format!(
        "{} in filter group 1 (the global group) on a temporary record (how BC scopes it is not pinned)",
        method.name()
    ))
}

/// The filters of a record in filter group 1, as text to compare.
pub(crate) fn group1_signature(r: &RecordState) -> String {
    signature_of(&r.filters, 1)
}

/// The filters of `group` in `filters`, as text to compare.
fn signature_of(filters: &[FieldFilter], group: i32) -> String {
    let mut v: Vec<String> = (filters.iter())
        .filter(|f| f.group == group)
        .map(|f| format!("{}={:?}", f.field, f.expr))
        .collect();
    v.sort();
    v.join(";")
}

/// Who asks for the records of a table whose group 1 holds an entry ([`Session::group1_use`]).
#[derive(Clone, Copy)]
pub(crate) enum Group1Op<'a> {
    /// A Record method AL code calls, on a Record or through a FieldRef.
    Record(RecordOp),
    /// A RecordRef method AL code calls.
    RecordRef(&'a str),
    /// A page reading its rows.
    Page,
    /// A row the runtime reads for a report's data item or an XmlPort's table element.
    RowRead,
    /// Rows the runtime reads without the set of their table.
    OwnRead,
}

impl Group1Op<'_> {
    fn name(self) -> String {
        match self {
            Group1Op::Record(m) => m.name().to_string(),
            Group1Op::RecordRef(m) => format!("RecordRef.{m}"),
            Group1Op::Page => "A page reading its rows".to_string(),
            Group1Op::RowRead => "A report or XmlPort reading its next row".to_string(),
            Group1Op::OwnRead => "A read of rows by the runtime itself".to_string(),
        }
    }

    fn is_filter_group(self) -> bool {
        matches!(
            self,
            Group1Op::Record(RecordOp::FilterGroup) | Group1Op::RecordRef("FilterGroup")
        )
    }
}

/// The calls corpus:"REC FG1 Other Variable" (codeunit 97452) measured on a variable that holds
/// no filter of its own while another variable's filter is in group 1, by the kind of variable that set the filter and the
/// kind that reads it; `group`: the reader's current filter group; `args`: the number of arguments of the call (each
/// measured call passes no optional argument: no RunTrigger, no Steps, no UpdateKey).
fn measured_read(setter: VarKind, reader: VarKind, op: Group1Op, group: i32, args: usize) -> bool {
    use RecordOp::*;
    use VarKind::*;
    match (reader, op, group, args) {
        // `FreshGroup1Filter*` (:177-186) after each kind of setter: :614 and :730, :828, :861.
        (Record, Group1Op::Record(GetFilters), 1, 0) => true,
        // `Fresh*` (:163-174) after each kind of setter: :605-611 and :729, :827, :860.
        (Record, Group1Op::Record(Count | FindSet | Next), 0, 0) => true,
        // A Record setter, a database Record reader: :612-622, :731-746.
        (Record, Group1Op::Record(IsEmpty | GetFilters | Reset | Clear | DeleteAll | Init | Insert | Modify), 0, 0)
        | (Record, Group1Op::Record(Get), 0, 1)
        | (Record, Group1Op::Record(ModifyAll), 0, 2) => setter == Record,
        // A temporary Record reader's Count after a temporary setter (:826) or a Record setter (:900).
        (TemporaryRecord, Group1Op::Record(Count), 0, 0) => setter == TemporaryRecord || setter == Record,
        // A RecordRef reader: Count after a RecordRef setter (:859) or a Record setter (:896); GetFilters in its group 1
        // after a Record setter (:897-898).
        (RecordRef, Group1Op::RecordRef("Count"), 0, 0) => setter == RecordRef || setter == Record,
        (RecordRef, Group1Op::RecordRef("GetFilters"), 1, 0) => setter == Record,
        // A RecordRef's metadata calls and reads after a Record setter (corpus PR 1525, assumption
        // `recordref-metadata-global-filter`); the argument values are checked by [`rr_probe_args_measured`].
        (RecordRef, Group1Op::RecordRef(m), 0, n) => setter == Record && rr_probe_call(m, n),
        _ => false,
    }
}

/// The RecordRef calls RecordRefMetadataGlobalFilter.al (corpus PR 1525, not pinned yet) measured on a table whose filter group 1
/// a Record variable set, with the number of arguments each passed. Close ends the ref (the test reopens it).
fn rr_probe_call(method: &str, args: usize) -> bool {
    matches!(
        (method, args),
        (
            "Number"
                | "Name"
                | "Caption"
                | "FieldCount"
                | "KeyCount"
                | "IsTemporary"
                | "RecordId"
                | "CurrentKeyIndex"
                | "SecurityFiltering"
                | "ReadPermission"
                | "Close"
                | "IsEmpty"
                | "FindFirst",
            0
        ) | ("FieldExist" | "KeyIndex" | "FieldIndex" | "Field", 1)
    )
}

/// The argument values of those calls: FieldExist(2) and (9), KeyIndex(1), FieldIndex(1), Field(1). Other calls pass.
fn rr_probe_args_measured(op: Group1Op, args: &[Value]) -> bool {
    let Group1Op::RecordRef(m) = op else {
        return true;
    };
    if !rr_probe_call(m, args.len()) {
        return true;
    }
    let one = |wanted: &[i32]| matches!(args, [Value::Integer(n)] if wanted.contains(n));
    match m {
        "FieldExist" => one(&[2, 9]),
        "KeyIndex" | "FieldIndex" | "Field" => one(&[1]),
        _ => args.is_empty(),
    }
}

/// The state of the RecordRef the calls were measured on: RecordId was asked before any read, so a RecordRef that has read a
/// row (FindFirst) keeps the refusal. Other calls pass.
fn rr_probe_state_measured(op: Group1Op, r: &RecordState) -> bool {
    !matches!(op, Group1Op::RecordRef("RecordId")) || r.position.is_none()
}

/// The view every measured reader had: no filter in any group, the primary key ascending, no marks, the session company
/// (each reader of corpus:"REC FG1 Other Variable" is a fresh variable, or one after Reset or Clear: corpus:"REC FG1 Other Variable"/Group1_OtherVariable_CountGetDeleteAll, corpus:"REC FG1 Other Variable"/Group1_SetterOutOfScope_ReadsAndWrites).
fn reader_view_measured(r: &RecordState) -> bool {
    r.filters.is_empty() && reader_order_measured(r)
}

/// The view of a measured reader apart from its filters: the primary key ascending, no marks, the session company.
fn reader_order_measured(r: &RecordState) -> bool {
    primary_order(r) && r.company.is_none()
}

/// The primary key ascending, no marks.
fn primary_order(r: &RecordState) -> bool {
    r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0 && r.marks.is_empty() && !r.marked_only
}

/// Field `field` is not in the primary key of `t`.
fn outside_key(t: &TableDef, field: usize) -> bool {
    t.keys.first().is_some_and(|pk| !pk.contains(&field))
}

/// SetRange of one Integer value on an Integer field outside the primary key (SetRange(Tag, 1) at
/// corpus:"REC FG1 Other Variable"/SetGroup1In1, corpus:"REC FG1 Other Variable"/Group1_OtherVariable_CountGetDeleteAll, corpus:"REC FG1 Other Variable"/Group1_OnTemporaryRecord_OtherVariables, corpus:"REC FG1 Other Variable"/Group1_ThroughRecordRef_OtherVariables, corpus:"REC FG1 Other Variable"/Group1_OnRecordVariable_RecordRefAndTemporary; SetRange(Tag, 7) at BgTaskWorkerFilterGroup1.al:290-295; Tag is no
/// key field of the tables).
fn one_integer_outside_key(t: &TableDef, f: &FieldFilter) -> bool {
    let one_integer = match &f.expr {
        FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b))) => a == b,
        FilterExpr::Eq(Value::Integer(_)) => true,
        _ => false,
    };
    one_integer && outside_key(t, f.field) && t.fields.get(f.field).is_some_and(|d| d.ty == RtType::Integer)
}

/// The Record methods that read the table's definition only (corpus PR 2363, `FieldNoGlobalFilterMatrix*.al`).
fn is_definition_read(m: RecordOp) -> bool {
    matches!(
        m,
        RecordOp::FieldNo | RecordOp::TableName | RecordOp::TableCaption | RecordOp::FieldName | RecordOp::FieldCaption
    )
}

/// The step of a FindSet loop a shared call is ([`Entry::find_set_readers`]).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum LoopStep {
    FindSet,
    Next,
    Other,
}

/// What a record of a table whose group 1 holds an entry reads ([`Session::group1_use`]).
pub(crate) enum Group1Use {
    /// Its own filters.
    Own,
    /// Its own filters and the group 1 filters of table `table`'s entry, for this one call, which is `step` of a FindSet
    /// loop ([`Session::with_group1`]).
    Shared {
        table: u32,
        filters: Vec<FieldFilter>,
        step: LoopStep,
        /// The global database trigger of a write whose setup no write asked for yet: the write asks. When the answer turns the
        /// trigger on, a write by key is refused and one of the rows found (`true`) is marked ([`Session::write_trigger`]).
        asks: Option<(GlobalOp, bool)>,
    },
}

/// How a SetFilter or SetRange in filter group 1 changes the session's entry ([`Session::set_global_group_filter`]).
#[derive(Clone, Copy)]
enum Group1Set {
    /// The set becomes the record's own group 1 filters. A record that holds the set changes it
    /// (corpus:"LT P145 Page Run View"), or a database record with no set for its table.
    Setter,
    /// A record that holds no group 1 filter takes back the set's one filter
    /// (FilterGroupOtherVariable.al:197-204 `ClearGroup1In3` at :748, `ClearGroup1In4` at :793; then a fresh variable reads
    /// every row, :762 and :797, and an empty group 1, :763).
    ClearByAnother,
    /// Another variable changes the filter of the field at this position ([`Session::field_set_measured`]).
    Field(usize),
    /// Each field the record filters in group 1 replaces that field's filter in the set ([`Session::group1_write`]).
    View,
    /// The temporary Record set `<>@` in the measured sequence (AtSignAloneMethods.al:507).
    TemporaryNotAtSet,
    /// One of that sequence's two clears of a stored Code or Text field (`ClearKinds` in the cell).
    TemporaryNotAtClear,
}

impl Session {
    /// SetFilter or SetRange in filter group 1 (the global group): BC keeps the filter on every record of the table for the
    /// rest of the session, through Reset and Clear (types/text-code-char/P145PageRunView.al:232-235, SfSeed :236-268,
    /// seed_before = 4 at :283), the temporary records of the table and its RecordRefs included
    /// (corpus:"REC FG1 Other Variable"/Group1_OnTemporaryRecord_OtherVariables, corpus:"REC FG1 Other Variable"/Group1_ThroughRecordRef_OtherVariables). The session notes what group 1 holds now.
    #[cold]
    #[inline(never)]
    pub(crate) fn set_global_group_filter(
        &mut self,
        rec: &Rec,
        table: u32,
        method: RecordOp,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.worker_set_measured(rec, table, method, args)?;
        self.global_group1.note_worker_session(table);
        self.global_group1.note_worker_filter(table);
        let over_views = self.writes_over_views(rec, table);
        let mut set = self.group1_set(rec, table, method, args)?;
        let by_record = self.is_al_record_call(method, rec);
        // What a temporary record may do where the table has no set (`group1_set`).
        let alone = !rec.borrow().temporary || method == RecordOp::SetRange && self.integer_value(rec, args);
        let r = self.record_op(method, rec, args)?;
        if let (true, Group1Set::Field(field)) = (over_views, &set) {
            let Some(over) = self.set_over_views(rec, table, *field, alone) else {
                return temporary_refusal(method);
            };
            set = over;
        }
        let by_another = matches!(set, Group1Set::Field(_)) && !over_views;
        if by_another {
            self.serve_refused_call(Group1Op::Record(method))?;
        }
        if matches!(set, Group1Set::TemporaryNotAtSet) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::AtSignAloneDatabaseBlank);
        }
        let merges = matches!(set, Group1Set::Field(_));
        self.write_group1((table, rec), method, (by_record, by_another), set)?;
        if over_views && merges {
            self.field_written_over_views(rec, table);
        }
        Ok(r)
    }

    /// Before the runtime reads rows with `rec` itself (a report's data item, an XmlPort's table element, a page as it opens),
    /// which no call of [`Self::group1_use`] serves: the record's group 1 filters become what the table's set holds at this
    /// moment. BC holds one set per session and table and every single read asks it, also in a running loop and whichever
    /// variable was handed over (assumption `group-one-filter-forms-other-variable`, the matrix of corpus PR 2583). A report's
    /// loop asks at each row; an XmlPort pass stops asking once the set changed ([`Session::group1_export_view`]). A set in a
    /// form `reader` has no cell for, a temporary record and a record in another order than its primary key keep what the
    /// variable held; filters an earlier read took from the set are not the variable's, so that read is refused. Rows that are
    /// then read with what the variable held count as read without the set (`main_rows`), where they are read.
    pub(crate) fn group1_view_now(&self, rec: &Rec, reader: RowReader) -> Result<(), Signal> {
        if !self.global_group1.has_tables() {
            return Ok(());
        }
        let table = rec.borrow().table;
        let Some(entry) = self.global_group1.filters.read(table) else {
            return Ok(());
        };
        if entry.taken_back() {
            drop_old_group1(rec);
            return Ok(());
        }
        let (measured_view, from_set) = {
            let r = rec.borrow();
            let own = group1_signature(&r);
            if own == entry.signature {
                return Ok(());
            }
            (
                !r.temporary && primary_order(&r),
                !own.is_empty() && r.filters.group1_from_set.is_some(),
            )
        };
        let measured_form = match reader {
            RowReader::Page => self.page_forms_measured(rec, entry),
            RowReader::ItemOrElement => self.changed_forms_measured(rec, entry),
        };
        if measured_view && measured_form {
            let mut r = rec.borrow_mut();
            r.filters.retain(|f| f.group != 1);
            r.filters.extend(entry.filters.iter().cloned());
            r.filters.group1_from_set = Some(entry.signature.as_str().into());
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneFilterFormsOtherVariable);
            return Ok(());
        }
        if from_set && !entry.by_view() {
            let op = match reader {
                RowReader::Page => Group1Op::Page,
                RowReader::ItemOrElement => Group1Op::RowRead,
            };
            return self.group1_refusal(false, op);
        }
        Ok(())
    }

    /// Refuses a page's row read where the set of `rec`'s table was written through a variable that did not hold it
    /// ([`Group1Set::Field`]). The caller says which opens.
    pub(crate) fn group1_refuse_field_written(&self, rec: &Rec) -> Result<(), Signal> {
        let table = rec.borrow().table;
        match self.global_group1.filters.read(table) {
            Some(e) if e.field_written && !e.by_view() => self.group1_refusal(e.taken_back(), Group1Op::Page),
            _ => Ok(()),
        }
    }

    /// A row read (FindSet or Next) the runtime makes itself: whether there was a row. `measured`: the reader is one the
    /// cells measured, which asks for the set first ([`Self::group1_view_now`]).
    pub(crate) fn runtime_row_read(&mut self, method: RecordOp, rec: &Rec, measured: bool) -> Result<bool, Signal> {
        if measured {
            self.group1_view_now(rec, RowReader::ItemOrElement)?;
        }
        self.ret_used = true;
        let row = self.record_op(method, rec, &mut [])?;
        Ok(!matches!(row, Value::Boolean(false) | Value::Integer(0)))
    }

    /// Only views made the set of `rec`'s table ([`MadeIn::View`]), and `rec` does not hold it or is temporary.
    fn writes_over_views(&self, rec: &Rec, table: u32) -> bool {
        let r = rec.borrow();
        let entry = self.global_group1.filters.by_table.get(&table);
        entry.is_some_and(|e| {
            e.by_view()
                && match r.temporary {
                    true => !e.taken_back(),
                    false => e.signature != group1_signature(&r),
                }
        })
    }

    /// Which change [`Self::set_global_group_filter`] makes, or the refusal of a shape no test measured.
    fn group1_set(&self, rec: &Rec, table: u32, method: RecordOp, args: &[Value]) -> Result<Group1Set, Signal> {
        if self.writes_over_views(rec, table)
            && let Some(Value::Integer(p)) = args.first()
            && let Ok(field) = usize::try_from(*p)
        {
            return Ok(Group1Set::Field(field));
        }
        let entry = self.global_group1.filters.read(table);
        let in_export = self.global_group1.filters.export_runs(table);
        if let Some(e) = entry.filter(|e| e.taken_back() && !(in_export && e.cleared_by_another)) {
            self.drop_old_group1_for_call(rec, e, Group1Op::Record(method))?;
        }
        let (temporary, own) = {
            let r = rec.borrow();
            (r.temporary, group1_signature(&r))
        };
        let set_range = method == RecordOp::SetRange;
        if temporary {
            // The exact temporary Record path of AtSignAloneMethods.al:507: its `<>@` setter and two stored Code/Text
            // clears. No other temporary shape enters this path.
            let entry_empty = match entry {
                None => true,
                Some(e) => e.signature.is_empty() || e.by_view(),
            };
            if entry_empty && own.is_empty() && self.not_at_sign_set(rec, method, args) {
                return Ok(Group1Set::TemporaryNotAtSet);
            }
            if let Some(e) = entry.filter(|e| e.temporary_not_at_clears.is_some()) {
                if self.temporary_not_at_clear(rec, method, args, e) {
                    return Ok(Group1Set::TemporaryNotAtClear);
                }
                return temporary_refusal(method);
            }
        }
        let starts_set = || !temporary || set_range && self.integer_value(rec, args);
        let pinned = match entry {
            None => starts_set(),
            Some(e) if own == e.signature && own.is_empty() => starts_set(),
            Some(e) if own == e.signature => {
                if !temporary || set_range && args.len() == 1 {
                    return Ok(Group1Set::Setter);
                }
                false
            }
            Some(e) => {
                let field = match args {
                    [Value::Integer(p)] if set_range => usize::try_from(*p).ok(),
                    _ => None,
                };
                let filtered = e.filters.first().map(|f| f.field);
                if !temporary && own.is_empty() && self.entry_pinned(rec, e) && field.is_some() && field == filtered {
                    return Ok(Group1Set::ClearByAnother);
                }
                false
            }
        };
        if pinned {
            return Ok(Group1Set::Setter);
        }
        let measured = match in_export {
            true => None,
            false => (self.field_set_measured(rec, method, args, entry))
                .or_else(|| self.field_set_by_any(rec, method, args, entry)),
        };
        match measured {
            Some(field) => Ok(Group1Set::Field(field)),
            None if temporary => temporary_refusal(method),
            None => self.group1_refusal(entry.is_some_and(|e| e.signature.is_empty()), Group1Op::Record(method)),
        }
    }

    /// SetRange(Field, Value) of one Integer value on an Integer field: the form a temporary record set in group 1
    /// (corpus:"REC FG1 Other Variable"/Group1_OnTemporaryRecord_OtherVariables, SetRange(Tag, 1)).
    fn integer_value(&self, rec: &Rec, args: &[Value]) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        matches!(args, [Value::Integer(p), Value::Integer(_)]
            if usize::try_from(*p).ok().and_then(|p| t.fields.get(p)).is_some_and(|f| f.ty == RtType::Integer))
    }

    /// A Record call to SetFilter(Field, '<>@') on a stored Code or Text field: the set of the temporary-record sequence
    /// AtSignAloneMethods.al:507. A FieldRef or RecordRef call and a FlowField are not that set.
    fn not_at_sign_set(&self, rec: &Rec, method: RecordOp, args: &[Value]) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        rec.borrow().temporary
            && self.is_al_record_call(method, rec)
            && method == RecordOp::SetFilter
            && matches!(args, [Value::Integer(p), v]
                if al_builtins::native::text_of(v).as_deref() == Some("<>@")
                    && usize::try_from(*p).ok().and_then(|p| t.fields.get(p))
                        .is_some_and(|f| f.stored && matches!(f.ty, RtType::Code(_) | RtType::Text(_))))
    }

    /// One of the two temporary Record SetRange(Field) calls in AtSignAloneMethods.al:507 `ClearKinds`, on a stored Code or
    /// Text field and by the Record that set `<>@`. The first may clear the entry or leave the other filter; the second leaves
    /// group 1 empty. A clear has no assumption mark: the set already marked the sequence.
    fn temporary_not_at_clear(&self, rec: &Rec, method: RecordOp, args: &[Value], entry: &Entry) -> bool {
        let field = match args {
            [Value::Integer(p)] if method == RecordOp::SetRange => usize::try_from(*p).ok(),
            _ => None,
        };
        let Some(field) = field else {
            return false;
        };
        let Ok(t) = self.table(rec) else {
            return false;
        };
        self.is_al_record_call(method, rec)
            && entry
                .temporary_not_at_clears
                .as_ref()
                .is_some_and(|(owner, _)| std::ptr::eq(owner.as_ptr(), Rc::as_ptr(rec)))
            && t.fields
                .get(field)
                .is_some_and(|f| f.stored && matches!(f.ty, RtType::Code(_) | RtType::Text(_)))
    }

    /// The one nonempty group-1 entry a temporary Record set for `<>@` (AtSignAloneMethods.al:507), not an entry copied
    /// from a database record or set through a reference.
    fn temporary_not_at_entry(&self, rec: &Rec, entry: &Entry) -> bool {
        if entry.setter != Some(VarKind::TemporaryRecord)
            || entry.filters.is_empty()
            || !entry
                .temporary_not_at_clears
                .as_ref()
                .is_some_and(|(owner, _)| std::ptr::eq(owner.as_ptr(), Rc::as_ptr(rec)))
        {
            return false;
        }
        let Ok(t) = self.table(rec) else {
            return false;
        };
        matches!(
            &entry.filters[..],
            [f] if t.fields.get(f.field).is_some_and(|field|
                field.stored && matches!(field.ty, RtType::Code(_) | RtType::Text(_))
            ) && matches!(
                f.expr,
                FilterExpr::AtSignAlone(true) | FilterExpr::AtSignAloneCode(true)
            )
        )
    }

    /// The entry form corpus:"REC FG1 Other Variable" measured: one filter, SetRange of one Integer value on an Integer field
    /// outside the primary key ([`one_integer_outside_key`]).
    fn entry_pinned(&self, rec: &Rec, e: &Entry) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        matches!(&e.filters[..], [f] if one_integer_outside_key(&t, f))
    }

    /// A shared write runs no code: no event subscriber of the table, and its global trigger known to be off (the tables of
    /// corpus:"REC FG1 Other Variable" have no subscriber, corpus:"REC FG1 Other Variable"/Group1_OtherVariable_CountGetDeleteAll, corpus:"REC FG1 Other Variable"/Group1_SetterOutOfScope_ReadsAndWrites; RunTrigger is not passed, [`measured_read`]).
    fn shared_write_runs_no_code(&self, rec: &Rec, op: Group1Op) -> bool {
        let global = match op {
            Group1Op::Record(RecordOp::DeleteAll) => GlobalOp::Delete,
            Group1Op::Record(RecordOp::Insert) => GlobalOp::Insert,
            Group1Op::Record(RecordOp::Modify | RecordOp::ModifyAll) => GlobalOp::Modify,
            _ => return true,
        };
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let subscribed = self.engine.events.any_subscriber_of(t.object as usize);
        !subscribed && self.global_known_off(&t, global)
    }

    /// What `rec`, of table `table`, reads for the call `op` while group 1 of the table holds an entry. A record that holds
    /// the entry's filters (the setter, or a copy of it such as the record of Page.Run(Page, Rec), P145PageRunView.al:232-235)
    /// reads its own, on a database table; on a temporary one Count is measured (corpus:"REC FG1 Other Variable"/Group1_OnTemporaryRecord_OtherVariables), and FindSet for
    /// `<>@` alone (AtSignAloneMethods.al:507). A
    /// record that holds no group 1 filter reads the entry's filters as well for the calls [`measured_read`] lists, with the
    /// view every measured reader had ([`reader_view_measured`]), a Next only inside the reader's FindSet loop, a write only
    /// when it runs no code ([`Self::shared_write_runs_no_code`]), and the entry in the measured form
    /// ([`Self::entry_pinned`]). After a record that held none took the filter back,
    /// a record with no group 1 filter reads its own (:762-763, :797); one that still holds some loses them
    /// ([`drop_old_group1`]). [`Self::forms_read`] serves the other entry forms and calls. Every other shape is refused.
    pub(crate) fn group1_use(&self, rec: &Rec, table: u32, op: Group1Op, args: &[Value]) -> Result<Group1Use, Signal> {
        self.worker_call_measured(rec, table, op, args)?;
        if !op.is_filter_group() {
            self.global_group1.note_worker_session(table);
        }
        if op.is_filter_group() {
            return Ok(Group1Use::Own);
        }
        let Some(entry) = self.global_group1.filters.read(table) else {
            return Ok(Group1Use::Own);
        };
        if matches!(
            op,
            Group1Op::Record(RecordOp::Truncate) | Group1Op::RecordRef("Truncate")
        ) {
            self.truncate_refused(rec, entry)?;
        }
        self.mark_merged_set(rec, entry, op);
        if entry.by_view() {
            return Ok(self.view_set_use(rec, (table, entry), op, args));
        }
        if entry.by_rule {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneFilterFormsOtherVariable);
        }
        let (temporary, own, group, view_measured) = {
            let r = rec.borrow();
            (
                r.temporary,
                group1_signature(&r),
                r.filter_group,
                reader_view_measured(&r),
            )
        };
        let taken_back = entry.signature.is_empty();
        // The one measured temporary Record owns Count and FindSet while its `<>@` entry is alive. A copy or any
        // other temporary read of that entry refuses instead of entering main's wider rules.
        if temporary && entry.temporary_not_at_clears.is_some() {
            let own_measured_read = own == entry.signature
                && self.temporary_not_at_entry(rec, entry)
                && matches!(op, Group1Op::Record(RecordOp::Count | RecordOp::FindSet));
            if own_measured_read {
                return Ok(Group1Use::Own);
            }
            return self.group1_refusal(taken_back, op);
        }
        if taken_back && own.is_empty() {
            return Ok(Group1Use::Own);
        }
        // A temporary record outside the measured `<>@` entry keeps main's Count-only own-read path
        // (corpus:"REC FG1 Other Variable"/Group1_OnTemporaryRecord_OtherVariables).
        let own_read = !temporary || matches!(op, Group1Op::Record(RecordOp::Count));
        if !taken_back && own == entry.signature && own_read {
            return Ok(Group1Use::Own);
        }
        let reader = VarKind::of(matches!(op, Group1Op::Record(_)), temporary);
        let step = match op {
            Group1Op::Record(RecordOp::FindSet) => LoopStep::FindSet,
            // A reader in group 1 also steps on from FindFirst (assumption `group-one-filter-forms-other-variable`).
            Group1Op::Record(RecordOp::FindFirst) if group == 1 => LoopStep::FindSet,
            Group1Op::Record(RecordOp::Next) => LoopStep::Next,
            _ => LoopStep::Other,
        };
        let in_loop = || (entry.find_set_readers.iter()).any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(rec)));
        let shared = !taken_back
            && view_measured
            && (entry.setter.zip(reader)).is_some_and(|(s, r)| measured_read(s, r, op, group, args.len()))
            && (step != LoopStep::Next || in_loop())
            && rr_probe_args_measured(op, args)
            && rr_probe_state_measured(op, &rec.borrow())
            && self.entry_pinned(rec, entry)
            && self.shared_write_runs_no_code(rec, op);
        if !taken_back
            && own.is_empty()
            && let Some(use_) = self.key_entry_use(rec, entry, op, args)
        {
            return Ok(use_);
        }
        // The filter forms and calls of corpus PR 2446 (merged, not in the pinned corpus yet).
        // A variable that holds an old group 1 filter reads the table's set, also one with no filter left.
        let forms =
            !shared && !taken_back && (step != LoopStep::Next || in_loop()) && self.forms_read(rec, entry, op, args);
        if shared || forms {
            if forms {
                self.serve_refused_call(op)?;
            } else if matches!(op, Group1Op::RecordRef(m) if rr_probe_call(m, args.len())) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RecordRefMetadataGlobalFilter);
            }
            return Ok(Group1Use::Shared {
                table,
                filters: entry.filters.clone(),
                step,
                asks: Self::write_trigger(op),
            });
        }
        // The calls above that already run stay clean. FieldNo, TableName, TableCaption, FieldName and FieldCaption read the
        // table's definition only: in every cell of corpus PR 2363 their answers were the same on the setter, the reader and a
        // fresh variable, in every group, whatever the setter, the reader's state or the take-back (FieldNoGlobalFilterMatrix*.al).
        if matches!(op, Group1Op::Record(m) if is_definition_read(m)) && self.entry_definition_read_measured(rec, entry)
        {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::TableDefinitionIgnoresGlobalFilterGroupOne,
            );
            return Ok(Group1Use::Own);
        }
        if taken_back {
            self.drop_old_group1_for_call(rec, entry, op)?;
            return Ok(Group1Use::Own);
        }
        self.every_call(rec, (table, entry), op, args, step)
    }

    /// The filters the cells of corpus PRs 2363 and 2378 measured (`FieldNoGlobalFilterMatrix*.al` and the keys file
    /// `FieldNoGlobalFilterMatrixKeys.al`): every filter of the entry is on a field of a measured type (Integer, BigInteger,
    /// Decimal, Date, Time, DateTime, Boolean, Option, Enum, Text, Code or Guid), in the primary key or outside it, an
    /// extension field included. The read takes the table's definition: no number of extensions (of one app or several),
    /// key fields or filtered fields changed an answer, and no trigger or subscriber of the table or of its extensions ran,
    /// so none is counted here. The cells have no filter on another type (Duration, Byte, Char, DateFormula): those keep
    /// the refusal.
    fn entry_definition_read_measured(&self, rec: &Rec, e: &Entry) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        e.filters.iter().all(|f| {
            t.fields.get(f.field).is_some_and(|d| {
                matches!(
                    d.ty,
                    RtType::Integer
                        | RtType::BigInteger
                        | RtType::Decimal
                        | RtType::Date
                        | RtType::Time
                        | RtType::DateTime
                        | RtType::Boolean
                        | RtType::Option(_)
                        | RtType::Enum(_)
                        | RtType::Text(_)
                        | RtType::Code(_)
                        | RtType::Guid
                )
            })
        })
    }

    fn group1_refusal<T>(&self, taken_back: bool, op: Group1Op) -> Result<T, Signal> {
        let what = op.name();
        if taken_back {
            return unsupported(format!(
                "{what} on a record that holds filters in filter group 1 (the global group) after another record took \
                 the global group's filter back (not pinned)"
            ));
        }
        unsupported(format!(
            "{what} on a record of a table with a filter in filter group 1 (the global group) that another record set: BC \
             applies it to every record of the table for the session, the runtime does not"
        ))
    }

    /// Runs `f` with `use_` applied to `rec`: the entry's group 1 filters of a [`Group1Use::Shared`] are on the record
    /// only for the call, in place of any it holds. The reader stays in its FindSet loop while FindSet
    /// and Next find a row ([`Entry::find_set_readers`]). `write`: what `f` writes to group 1 ([`Self::group1_write`]).
    pub(crate) fn with_group1(
        &mut self,
        rec: &Rec,
        use_: Group1Use,
        write: Option<Group1Write>,
        f: impl FnOnce(&mut Self) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let f = |s: &mut Self| {
            let r = f(s)?;
            if let Some(w) = write {
                s.group1_written(w)?;
            }
            Ok(r)
        };
        let Group1Use::Shared {
            table,
            filters,
            step,
            asks,
        } = use_
        else {
            return f(self);
        };
        // An old group 1 filter of the record is never read again: the table's set replaces it.
        rec.borrow_mut().filters.retain(|f| f.group != 1);
        rec.borrow_mut().filters.extend(filters);
        let sharing = std::mem::replace(&mut self.global_group1.sharing, true);
        let r = f(self);
        self.global_group1.sharing = sharing;
        rec.borrow_mut().filters.retain(|f| f.group != 1);
        if let Some((op, found_rows)) = asks
            && let Ok(t) = self.table(rec)
            && self.global_asked_on(&t, op)
        {
            if found_rows {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneSetEveryCall);
                return r;
            }
            return unsupported(format!(
                "a write on {}, whose filter group 1 (the global group) another record filters, with its global database \
                 trigger on (not pinned)",
                t.name
            ));
        }
        let found = match (step, &r) {
            (LoopStep::FindSet, Ok(Value::Boolean(true))) => true,
            (LoopStep::Next, Ok(Value::Integer(n))) => *n != 0,
            _ => false,
        };
        if let Some(e) = self.global_group1.filters.by_table.get_mut(&table) {
            let here = Rc::as_ptr(rec);
            e.find_set_readers
                .retain(|w| w.strong_count() > 0 && !std::ptr::eq(w.as_ptr(), here));
            if found {
                e.find_set_readers.push(Rc::downgrade(rec));
            }
        }
        r
    }
}
