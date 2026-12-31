//! A Report Layout Selection row that selects a custom layout without a usable layout: BC fails the run, where the layout
//! of the report would have run it.
//!
//! - No Custom Report Layout record with the code (cells r5k1, w5k1): the run fails before OnPreReport. The probe cut the
//!   text, so a read of it refuses.
//! - A record with an empty layout (cells r3k1, w3k1): it fails after OnPreReport, before OnPostReport, with a text of its
//!   own per layout kind.
//!
//! Every other selection keeps the answer of the caller: a filled record runs (cells r4k1, w4k1). Assumption
//! `report-run-without-output`.

use super::Schema;
use super::fact_selection::{CUSTOM_REPORT_LAYOUT, REPORT_LAYOUT_SELECTION, field, of_report, ordinal, text};
use crate::reports::Run;
use crate::{Session, Signal};
use al_builtins::native::{AlError, UNPINNED_ERROR, unpinned_error_for};
use al_builtins::value::Value;

/// `Custom Layout` of the option field Type of "Report Layout Selection".
const CUSTOM_LAYOUT: i32 = 2;

/// A selected custom layout BC cannot run.
enum Broken {
    Missing,
    Empty { code: String },
}

impl Session {
    /// The error of a run whose selected custom layout has no record, raised before OnPreReport.
    pub(crate) fn missing_custom_layout(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        match self.broken_custom_layout(run, schema)? {
            Some(Broken::Missing) => {
                let probe = "corpus pull request 3144, a selected custom layout without a record";
                Err(Signal::Error(Box::new(unpinned_error_for(probe))))
            }
            Some(Broken::Empty { .. }) => {
                run.facts.empty_custom_layout.set(true);
                Ok(())
            }
            None => Ok(()),
        }
    }

    /// The error of a run whose selected custom layout is empty, raised after the rows. The place against the triggers of the
    /// rows is not measured, nor a run without a row or a layout the triggers changed: those keep the caller's answer.
    pub(crate) fn empty_custom_layout(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        let report = schema.report();
        let measured = run.facts.empty_custom_layout.get()
            && run.wrote_row.get()
            && report.on_pre_rendering.is_none()
            && (report.items.iter()).all(|i| i.on_pre.is_none() && i.on_after_get.is_none() && i.on_post.is_none());
        if !measured {
            return Ok(());
        }
        let Some(Broken::Empty { code }) = self.broken_custom_layout(run, schema)? else {
            return Ok(());
        };
        let message = match report.default_layout_kind.as_str() {
            "word" => "The Microsoft Word document cannot be merged due to malformed business data.".to_string(),
            _ => format!(
                "The selected layout {code} for report {} is empty. Please verify and fix your layout.",
                self.report_id(schema)?
            ),
        };
        // The cells hold no error code: a read of it refuses.
        Err(Signal::Error(Box::new(AlError {
            message,
            code: UNPINNED_ERROR.into(),
            ..Default::default()
        })))
    }

    /// The state of the cells: a static `Report.Run` without a request page, an RDLC or Word report without extensions,
    /// ReportManagement there, no other kind of selection, and one row of the session's company with a custom layout code.
    fn broken_custom_layout(&mut self, run: &Run, schema: &Schema) -> Result<Option<Broken>, Signal> {
        // The values RDLC and Word of enum "Custom Report Layout Type".
        let kind = match schema.report().default_layout_kind.as_str() {
            "rdlc" => 0,
            "word" => 1,
            _ => return Ok(None),
        };
        let start = !self.report.run_modal
            && !self.report.run_by_variable
            && !run.facts.execute
            && !run.facts.page_shown
            && schema.report().extensions.is_empty();
        if !start || self.report_management_object().is_none() || self.design_time_selection().is_some() {
            return Ok(None);
        }
        let Some(code) = self.selected_custom_layout(schema)? else {
            return Ok(None);
        };
        if self.has_tenant_selection(schema)? || !self.no_tenant_layout_named(&code)? {
            return Ok(None);
        }
        let Some(t) = self.table_def(CUSTOM_REPORT_LAYOUT) else {
            return Ok(None);
        };
        let (Some(name), Some(of_kind), Some(layout)) = (field(&t, "Code"), field(&t, "Type"), field(&t, "Layout"))
        else {
            return Ok(None);
        };
        let id = self.report_id(schema)?;
        let rows = self.all_rows(&self.cx.clone(), &t)?;
        let Some(row) = rows.iter().find(|row| text(&row[name]) == Some(code.as_str())) else {
            return Ok(Some(Broken::Missing));
        };
        let own_kind = matches!(&row[of_kind], Value::Enum(_, n) if *n == kind);
        let empty = matches!(&row[layout], Value::Blob(b) if b.borrow().render_pending.is_none() && b.borrow().bytes.is_empty());
        Ok((of_report(&t, row, id) && own_kind && empty).then_some(Broken::Empty { code }))
    }

    /// The code of the one Report Layout Selection row of the report, when it is a custom layout of the session's company.
    fn selected_custom_layout(&self, schema: &Schema) -> Result<Option<String>, Signal> {
        let Some(t) = self.table_def(REPORT_LAYOUT_SELECTION) else {
            return Ok(None);
        };
        let (Some(company), Some(kind), Some(code)) = (
            field(&t, "Company Name"),
            field(&t, "Type"),
            field(&t, "Custom Report Layout Code"),
        ) else {
            return Ok(None);
        };
        let id = self.report_id(schema)?;
        let rows = self.all_rows(&self.cx.clone(), &t)?;
        let mut own = rows.iter().filter(|row| of_report(&t, row, id));
        let (Some(row), None) = (own.next(), own.next()) else {
            return Ok(None);
        };
        let here = text(&row[company]).is_some_and(|c| c == &*self.cx.company);
        let custom = ordinal(&row[kind]) == Some(CUSTOM_LAYOUT);
        Ok((text(&row[code]).filter(|code| here && custom && !code.is_empty())).map(str::to_string))
    }
}
