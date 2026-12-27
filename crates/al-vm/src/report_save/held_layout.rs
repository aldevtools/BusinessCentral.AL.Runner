//! What a layout name "Design-time Report Selection" holds selects among the layouts a report and its report extensions
//! declare in `rendering` sections (al-runner 12252, assumption `report-selected-declared-layout`). Called by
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
        {
            return held;
        }
        let id = self.object_id_of(schema.object as u32)?;
        let program = &self.engine.program;
        let own = program.objects[schema.object].app as usize;
        let extensions = program.objects.extensions(al_ir::ObjKind::Report, Some(id));
        let of_report = report
            .rendering_layouts
            .iter()
            .map(|l| (l.name.as_str(), l.kind.eq_ignore_ascii_case("rdlc"), own));
        let of_extensions = extensions.iter().flat_map(|&e| {
            let o = &program.objects[e];
            o.layouts.iter().map(move |l| {
                let rdlc = l
                    .properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("type") && v.eq_ignore_ascii_case("rdlc"));
                (l.name.as_str(), rdlc, o.app as usize)
            })
        });
        let app = app.map(|a| a.trim_matches(['{', '}'])).filter(|a| *a != NIL_APP);
        let is_app = |a: usize| {
            app.is_none_or(|id| program.apps.get(a).is_some_and(|i| i.id.eq_ignore_ascii_case(id)))
        };
        // The name is compared with its letter case (cell `SelectWorking_OtherLetterCase`).
        let found = of_report.chain(of_extensions).find(|l| l.0 == name);
        let no_layout = match found {
            Some((_, rdlc, a)) if is_app(a) => {
                return Ok(if rdlc {
                    Selection::TempDeclared
                } else {
                    Selection::DesignTimeHeld
                });
            }
            // An app id of no app of the run (cell `SelectWorking_OtherAppId`); another installed app's is not measured.
            Some(_) => !(0..program.apps.len()).any(is_app),
            // An unknown name, or another report's: measured with the report's app id or none, on unextended reports.
            None => is_app(own) && extensions.is_empty(),
        };
        if no_layout && self.runs_nothing_before_the_layout(schema) {
            return Ok(Selection::TempNoLayout);
        }
        held
    }

    /// Whether the report has no code that BC might run before it finds that there is no layout: the measured reports have
    /// OnPreRendering only, which does not run.
    fn runs_nothing_before_the_layout(&self, schema: &Schema) -> bool {
        let report = schema.report();
        let page = self.engine.program.objects[schema.object].page.as_ref();
        report.on_init.is_none()
            && report.on_pre.is_none()
            && report.on_post.is_none()
            && report
                .items
                .iter()
                .all(|i| i.on_pre.is_none() && i.on_after_get.is_none() && i.on_post.is_none())
            && page.is_none_or(|p| p.triggers.is_empty() && p.ext_triggers.is_empty() && p.extensions.is_empty())
    }
}
