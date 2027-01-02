//! The install baseline (ADR-013 decision 5, ADR-004): the data a session holds after the
//! dependency apps' install codeunits and `Company-Initialize` ran, captured once and put back
//! at the start of every test codeunit. Only data is part of it: the rows (a persistent map, so
//! the capture is a clone of a root pointer), the counters that must not repeat (system ids,
//! row versions, AutoIncrement), isolated storage and number sequences. Execution state
//! (single-instance codeunits, bindings, handlers) starts fresh, as in a new BC session.
//!
//! The install baseline (ADR-013 decision 5, ADR-004), with the install routines that could not run
//! (`SkippedInstall`: `tables`, `assumed`, `why`). Entry points: `Baseline`, `SkippedInstall`.

use crate::Session;
use crate::storage_kind::{StorageKind, StorageKinds};
use al_builtins::assumptions::Assumption;

mod shared;
pub use shared::{NotShared, SharedBaseline};

/// Number sequences (company, name) with the assumption a later codeunit's calls on them pass.
pub(crate) type LaterCodeunitMarks = std::collections::BTreeSet<((String, String), Assumption)>;

/// What a session keeps of the baseline run; see the module comment.
#[derive(Clone)]
pub struct Baseline {
    store: al_data::memory::MemStore,
    next_guid: u64,
    next_row_version: i64,
    committed_row_version: i64,
    autoinc: crate::autoinc::Counters,
    pub(crate) isolated_storage: std::collections::HashMap<(String, String), (String, bool, bool)>,
    sequences: std::collections::HashMap<(String, String), crate::sessionops::Sequence>,
    last_stamp: i64,
    /// The workspace app's own install codeunits ran once, before this capture (the runner does it once per run, as
    /// publishing an app does, not once per test codeunit): those that could not run.
    /// `None`: they did not run here; each test codeunit's session runs them, or starts from what one run of them in a
    /// session of its own left (al-testrun `install_once.rs`, `Session::install_left`).
    pub workspace_installs: Option<Vec<SkippedInstall>>,
    /// The company data codeunit (Microsoft's DemoTool) built the company to its end before this capture: its setup rows
    /// (General Ledger Setup) are the ones BC's own build writes.
    pub company_built: bool,
    /// The tables the install code left rows in, when that is not every table that holds rows: a baseline a test
    /// codeunit's OnRun added to (al-testrun run.rs, runner 130450) keeps the set of the baseline it started from. A
    /// company BC creates holds the install rows, not those. Not part of the bytes: such a baseline stays on its thread.
    pub install_rows: Option<std::collections::BTreeSet<u32>>,
    /// (company, table, why): per-company tables whose rows in a company other than the session company are not known,
    /// because install code stopped there (ADR-046 decision 6, `--companies`). Sorted.
    pub company_unknown: Vec<(String, u32, String)>,
    /// The companies `Database.CopyCompany` made from the session company (`Session::full_copies`). Sorted.
    pub full_copies: Vec<String>,
    /// The rows whose SystemRowVersion is the Insert's, not BC's (`Session::restamped_rows`).
    restamped_rows: Vec<crate::state::RestampedRows>,
    /// The rows that were sent in one insert batch with a later row (`TxState::followed`).
    followed: std::sync::Arc<crate::records::RestoredBatches>,
    /// The logins whose writes the data holds ([`crate::HeldLogins`]: `Session::hold_login`, `Session::hold_runner_login`).
    /// Not part of the bytes; a frozen copy keeps them.
    pub held_logins: crate::HeldLogins,
    /// The data is what a test codeunit left: captured in a session that entered one (`Session::in_test_codeunit`) or
    /// that started from such data. Not part of the bytes (no such baseline goes through them); a frozen copy keeps it.
    pub codeunit_left: bool,
    /// A known wrong value a test codeunit got, which the rows may hold (`Session::known_wrong_read`): a session that starts
    /// from them remembers it. Not part of the bytes (no such baseline goes through them); a frozen copy keeps it.
    pub wrong_read: Option<&'static str>,
    /// The number sequences whose state the later codeunits get from an assumption, with that assumption: a later
    /// codeunit's call on one passes `assume` ([`Session::carry_numbers_taken`] for `later-codeunit-sequences`, a Delete
    /// an asserterror kept under Disabled isolation for `disabled-delete-outlives-asserterror`). Not part of the bytes; a
    /// frozen copy keeps it.
    pub later_codeunit_sequences: LaterCodeunitMarks,
    /// The sequences a test method of an earlier codeunit under RequiredTestIsolation = Disabled inserted and committed
    /// (al-testrun `numbers_taken.rs` `disabled_unpinned`): every NumberSequence call on one in a session started from this
    /// baseline passes through assumption `disabled-test-sequence-next-codeunit` (`Session::check_unmeasured_sequence`).
    /// Compared by the loose name (`storage_checkpoint::loose`): a capture hands the names on in that form.
    /// Not part of the bytes (no such baseline goes through them); a frozen copy keeps it.
    pub sequences_from_tests: std::collections::BTreeSet<(String, String)>,
    /// The isolated storage slots tests of an earlier codeunit under Disabled isolation set
    /// (al-testrun `numbers_taken.rs` `disabled_unpinned`): every call that names one is flagged.
    pub isolated_from_disabled: std::collections::BTreeSet<(String, String)>,
    /// The application areas the login of an earlier codeunit under Disabled isolation set (`login_areas.rs`): the later
    /// such codeunits keep them. Not part of the bytes (no such baseline goes through them); a frozen copy keeps it.
    login_areas: Option<crate::login_areas::LoginAreas>,
    /// Table object -> the marks of the assumed tables (`ir::Program::assumed_objects`) used by the code that wrote it
    /// (`crate::tables::RowMarks`): a test that touches the table carries them.
    marked_tables: crate::tables::RowMarks,
    /// Install code whose rows these are read rows without the group 1 set of their table (fact B of
    /// `group1_sessions/main_rows.rs`, not of a test codeunit): a session that starts from the baseline takes the fact over.
    group1_kept_rows: bool,
    /// Names what the baseline holds: baselines with the same origin hold the same data. Each baseline made gets a
    /// number of its own; [`Baseline::with_origin`] gives a copy read from another's bytes that one's.
    origin: u64,
}

/// Install code that could not run, as al-testrun's install step records it (`runtime/blocked.rs` judges the readers).
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct SkippedInstall {
    /// The tables whose rows it leaves unknown: code that reads or writes one is not run.
    pub tables: std::collections::BTreeSet<u32>,
    /// The tables only the subscribers of table events its reads cannot raise add to `tables`, left out on an
    /// assumption (al-testrun `runtime/table_reads.rs`): a reader the runner lets run marks it.
    pub assumed: std::collections::BTreeSet<u32>,
    /// Why it could not run.
    pub why: String,
}

impl SkippedInstall {
    /// Install code that leaves `tables` unknown for reason `why`, with nothing left out on an assumption.
    pub fn new(tables: std::collections::BTreeSet<u32>, why: String) -> SkippedInstall {
        SkippedInstall {
            tables,
            assumed: Default::default(),
            why,
        }
    }
}

static NEXT_ORIGIN: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(1);

/// An origin no other baseline of the process has.
fn new_origin() -> u64 {
    NEXT_ORIGIN.fetch_add(1, std::sync::atomic::Ordering::Relaxed)
}

/// The first bytes of a snapshot: what it is and which layout it has. A change of the layout changes the last digit.
/// Layout 17: the rows of a table are in the key order that places `Ø`, `ß` and `Á` before `À` (al-runner issue 12244).
/// Layout 16: whether rows were read without the group 1 set of their table (`Baseline::group1_kept_rows`), at the end.
/// Layout 15: the marks of the assumed tables on the tables they wrote.
/// Layout 14: a restamped row carries whether its Insert was sent alone and the row version after its commit; before it,
/// layout 13 added the rows sent in one insert batch with a later row (al-runner issue 10598).
const MAGIC: &[u8; 8] = b"ALBASE\0\x11";

