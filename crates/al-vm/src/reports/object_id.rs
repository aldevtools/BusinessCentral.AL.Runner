//! `ObjectId(UseNames)` of a report: `Report 69730`, or with names (the default) `Report <Caption>`, the object name
//! when the report has no Caption (corpus:"PW Refused Builtins Probe"/ReportObjectId_CurrReportInCaptionedReport,
//! corpus:"PW Refused Builtins Probe"/ReportObjectId_CurrReportInReportWithoutCaption,
//! corpus:"PW Refused Builtins Probe"/ReportObjectId_ReportVariable, BC 27.5; also through a Report variable).

use al_builtins::describe::Describe;
use al_builtins::value::Value;

use super::{InitQuit, Session, Signal, unsupported};

impl Session {
    /// `receiver` is the report (the running one for `CurrReport.ObjectId`).
    pub(super) fn report_object_id(&mut self, receiver: Value, args: &[Value]) -> Result<Value, Signal> {
        let inst = self
            .report_instance_after_quit(Some(receiver), InitQuit::Refuses, true)?
            .0;
        let schema = self.report_schema(&inst)?;
        let o = &schema.engine.program.objects[schema.object];
        let names = match args.first() {
            None => true,
            Some(Value::Boolean(b)) => *b,
            Some(other) => return unsupported(format!("Report.ObjectId with {}", other.describe())),
        };
        if !names {
            return crate::object_ids::object_id_text("Report", o.id);
        }
        let caption = match o.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case("Caption")) {
            Some((_, v)) => match crate::recmeta::string_literal(v) {
                Some(c) => c,
                None => return unsupported("Report.ObjectId of a report whose Caption is not a literal"),
            },
            None => o.name.clone(),
        };
        Ok(Value::Text(format!("Report {caption}").into()))
    }
}
