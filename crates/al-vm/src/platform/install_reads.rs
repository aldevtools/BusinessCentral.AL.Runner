//! CodeUnit Metadata (2000000137), Feature Key (2000000211), AllObj (2000000038) and AllObjWithCaption (2000000058) read in
//! an app's install session: the session whose install view names the installing app (`InstallView::installing`, set by
//! `Session::set_installing_app` for the install code of one app, per company and per database, and every subscriber that
//! runs there). The one owner of what these tables show there and of what such a read counts for in the install footprint
//! (`install_footprint.rs`).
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
//! And by corpus PR 1608 (merged 2026-11-30, 047751c5, not yet pinned: assumption `allobj-in-install`),
//! tests/al-language/install-upgrade/install-triggers/Y79InstallUnrelated.al AoCheck :751-797 ([`ALL_OBJ`]): AllObj and
//! AllObjWithCaption list every object of the installing app and of the apps installed before it, in both install orders
//! of two apps with no dependency path, with the test session's App Package ID, and no Table, TableData or Codeunit row of
//! an app installed later.
//!
//! So a read of CodeUnit Metadata, AllObj or AllObjWithCaption observes the presence of exactly the apps whose rows pass
//! its key or filters in the test session's listing, and a Feature Key read observes no app: each read notes that to the
//! store's footprint (`MemStore::footprint_served_read`). The shapes the probes do not measure keep the answer and the
//! footprint of a read outside an install session (owner 2026-11-30: no new refusal of a shape main runs; assumption
//! `provider-tables-in-install-unmeasured`, except FK3): a filter on a column the probe did not read, a read whose key or
//! filters could keep a row of no loaded app (the platform's objects), a row the probe did not measure in its app's state
//! ([`Spec::states`]), and a Feature Key read after a Modify (FK3, which rests on `feature-key-enabled-modify`). A served
//! row holds the test session's values in the columns the probe did not read, and marks the unmeasured assumption when a
//! read keeps it (a later read of such a column cannot be told apart). While the install order of an app is not known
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

/// The Feature Key columns CmFkInstallTests.al reads in an install session: ID, Enabled.
const FEATURE_KEY_MEASURED: &[u32] = &[1, 2];

/// How the probe of one provider table measured its rows in an install session.
struct Spec {
    /// The columns the probe filtered on and read of every row: a filter on another column keeps main's answer, and a
    /// served row's other columns rest on `provider-tables-in-install-unmeasured` (or are unknown while the install order
    /// of an app is not known).
    measured: &'static [u32],
    /// The object types (column 1) of the rows the probe read in every column, in each state of [`Spec::states`].
    whole_rows: &'static [i32],
    /// The column that names a row's app, and whether it holds the app's package id (`ids::package_id`) or its id.
    app_col: u32,
    by_package: bool,
    /// The states of a row's app the probe measured, each with the object types (column 1) of the rows it measured in
    /// that state; `None`: every row of an app in that state.
    states: &'static [(AppState, Option<&'static [i32]>)],
    served: Assumption,
}

/// CodeUnit Metadata (CmFkInstallTests.al, corpus PR 1730): ID, Name, TableNo, SubType and App ID; the rows of the
/// installing app, of an app installed before it and of one installed after it (CmFk_InstallA/B/D_PerCompany :425, :473,
/// :523). An app with no known install order to the installing one is not measured.
const CODEUNIT_METADATA: Spec = Spec {
    measured: &[1, 2, 3, 5, 6],
    whole_rows: &[],
    app_col: 6,
    by_package: false,
    states: &[
        (AppState::Installing, None),
        (AppState::Before, None),
        (AppState::After, None),
    ],
    served: Assumption::CodeunitMetadataInInstall,
};

/// AllObj and AllObjWithCaption (Y79InstallUnrelated.al AoCheck :751-797, corpus PR 1608): Object Type, Object ID and App
/// Package ID. Every object of the installing app and of an app installed before it is listed (TryCounts: the rows per App
/// Package ID are the test session's); the Table, TableData and Codeunit rows of an app installed after it are not
/// (AllObjRow, CaptionRow), its other rows are not measured. B and D have no dependency path, and both install orders are
/// measured: an app of unknown order is listed as installed before, and the read meets it (`footprint_served_read`), so
/// the order proof runs the other order too.
///
/// And by the AllObj columns probe (assumption `allobj-in-install`; AllObjInstallColumns.al): every column of the Table and
/// TableData rows of the installing app, of an app installed before it (Base Application's Contact too) and of the
/// platform's tables (AllObj, Company) is the test session's, in both tables, per company and per database; a Table or
/// TableData row of an app installed later is not there.
const ALL_OBJ: Spec = Spec {
    measured: &[1, 3, 60],
    whole_rows: &[TABLE_DATA, TABLE],
    app_col: 60,
    by_package: true,
    states: &[
        (AppState::Installing, None),
        (AppState::Before, None),
        (AppState::OrderUnknown, None),
        (AppState::After, Some(&[TABLE_DATA, TABLE, CODEUNIT])),
        (AppState::Platform, Some(&[TABLE_DATA, TABLE])),
    ],
    served: Assumption::AllobjInInstall,
};

