//! Where a Card stands after one of its actions set filters the row Rec stands on at the action's end does not pass: on the
//! row `Find('=><')` finds from there (the next matching row, else the one before), and with no matching row the Card closes
//! and the TestPage is not open any more. Measured by corpus PR 2058 at c322d074 (`HCL`:
//! tests/al-language/testpage/filters/HandedFilterCardLanding.al, `HPF`: HandedFilterPageFacts.al):
//! - Rec's position at the action's end decides, not the start row (HCL fact 1 and 2): SetRange alone :853 and with
//!   CurrPage.Update(false) :901 land rows 1/2/3/4 on 2/2/4/4; FindFirst :869 on 2, FindLast :885 on 4, Get(2) and Get(1)
//!   :949 on 2 from every row; Next :973 on 2/4/4/4; Modify of another field :917 shows the passing row with its new value and
//!   lands a failing one on the next match; a Modify that makes the row pass :933 stays on it.
//! - No row after it: the one before (HPF:2709 `row 4, IdThree` lands on 3); no row at all closes the Card ("The TestPage is
//!   not open." on the next read, Next and Close, HPF:2709 `row 2, IdNine`).
//! - The Card of the cells: a plain Card opened with OpenView (fields and actions, HCL:853-:973, HPF:2709; OnOpenPage,
//!   HandedFilterSources.al:1562 `Card_FiltersBySource`, its `action` case invokes FlagTrue at :1545). The variants (OpenEdit :989, a ListPart :1005, field triggers :1021, Editable = false
//!   :1037 and :1069, OnAfterGetRecord / OnAfterGetCurrRecord :1053) keep main's row: their action and row trigger bodies are
//!   not checked.
//!
//! Every cell starts the action on Rec with no filter, no MarkedOnly and the primary key ascending, on a stored row with no
//! unsaved edit, runs one of the bodies of `card_action_body.rs` (`BODIES`: SetRange first, at most one more statement), and ends
//! with Rec equal to its stored row and one filter in filter group 0: `SetRange(Flag, true)` (the Boolean body rows), or `SetRange(Id, 3)`
//! and `SetRange(Id, 9)` on the Integer field that alone is the primary key (the Integer body rows only), the primary key ascending
//! and no MarkedOnly (`card_end_view_measured`). The Boolean view needs a matching row at or after the row the action started on
//! (`match_from`; the cells' rows 1 to 4 each start on one). The page states only the properties of the cell pages (`card_landing_page`).
//! Every other page, route, body and state keeps main's row, and `Find` is not asked about it: another end view (`Flag = false`,
//! another Integer field, another key, descending, MarkedOnly, a filter group, a Code or an Option filter, no filter or two), an
//! action with an extension trigger, a page extension trigger, a subscriber, another page trigger, a systempart, a part.
//! After a landing only the calls of the cells follow (`refuse_after_card_landing`): field reads, `Filter.GetFilter`, Next and Close.
//! The controls are those of the cell pages (`cell_control`).
//! Assumption card-action-filtered-row-lands. Entry points: `card_action_start` and `card_lands_after_action` (by
//! `run_action_body`).

use super::card_action_body::BodyEnd;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageRecv};
use al_builtins::record_op::RecordOp;

impl Session {
    /// Before the body of an action on page `st`: Rec's fields when it has the view of every cell (no filter, no MarkedOnly,
    /// the primary key ascending: HCL:853 `start ... flag filter=`, HandedFilterSources.al:1562 `start=-`), else `None`.
    pub(super) fn card_action_start(&self, st: &St) -> Option<Vec<Value>> {
        if !self.has_source(st) {
            return None;
        }
        let rec = self.page_rec(st);
        let r = rec.borrow();
        (r.filters.is_empty() && !r.marked_only && r.key == 0 && r.ascending).then(|| r.fields.to_vec())
    }