/// The order of a table's keys (`al_data::memory::PkStorage`): the count of its key fields (0 for text order), then one
/// byte per field.
fn put_pk_storage(out: &mut Vec<u8>, storage: &al_data::memory::PkStorage) {
    let fields = storage.as_deref().unwrap_or_default();
    out.push(fields.len() as u8);
    out.extend(fields.iter().map(|&s| al_data::code_storage::storage_byte(s)));
}

/// The order [`put_pk_storage`] wrote; `None` for bytes it did not write.
fn read_pk_storage(r: &mut al_builtins::value_codec::Reader<'_>) -> Option<al_data::memory::PkStorage> {
    let n = r.u8()?;
    if n == 0 {
        return Some(None);
    }
    let fields = (0..n)
        .map(|_| al_data::code_storage::storage_from_byte(r.u8()?))
        .collect::<Option<std::sync::Arc<[_]>>>()?;
    Some(Some(fields))
}

impl Baseline {
    /// The baseline as bytes, to keep on disk or to hand to another thread (a `Baseline` holds `Rc`s and cannot go
    /// there itself). `None` when it cannot be written: a row holds something that is not a plain value. Over test
    /// data the bytes hold the tables the install code wrote to (see [`Baseline::backed_by`]). The same baseline always gives the same bytes.
    pub fn to_bytes(&self) -> Option<Vec<u8>> {
        use al_builtins::value_codec::*;
        let mut out = MAGIC.to_vec();
        let tables = self.store.export_committed()?;
        put_u32(&mut out, tables.len() as u32);
        for t in &tables {
            put_str(&mut out, &t.company);
            put_u32(&mut out, t.object);
            put_pk_storage(&mut out, &t.pk_storage);
            put_u32(&mut out, t.rows.len() as u32);
            for (key, row) in &t.rows {
                if !encode_row(key, &mut out) || !encode_row(row, &mut out) {
                    return None;
                }
            }
        }
        let emptied = self.store.committed_emptied();
        put_u32(&mut out, emptied.len() as u32);
        for (company, object) in &emptied {
            put_str(&mut out, company);
            put_u32(&mut out, *object);
        }
        let deleted = self.store.committed_deleted_companies();
        put_u32(&mut out, deleted.len() as u32);
        for company in &deleted {
            put_str(&mut out, company);
        }
        let written = self.store.committed_written_tables();
        put_u32(&mut out, written.len() as u32);
        for object in &written {
            put_u32(&mut out, *object);
        }
        put_u64(&mut out, self.next_guid);
        put_i64(&mut out, self.next_row_version);
        put_i64(&mut out, self.committed_row_version);
        put_i64(&mut out, self.last_stamp);
        fn sorted<K: Ord + Clone, V: Clone>(m: &std::collections::HashMap<K, V>) -> Vec<(K, V)> {
            let mut v: Vec<(K, V)> = m.iter().map(|(k, v)| (k.clone(), v.clone())).collect();
            v.sort_by(|a, b| a.0.cmp(&b.0));
            v
        }
        let autoinc = sorted(&self.autoinc);
        put_u32(&mut out, autoinc.len() as u32);
        for ((company, table), counter) in autoinc {
            put_str(&mut out, &company);
            put_u32(&mut out, table);
            put_i64(&mut out, counter.last);
            put_i64(&mut out, counter.unrestarted.unwrap_or(counter.last));
        }
        let storage = sorted(&self.isolated_storage);
        put_u32(&mut out, storage.len() as u32);
        for ((company, key), (value, encrypted, secret)) in storage {
            put_str(&mut out, &company);
            put_str(&mut out, &key);
            put_str(&mut out, &value);
            // Bit 0: stored encrypted; bit 1: stored from a SecretText.
            put_u8(&mut out, encrypted as u8 | (secret as u8) << 1);
        }
        let sequences = sorted(&self.sequences);
        put_u32(&mut out, sequences.len() as u32);
        for ((company, name), q) in sequences {
            put_str(&mut out, &company);
            put_str(&mut out, &name);
            put_i64(&mut out, q.increment);
            put_i64(&mut out, q.seed);
            match q.last {
                Some(v) => {
                    put_u8(&mut out, 1);
                    put_i64(&mut out, v);
                }
                None => put_u8(&mut out, 0),
            }
        }
        match &self.workspace_installs {
            None => put_u8(&mut out, 0),
            Some(list) => {
                put_u8(&mut out, 1);
                put_u32(&mut out, list.len() as u32);
                for skipped in list {
                    for set in [&skipped.tables, &skipped.assumed] {
                        put_u32(&mut out, set.len() as u32);
                        for t in set {
                            put_u32(&mut out, *t);
                        }
                    }
                    put_str(&mut out, &skipped.why);
                }
            }
        }
        put_u8(&mut out, self.company_built as u8);
        put_u32(&mut out, self.company_unknown.len() as u32);
        for (company, table, why) in &self.company_unknown {
            put_str(&mut out, company);
            put_u32(&mut out, *table);
            put_str(&mut out, why);
        }
        put_u32(&mut out, self.full_copies.len() as u32);
        for company in &self.full_copies {
            put_str(&mut out, company);
        }
        put_u32(&mut out, self.restamped_rows.len() as u32);
        for r in &self.restamped_rows {
            put_u32(&mut out, r.table);
            put_i64(&mut out, r.from);
            put_i64(&mut out, r.to);
            out.push(u8::from(r.insert_value_read));
            out.push(u8::from(r.alone));
            put_i64(&mut out, r.committed_at);
        }
        put_u32(&mut out, self.followed.len() as u32);
        for ((table, company), batches) in self.followed.iter() {
            put_u32(&mut out, *table);
            put_u8(&mut out, company.is_some() as u8);
            put_str(&mut out, company.as_deref().unwrap_or_default());
            put_u32(&mut out, batches.len() as u32);
            for (first, last) in batches {
                put_i64(&mut out, *first);
                put_i64(&mut out, *last);
            }
        }
        put_u32(&mut out, self.marked_tables.len() as u32);
        for (table, marks) in &self.marked_tables {
            put_u32(&mut out, *table);
            // By id: the bit of an assumption is its place in the registry of one build.
            let marks = al_builtins::assumptions::listed(*marks);
            put_u32(&mut out, marks.len() as u32);
            for a in marks {
                put_str(&mut out, a.info().id);
            }
        }
        out.push(u8::from(self.group1_kept_rows));
        Some(out)
    }

