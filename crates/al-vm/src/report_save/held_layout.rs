//! What a layout name "Design-time Report Selection" holds selects among the layouts a report declares in its `rendering`
//! section (al-runner 12252, assumption `report-selected-declared-layout`). Called by
//! `fact_selection` for a held name that no Tenant Report Layout Selection row and no user-defined Word layout answers.
//! The codeunit itself holds the name and app id, and ReportManagement's subscriber to SelectReportLayoutCode clears them,
//! so a save that raises the event uses the selection up and a save as Xml keeps it; no state is kept here.
//!
//! The cells are corpus pull request 2975 (reports/layouts-saveas/ReportSelectedLayoutTests.Codeunit.al).

use super::Schema;
use super::facts::Selection;
use crate::Session;
use crate::Signal;

const NIL_APP: &str = "00000000-0000-0000-0000-000000000000";

impl Session {
    /// The selection fact of the held `name`, with the app id `app` SelectReportLayoutCode answered after `::`.
    /// `TempDeclared`: exactly one RDLC layout by that name, of the app named (or no app id). `TempNoLayout`: BC finds no
    /// layout, and nothing of the report would have run. `DesignTimeHeld`: everything else.
    pub(super) fn declared_selection(
        &self,
        schema: &Schema,
        name: &str,
        app: Option<&str>,
    ) -> Result<Selection, Signal> {
        let held = Ok(Selection::DesignTimeHeld);
        let report = schema.report();
        if report.rendering_layouts.is_empty()
            || !report.layout_properties.is_empty()
            || !self.no_tenant_layout_named(name)?
            || self.another_layout_code_subscriber()
        {
            return held;
        }
        let id = self.object_id_of(schema.object as u32)?;
        let program = &self.engine.program;
        let own = program.objects[schema.object].app as usize;
        let extensions = program.objects.extensions(al_ir::ObjKind::Report, Some(id));
        let app = app.map(|a| a.trim_matches(['{', '}'])).filter(|a| *a != NIL_APP);
        let is_app = |a: usize| app.is_none_or(|id| program.apps.get(a).is_some_and(|i| i.id.eq_ignore_ascii_case(id)));
        // The name is compared with its letter case (cell `SelectWorking_OtherLetterCase`).
        // Only the report's own layouts: no row serves a run that a report extension changes.
        let found = report.rendering_layouts.iter().find(|l| l.name == name);
        let no_layout = match found {
            Some(l) if is_app(own) => {
                return Ok(if l.kind.eq_ignore_ascii_case("rdlc") {
                    Selection::TempDeclared
                } else {
                    Selection::DesignTimeHeld
                });
            }
            // An app id of no app of the run (cell `SelectWorking_OtherAppId`); another installed app's is not measured.
            Some(_) => !(0..program.apps.len()).any(is_app),
            // An unknown name, another report's or an extension's: measured with the report's app id or none, unextended.
            None => is_app(own) && extensions.is_empty(),
        };
        if no_layout && self.runs_nothing_before_the_layout(schema) {
            return Ok(Selection::TempNoLayout);
        }
        held
    }

    /// Whether a subscriber besides ReportManagement's would receive SelectReportLayoutCode now. BC raises it on these
    /// saves and this runtime raises it to ReportManagement only. A subscriber the test does not name is observed all the
    /// same through a codeunit that reads its log (`ReturnValue_SelectUnknownName` `events`), so every such save keeps
    /// the refusal.
    fn another_layout_code_subscriber(&self) -> bool {
        let event = "selectreportlayoutcode";
        let but = self.report_management_subscriber(event).map(|(object, _)| object);
        let publisher = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let at = self.bound_at();
        self.engine
            .events
            .unraised_subscriber(&publisher, Some(event), None, None, but, &|u| {
                self.unraised_active(u, at)
            })
            .is_some()
    }

    /// Whether the report has no code that BC might run before it finds that there is no layout: the measured reports have
    /// OnPreRendering only, which does not run, and columns that are a field (a column expression could call a procedure).
    fn runs_nothing_before_the_layout(&self, schema: &Schema) -> bool {
        let report = schema.report();
        let page = self.engine.program.objects[schema.object].page.as_ref();
        report.on_init.is_none()
            && report.on_pre.is_none()
            && report.on_post.is_none()
            && report.items.iter().all(|i| {
                i.on_pre.is_none()
                    && i.on_after_get.is_none()
                    && i.on_post.is_none()
                    && i.columns.iter().all(|c| c.field.is_some())
            })
            && page.is_none_or(|p| p.triggers.is_empty() && p.ext_triggers.is_empty() && p.extensions.is_empty())
    }
}
