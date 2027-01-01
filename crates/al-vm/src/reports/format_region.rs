//! `CurrReport.FormatRegion` and `CurrReport.FormatRegion := t` (moved out of `report_builtin`, which the function length ratchet caps).

use super::*;

const AFTER_RUN: &str =
    "Language or FormatRegion of a report variable after a run or SaveAs that used them (not pinned)";

impl Session {
    /// The report variable `receiver` whose `Language` is read or set, `args`: outside a run every variable, inside another
    /// report one whose own Language is measured there (corpus PR 3103 "Test Report Language Shapes" NestedExecuteVariable1031).
    /// Any other language of a variable inside a report still goes to the running report.
    pub(super) fn language_variable(&self, receiver: &Option<Value>, args: &[Value]) -> Option<Inst> {
        let Some(Value::Codeunit(inst)) = receiver else {
            return None;
        };
        let runs = self
            .call_stack
            .iter()
            .any(|f| std::ptr::eq(f.instance, Rc::as_ptr(inst)))
            || (self.report.report_running.iter()).any(|r| std::ptr::eq(r.inst.as_ptr(), Rc::as_ptr(inst)));
        let own = match args.first() {
            None => self.language_of_instance(inst),
            Some(Value::Integer(n)) => Some(*n),
            Some(_) => None,
        };
        let nested = !runs && own.is_some_and(|n| self.variable_language_wins(n));
        self.variable_outside_run(receiver)
            .or_else(|| nested.then(|| inst.clone()))
    }

    /// The report variable `receiver` when no report runs: `Language` and `FormatRegion` are kept with it.
    pub(super) fn variable_outside_run(&self, receiver: &Option<Value>) -> Option<Inst> {
        match receiver {
            Some(Value::Codeunit(rc)) if self.report.report_preview_pinned.is_empty() => Some(rc.clone()),
            _ => None,
        }
    }

    /// `Language` and `FormatRegion` of `inst`, added when missing.
    pub(crate) fn culture_entry(&mut self, inst: &Inst) -> &mut crate::state::VariableCulture {
        let all = &mut self.report.variable_culture;
        all.retain(|c| c.inst.strong_count() > 0);
        let at = (all.iter().position(|c| c.inst.as_ptr() == Rc::as_ptr(inst))).unwrap_or_else(|| {
            all.push(crate::state::VariableCulture {
                inst: Rc::downgrade(inst),
                language: None,
                by_caller: false,
                region: None,
                spent: false,
                saved: false,
            });
            all.len() - 1
        });
        &mut all[at]
    }

    /// The `FormatRegion` of `inst` outside a run, refused once a run or SaveAs used what the caller set.
    pub(super) fn variable_region_entry(&mut self, inst: &Inst) -> Result<&mut Option<String>, Signal> {
        let culture = self.culture_entry(inst);
        if culture.spent {
            return unsupported(AFTER_RUN);
        }
        Ok(&mut culture.region)
    }

    /// `Language` of a report variable, read or set (`args`) from outside its run. Its first use runs OnInitReport, whose
    /// language it reads and a set replaces. Nobody set one: it reads -1. After an Execute and a RunModal without error the
    /// variable keeps what the caller or a trigger set last; a Run and a RunModal that raises leave a new instance (corpus PR
    /// 3103 "Test Report Two Variables" C102, C202, C209, C302). Pinned without the assumption: what the caller set before the
    /// run (corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableLanguage1031, `read before run=1031`).
    pub(super) fn report_variable_language(&mut self, receiver: Value, args: &[Value]) -> Result<Value, Signal> {
        if matches!(args.first(), Some(Value::Integer(0))) {
            return Err(crate::transactions::al_error_code(
                "Invalid language ID supplied: 0.",
                "Argument",
            ));
        }
        let (inst, _) = self.report_instance(Some(receiver), super::quit_in_init::InitQuit::Refuses)?;
        let culture = self.culture_entry(&inst);
        if culture.saved {
            return unsupported(AFTER_RUN);
        }
        match args.first() {
            None => {
                if !culture.by_caller || culture.spent {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
                }
                Ok(Value::Integer(culture.language.unwrap_or(-1)))
            }
            Some(Value::Integer(n)) if *n > 0 && *n <= 0xFFFF => {
                (culture.language, culture.by_caller) = (Some(*n), true);
                Ok(Value::Null)
            }
            Some(other) => unsupported(format!(
                "Language := {} on a report variable (only a language id from 1 to 65535 is pinned there)",
                other.describe()
            )),
        }
    }