/// The AllObj Object Type values (column 1) of a TableData, a Table and a Codeunit row.
const TABLE_DATA: i32 = 0;
const TABLE: i32 = 1;
const CODEUNIT: i32 = 5;

impl Spec {
    /// Whether the probe read column `col` of `row`, a row it measured.
    fn reads(&self, t: &TableDef, row: &[Value], col: u32) -> bool {
        self.measured.contains(&col) || self.whole_row(t, row)
    }

    /// Whether the probe read every column of `row`, a row it measured.
    fn whole_row(&self, t: &TableDef, row: &[Value]) -> bool {
        matches!(&row[pos(t, 1)], Value::Option(n, _) if self.whole_rows.contains(n))
    }
}

/// The probe's [`Spec`] of a provider table read in an install session (Feature Key has none: its rows name no app).
fn spec_of(kind: Virtual) -> Option<&'static Spec> {
    match kind {
        Virtual::CodeunitMetadata => Some(&CODEUNIT_METADATA),
        Virtual::AllObj | Virtual::AllObjWithCaption => Some(&ALL_OBJ),
        _ => None,
    }
}

/// Where a row's app stands to the install that runs.
#[derive(Clone, Copy, PartialEq)]
enum AppState {
    Installing,
    /// Installed before the installing app (a dependency, or an app installed earlier with no dependency path).
    Before,
    /// Not installed yet: its rows are left out.
    After,
    /// No dependency path to the installing app and no known install order.
    OrderUnknown,
    /// The platform's own objects (ids from 2000000000, `objects::platform_package`): no app's.
    Platform,
}

