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
//! After a landing every call runs main's own code on the landed row and filter: the 64 cells `Calls_*` (HandedFilterCardLanding.al,
//! corpus PR 2058, rounds at d993559723 and 259c15ffd5; two views, the bodies SetRange alone, Modify, Get and Next, start rows 1 and 4)
//! show the runner's landed state equals BC's for the moves, reads, properties, filters, a second Invoke and the readers. The one
//! read that differs is served: `Filter.GetFilter` of the Flag field after the first `Filter.SetFilter(Flag, '0')` or `'1'`
//! reads `0` or `1` where main's code reads `No` or `Yes` (`card_landed_flag_number_read`, `Calls_Flag_Filter_*` :1990-:2024), on the field the Flag-view landing filtered until the next action is invoked (`card_landed_flag_field`). Other texts and fields keep main's read.
//! The Card arrives on the found row as a client move does (`arrive`); that this equals a GoToKey's is by the shared code, not measured
//! (no cell has a table trigger or page code reading xRec; a table with a FlowField, a FlowFilter, a CaptionClass or an AutoFormatExpression keeps main's row). A Card a landing moved, or one the test ran `Filter.SetFilter` on, starts no
//! landing (`card_action_start` is `None`): a second action, also after the user filter was cleared, runs as main's code on the landed state.
//! The controls are those of the cell pages (`cell_control`).
//! Assumption card-action-filtered-row-lands. Entry points: `card_action_start` and `card_lands_after_action` (by
//! `run_action_body`).

