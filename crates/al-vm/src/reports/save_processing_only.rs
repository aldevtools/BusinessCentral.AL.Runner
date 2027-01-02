//! The answer of a `Report.SaveAs` of a processing-only report (moved out of `report_save_core`).

use super::*;

impl Session {
    /// corpus:"Probe Col SaveAs"/SaveAs_Xml_ProcessingOnlyReport_IsRefused, corpus:"Probe Col SaveAs"/SaveAs_Xml_ErrorInATrigger_ReturnsFalseWithTheErrorText: false with the text and the code
    /// `ReportProcessingOnly`, no trigger runs and nothing is written. With the answer dropped
    /// BC's behaviour is not pinned. `xml` is `None` for a format other than Xml, and for Xml whether the save goes to a
    /// stream with no RecordRef and an empty parameters string (`save_as_after_quit`).
    pub(super) fn save_of_processing_only(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        xml: Option<bool>,
        quit: bool,
        call: &save_trigger_error::FailedSave<'_>,
    ) -> Result<Value, Signal> {
        // The Xml SaveAs of a processing-only report runs OnInitReport before it answers false
        // (corpus:"LT RpT Trigger Order"/SaveAs_NestedItems_Order, corpus:"LT RpT Trigger Order"/SaveAs_Siblings_Order SaveAs_NestedItems_Order, SaveAs_Siblings_Order;
        // corpus:"LT PnH Ext Tests"/One_Extension_FullOrder_Execute_And_SaveAs). For the other formats that is not pinned and no trigger runs.
        let result_used = call.result_used;
        if let Some(stream) = xml
            && !call.by_variable
        {
            match self.static_save_init(inst, call)? {
                Ok(true) => return self.save_as_after_quit(schema, stream, result_used),
                Ok(false) => {}
                Err(answer) => return Ok(answer),
            }
        }
        // The request page's OnInit follows, as in a run without the page (corpus:"LT AE Report Handler":
        // 133-145 SaveAs_WithReportHandler `OnInitReport;RP OnInit ...;` with an empty parameters string; with parameters the
        // same error follows and OnPreReport does not run, corpus:"LT Y68 SC Tests"/Q1_SaveAs_SelfClosing_ProcessingOnlyIsRefused).
        if xml.is_some() && !call.by_variable {
            self.request_page_init_unshown(inst, schema)?;
        }
        if let Some(stream) = xml
            && call.by_variable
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
        self.replace_last_error(error);
        Ok(Value::Boolean(false))
    }
}