    /// After the body of an action on page `st`: a measured Card whose Rec no longer passes its own filters moves to the row
    /// `Find('=><')` finds, or closes when there is none (module header). `start`: `card_action_start` before the body.
    pub(super) fn card_lands_after_action(
        &mut self,
        st: &St,
        start: Option<(Vec<Value>, BodyEnd)>,
    ) -> Result<(), Signal> {
        let Some((start, end)) = start else {
            return Ok(());
        };
        if !self.card_landing_page(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if !self.card_end_view_measured(&rec, end)? {
            return Ok(());
        }
        // The Boolean view was measured with a matching row at or after the row the action started on (rows 1 to 4 of every cell start
        // on one: HCL:853-:973, HPF:2709); a view with none keeps main's row.
        if end == BodyEnd::Flag && !self.match_from(&rec, &start)? {
            return Ok(());
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(());
        };
        if !Self::same_values(&rec.borrow().fields, &stored) {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".to_string().into())])?,
            Value::Boolean(true)
        ) {
            return Ok(());
        }
        assume(Assumption::CardActionFilteredRowLands);
        st.borrow_mut().card_landed = true;
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".to_string().into())])?;
        if matches!(found, Value::Boolean(true)) {
            let fields = probe.borrow().fields.clone();
            rec.borrow_mut().fields = fields;
        } else {
            self.mark_closed(st);
            st.borrow_mut().card_landed = true;
        }
        Ok(())
    }

    /// Whether a row that passes Rec's filters is the row `start` or comes after it in the key order.
    fn match_from(&mut self, rec: &Rec, start: &[Value]) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = start.to_vec().into();
        for how in ["=", ">"] {
            self.ret_used = true;
            if matches!(
                self.record_op(RecordOp::Find, &probe, &mut [Value::Text(how.to_string().into())])?,
                Value::Boolean(true)
            ) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The view every action of the cells ends with, by equality: `SetRange(Flag, true)` (HCL:853-:973), or `SetRange(Id, 3)` and
    /// `SetRange(Id, 9)` (HPF:2709) on the Integer field that alone is the primary key; one filter in filter group 0, the
    /// primary key ascending and no MarkedOnly. Any other end view (`Flag = false`, an Integer field outside the primary key,
    /// another key, descending, MarkedOnly, a filter group, a Code or an Option filter, no filter or two) keeps main's row, and
    /// `Find` is not asked about it.
    fn card_end_view_measured(&self, rec: &Rec, end: BodyEnd) -> Result<bool, Signal> {
        use al_builtins::filter::FilterExpr;
        let table = self.table(rec)?;
        let r = rec.borrow();
        let measured = |f: &al_builtins::filter::FieldFilter| {
            f.group == 0
                && match (&f.expr, end) {
                    (FilterExpr::Range(Some(Value::Boolean(true)), Some(Value::Boolean(true))), BodyEnd::Flag) => true,
                    (FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b))), BodyEnd::Id) => {
                        a == b && table.keys[0] == [f.field]
                    }
                    _ => false,
                }
        };
        Ok(r.key == 0 && r.ascending && !r.marked_only && matches!(r.filters.as_slice(), [f] if measured(f)))
    }

    /// The Card of the cells (module header): the plain Card of every action body (HCL:853-:973): PageType Card over a stored
    /// table, opened with the test's OpenView at the top level, still as it opened, on a stored row with no edit, with field
    /// controls without triggers, no part, no Editable property, no page trigger but OnOpenPage, no page extension trigger and no
    /// subscriber.
    fn card_landing_page(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let s = st.borrow();
        let rec = self.page_rec(st);
        let only = |names: &[&str]| page.triggers.iter().all(|(n, _)| names.contains(&n.as_str()));
        // The properties the cell pages state (HCL:101-:106, HPF:856-:861); every other one keeps main's row.
        let cell_properties = engine.program.objects[object].properties.iter().all(|(k, _)| {
            ["pagetype", "sourcetable", "applicationarea", "caption"]
                .iter()
                .any(|p| k.eq_ignore_ascii_case(p))
        });
        let plain = s.mode == PageMode::View
            && page.controls.iter().all(Self::cell_control)
            && cell_properties
            && only(&["onopenpage"]);
        engine.object_facts[object].page_type == Some(al_ir::PageType::Card)
            && s.opened_by_test
            && matches!(s.mode, PageMode::View | PageMode::Edit)
            && !s.modal
            && s.host.is_none()
            && s.still_as_opened()
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
            && plain
            && page.dropped_parts == 0
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !rec.borrow().temporary
    }

    /// A control of the cell pages (HCL:101-:123, HPF:856-:880, HFS:181-:231): a group, a field of the source table without a trigger,
    /// or an action whose only trigger is OnAction and which runs no object; each states ApplicationArea and nothing else. A Repeater,
    /// a CueGroup, a SystemAction, an ActionGroup, a part, and a Visible, Enabled, Editable, Importance, Promoted or RunObject on a
    /// control keep main's row.
    fn cell_control(c: &al_ir::Control) -> bool {
        use al_ir::{Binding, ControlKind};
        c.props.iter().all(|(k, _)| k.eq_ignore_ascii_case("applicationarea"))
            && c.run_object.is_none()
            && c.action_ref.is_none()
            && match c.kind {
                ControlKind::Group => c.triggers.is_empty(),
                ControlKind::Field => c.triggers.is_empty() && matches!(c.binding, Binding::Field(_)),
                ControlKind::Action => c.triggers.iter().all(|(n, _)| n == "onaction"),
                _ => false,
            }
    }

    /// After a landing the client calls of the cells follow, and no other (`PageState::card_landed`): a field read (HCL:543
    /// `ReadsBase`, HPF:2723), `Filter.GetFilter` (HCL:543, HFS:743-:755 `AllCard`), `Next` and `Close` (HCL:556, HPF:2731). Previous,
    /// First, Last, GoToKey, GoToRecord, `Filter.SetFilter`, another action and the other reads of a field are not measured on a landed
    /// Card. The landing changes only the page's own record copy and its open flag, both of the page state that ends with the test.
    pub(super) fn refuse_after_card_landing(&self, st: &St, recv: PageRecv, name: PageMethod) -> Result<(), Signal> {
        if recv == PageRecv::Page {
            return Ok(());
        }
        let measured = match recv {
            PageRecv::TestField => Self::field_read(name),
            PageRecv::TestPage => matches!(
                name,
                PageMethod::Next
                    | PageMethod::Close
                    | PageMethod::Filter
                    | PageMethod::OpenView
                    | PageMethod::OpenEdit
                    | PageMethod::OpenNew
            ),
            PageRecv::TestFilter => name == PageMethod::GetFilter,
            _ => false,
        };
        // A Card the landing closed (`open` is false) is not opened again on the same variable: no cell does.
        let reopens = matches!(name, PageMethod::OpenView | PageMethod::OpenEdit | PageMethod::OpenNew);
        if st.borrow().card_landed && (!measured || reopens && !st.borrow().open) {
            return unsupported(format!(
                "TestPage.{}() on a Card after an action's filter landed it on another row (only field reads, Filter.GetFilter, Next and Close are measured)",
                name.name()
            ));
        }
        Ok(())
    }
}
