//! In which language the dataset of a SaveAs is built, and every caption, label and header text of it in that language.
//!
//! The language is the one the caller set on the variable, else the one the report instance holds (`OnInitReport`), else the one
//! `OnPreReport` assigns, else that of the report around the SaveAs, else the session's. A dataset in 1031, 2057 or 3079 asks
//! [`Session::dataset_text`] for each of its texts; a dataset in another language keeps the text the session reads
//! (assumption `report-language-every-start`). `GlobalLanguage` itself does not change.

use al_builtins::assumptions::{Assumption, assume};
use al_data::TableDef;

use super::format_region::language_culture;
use crate::Session;
use crate::dataset::Dataset;
use crate::hostvalues::SYSTEM_ID;
use crate::platform::language_names;
use crate::reports::{Inst, Schema};
use crate::state::ReportStart;

/// What gave a dataset its language.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum LanguageSource {
    /// The session, or `CurrReport.Language :=` in a trigger of this run.
    #[default]
    SessionOrTrigger,
    /// The `Language` the caller set on the report variable.
    Variable,
    /// The `Language` the report instance held when the SaveAs started.
    Held,
    /// The report around the SaveAs.
    Surrounding,
}

impl LanguageSource {
    /// No assignment in a trigger changes the language of the dataset.
    pub(crate) fn fixed(self) -> bool {
        matches!(self, Self::Variable | Self::Held)
    }

    /// The dataset was written in the session's language before: a text nobody measured stays the session's. From another source
    /// such a dataset was refused, and is.
    fn unmeasured_text_is_the_sessions(self) -> bool {
        matches!(self, Self::Held | Self::Surrounding)
    }
}

/// The languages whose dataset texts are measured.
pub(super) fn measured(language: i32) -> bool {
    matches!(language, 1031 | 2057 | 3079)
}

impl Session {
    /// The language of the SaveAs around which this one starts, when the dataset takes it: neither the caller nor the
    /// report `inst` has one.
    pub(super) fn surrounding_report_language(&self, inst: &Inst, variable: Option<i32>) -> Option<i32> {
        let around = self.report.curr_report_language.or(self.report.run_language);
        around.filter(|&n| {
            measured(n)
                && variable.is_none()
                && self.language_of_instance(inst).is_none()
                && self.global_language() == 1033
                && self.report.report_preview_pinned.last() == Some(&ReportStart::SaveAs)
        })
    }

    /// Whether the texts of a dataset that starts in the language of the variable or of the session are measured.
    pub(super) fn start_language_measured(&self, inst: &Inst, variable: Option<i32>) -> bool {
        let session = self.global_language();
        let around = self.report.curr_report_language.or(self.report.run_language);
        match variable {
            Some(n) => session == 1033 && measured(n),
            None => measured(session) && self.language_of_instance(inst).is_none() && around.is_none_or(|n| n == session),
        }
    }

    /// Sets the language the dataset `fresh` of `inst` starts in. A held language that is not measured keeps the session's.
    pub(super) fn start_dataset_language(
        &self,
        fresh: &mut Dataset,
        inst: &Inst,
        variable: Option<i32>,
        surrounding: Option<i32>,
    ) {
        let held = self
            .language_of_instance(inst)
            .filter(|&n| self.global_language() == 1033 && measured(n));
        let (language, source) = match (variable, held, surrounding) {
            (Some(n), ..) => (n, LanguageSource::Variable),
            (None, Some(n), _) => (n, LanguageSource::Held),
            (None, None, Some(n)) => (n, LanguageSource::Surrounding),
            (None, None, None) => (self.global_language(), LanguageSource::SessionOrTrigger),
        };
        fresh.language = Some(language)
            .filter(|&n| measured(n))
            .and_then(language_culture)
            .map(str::to_string);
        fresh.language_source = source;
        // The culture of a dataset in session or variable language 1031 is pinned; its texts mark themselves.
        if source.unmeasured_text_is_the_sessions() || matches!(language, 2057 | 3079) {
            assume(Assumption::ReportLanguageEveryStart);
        }
    }

    /// The language whose texts the dataset takes; `None` for those the session reads.
    fn dataset_language(&self) -> Option<i32> {
        match self.report.dataset.as_ref()?.language.as_deref()? {
            "de-DE" => Some(1031),
            "en-GB" => Some(2057),
            "de-AT" => Some(3079),
            _ => None,
        }
    }