    /// The baseline [`Baseline::to_bytes`] wrote; `None` for anything else (other layout, cut short, bytes left over).
    pub fn from_bytes(bytes: &[u8]) -> Option<Baseline> {
        use al_builtins::value_codec::*;
        let mut r = Reader::new(bytes.strip_prefix(&MAGIC[..])?);
        let n_tables = r.u32()? as usize;
        let mut tables = Vec::with_capacity(n_tables.min(4096));
        for _ in 0..n_tables {
            let company = r.str()?;
            let object = r.u32()?;
            let pk_storage = read_pk_storage(&mut r)?;
            let n_rows = r.u32()? as usize;
            let mut rows = Vec::with_capacity(n_rows.min(1 << 16));
            for _ in 0..n_rows {
                let key = decode_row(&mut r)?;
                let row = decode_row(&mut r)?;
                rows.push((key, row));
            }
            tables.push(al_data::memory::ExportedTable {
                company,
                object,
                pk_storage,
                rows,
            });
        }
        let mut emptied = Vec::new();
        for _ in 0..r.u32()? {
            let company = r.str()?;
            emptied.push((company, r.u32()?));
        }
        let mut deleted = Vec::new();
        for _ in 0..r.u32()? {
            deleted.push(r.str()?);
        }
        let written = (0..r.u32()?).map(|_| r.u32()).collect::<Option<Vec<u32>>>()?;
        let next_guid = r.u64()?;
        let next_row_version = r.i64()?;
        let committed_row_version = r.i64()?;
        let last_stamp = r.i64()?;
        let mut autoinc = std::collections::HashMap::new();
        for _ in 0..r.u32()? {
            let company = r.str()?;
            let table = r.u32()?;
            autoinc.insert((company, table), crate::autoinc::Counter::new(r.i64()?, r.i64()?));
        }
        let mut isolated_storage = std::collections::HashMap::new();
        for _ in 0..r.u32()? {
            let company = r.str()?;
            let key = r.str()?;
            let value = r.str()?;
            let flags = r.u8()?;
            isolated_storage.insert((company, key), (value, flags & 1 != 0, flags & 2 != 0));
        }
        let mut sequences = std::collections::HashMap::new();
        for _ in 0..r.u32()? {
            let company = r.str()?;
            let name = r.str()?;
            let increment = r.i64()?;
            let seed = r.i64()?;
            let last = match r.u8()? {
                0 => None,
                _ => Some(r.i64()?),
            };
            sequences.insert((company, name), crate::sessionops::Sequence { increment, seed, last });
        }
        let workspace_installs = match r.u8()? {
            0 => None,
            _ => {
                let mut list = Vec::new();
                let set = |r: &mut Reader<'_>| -> Option<std::collections::BTreeSet<u32>> {
                    (0..r.u32()?).map(|_| r.u32()).collect()
                };
                for _ in 0..r.u32()? {
                    let tables = set(&mut r)?;
                    let assumed = set(&mut r)?;
                    list.push(SkippedInstall {
                        tables,
                        assumed,
                        why: r.str()?,
                    });
                }
                Some(list)
            }
        };
        let company_built = r.u8()? != 0;
        let mut company_unknown = Vec::new();
        for _ in 0..r.u32()? {
            let company = r.str()?;
            let table = r.u32()?;
            company_unknown.push((company, table, r.str()?));
        }
        let mut full_copies = Vec::new();
        for _ in 0..r.u32()? {
            full_copies.push(r.str()?);
        }
        let mut restamped_rows = Vec::new();
        for _ in 0..r.u32()? {
            let table = r.u32()?;
            let from = r.i64()?;
            let to = r.i64()?;
            restamped_rows.push(crate::state::RestampedRows {
                table,
                from,
                to,
                insert_value_read: r.u8()? == 1,
                alone: r.u8()? == 1,
                committed_at: r.i64()?,
            });
        }
        let mut followed = crate::records::RestoredBatches::new();
        for _ in 0..r.u32()? {
            let table = r.u32()?;
            let other = r.u8()? == 1;
            let name = r.str()?;
            let company = other.then_some(name);
            let batches = (0..r.u32()?)
                .map(|_| Some((r.i64()?, r.i64()?)))
                .collect::<Option<Vec<_>>>()?;
            followed.push(((table, company), batches));
        }
        let mut marked_tables = crate::tables::RowMarks::new();
        for _ in 0..r.u32()? {
            let table = r.u32()?;
            let mut marks = al_builtins::assumptions::HitBits::EMPTY;
            for _ in 0..r.u32()? {
                marks = marks.with(al_builtins::assumptions::by_id(&r.str()?)?);
            }
            marked_tables.insert(table, marks);
        }
        let group1_kept_rows = r.u8()? == 1;
        if !r.is_empty() {
            return None;
        }
        Some(Baseline {
            store: al_data::memory::MemStore::from_exported(tables, &emptied, &deleted).with_written(&written),
            next_guid,
            next_row_version,
            committed_row_version,
            autoinc,
            isolated_storage,
            sequences,
            last_stamp,
            workspace_installs,
            company_built,
            // Not part of the bytes (see the field).
            held_logins: Default::default(),
            codeunit_left: false,
            wrong_read: None,
            later_codeunit_sequences: Default::default(),
            sequences_from_tests: Default::default(),
            isolated_from_disabled: Default::default(),
            login_areas: None,
            company_unknown,
            full_copies,
            restamped_rows,
            followed: followed.into(),
            marked_tables,
            group1_kept_rows,
            install_rows: None,
            origin: new_origin(),
        })
    }

    /// This baseline over the test data of `engine`, for a baseline read from bytes: the bytes hold the tables the
    /// install code wrote to, and every other table reads the restored database through the engine, as it did
    /// in the run that made them. An engine without test data leaves the baseline as it is.
    pub fn backed_by(mut self, engine: &std::sync::Arc<crate::Engine>) -> Baseline {
        if let Some(td) = &engine.test_data {
            self.store = self
                .store
                .with_backing(std::rc::Rc::new(crate::testdata::TestBacking::new(engine, td.clone())));
        }
        self
    }

    /// How many rows the baseline holds, over every table and company.
    pub fn rows(&self) -> usize {
        self.store.committed_row_count()
    }

    /// The number that names what the baseline holds ([`Session::baseline_origin`]).
    pub fn origin(&self) -> u64 {
        self.origin
    }

    /// This baseline, read from the bytes of the baseline with origin `origin` ([`Baseline::to_bytes`]), as holding
    /// what that one holds: the two share the origin.
    pub fn with_origin(mut self, origin: u64) -> Baseline {
        self.origin = origin;
        self
    }

    /// Whether a sequence `start` holds is marked for the later codeunits here and not in `start`
    /// (`later_codeunit_sequences`): a later codeunit must then start from this baseline. A mark on a sequence a test made
    /// does not count: the codeunit's rollback drops that sequence.
    pub fn marks_more_than(&self, start: &Baseline) -> bool {
        (self
            .later_codeunit_sequences
            .difference(&start.later_codeunit_sequences))
        .any(|(k, _)| start.sequences.contains_key(k))
    }

    /// This baseline with the rows of `start` in place of its own (every table and company), and everything else as it
    /// is: the counters, isolated storage, number sequences and last stamp. It holds data of its own, so it gets an origin
    /// of its own.
    pub fn with_rows_of(&self, start: &Baseline) -> Baseline {
        let mut marked_tables = start.marked_tables.clone();
        al_data::memory::add_kept_marks(&mut marked_tables, &self.marked_tables);
        Baseline {
            store: start.store.clone(),
            marked_tables,
            origin: new_origin(),
            ..self.clone()
        }
    }

    /// Whether the rows of this baseline are those of `start` plus new rows in each table that differs (Inserts; a Modify, a
    /// Delete or a new table is `false`).
    pub fn only_adds_rows_to(&self, start: &Baseline) -> bool {
        self.store.only_rows_added_from(&start.store) == Some(true)
    }

    /// The table objects that hold a row in the baseline.
    pub fn nonempty_tables(&self) -> std::collections::BTreeSet<u32> {
        self.store.nonempty_tables()
    }
}

impl Session {
    /// Whether a restored company (test data, ADR-020) has rows for table `object` in the session
    /// company. Reading it loads the table.
    pub fn backs_rows(&self, object: u32) -> bool {
        // A company-independent table (DataPerCompany = false) is stored under no company.
        let own = self.engine.tables.get(object as usize).and_then(|t| t.as_ref());
        let company = if own.is_some_and(|t| !t.per_company) {
            ""
        } else {
            &*self.cx.company
        };
        self.store.backed_rows(company, object).is_some_and(|r| !r.is_empty())
    }

    /// Commits and captures the session's data. The Restarts and Deletes of number sequences so far are part of it:
    /// [`Session::carry_numbers_taken`] counts only those made after (a Restart in OnRun carries, SeqCarry.al R1/R2).
    pub fn capture_baseline(&mut self) -> Baseline {
        self.commit_transaction();
        self.sequences_changed.clear();
        self.access_notes.only_restarted.clear();
        Baseline {
            company_built: false,
            install_rows: None,
            ..self.data_now()
        }
    }