use super::card_action_body::BodyEnd;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// Before the body of an action on page `st`: Rec's fields when it has the view of every cell (no filter, no MarkedOnly,
    /// the primary key ascending: HCL:853 `start ... flag filter=`, HandedFilterSources.al:1562 `start=-`), else `None`. A Card a landing
    /// moved, and one the test ran `Filter.SetFilter` on, start no landing: the cells' actions all began on a freshly opened Card, so a
    /// second action, also after the user filter was cleared, runs as main's code on that state.
    pub(super) fn card_action_start(&self, st: &St) -> Option<Vec<Value>> {
        if !self.has_source(st) || st.borrow().card_landed || !st.borrow().card_set_filter_fields.is_empty() {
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
        let Some(view_field) = self.card_end_view_measured(&rec, end)? else {
            return Ok(());
        };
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
        // The client's own move to the row: `Find('=><')` on Rec itself (its filters stay), then the arrival every move makes (`arrive`: xRec,
        // the row's FlowFields and expressions, the current-record trigger), so the state after the landing is the one a GoToKey leaves.
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::Find, &rec, &mut [Value::Text("=><".to_string().into())])?,
            Value::Boolean(true)
        ) {
            // The Card stands as the cells' Card did after its action (`Calls_*`, start rows 1 and 4). The mark serves
            // `card_landed_flag_number_read`; a Card that stays keeps main's state and no mark. The Flag view also records its field:
            // the one filter `card_end_view_measured` accepted (`Range(true, true)`, group 0), the filter the cells' SetFilter replaced.
            st.borrow_mut().card_landed = true;
            st.borrow_mut().card_landed_flag_field = (end == BodyEnd::Flag).then_some(view_field);
            self.arrive(st)?;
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
    /// `Find` is not asked about it. Returns the field of that one filter.
    fn card_end_view_measured(&self, rec: &Rec, end: BodyEnd) -> Result<Option<usize>, Signal> {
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
        Ok(match r.filters.as_slice() {
            [f] if r.key == 0 && r.ascending && !r.marked_only && measured(f) => Some(f.field),
            _ => None,
        })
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
            && !self.table_has_unmeasured_fields(&rec)
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !rec.borrow().temporary
    }

    /// A field of the source table the cells did not have: a CaptionClass or an AutoFormatExpression (`arrive` runs those expressions,
    /// `fill_field_caption_expressions`, `fill_format_procedures`), a FlowField or a FlowFilter (`arrive` calculates them). The table of
    /// every cell has plain stored fields only (HCL:38-:59), so a table with such a field keeps main's row.
    fn table_has_unmeasured_fields(&self, rec: &Rec) -> bool {
        let engine = self.engine();
        let table = rec.borrow().table as usize;
        engine.program.objects[table].table.as_ref().is_none_or(|t| {
            t.fields.iter().any(|f| {
                f.calc.is_some()
                    || f.flow_filter
                    || f.properties.iter().any(|(k, _)| {
                        k.eq_ignore_ascii_case("CaptionClass") || k.eq_ignore_ascii_case("AutoFormatExpression")
                    })
            })
        })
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

    /// `Filter.SetFilter(<field>, ...)` ran on the page: the field is marked, so no landing starts after it (`card_action_start`),
    /// and what an earlier SetFilter left to serve ends (`card_number_read_ends`).
    pub(super) fn note_card_set_filter(&self, st: &St, pos: usize) {
        self.card_number_read_ends(st, None, PageMethod::SetFilter, &[]);
        let mut s = st.borrow_mut();
        // The shape was read before this call (`card_number_read_shape`): the first SetFilter of any field is the cells' only one.
        s.card_landed_flag_field = None;
        if !s.card_set_filter_fields.iter().any(|(f, _)| *f == pos) {
            s.card_set_filter_fields.push((pos, false));
        }
    }

    /// The field a `Filter.SetFilter(args)` about to run is the one shape whose `Filter.GetFilter` right after it the runner
    /// answers apart from main (`card_landed_flag_number_read`): the first SetFilter on a Boolean field since the landing, with
    /// the text `0` or `1`, on the field the Flag-view landing filtered (`card_landed_flag_field`, recorded at the landing, ended at the
    /// next action invoke: a Flag filter a later action set, or another Boolean field's, is not the landing's) and still over
    /// the filter the landing left. The cells read `0` and `1` there (HandedFilterCardLanding.al
    /// `Calls_Flag_Filter_Start1` :1990, `sf-flag0` :1999, `sf-flag1` :2000, and `sf0get` :2526); main's code reads `No` and `Yes`.
    /// The Start4 cells (:2007, :2016, :2017, `sf0get` :2560) are a stay (row 4 already passes `SetRange(Flag, true)`): BC reads `0`
    /// and `1` there too, and that shape keeps main's read here (no mark on a stay). Read before the SetFilter runs;
    /// `card_number_read_arm` marks it after.
    pub(super) fn card_number_read_shape(&self, st: &St, args: &[Value]) -> Option<usize> {
        use al_builtins::filter::FilterExpr;
        if !st.borrow().card_landed {
            return None;
        }
        let pos = super::filter::field_arg(args, 0).ok()?;
        let Some(Value::Text(text) | Value::Code(text)) = args.get(1) else {
            return None;
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec).ok()?;
        let boolean = matches!(table.fields.get(pos)?.ty, al_builtins::value::RtType::Boolean);
        let first = !st.borrow().card_set_filter_fields.iter().any(|(f, _)| *f == pos);
        // The field the landing's Flag view filtered, still the landing's filter (`card_landed_flag_field`, ended by the next action).
        let landing_flag = st.borrow().card_landed_flag_field == Some(pos);
        let over_landing_flag = landing_flag
            && rec.borrow().filters.iter().any(|f| {
                f.field == pos
                    && f.group == 0
                    && matches!(
                        &f.expr,
                        FilterExpr::Range(Some(Value::Boolean(true)), Some(Value::Boolean(true)))
                    )
            });
        (first && boolean && matches!(text.as_ref(), "0" | "1") && over_landing_flag).then_some(pos)
    }

    /// The SetFilter of `card_number_read_shape` ended without an error: its GetFilter is served until anything else happens.
    pub(super) fn card_number_read_arm(&self, st: &St, pos: usize) {
        let mut s = st.borrow_mut();
        if let Some((_, number_read)) = s.card_set_filter_fields.iter_mut().find(|(f, _)| *f == pos) {
            *number_read = true;
        }
    }

    /// `Filter.GetFilter(<Boolean field>)` after the first `Filter.SetFilter(field, '0')` or `'1'` on a landed Card reads `0` or `1`
    /// (the cells of `note_card_set_filter`), where main's code reads the filter text `No` or `Yes`. Every other text, order and
    /// field, and the Integer view (no Flag filter to replace), keep main's read (assumption card-action-filtered-row-lands).
    pub(super) fn card_landed_flag_number_read(
        &self,
        st: &St,
        pos: usize,
        first: Option<&al_builtins::filter::FieldFilter>,
    ) -> Option<String> {
        let served = st.borrow().card_landed && st.borrow().card_set_filter_fields.contains(&(pos, true));
        let text = first
            .filter(|f| served && f.group == 0)
            .and_then(|f| super::filter_reading::number_text(&f.expr));
        text.filter(|t| t == "0" || t == "1")
            .inspect(|_| assume(Assumption::CardActionFilteredRowLands))
    }

    /// What keeps and what ends the read `card_landed_flag_number_read` serves. The cells run, between the SetFilter and the
    /// `Filter.GetFilter(Flag)` they report, a helper that reads the controls (`IdCtl.Value()`, `FlagCtl.Value()`, `TxtCtl.Value()`)
    /// and `Filter.GetFilter(Id)` (HandedFilterCardLanding.al :543, :1264, :1427, :1580; `sf0get` :2231 reads GetFilter(Flag) in the
    /// call and again after). Only those keep the mark: the `Value` of a control without an argument (`Value(x)` is a write; the `As*` readers appear in no cell between a
    /// SetFilter and the read, so they end it), `Filter.GetFilter` of any field (a repeated GetFilter of the same field stays served), `Filter.SetFilter` (which ends
    /// the earlier mark itself and arms its own) and taking the `Filter` handle. Every other TestPage or TestField call ends it
    /// (an action invoke, a move, `SetValue`, an `As*` reader, `Close`, `Filter.SetCurrentKey`, `Filter.Ascending`, and any method not listed
    /// here).
    /// The record of the field (`card_landed_flag_field`) ends with the mark, and with it every call that is not one of those:
    /// the cells run nothing else between the landing and the SetFilter than their helper's reads (`ReadCF`, HandedFilterCardLanding.al
    /// :1264-:1268: `Value()` of the Id, Flag and Txt controls and `Filter.GetFilter(Id)` and `GetFilter(Flag)`; :1403 before the
    /// action, :1408 after it), so a move, `SetValue`, an `As*` reader, `Value(x)`, `SetCurrentKey`, `Ascending` or a `SetFilter` of another
    /// field before the Flag SetFilter keeps main's read. (A `SetFilter` ends the record in `note_card_set_filter`, after its own shape is read.)
    /// Called by `page_op` for every call of the test on a page; `args` are the call's arguments.
    pub(super) fn card_number_read_ends(&self, st: &St, target: Option<&ControlTarget>, m: PageMethod, args: &[Value]) {
        use PageMethod::{Filter, GetFilter, SetFilter, Value as ValueMethod};
        let keeps = match target {
            None => m == Filter,
            Some(ControlTarget::Filter) => matches!(m, GetFilter | SetFilter),
            Some(ControlTarget::Control(_)) => m == ValueMethod && args.is_empty(),
            Some(_) => false,
        };
        if keeps {
            return;
        }
        let mut s = st.borrow_mut();
        s.card_landed_flag_field = None;
        s.card_set_filter_fields
            .iter_mut()
            .for_each(|(_, number_read)| *number_read = false);
    }
}
