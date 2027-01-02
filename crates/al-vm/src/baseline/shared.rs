//! One install baseline for every test thread of a run (ADR-069 decisions 1 to 3, 8 and 11).
//!
//! [`Baseline::freeze`] makes a [`SharedBaseline`] once, after the install code; each test thread takes its own
//! [`Baseline`] from it with [`SharedBaseline::thaw`], which copies no row: its store's maps share every chunk with the
//! frozen ones, and the store's first write to a table copies only that table's spine and one chunk (decision 2). The
//! counters (next SystemId, row versions, AutoIncrement, number sequences, isolated storage, last stamp) are plain
//! values, copied into each thread's baseline and from there into each session at restore (decision 8).

use super::Baseline;

/// The install baseline frozen for every test thread (see the module comment). `Send + Sync`: its store is an
/// `al_data::memory::FrozenStore` (where the safety argument sits); every other field is plain owned data.
pub struct SharedBaseline {
    store: al_data::memory::FrozenStore,
    next_guid: u64,
    next_row_version: i64,
    committed_row_version: i64,
    autoinc: crate::autoinc::Counters,
    isolated_storage: std::collections::HashMap<(String, String), (String, bool, bool)>,
    sequences: std::collections::HashMap<(String, String), crate::sessionops::Sequence>,
    last_stamp: i64,
    workspace_installs: Option<Vec<super::SkippedInstall>>,
    company_built: bool,
    held_logins: crate::HeldLogins,
    codeunit_left: bool,
    wrong_read: Option<&'static str>,
    later_codeunit_sequences: super::LaterCodeunitMarks,
    sequences_from_tests: std::collections::BTreeSet<(String, String)>,
    isolated_from_disabled: std::collections::BTreeSet<(String, String)>,
    login_areas: Option<crate::login_areas::LoginAreas>,
    company_unknown: Vec<(String, u32, String)>,
    full_copies: Vec<String>,
    restamped_rows: Vec<crate::state::RestampedRows>,
    followed: std::sync::Arc<crate::records::RestoredBatches>,
    marked_tables: crate::tables::RowMarks,
    group1_kept_rows: bool,
    origin: u64,
    /// `Baseline::to_bytes` of the frozen baseline, to check at the end of a run that nothing wrote to it.
    bytes: Vec<u8>,
}

/// Why an install baseline is not frozen (each thread then keeps a copy of its own).
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum NotShared {
    /// A key or row of the install baseline holds a value that has no bytes form (decision 3): where, and what it is.
    Value(al_data::memory::NotShareable),
    /// The baseline does not read back from its bytes.
    NoReadBack,
}

impl Baseline {
    /// Where the first value the bytes (`to_bytes`) have no form for sits, and what it is; `None` when every value has
    /// one. Names why a baseline that is not shared is not written as bytes either.
    pub fn first_without_bytes(&self) -> Option<al_data::memory::NotShareable> {
        self.store
            .first_value_where(|v| !al_builtins::value_codec::encode(v, &mut Vec::new()))
    }

