//! The call of one report trigger: what `CurrReport.Skip`, `Break` and `Quit` may do in it and the flow it asked for.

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
        let r = self.call(object, routine, inst, Vec::new());
        self.note_trigger_end(object, kind, &r);
        self.report.report_trigger = saved;
        self.report.flow_unwind = None;
        let flow = self.report.report_flow.take();
        r?;
        Ok(flow)
    }
}
