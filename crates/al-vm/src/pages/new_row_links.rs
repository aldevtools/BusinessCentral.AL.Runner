//! What the SubPageLink of a part reads from a host row that is new and not stored yet: the row as it started, after the filters
//! stamped it and OnNewRecord ran (`PageState::draft_start`), when a measured action with `RunPageMode = Create` opened the page
//! (corpus-pr3173 "Obs Cell" T02_Lines `lines:OnAfterGetCurrRecord [Order,]`, R00_Real `info:OnAfterGetCurrRecord [H2]`). What
//! the test typed since is not read. Every other new row links the blank value (`Session::link_filters`).

use al_builtins::value::Value;
use al_ir as ir;

use super::{PageState, St, page_of, unsupported};
use crate::{Session, Signal};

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
    /// SetValue on a new row with such a part: BC reads the empty parts once more after the control's OnValidate
    /// (corpus-pr3173 "Obs Cell" R04_RealSetLinked: three more `lines:OnAfterGetCurrRecord`). Not modelled: refused.
    pub(super) fn refuse_set_value_with_started_links(&self, st: &St) -> Result<(), Signal> {
        let linked = unsaved_host(&st.borrow())
            && st
                .borrow()
                .parts
                .iter()
                .any(|(control, part)| part.borrow().open && self.links_started_values(st, *control));
        if linked {
            return unsupported(
                "SetValue on the new row of a page an action opened with RunPageMode = Create, with a part linked to a value the row started with (the parts read again, not modelled)",
            );
        }
        Ok(())
    }

    /// Whether the link of the part `control` of `host` reads host fields and each had a value other than blank when the new row
    /// of `host` started: the rows the part shows are not those of the blank key.
    pub(super) fn links_started_values(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let p = host.borrow();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return false;
        };
        let Some(table) = engine.program.objects[self.page_rec(host).borrow().table as usize]
            .table
            .as_ref()
        else {
            return false;
        };
        let fields: Vec<usize> = link.entries.iter().filter_map(ir::LinkEntry::host_field).collect();
        let started = |f: &usize| {
            started_row(&p).is_some_and(|row| {
                let blank = Value::default_for(&table.fields[*f].ty);
                !Self::same_values(std::slice::from_ref(&row[*f]), std::slice::from_ref(&blank))
            })
        };
        link.provider.is_none() && !fields.is_empty() && fields.iter().all(started)
    }
}
