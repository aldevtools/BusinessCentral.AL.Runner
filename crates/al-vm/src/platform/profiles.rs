//! The All Profile table (2000000178): the profiles the apps declare, and the tenant's own.
//!
//! The table is stored. A session seeds one row per `profile` object of every loaded app, and AL may
//! insert, change and delete tenant-owned rows like any stored row. The platform's own rules on the
//! rows of installed apps are native triggers (below).
//!
//! Pinned by corpus:"Test All Profile Table" and corpus:"Test Copy Profile":
//! - an app's profile is a row of Scope `Tenant` under the app's id (Scope `System` is empty:
//!   corpus:"Test All Profile Table"/AllProfile_ScopeSystem_IsEmpty, corpus:"Test All Profile Table"/AllProfile_GetOnUndeclaredProfileId_Fails), with the declared `Caption`, the declared `ProfileDescription`
//!   as "Description" (a profile that declares only `Description` has an empty one: corpus:"Test All Profile Table"/AllProfile_ProfileDeclaringLegacyDescription_HasEmptyDescription), the page
//!   id of its `RoleCenter`, `Enabled`, `Promoted` and the app's name;
//! - a row of an installed app cannot be deleted (`Cannot delete '<id>' profile from an Installed
//!   Application.`, corpus:"Test All Profile Table"/AllProfile_GetOnUndeclaredProfileId_Fails, corpus:"Test All Profile Table"/AllProfile_DeleteAppOwnedProfile_RaisesCannotDeleteFromInstalledApplication), and a rename that changes the key of such a row, or moves a tenant
//!   row onto an installed app's id, is refused with `Cannot modify the Scope, Profile ID, or
//!   RoleCenter fields on the <new id> profile because it is part of an installed app.` (corpus:"Test All Profile Table"/AllProfile_DeleteAppOwnedProfile_RaisesCannotDeleteFromInstalledApplication, corpus:"Test All Profile Table"/AllProfile_RenameAppOwnedProfile_IsRefused, corpus:"Test All Profile Table"/AllProfile_RenameAppOwnedProfileToItsOwnKey_Succeeds);
//!   a rename onto the row's own key succeeds (:150-166);
//! - a tenant-owned row (empty App ID) can be inserted, read back and deleted (:200-232).
//!
//! A profile extension that declares `Enabled` decides the column (Y88PageProbes.al:239-247, corpus:"LT U Page Props Tests"/ProfileExtension_EnabledFalse_ProfileLookup).
//!
//! Not pinned, so documented defaults or refused columns: `Enabled` of a profile that does not declare
//! it (true, the AL default), `Caption` of a profile that declares none (its name), "Use Comments"
//! and the other obsolete columns (not read).

use crate::Session;
use crate::platform::cell;
use crate::platform::pos;
use crate::platform::set;
use al_builtins::native::{AlError, Ctx, Signal};
use al_builtins::value::Value;
use al_data::{Store, TableDef};

pub(crate) const ALL_PROFILE: u32 = 2_000_000_178;
/// Tenant Profile Page Metadata: App ID (1), Profile ID (2), Page ID (3), ...
pub(crate) const TENANT_PROFILE_PAGE_METADATA: u32 = 2_000_000_187;

/// The Tenant Profile Page Metadata table and some of its rows.
type PageMetadataRows = (std::sync::Arc<TableDef>, Vec<Vec<Value>>);

fn text_of_literal(v: &str) -> Option<String> {
    super::objects::string_lit(v)
}

impl Session {
    /// One All Profile row per profile object of the program: the rows worked out once per engine
    /// ([`Self::profile_seed_rows`]), each with a SystemId of this session.
    pub(super) fn seed_profiles(&mut self, t: &TableDef, rows: &[al_data::Row]) -> bool {
        let system_id = t.fields.iter().position(|f| f.id == 2_000_000_000);
        for row in rows {
            let mut r = row.clone();
            if let Some(p) = system_id {
                r[p] = Value::Guid(self.new_guid());
            }
            self.store_seed(t, r);
        }
        !rows.is_empty()
    }

