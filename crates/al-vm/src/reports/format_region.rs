//! `CurrReport.FormatRegion` and `CurrReport.FormatRegion := t` (moved out of `report_builtin`, which the function length ratchet caps).

use super::*;

impl Session {
    /// The report variable `receiver` when no report runs: `Language` and `FormatRegion` are kept with it.
    pub(super) fn variable_outside_run(&self, receiver: &Option<Value>) -> Option<Inst> {
        match receiver {
            Some(Value::Codeunit(rc)) if self.report.report_preview_pinned.is_empty() => Some(rc.clone()),
            _ => None,
        }
    }

    /// The index of `inst` in `variable_culture`, added when missing. A variable whose language or region a SaveAs already
    /// used is refused: what it keeps after that run is not pinned.
    pub(super) fn variable_culture(&mut self, inst: &Inst) -> Result<usize, Signal> {
        self.report.variable_culture.retain(|c| c.inst.strong_count() > 0);
        if let Some(i) = self
            .report
            .variable_culture
            .iter()
            .position(|c| c.inst.upgrade().is_some_and(|x| Rc::ptr_eq(&x, inst)))
        {
            if self.report.variable_culture[i].spent {
                return unsupported(
                    "Language or FormatRegion of a report variable after a SaveAs that used them (not pinned)",
                );
            }
            return Ok(i);
        }
        self.report.variable_culture.push(crate::state::VariableCulture {
            inst: Rc::downgrade(inst),
            language: None,
            region: None,
            spent: false,
        });
        Ok(self.report.variable_culture.len() - 1)
    }

    /// The language and region set on report variable `inst` outside a run, if any.
    pub(super) fn variable_culture_of(&self, inst: &Inst) -> Option<(usize, Option<i32>, Option<String>)> {
        self.report
            .variable_culture
            .iter()
            .position(|c| c.inst.upgrade().is_some_and(|x| Rc::ptr_eq(&x, inst)))
            .map(|i| {
                let c = &self.report.variable_culture[i];
                (i, c.language, c.region.clone())
            })
    }

    /// The key of a filter `SetTableView` gave a data item. The text is written without the language and the region of the
    /// running report, so a filter nobody changed keeps its key inside the run: BC keeps it in a report with a region
    /// (corpus PR 2756, open: "RPT FilterText Region Tests"/Report_FormatRegionPropertyDeDE_SetTableView2031_KeepsTheFilter).
    pub(crate) fn view_filter_key(
        &mut self,
        f: &al_builtins::filter::FieldFilter,
    ) -> Result<crate::state::ViewFilterKey, Signal> {
        let report = &mut self.report;
        let culture = (
            report.format_region.take(),
            report.curr_report_language.take(),
            report.run_language.take(),
        );
        let text = self.filter_text(&f.expr);
        (
            self.report.format_region,
            self.report.curr_report_language,
            self.report.run_language,
        ) = culture;
        Ok((f.field, f.group, text?))
    }