    /// The session's data as it is now, as a baseline: its store (an uncommitted change included) and counters, without a
    /// Commit, with the session's `company_built` and the tables its own baseline gave it (`install_rows`). The login
    /// image keeps it (al-vm `login_image`); [`Session::capture_baseline`] takes it after its Commit.
    pub(crate) fn data_now(&self) -> Baseline {
        Baseline {
            store: self.store.clone().detached(),
            next_guid: self.next_guid,
            next_row_version: self.next_row_version,
            committed_row_version: self.tx.committed_row_version,
            autoinc: self.autoinc.clone(),
            isolated_storage: self.isolated_storage.clone(),
            sequences: self.sequences.clone(),
            last_stamp: self.last_stamp,
            workspace_installs: None,
            company_built: self.company_built,
            held_logins: self.held_logins.clone(),
            codeunit_left: self.in_test_codeunit || self.codeunit_left,
            wrong_read: self.started_open.wrong_read.get(),
            later_codeunit_sequences: self.later_codeunit_sequences.clone(),
            sequences_from_tests: self.access_notes.from_tests.iter().cloned().collect(),
            isolated_from_disabled: self.access_notes.isolated_from_disabled.clone(),
            login_areas: self.login_areas.clone(),
            company_unknown: {
                let mut v: Vec<(String, u32, String)> = self
                    .company_unknown
                    .iter()
                    .map(|((c, t), why)| (c.clone(), *t, why.clone()))
                    .collect();
                v.sort();
                v
            },
            full_copies: self.full_copies.iter().cloned().collect(),
            restamped_rows: self.restamped_rows.clone(),
            followed: self.tx.followed.for_baseline(),
            marked_tables: self.marked_tables_now(),
            group1_kept_rows: self.global_group1.stored_kept_rows(self.in_test_codeunit),
            install_rows: Some(self.baseline_rows.clone()),
            origin: new_origin(),
        }
    }

    /// Marks the rows of per-company table `table` in company `company` (not the session company) as not known: install
    /// code that would have written them stopped there (ADR-046 decision 6). Every access to them there is refused.
    pub fn mark_company_unknown(&mut self, company: &str, table: u32, why: String) {
        self.company_unknown.entry((company.to_string(), table)).or_insert(why);
    }

    /// The companies the run declared, the session company first (ADR-046 decision 2, `--companies`); empty for the
    /// default of one company.
    pub fn companies(&self) -> &[String] {
        &self.companies
    }

    /// Chooses the company the session works in; the empty name is no company, as in
    /// `OnInstallAppPerDatabase`, where `CompanyName()` is empty and a per-company table cannot
    /// be accessed.
    pub fn set_company(&mut self, company: &str) -> String {
        let old = std::mem::replace(&mut self.cx.company, company.into()).to_string();
        if old != company {
            // The per-company part of an install asks for the setup again in each company
            // (corpus:"LT UG Install Tests"/TriggerSetup_AskedPerCompanyInInstall_NeverInPerDatabasePart "asked once for each company").
            self.events.global_setups.clear();
            self.events.failed_asks.clear();
        }
        old
    }

    /// The stores of the session (isolated storage, number sequences) that now differ from those of `start`: state a
    /// later session sees besides the tables, kept per kind ([`StorageKinds`]).
    pub fn storage_kinds_differ(&self, start: &Baseline) -> StorageKinds {
        self.storage_set_differ(start).kinds
    }

    /// What differs from `start` of the two stores ([`StorageKinds`]) and which sequences ([`SeqScope`]).
    pub fn storage_set_differ(&self, start: &Baseline) -> crate::StorageSet {
        let mut kinds = StorageKinds::NONE;
        if self.isolated_storage != start.isolated_storage {
            kinds = kinds.with(StorageKind::IsolatedStorage);
        }
        if self.sequences != start.sequences {
            kinds = kinds.with(StorageKind::Sequences);
        }
        crate::StorageSet::new(
            kinds,
            crate::SeqScope::Keys(self.sequence_keys_differ(start)),
            crate::storage_kind::iso_slots_differ(&start.isolated_storage, &self.isolated_storage),
        )
    }

    /// The sequences (company, name) that differ from those of `start`: added, removed or changed. A later session reads
    /// a sequence only through a call that names it, so the sequences outside this set hold what `start` holds.
    pub fn sequence_keys_differ(&self, start: &Baseline) -> std::collections::BTreeSet<(String, String)> {
        let changed = (self.sequences.iter()).filter(|(k, v)| start.sequences.get(*k) != Some(*v));
        let removed = (start.sequences.keys()).filter(|k| !self.sequences.contains_key(*k));
        changed.map(|(k, _)| k).chain(removed).cloned().collect()
    }

    /// Whether a session restored from a capture of this one now ([`Session::capture_baseline`]) would start exactly as one
    /// restored from `start`, the baseline this session was restored from ([`Session::restore_baseline`] reads nothing
    /// else): no table changed since that restore (the store is `start`'s), the counters, AutoIncrement values, isolated
    /// storage, number sequences, last stamp, unknown company tables, full copies and group 1 flagged tables are `start`'s, and `start` holds no
    /// built company (a capture does not keep that mark). The install rows a capture is given are those `start` gave
    /// (`Session::install_rows`), and its workspace installs are the caller's to compare. `Baseline::group1_kept_rows` is
    /// not asked: it says something of what the session stored, and here it stored nothing.
    pub fn holds_what_it_started_from(&self, start: &Baseline) -> bool {
        let unknown: std::collections::BTreeSet<(&str, u32, &str)> = self
            .company_unknown
            .iter()
            .map(|((c, t), why)| (c.as_str(), *t, why.as_str()))
            .collect();
        let start_unknown: std::collections::BTreeSet<(&str, u32, &str)> = start
            .company_unknown
            .iter()
            .map(|(c, t, why)| (c.as_str(), *t, why.as_str()))
            .collect();
        self.baseline_origin() == Some(start.origin)
            && self.next_guid == start.next_guid
            && self.next_row_version == start.next_row_version
            && self.tx.committed_row_version == start.committed_row_version
            && self.autoinc == start.autoinc
            && self.isolated_storage == start.isolated_storage
            && self.sequences == start.sequences
            && self.last_stamp == start.last_stamp
            && !start.company_built
            && unknown == start_unknown
            && self.full_copies.iter().eq(start.full_copies.iter())
            && self.restamped_rows == start.restamped_rows
    }