    /// The All Profile rows of the program without their SystemId. They depend on the program only, so a session clones them
    /// (`Engine::seed_rows`) instead of working them out again.
    pub(super) fn profile_seed_rows(&self, t: &TableDef) -> Vec<al_data::Row> {
        let engine = self.engine.clone();
        // Which profiles get a row, and the role center page each names, depend on the program
        // only: found once per engine, not by every session scanning every object for each profile.
        let seeds = engine.profile_seeds.get_or_init(|| profile_seeds(&engine.program));
        let mut out = Vec::with_capacity(seeds.len());
        for &(oi, role_center_id, enabled) in seeds {
            let o = &engine.program.objects[oi];
            let prop = |n: &str| super::objects::prop(o, n);
            let app = engine.program.apps.get(o.app as usize);
            let owner = app
                .and_then(|a| al_builtins::ops::parse_guid(&a.id))
                .filter(|_| !app.is_some_and(|a| a.id.eq_ignore_ascii_case(super::objects::al_sema_platform_app_id())))
                .unwrap_or([0; 16]);
            let mut r = super::blank(t);
            set!(r, t, 1, super::option(t, 1, 1));
            set!(r, t, 2, Value::Guid(owner));
            set!(r, t, 3, Value::Code(o.name.to_uppercase().chars().take(30).collect()));
            // A ProfileDescriptionML gives the Description per session language (codeunits/procedures/XObjectProps.al:
            // 365-400), which one stored row cannot hold: refused when read.
            set!(
                r,
                t,
                4,
                if prop("ProfileDescription").is_none() && prop("ProfileDescriptionML").is_some() {
                    Value::Unknown("All Profile: the Description of a profile that declares ProfileDescriptionML depends on the session language (not modelled)".into())
                } else {
                    Value::Text(
                        prop("ProfileDescription")
                            .and_then(text_of_literal)
                            .unwrap_or_default()
                            .into(),
                    )
                }
            );
            set!(r, t, 5, Value::Integer(role_center_id));
            set!(
                r,
                t,
                6,
                Value::Boolean(prop("DefaultRoleCenter").is_some_and(super::objects::truthy))
            );
            set!(
                r,
                t,
                14,
                Value::Text(app.map(|a| a.name.clone()).unwrap_or_default().into())
            );
            set!(r, t, 15, Value::Boolean(enabled));
            set!(
                r,
                t,
                16,
                Value::Text(
                    prop("Caption")
                        .and_then(text_of_literal)
                        .unwrap_or_else(|| o.name.clone())
                        .chars()
                        .take(100)
                        .collect(),
                )
            );
            set!(
                r,
                t,
                17,
                Value::Boolean(prop("Promoted").is_some_and(super::objects::truthy))
            );
            // A seed Tenant Profile Setting of the profile sets these two (profile_settings.rs).
            if let Some((default, disable)) =
                self.seeded_profile_setting(cell(t, &r, 2).unwrap_or(&Value::Null), &o.name)
            {
                set!(r, t, 6, Value::Boolean(default));
                set!(r, t, 13, Value::Boolean(disable));
            }
            out.push(r);
        }
        out
    }

    pub(crate) fn is_profile_row(&self, t: &TableDef, temporary: bool) -> bool {
        !temporary && self.engine.program.objects[t.object as usize].id == Some(ALL_PROFILE)
    }

