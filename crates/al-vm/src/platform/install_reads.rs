//! CodeUnit Metadata (2000000137) and Feature Key (2000000211) read in an app's install session: the session whose
//! install view names the installing app (`InstallView::installing`, set by `Session::set_installing_app` for the
//! install code of one app, per company and per database, and every subscriber that runs there). The one owner of what
//! these two tables show there and of what such a read counts for in the install footprint (`install_footprint.rs`).
//!
//! Measured by corpus PR 1730 (open, not pinned: assumptions `codeunit-metadata-in-install` and `feature-key-in-install`),
//! tests/al-language/install-upgrade/install-triggers/CmFkInstallTests.al, the same on BC 27.5, 28.5 and 29.0:
//! - CodeUnit Metadata lists the rows of the installing app and of the apps installed before it, with or without a
//!   dependency path, and none of an app installed later (CmFk_InstallA/B/D_PerCompany :425, :473, :523, _PerDatabase
//!   :449, :498, :548, CmFk_SubscriberOfA_InInstallOfA/B/D :573, :595, :617); an app with rows has every row the test
//!   session lists for it, and ID, Name, SubType, TableNo and App ID are the test session's ('columns vs test session',
//!   'app groups differing from test session').
//! - Feature Key lists the test session's rows with the test session's Enabled values in every install session
//!   ('feature keys vs test session', the same tests and CmFk_Subscriber_EveryInstallSession :640).
//!
//! So a CodeUnit Metadata read observes the presence of exactly the apps whose rows pass its filters in the test
//! session's listing, and a Feature Key read observes no app: each read notes that to the store's footprint
//! (`MemStore::footprint_served_read`). Refused there: a column the probe did not read (Unknown in the listing, so a
//! read or a filter of it refuses), a row of an app whose install order is not known and a row of the platform's System
//! app (App ID blank; the probe does not assert them, owner 2026-11-30): poisoned rows. A Feature Key read after a
//! Modify (FK3, not measured) keeps main's provider and footprint (owner 2026-11-30: no new refusal of a shape main runs).
//!
//! Entry point: `Providers::install_listing`.

use super::mat::{Entry, Mat};
use super::{InstallView, Listed, Providers, Virtual, pos, unknown_unmeasured};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::value::Value;
use al_data::memory::MemStore;
use al_data::{AccessContext, Row, StoreError, TableDef};
use std::cell::RefCell;
use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

/// The CodeUnit Metadata columns CmFkInstallTests.al reads in an install session: ID, Name, TableNo, SubType, App ID.
const CODEUNIT_METADATA_MEASURED: &[u32] = &[1, 2, 3, 5, 6];
/// The App ID column of CodeUnit Metadata.
const APP_ID: u32 = 6;
/// The App ID CodeUnit Metadata shows for a codeunit of the platform's System app (`objects::Catalog::owner`).
const PLATFORM_APP_ID: [u8; 16] = [0; 16];
/// Why a read that keeps a row of the platform's System app refuses in an install session.
const PLATFORM_ROWS: &str = "whether the rows of the platform's System app (App ID blank) are listed while an app installs is not measured (docs/probes-needed.md `codeunit-metadata-in-install`)";
/// The Feature Key columns CmFkInstallTests.al reads in an install session: ID, Enabled.
const FEATURE_KEY_MEASURED: &[u32] = &[1, 2];