    /// Puts into `b` the numbers the session took since `b` from the sequences `b` holds. Under runner 130450 a test's
    /// `NumberSequence.Next` is not given back when the codeunit's writes are rolled back, while its new sequences and its
    /// isolated storage writes are (testlibraries test-framework/onrun-storage/Y35OnRunStorage.al:30-31, C302_B2_TestWritesStorage
    /// :447-457). A test's Restart of a sequence of `b` is rolled back too, with the numbers taken after it: the later
    /// codeunits see the sequence as it was just before the first Restart, the numbers taken before it included
    /// (codeunits/run-onrun/SeqCarry.al, corpus pin 9cf26907, every CI major and SaaS: Restart R1_Act :391-411, read by
    /// R2_Act :503-510; Delete D1_Act :123-132, read by D2_Act :206-211).
    ///
    /// `start` is the state before the codeunit's OnRun ran, and a sequence is one of three kinds by it:
    /// - **Own**: made by the OnRun trigger (not in `start`). The later codeunits see it as OnRun left it, whatever the
    ///   tests did to it: Next, Restart, Delete (assumption `later-codeunit-sequences`, cells N1-N3; the later codeunit
    ///   of corpus-pr2429:"NSQ Reader"/A_Current finds every cell sequence at Current 1). Nothing is carried.
    /// - **Older**: in `start` and untouched by OnRun. A Restart is seen as it was before the step. A step an asserterror
    ///   undid is gone and the numbers taken after it stay; one it kept is seen as it was before the step, a Delete too
    ///   (`Session::later_read_step_fate`, cells O1-O7). Any other Delete after numbers were taken is not measured.
    /// - **Changed by OnRun**: in `start`, with another state in `b`. Not measured with a Delete after numbers were taken.
    ///
    /// The own sequences this decides on unpinned cells (not `own_restart_pinned`), and those the session already marked, go to `b.later_codeunit_sequences` whatever
    /// this returns: a later codeunit's calls on them are flagged (assumption `later-codeunit-sequences`).
    ///
    /// `None`: no number was taken and nothing was rolled back. `Some(Ok(()))`: followed. `Some(Err(names))`: a sequence
    /// of `b` was changed otherwise, which is not pinned; `b` is left as it was, and `names` are the sequences of the
    /// session that differ from `b` or that a Restart or Delete touched, own sequences left out: the only ones whose state
    /// the later codeunits may not see as `b` holds it. A sequence outside `names` is `b`'s in the session too.
    pub fn carry_numbers_taken(
        &self,
        b: &mut Baseline,
        start: Option<&Baseline>,
    ) -> Option<Result<(), std::collections::BTreeSet<(String, String)>>> {
        let own = |k: &(String, String)| start.is_some_and(|s| !s.sequences.contains_key(k));
        let mut taken = Vec::new();
        let mut rolled_back = false;
        // The sequences this rule decides on the assumption's cells: own ones the tests touched, the pinned shape left out.
        let served: Vec<_> = (b.sequences.iter())
            .filter(|(k, then)| {
                own(k)
                    && (self.access_notes.only_restarted.contains_key(*k) || self.sequences.get(*k) != Some(*then))
                    && !self.own_restart_pinned(k, then)
            })
            .map(|(k, _)| k.clone())
            .collect();
        // The one place the marks go to the later codeunits, ahead of every return below.
        b.later_codeunit_sequences
            .extend(served.into_iter().map(|k| (k, Assumption::LaterCodeunitSequences)));
        b.later_codeunit_sequences
            .extend(self.later_codeunit_sequences.iter().cloned());
        for (k, then) in &b.sequences {
            if own(k) {
                continue;
            }
            if let Some(c) = self.sequences_changed.get(k) {
                let seen = match (c.restarted, c.deleted) {
                    // corpus-pr2429:"NSQ Reader"/A_Current, cells O4, O6, O7: a step an asserterror kept.
                    _ if c.kept_by_rollback => &c.before,
                    (true, false) => &c.before,
                    (false, true) if c.before == *then => then,
                    _ => return Some(Err(self.numbers_not_followed(b, &own))),
                };
                rolled_back = true;
                if seen != then {
                    taken.push((k.clone(), seen.clone()));
                }
                continue;
            }
            if self.sequences.get(k) == Some(then) {
                continue;
            }
            let Some(now) = self.sequences.get(k) else {
                return Some(Err(self.numbers_not_followed(b, &own)));
            };
            let moved_on = now.increment == then.increment
                && now.seed == then.seed
                && match (then.last, now.last) {
                    (None, Some(_)) => true,
                    (Some(a), Some(z)) => (z - a).signum() == then.increment.signum(),
                    _ => false,
                };
            if !moved_on {
                return Some(Err(self.numbers_not_followed(b, &own)));
            }
            taken.push((k.clone(), now.clone()));
        }
        if taken.is_empty() && !rolled_back {
            return None;
        }
        b.sequences.extend(taken);
        let numbers = al_data::memory::KeptState::NumberSequences;
        al_data::memory::add_state_marks(numbers, &mut b.marked_tables, &self.store.row_marks());
        Some(Ok(()))
    }

    /// The pinned later read of an own sequence (`then`: as `OnRun` left it): made with `CompanySpecific = false`, a number
    /// taken by `OnRun`, then one Restart and nothing else on it. The later codeunits see it as `OnRun` left it
    /// (codeunits/run-onrun/SeqCarry.al:371-372 `OnRun`, :411 the Restart, read by :508, :516 and :536). Repeated Restarts
    /// with nothing between them are not in the pin and keep main's clean answer; corpus PR 2585 measures the same read
    /// after two, three and ten.
    fn own_restart_pinned(&self, key: &(String, String), then: &crate::sessionops::Sequence) -> bool {
        key.0.is_empty() && then.last.is_some() && self.access_notes.only_restarted.get(key) == Some(&true)
    }

    /// Of the sequences that differ from `start`, those the session only inserted and kept with a Commit statement: absent
    /// at `start`, no number taken, no Restart or Delete, and the Insert committed, with where ([`Session::insert_committed`]).
    pub fn sequences_inserted_and_committed(
        &self,
        start: &Baseline,
    ) -> std::collections::BTreeMap<(String, String), crate::SequenceSite> {
        let only_inserted = |k: &(String, String)| {
            !start.sequences.contains_key(k)
                && !self.sequences_changed.contains_key(k)
                && self.sequences.get(k).is_some_and(|now| now.last.is_none())
        };
        (self.sequence_keys_differ(start).into_iter())
            .filter(only_inserted)
            .filter_map(|k| self.insert_committed(&k).map(|site| (k, site)))
            .collect()
    }

    /// How many transactions the session rolled back so far, whoever did it (an asserterror, an AutoRollback test, a failed
    /// run, the runner).
    pub fn rollbacks_made(&self) -> u64 {
        self.rollbacks
    }

    /// The sequences [`Session::carry_numbers_taken`] leaves unfollowed: those that differ from `b` and those a Restart or
    /// Delete touched, the own ones (`own`) left out.
    fn numbers_not_followed(
        &self,
        b: &Baseline,
        own: &dyn Fn(&(String, String)) -> bool,
    ) -> std::collections::BTreeSet<(String, String)> {
        let mut names = self.sequence_keys_differ(b);
        names.extend(self.sequences_changed.keys().cloned());
        names.retain(|k| !own(k));
        names
    }

    /// Replaces the session's data with the baseline's (a new session starts here).
    /// The tables the install code left rows in, as the session's baseline gave them (`Baseline::install_rows`).
    pub fn install_rows(&self) -> std::collections::BTreeSet<u32> {
        self.baseline_rows.clone()
    }

