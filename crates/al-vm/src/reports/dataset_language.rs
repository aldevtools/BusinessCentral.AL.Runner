//! In which language the dataset of a SaveAs is built, and every caption and label of it in that language.
//!
//! The language is the one the caller set on the variable, else the one the report instance holds (`OnInitReport`), else the one
//! `OnPreReport` assigns, else that of the report around the SaveAs, else the session's. A dataset with a `text_language` (1031,
//! 2057 or 3079) asks [`Session::dataset_text`] for each of its texts; another dataset keeps the text the session reads
//! (assumption `report-language-every-start`). `GlobalLanguage` itself does not change.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_data::TableDef;

use super::format_region::language_culture;
use crate::Session;
use crate::dataset::Dataset;
use crate::hostvalues::SYSTEM_ID;
use crate::platform::language_names;
use crate::reports::{Inst, Schema};
use crate::state::ReportStart;

/// The languages whose dataset texts are measured.
fn measured(language: i32) -> bool {
    matches!(language, 1031 | 2057 | 3079)
}

/// The report itself, without its extensions, has a label or an IncludeCaption column.
pub(super) fn report_writes_texts(schema: &Schema) -> bool {
    let report = schema.report();
    !report.labels.is_empty() || report.items.iter().any(|i| i.columns.iter().any(|c| c.include_caption))
}

impl Session {
    /// The language of the SaveAs around which this one of a report variable starts, when the dataset takes it: neither the
    /// caller nor the report `inst` has one.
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

    /// Whether the texts of an Xml dataset that starts in the language of the variable or of the session are measured.
    pub(super) fn start_language_measured(&self, inst: &Inst, variable: Option<i32>) -> bool {
        let session = self.global_language();
        let around = self.report.curr_report_language.or(self.report.run_language);
        match variable {
            Some(n) => session == 1033 && measured(n),
            None => {
                measured(session) && self.language_of_instance(inst).is_none() && around.is_none_or(|n| n == session)
            }
        }
    }

    /// Sets the language the dataset `fresh` of `inst` starts in. A held language that is not measured keeps the session's.
    /// `refused_texts`: the report has texts that were refused in the language of a variable or of the session.
    pub(super) fn start_dataset_language(
        &self,
        fresh: &mut Dataset,
        inst: &Inst,
        (variable, surrounding): (Option<i32>, Option<i32>),
        refused_texts: bool,
    ) {
        let session = self.global_language();
        let held = self
            .language_of_instance(inst)
            .filter(|&n| variable.is_none() && session == 1033 && measured(n));
        let from_report = held.or(surrounding);
        let language = variable.or(from_report).unwrap_or(session);
        fresh.text_language = Some(language).filter(|&n| measured(n));
        fresh.language = fresh.text_language.and_then(language_culture).map(str::to_string);
        fresh.language_fixed = variable.or(held).is_some();
        // A dataset in a held or surrounding language was written in the session's before: its unmeasured texts still are.
        fresh.refuses_unmeasured_text =
            from_report.is_none() && fresh.text_language.is_some() && (language != 1031 || refused_texts);
        // The culture of a dataset in session or variable language 1031 is pinned; its texts mark themselves.
        if from_report.is_some() || matches!(language, 2057 | 3079) {
            assume(Assumption::ReportLanguageEveryStart);
        }
    }

    /// `CurrReport.Language :=` in a trigger gives the texts of the dataset the language `texts`: they are read again, since the
    /// labels are collected before OnPreReport. `refuses`: see [`Dataset::refuses_unmeasured_text`].
    pub(super) fn set_dataset_text_language(
        &mut self,
        schema: &Schema,
        texts: Option<i32>,
        refuses: bool,
    ) -> Result<(), Signal> {
        let ds = self.report.dataset.as_mut().expect("a SaveAs run has a dataset");
        if ds.text_language == texts {
            return Ok(());
        }
        ds.text_language = texts;
        ds.refuses_unmeasured_text = refuses;
        ds.labels.clear();
        self.dataset_labels(schema)
    }

    /// Whether an assignment of `n` in a trigger gives the texts of the dataset that language: before the data items, the first
    /// language of an Xml dataset, in session 1033, and without the captions of the company in the header.
    pub(super) fn trigger_language_measured(&self, n: i32) -> bool {
        self.global_language() == 1033
            && measured(n)
            && !self.company_captions_in_header()
            && self
                .report
                .dataset
                .as_ref()
                .is_some_and(|d| d.before_items && d.xml && d.language.is_none())
    }

    /// The text the dataset shows where the session reads `session`: what `read` gives in the dataset's language.
    fn dataset_text(&mut self, session: String, read: impl FnOnce(&Self, i32) -> Result<String, String>) -> String {
        let ds = self.report.dataset.as_ref();
        let Some((language, refuses)) = ds.and_then(|d| Some((d.text_language?, d.refuses_unmeasured_text))) else {
            return session;
        };
        // The session reads the text in that language itself, as it did before.
        if !refuses && language == self.global_language() {
            return session;
        }
        assume(Assumption::ReportLanguageEveryStart);
        read(self, language).unwrap_or_else(|why| {
            self.refuse_dataset_text(format!("the SaveAs dataset in language {language}: {why}"));
            session
        })
    }

    /// The dataset has a text that is not measured in its language.
    fn refuse_dataset_text(&mut self, why: String) {
        let ds = self.report.dataset.as_mut().expect("a SaveAs run has a dataset");
        if ds.text_language.is_some() && ds.refuses_unmeasured_text {
            ds.culture_unpinned.get_or_insert(why);
        }
    }

    /// The text of the IncludeCaption label of field `pos` of `t`: the caption as a query column takes it
    /// (`query_captions.rs`), except for a CaptionClass and a CaptionML with an entry of its own for 2057 or 3079.
    pub(super) fn dataset_field_caption(&mut self, t: &TableDef, pos: usize) -> String {
        let session = self.field_caption(t, pos);
        self.dataset_text(session, |s, language| {
            let f = &t.fields[pos];
            if f.id >= SYSTEM_ID
                || s.field_property(t, pos, "CaptionClass").is_some()
                || (language != 1031 && s.caption_ml_names(t, pos, language)?)
            {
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
        if unread {
            self.refuse_dataset_text(format!("a label of {} with a CaptionML (not supported)", base.name));
        }
        let text = |(name, text): &(String, String)| {
            let written = self.dataset_text(text.clone(), |s, language| {
                // An extension in the report's own app writes its units under the report's name; another app's is not measured.
                if app != base.app {
                    return Err(format!(
                        "report label {name} of an extension in another app (not pinned)"
                    ));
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
        let language = self.report.dataset.as_ref().and_then(|d| d.text_language);
        let translated = language.filter(|_| own).and_then(|language| {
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
    /// de-AT dataset takes the de-DE unit), else `source`. An en-US unit under 2057 is not measured.
    fn unit_in_language(&self, app: usize, unit: &str, source: &str, language: i32) -> Result<String, String> {
        for (_, culture) in language_names(language).into_iter().flatten() {
            if let Some(text) = self.culture_unit(app, unit, culture, Some(source))? {
                if culture == "en-US" {
                    return Err(format!("the en-US unit {unit} (not pinned)"));
                }
                return Ok(text);
            }
        }
        Ok(source.to_string())
    }
}