    /// The `Language` of report instance `inst`, whoever assigned it.
    pub(crate) fn language_of_instance(&self, inst: &Inst) -> Option<i32> {
        let mut all = self.report.variable_culture.iter();
        all.find(|c| c.inst.as_ptr() == Rc::as_ptr(inst))?.language
    }

    /// The language and region the caller set on report variable `inst`, if any.
    pub(crate) fn variable_culture_of(&self, inst: &Inst) -> Option<(usize, Option<i32>, Option<String>)> {
        let all = &self.report.variable_culture;
        let i = all.iter().position(|c| c.inst.as_ptr() == Rc::as_ptr(inst))?;
        Some((i, all[i].language.filter(|_| all[i].by_caller), all[i].region.clone()))
    }

    /// The getter and the setter of `FormatRegion` on the running report. Each arm cites the corpus test that pins it.
    pub(super) fn report_format_region(&mut self, args: &[Value], running: &Inst) -> Result<Value, Signal> {
        // `en-US` changes nothing in a SaveAs served over a refusal; another region keeps that refusal.
        if let Some(Value::Text(t) | Value::Code(t)) = args.first()
            && t.as_str() != "en-US"
            && self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::SaveAs)
        {
            self.refuse_language_change_in_measured_start("CurrReport.FormatRegion")?;
        }
        // A region the platform does not know raises at the assignment, in a report started by Run and in a SaveAs: the blank
        // text (`Invalid language ID supplied: 0.`, Argument), `zz-ZZ` and the neutral culture `de` (`An unsupported language was
        // selected`, ReportFormatCultureNotFound); the log stops after `before=` (corpus:"BD Region Tests":
        // 773-801 BdSetter_ZzZZ and BdSetter_Blank, corpus:"BD Region Tests"/BdSetter_Neutral, corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS BdSetter_Neutral). `zz-ZZ` is fine as the property
        // (corpus:"LT Y Report Props Tests"/FormatRegion_UnknownRegion_XmlOrError); other texts are not pinned.
        if let Some(Value::Text(t) | Value::Code(t)) = args.first()
            && let Some(error) = region_setter_error(t)
            && matches!(
                self.report.report_preview_pinned.last(),
                Some(crate::state::ReportStart::Run | crate::state::ReportStart::SaveAs)
            )
            && !self.report.variable_region
            && self.report.curr_report_language.is_none()
        {
            return Err(error);
        }
        if !args.is_empty() {
            self.report_culture_set(running, args.first());
        }
        match args.first() {
            Some(Value::Text(t) | Value::Code(t))
                if self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run) =>
            {
                let t = t.to_string();
                // Only a region set after a language makes a document (corpus PR 3087); one set before keeps main's answers.
                let language_first = self.report.curr_report_language.is_some();
                let was_after_language = std::mem::replace(&mut self.report.region_after_language, language_first);
                match self.report.curr_report_language {
                    None if t == "en-US" => self.report.format_region = None,
                    None => self.report.format_region = Some(t),
                    // `en-US` after 1031, 1036 or 1033: the run goes on, the region reads back empty and Format keeps
                    // following the language (corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS_Run, corpus:"BD Region Tests"/BdSetterLanguage_1036_EnUS_Run, corpus:"BD Region Tests"/BdSetterLanguage_1033_EnUS_Run
                    // `after=... language=N region=[]`).
                    Some(l @ (1031 | 1036 | 1033)) if t == "en-US" => {
                        // Over a region that a trigger set after a language it reads back `en-US`, every time it is set: the
                        // region of a document, de-DE under 1031, or an `en-US` kept so (corpus PR 3087, BC 28.5 standalone
                        // app). `region()` formats as none.
                        let keeps = was_after_language
                            && !self.report.region_property
                            && self.report.format_region.as_deref().is_some_and(|previous| {
                                al_builtins::format::document_region(previous).is_some()
                                    || previous == "en-US"
                                    || (previous == "de-DE" && l == 1031)
                            });
                        if keeps {
                            al_builtins::assumptions::assume(
                                al_builtins::assumptions::Assumption::ReportDocumentCulturePairs,
                            );
                        }
                        self.report.format_region = keeps.then_some(t);
                    }
                    // `de-DE` after `CurrReport.Language := 1031` (corpus:report:"LT PnC Rpt Lang"/OnPreReport `region1:de-DE`), and the pairs of
                    // `language_region_pinned` and of `document_pair`: the region is kept and reads back.
                    Some(l) if language_region_pinned(l, &t) || al_builtins::format::document_pair(l, &t) => {
                        self.report.format_region = Some(t.clone());
                        al_builtins::format::in_document(&t, self);
                    }
                    // The same after 2057 or 3079 with no region in force (corpus PR 3103 "Test Report Language Shapes").
                    Some(l) if t == "en-US" && self.language_alone(l) => {
                        al_builtins::assumptions::assume(
                            al_builtins::assumptions::Assumption::ReportLanguageEveryStart,
                        );
                    }
                    Some(l) => {
                        return unsupported(format!(
                            "CurrReport.FormatRegion := '{t}' after CurrReport.Language := {l} (only 'en-US' after 1031, 1036 and 1033 and the pairs BdRegionTests.al measures are pinned)"
                        ));
                    }
                }
                Ok(Value::Null)
            }
            // A SaveAs that has the region of its variable: setting another one there is not pinned.
            Some(_) if self.report.variable_region => unsupported(
                "CurrReport.FormatRegion := in a SaveAs whose report variable set FormatRegion (not pinned)",
            ),
            // `CurrReport.FormatRegion :=` in a trigger of a SaveAs Xml (OnPreReport) before the first data item opens: the region of
            // the formats from then on, the `formatRegion` of the header and the data items and the culture of the columns
            // (corpus:"BD Region Tests"/BdSetter_EnGB, corpus:"BD Region Tests"/BdSetter_JaJP, corpus:"BD Region Tests"/BdSetter_NlNL, corpus:"BD Region Tests"/BdSetter_DeCH, corpus:"BD Region Tests"/BdSetter_ItIT, corpus:"BD Region Tests"/BdSetter_SvSE, corpus:"BD Region Tests"/BdSetter_EnUS, corpus:"BD Region Tests"/BdSetter_EnUS_Run, corpus:"BD Region Tests"/BdSetter_ZzZZ, corpus:"BD Region Tests"/BdSetter_Blank, corpus:"BD Region Tests"/BdSetter_DeDE, corpus:"BD Region Tests"/BdSetter_FrFR, corpus:"BD Region Tests"/BdSetter_DaDK, corpus:"BD Region Tests"/BdSetter_Lower, corpus:"BD Region Tests"/BdSetter_Neutral, corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS BdSetter_*: `after=... region=[nl-NL]`, header, columns; corpus:"BD Region Tests"/BdSetterInPropertyReport_FrFR, corpus:"BD Region Tests"/BdSetterInPropertyReport_EnUS, corpus:"BD Region Tests"/BdSetterInPropertyReport_Blank, corpus:"BD Region Tests"/BdSetterInPropertyReport_None, corpus:"BD Region Tests"/BdSetterInPropertyReport_JaJP in a report with the property).
            // After a language a trigger set, only the pairs of `language_region_pinned` (BdSetterLanguage_*, Y89_Lang_*_D).
            Some(Value::Text(t) | Value::Code(t))
                if (t.as_str() != "en-US" || self.report.region_property)
                    && self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::SaveAs)
                    && self
                        .report
                        .curr_report_language
                        .is_none_or(|l| language_region_pinned(l, t))
                    && self.report.run_language.is_none()
                    && al_builtins::format::Region::parse_setter(t).is_some()
                    && self.report.dataset.as_ref().is_some_and(|d| d.nothing_written()) =>
            {
                let t = t.to_string();
                let r = al_builtins::format::Region::parse_setter(&t).expect("checked");
                let ds = self.report.dataset.as_mut().expect("checked");
                ds.region = Some((t.clone(), r));
                // A language that a trigger set before is pinned with this region (corpus:"BD Region Tests"/Y89_Lang_DaDK_1030_D, corpus:"BD Region Tests"/Y89_Lang_DaDK_1030_R, corpus:"BD Region Tests"/Y89_Lang_NlNL_1043_D, corpus:"BD Region Tests"/Y89_Lang_NlNL_1043_R, corpus:"BD Region Tests"/Y89_Lang_EsES_1034_D, corpus:"BD Region Tests"/Y89_Lang_EsES_1034_R, corpus:"BD Region Tests"/Y89_Lang_SvSE_1053_D, corpus:"BD Region Tests"/Y89_Lang_SvSE_1053_R, corpus:"BD Region Tests"/Y89_Lang_NbNO_1044_D, corpus:"BD Region Tests"/Y89_Lang_NbNO_1044_R, corpus:"BD Region Tests"/Y89_Lang_EnGB_2057_D, corpus:"BD Region Tests"/Y89_Lang_EnGB_2057_R, corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_D, corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_R Y89_Lang_*_D).
                ds.language_wants_region = None;
                self.report.format_region = Some(t);
                // In a report with the property the new region replaces it, `en-US` included, which then reads back as typed
                // (corpus:"BD Region Tests"/BdSetterInPropertyReport_EnUS `region=[en-US]`): it reads like a variable's.
                if std::mem::take(&mut self.report.region_property) {
                    self.report.variable_region = true;
                }
                Ok(Value::Null)
            }
            // Outside a report started by Run a region changes the formats and the dataset of a SaveAs
            // (reports/W3ReportObjectIdPreviewLanguage.al:559-570 FormatRegion_SetDeDE_FormatAndColumns), which is not built;
            // the session's own region changes nothing.
            Some(Value::Text(t) | Value::Code(t)) if t.as_str() != "en-US" => unsupported(format!(
                "CurrReport.FormatRegion := '{t}' in a report not started by Run (its formats and dataset in that region are not built)"
            )),
            Some(Value::Text(_) | Value::Code(_)) => {
                // `en-US` after a language set alone is a pair nobody measured: the dataset keeps its refusal.
                if let Some(ds) = self.report.dataset.as_mut() {
                    ds.language_alone = false;
                }
                Ok(Value::Null)
            }
            None if self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run)
                || (self.report.region_property && self.report.region_in_init.is_none()) =>
            {
                // `en-US` as the property reads back empty (corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat `region=[]`).
                let property = self.report.region_property;
                let region = self
                    .report
                    .format_region
                    .clone()
                    .filter(|r| !(property && r == "en-US"));
                Ok(Value::Text(region.unwrap_or_default().into()))
            }
            // The region a SaveAs got from its variable reads back in its triggers (corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableFormatRegionDeDE
            // `pre ... region=[de-DE]`).
            None if self.report.variable_region || self.report.format_region.is_some() => Ok(Value::Text(
                self.report.format_region.clone().unwrap_or_default().into(),
            )),
            None => Ok(Value::Text(String::new().into())),
            Some(other) => unsupported(format!("CurrReport.FormatRegion with {}", other.describe())),
        }
    }

    /// `CurrReport.Language := n` in a trigger of a SaveAs: the dataset names the language's culture on its top data items and in
    /// its header: `de-DE` for 1031 (corpus:"W3 ObjId Probe"/Language_Set1031_FormatAndColumns `item
    /// language=de-DE`; corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS the header), and the cultures of [`language_culture`], whose datasets
    /// are pinned only with a region a trigger sets after the language (BdRegionTests.al:1350-1460, :1712-1912: `language="es-ES"`
    /// for 1034, `da-DK` for 1030). Another language, a language set after the first data item was written, a language of that
    /// list without its region are not pinned: the dataset is refused when it is written. So is one with captions or labels, unless
    /// they are measured in the language ([`Session::trigger_language_measured`]).
    pub(super) fn saveas_language_set(&mut self, n: i32, running: &Inst) -> Result<(), Signal> {
        self.report_culture_set(running, None);
        if self.report.report_preview_pinned.last() != Some(&crate::state::ReportStart::SaveAs) {
            return Ok(());
        }
        // The dataset in such a language is measured without a FormatRegion only.
        let alone = self.language_alone(n);
        let schema = self.report_schema(running)?;
        let labels = super::dataset_language::report_writes_texts(&schema);
        let texts_measured = self.trigger_language_measured(n);
        let session = self.global_language();
        // A dataset in the language of the variable or of the instance does not follow a later assignment, the same language or
        // another (`reports/dataset_language.rs`).
        let Some(ds) = self.report.dataset.as_mut().filter(|d| !d.language_fixed) else {
            return Ok(());
        };
        if ds.measured_start.is_some() {
            return self.refuse_language_change_in_measured_start("CurrReport.Language");
        }
        if ds.refuses_unmeasured_text {
            ds.culture_unpinned.get_or_insert(format!(
                "the SaveAs dataset after CurrReport.Language := {n} when its texts have a language already (not pinned)"
            ));
            return Ok(());
        }
        let target = match n {
            1033 => None,
            // 2067 without a region: `language="nl-BE" formatRegion="en-US"` on the data item and the column values in en-US
            // (corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067, SaveAs of a report variable and the static SaveAs).
            2067 => Some("nl-BE"),
            _ => match language_culture(n) {
                Some(c) => Some(c),
                None => {
                    ds.culture_unpinned.get_or_insert(format!(
                        "the SaveAs dataset after CurrReport.Language := {n} (only 1031 is pinned, and {} with a region set after it)",
                        "1030, 1034, 1043, 1044, 1053, 2057 and 3079"
                    ));
                    return Ok(());
                }
            },
        };
        let same = ds.language.as_deref() == target;
        let why = if ds.item_opened() {
            // The same language again, row after row (corpus:"Test Report CurrReport Lang"/TestReport_SettingCurrReportLanguage_RunsAndIsReadableBack sets 1031 in every
            // OnAfterGetRecord), changes nothing.
            (!same).then(|| format!("CurrReport.Language := {n} after the dataset's first data item was written"))
        } else {
            ds.language = target.map(str::to_string);
            // What a Word, Excel or Html document holds in such a language is not measured.
            ds.language_alone = alone && (ds.xml || ds.pdf);
            ds.language_wants_region = (n != 1031 && n != 2067 && target.is_some()).then(|| {
                format!("the SaveAs dataset after CurrReport.Language := {n} without a FormatRegion set after it (not pinned)")
            });
            // Kept, not pinned: on BC 29 the company captions of the header stay en-US (refusing them would lose
            // corpus:"Test Report CurrReport Lang"/TestReport_SettingCurrReportLanguage_RunsAndIsReadableBack, which does
            // not read the dataset).
            (labels && target.is_some() && !texts_measured).then(|| {
                format!("CurrReport.Language := {n} with a Labels block (its texts in that language are not pinned)")
            })
        };
        if let Some(why) = why {
            ds.culture_unpinned
                .get_or_insert(format!("the SaveAs dataset after {why}"));
        }
        if same {
            return Ok(());
        }
        // 1033 in session 1033 reads its texts too (the en-US translation unit), and refuses none.
        let texts = (texts_measured || (n == 1033 && session == 1033 && ds.xml)).then_some(n);
        self.set_dataset_text_language(&schema, texts, labels && n != 1033)
    }
}

