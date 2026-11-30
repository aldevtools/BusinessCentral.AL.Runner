//! CodeUnit Metadata (2000000137) and Feature Key (2000000211) read in an app's install session: the session whose
//! install view names the installing app (`InstallView::installing`, set by `Session::set_installing_app` for the
//! install code of one app, per company and per database, and every subscriber that runs there). The one owner of what
//! these two tables show there and of what such a read counts for in the install footprint (`install_footprint.rs`).
//!
//! Measured by corpus PR 1730 (merged 2026-11-30, 8fe5cc2a, not yet pinned: assumptions `codeunit-metadata-in-install` and `feature-key-in-install`),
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
//! (`MemStore::footprint_served_read`). The shapes the probe does not measure keep the answer and the footprint of a read
//! outside an install session (owner 2026-11-30: no new refusal of a shape main runs; assumption
//! `provider-tables-in-install-unmeasured`, except FK3): a filter on a column the probe did not read, a CodeUnit Metadata
//! read that could keep a row of the platform's System app (App ID blank) or of an app whose install order is not known,
//! and a Feature Key read after a Modify (FK3, which rests on `feature-key-enabled-modify`). A served row holds the test
//! session's values in the columns the probe did not read, and marks the unmeasured assumption when a read returns or
//! counts it (a later read of such a column cannot be told apart). While the install order of an app is not known
//! (`InstallView::order_unknown`), those columns are unknown in the served rows, so every reader sees them: a field read,
//! FieldRef.Value, TestField and FieldError get main's answer through `Session::held_back_field` (main's value, and the
//! install's footprint touches everything, so the tie analysis decides as on main; owner 2026-11-30); any other reader
//! refuses.
//!
//! Entry point: `Providers::install_listing`.

use super::mat::{Entry, Mat};
use super::{InstallView, Listed, Providers, Virtual, pos, unknown_unmeasured};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;
use al_data::memory::MemStore;
use al_data::{AccessContext, Row, StoreError, TableDef};
use std::cell::RefCell;
use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

type Rec = Rc<RefCell<al_builtins::value::RecordState>>;

/// The CodeUnit Metadata columns CmFkInstallTests.al reads in an install session: ID, Name, TableNo, SubType, App ID.
const CODEUNIT_METADATA_MEASURED: &[u32] = &[1, 2, 3, 5, 6];
/// The App ID column of CodeUnit Metadata.
const APP_ID: u32 = 6;
/// The App ID CodeUnit Metadata shows for a codeunit of the platform's System app (`objects::Catalog::owner`).
const PLATFORM_APP_ID: [u8; 16] = [0; 16];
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
    /// Every row of the test session's listing: the index of its app (`None`: the platform's System app), whether the
    /// probe measured its presence in this install view (`false`: a row of the platform's System app or of an app of
    /// unknown install order), and the row.
    all: Vec<(Option<u32>, bool, Row)>,
    /// The last read and what it meets: the reads of one Find and its Next calls are worked out once.
    met: RefCell<Option<(OwnedRead, Rc<Met>)>>,
}

