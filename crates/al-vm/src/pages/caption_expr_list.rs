//! The caption a TestPage shows for a List, Worksheet or ListPart with `DataCaptionExpression` (gap G5-18).
//!
//! The caption of a List, Worksheet or ListPart with DataCaptionExpression (gap G5-18). Entry points:
//! `list_data_caption_expression_caption`, `data_caption_expression_value`.

use super::*;

impl Session {
    /// The caption of a page with a repeater and `DataCaptionExpression`, pinned by
    /// corpus:"LT Y50 DC Tests":
    /// - a List or Worksheet shows `<caption> - <value>`, the expression evaluated at each read: a global set before the run
    ///   (corpus:"LT Y50 DC Tests"/G518_List_GlobalExpr_Set `- X1` after open, Next and GoToKey), a procedure reading Rec's filter (corpus:"LT Y50 DC Tests"/G518_List_FilterExpr, also after
    ///   TestPage.Filter.SetFilter), the current row (corpus:"LT Y50 DC Tests"/G518_List_RowExpr), a Worksheet in a modal handler (corpus:"LT Y50 DC Tests"/G518_Worksheet_ProcExpr);
    /// - an empty value shows the caption alone (corpus:"LT Y50 DC Tests"/G518_List_GlobalExpr_Empty the global left empty, corpus:"LT Y50 DC Tests"/G518_List_FilterExpr no filter);
    /// - on no row (an empty view) the caption alone (corpus:"LT Y50 DC Tests"/G518_List_RowExpr `LT Y50 DC List Row|`);
    /// - the page's DataCaptionFields add nothing next to the expression (corpus:"LT Y50 DC Tests"/G518_List_ExprAndDataCaptionFields);
    /// - a ListPart shows the value alone, without its caption (:452 `Part Alpha`); empty or on no row it is not pinned.
    ///
    /// A new row is not pinned and is refused. A Worksheet whose expression ran at the open shows what that run left
    /// (`data_caption_open.rs`), and so does a Worksheet in a cell of corpus:"TRG Tests", also on its new row
    /// (`ws_trigger_order.rs`).
    pub(super) fn list_data_caption_expression_caption(&mut self, st: &St, base: String) -> Result<String, Signal> {
        if let Some(caption) = self.data_caption_open_caption(st, &base) {
            return caption;
        }
        if let Some(caption) = self.ws_trigger_caption(st, &base) {
            return caption;
        }
        let part = st.borrow().host.is_some();
        {
            let s = st.borrow();
            if s.draft || s.mode == PageMode::New {
                return unsupported("the caption of a list with DataCaptionExpression on a new row (not pinned)");
            }
            if s.cursor == Cursor::None {
                if part {
                    return unsupported(
                        "the caption of a list part with DataCaptionExpression and no row (not pinned)",
                    );
                }
                return Ok(base);
            }
        }
        let value = self.data_caption_expression_value(st)?;
        if value.is_empty() {
            if part {
                return unsupported(
                    "the caption of a list part with DataCaptionExpression whose value is empty (not pinned)",
                );
            }
            return Ok(base);
        }
        if part {
            return Ok(value);
        }
        Ok(format!("{base} - {value}"))
    }

    /// The value of the page's `DataCaptionExpression`, evaluated now.
    pub(super) fn data_caption_expression_value(&mut self, st: &St) -> Result<String, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let Some(r) = engine.program.objects[object]
            .routines
            .iter()
            .position(|x| x.name == ir::DATA_CAPTION_ROUTINE)
        else {
            return unsupported("the caption of a page with DataCaptionExpression (the expression was not compiled)");
        };
        match self.run_walked_code(|s| s.owner_routine(st, None, r))? {
            Value::Text(t) | Value::Code(t) => Ok(t.to_string()),
            _ => unsupported("the caption of a page with DataCaptionExpression (the expression is no text)"),
        }
    }
}
