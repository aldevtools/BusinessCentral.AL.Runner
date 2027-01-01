//! The parameters `RunRequestPage` returns when OnQueryClosePage refused the close of its page: the report ran first, and the text
//! holds the view each data item has after that run, without `Options` (assumption `request-page-query-close-false-handler`).
//! Entry point: `parameters_after_run` (by `run_request_page.rs`). The parameters of a page that closed with OK are
//! `Session::request_parameters`.

use super::*;
use crate::pages::request::{data_item_element, parameters_element};

impl Session {
    /// The report's data items first, then those of each reportextension in object id order, the order of `Run::all_items`
    /// (corpus-pr3194:"QCL View Tests"/Added_Params, corpus-pr3194:"QCL View Tests"/Nested_Params). A report without data items
    /// gives an empty root (corpus-pr3194:"QCL Ext Tests"/ParamsNoItems_Leave).
    pub(super) fn parameters_after_run(&mut self, run: &Run) -> Result<String, Signal> {
        let mut items = String::new();
        for r in run.all_items() {
            let item = run.item(r);
            let rec = self.report_item_record(run, r)?;
            let view = self.view_after_run(&rec, &item.link)?;
            items.push_str(&data_item_element(&item.name, &view));
        }
        if !items.is_empty() {
            items = format!("<DataItems>{items}</DataItems>");
        }
        Ok(parameters_element(&run.engine.program.objects[run.object], &items))
    }

    /// The view of data item `rec` after the run. Filter group 2 is not written
    /// (corpus-pr3194:"QCL Run Tests"/View_Group2_PreDataItem, corpus-pr3194:"QCL Run Tests"/View_Group2_PostReport), and neither
    /// is the filter its DataItemLink `link` put on it for a row of the parent
    /// (corpus-pr3194:"QCL View Tests"/Nested_Range_Child).
    fn view_after_run(&mut self, rec: &Rec, link: &[(usize, usize)]) -> Result<String, Signal> {
        let mut shown = rec.borrow().working_copy();
        let by_link =
            |f: &al_builtins::filter::FieldFilter| f.group == LINK_GROUP && link.iter().any(|(own, _)| *own == f.field);
        shown.filters.retain(|f| f.group != 2 && !by_link(f));
        self.parameter_view(&Rc::new(RefCell::new(shown)))
    }
}