    /// The Tenant Profile Page Metadata table and the rows of profile `profile_id` under app `app` (a store scan).
    fn page_metadata_rows(&self, app: &Value, profile_id: &Value) -> Result<Option<PageMetadataRows>, Signal> {
        let Some(oi) = self
            .engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.kind == al_ir::ObjKind::Table && o.id == Some(TENANT_PROFILE_PAGE_METADATA))
        else {
            return Ok(None);
        };
        let Some(m) = self.engine.tables[oi].clone() else {
            return Ok(None);
        };
        let cx = self.cx.clone();
        let mut filters = Vec::new();
        for (id, v) in [(1, app), (2, profile_id)] {
            let field = pos(&m, id)?;
            filters.push(al_builtins::filter::FieldFilter {
                equal_ends: None,
                lang: al_builtins::filter::filter_language(),
                field,
                expr: al_builtins::filter::FilterExpr::Eq(al_builtins::ops::convert(v.clone(), &m.fields[field].ty)?),
                group: 0,
            });
        }
        let mut rows = Vec::new();
        let mut after: Option<Vec<Value>> = None;
        loop {
            let scan = al_data::Scan {
                key: 0,
                filters: &filters,
                ascending: true,
                after: after.as_deref(),
            };
            let Some(row) = self
                .store
                .next(&cx, &m, &scan)
                .map_err(|e| Signal::unsupported(format!("{e}")))?
            else {
                break;
            };
            after = Some(al_data::position(&m, 0, &row));
            rows.push(row);
        }
        Ok(Some((m, rows)))
    }

    /// After a rename of an All Profile row: the Tenant Profile Page Metadata rows of a tenant profile (empty App ID) follow
    /// it to the new Profile ID, the rows of another profile stay (corpus:"Test Tenant Profile Rename":
    /// 83-118). Rows of a profile whose rename is not of that shape are not pinned: refused.
    pub(crate) fn profile_after_rename(&mut self, t: &TableDef, old: &[Value], new: &[Value]) -> Result<(), Signal> {
        let (scope, app, id) = (pos(t, 1)?, pos(t, 2)?, pos(t, 3)?);
        let Some((m, rows)) = self.page_metadata_rows(&old[app], &old[id])? else {
            return Ok(());
        };
        if rows.is_empty() {
            return Ok(());
        }
        let tenant = |r: &[Value]| matches!(&r[scope], Value::Option(1, _)) && is_empty_guid(&r[app]);
        if !tenant(old) || !tenant(new) {
            return Err(Signal::Unsupported(
                "Rename of a profile that has Tenant Profile Page Metadata, other than of a tenant profile: not pinned"
                    .into(),
            ));
        }
        let cx = self.cx.clone();
        let target = pos(&m, 2)?;
        let new_id = al_builtins::ops::convert(new[id].clone(), &m.fields[target].ty)?;
        for row in rows {
            let old_pk = m.primary_key(&row);
            let mut changed = row.clone();
            changed[target] = new_id.clone();
            match self
                .store
                .rename(&cx, &m, &old_pk, changed)
                .map_err(|e| Signal::unsupported(format!("{e}")))?
            {
                al_data::RenameOutcome::Renamed => {}
                _ => {
                    return Err(Signal::Unsupported(
                        "Rename of a profile: its Tenant Profile Page Metadata collides with an existing row (not pinned)".into(),
                    ));
                }
            }
        }
        Ok(())
    }

    /// An Insert of Tenant Profile Page Metadata with an empty Profile ID raises an uncatchable error on the tier
    /// (the file header of corpus:"PZ Platform Survey"): refused.
    pub(crate) fn page_metadata_before_insert(&self, t: &TableDef, row: &[Value]) -> Result<(), Signal> {
        if self.engine.program.objects[t.object as usize].id == Some(TENANT_PROFILE_PAGE_METADATA)
            && al_builtins::native::text_of(&row[pos(t, 2)?]).is_some_and(|s| s.trim().is_empty())
        {
            return Err(Signal::Unsupported(
                "Insert of Tenant Profile Page Metadata with an empty Profile ID: the tier raises an uncatchable error"
                    .into(),
            ));
        }
        Ok(())
    }

    /// A row that an installed app declares cannot be deleted. What a Delete of a tenant row that still has Tenant Profile
    /// Page Metadata does to those rows is not pinned: refused.
    pub(crate) fn profile_before_delete(&self, t: &TableDef, row: &[Value]) -> Result<(), Signal> {
        if is_empty_guid(&row[pos(t, 2)?]) {
            if self
                .page_metadata_rows(&row[pos(t, 2)?], &row[pos(t, 3)?])?
                .is_some_and(|(_, r)| !r.is_empty())
            {
                return Err(Signal::Unsupported(
                    "Delete of a profile that has Tenant Profile Page Metadata: what happens to those rows is not pinned".into(),
                ));
            }
            return Ok(());
        }
        Err(error(format!(
            "Cannot delete '{}' profile from an Installed Application.",
            text(&row[pos(t, 3)?])
        )))
    }

    /// A rename that changes the key of an installed app's row, or puts a tenant row under an app's id,
    /// is refused; a rename onto the row's own key is not.
    pub(crate) fn profile_before_rename(&self, t: &TableDef, old: &[Value], new: &[Value]) -> Result<(), Signal> {
        let key = [pos(t, 1)?, pos(t, 2)?, pos(t, 3)?];
        let same = key
            .iter()
            .all(|&k| al_builtins::ops::compare(&old[k], &new[k]).is_ok_and(|o| o.is_eq()));
        if same || (is_empty_guid(&old[pos(t, 2)?]) && is_empty_guid(&new[pos(t, 2)?])) {
            return Ok(());
        }
        Err(error(format!(
            "Cannot modify the Scope, Profile ID, or RoleCenter fields on the {} profile because it is part of an installed app.",
            text(&new[pos(t, 3)?])
        )))
    }
}

fn is_empty_guid(v: &Value) -> bool {
    matches!(v, Value::Guid(g) if *g == [0; 16])
}