    pub fn restore_baseline(&mut self, b: &Baseline) {
        let provider = self.store.virtual_tables();
        // The session's store stands for the database whichever store the baseline was taken from.
        self.store = b.store.clone().attached(provider).as_database();
        self.next_guid = b.next_guid;
        self.next_row_version = b.next_row_version;
        self.pages.spelling.forget_versions();
        self.full_get_rows.clear();
        self.tx.committed_row_version = b.committed_row_version;
        self.autoinc = b.autoinc.clone();
        self.isolated_storage = b.isolated_storage.clone();
        self.isolated_committed = b.isolated_storage.clone();
        self.isolated_written_in_codeunit.clear();
        self.login_storage = Default::default();
        self.sequences = b.sequences.clone();
        self.sequences_changed.clear();
        self.access_notes.only_restarted.clear();
        self.access_notes.isolated_only_set.clear();
        self.access_notes.isolated_from_disabled = b.isolated_from_disabled.clone();
        self.clear_tx_changes();
        self.clear_unmeasured();
        // The install ran on a clock that its own Sleep calls had moved forward (hours, in Business Central's install
        // code); the session starts on the real clock again, and a stamp must not stay ahead of it: a row inserted by the
        // first test would otherwise be stamped hours after CurrentDateTime (corpus:"Probe System Field Stamps":
        // Insert_StampsBothFieldsWithTheUtcClock_SystemIdIsSetBeforeOnInsert).
        //
        // What a test codeunit left is not install code: its last stamp stands, and the clock starts no earlier than it,
        // so stamps stay strictly increasing over the codeunits that carry (ADR-045; the earlier session's clock may
        // have run ahead, `restore_install_left`; the case DLW_G1B_AfterDisabledA of the corpus bump 1210, LgnDisabledLoginWrites.al:470-493).
        if b.codeunit_left {
            self.last_stamp = b.last_stamp;
            self.waited_ms += (b.last_stamp - self.now_millis()).max(0);
        } else {
            self.last_stamp = b.last_stamp.min(self.now_millis());
        }
        self.baseline_rows = b.install_rows.clone().unwrap_or_else(|| b.nonempty_tables());
        self.company_built = b.company_built;
        self.held_logins = b.held_logins.clone();
        self.codeunit_left = b.codeunit_left;
        self.take_wrong_read(b.wrong_read);
        self.later_codeunit_sequences = b.later_codeunit_sequences.clone();
        self.mark_later_codeunit_sequences();
        self.access_notes.from_tests = (b.sequences_from_tests.iter())
            .map(|k| crate::storage_checkpoint::loose(&k.0, &k.1))
            .collect();
        self.login_areas = b.login_areas.clone();
        self.company_unknown = b
            .company_unknown
            .iter()
            .map(|(c, t, why)| ((c.clone(), *t), why.clone()))
            .collect();
        self.full_copies = b.full_copies.iter().cloned().collect();
        self.restamped_rows = b.restamped_rows.clone();
        self.tx.followed = crate::records::FollowedRows::restored(&b.followed);
        self.store.mark_rows(b.marked_tables.clone());
        self.global_group1.restored_rows(b.group1_kept_rows);
        // A store read back from bytes holds the copies' tables but not which restored rows they read (see
        // `MemStore::note_copy`): a full copy is a copy of the session company.
        let session = self.cx.company.to_string();
        for copy in &b.full_copies {
            if self.find_company(copy).ok().flatten().is_some() {
                self.store.note_copy(copy, &session);
            }
        }
        self.baseline_origin = Some((b.origin, self.store.change_counter()));
    }

    /// The origin of the baseline the session started from ([`Session::restore_baseline`]), while no table changed
    /// since: the session's database then holds what that baseline holds (the rows of untouched tables come from the
    /// store's backing, which [`al_data::memory::MemStore::backing_identity`] names). `None` otherwise.
    pub fn baseline_origin(&self) -> Option<u64> {
        let (origin, counter) = self.baseline_origin?;
        self.store.tables_changed_since(counter).is_empty().then_some(origin)
    }
}

#[cfg(test)]
mod blob_tests;

#[cfg(test)]
mod numbers_taken_tests;

#[cfg(test)]
mod tests {
    use super::*;
    use al_data::memory::ExportedTable;

    pub(super) fn sample() -> Baseline {
        let table = ExportedTable {
            pk_storage: None,
            company: "CRONUS".into(),
            object: 311,
            rows: vec![(
                vec![al_builtins::value::Value::Code("".into())],
                vec![
                    al_builtins::value::Value::Code("".into()),
                    al_builtins::value::Value::Integer(7),
                ],
            )],
        };
        Baseline {
            store: al_data::memory::MemStore::from_exported(vec![table], &[], &[]),
            next_guid: 41,
            next_row_version: 1_000_000_007,
            committed_row_version: 1_000_000_001,
            autoinc: [(("CRONUS".to_string(), 311), crate::autoinc::Counter::new(12, 9))]
                .into_iter()
                .collect(),
            isolated_storage: [(
                ("CRONUS".to_string(), "key".to_string()),
                ("secret".to_string(), true, true),
            )]
            .into_iter()
            .collect(),
            sequences: [(
                ("".to_string(), "Seq".to_string()),
                crate::sessionops::Sequence {
                    increment: 2,
                    seed: 5,
                    last: Some(9),
                },
            )]
            .into_iter()
            .collect(),
            last_stamp: 639_277_389_274_520,
            workspace_installs: Some(vec![SkippedInstall {
                tables: [50000_u32, 50001].into_iter().collect(),
                assumed: [50002_u32].into_iter().collect(),
                why: "why".to_string(),
            }]),
            company_built: true,
            held_logins: Default::default(),
            codeunit_left: false,
            wrong_read: None,
            later_codeunit_sequences: Default::default(),
            sequences_from_tests: Default::default(),
            isolated_from_disabled: Default::default(),
            login_areas: None,
            company_unknown: vec![("My Company".into(), 311, "why".into())],
            full_copies: vec!["Copy".into()],
            restamped_rows: vec![crate::state::RestampedRows {
                table: 50000,
                from: 1_000_000_002,
                to: 1_000_000_004,
                insert_value_read: true,
                alone: true,
                committed_at: 1_000_000_009,
            }],
            followed: vec![
                (
                    (50000, None),
                    vec![(1_000_000_005, 1_000_000_007), (1_000_000_009, 1_000_000_010)],
                ),
                ((50000, Some("B".into())), vec![(1_000_000_011, 1_000_000_012)]),
            ]
            .into(),
            marked_tables: crate::tables::RowMarks::from([(
                50001,
                al_builtins::assumptions::HitBits::EMPTY
                    .with(al_builtins::assumptions::Assumption::MovedTableWithoutLiveApp),
            )]),
            group1_kept_rows: true,
            install_rows: None,
            origin: new_origin(),
        }
    }

    /// Everything a session takes from a baseline, as text.
    fn summary(b: &Baseline) -> String {
        let rows = b.store.export_committed().expect("no backing");
        format!(
            "{rows:?} {:?} {} {} {} {:?} {:?} {:?} {} {:?} {:?} {:?} {:?} {:?} {:?} {}",
            b.store.committed_emptied(),
            b.next_guid,
            b.next_row_version,
            b.committed_row_version,
            b.autoinc.iter().collect::<std::collections::BTreeMap<_, _>>(),
            b.isolated_storage.iter().collect::<std::collections::BTreeMap<_, _>>(),
            b.sequences.iter().collect::<std::collections::BTreeMap<_, _>>(),
            b.last_stamp,
            b.workspace_installs,
            b.company_unknown,
            b.full_copies,
            b.restamped_rows,
            b.followed,
            b.marked_tables,
            b.group1_kept_rows
        )
    }

    #[test]
    fn a_baseline_survives_a_round_trip_through_bytes() {
        let b = sample();
        let bytes = b.to_bytes().expect("rows are plain values");
        let back = Baseline::from_bytes(&bytes).expect("what to_bytes wrote reads back");
        assert_eq!(summary(&back), summary(&b));
        assert_eq!(back.to_bytes().as_deref(), Some(&bytes[..]), "the bytes are stable");
    }

