//! TestPage.OpenNew() of a NavigatePage whose OnOpenPage inserted the row Rec stands on (al-runner issue 7811): the page
//! shows that row as OpenEdit would, with no OnNewRecord, and a SetValue edits it instead of starting a new row.
//!
//! Pinned by pages/opennew-findrecord/OpenNewTempOnOpenPageRow.al (BC 27.5, 28.5, 29.0) on the pages it declares
//! (`pinned_page`): a temporary source with OnOpenPage alone (:64863, NavTemp_OpenNew_*), with the logging row triggers
//! (:64864, :363 NavTempLogged_OpenNew_SetValue_Close `C: `, then `M:Draft X:1:Draft`), a database source (:64866, :485
//! NavDb_OpenNew_SetValue_Close, the stored row edited) and two rows inserted, the page showing the last (:64867, :525
//! NavTempTwo_OpenNew_SetValue_Close `2`/`second`). A Card of the same shape keeps the new row of OpenNew (:407
//! CardTemp_OpenNew_SetValue_Close, `close_save_failed.rs`).
//!
//! Microsoft's SMTP Account Wizard shape (page properties and table triggers the probe's pages do not have) runs through
//! assumption `open-new-temp-navigate-page-edits-inserted-row` (`assumed_page`). Entry point: `open_new_on_onopenpage_row`
//! (by `load_first_row`).

use super::*;
use al_data::TableDef;

/// The own triggers of the probe's NavigatePages, each set exactly: :64863 and :64866, :64864, :64867.
pub(in crate::pages) const PINNED_TRIGGERS: [&[&str]; 3] = [
    &["onopenpage"],
    &[
        "onopenpage",
        "onnewrecord",
        "onaftergetcurrrecord",
        "oninsertrecord",
        "onmodifyrecord",
        "onclosepage",
    ],
    &["onopenpage", "onclosepage"],
];

/// The own triggers `triggers` of a page are, as a set, exactly one of `sets`.
pub(in crate::pages) fn triggers_one_of(triggers: &[(String, usize)], sets: &[&[&str]]) -> bool {
    let mut own: Vec<String> = triggers.iter().map(|(n, _)| n.to_ascii_lowercase()).collect();
    own.sort();
    sets.iter().any(|set| {
        let mut set: Vec<&str> = set.to_vec();
        set.sort();
        set == own
    })
}

/// Which evidence an OpenNew that shows OnOpenPage's row rests on.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum OnOpenPageRow {
    /// A shape of OpenNewTempOnOpenPageRow.al.
    Pinned,
    /// The SMTP Account Wizard shape (assumption `open-new-temp-navigate-page-edits-inserted-row`).
    Assumed,
}