/// One read of a table: by primary key, or with filters (a scan or a count).
pub(super) enum Read<'a> {
    Key(&'a [Value]),
    Filtered(&'a [FieldFilter]),
}

/// The CodeUnit Metadata listing of one install view, kept while the view lasts.
pub(super) struct InstallListing {
    view: InstallView,
    listed: Listed,
    /// Every row of the test session's listing with the index of its app (`None`: the platform's System app).
    all: Vec<(Option<u32>, Row)>,
    /// The last read and the apps it meets: the reads of one Find and its Next calls are worked out once.
    met: RefCell<Option<(OwnedRead, Rc<BTreeSet<u32>>)>>,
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
    /// assumption marked; `None` for every other table, and outside an install session (where a read of the two tables
    /// is noted as not known, so a footprint never takes it for one of an install session).
    pub(super) fn install_listing(
        &self,
        store: &MemStore,
        cx: &AccessContext,
        t: &TableDef,
        read: Read<'_>,
    ) -> Result<Option<Listed>, StoreError> {
        let kind = self.kind(t);
        if kind != Virtual::CodeunitMetadata && kind != Virtual::FeatureKey {
            return Ok(None);
        }
        let view = self.install_view();
        if view.installing.is_none() {
            self.install_listed.take();
            store.footprint_served_read(t.object, None);
            return Ok(None);
        }
        if kind == Virtual::FeatureKey {
            // A read after a Modify of Enabled (FK3) is not measured in an install session: it keeps main's provider
            // (the stored row, `feature-key-enabled-modify`) and main's footprint (owner 2026-11-30: no new refusal).
            if !store.stored_rows(cx, t).is_empty() {
                store.footprint_served_read(t.object, None);
                return Ok(None);
            }
            assume(Assumption::FeatureKeyInInstall);
            store.footprint_served_read(t.object, Some(&BTreeSet::new()));
            return Ok(Some(self.feature_key_in_install(t)));
        }
        assume(Assumption::CodeunitMetadataInInstall);
        let fresh = self.install_listed.borrow().as_ref().is_none_or(|l| l.view != view);
        if fresh {
            let listing = self.codeunit_metadata_in_install(t, view);
            *self.install_listed.borrow_mut() = Some(listing);
        }
        let cache = self.install_listed.borrow();
        let listing = cache.as_ref().expect("built above");
        store.footprint_served_read(t.object, Some(&listing.apps_met(t, &read)));
        Ok(Some(listing.listed.clone()))
    }

    /// CodeUnit Metadata while `view.installing` installs: the rows of the apps `view` holds back are left out, those of an
    /// app of unknown order and those of the platform's System app are poisoned (their values stay, so a filter on a
    /// measured column can rule them out), and the columns the probe did not read are unknown.
    fn codeunit_metadata_in_install(&self, t: &TableDef, view: InstallView) -> InstallListing {
        let engine = self.engine();
        let apps: HashMap<[u8; 16], u32> = engine
            .program
            .apps
            .iter()
            .enumerate()
            .filter_map(|(i, a)| Some((al_builtins::ops::parse_guid(&a.id)?, i as u32)))
            .collect();
        let app_of = |r: &Row| match &r[pos(t, APP_ID)] {
            Value::Guid(g) => apps.get(g).copied(),
            _ => None,
        };
        let full = self.list_rows(t, Virtual::CodeunitMetadata);
        let all: Vec<(Option<u32>, Row)> = full.iter().map(|e| (app_of(&e.row), e.row.clone())).collect();
        let known: Vec<usize> = CODEUNIT_METADATA_MEASURED[1..].iter().map(|&c| pos(t, c)).collect();
        let entries: Vec<Entry> = full
            .into_iter()
            .filter_map(|mut e| {
                let app = app_of(&e.row);
                if app.is_some_and(|a| view.not_installed.contains(&a)) {
                    return None;
                }
                unknown_unmeasured(t, &mut e.row, CODEUNIT_METADATA_MEASURED, "a codeunit read in an install session");
                if let Some(a) = app.filter(|a| view.order_unknown.contains(a)) {
                    let name = &engine.program.apps[a as usize].name;
                    e.poison.get_or_insert_with(|| {
                        format!(
                            "whether the rows of app '{name}' exist while another app installs is not known (no dependency path between them, no known install order)"
                        )
                    });
                    e.known_cols = known.clone();
                }
                // The probe does not assert the platform's rows in an install session (owner 2026-11-30): refused.
                if matches!(e.row[pos(t, APP_ID)], Value::Guid(g) if g == PLATFORM_APP_ID) {
                    e.poison.get_or_insert_with(|| PLATFORM_ROWS.to_string());
                    e.known_cols = known.clone();
                }
                Some(e)
            })
            .collect();
        InstallListing {
            view,
            listed: Listed::Own(Rc::new(Mat::new(t, entries))),
            all,
            met: RefCell::default(),
        }
    }

    /// Feature Key in an install session with no stored row: the test session's rows, with the columns the probe did not
    /// read unknown.
    fn feature_key_in_install(&self, t: &TableDef) -> Listed {
        if let Some(a) = super::host_tables::feature_key_assumption(&self.engine()) {
            assume(a);
        }
        let mut entries = self.list_rows(t, Virtual::FeatureKey);
        for e in &mut entries {
            unknown_unmeasured(
                t,
                &mut e.row,
                FEATURE_KEY_MEASURED,
                "a feature key read in an install session",
            );
        }
        Listed::Own(Rc::new(Mat::new(t, entries)))
    }
}

impl InstallListing {
    /// The apps whose presence decides `read`: those with a row of the test session's listing that the read could
    /// return or count. A read whose filters do not decide a row (a filter whose match is not pinned) meets every app:
    /// the read itself refuses.
    fn apps_met(&self, t: &TableDef, read: &Read<'_>) -> Rc<BTreeSet<u32>> {
        if let Some((last, m)) = self.met.borrow().as_ref()
            && last.is(read)
        {
            return m.clone();
        }
        let decided = match read {
            Read::Filtered(filters) => al_builtins::filter::unpinned_match(filters).is_none(),
            Read::Key(_) => true,
        };
        let passes = |r: &Row| match read {
            _ if !decided => true,
            Read::Key(pk) => t
                .primary_key(r)
                .iter()
                .zip(pk.iter())
                .all(|(a, b)| al_builtins::ops::compare(a, b).is_ok_and(|o| o == std::cmp::Ordering::Equal)),
            Read::Filtered(filters) => al_builtins::filter::row_passes_checked(r, filters),
        };
        let met: Rc<BTreeSet<u32>> = Rc::new(
            self.all
                .iter()
                .filter(|(_, r)| passes(r))
                .filter_map(|(a, _)| *a)
                .collect(),
        );
        *self.met.borrow_mut() = Some((OwnedRead::of(read), met.clone()));
        met
    }
}
