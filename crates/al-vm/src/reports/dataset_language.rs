//! In which language the dataset of a SaveAs is built, and every caption and label of it in that language.
//!
//! The language is the one the caller set on the variable, else the one the report instance holds (`OnInitReport`), else the one
//! `OnPreReport` assigns, else that of the report around the SaveAs, else the session's. A dataset with a `text_language` (1031,
//! 2057 or 3079, and an Xml dataset in 1033) reads each of its texts there: field captions, report labels, the report caption of
//! the header and of `ObjectId`, all by one lookup (`query_captions.rs` `dataset_source_text`). Another dataset keeps the text
//! the session reads (assumption `report-language-every-start`). `GlobalLanguage` itself does not change.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_data::TableDef;

use super::format_region::language_culture;
use crate::Session;
use crate::dataset::{ColumnKinds, Dataset};
use crate::hostvalues::SYSTEM_ID;
use crate::reports::{Inst, Schema};
use crate::state::ReportStart;

/// The languages other than 1033 whose dataset texts are measured.
fn measured(language: i32) -> bool {
    matches!(language, 1031 | 2057 | 3079)
}

/// The language whose texts a dataset in `language` reads; `xml`: it is an Xml dataset, the only kind measured in 1033.
pub(super) fn dataset_text_language(language: i32, xml: bool) -> Option<i32> {
    Some(language).filter(|&n| measured(n) || (n == 1033 && xml))
}