    /// The text the dataset shows where the session reads `session`: what `read` gives in the dataset's language.
    fn dataset_text(&mut self, session: String, read: impl FnOnce(&Self, i32) -> Result<String, String>) -> String {
        let Some(language) = self.dataset_language() else {
            return session;
        };
        assume(Assumption::ReportLanguageEveryStart);
        read(self, language).unwrap_or_else(|why| {
            self.refuse_dataset_text(format!("the SaveAs dataset in language {language}: {why}"));
            session
        })
    }

    /// The dataset has a text that is not measured in its language.
    fn refuse_dataset_text(&mut self, why: String) {
        let ds = self.report.dataset.as_mut().expect("a SaveAs run has a dataset");
        if !ds.language_source.unmeasured_text_is_the_sessions() {
            ds.culture_unpinned.get_or_insert(why);
        }
    }

    /// The text of the IncludeCaption label of field `pos` of `t`: the caption as a query column takes it
    /// (`query_captions.rs`), except for a CaptionClass.
    pub(super) fn dataset_field_caption(&mut self, t: &TableDef, pos: usize) -> String {
        let session = self.field_caption(t, pos);
        self.dataset_text(session, |s, language| {
            let f = &t.fields[pos];
            if f.id >= SYSTEM_ID || s.field_property(t, pos, "CaptionClass").is_some() {
                return Err(format!("the caption of field {} (not pinned)", f.name));
            }
            s.caption_in_languages(t, pos, &[language])
        })
    }

    /// The labels that `object`, the report or an extension of it, declares, as the Labels block writes them.
    pub(super) fn dataset_report_labels(
        &mut self,
        schema: &Schema,
        object: usize,
        labels: &[(String, String)],
        unread: bool,
    ) -> Vec<(String, String)> {
        let objects = &schema.engine.program.objects;
        let (base, app) = (&objects[schema.object], objects[object].app);
        if unread && self.dataset_language().is_some() {
            self.refuse_dataset_text(format!("a label of {} with a CaptionML (not supported)", base.name));
        }
        let text = |(name, text): &(String, String)| {
            let written = self.dataset_text(text.clone(), |s, language| {
                // An extension in the report's own app writes its units under the report's name; another app's is not measured.
                if app != base.app {
                    return Err(format!("report label {name} of an extension in another app (not pinned)"));
                }
                let unit = format!(
                    "{} - {}",
                    al_ir::xliff_part("Report", &base.name),
                    al_ir::xliff_part("ReportLabel", name)
                );
                s.unit_in_language(app as usize, &unit, text, language)
            });
            (name.clone(), written)
        };
        labels.iter().map(text).collect()
    }

    /// The Caption `caption` of the report `inst` as its own SaveAs reads it (`ObjectId`). A caption nobody measured stays.
    pub(super) fn dataset_report_caption(&self, inst: &Inst, o: &al_ir::Object, caption: String) -> String {
        let running = self.report.report_running.last().and_then(|r| r.inst.upgrade());
        let own = self.report.report_preview_pinned.last() == Some(&ReportStart::SaveAs)
            && running.is_some_and(|r| std::rc::Rc::ptr_eq(&r, inst));
        let translated = self.dataset_language().filter(|_| own).and_then(|language| {
            let unit = crate::caption_in_force::object_caption_unit(o)?;
            self.unit_in_language(o.app as usize, &unit, &caption, language).ok()
        });
        match translated.filter(|t| *t != caption) {
            Some(text) => {
                assume(Assumption::ReportLanguageEveryStart);
                text
            }
            None => caption,
        }
    }

    /// The text `source` of app `app` in `language`: the unit of the language's culture, else of its primary language's (a
    /// de-AT dataset takes the de-DE unit), else `source`.
    fn unit_in_language(&self, app: usize, unit: &str, source: &str, language: i32) -> Result<String, String> {
        for (_, culture) in language_names(language).into_iter().flatten() {
            if let Some(text) = self.culture_unit(app, unit, culture, Some(source))? {
                return Ok(text);
            }
        }
        Ok(source.to_string())
    }
}