    // Fact B of `group1_sessions/main_rows.rs` goes with the rows on every path from one session to the next: the capture, its
    // bytes (the disk cache, a thread's own copy), the frozen baseline, other rows put in it, and the restore. A session that
    // holds the fact keeps it over a restore from a baseline without it (`Session::undo_login_writes`).
    #[test]
    fn rows_read_without_the_group_1_set_are_known_in_every_session_that_gets_them() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        for kept in [true, false] {
            let mut first = Session::new(engine.clone());
            first.global_group1.restored_rows(kept);
            let start = Session::new(engine.clone()).capture_baseline();
            let b = first.capture_baseline();
            let copies = [
                b.clone(),
                Baseline::from_bytes(&b.to_bytes().unwrap()).unwrap(),
                b.freeze().unwrap().thaw(None),
                b.with_rows_of(&start),
            ];
            for copy in copies {
                let mut next = Session::new(engine.clone());
                next.restore_baseline(&copy);
                assert_eq!(next.global_group1.kept_rows(), kept);
                assert_eq!(next.thaw_target_why(), None, "the login may still be thawed over it");
                next.restore_baseline(&start);
                assert_eq!(next.capture_baseline().group1_kept_rows, kept);
            }
        }
    }

    // A company the DemoTool built stays known to the test sessions of other threads (their General Ledger Setup is BC's).
    #[test]
    fn whether_the_company_was_built_survives_the_bytes() {
        for built in [true, false] {
            let mut b = sample();
            b.company_built = built;
            assert_eq!(
                Baseline::from_bytes(&b.to_bytes().unwrap()).unwrap().company_built,
                built
            );
        }
    }

    // What a Disabled codeunit on the hub left after the run's one login stays marked on a copy for another thread; the
    // bytes do not hold it: only install baselines, which never hold it, go through them.
    #[test]
    fn the_held_login_survives_a_freeze_but_not_the_bytes() {
        let mut b = sample();
        b.held_logins.hub = Some(std::sync::Arc::new(crate::HeldLogin {
            image: Err("none".into()),
            singles: vec![3],
            opened: Box::new(()),
            own_session_starts: Default::default(),
            ran_on: None,
        }));
        b.held_logins.runner = b.held_logins.hub.clone();
        assert!(
            b.freeze()
                .unwrap()
                .thaw(None)
                .held_logins
                .hub
                .is_some_and(|h| h.singles == [3])
        );
        assert!(b.freeze().unwrap().thaw(None).held_logins.runner.is_some());
        assert!(
            Baseline::from_bytes(&b.to_bytes().unwrap())
                .unwrap()
                .held_logins
                .hub
                .is_none()
        );
        b.codeunit_left = true;
        b.wrong_read = Some("a wrong value was read");
        let thawed = b.freeze().unwrap().thaw(None);
        assert!(thawed.codeunit_left);
        assert_eq!(thawed.wrong_read, b.wrong_read);
    }

    #[test]
    fn a_baseline_without_workspace_installs_reads_back_as_none() {
        let mut b = sample();
        b.workspace_installs = None;
        let back = Baseline::from_bytes(&b.to_bytes().unwrap()).unwrap();
        assert!(back.workspace_installs.is_none());
    }

    #[test]
    fn damaged_or_foreign_bytes_give_nothing() {
        let bytes = sample().to_bytes().unwrap();
        for cut in [0, 1, 4, bytes.len() / 2, bytes.len() - 1] {
            assert!(Baseline::from_bytes(&bytes[..cut]).is_none(), "cut at {cut}");
        }
        let mut other = bytes.clone();
        other[0] ^= 0xFF;
        assert!(Baseline::from_bytes(&other).is_none(), "a different magic");
        let mut longer = bytes.clone();
        longer.push(0);
        assert!(Baseline::from_bytes(&longer).is_none(), "bytes left over");
    }

    #[test]
    fn a_baseline_over_test_data_has_bytes_of_the_tables_it_holds() {
        struct B;
        impl al_data::memory::Backing for B {
            fn company(&self) -> &str {
                "C"
            }
            fn rows(&self, _: &str, _: u32) -> Option<al_data::memory::Rows> {
                None
            }
        }
        let mut b = sample();
        b.store = b.store.with_backing(std::rc::Rc::new(B));
        let bytes = b.to_bytes().expect("the held tables are plain rows");
        let back = Baseline::from_bytes(&bytes).unwrap();
        assert_eq!(summary(&back), summary(&b));
    }

    /// The table `Names` (object 11) of al-data's collation tests: the Text key `Name`, the Code field `Tag`.
    pub(super) fn names() -> al_data::TableDef {
        let f = |id, name: &str, ty| al_data::FieldDef {
            id,
            name: name.into(),
            ty,
            stored: true,
            code_storage: Default::default(),
        };
        al_data::TableDef {
            object: 11,
            name: "Names".into(),
            fields: vec![
                f(1, "Name", al_builtins::value::RtType::Text(Some(30))),
                f(2, "Tag", al_builtins::value::RtType::Code(Some(20))),
            ],
            keys: vec![vec![0], vec![1, 0]],
            per_company: true,
        }
    }

    /// Whether a read of `store` through the filter `@emile` on `Name` is refused.
    fn at_read_refused(store: &al_data::memory::MemStore) -> bool {
        use al_data::Store;
        let at = al_builtins::filter::FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 0,
            expr: al_builtins::filter::FilterExpr::Like("emile".into(), true),
            group: 0,
        };
        let scan = al_data::Scan {
            key: 0,
            filters: &[at],
            ascending: true,
            after: None,
        };
        matches!(
            store.next(&al_data::contract::cx("C"), &names(), &scan),
            Err(al_data::StoreError::Refused(_))
        )
    }

    // al-data collation_read_tests.rs `an_at_filter_whose_answer_changes_with_the_accents_ignored_refuses` (review of PR 8220, issue
    // 8196): `@emile` over a row `émile` refuses. A baseline read back from its bytes (a thread's own copy, the shared baseline,
    // the baseline cache) holds the same rows, so it refuses the same read.
    #[test]
    fn a_baseline_read_back_from_bytes_refuses_what_the_captured_one_refuses() {
        use al_data::Store;
        let mut store = al_data::memory::MemStore::default().as_database();
        for (n, c) in [("Alpha", "A"), ("émile", "B"), ("Bravo", "C")] {
            let row = vec![
                al_builtins::value::Value::Text(n.into()),
                al_builtins::value::Value::Code(c.into()),
            ];
            store.insert(&al_data::contract::cx("C"), &names(), row).unwrap();
        }
        store.commit();
        let mut b = sample();
        b.store = store;
        assert!(at_read_refused(&b.store), "the captured baseline refuses");
        let back = Baseline::from_bytes(&b.to_bytes().unwrap()).unwrap();
        assert!(at_read_refused(&back.store.as_database()), "read back from its bytes");
        let shared = b.freeze().unwrap().thaw(None);
        assert!(at_read_refused(&shared.store.as_database()), "the shared baseline");
    }

    /// Table `Power BI Blob` (object 2000000144, a platform table of `al_builtins::platform::UNSEEDED_ROWS`), with only its key.
    fn power_bi_blob() -> al_data::TableDef {
        al_data::TableDef {
            object: 2_000_000_144,
            name: "Power BI Blob".into(),
            fields: vec![al_data::FieldDef {
                id: 1,
                name: "Id".into(),
                ty: al_builtins::value::RtType::Guid,
                stored: true,
                code_storage: Default::default(),
            }],
            keys: vec![vec![0]],
            per_company: false,
        }
    }

    // A platform table of `UNSEEDED_ROWS` that the session's own DeleteAll without filters emptied is read
    // (`Session::is_unseeded`, al-vm records.rs; al-language-onprem/metadata/PtOnPremTables.al Y17_PowerBIBlob_BlobRoundTrip,
    // corpus master 97c29f86). A baseline read back from its bytes (a thread's own copy, the shared baseline, the baseline
    // cache) holds what the captured one holds, so it holds the mark too.
    #[test]
    fn a_baseline_read_back_from_bytes_keeps_the_tables_a_delete_all_emptied() {
        use al_data::Store;
        let cx = al_data::contract::cx("C");
        let t = power_bi_blob();
        let mut store = al_data::memory::MemStore::default().as_database();
        store.delete_all(&cx, &t, &[]).unwrap();
        store
            .insert(&cx, &t, vec![al_builtins::value::Value::Guid([7; 16])])
            .unwrap();
        store.commit();
        let mut b = sample();
        b.store = store;
        let answer = |s: &al_data::memory::MemStore| (s.emptied(&cx, &t), s.count(&cx, &t, &[]).unwrap());
        assert_eq!(answer(&b.store), (true, 1), "the captured baseline");
        let back = Baseline::from_bytes(&b.to_bytes().unwrap()).unwrap();
        assert_eq!(answer(&back.store.as_database()), (true, 1), "read back from its bytes");
        let shared = b.freeze().unwrap().thaw(None);
        assert_eq!(answer(&shared.store.as_database()), (true, 1), "the shared baseline");
    }

    /// Test data of two companies: table `Names` holds one row in company `D` (and none in `C`).
    struct TwoCompanyRows;

    impl al_data::memory::Backing for TwoCompanyRows {
        fn company(&self) -> &str {
            "C"
        }
        fn companies(&self) -> Vec<String> {
            vec!["C".into(), "D".into()]
        }
        fn rows(&self, company: &str, object: u32) -> Option<al_data::memory::Rows> {
            let row = vec![
                al_builtins::value::Value::Text("Delta".into()),
                al_builtins::value::Value::Code("D".into()),
            ];
            (company == "D" && object == 11)
                .then(|| al_data::memory::Rows::from_rows(&names(), vec![row]).ok())
                .flatten()
        }
    }

    // Issue 9233: install code that deletes a company the test data holds rows of (`MemStore::drop_company`) leaves a
    // company that holds none: a company inserted again under that name starts empty
    // (corpus:"Probe Chg Company Rename"/Rename_TakesTheData_AndDeleteDropsIt, corpus:"Probe Chg Company Delete False"/DeleteWithoutTriggers_OfACompanyWithRows_RemovesTheCompany_AndANewOneStartsEmpty). A baseline read back from its bytes
    // and the thawed shared one hold what the captured one holds, so the test data's rows stay gone there too.
    #[test]
    fn a_baseline_read_back_from_bytes_keeps_the_companies_install_code_deleted() {
        use al_data::Store;
        let backing: std::rc::Rc<dyn al_data::memory::Backing> = std::rc::Rc::new(TwoCompanyRows);
        let mut store = al_data::memory::MemStore::default()
            .as_database()
            .with_backing(backing.clone());
        let cx = al_data::contract::cx("D");
        assert_eq!(store.count(&cx, &names(), &[]).unwrap(), 1, "the test data's row");
        store.drop_company("D");
        store.commit();
        let mut b = sample();
        b.store = store;
        let answer = |s: &al_data::memory::MemStore| (s.has_company_rows("D"), s.count(&cx, &names(), &[]).unwrap());
        assert_eq!(answer(&b.store), (false, 0), "the captured baseline");
        let back = Baseline::from_bytes(&b.to_bytes().unwrap()).unwrap();
        let read_back = back.store.as_database().with_backing(backing.clone());
        assert_eq!(answer(&read_back), (false, 0), "read back from its bytes");
        let thawed = b.freeze().unwrap().thaw(None).store.as_database().with_backing(backing);
        assert_eq!(answer(&thawed), (false, 0), "the shared baseline");
    }

    /// The rows `--test-data` backs table `Names` with in company `C`: `Alpha`, `émile` and `Bravo`.
    pub(super) struct NameRows;

    impl al_data::memory::Backing for NameRows {
        fn company(&self) -> &str {
            "C"
        }
        fn rows(&self, company: &str, object: u32) -> Option<al_data::memory::Rows> {
            let rows = [("Alpha", "A"), ("émile", "B"), ("Bravo", "C")].map(|(n, c)| {
                vec![
                    al_builtins::value::Value::Text(n.into()),
                    al_builtins::value::Value::Code(c.into()),
                ]
            });
            (company == "C" && object == 11)
                .then(|| al_data::memory::Rows::from_rows(&names(), rows.to_vec()).ok())
                .flatten()
        }
    }

    // Review of PR 8517 (issue 8516): install code that writes to a table test data backs copies the backing's rows into
    // the store (`table_mut`). The captured baseline, the one read back from its bytes and the thawed shared one hold the
    // same rows, so they give the same answer to `@emile` over a row `émile` (al-data collation_read_tests.rs
    // `an_at_filter_whose_answer_changes_with_the_accents_ignored_refuses`): all three refuse it.
    #[test]
    fn a_backed_baseline_refuses_alike_captured_read_back_and_thawed() {
        use al_data::Store;
        let backing: std::rc::Rc<dyn al_data::memory::Backing> = std::rc::Rc::new(NameRows);
        let mut store = al_data::memory::MemStore::default()
            .as_database()
            .with_backing(backing.clone());
        let row = vec![
            al_builtins::value::Value::Text("Alpha".into()),
            al_builtins::value::Value::Code("Z".into()),
        ];
        store.modify(&al_data::contract::cx("C"), &names(), row).unwrap();
        store.commit();
        let mut b = sample();
        b.store = store;
        let back = Baseline::from_bytes(&b.to_bytes().unwrap()).unwrap();
        let read_back = back.store.as_database().with_backing(backing.clone());
        let thawed = b.freeze().unwrap().thaw(None).store.as_database().with_backing(backing);
        assert!(at_read_refused(&b.store), "the captured baseline");
        assert!(at_read_refused(&read_back), "read back from its bytes");
        assert!(at_read_refused(&thawed), "the shared baseline");
    }

    // corpus:"Probe System Field Stamps"/Insert_StampsBothFieldsWithTheUtcClock_SystemIdIsSetBeforeOnInsert:
    // the install ran on a clock its Sleep calls had moved forward; a session restored from its baseline stamps on the real clock.
    #[test]
    fn a_restored_session_does_not_stamp_ahead_of_the_clock() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let mut session = Session::new(engine);
        let mut b = sample();
        b.last_stamp = session.now_millis() + 6 * 3_600_000;
        session.restore_baseline(&b);
        let stamp = session.stamp_millis();
        assert!(
            stamp <= session.now_millis() + 1_000,
            "stamped {} ms ahead",
            stamp - session.now_millis()
        );
        // A baseline stamp in the past still holds: the next stamp is later than it.
        let mut older = sample();
        older.last_stamp = session.now_millis() - 10_000;
        session.restore_baseline(&older);
        assert!(session.stamp_millis() > older.last_stamp);
    }

    // ADR-045 amendment of 2026-12-11, install code keeps the clamp: a baseline install code left, whose Sleep calls moved its
    // clock ahead, does not move the start of the next session.
    #[test]
    fn a_baseline_install_code_left_does_not_move_the_start_of_the_next_session() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let mut session = Session::new(engine);
        let start = session.now_millis();
        let mut b = sample();
        assert!(!b.codeunit_left);
        b.last_stamp = start + 6 * 3_600_000;
        session.restore_baseline(&b);
        assert!(
            session.now_millis() < start + 1_000,
            "the clock moved to the install's stamp"
        );
    }

    // A session whose baseline no test codeunit left (nothing carried) keeps its old start whatever the stamp: a later stamp
    // moves the clock only for a baseline a codeunit left.
    #[test]
    fn a_session_that_takes_over_no_codeunit_data_keeps_its_start_time() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let mut session = Session::new(engine);
        let start = session.now_millis();
        let mut b = sample();
        b.codeunit_left = false;
        b.last_stamp = start - 10_000;
        session.restore_baseline(&b);
        assert!(session.now_millis() < start + 1_000);
        assert!(session.stamp_millis() > b.last_stamp);
    }

    // ADR-045 (stamps strictly increasing): a session that starts from what a test codeunit left starts its clock no earlier
    // than the last stamp that codeunit's session wrote, whose clock may have run ahead (an install's Sleep calls,
    // `restore_install_left`); a session that starts from install code is clamped as above.
    // the case DLW_G1B_AfterDisabledA of the corpus bump 1210 (LgnDisabledLoginWrites.al:470-493): a login stamped by an earlier
    // codeunit's session is not later than the end of the next codeunit.
    #[test]
    fn a_session_that_starts_from_what_a_codeunit_left_starts_no_earlier_than_its_last_stamp() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let mut session = Session::new(engine);
        let mut b = sample();
        b.codeunit_left = true;
        b.last_stamp = session.now_millis() + 31 * 60_000;
        session.restore_baseline(&b);
        assert!(
            session.now_millis() >= b.last_stamp,
            "the clock starts behind the carried stamp"
        );
        assert!(session.stamp_millis() > b.last_stamp);
        // A carried stamp in the past moves nothing.
        let before = session.now_millis();
        let mut older = sample();
        older.codeunit_left = true;
        older.last_stamp = before - 10_000;
        session.restore_baseline(&older);
        assert_eq!(session.now_millis(), before);
    }
}
