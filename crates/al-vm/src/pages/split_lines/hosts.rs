//! The pages whose new AutoSplitKey lines the cells measured (`split_host_measured`), and the number a line gets on every other
//! page.
//!
//! On a measured page the number, the moves and the xRec of a line come from the rows the client lists (split_lines.rs, moves.rs,
//! changes.rs). On another one all three stay with the rule the corpus pins (corpus:"ASK Tests", corpus:"ASK Range Tests"): the
//! number is counted when the line is saved, between the row the line was started below and the row that is stored after it then.

use super::*;

/// The triggers of the measured pages over a stored table; `onaftergetcurrrecord` is for `SplitLines::walk_reading_rows`.
/// `oninsertrecord` runs in the page's own save, which is not noted: measured on a part whose field OnValidate deletes the row
/// the line was started below (BC 28.5, standalone app of `split_part_second_control_xrec.rs`).
pub(super) const STORED_TRIGGERS: &[&str] = &[
    "onaftergetrecord",
    "onnewrecord",
    "onopenpage",
    "onaftergetcurrrecord",
    "oninsertrecord",
];
const STORED_PROPERTIES: &[&str] = &["autosplitkey", "delayedinsert", "sourcetableview"];

/// The same over a temporary table ("ASN Numbering Temporary", corpus pull request 2824).
const TEMPORARY_TRIGGERS: &[&str] = &["onopenpage", "onclosepage"];
const TEMPORARY_PROPERTIES: &[&str] = &["autosplitkey", "delayedinsert", "sourcetabletemporary"];

/// A new line without a start of its own: the second line of an empty list, 20000 (corpus:"ASK Tests").
const START_OF_EMPTY_LIST: PinnedStart = PinnedStart {
    above: None,
    place: (2, 2),
};

impl Session {
    /// The cells measured the new lines of a page like `st` (corpus pull request 2824): a List or a Worksheet the test opened, or
    /// a ListPart on a Card or on a Document, there not over a temporary table; without an extension, a subscriber, or a trigger
    /// or property the measured pages do not have.
    pub(super) fn split_host_measured(&self, st: &St) -> bool {
        let temporary = self.page_rec(st).borrow().temporary;
        let kind = match self.page_type(st) {
            Some(al_ir::PageType::List | al_ir::PageType::Worksheet) => st.borrow().host.is_none(),
            Some(al_ir::PageType::Other(kind)) if kind == "listpart" => match self.split_host_type(st) {
                Some(al_ir::PageType::Card) => true,
                Some(al_ir::PageType::Document) => !temporary,
                _ => false,
            },
            _ => false,
        };
        let (triggers, properties) = match temporary {
            true => (TEMPORARY_TRIGGERS, TEMPORARY_PROPERTIES),
            false => (STORED_TRIGGERS, STORED_PROPERTIES),
        };
        kind && self.page_declares_within(st, triggers, properties)
    }

    /// The page type of the host of part `st`.
    pub(super) fn split_host_type(&self, st: &St) -> Option<&al_ir::PageType> {
        let host = st.borrow().host.as_ref().and_then(|(host, _)| host.upgrade())?;
        self.page_type(&host)
    }

    /// The new line of page `st` is numbered by the pinned rule alone. A page read in another order has its own list of measured
    /// pages (`split_order_known`).
    pub(super) fn split_keeps_pinned_rule(&self, st: &St) -> bool {
        !Self::reads_in_view_order(&self.page_rec(st)) && !self.split_host_measured(st)
    }

    /// Where the pinned rule starts the line that `New()` (`by_new`) or a landing starts after a line that started at `before`;
    /// the page is still what it was. The line counts from the row the page stands on. `New()` on the blank line a move showed
    /// counts that one too, from the same row (corpus:"LT CD TestPage Leads"/Item59_EnumSubPageLink_NewLine).
    ///
    /// An empty list whose blank line starts low (`SplitLines::blank_of_empty_list`), 10000: a move that finds it still empty
    /// goes back to that line (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_ThenType). `New()` on a part
    /// starts the second line, 20000 (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_New_ThenType); a top-level
    /// list keeps the start. Any other line starts as on an empty list.
    pub(super) fn split_pinned_start(
        &mut self,
        st: &St,
        before: Option<PinnedStart>,
        by_new: bool,
    ) -> Result<Option<PinnedStart>, Signal> {
        if Self::on_listed_row(st) {
            let key = self.row_key(&self.page_rec(st))?;
            return Ok(Some(PinnedStart {
                above: key.last().and_then(key_number),
                place: (1, 1),
            }));
        }
        let s = st.borrow();
        let on_shown_line = s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty;
        Ok(before.and_then(|start| match start.above {
            Some(_) if by_new && on_shown_line => Some(PinnedStart { place: (2, 2), ..start }),
            Some(_) => None,
            None if by_new && s.host.is_some() => Some(START_OF_EMPTY_LIST),
            None => Some(PinnedStart { place: (1, 1), ..start }),
        }))
    }

    /// The number the pinned rule gives a line that started at `start`. `None`: no pin has the line, which was started from a
    /// blank one above a stored row.
    pub(super) fn split_pinned_number(
        &mut self,
        rec: &Rec,
        start: PinnedStart,
    ) -> Result<Option<Result<Value, Signal>>, Signal> {
        let ty = self.split_key_type(rec)?;
        let below = match start.above {
            Some(above) => {
                let after = FilterExpr::Gt(ops::convert(Value::Decimal(above), &ty)?);
                self.split_stored(rec, false, RecordOp::FindFirst, after)?
            }
            None => None,
        };
        if start.place.0 > 1 && below.is_some() {
            return Ok(None);
        }
        let number = split_formula(start.above, below, start.place, &ty);
        Ok(Some(number.and_then(|n| ops::convert(Value::Decimal(n), &ty))))
    }

    /// The number of the new line of page `st`, which keeps the pinned rule.
    pub(super) fn split_number_by_pins(&mut self, st: &St, rec: &Rec) -> Result<Value, Signal> {
        let start = st.borrow().split.pinned.unwrap_or(START_OF_EMPTY_LIST);
        self.split_pinned_number(rec, start)?.unwrap_or_else(|| {
            unsupported(
                "AutoSplitKey of a line started from the placeholder line below a negative line or above another line (not pinned)",
            )
        })
    }
}
