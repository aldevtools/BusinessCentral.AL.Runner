//! CodeUnit Metadata (2000000137), Feature Key (2000000211), AllObj (2000000038) and AllObjWithCaption (2000000058) read in
//! an app's install session: the session whose install view names the installing app (`InstallView::installing`, set by
//! `Session::set_installing_app` for the install code of one app, per company and per database, and every subscriber that
//! runs there). The one owner of what these tables show there and of what such a read counts for in the install footprint
//! (`install_footprint.rs`).
//!
//! One rule for every row, object type and column (ADR-079 amendment 3, owner 2026-11-30; assumption
//! `install-platform-tables-as-session`): an install session reads the test session's rows with the test session's values,
//! except the rows of an app not installed yet, which are left out. Measured so far (none pinned yet):
//! - corpus PR 1608 (Y79InstallUnrelated.al AoCheck :751-797): AllObj and AllObjWithCaption list every object of the
//!   installing app and of the apps installed before it, with the test session's App Package ID, and no Table, TableData
//!   or Codeunit row of an app installed later; of two apps with no dependency path it measures the one installed first
//!   and the one installed second;
//! - corpus PR 1756 (AllObjInstallColumns.al): every column of a Table or TableData row is the test session's;
//! - corpus PR 1760 (AllObjInstallColumns.al CheckCu :485-576): the lookup FlowFields into Codeunit rows of AllObjWithCaption
//!   read by CalcFields are the test session's, and empty for an app installed later;
//! - corpus PR 1730 (CmFkInstallTests.al :425-640): CodeUnit Metadata lists the installing app and the apps installed
//!   before it, none installed later, with the test session's values; Feature Key has the test session's rows in every
//!   install session;
//! - corpus PR 1752 (CmFkInstallUnmeasured.al): the other CodeUnit Metadata and Feature Key columns are the test session's,
//!   read and as filters, in both install orders of two apps with no dependency path.
//!
//! An app with no dependency path to the installing app and no known install order is listed as installed before it, and
//! a read that keeps one of its rows notes that app to the store's footprint (`MemStore::footprint_served_read`): BC shows
//! such a row only when that app was installed first (PR 1608, PR 1756), so the order proof runs the other order too and
//! refuses when the orders differ. Every other read notes the apps of the rows it keeps (Feature Key rows name no app).
//! A row whose values are not known (a poisoned row of the listing) keeps main's answer, which refuses the same way.
//!
//! Entry point: `Providers::install_listing`.

use super::mat::Mat;
use super::{InstallView, Listed, Providers, Virtual, pos};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::value::Value;
use al_data::memory::MemStore;
use al_data::{AccessContext, Row, StoreError, TableDef};
use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

/// The column of a provider table that names a row's app, and whether it holds the app's package id
/// (`ids::package_id`) or its id; `None` for a table read in an install session whose rows name no app (Feature Key).
struct AppColumn {
    col: u32,
    by_package: bool,
}

/// The provider tables an install session reads as the test session's, with the column that names a row's app.
fn app_column(kind: Virtual) -> Option<Option<AppColumn>> {
    match kind {
        Virtual::CodeunitMetadata => Some(Some(AppColumn {
            col: 6,
            by_package: false,
        })),
        Virtual::AllObj | Virtual::AllObjWithCaption => Some(Some(AppColumn {
            col: 60,
            by_package: true,
        })),
        Virtual::FeatureKey => Some(None),
        _ => None,
    }
}