/// What one read of the install listing could keep: the apps of the rows that pass its filters, and whether one of those
/// rows is one whose presence the probe did not measure.
struct Met {
    apps: BTreeSet<u32>,
    unmeasured: bool,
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
        if self.events.install_read_as_main.get() {
            return Ok(mains_answer(
                store,
                t,
                Some(Assumption::ProviderTablesInInstallUnmeasured),
            ));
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
                return Ok(mains_answer(store, t, None));
            }
            if filters_unmeasured(t, &read, FEATURE_KEY_MEASURED) {
                return Ok(mains_answer(
                    store,
                    t,
                    Some(Assumption::ProviderTablesInInstallUnmeasured),
                ));
            }
            assume(Assumption::FeatureKeyInInstall);
            store.footprint_served_read(t.object, Some(&BTreeSet::new()));
            return Ok(Some(self.feature_key_in_install(t, !view.order_unknown.is_empty())));
        }
        if filters_unmeasured(t, &read, CODEUNIT_METADATA_MEASURED) {
            return Ok(mains_answer(
                store,
                t,
                Some(Assumption::ProviderTablesInInstallUnmeasured),
            ));
        }
        let fresh = self.install_listed.borrow().as_ref().is_none_or(|l| l.view != view);
        if fresh {
            let listing = self.codeunit_metadata_in_install(t, view);
            *self.install_listed.borrow_mut() = Some(listing);
        }
        let cache = self.install_listed.borrow();
        let listing = cache.as_ref().expect("built above");
        let met = listing.met(t, &read);
        if met.unmeasured {
            return Ok(mains_answer(
                store,
                t,
                Some(Assumption::ProviderTablesInInstallUnmeasured),
            ));
        }
        assume(Assumption::CodeunitMetadataInInstall);
        store.footprint_served_read(t.object, Some(&met.apps));
        Ok(Some(listing.listed.clone()))
    }

    /// CodeUnit Metadata while `view.installing` installs: the rows of the apps `view` holds back are left out; every
    /// other row is the test session's, marked as resting on the unmeasured assumption for its unmeasured columns.
    fn codeunit_metadata_in_install(&self, t: &TableDef, view: InstallView) -> InstallListing {
        let engine = self.engine();
        let apps: HashMap<[u8; 16], u32> = engine
            .program
            .apps
            .iter()
            .enumerate()
            .filter_map(|(i, a)| Some((al_builtins::ops::parse_guid(&a.id)?, i as u32)))
            .collect();
        let tie = !view.order_unknown.is_empty();
        let full = self.list_rows(t, Virtual::CodeunitMetadata);
        let all: Vec<(Option<u32>, bool, Row)> = full
            .iter()
            .map(|e| {
                let (app, measured) = match &e.row[pos(t, APP_ID)] {
                    // The probe does not assert the platform's rows in an install session (owner 2026-11-30).
                    Value::Guid(g) if *g == PLATFORM_APP_ID => (None, false),
                    Value::Guid(g) => {
                        let app = apps.get(g).copied();
                        (app, app.is_some_and(|a| !view.order_unknown.contains(&a)))
                    }
                    _ => (None, false),
                };
                (app, measured, e.row.clone())
            })
            .collect();
        let entries: Vec<Entry> = full
            .into_iter()
            .zip(&all)
            .filter(|(_, (app, _, _))| app.is_none_or(|a| !view.not_installed.contains(&a)))
            .map(|(e, _)| unmeasured_columns(t, e, CODEUNIT_METADATA_MEASURED, tie))
            .collect();
        InstallListing {
            view,
            listed: Listed::Own(Rc::new(Mat::new(t, entries))),
            all,
            met: RefCell::default(),
        }
    }

    /// Feature Key in an install session with no stored row: the test session's rows, marked as resting on the unmeasured
    /// assumption for the columns the probe did not read, or with those columns unknown when `tie` (the install order of
    /// an app is not known).
    fn feature_key_in_install(&self, t: &TableDef, tie: bool) -> Listed {
        if let Some(a) = super::host_tables::feature_key_assumption(&self.engine()) {
            assume(a);
        }
        let entries = self
            .list_rows(t, Virtual::FeatureKey)
            .into_iter()
            .map(|e| unmeasured_columns(t, e, FEATURE_KEY_MEASURED, tie))
            .collect();
        Listed::Own(Rc::new(Mat::new(t, entries)))
    }
}

impl InstallListing {
    /// What `read` could keep of the test session's listing: the apps of its rows that the read could return or count,
    /// and whether one is a row whose presence the probe did not measure. A read whose filters do not decide a row (a
    /// filter whose match is not pinned) keeps every row.
    fn met(&self, t: &TableDef, read: &Read<'_>) -> Rc<Met> {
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
        let mut met = Met {
            apps: BTreeSet::new(),
            unmeasured: false,
        };
        for (app, measured, _) in self.all.iter().filter(|(_, _, r)| passes(r)) {
            met.apps.extend(*app);
            met.unmeasured |= !measured;
        }
        let met = Rc::new(met);
        *self.met.borrow_mut() = Some((OwnedRead::of(read), met.clone()));
        met
    }
}

