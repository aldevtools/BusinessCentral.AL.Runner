//! The rows of the apps installed in the session, for the platform tables that list objects per app: AllObj
//! (2000000038), AllObjWithCaption (2000000058) and CodeUnit Metadata (2000000137); and Feature Key (2000000211), whose
//! rows name no app. One listing serves every session: the test session's, without the rows of the apps the session
//! has not installed. In the test session every app is installed, so it is the whole listing. In an app's install
//! session (the install view names the installing app, `Session::set_installing_app`: its install code per company and
//! per database, and every subscriber that runs there) the installing app and the apps installed before it are; the
//! apps not installed yet (`InstallView::not_installed`) are left out.
//!
//! Measured, none pinned yet (assumption `install-platform-tables-as-session`, ADR-079 amendment 3):
//! - corpus PR 1608 (Y79InstallUnrelated.al AoCheck :751-797): AllObj and AllObjWithCaption list every object of the
//!   installing app and of the apps installed before it, with the test session's App Package ID, and no Table, TableData
//!   or Codeunit row of an app installed later;
//! - corpus PR 1756 (AllObjInstallColumns.al): every column of a Table or TableData row is the test session's;
//! - corpus PR 1760 (AllObjInstallColumns.al CheckCu :485-576): the lookup FlowFields into Codeunit rows of AllObjWithCaption
//!   read by CalcFields are the test session's, and empty for an app installed later;
//! - corpus PR 1730 (CmFkInstallTests.al :425-640): CodeUnit Metadata lists the installing app and the apps installed
//!   before it, none installed later, with the test session's values; Feature Key has the test session's rows in every
//!   install session;
//! - corpus PR 1752 (CmFkInstallUnmeasured.al): the other CodeUnit Metadata and Feature Key columns are the test session's,
//!   read and as filters.
//!
//! A row whose values are not known (a poisoned row) stays in the listing and refuses a read that touches it, as in the
//! test session. A session with apps held back and no installing app (the Legacy lane's company build) keeps the whole
//! listing: no probe measures it.
//!
//! Entry point: `Providers::of_installed_apps`.

use super::mat::Mat;
use super::{Listed, Providers, Virtual};
use crate::platform::pos;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Value;
use al_data::StoreError;
use al_data::TableDef;
use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

/// The column of a listed table that names a row's app, and whether it holds the app's package id
/// (`ids::package_id`) or its id; `None` for Feature Key, whose rows name no app.
struct AppColumn {
    col: u32,
    by_package: bool,
}

/// The tables measured in an install session, with the column that names a row's app.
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

/// The listing of one table for one set of apps not installed: it is worked out once per install, not per read.
pub(super) struct InstalledListing {
    not_installed: BTreeSet<u32>,
    listed: Listed,
}

impl Providers {
    /// `all`, the test session's listing of `t`, as the session sees it: without the rows of the apps it has not
    /// installed. Every table but the four above, and every session but an install session, gets `all` unchanged.
    pub(super) fn of_installed_apps(&self, t: &TableDef, kind: Virtual, all: Listed) -> Result<Listed, StoreError> {
        let Some(app_col) = app_column(kind) else {
            return Ok(all);
        };
        let view = self.events.install_view.borrow();
        if view.installing.is_none() {
            return Ok(all);
        }
        assume(Assumption::InstallPlatformTablesAsSession);
        let Some(app_col) = app_col else {
            return Ok(all);
        };
        let mut cache = self.installed_listed.borrow_mut();
        if let Some(c) = cache.get(&kind)
            && c.not_installed == view.not_installed
        {
            return Ok(c.listed.clone());
        }
        let listed = self
            .without_apps(t, &all, &app_col, &view.not_installed)?
            .unwrap_or(all);
        cache.insert(
            kind,
            InstalledListing {
                not_installed: view.not_installed.clone(),
                listed: listed.clone(),
            },
        );
        Ok(listed)
    }

    /// `all` without the rows whose app column names one of `apps`; `None` when no row does. Refused when the table
    /// declares no app column: the rows cannot be told apart then. Each kept row keeps the
    /// marks of its entry in `all`.
    fn without_apps(
        &self,
        t: &TableDef,
        all: &Listed,
        app_col: &AppColumn,
        apps: &BTreeSet<u32>,
    ) -> Result<Option<Listed>, StoreError> {
        if apps.is_empty() {
            return Ok(None);
        }
        let keys = self.app_keys(app_col.by_package);
        let at = pos(t, app_col.col)?;
        let left_out = |r: &al_data::Row| match &r[at] {
            Value::Guid(key) => keys.get(key).is_some_and(|a| apps.contains(a)),
            _ => false,
        };
        let rows: Vec<&al_data::Row> = (0..).map_while(|i| all.row_at(i)).collect();
        let kept: Vec<&al_data::Row> = rows.iter().copied().filter(|r| !left_out(r)).collect();
        if kept.len() == rows.len() {
            return Ok(None);
        }
        let entries = kept
            .into_iter()
            .filter_map(|r| all.entry_of(t, &t.primary_key(r)))
            .collect();
        // Entries of a list, marked already.
        Ok(Some(Listed::Own(Rc::new(Mat::new(t, entries)))))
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
}