    /// This baseline frozen for every test thread to share (ADR-069 decision 1), or why it cannot be: a row holds a
    /// value that has no bytes form (decision 3), and each thread then keeps a copy of its own.
    ///
    /// The frozen tables are those a copy read from this baseline's bytes holds (`to_bytes`, `from_bytes`), so each
    /// thread starts from exactly what the copy per thread it replaces held: the same rows, keys and counters, and
    /// Blobs that no store of the install thread shares. That is one copy of the install rows per run (a few MB).
    ///
    /// A table whose rows hold a value that is not plain but has a bytes form (a RecordId, a TableFilter) is a copy per
    /// thread, read from its bytes by each `thaw` (`FrozenStore`); every other table stays shared.
    pub fn freeze(&self) -> Result<SharedBaseline, NotShared> {
        if let Some(why) = self.first_without_bytes() {
            return Err(NotShared::Value(why));
        }
        let bytes = self.to_bytes().ok_or(NotShared::NoReadBack)?;
        let copy = Baseline::from_bytes(&bytes).ok_or(NotShared::NoReadBack)?;
        Ok(SharedBaseline {
            store: al_data::memory::FrozenStore::freeze(&copy.store).map_err(NotShared::Value)?,
            next_guid: copy.next_guid,
            next_row_version: copy.next_row_version,
            committed_row_version: copy.committed_row_version,
            autoinc: copy.autoinc,
            isolated_storage: copy.isolated_storage,
            sequences: copy.sequences,
            last_stamp: copy.last_stamp,
            workspace_installs: copy.workspace_installs,
            company_built: copy.company_built,
            // Not part of the bytes (`Baseline::held_logins`).
            held_logins: self.held_logins.clone(),
            codeunit_left: self.codeunit_left,
            wrong_read: self.wrong_read,
            later_codeunit_sequences: self.later_codeunit_sequences.clone(),
            sequences_from_tests: self.sequences_from_tests.clone(),
            isolated_from_disabled: self.isolated_from_disabled.clone(),
            login_areas: self.login_areas.clone(),
            company_unknown: copy.company_unknown,
            full_copies: copy.full_copies,
            restamped_rows: copy.restamped_rows,
            followed: copy.followed,
            marked_tables: copy.marked_tables,
            group1_kept_rows: copy.group1_kept_rows,
            origin: self.origin,
            bytes,
        })
    }
}

impl SharedBaseline {
    /// A test thread's own baseline over the frozen one, over the test data of `engine` when it has any (as
    /// `Baseline::backed_by` puts it on a copy read from bytes). It has the frozen baseline's origin: it holds the same
    /// data. Costs a clone of the maps' roots and of the counters.
    pub fn thaw(&self, engine: Option<&std::sync::Arc<crate::Engine>>) -> Baseline {
        let b = Baseline {
            store: self.store.thaw(),
            next_guid: self.next_guid,
            next_row_version: self.next_row_version,
            committed_row_version: self.committed_row_version,
            autoinc: self.autoinc.clone(),
            isolated_storage: self.isolated_storage.clone(),
            sequences: self.sequences.clone(),
            last_stamp: self.last_stamp,
            workspace_installs: self.workspace_installs.clone(),
            company_built: self.company_built,
            held_logins: self.held_logins.clone(),
            codeunit_left: self.codeunit_left,
            wrong_read: self.wrong_read,
            later_codeunit_sequences: self.later_codeunit_sequences.clone(),
            sequences_from_tests: self.sequences_from_tests.clone(),
            isolated_from_disabled: self.isolated_from_disabled.clone(),
            login_areas: self.login_areas.clone(),
            install_rows: None,
            company_unknown: self.company_unknown.clone(),
            full_copies: self.full_copies.clone(),
            restamped_rows: self.restamped_rows.clone(),
            followed: std::sync::Arc::clone(&self.followed),
            marked_tables: self.marked_tables.clone(),
            group1_kept_rows: self.group1_kept_rows,
            origin: self.origin,
        };
        match engine {
            Some(e) => b.backed_by(e),
            None => b,
        }
    }

    /// About how many bytes the frozen install baseline's rows hold (`FrozenStore::bytes`): the memory budget counts
    /// them once (decision 10).
    pub fn bytes(&self) -> u64 {
        self.store.bytes()
    }

    /// The tables held as bytes, a copy per thread (`FrozenStore::held_tables`): (company, table object index, rows).
    pub fn held_tables(&self) -> Vec<(String, u32, usize)> {
        self.store.held_tables()
    }

    /// How many rows the frozen install baseline holds.
    pub fn rows(&self) -> usize {
        self.store.row_count()
    }

    /// Whether the frozen baseline still holds what it held when it was frozen (ADR-069 risk 1, "Base unchanged"):
    /// its bytes now are the bytes then.
    pub fn unchanged(&self) -> bool {
        self.thaw(None).to_bytes().as_deref() == Some(&self.bytes[..])
    }
}

#[cfg(test)]
mod tests;