/// The report itself, without its extensions, has a label or an IncludeCaption column: what a SaveAs in another language
/// than 1033 refused before its texts were served, and still refuses for a text that is not measured.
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
    /// `session`: the session's language when the save began. `refused_texts`: the report has texts that were refused in the
    /// language of a variable or of the session.
    pub(super) fn start_dataset_language(
        &self,
        fresh: &mut Dataset,
        inst: &Inst,
        (variable, surrounding, session): (Option<i32>, Option<i32>, i32),
        refused_texts: bool,
    ) {
        // Not measured: an OnInitReport that changed the session's language, or set the report's in another session language.
        let held_elsewhere = session != 1033 && variable.is_none() && self.language_of_instance(inst).is_some();
        if held_elsewhere || self.global_language() != session {
            return;
        }
        let held = self
            .language_of_instance(inst)
            .filter(|&n| variable.is_none() && session == 1033 && measured(n));
        let from_report = held.or(surrounding);
        let language = variable.or(from_report).unwrap_or(session);
        fresh.text_language = dataset_text_language(language, fresh.xml);
        // 1033 names no culture on the data items.
        fresh.language = fresh
            .text_language
            .filter(|&n| n != 1033)
            .and_then(language_culture)
            .map(str::to_string);
        fresh.language_fixed = variable.or(held).is_some();
        // Outside en-US, main refused a report with texts, or any report with the company block in its header.
        let main_refused = language != 1033 && (refused_texts || self.company_captions_in_header());
        // A dataset in a held or surrounding language was written in the session's before: its unmeasured texts still are.
        // In 1031 they are refused only where main refused.
        fresh.refuses_unmeasured_text = from_report.is_none()
            && fresh.text_language.is_some()
            && language != 1033
            && (language != 1031 || main_refused);
        fresh.measured_start = fresh.text_language.filter(|_| fresh.refuses_unmeasured_text);
        // The culture of a dataset in session or variable language 1031 is pinned; its texts mark themselves. A dataset main
        // refused is marked also without a text.
        if from_report.is_some() || matches!(language, 2057 | 3079) || main_refused {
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
        ds.texts_differ = false;
        self.dataset_labels(schema)
    }

    /// Whether an assignment of `n` in a trigger gives the texts of the dataset that language: before the data items, the first
    /// language of an Xml dataset, in session 1033.
    pub(super) fn trigger_language_measured(&self, n: i32) -> bool {
        self.global_language() == 1033
            && measured(n)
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
        let text = read(self, language).unwrap_or_else(|why| {
            if refuses {
                self.refuse_dataset_text(format!("the SaveAs dataset in language {language}: {why}"));
            }
            session.clone()
        });
        // Noted only where main writes something else: main writes `session`, or refused the dataset (`refuses`).
        if refuses || text != session {
            self.report
                .dataset
                .as_mut()
                .expect("a SaveAs run has a dataset")
                .texts_differ = true;
        }
        text
    }

    /// The dataset has a text that is not measured in its language.
    fn refuse_dataset_text(&mut self, why: String) {
        let ds = self.report.dataset.as_mut().expect("a SaveAs run has a dataset");
        if ds.text_language.is_some() && ds.refuses_unmeasured_text {
            ds.culture_unpinned.get_or_insert(why);
        }
    }

    /// The text of the IncludeCaption label of field `pos` of `t`. A CaptionClass, and a CaptionML with an entry of its own
    /// for 1033, 2057 or 3079, are not served in a dataset language.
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
            s.dataset_field_text(t, pos, language)
        })
    }

    /// The labels that `object`, the report or an extension of it, declares, as the Labels block writes them.
    pub(super) fn dataset_report_labels(
        &mut self,
        schema: &Schema,
        object: usize,
        labels: &[(String, String)],
    ) -> Vec<(String, String)> {
        let objects = &schema.engine.program.objects;
        let (base, app) = (&objects[schema.object], objects[object].app);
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
                s.dataset_unit_text(app as usize, unit, text, language)
            });
            (name.clone(), written)
        };
        labels.iter().map(text).collect()
    }

    /// The Caption `caption` of report `o` in a dataset in `language`: what the header and `ObjectId` write. A caption that
    /// cannot be looked up stays, or refuses a dataset with a [`Dataset::measured_start`].
    pub(super) fn dataset_report_caption(
        &self,
        o: &al_ir::Object,
        caption: String,
        dataset: Option<&Dataset>,
    ) -> Result<String, Signal> {
        let Some((language, refuses)) = dataset.and_then(|d| Some((d.text_language?, d.measured_start.is_some())))
        else {
            return Ok(caption);
        };
        let Some(unit) = crate::caption_in_force::object_caption_unit(o) else {
            return Ok(caption);
        };
        match self.dataset_unit_text(o.app as usize, unit, &caption, language) {
            Ok(text) if text != caption => {
                assume(Assumption::ReportLanguageEveryStart);
                Ok(text)
            }
            Err(why) if refuses => unsupported(format!(
                "the caption of report {} in a SaveAs dataset in language {language}: {why}",
                o.name
            )),
            Ok(_) | Err(_) => Ok(caption),
        }
    }

    /// [`Self::dataset_report_caption`] for `ObjectId` of report `inst` inside its own SaveAs. Any other call keeps `caption`,
    /// also one while no report runs (al-runner issue 12723).
    pub(super) fn object_id_caption(&self, inst: &Inst, o: &al_ir::Object, caption: String) -> Result<String, Signal> {
        let in_save = self.report.report_preview_pinned.last() == Some(&ReportStart::SaveAs);
        let dataset = self.report.dataset.as_ref();
        self.dataset_report_caption(
            o,
            caption,
            dataset.filter(|_| in_save && self.innermost_run_is_of(inst)),
        )
    }

    /// Refuses `what`, a change of the language in a trigger, in a SaveAs with a [`Dataset::measured_start`]: main refused that
    /// SaveAs, and its measured cells change no language. The one place that decides it, for `CurrReport.Language` and
    /// `GlobalLanguage`.
    pub(crate) fn refuse_language_change_in_measured_start(&self, what: &str) -> Result<(), Signal> {
        match self.report.dataset.as_ref().and_then(|d| d.measured_start) {
            Some(language) => unsupported(format!(
                "{what} in a trigger of a SaveAs that started in language {language} (its dataset is not pinned)"
            )),
            None => Ok(()),
        }
    }

    /// The finished output of `dataset`, whose data items are done, while its SaveAs has not ended or has failed. `None`: it
    /// cannot be written, and the caller goes on without it as main does. A dataset with a [`Dataset::measured_start`] is
    /// refused instead: main refused that SaveAs.
    pub(crate) fn output_before_end(
        &mut self,
        schema: &Schema,
        dataset: Dataset,
    ) -> Result<Option<(Vec<u8>, usize, ColumnKinds)>, Signal> {
        let refuses = dataset.measured_start.is_some();
        let made = self
            .dataset_header(schema, Some(&dataset))
            .and_then(|header| dataset.finish_counted(&header));
        match made {
            Err(refused @ Signal::Unsupported(_)) if refuses => Err(refused),
            made => Ok(made.ok()),
        }
    }
}
