//! AutoSplitKey on a ListPart read in another order than the primary key ascending (a SubPageView or SourceTableView in
//! another key, or descending): which pages run. `auto_split_part_pinned` is the pinned scenario (also used by the xRec
//! rules), `split_order_known` the pages whose numbers are pinned or measured (for `split_lines.rs`), and
//! `split_view_last_row` the last row OnNewRecord sees there (by `part_new_xrec`).

use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// The pages of `auto_split_part_pinned`.
pub(in crate::pages) const SPLIT_PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &["onnewrecord", "oninsertrecord"],
    part_properties: &["autosplitkey", "delayedinsert", "sourcetableview"],
    part_variable_controls: false,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: false,
    unlinked: false,
    card_part: false,
    view_filter: false,
    sibling_parts: false,
    user_filter: false,
    host_temporary: false,
    part_temporary: false,
};

/// The Card and its part in the cells of "ASN Numbering Other Order" (corpus pull request 2824): no trigger and no property but
/// AutoSplitKey.
const MEASURED_PART: PinnedPart = PinnedPart {
    part_triggers: &[],
    part_properties: &["autosplitkey"],
    ..SPLIT_PAGES
};

impl Session {
    /// The pinned scenario (corpus:"PG SK Split Key Other Order", pages 62613..62621 and codeunit 62622), every fact required; any
    /// other part read in another order is refused as before:
    /// - the pages (`part_pages_are`): a Card host with no trigger whose controls are fields of Rec and this part; a ListPart
    ///   that declares AutoSplitKey, with or without DelayedInsert, a SourceTableView that only sorts, and no trigger but
    ///   OnNewRecord and OnInsertRecord (corpus:page:"PG SK Lines"/OnNewRecord, corpus:page:"PG SK Lines"/OnInsertRecord; they only log, so a part with fewer runs less code); controls over fields
    ///   of Rec without a trigger; no page extension, table extension or subscriber;
    /// - the link and the view: `SubPageLink = "Head Code" = field(Code)` (corpus:page:"PG SK Host PkAsc") on every primary key field but the last,
    ///   which is an Integer (:50); a SubPageView that only sorts (:233, :256, :278); no filter in any filter group but the
    ///   link's (no `where`, no filter the part's code or the test set), a stored table, no marks;
    /// - how the host opened: the test's OpenEdit, or the static `Page.RunModal` whose handler gets the page (:560);
    /// - the test's calls since then (`split_calls_pinned`).
    pub(in crate::pages) fn auto_split_part_pinned(&mut self, st: &St, _rec: &Rec) -> Result<bool, Signal> {
        let by_test = match Self::part_host_opened(st) {
            Some((true, PageMode::Edit, false, false)) => true,
            Some((false, PageMode::Edit, true, true)) => false,
            _ => return Ok(false),
        };
        Ok(self.has_auto_split_key(st)
            && self.part_pages_are(st, &SPLIT_PAGES)?
            && self.part_key_is_link_then_integer(st)?
            && Self::split_calls_pinned(st, by_test))
    }

    /// The pages read in another order whose numbers BC gave: `true` for the pinned scenario, `false` for the cells of corpus
    /// branch probe-autosplitkey-numbering, "ASN Numbering Other Order": a List page (`split_list_measured`) or the part of a
    /// Card (`MEASURED_PART`), the page the test opened with OpenEdit, a table without a trigger of its own or of a field, a
    /// table extension or a subscriber, an Integer as the last key field, no filter but the link's, the host on one row.
    /// `None`, any other one: not measured (issue 11998), so the insert refuses.
    pub(in crate::pages) fn split_order_known(&mut self, st: &St, rec: &Rec) -> Result<Option<bool>, Signal> {
        // The pinned `Next` moves to a row. One past the last row puts a second blank line below that row: measured
        // ("ASN Numbering Other Order", First Next New), not pinned. An empty part shows its blank line above the new one.
        if self.auto_split_part_pinned(st, rec)? {
            let s = st.borrow();
            if s.split.neighbors().0.is_none() || s.split.place().0 == 1 {
                return Ok(Some(true));
            }
        }
        let page_measured = match Self::tree_root(st).1 {
            Some(_) => self.part_pages_are(st, &MEASURED_PART)? && Self::host_stays_under_part(st),
            None => self.split_list_measured(st, rec)?,
        };
        // A trigger of the table can store, change or delete rows while the client keeps its list (issue 11998).
        let table = self.table(rec)?.object as usize;
        let measured = page_measured
            && self.table_runs_no_trigger(table)
            && Self::part_host_opened(st) == Some((true, PageMode::Edit, false, false))
            && matches!(self.split_key_type(rec)?, RtType::Integer);
        Ok(measured.then_some(false))
    }