/// The error `CurrReport.FormatRegion := t` raises for a text the platform rejects, `None` for any other text.
fn region_setter_error(t: &str) -> Option<Signal> {
    match t {
        "" => Some(crate::transactions::al_error_code(
            "Invalid language ID supplied: 0.",
            "Argument",
        )),
        "zz-ZZ" | "de" => Some(crate::transactions::al_error_code(
            &format!(
                "An unsupported language was selected ('{t}' - 'Requested culture is not supported by the current platform')."
            ),
            "ReportFormatCultureNotFound",
        )),
        _ => None,
    }
}

impl Session {
    /// Session en-US with no FormatRegion in force.
    pub(crate) fn no_region_in_session_1033(&self) -> bool {
        self.global_language() == 1033 && al_builtins::format::FormatCtx::region(self).is_none()
    }

    /// Session en-US and a language measured alone, with no FormatRegion (corpus PR 2444 "LT RLN Tests"
    /// RLN_Alone{SaveAs,Run}_*, corpus PR 3091 "Test Report Language Scope").
    fn language_alone(&self, n: i32) -> bool {
        self.no_region_in_session_1033() && matches!(n, 1031 | 2057 | 3079) && !self.report_language_replaced(n)
    }

    /// Whether the words of language `n` are measured under the FormatRegion in force: 1031, 2057 or 3079 in session en-US under
    /// de-DE from the report's property or from its variable (corpus PR 3103 "Test Report Language Shapes"
    /// SaveAsVariableRegionDeDE_Pre2057, RunRegionProperty_Pre2057, ExecuteVariable1031_RegionProperty).
    pub(crate) fn language_in_region(&self, n: i32) -> bool {
        self.global_language() == 1033
            && matches!(n, 1031 | 2057 | 3079)
            && !self.report_language_replaced(n)
            && (self.report.region_property || self.report.variable_region)
            && self.report.format_region.as_deref() == Some("de-DE")
    }