fn text(v: &Value) -> String {
    al_builtins::native::text_of(v).unwrap_or_default().to_string()
}

/// The error the server raises from the table trigger. Its code is not pinned.
fn error(message: String) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: "Dialog".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The profile objects that get an All Profile row, as (object index, id of the page named as the
/// role center; 0 for none, and the Enabled column). A profile whose role center name is not exactly one page gets no row:
/// the row would be wrong.
///
/// The Enabled column is the profile's own `Enabled` (true when undeclared), over which a profile extension that declares
/// `Enabled` wins, the last one in object order; an extension that declares only a Caption changes nothing
/// (testpage/Y88PageProbes.al:239-247, Y88_Profile_EnabledForms; corpus:"LT U Page Props Tests"/ProfileExtension_EnabledFalse_ProfileLookup,
/// an extension false over a true profile). It depends on the program only, so it is worked out here once, not by each
/// session scanning every object for each profile.
pub(crate) fn profile_seeds(program: &al_ir::Program) -> Vec<(usize, i32, bool)> {
    let mut extension_enabled: std::collections::HashMap<String, bool> = std::collections::HashMap::new();
    for e in program.objects.heads() {
        let Some(target) = super::objects::prop(e, al_ir::EXTENDS_PROFILE) else {
            continue;
        };
        if let Some(v) = super::objects::prop(e, "Enabled") {
            extension_enabled.insert(target.to_ascii_lowercase(), super::objects::truthy(v));
        }
    }
    let mut pages: std::collections::HashMap<String, Vec<u32>> = std::collections::HashMap::new();
    for p in program.objects.heads() {
        if let (true, Some(id)) = (p.kind == al_ir::ObjKind::Page, p.id) {
            pages.entry(p.name.to_ascii_lowercase()).or_default().push(id);
        }
    }
    let mut out = Vec::new();
    for (oi, o) in program.objects.heads().iter().enumerate() {
        if o.kind != al_ir::ObjKind::Profile {
            continue;
        }
        // `RoleCenter = 9006;` names the page by id (Base Application's profiles do), `RoleCenter = Name;` by name.
        let role_center = o
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("RoleCenter"))
            .map(|(_, v)| v.trim())
            .map(|v| match v.trim().parse::<u32>() {
                Ok(id) => vec![id],
                Err(_) => {
                    let want = super::objects::ident(v).to_ascii_lowercase();
                    pages.get(&want).cloned().unwrap_or_default()
                }
            });
        let enabled = extension_enabled
            .get(&o.name.to_ascii_lowercase())
            .copied()
            .unwrap_or_else(|| super::objects::prop(o, "Enabled").is_none_or(super::objects::truthy));
        match role_center.as_deref() {
            None => out.push((oi, 0, enabled)),
            Some([id]) => out.push((oi, *id as i32, enabled)),
            Some(_) => {}
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_sema::workspace::AppSource;

    /// The Enabled value of each seed is worked out with the seeds, once per program: a profile's own `Enabled` (true when
    /// undeclared), over which the last extension that declares `Enabled` wins (profile_extension_enabled.rs pins it
    /// through the table; this pins that the seeds carry it, so a session does not rescan every object per profile).
    #[test]
    fn seeds_carry_the_enabled_value() {
        let src = r#"
profile "P Off" { RoleCenter = 9006; Enabled = false; }
profile "P Off Ext On" { RoleCenter = 9006; Enabled = false; }
profileextension "X On" extends "P Off Ext On" { Enabled = true; }
profile "P On Ext Off" { RoleCenter = 9006; }
profileextension "X Off" extends "p on ext off" { Enabled = false; }
profile "P On Caption Ext" { RoleCenter = 9006; Enabled = true; }
profileextension "X Cap" extends "P On Caption Ext" { Caption = 'c'; }
profile "P Two Ext" { RoleCenter = 9006; }
profileextension "X Two A" extends "P Two Ext" { Enabled = false; }
profileextension "X Two B" extends "P Two Ext" { Enabled = true; }
"#;
        let (ws, l) = al_sema::lower::compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), src.into())],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let got: Vec<(String, bool)> = profile_seeds(&l.program)
            .into_iter()
            .map(|(oi, _, enabled)| (l.program.objects[oi].name.clone(), enabled))
            .collect();
        let want = [
            ("P Off", false),
            ("P Off Ext On", true),
            ("P On Ext Off", false),
            ("P On Caption Ext", true),
            ("P Two Ext", true),
        ];
        assert_eq!(got, want.map(|(n, e)| (n.to_string(), e)));
    }
}
