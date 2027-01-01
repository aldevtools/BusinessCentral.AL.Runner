//! Which media and media sets the stored rows hold, for `Media.FindOrphans` and `MediaSet.FindOrphans`
//! (al-builtins `media_orphans`; streams/media/Y48FindOrphans.al:229-410). Every table with a Media or
//! MediaSet field is read in every company; a temporary record holds nothing here (:378-391 FO_TemporaryHolder).

use crate::Session;
use al_builtins::library_kind::LibraryKind;
use al_builtins::media_orphans::MediaHolders;
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::AccessContext;
use std::sync::Arc;

/// A table that can hold Media, with its (field position, is a MediaSet) pairs.
type HolderTable = (Arc<al_data::TableDef>, Vec<(usize, bool)>);

/// The answers of [`Session::holder_tables`].
struct HolderTables {
    all: Arc<[HolderTable]>,
    /// The tables with a MediaSet field, with those fields alone.
    sets: Arc<[HolderTable]>,
}

impl HolderTables {
    fn of(engine: &crate::Engine) -> Self {
        let mut all = Vec::new();
        for t in engine.tables.iter().flatten() {
            let fields: Vec<(usize, bool)> = t
                .fields
                .iter()
                .enumerate()
                .filter_map(|(i, f)| match f.ty {
                    RtType::Library(LibraryKind::Media) => Some((i, false)),
                    RtType::Library(LibraryKind::MediaSet) => Some((i, true)),
                    _ => None,
                })
                .collect();
            if fields.is_empty() {
                continue;
            }
            let o = &engine.program.objects[t.object as usize];
            let provider = o.id.and_then(al_builtins::platform::provider);
            let unprovided = provider.is_none()
                && engine.program.apps.get(o.app as usize).is_some_and(|a| {
                    a.id.eq_ignore_ascii_case(crate::platform::objects::al_sema_platform_app_id())
                });
            let virtual_rows = matches!(provider, Some(al_builtins::platform::Provider::Virtual(_)));
            if !(unprovided || virtual_rows) {
                all.push((t.clone(), fields));
            }
        }
        let sets = all.iter().filter_map(|(t, fields)| {
            let sets: Vec<_> = fields.iter().copied().filter(|&(_, set)| set).collect();
            (!sets.is_empty()).then(|| (t.clone(), sets))
        });
        let sets = sets.collect();
        HolderTables { all: all.into(), sets }
    }
}

impl Session {
    pub(crate) fn media_holders_impl(&mut self) -> Result<MediaHolders, Signal> {
        self.media_holders(true, false)
    }

    /// The Media and MediaSet values the stored rows of every table hold, in every company (`all_companies`) or in the
    /// session's company alone (a company's Tenant Media Set rows are its own: corpus PR 2262 `Holders_OtherCompany`).
    /// `sets_only`: the MediaSet fields alone (a table with only a Media field cannot hold a set and is not read).
    pub(crate) fn media_holders(&mut self, all_companies: bool, sets_only: bool) -> Result<MediaHolders, Signal> {
        let companies = self.company_names(all_companies)?;
        let mut held = MediaHolders::default();
        for (t, fields) in self.holder_tables(sets_only).iter() {
            if let Some(refusal) = self.holders_refusal(t) {
                return Err(refusal);
            }
            let scan_in: Vec<&String> = if t.per_company {
                companies.iter().collect()
            } else {
                vec![&companies[0]]
            };
            for company in scan_in {
                let cx = AccessContext {
                    company: company.as_str().into(),
                    user: self.cx.user.clone(),
                };
                for row in self.all_rows(&cx, t)? {
                    for &(i, set) in fields {
                        if let Some(Value::Guid(g)) = row.get(i)
                            && *g != [0; 16]
                        {
                            if set {
                                held.sets.insert(*g)
                            } else {
                                held.media.insert(*g)
                            };
                        }
                    }
                }
            }
        }
        Ok(held)
    }

    /// The session's company, and with `all_companies` every other one after it.
    pub(crate) fn company_names(&mut self, all_companies: bool) -> Result<Vec<String>, Signal> {
        let mut companies = vec![self.cx.company.to_string()];
        if let Some(ct) = self.company_table().filter(|_| all_companies) {
            for row in self.all_rows(&self.cx.clone(), &ct)? {
                if let Some(Value::Text(n) | Value::Code(n)) = row.first()
                    && !companies.iter().any(|c| c == &**n)
                {
                    companies.push(n.to_string());
                }
            }
        }
        Ok(companies)
    }

    /// Every table whose stored rows can hold Media or a MediaSet, with its (field position, is a MediaSet) pairs. A platform
    /// table nothing provides cannot be written, so it holds nothing (its reads are refused); the rows of a virtual one are
    /// the platform's lists (a report layout's media is no Tenant Media row). The list depends on the program only, so it is
    /// made once per engine: a write that lets go of a media asks for it once per row.
    pub(crate) fn holder_tables(&self, sets_only: bool) -> Arc<[HolderTable]> {
        let made = self.engine.derived(|| HolderTables::of(&self.engine));
        if sets_only { made.sets.clone() } else { made.all.clone() }
    }

    /// The refusal of a scan of the rows of `t`: they are not known (install) or could not be created.
    fn holders_refusal(&self, t: &al_data::TableDef) -> Option<Signal> {
        if let Some(why) = self.install_unknown(t.object) {
            return Some(Signal::unsupported(format!(
                "FindOrphans: the rows of {} are not known ({why})",
                t.name
            )));
        }
        self.is_unseeded(t).then(|| {
            Signal::unsupported(format!(
                "FindOrphans: the rows of {} could not be created (ADR-013 decision 5){}",
                t.name,
                self.unseeded_cause(t)
            ))
        })
    }

    /// `media_holders(_, sets_only)` finds the rows of every table it reads (it refuses none): for a caller that decides
    /// before it scans.
    pub(crate) fn holders_known(&self, sets_only: bool) -> bool {
        self.holder_tables(sets_only)
            .iter()
            .all(|(t, _)| self.holders_refusal(t).is_none())
    }
}