    /// Whether `Format` after `CurrReport.Language := n` is served here: [`Session::language_alone`] or
    /// [`Session::language_in_region`], in a SaveAs, under Run, in OnInitReport, in an Execute or in a Print, also inside another
    /// report. An Execute whose column code the runner leaves out (al-runner issue 12591) keeps its refusal.
    pub(crate) fn language_alone_served(&self, n: i32) -> bool {
        let start = match self.report.report_preview_pinned.last() {
            Some(ReportStart::Execute) => !self.report_columns_left_out(),
            Some(ReportStart::SaveAs | ReportStart::Init | ReportStart::Run) => true,
            _ => false,
        };
        start && (self.language_alone(n) || self.language_in_region(n))
    }

    /// Whether the own `Language` of a report variable is the language of its run from OnPreReport on, also after OnInitReport
    /// set another one: 1031 in session 1033, in a SaveAs, a Run and an Execute (corpus PR 3103 "Test Report Language Start").
    pub(crate) fn variable_language_wins(&self, own: i32) -> bool {
        own == 1031 && self.global_language() == 1033
    }

    /// The language a report variable gives its Run, Execute or Print, with or without the request page and also inside another
    /// report (corpus PR 3103 "Test Report Language Shapes" PrintVariable1031, RunVariable1031_RequestPage,
    /// NestedExecuteVariable1031). Only [`Session::variable_language_wins`] is served, in the first run of the variable. BC runs
    /// column expressions and extension code in that language (ExecuteVariable1031_ColumnExpression,
    /// ExecuteVariable1031_ReportExtension); the runner leaves them out (al-runner issue 12591), so such a report is refused.
    pub(super) fn run_variable_language(&mut self, inst: &Inst) -> Result<Option<i32>, Signal> {
        let Some((i, language, region)) = self.variable_culture_of(inst) else {
            return Ok(None);
        };
        if language.is_none() && region.is_none() {
            return Ok(None);
        }
        if region.is_some() || !language.is_some_and(|own| self.variable_language_wins(own)) {
            return unsupported(
                "Run or Execute of a report variable whose Language or FormatRegion was set (only Language 1031 in session \
                 1033 is measured)",
            );
        }
        if self.columns_left_out_of(inst) {
            return unsupported(
                "Run or Execute of a report variable whose Language was set, of a report with a column expression or a report \
                 extension (the code of its columns is not run there)",
            );
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
        self.report.variable_culture[i].spent = true;
        Ok(language)
    }

    /// The `Language` and `FormatRegion` a report variable gives its SaveAs, which uses them up.
    pub(super) fn save_variable_culture(&mut self, inst: &Inst) -> Result<(Option<i32>, Option<String>), Signal> {
        let Some((i, language, region)) = self.variable_culture_of(inst) else {
            return Ok((None, None));
        };
        if language.is_some() || region.is_some() {
            let culture = &mut self.report.variable_culture[i];
            (culture.spent, culture.saved) = (true, true);
        }
        Ok((language, region))
    }

    /// Whether the innermost report was started by Run or Execute and a column of it is more than a field or a global variable.
    /// BC evaluates the columns there (corpus PR 3091 "Test Report Language Scope", the `col` entry of the Run_* tests) and the
    /// runner does not, so the names those tests show keep their refusal. A report with an extension counts as one that has.
    pub(crate) fn report_columns_left_out(&self) -> bool {
        if !matches!(
            self.report.report_preview_pinned.last(),
            Some(ReportStart::Run | ReportStart::Execute)
        ) {
            return false;
        }
        let innermost = self.report.report_running.last().and_then(|r| r.inst.upgrade());
        innermost.is_none_or(|inst| self.columns_left_out_of(&inst))
    }

    /// Whether report `inst` has a column that is more than a field or a global variable, or a report extension.
    fn columns_left_out_of(&self, inst: &Inst) -> bool {
        use al_ir::{Expr, Place, Stmt};
        // The instance is borrowed for writing while one of its variables is assigned.
        let Ok(object) = inst.try_borrow().map(|i| i.object as usize) else {
            return true;
        };
        let objects = &self.engine.program.objects;
        let routines = &objects[object].routines;
        let plain = |c: &al_ir::ReportColumn| {
            c.field.is_some()
                || c.routine.and_then(|i| routines.get(i)).is_some_and(|rt| {
                    rt.body
                        .read(|stmts| matches!(stmts, [Stmt::Exit(Some(Expr::Load(Place::Global(_))))]))
                })
        };
        !objects[object]
            .report
            .as_ref()
            .is_some_and(|r| r.items.iter().all(|i| i.columns.iter().all(plain)))
            || super::excel_sheets::extensions_of(objects, object).next().is_some()
    }
}

/// The culture name a dataset writes for language `n`. 1031 is pinned alone; after an assignment the others are pinned only
/// together with a region set after them (reports/runtime/BdRegionTests.al: :1086 `language="da-DK"`, :1350 `es-ES` for 1034,
/// :1388 `en-GB`, :1422 `nl-NL`, :1803 `sv-SE`, :1832 `nb-NO`, :1890 `de-AT`).
pub(crate) fn language_culture(n: i32) -> Option<&'static str> {
    Some(match n {
        1030 => "da-DK",
        1031 => "de-DE",
        1034 => "es-ES",
        1043 => "nl-NL",
        1044 => "nb-NO",
        1053 => "sv-SE",
        2057 => "en-GB",
        3079 => "de-AT",
        _ => return None,
    })
}

/// Whether `CurrReport.FormatRegion := region` after `CurrReport.Language := language` is pinned, in a report started by Run and in
/// a SaveAs (reports/runtime/BdRegionTests.al: :955 de-DE after 1031, :1082 fr-FR after 1030, :1346-1480 es-ES_tradnl after
/// 1034, en-GB after 2057, nl-NL after 1043, da-DK after 1030, :1712-1912 Y89_Lang_* da-DK, nl-NL, es-ES, sv-SE, nb-NO, en-GB and
/// de-AT after their own language). What Format writes then is decided in al-builtins format.rs `format_in_region`.
pub(crate) fn language_region_pinned(language: i32, region: &str) -> bool {
    matches!(
        (language, region),
        (1031, "de-DE")
            | (1030, "fr-FR" | "da-DK")
            | (1034, "es-ES_tradnl" | "es-ES")
            | (2057, "en-GB")
            | (1043, "nl-NL")
            | (1053, "sv-SE")
            | (1044, "nb-NO")
            | (3079, "de-AT")
    )
}
