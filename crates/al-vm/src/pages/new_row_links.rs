//! What the SubPageLink of a part reads from a host row that is new and not stored yet: the row as it started, after the filters
//! stamped it and OnNewRecord ran (`PageState::draft_start`), when a measured action with `RunPageMode = Create` opened the page
//! (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_TargetLinesPart `lines:OnAfterGetCurrRecord [Order,]`,
//! corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_AllTogether `info:OnAfterGetCurrRecord [H2]`). What
//! the test typed since is not read. Every other new row links the blank value (`Session::link_filters`). On such a page a
//! SetValue also makes a part read again whose link holds a blank value, though the field it set is not in the link
//! (`Session::set_value_rereads_blank_link`).

use al_builtins::value::Value;
use al_ir as ir;

use super::{PageState, St, page_of};
use crate::Session;

/// The new row of the measured Create action that opened `p`, as it started, also after it was stored.
fn started_row(p: &PageState) -> Option<&Vec<Value>> {
    let measured = p.host.is_none() && p.create_action_filters.is_some();
    p.draft_start.as_ref().filter(|_| measured)
}

/// The value a part's link reads from field `field` of page `p`: `None` when the row of `p` is no new, unsaved host row or links
/// the blank value.
pub(super) fn started_value(p: &PageState, field: usize) -> Option<Value> {
    started_row(p).filter(|_| unsaved_host(p)).map(|row| row[field].clone())
}

/// Whether the row of `p` is a new host row that is not stored yet.
pub(super) fn unsaved_host(p: &PageState) -> bool {
    p.host.is_none() && p.draft && !p.draft_stored
}

impl Session {
    /// Whether the link of the part `control` of `host` reads host fields and each had a value other than blank when the new row
    /// of `host` started: the rows the part shows are not those of the blank key.
    pub(super) fn links_started_values(&self, host: &St, control: usize) -> bool {
        self.all_link_values(host, control, true).unwrap_or(false)
    }

    /// Whether a SetValue on the new row of `host` makes the part `control` read again though the field it set is not in the
    /// part's link: the part links a blank value. A part whose link values are all set reads only when one of them changes
    /// (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_AllTogetherSetValue: after `page:OnValidate` three `lines:OnAfterGetCurrRecord`).
    pub(super) fn set_value_rereads_blank_link(&self, host: &St, control: usize) -> bool {
        self.all_link_values(host, control, false)
            .is_some_and(|all_set| !all_set)
    }

    /// Whether every host field the link of the part `control` reads is other than blank, in the row as it started or, with
    /// `started` false and the row stored, in the row the page shows. `None`: a part that links no host field, one linked through
    /// a Provider, or a page no measured Create action opened.
    fn all_link_values(&self, host: &St, control: usize, started: bool) -> Option<bool> {
        let engine = self.engine();
        let p = host.borrow();
        let started_row = started_row(&p)?;
        let link = page_of(&engine, host).controls[control].part_link.as_ref()?;
        let rec = self.page_rec(host);
        let rec = rec.borrow();
        let table = engine.program.objects[rec.table as usize].table.as_ref()?;
        let fields: Vec<usize> = link.entries.iter().filter_map(ir::LinkEntry::host_field).collect();
        if link.provider.is_some() || fields.is_empty() {
            return None;
        }
        let shown = !started && !unsaved_host(&p);
        Some(fields.iter().all(|&f| {
            let value = if shown { &rec.fields[f] } else { &started_row[f] };
            let blank = Value::default_for(&table.fields[f].ty);
            !Self::same_values(std::slice::from_ref(value), std::slice::from_ref(&blank))
        }))
    }
}