    /// Whether `f` is one of the filters `from_view` a `SetTableView` gave. That a report with a region keeps it is assumed.
    pub(super) fn is_view_filter(
        &mut self,
        from_view: &[crate::state::ViewFilterKey],
        f: &al_builtins::filter::FieldFilter,
    ) -> Result<bool, Signal> {
        let key = self.view_filter_key(f)?;
        let found = from_view.contains(&key);
        if found && self.filter_text(&f.expr).ok().as_ref() != Some(&key.2) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportRegionKeepsTableView);
        }
        Ok(found)
    }

    /// The text of filter `f` on the request page of the report `object`. A date follows the report's `FormatRegion` property, also
    /// when RunRequestPage opens the page and no report runs (corpus PR 2756, open: "RPT FilterText Region Tests"/
    /// Report_FormatRegionPropertyDeDE_RunRequestPage2031_Parameters); the other types are not measured and keep the session's text.
    pub(crate) fn request_page_filter_text(
        &mut self,
        object: usize,
        ty: &al_builtins::value::RtType,
        f: &al_builtins::filter::FieldFilter,
    ) -> Result<String, Signal> {
        let Some(region) = self.request_page_region(object, ty) else {
            return self.filter_text(&f.expr);
        };
        if al_builtins::format::Region::parse(&region).is_some() {
            self.report.format_region = Some(region.clone());
            let text = self.filter_text(&f.expr);
            self.report.format_region = None;
            if text.is_ok() {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FilterDateTextFormatRegion);
                return text;
            }
        }
        // A closing date and a region without a pin keep the session's text; it is not the region's, so the years that had no text
        // before stay refused.
        let days = self.filter_text_with(&f.expr, true)?.replace("C20", "");
        if (2039..=2049).any(|y| days.contains(&format!("{y}-"))) {
            return unsupported(format!(
                "the text of a date filter in the years 2039 to 2049 on the request page of a report with FormatRegion = '{region}' (not pinned)"
            ));
        }
        self.filter_text(&f.expr)
    }

    /// The `FormatRegion` property that the date filters of the request page of the report `object` follow while no run has set
    /// its region.
    fn request_page_region(&self, object: usize, ty: &al_builtins::value::RtType) -> Option<String> {
        let property = self.engine.program.objects[object]
            .report
            .as_ref()?
            .format_region
            .clone()?;
        (self.report.format_region.is_none() && matches!(ty, al_builtins::value::RtType::Date)).then_some(property)
    }

    /// The filter a request page handler sets with `text`. A date written as the region of the report writes it, alone or as the
    /// end of a range, is read in the order of the region (corpus PR 2756, open: "RPT FilterText Region Tests"/
    /// Report_FormatRegionPropertyFrFR_RequestPageFilterTextGivenBack_SameDay).
    pub(crate) fn parse_request_page_filter(
        &self,
        object: usize,
        text: &str,
        ty: &al_builtins::value::RtType,
    ) -> Result<al_builtins::filter::FilterExpr, String> {
        let mut date_ctx = self.query_date_context();
        if let Some(property) = self.request_page_region(object, ty) {
            date_ctx.region = al_builtins::format::Region::parse(&property);
        }
        let region_text = matches!(ty, al_builtins::value::RtType::Date)
            && date_ctx.region.is_some_and(|r| {
                let mut ends = text.split("..").filter(|end| !end.is_empty()).peekable();
                ends.peek().is_some() && ends.all(|end| r.day_of_text(end).is_some())
            });
        if region_text {
            return al_builtins::filter::with_date_context(date_ctx, || self.parse_filter_text(text, ty));
        }
        self.parse_filter_text(text, ty)
    }

    /// The getter and the setter of `FormatRegion` on the running report. Each arm cites the corpus test that pins it.
    pub(super) fn report_format_region(&mut self, args: &[Value]) -> Result<Value, Signal> {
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
        match args.first() {
            Some(Value::Text(t) | Value::Code(t))
                if self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run) =>
            {
                let t = t.to_string();
                match self.report.curr_report_language {
                    None if t == "en-US" => self.report.format_region = None,
                    None => self.report.format_region = Some(t),
                    // `en-US` after 1031, 1036 or 1033: the run goes on, the region reads back empty and Format keeps
                    // following the language (corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS_Run, corpus:"BD Region Tests"/BdSetterLanguage_1036_EnUS_Run, corpus:"BD Region Tests"/BdSetterLanguage_1033_EnUS_Run
                    // `after=... language=N region=[]`).
                    Some(1031 | 1036 | 1033) if t == "en-US" => self.report.format_region = None,
                    // `de-DE` after `CurrReport.Language := 1031` (corpus:report:"LT PnC Rpt Lang"/OnPreReport `region1:de-DE`), and the pairs of
                    // `language_region_pinned`: the region is kept and reads back.
                    Some(l) if language_region_pinned(l, &t) => self.report.format_region = Some(t),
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
            Some(Value::Text(_) | Value::Code(_)) => Ok(Value::Null),
            None if self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run)
                || (self.report.region_property && self.report.region_in_init.is_none()) =>
            {
                // `en-US` as the property reads back empty (corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat `region=[]`).
                let region = self.report.format_region.clone().filter(|r| r != "en-US");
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
    /// list without its region and the Labels block in another language are not pinned: the dataset is refused when it is written.
    pub(super) fn saveas_language_set(&mut self, n: i32, running: &Inst) -> Result<(), Signal> {
        if self.report.report_preview_pinned.last() != Some(&crate::state::ReportStart::SaveAs) {
            return Ok(());
        }
        let schema = self.report_schema(running)?;
        let labels = !schema.report().labels.is_empty()
            || schema
                .report()
                .items
                .iter()
                .any(|i| i.columns.iter().any(|c| c.include_caption));
        let Some(ds) = self.report.dataset.as_mut() else {
            return Ok(());
        };
        let target = match n {
            1033 => None,
            1031 => Some("de-DE"),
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
        let why = if ds.rows > 0 {
            // The same language again, row after row (corpus:"Test Report CurrReport Lang"/TestReport_SettingCurrReportLanguage_RunsAndIsReadableBack sets 1031 in every
            // OnAfterGetRecord), changes nothing.
            (ds.language.as_deref() != target)
                .then(|| format!("CurrReport.Language := {n} after the dataset's first data item was written"))
        } else {
            ds.language = target.map(str::to_string);
            ds.language_wants_region = (n != 1031 && n != 2067 && target.is_some()).then(|| {
                format!("the SaveAs dataset after CurrReport.Language := {n} without a FormatRegion set after it (not pinned)")
            });
            // Kept, not pinned: on BC 29 the company captions of the header stay en-US (refusing them would lose
            // corpus:"Test Report CurrReport Lang"/TestReport_SettingCurrReportLanguage_RunsAndIsReadableBack, which does
            // not read the dataset).
            (labels && target.is_some()).then(|| {
                format!("CurrReport.Language := {n} with a Labels block (its texts in that language are not pinned)")
            })
        };
        if let Some(why) = why {
            ds.culture_unpinned
                .get_or_insert(format!("the SaveAs dataset after {why}"));
        }
        Ok(())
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

/// The culture name a dataset writes for language `n` set by a trigger, for the languages pinned only together with a region set
/// after them (reports/runtime/BdRegionTests.al: :1086 `language="da-DK"`, :1350 `es-ES` for 1034, :1388 `en-GB`, :1422 `nl-NL`,
/// :1803 `sv-SE`, :1832 `nb-NO`, :1890 `de-AT`).
fn language_culture(n: i32) -> Option<&'static str> {
    Some(match n {
        1030 => "da-DK",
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