/// One read of a table: by primary key, or with filters (a scan or a count).
pub(super) enum Read<'a> {
    Key(&'a [Value]),
    Filtered(&'a [FieldFilter]),
}

/// A provider table as an install session reads it: the test session's listing, the apps its rows name, and the last
/// reads worked out (the reads of one Find and its Next calls are worked out once, also with other reads in the loop).
pub(super) struct InstallListing {
    full: Listed,
    /// The app (index in `Program::apps`) each value of the app column names; a row with another value names no app.
    apps: HashMap<[u8; 16], u32>,
    /// The last reads worked out, newest last; at most [`READS_KEPT`].
    last: Vec<(OwnedRead, InstallView, Rc<Met>)>,
}

/// How many reads an [`InstallListing`] keeps worked out: a scan of a big listing (AllObj) is not repeated for each Next
/// of a loop that reads the table again inside.
const READS_KEPT: usize = 4;

/// What one read could keep of the test session's listing.
struct Met {
    /// The apps of the rows that pass the read's key or filters.
    apps: BTreeSet<u32>,
    /// One of those rows has values that are not known (poisoned): the read keeps main's answer.
    unknown: bool,
    /// The listing that answers the read: `None`, the test session's (no row it keeps is left out).
    own: Option<Listed>,
}

/// A [`Read`] kept for the next one, compared by structural identity (`Value::identical`, `FieldFilter::identical`).
enum OwnedRead {
    Key(Vec<Value>),
    Filtered(Vec<FieldFilter>),
}

impl OwnedRead {
    fn of(read: &Read<'_>) -> Self {
        match read {
            Read::Key(pk) => OwnedRead::Key(pk.to_vec()),
            Read::Filtered(filters) => OwnedRead::Filtered(filters.to_vec()),
        }
    }

    fn is(&self, read: &Read<'_>) -> bool {
        match (self, read) {
            (OwnedRead::Key(a), Read::Key(b)) => {
                a.len() == b.len() && a.iter().zip(b.iter()).all(|(x, y)| x.identical(y))
            }
            (OwnedRead::Filtered(a), Read::Filtered(b)) => {
                a.len() == b.len() && a.iter().zip(b.iter()).all(|(x, y)| x.identical(y))
            }
            _ => false,
        }
    }
}

impl Providers {
    /// The listing a read of `t` uses in an install session, with the read noted to the store's footprint and the
    /// assumption marked; `None` for every other table, and outside an install session (where a read of these tables is
    /// noted as not known, so a footprint never takes it for one of an install session).
    pub(super) fn install_listing(
        &self,
        store: &MemStore,
        cx: &AccessContext,
        t: &TableDef,
        read: Read<'_>,
    ) -> Result<Option<Listed>, StoreError> {
        let kind = self.kind(t);
        let Some(app_col) = app_column(kind) else {
            return Ok(None);
        };
        let view = self.install_view();
        if view.installing.is_none() {
            return Ok(mains_answer(store, t));
        }
        let Some(app_col) = app_col else {
            return Ok(self.feature_key_install_listing(store, cx, t));
        };
        let mut cache = self.install_listed.borrow_mut();
        let listing = match cache.entry(kind) {
            std::collections::hash_map::Entry::Occupied(e) => e.into_mut(),
            std::collections::hash_map::Entry::Vacant(e) => e.insert(InstallListing {
                full: self.listed(t, kind)?,
                apps: self.app_keys(app_col.by_package),
                last: Vec::new(),
            }),
        };
        let met = listing.met(t, app_col.col, &view, &read);
        if met.unknown {
            return Ok(mains_answer(store, t));
        }
        assume(Assumption::InstallPlatformTablesAsSession);
        store.footprint_served_read(t.object, Some(&met.apps));
        Ok(Some(met.own.clone().unwrap_or_else(|| listing.full.clone())))
    }

    /// The value of the app column per loaded app: its id, or its package id (`ids::package_id`). The blank value is no
    /// app's (the platform's own objects carry it).
    fn app_keys(&self, by_package: bool) -> HashMap<[u8; 16], u32> {
        self.engine()
            .program
            .apps
            .iter()
            .enumerate()
            .filter_map(|(i, a)| {
                let id = al_builtins::ops::parse_guid(&a.id)?;
                let key = if by_package { super::ids::package_id(id) } else { id };
                (key != [0; 16]).then_some((key, i as u32))
            })
            .collect()
    }

    /// Feature Key in an install session: the test session's rows, which name no app. A read once a Modify of Enabled
    /// stored a row (FK3) keeps main's provider (the stored row, `feature-key-enabled-modify`) and main's footprint: the
    /// stored row is a write of the test run, not a platform value.
    fn feature_key_install_listing(&self, store: &MemStore, cx: &AccessContext, t: &TableDef) -> Option<Listed> {
        if !store.stored_rows(cx, t).is_empty() {
            return mains_answer(store, t);
        }
        assume(Assumption::InstallPlatformTablesAsSession);
        if let Some(a) = super::host_tables::feature_key_assumption(&self.engine()) {
            assume(a);
        }
        store.footprint_served_read(t.object, Some(&BTreeSet::new()));
        Some(Listed::Own(Rc::new(Mat::new(
            t,
            self.list_rows(t, Virtual::FeatureKey),
        ))))
    }
}

impl InstallListing {
    /// What `read` could keep of the test session's listing in `view`, and the listing that answers it. A read whose
    /// filters do not decide a row (a filter whose match is not pinned) keeps every row, and so does a scan of a listing
    /// with a poisoned row (its values are not known).
    fn met(&mut self, t: &TableDef, app_col: u32, view: &InstallView, read: &Read<'_>) -> Rc<Met> {
        if let Some((_, _, m)) = self.last.iter().find(|(r, v, _)| v == view && r.is(read)) {
            return m.clone();
        }
        let mut kept: Vec<Option<&Row>> = Vec::new();
        let mut found = None;
        match read {
            // A Get that refuses (a poisoned row) gets main's answer, which refuses the same way.
            Read::Key(pk) => match self.full.get(t, pk) {
                Ok(row) => found = row,
                Err(_) => kept.push(None),
            },
            Read::Filtered(filters) => {
                let decided = al_builtins::filter::unpinned_match(filters).is_none();
                let mut i = 0;
                while let Some(r) = self.full.row_at(i) {
                    let poisoned = self.full.poisoned_at(i);
                    if !decided || poisoned || al_builtins::filter::row_passes_checked(r, filters) {
                        kept.push((!poisoned).then_some(r));
                    }
                    i += 1;
                }
            }
        }
        if let Some(r) = &found {
            kept.push(Some(r));
        }
        let mut met = Met {
            apps: BTreeSet::new(),
            unknown: kept.iter().any(Option::is_none),
            own: None,
        };
        let mut left_out = false;
        for r in kept.iter().flatten() {
            let app = self.row_app(t, app_col, r);
            met.apps.extend(app);
            left_out |= app.is_some_and(|a| view.not_installed.contains(&a));
        }
        // The rows of an app not installed yet are left out. Only the kept rows are needed to answer the read; each keeps
        // the marks of its entry in the listing.
        if !met.unknown && left_out {
            let entries = kept
                .iter()
                .flatten()
                .filter(|r| {
                    self.row_app(t, app_col, r)
                        .is_none_or(|a| !view.not_installed.contains(&a))
                })
                .filter_map(|r| self.full.entry_of(t, &t.primary_key(r)))
                .collect();
            met.own = Some(Listed::Own(Rc::new(Mat::new(t, entries))));
        }
        let met = Rc::new(met);
        if self.last.len() == READS_KEPT {
            self.last.remove(0);
        }
        self.last.push((OwnedRead::of(read), view.clone(), met.clone()));
        met
    }

    /// The loaded app row `r` names in column `app_col`; `None` for a row of no loaded app (the platform's own objects).
    fn row_app(&self, t: &TableDef, app_col: u32, r: &Row) -> Option<u32> {
        match &r[pos(t, app_col)] {
            Value::Guid(key) => self.apps.get(key).copied(),
            _ => None,
        }
    }
}

/// A read outside an install session, or one whose rows are not known, or a Feature Key read after a Modify: main's
/// provider answers it (`None`) and the read touches everything.
fn mains_answer(store: &MemStore, t: &TableDef) -> Option<Listed> {
    store.footprint_served_read(t.object, None);
    None
}