    /// The List pages of "ASN Numbering Other Order" (corpus pull request 2824): AutoSplitKey, a SourceTableView that only
    /// sorts, fields of Rec without a trigger in a repeater, no other property, trigger or extension, a stored table and no
    /// filter.
    fn split_list_measured(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let engine = self.engine();
        let page_type = &engine.object_facts[st.borrow().object as usize].page_type;
        let controls_ok = page_of(&engine, st).controls.iter().all(|c| match c.kind {
            ir::ControlKind::Repeater => true,
            ir::ControlKind::Field => matches!(c.binding, ir::Binding::Field(_)) && c.triggers.is_empty(),
            _ => false,
        });
        let r = rec.borrow();
        Ok(*page_type == Some(ir::PageType::List)
            && controls_ok
            && self.page_declares_within(st, &[], &["autosplitkey", "sourcetableview"])
            && !r.temporary
            && !r.marked_only
            && r.filters.is_empty())
    }

    /// The test used only the part since it went to the host's row, and then closed the host.
    fn host_stays_under_part(part: &St) -> bool {
        use PartStep::{Host, Own, OwnNo};
        use TestCall::Page;
        Self::part_steps(part).is_some_and(|steps| {
            steps
                .iter()
                .skip_while(|s| matches!(s, Host(Page(PageMethod::GoToKey))))
                .all(|s| matches!(s, Own(_) | OwnNo(_) | Host(Page(PageMethod::Close))))
        })
    }

    /// The calls of the pinned tests on the host and the part, the running one last (reads of the part's fields stand between
    /// them): `GoToKey` on a host the test opened (:386, none in the modal handler :568); then no move (:479), `Last` (:387),
    /// `First` (:420) or `First` and a `Next` that moved (:454); then `New` and one or two values typed into the row (:394,
    /// :553), at most twice (:538 PkAsc_TwoNewRowsInARow); then the host's `Close` or its OK action (:571). Any other call, a
    /// call on the host between them, or a write to the store between two calls is not pinned.
    fn split_calls_pinned(st: &St, by_test: bool) -> bool {
        use PageMethod as M;
        use PartStep::{Host, Own};
        use TestCall::{Other, Page, Write};
        let Some(steps) = Self::part_steps(st) else {
            return false;
        };
        let mut s = &steps[..];
        s = match (by_test, s) {
            (true, [Host(Page(M::GoToKey)), rest @ ..]) => rest,
            (false, _) => s,
            _ => return false,
        };
        s = match s {
            [Own(Page(M::First)), Own(Page(M::Next)), rest @ ..] => rest,
            [Own(Page(M::First | M::Last)), rest @ ..] => rest,
            _ => s,
        };
        for _ in 0..2 {
            let [Own(Page(M::New)), rest @ ..] = s else {
                break;
            };
            let typed = rest.iter().take_while(|c| matches!(c, Own(Write(_)))).count();
            if typed == 0 {
                // The running `New`, or the one that raised "The line cannot be split.".
                return rest.is_empty();
            }
            if typed > 2 {
                return false;
            }
            s = &rest[typed..];
        }
        match s {
            [] => true,
            [Host(Page(M::Close))] => by_test,
            [Host(Page(M::OK))] | [Host(Page(M::OK)), Host(Other(M::Invoke))] | [Host(Other(M::Invoke))] => !by_test,
            _ => false,
        }
    }

    /// The last row of the view of an AutoSplitKey part read in another order, read again: a line the part inserted goes to its
    /// place in the view, the last one too (corpus:"PG SK Split Key Other Order"/SeqDesc_TwoNewRowsInARow `INS 35000 ... | NEW 0
    /// x=35000`: Seq No. 0 sorts last in descending order). `None` for any other part (`part_new_xrec` keeps the window's last
    /// row).
    pub(in crate::pages) fn split_view_last_row(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        if !Self::reads_in_view_order(&rec) || !self.has_auto_split_key(st) || !self.auto_split_part_pinned(st, &rec)? {
            return Ok(None);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::FindLast, &probe, &mut [])?,
            Value::Boolean(true)
        ) {
            Ok(Some(probe.borrow().fields.to_vec()))
        } else {
            Ok(None)
        }
    }
}
