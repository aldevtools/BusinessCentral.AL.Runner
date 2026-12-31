//! What a `Report.SaveAs` refuses in the report's declaration before it runs: [`save_as_declaration_refusals`].
//!
//! The refusals are for a dataset this runtime cannot write, a TransactionType, and the language and region of the run. Entry points:
//! `save_as_declaration_refusals` and `Session::save_culture_refusals` (both from `report_save_core`).

use al_builtins::native::Signal;

/// What a `Report.SaveAs` refuses in the report's declaration before it runs: a dataset this runtime cannot write,
/// and a TransactionType (what SaveAs does with it is not pinned).
pub(crate) fn save_as_declaration_refusals(schema: &super::Schema) -> Result<(), Signal> {
    if let Some(why) = schema.report().dataset_unsupported.first() {
        return Err(Signal::unsupported(format!(
            "Report.SaveAs of \"{}\": {why}",
            schema.name()
        )));
    }
    if schema.report().transaction_type.is_some() {
        return Err(Signal::unsupported(format!(
            "Report.SaveAs of \"{}\", which declares a TransactionType (what SaveAs does with it is not pinned)",
            schema.name()
        )));
    }
    Ok(())
}

impl crate::Session {
    /// Marks a use of `inst` under each assumption its report's properties run under, so that also a use that never
    /// reaches the data items is flagged.
    pub(super) fn report_property_uses_assumed(&self, inst: &super::Inst) {
        self.dataset_limit_assumed(inst);
        self.excel_sheets_assumed(inst);
    }

    /// The header of an Xml dataset holds the captions of the company, which are measured in the session's en-US only.
    pub(super) fn company_captions_in_header(&self) -> bool {
        self.has(al_version::Gate::ReportSaveAsXmlHeaderHasCompanyBlock) && self.compiled_table(79).is_some()
    }

    /// The report has a label or an IncludeCaption column, or an extension of it a label.
    pub(super) fn report_or_extension_writes_texts(&self, schema: &super::Schema) -> bool {
        super::dataset_language::report_writes_texts(schema)
            || schema.report().extensions.iter().any(|&e| {
                self.engine.program.objects[e]
                    .report_ext
                    .as_ref()
                    .is_some_and(|x| !x.labels.is_empty())
            })
    }

    /// The languages and regions of a SaveAs that are pinned (`report_save_core` says where each is measured); `language`
    /// and region are those the variable set. `inst`: the instance of the run; a static SaveAs writes as a variable's does. Runs
    /// after OnInitReport for both. `session`: the session's language when the save began; `init_ended`: OnInitReport ended
    /// without an error or Quit. A start whose OnInitReport failed or changed the session's language is not measured.
    pub(crate) fn save_culture_refusals(
        &self,
        (inst, schema): (&super::Inst, &super::Schema),
        (format, custom_layout): (&str, bool),
        variable_language: Option<i32>,
        variable_region: Option<&str>,
        (session, init_ended): (i32, bool),
    ) -> Result<(), Signal> {
        let language = variable_language.unwrap_or(session);
        // Every text of the dataset is measured in these languages (assumption `report-language-every-start`).
        let texts_measured = format == "Xml"
            && init_ended
            && self.global_language() == session
            && !custom_layout
            && variable_region.is_none()
            && schema.report().format_region.is_none()
            && self.start_language_measured(inst, variable_language);
        let pinned = texts_measured
            || matches!(
                (session, variable_language, variable_region),
                (1033, None | Some(1033), None | Some("de-DE")) | (1031, None, None) | (1033, Some(1031), None)
            );
        if !pinned {
            return Err(Signal::unsupported(format!(
                "Report.SaveAs with the session language {}, the report variable's Language {} and FormatRegion {} (only en-US, \
                 GlobalLanguage 1031, Language := 1031 and FormatRegion := 'de-DE' on the variable are pinned)",
                session,
                variable_language.map_or("not set".to_string(), |l| l.to_string()),
                variable_region.unwrap_or("not set")
            )));
        }
        // A Pdf in session 1031 (corpus PR 3091 "Test Report Language Scope"): the document does not hold the dataset header, but
        // a subscriber that merges a Custom layout gets it. No other language may be set in the run: not by the caller, and
        // not by an OnInitReport.
        let session_pdf = format == "Pdf"
            && !custom_layout
            && (session, variable_language, variable_region) == (1031, None, None)
            && schema.report().format_region.is_none()
            && schema.report().on_init.is_none()
            && self.report.curr_report_language.is_none();
        if session_pdf {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
        } else if (language != 1033 || variable_region.is_some())
            && (format != "Xml" || schema.report().format_region.is_some())
        {
            return Err(Signal::unsupported(format!(
                "Report.SaveAs as {format} in language {language} or with the variable's FormatRegion of a report{} (only the Xml \
                 dataset of a report without the FormatRegion property is pinned)",
                if schema.report().format_region.is_some() {
                    " with the FormatRegion property"
                } else {
                    ""
                }
            )));
        }
        // What a dataset in another language writes beyond the values (the Labels block, and on BC 29 the report caption
        // and the company captions of the header) is measured for the starts of `texts_measured` only.
        if language != 1033 && !texts_measured {
            if self.report_or_extension_writes_texts(schema) {
                return Err(Signal::unsupported(format!(
                    "Report.SaveAs in language {language} of a report with a Labels block (its texts in that language are not pinned)"
                )));
            }
            if format == "Xml" && self.company_captions_in_header() {
                return Err(company_block_refusal(language));
            }
        }
        Ok(())
    }
}

/// The company block of a dataset in `language` that is not measured: the start here, the company in `dataset_header`.
pub(super) fn company_block_refusal(language: i32) -> Signal {
    Signal::unsupported(format!(
        "Report.SaveAs in language {language} with the company block in the header (the report caption and the company captions of the \
         header in that language are not pinned)"
    ))
}