impl AppState {
    fn of(view: &InstallView, app: u32) -> AppState {
        if view.installing == Some(app) {
            AppState::Installing
        } else if view.not_installed.contains(&app) {
            AppState::After
        } else if view.order_unknown.contains(&app) {
            AppState::OrderUnknown
        } else {
            AppState::Before
        }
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
    /// The app (index in `Program::apps`) each value of the app column names; the platform's objects name none.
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
    /// One of those rows is one whose presence the probe did not measure: the read keeps main's answer.
    unmeasured: bool,
    /// The read keeps a row with a column the probe did not read ([`Spec::whole_rows`]).
    partial: bool,
    /// The listing that answers the read: `None`, the test session's (no row it keeps is left out, and every column of
    /// those rows is as there).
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
        let spec = spec_of(kind);
        if spec.is_none() && kind != Virtual::FeatureKey {
            return Ok(None);
        }
        if self.events.install_read_as_main.get() {
            return Ok(mains_answer(
                store,
                t,
                Some(Assumption::ProviderTablesInInstallUnmeasured),
            ));
        }
        let Some(spec) = spec else {
            return self.feature_key_install_listing(store, cx, t, &read);
        };
        let view = self.install_view();
        if view.installing.is_none() {
            store.footprint_served_read(t.object, None);
            return Ok(None);
        }
        if filters_unmeasured(t, &read, spec.measured) {
            return Ok(mains_answer(
                store,
                t,
                Some(Assumption::ProviderTablesInInstallUnmeasured),
            ));
        }
        let mut cache = self.install_listed.borrow_mut();
        let listing = match cache.entry(kind) {
            std::collections::hash_map::Entry::Occupied(e) => e.into_mut(),
            std::collections::hash_map::Entry::Vacant(e) => e.insert(InstallListing {
                full: self.listed(t, kind)?,
                apps: self.app_keys(spec.by_package),
                last: Vec::new(),
            }),
        };
        let met = listing.met(t, spec, &view, &read);
        if met.unmeasured {
            return Ok(mains_answer(
                store,
                t,
                Some(Assumption::ProviderTablesInInstallUnmeasured),
            ));
        }
        assume(spec.served);
        // A kept row holds the test session's values in the columns the probe did not read (unknown in a tie instead).
        if met.partial && view.order_unknown.is_empty() {
            assume(Assumption::ProviderTablesInInstallUnmeasured);
        }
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

    /// Feature Key in an install session: the test session's rows (`None` outside one, and for the shapes the probe does not
    /// measure).
    fn feature_key_install_listing(
        &self,
        store: &MemStore,
        cx: &AccessContext,
        t: &TableDef,
        read: &Read<'_>,
    ) -> Result<Option<Listed>, StoreError> {
        let view = self.install_view();
        if view.installing.is_none() {
            store.footprint_served_read(t.object, None);
            return Ok(None);
        }
        // A read after a Modify of Enabled (FK3) is not measured in an install session: it keeps main's provider
        // (the stored row, `feature-key-enabled-modify`) and main's footprint (owner 2026-11-30: no new refusal).
        if !store.stored_rows(cx, t).is_empty() {
            return Ok(mains_answer(store, t, None));
        }
        if filters_unmeasured(t, read, FEATURE_KEY_MEASURED) {
            return Ok(mains_answer(
                store,
                t,
                Some(Assumption::ProviderTablesInInstallUnmeasured),
            ));
        }
        assume(Assumption::FeatureKeyInInstall);
        store.footprint_served_read(t.object, Some(&BTreeSet::new()));
        Ok(Some(self.feature_key_in_install(t, !view.order_unknown.is_empty())))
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
            .map(|mut e| {
                if tie {
                    unknown_unmeasured(t, &mut e.row, FEATURE_KEY_MEASURED, TIE);
                    e
                } else {
                    e.assuming(Assumption::ProviderTablesInInstallUnmeasured)
                }
            })
            .collect();
        Listed::Own(Rc::new(Mat::new(t, entries)))
    }
}

/// Why a column the probe did not read is unknown while the install order of an app is not known (a tie): the footprint of
/// the read counts only the apps whose rows it keeps, so a later read of such a column would let a tie install stand that
/// main's footprint (everything) refuses.
const TIE: &str = "a read while the install order of an app is not known";

impl InstallListing {
    /// What `read` could keep of the test session's listing in `view`, and the listing that answers it. A read whose
    /// filters do not decide a row (a filter whose match is not pinned) keeps every row, and so does a scan of a listing
    /// with a poisoned row (its values are not known).
    fn met(&mut self, t: &TableDef, spec: &Spec, view: &InstallView, read: &Read<'_>) -> Rc<Met> {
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
            unmeasured: false,
            partial: false,
            own: None,
        };
        let mut left_out = false;
        for r in &kept {
            match r.and_then(|r| self.row_app(t, spec, view, r).map(|a| (a, r))) {
                Some(((app, state), r)) => {
                    met.apps.extend(app);
                    left_out |= state == AppState::After;
                    met.partial |= state != AppState::After && !spec.whole_row(t, r);
                }
                None => met.unmeasured = true,
            }
        }
        // While the install order of an app is not known, the columns the probe did not read are unknown (`TIE`); the
        // rows of an app not installed yet are left out. Only the kept rows are needed to answer the read.
        let tie = !view.order_unknown.is_empty();
        if !met.unmeasured && (left_out || (tie && met.partial)) {
            let entries = kept
                .iter()
                .flatten()
                .filter(|r| {
                    self.row_app(t, spec, view, r)
                        .is_some_and(|(_, s)| s != AppState::After)
                })
                .map(|r| {
                    let mut row = (*r).clone();
                    if tie && !spec.whole_row(t, r) {
                        unknown_unmeasured(t, &mut row, spec.measured, TIE);
                    }
                    Entry::ok(row)
                })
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

    /// The app of row `r` (none for the platform's own objects) and where it stands to the install, when the probe
    /// measured the presence of such a row (`spec`); `None` for a row of no loaded app other than the platform's objects
    /// and for a row the probe did not measure.
    fn row_app(&self, t: &TableDef, spec: &Spec, view: &InstallView, r: &Row) -> Option<(Option<u32>, AppState)> {
        let Value::Guid(key) = &r[pos(t, spec.app_col)] else {
            return None;
        };
        let (app, state) = match self.apps.get(key) {
            Some(&app) => (Some(app), AppState::of(view, app)),
            None if spec.by_package && *key == super::objects::platform_package() => (None, AppState::Platform),
            None => return None,
        };
        let (_, types) = spec.states.iter().find(|(s, _)| *s == state)?;
        match types {
            None => Some((app, state)),
            Some(types) => match &r[pos(t, 1)] {
                Value::Option(n, _) if types.contains(n) => Some((app, state)),
                _ => None,
            },
        }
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
    /// of an app is not known (a tie), a column the probe did not measure of a served CodeUnit Metadata, Feature Key, AllObj
    /// or AllObjWithCaption row ([`Spec::reads`]) gets main's answer, the value and footprint of a read outside an install
    /// session (`install_read_as_main`: the install's footprint touches everything, as on main, so the tie analysis decides
    /// as on main; owner 2026-11-30, no new refusal of a shape main runs). Only when the buffer still holds the row it read (its primary key equals the row it
    /// last read, and no other record's fields went into it). Every other unknown value is refused with its reason.
    pub(crate) fn held_back_field(&mut self, rec: &Rec, pos: usize) -> Result<Value, Signal> {
        let why = match &rec.borrow().fields[pos] {
            Value::Unknown(why) => why.to_string(),
            v => return Ok(v.clone()),
        };
        let t = self.table(rec)?;
        let Some(kind) = self.engine.program.objects[t.object as usize]
            .id
            .and_then(al_builtins::platform::virtual_table)
        else {
            return unsupported(why);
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
                .is_some_and(|at| crate::query_cache::same_rows(at, &pk));
            let col = t.fields[pos].id;
            let unmeasured = match spec_of(kind) {
                Some(spec) => !spec.reads(&t, &r.fields, col),
                None => kind == Virtual::FeatureKey && !FEATURE_KEY_MEASURED.contains(&col),
            };
            (tie && same_row && !r.temporary && !r.fields_from_other && unmeasured).then_some(pk)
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
