//! The answers of a `Report.SaveAs` that stops before the save table (moved out of `report_save_core`): a processing-only report, and
//! a report with columns and no layout at all.

use super::*;

impl Session {
    /// A report with columns and no layout at all: the rendering formats stop after OnInitReport with the error, which a used result
    /// turns into false (corpus:"LT RptPreRender Pdf": P195_SaveAsPdf_PreRenderingOrder and its
    /// Word, Excel and Html siblings, the call in a TryFunction).
    pub(super) fn save_of_report_without_layout(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        at: usize,
        result_used: bool,
    ) -> Result<Option<Value>, Signal> {
        let Some(e) = self.no_valid_layout(schema)? else {
            return Ok(None);
        };
        if self.report_init(inst)? {
            return unsupported("CurrReport.Quit in OnInitReport of a report with no layout (not pinned)");
        }
        if at == 0 {
            self.report_mark_executed(inst);
        }
        if result_used {
            self.last_error = e;
            return Ok(Some(Value::Boolean(false)));
        }
        Err(Signal::Error(Box::new(e)))
    }

    /// corpus:"Probe Col SaveAs"/SaveAs_Xml_ProcessingOnlyReport_IsRefused, corpus:"Probe Col SaveAs"/SaveAs_Xml_ErrorInATrigger_ReturnsFalseWithTheErrorText: false with the text and the code
    /// `ReportProcessingOnly`, no trigger runs and nothing is written. With the answer dropped
    /// BC's behaviour is not pinned. `xml` is `None` for a format other than Xml, and for Xml whether the save goes to a
    /// stream with no RecordRef and an empty parameters string (`save_as_after_quit`).
    pub(super) fn save_of_processing_only(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        xml: Option<bool>,
        at: usize,
        quit: bool,
        result_used: bool,
    ) -> Result<Value, Signal> {
        // The Xml SaveAs of a processing-only report runs OnInitReport before it answers false
        // (corpus:"LT RpT Trigger Order"/SaveAs_NestedItems_Order, corpus:"LT RpT Trigger Order"/SaveAs_Siblings_Order SaveAs_NestedItems_Order, SaveAs_Siblings_Order;
        // corpus:"LT PnH Ext Tests"/One_Extension_FullOrder_Execute_And_SaveAs). For the other formats that is not pinned and no trigger runs.
        if let Some(stream) = xml
            && at != 0
            && self.report_init(inst)?
        {
            return self.save_as_after_quit(schema, stream, result_used);
        }
        // The request page's OnInit follows, as in a run without the page (corpus:"LT AE Report Handler":
        // 133-145 SaveAs_WithReportHandler `OnInitReport;RP OnInit ...;` with an empty parameters string; with parameters the
        // same error follows and OnPreReport does not run, corpus:"LT Y68 SC Tests"/Q1_SaveAs_SelfClosing_ProcessingOnlyIsRefused).
        if xml.is_some() && at != 0 {
            self.request_page_init_unshown(inst, schema)?;
        }
        if let Some(stream) = xml
            && at == 0
            && quit
        {
            return self.save_as_after_quit(schema, stream, result_used);
        }
        let error = al_builtins::native::AlError {
            message: format!(
                "Report {} is a processing-only report. Output cannot be rendered and saved to a file.",
                self.object_id_of(schema.object as u32)?
            ),
            code: "ReportProcessingOnly".into(),
            call_stack: String::new(),
            ..Default::default()
        };
        // The statement form raises the same error (corpus:"Probe SaveAs Column Details":
        // ProcessingOnlyReport_StatementFormRaises, corpus:"PW Report SaveAs Columns Probe":
        // ProcessingOnly_AnswerDropped_AsserterrorForm); with the answer used it is returned as false.
        if !result_used {
            return Err(Signal::Error(Box::new(error)));
        }
        self.last_error = error;
        Ok(Value::Boolean(false))
    }
}