/// A served row whose columns outside `measured` rest on the unmeasured assumption, or, when `tie` (the install order of
/// an app is not known), are unknown so that a read of one refuses.
fn unmeasured_columns(t: &TableDef, mut e: Entry, measured: &[u32], tie: bool) -> Entry {
    if tie {
        unknown_unmeasured(
            t,
            &mut e.row,
            measured,
            "a read while the install order of an app is not known",
        );
        e
    } else {
        e.assuming(Assumption::ProviderTablesInInstallUnmeasured)
    }
}

/// Whether `read` filters on a column outside `measured` (field ids): a shape the probe did not measure.
fn filters_unmeasured(t: &TableDef, read: &Read<'_>, measured: &[u32]) -> bool {
    match read {
        Read::Key(_) => false,
        Read::Filtered(filters) => filters.iter().any(|f| !measured.iter().any(|&c| pos(t, c) == f.field)),
    }
}

/// A read in an install session whose shape the probe did not measure: main's provider answers it (`None`) and the read
/// touches everything, as one outside an install session (owner 2026-11-30), marking `assumed` when the shape rests on
/// one here (`provider-tables-in-install-unmeasured`; FK3 rests on main's `feature-key-enabled-modify`).
fn mains_answer(store: &MemStore, t: &TableDef, assumed: Option<Assumption>) -> Option<Listed> {
    if let Some(a) = assumed {
        assume(a);
    }
    store.footprint_served_read(t.object, None);
    None
}

impl crate::Session {
    /// The value of field `pos` of `rec`, a field that holds an unknown value: in an install session whose install order
    /// of an app is not known (a tie), a column the probe did not measure of a served CodeUnit Metadata or Feature Key row
    /// gets main's answer, the value and footprint of a read outside an install session (`install_read_as_main`: the
    /// install's footprint touches everything, as on main, so the tie analysis decides as on main; owner 2026-11-30, no new
    /// refusal of a shape main runs). Only when the buffer still holds the row it read (its primary key equals the row it
    /// last read, and no other record's fields went into it). Every other unknown value is refused with its reason.
    pub(crate) fn held_back_field(&mut self, rec: &Rec, pos: usize) -> Result<Value, Signal> {
        let why = match &rec.borrow().fields[pos] {
            Value::Unknown(why) => why.to_string(),
            v => return Ok(v.clone()),
        };
        let t = self.table(rec)?;
        let measured = match self.engine.program.objects[t.object as usize]
            .id
            .and_then(al_builtins::platform::virtual_table)
        {
            Some(Virtual::CodeunitMetadata) => CODEUNIT_METADATA_MEASURED,
            Some(Virtual::FeatureKey) => FEATURE_KEY_MEASURED,
            _ => return unsupported(why),
        };
        let tie = {
            let view = self.events.event_stats.install_view.borrow();
            view.installing.is_some() && !view.order_unknown.is_empty()
        };
        let pk = {
            let r = rec.borrow();
            let pk = t.primary_key(&r.fields);
            let same_row = r
                .position
                .as_deref()
                .is_some_and(|at| at.len() == pk.len() && at.iter().zip(&pk).all(|(a, b)| a.identical(b)));
            (tie && same_row && !r.temporary && !r.fields_from_other && !measured.contains(&t.fields[pos].id))
                .then_some(pk)
        };
        let Some(pk) = pk else {
            return unsupported(why);
        };
        let cx = self.cx_for(rec, &t)?;
        let stats = self.events.event_stats.clone();
        stats.install_read_as_main.set(true);
        let row = al_data::Store::get(&self.store, &cx, &t, &pk);
        stats.install_read_as_main.set(false);
        match row?.map(|r| r[pos].clone()) {
            Some(Value::Unknown(main_why)) => unsupported(main_why.to_string()),
            Some(v) => Ok(v),
            None => unsupported(why),
        }
    }
}
