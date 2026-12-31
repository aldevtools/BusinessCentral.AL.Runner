//! The dataset of a SaveAs that starts in the `Language` its report instance holds: it is the dataset of a session in that
//! language, so the language is installed before anything of the dataset is collected and every caption and label text of
//! the Labels block is read in it (`report-language-every-start`). `GlobalLanguage` itself does not change.

use al_data::TableDef;

use super::format_region::language_culture;
use crate::Session;
use crate::dataset::Dataset;
use crate::reports::Inst;

impl Session {
    /// Installs the held language of `inst` in the dataset `fresh`: 1031, 2057 and 3079 in session en-US, when the caller
    /// assigned none to the variable. Another held language keeps the session's dataset.
    pub(super) fn hold_dataset_language(&self, fresh: &mut Dataset, inst: &Inst, caller_set: bool) {
        let held = self
            .language_of_instance(inst)
            .filter(|n| !caller_set && self.global_language() == 1033 && matches!(n, 1031 | 2057 | 3079));
        if let Some(n) = held {
            fresh.language = language_culture(n).map(str::to_string);
            fresh.held_language = Some(n);
        }
    }

    /// The text of the IncludeCaption label of field `pos` of `t`.
    pub(super) fn dataset_field_caption(&mut self, t: &TableDef, pos: usize) -> String {
        let Some(n) = self.held_dataset_language() else {
            return self.field_caption(t, pos);
        };
        // A `CaptionML` in a held language is not measured: the runtime's plain read of it is the ENU entry.
        let translated = if self.field_property(t, pos, "CaptionML").is_some() {
            Err(format!(
                "the SaveAs dataset in a held report language with the CaptionML of field {} of table {} (not pinned)",
                t.fields[pos].name, t.name
            ))
        } else {
            self.read_in_language(n, |s| s.field_caption_translation(t, pos, true))
        };
        self.held_text(translated).unwrap_or_else(|| self.field_caption(t, pos))
    }

    /// A label the report `report` declares, as the Labels block writes it.
    pub(super) fn dataset_report_label(&mut self, report: usize, label: &(String, String)) -> (String, String) {
        let (name, text) = label.clone();
        let Some(n) = self.held_dataset_language() else {
            return (name, text);
        };
        let o = &self.engine.program.objects[report];
        let app = o.app as usize;
        let unit = format!(
            "{} - {}",
            al_ir::xliff_part("Report", &o.name),
            al_ir::xliff_part("ReportLabel", &name)
        );
        let translated =
            self.read_in_language(n, |s| s.app_translation(app, &unit, &|| format!("report label {name}")));
        let text = self.held_text(translated).unwrap_or(text);
        (name, text)
    }

    /// A report extension declares labels: their translation in a held language is not measured, so an app of the report
    /// that translates into it refuses the dataset.
    pub(super) fn hold_extension_labels(&mut self, report: usize) {
        let Some(n) = self.held_dataset_language() else {
            return;
        };
        let why = self.read_in_language(n, |s| {
            s.translated_read_refusal(report, || "the labels of a report extension".into())
        });
        if let Some(why) = why {
            self.held_text(Err(why));
        }
    }

    fn held_dataset_language(&self) -> Option<i32> {
        self.report.dataset.as_ref()?.held_language
    }

    /// The translation found, `None` for the source text. A text that cannot be read in the held language refuses the
    /// dataset when it is written.
    fn held_text(&mut self, translated: Result<Option<String>, String>) -> Option<String> {
        translated.unwrap_or_else(|why| {
            if let Some(ds) = self.report.dataset.as_mut() {
                ds.culture_unpinned.get_or_insert(why);
            }
            None
        })
    }
}
