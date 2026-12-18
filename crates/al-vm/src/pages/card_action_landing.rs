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
//! After a landing the Card answers the calls of the cells `Calls_*` (corpus PR 2058 at d993559723) and refuses the others
//! (`refuse_after_card_landing`).
//! The controls are those of the cell pages (`cell_control`).
//! Assumption card-action-filtered-row-lands. Entry points: `card_action_start` and `card_lands_after_action` (by
//! `run_action_body`).

use super::card_action_body::{BodyEnd, Calls, Measured};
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
        start: Option<(Vec<Value>, Measured)>,
    ) -> Result<(), Signal> {
        let Some((start, measured)) = start else {
            return Ok(());
        };
        let end = measured.end;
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
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".to_string().into())])?;
        if matches!(found, Value::Boolean(true)) {
            let fields = probe.borrow().fields.clone();
            rec.borrow_mut().fields = fields;
            // The runner moved Rec: the Card stands as the cells Card did after its action (`Calls_*`, start rows 1 and 4), and the calls
            // that follow are the cells (`refuse_after_card_landing`). A Card that stays keeps main state and no mark.
            st.borrow_mut().card_landed = Some(measured);
        } else {
            self.mark_closed(st);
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

    /// The calls a landed Card answers (`PageState::card_landed`), by the cells `Calls_*` of corpus PR 2058 (HandedFilterCardLanding.al, codeunit
    /// "TP CL Tests"; round 1 at d993559723, round 2 at 259c15ffd5) and the old cells `Card_A*`. Which calls, by the body that landed the Card
    /// (`Calls`): after every body the reads of the landed row, Next, Filter.GetFilter and Close (the old cells :853-:973); after `Txt := 'M'`
    /// with Modify, `Get(2)` and `Next()` also GoToKey, Previous, AsBoolean and AsInteger (`Calls_Body_*` :2810-:2907); after `SetRange(Flag, true)`
    /// alone and `SetRange(Id, 3)` every call of the cells: GoToKey :1730-:1831, First, Last, Previous :1832-:1921, a second Invoke :1922-:1989
    /// and :2432-:2477, Filter.SetFilter :1990-:2057, Editable, Visible and Caption of a control and Editable of the page :2058-:2123 and
    /// :2444-:2500, Close and OpenView on the same variable :2124-:2191, GoToRecord :2502-:2518 and :2776-:2792, Enabled of an action, the page
    /// Caption and the readers :2519-:2533 and :2793-:2807. The runner's answers on the landed state equal the cells'. Not measured, so
    /// refused: the read of a Boolean field's filter after a SetFilter on it (BC reads 0, the runner `<no>`:
    /// `refuse_get_filter_after_card_set_filter`), SetValue, AssertEquals, the Find...Field calls, the field readers other than Value, AsBoolean and
    /// AsInteger, and every call after a landing through a body whose cells did not run it. A page the landing closed answers as every closed
    /// page does (the cells `Calls_IdNone_*`: TestPageNotOpened on each call, OpenView opens row 1), so it is never refused. The mark ends with
    /// the open: `mark_closed`, `forget_flags_at_reopen`.
    pub(super) fn refuse_after_card_landing(&self, st: &St, recv: PageRecv, name: PageMethod) -> Result<(), Signal> {
        let Some(landed) = st.borrow().card_landed else {
            return Ok(());
        };
        if recv == PageRecv::Page || !st.borrow().open {
            return Ok(());
        }
        let (body, all) = (landed.calls >= Calls::Body, landed.calls == Calls::All);
        let measured = match (recv, name) {
            (PageRecv::TestField, PageMethod::Value) => true,
            (PageRecv::TestField, PageMethod::AsBoolean | PageMethod::AsInteger) => body,
            (PageRecv::TestField, PageMethod::Editable | PageMethod::Visible | PageMethod::Caption) => all,
            (PageRecv::TestPage, PageMethod::Next | PageMethod::Close | PageMethod::Filter) => true,
            (PageRecv::TestPage, PageMethod::GoToKey | PageMethod::Previous) => body,
            (
                PageRecv::TestPage,
                PageMethod::First
                | PageMethod::Last
                | PageMethod::GoToRecord
                | PageMethod::Editable
                | PageMethod::Caption
                | PageMethod::OpenView
                | PageMethod::OpenEdit
                | PageMethod::OpenNew,
            ) => all,
            (PageRecv::TestFilter, PageMethod::GetFilter) => true,
            (PageRecv::TestFilter, PageMethod::SetFilter) => all,
            (PageRecv::TestAction, PageMethod::Invoke | PageMethod::Enabled) => all,
            _ => false,
        };
        if !measured {
            return unsupported(format!(
                "TestPage.{}() on a Card whose action filter the landing measured, a call or view that no cell measured",
                name.name()
            ));
        }
        Ok(())
    }

    /// `Filter.SetFilter(<field>, ...)` on a Card the landing moved: the data answer is the cells' (`Calls_Flag_Filter_*`, :1990-:2057:
    /// `'0'` row 1, `'1'` row 2, `'2..4'` row 2, `'3'` an empty row). The read of a Boolean field's filter after it is not: BC reads 0
    /// where the runner reads `<no>` (`refuse_get_filter_after_card_set_filter`), so the Boolean field is marked here.
    pub(super) fn note_card_set_filter(&self, st: &St, pos: usize, boolean: bool) {
        let mut s = st.borrow_mut();
        if boolean && s.card_landed.is_some() && !s.card_set_filter_fields.contains(&pos) {
            s.card_set_filter_fields.push(pos);
        }
    }

    /// `Filter.GetFilter(<Boolean field>)` after `Filter.SetFilter` on that field on a Card the landing moved reads 0 in BC and `<no>` in
    /// the runner (`Calls_Flag_Filter_*`, HandedFilterCardLanding.al:1990-:2057): refused. The same read on a page that did not land
    /// keeps main's answer, and so does a Boolean field no SetFilter touched.
    pub(super) fn refuse_get_filter_after_card_set_filter(&self, st: &St, pos: usize) -> Result<(), Signal> {
        let s = st.borrow();
        if s.card_landed.is_some() && s.card_set_filter_fields.contains(&pos) {
            return unsupported(
                "TestFilter.GetFilter of a Boolean field after TestFilter.SetFilter on it on a Card whose action filter the landing measured \
                 (BC reads 0 there, the runner reads the filter text no)",
            );
        }
        Ok(())
    }
}