impl Session {
    /// The entry condition of the rule (module comment). Both shapes need: the test's own OpenNew of a top-level page, not
    /// modal, not in lookup mode, no record handed; a NavigatePage without extension, subscriber or part; after OnOpenPage
    /// Rec unfiltered and unmarked, standing as stored on a row. `None`: every other page keeps the OpenNew it had (a new
    /// row, OnNewRecord).
    pub(super) fn open_new_on_onopenpage_row(&mut self, st: &St) -> Result<Option<OnOpenPageRow>, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let opened = {
            let s = st.borrow();
            s.test_opened_new && s.host.is_none() && !s.modal && !s.lookup && s.set_record.is_none()
        };
        let common = opened
            && engine.object_facts[object].page_type == Some(al_ir::PageType::NavigatePage)
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !page.controls.iter().any(|c| c.kind == al_ir::ControlKind::Part);
        if !common {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().filters.is_empty() || rec.borrow().marked_only {
            return Ok(None);
        }
        let t = self.table(&rec)?;
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(None);
        };
        if !Self::same_values(&stored, &rec.borrow().fields) {
            return Ok(None);
        }
        let shape = if self.pinned_page(st, &t)? {
            OnOpenPageRow::Pinned
        } else if self.assumed_page(st, &t)? {
            OnOpenPageRow::Assumed
        } else {
            return Ok(None);
        };
        Ok(Some(shape))
    }

    /// A page of OpenNewTempOnOpenPageRow.al's shape: properties PageType and SourceTable, and `SourceTableTemporary = true`
    /// or none (:64863-64867); own triggers one set of `PINNED_TRIGGERS`; a table with no trigger, no TableType, no
    /// extension and no subscriber (:64860, :64861); Rec on the one row of the view holding the values of `Init()` (:64863,
    /// :64864, :64866), or on the second and last of two rows (:64867).
    fn pinned_page(&mut self, st: &St, t: &TableDef) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let trigger_set_pinned = triggers_one_of(&page.triggers, &PINNED_TRIGGERS);
        let properties_pinned =
            engine.program.objects[object]
                .properties
                .iter()
                .all(|(k, v)| match k.to_ascii_lowercase().as_str() {
                    "pagetype" | "sourcetable" => true,
                    "sourcetabletemporary" => v.trim().eq_ignore_ascii_case("true"),
                    _ => false,
                });
        let table = &engine.program.objects[t.object as usize];
        let table_pinned = !table.routines.iter().any(|r| r.is_trigger)
            && table.table.as_ref().is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(t.object as usize)
            && !table
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("TableType"));
        if !(trigger_set_pinned && properties_pinned && table_pinned) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        match self.view_row_count(st)? {
            1 => self.holds_init_values(&rec, t),
            2 => {
                let last = self.view_rows(&rec, 2)?.pop();
                Ok(last.is_some_and(|row| Self::same_values(&row, &rec.borrow().fields)))
            }
            _ => Ok(false),
        }
    }

    /// The reporter's repro (al-runner issue 7811, page "Probe Setup Guide") and Microsoft's Email - SMTP Connector, page
    /// "SMTP Account Wizard" (`SMTP Account Auth Tests`, TestAccountNameValidation, TestOAuth2FlowWithoutCustomOAuth and the
    /// other wizard tests, which pass on BC): `SourceTableTemporary = true`, no property outside the ones both pages declare
    /// (Caption, Permissions, `Extensible = false`, `Editable = true`, ApplicationArea, UsageCategory), the page's only own
    /// trigger OnOpenPage; a table with no TableType, no OnInsert, OnModify or OnRename trigger, no table extension and no
    /// subscriber (field triggers and OnDelete allowed: SMTP Account has OnValidate triggers on four fields and OnDelete,
    /// al-runner PR 7816 review, round 3); Rec on the one row of the temporary table, holding the values of `Init()`.
    fn assumed_page(&mut self, st: &St, t: &TableDef) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let props = &engine.program.objects[object].properties;
        let page_ok = page.triggers.len() == 1
            && page.triggers[0].0.eq_ignore_ascii_case("onopenpage")
            && props.iter().all(|(k, v)| {
                let v = v.trim();
                match k.to_ascii_lowercase().as_str() {
                    "pagetype" | "sourcetable" | "caption" | "permissions" | "applicationarea" | "usagecategory" => {
                        true
                    }
                    "sourcetabletemporary" | "editable" => v.eq_ignore_ascii_case("true"),
                    "extensible" => v.eq_ignore_ascii_case("false"),
                    _ => false,
                }
            })
            && props
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("SourceTableTemporary"));
        let rec = self.page_rec(st);
        if !page_ok || !rec.borrow().temporary {
            return Ok(false);
        }
        let table_ok = ["OnInsert", "OnModify", "OnRename"]
            .iter()
            .all(|n| self.table_trigger(t, n).is_none())
            && engine.program.objects[t.object as usize]
                .table
                .as_ref()
                .is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(t.object as usize)
            && !engine.program.objects[t.object as usize]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("TableType"));
        Ok(table_ok && self.view_row_count(st)? == 1 && self.holds_init_values(&rec, t)?)
    }

    /// Rec's fields below the system fields (ids from 2000000000, which the insert sets) are the values of `Init()`.
    fn holds_init_values(&mut self, rec: &Rec, t: &TableDef) -> Result<bool, Signal> {
        let init = self.initial_fields(t.object as usize);
        let user = |v: &[Value]| -> Vec<Value> {
            v.iter()
                .zip(t.fields.iter())
                .filter(|(_, f)| f.id < 2_000_000_000)
                .map(|(v, _)| v.clone())
                .collect()
        };
        Ok(Self::same_values(&user(&rec.borrow().fields), &user(&init)))
    }
}
