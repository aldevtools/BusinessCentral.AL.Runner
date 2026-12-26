//! The call of one report trigger: what `CurrReport.Skip`, `Break` and `Quit` may do in it, the flow it asked for, and the .NET
//! culture it runs in (`dotnet_culture.rs`).

use super::*;

impl Session {
    /// Runs a report trigger and returns what it asked for with Skip, Break or Quit.
    pub(super) fn report_trigger_call(
        &mut self,
        object: usize,
        routine: usize,
        inst: Inst,
        kind: TrigKind,
    ) -> Result<Option<Flow>, Signal> {
        let saved = self.report.report_trigger.replace((self.depth + 1, kind));
        self.report.report_flow = None;
        let culture = self.trigger_dotnet_culture(object, kind);
        let outer_culture = std::mem::replace(&mut self.report.dotnet_culture, culture);
        let r = self.call(object, routine, inst, Vec::new());
        self.report.dotnet_culture = outer_culture;
        self.note_trigger_end(object, kind, &r);
        self.report.report_trigger = saved;
        self.report.flow_unwind = None;
        let flow = self.report.report_flow.take();
        r?;
        Ok(flow)
    }
}
