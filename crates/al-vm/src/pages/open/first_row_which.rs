//! The Which of the first OnFindRecord of an open whose OnOpenPage left Rec on a row of its view (al-runner issue 10481).
//!
//! A page that declares OnFindRecord is asked `=><` when it opens (`page_first_row`). When its own code (OnOpenPage, or
//! OnInit on a database source) left Rec on a stored row it is asked `=>` instead, in two shapes:
//! - pinned: a List (no host) whose Rec is past the first row of its view (pages/list-order/AiListOrderTests.al:851, :871):
//!   `onopenpage_left_rec_past_the_first_row`;
//! - Rec on the first row of its view, in the cells of corpus PR 2044 (pinned) and of corpus PRs 2072 (merged as
//!   e5f2752), 2141 (merged as 9a79f35) and 2156 (merged as 342302b); assumed until the last three are in the corpus
//!   pin (`onopenpage-first-row-find-forward`; `onopenpage_left_rec_on_the_first_row`).
//!
//! A part of a measured cell of its host's open asks `=>` too when its OnOpenPage left Rec on a row, whichever row, also
//! after its host's read deleted the rows (`part_open_pins.rs` `open_cell_first_read_forward`). The load lines of a
//! ListPlus host have a gate of their own (`load_lines_which.rs`). The further hosts of a part that asks `=>` (a
//! Document, a ListPlus, a Card whose OnAfterGetRecord asks the part's Update) are `first_row_hosts.rs`.
//!
//! Every other shape with Rec on the first row keeps `=><`, main's answer, until a probe measures it. On the first row, only
//! OnFindRecord code whose every outcome the cells measure is served, read before it runs (`first_find_measured`,
//! `first_find_body.rs`); every other code keeps `=><`. When that `=>` answers false, OnFindRecord is asked again with `=><`
//! with Rec as before the first ask (`find_at_open`; corpus PRs 2249, 2505, 2567, 2630 and 2666, al-runner issue 11156,
//! `onopenpage-first-row-other-answers`). Entry points: `Session::onopenpage_row_asks_forward`, `Session::find_at_open`.

use super::first_row_hosts::FirstRowRoute;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use al_builtins::value::RtType;

/// The types of the fields the cells' inserts write.
const CODE_10: RtType = RtType::Code(Some(10));
const TEXT_30: RtType = RtType::Text(Some(30));

/// What the landing of a first-row `=>` answer must know (`PageState::first_row_landing`); nothing for any other open.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) struct FirstRowLanding {
    /// The answer that showed the row may have left Rec off the first row (`FindLast`, `Find('+')`, `Get`).
    pub(crate) off_first: bool,
    /// The count FlowField Rec held calculated or assigned as the page opened: the client's read of the first row again
    /// shows it blank (corpus PR 2630 OpenFirstRowSecondAsk.al:2110 List_CalcKey_True_OneAskShowsFirstRow, :2398
    /// List_SetAlt_FalseThenGetNone_AsksAgainShowsFirstRow; SystemId and the Date Filter stay). None where a repeater field
    /// control shows the count (`CountControl::Field`).
    pub(crate) blank_on_read_again: Option<usize>,
}

/// Which rule asks the open's first OnFindRecord `=>`, if any.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(in crate::pages) enum Forward {
    No,
    PastTheFirstRow,
    /// With `lands_last`, a true answer to `=>` may leave Rec on the last row (`FindLast`, `Find('+')`); with
    /// `second_moves`, a true answer to the second ask may leave it off the first row (`FindLast`, `Get`).
    OnTheFirstRow {
        lands_last: bool,
        second_moves: bool,
        changed_count: Option<usize>,
        /// A count a repeater field control holds: a find of the open's OnFindRecord reads the row with it calculated.
        find_calculates: Option<usize>,
    },
}

/// Rec's buffer against its stored row, in a measured shape (`rec_holds_its_stored_row`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Held {
    /// Every field as stored.
    Exactly,
    /// One field (its index) differs, of a kind a cell measured.
    Field(usize, Changed),
}

/// What a served reading of OnFindRecord asks of the gate (`first_find_measured`).
pub(super) struct Served {
    /// More than a find with the Which or true over the stored row (`other_answers_measured`).
    uses_other: bool,
    /// A true answer may leave Rec on the last row (`FindLast`, `Find('+')`).
    lands_last: bool,
    /// The second ask may move Rec off the first row (`Forward::OnTheFirstRow`).
    second_moves: bool,
    /// Every path of `=>` answers the result of a find with the Which.
    pub(super) plain_find: bool,
    /// Every path of `=>` answers true with no find.
    true_without_find: bool,
}

/// The controls of a page that may show a changed count (corpus PR 2666 OpenFirstRowSingleAnswer.al, the `*_FieldCtl_*`
/// and `*_ExprCtl_*` cells, :4773-:4891).
#[derive(Clone, Copy, PartialEq, Eq)]
enum CountControl {
    None,
    /// `field(..; Rec.<count>)` in the repeater: the row read again holds the count (:1315; no blank).
    Field,
    /// `field(..; Format(Rec.<count>))` in the repeater: blank as without a control (:1392).
    Format,
    /// Any other expression control, or one written another way: no cell.
    Other,
}

/// OnNextRecord as the cells write it (2505 OpenFirstRowAnswers.al:297-:302, 2567 OpenFirstRowCombos.al:293-:298), directly
/// or through their log's procedure (2505 :251-:254).
const NEXT_DIRECT: &str = "begin exit(Rec.Next(Steps)); end";
const NEXT_LOGGED: &str = "var Log: Codeunit \"«L»\"; begin exit(Log.Next(Rec, Steps)); end";
const NEXT_PROCEDURE: &str = "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end";
pub(super) const ADD_PROCEDURE: &str = "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end";

/// The kind of the one field Rec's buffer holds apart from its stored row.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Changed {
    /// A count over the counted table's first key field, holding what a recount gives.
    CountOverKey,
    /// Such a count holding something else: assigned.
    AssignedCountOverKey,
    /// A count over a field outside the counted table's key (`LinesAlt` of corpus PRs 2249 and 2505).
    CountOutsideKey,
    DateFilter,
    SystemId,
    /// A Blob of a database source, not loaded.
    Blob,
}

impl Session {
    /// Whether the open's first OnFindRecord of `st` gets `=>` because its OnOpenPage left Rec on a stored row (see the
    /// module header). Not in lookup mode; the caller asks only for a page that declares OnFindRecord.
    pub(super) fn onopenpage_row_asks_forward(&mut self, st: &St) -> Result<Forward, Signal> {
        if st.borrow().lookup || !self.is_list(st) {
            return Ok(Forward::No);
        }
        // The temporary list of `temp_list_opens_from_rec` is asked `=>` also with Rec on the first row (the probe's
        // `FindOpen_*_RecOnRow1` cells, assumption `temp-list-opens-from-rec`).
        let temp_list = st.borrow().before_first_open_row && self.note_temp_list_open(st)?;
        Ok(if self.onopenpage_left_rec_past_the_first_row(st)? {
            Forward::PastTheFirstRow
        } else if let Some(forward) = self.onopenpage_left_rec_on_the_first_row(st)? {
            forward
        } else if temp_list {
            assume(Assumption::TempListOpensFromRec);
            Forward::PastTheFirstRow
        } else if self.load_lines_first_read_forward(st)? {
            Forward::PastTheFirstRow
        } else if self.open_cell_first_read_forward(st)? {
            // A measured part cell asks a plain `=>`, as a row past the first one does (`part_open_pins.rs`).
            Forward::PastTheFirstRow
        } else {
            Forward::No
        })
    }

    /// The client puts the first row of an open back into Rec to read it again: `stored`, without the count the first-row
    /// rule's landing blanks (`FirstRowLanding::blank_on_read_again`).
    pub(in crate::pages) fn put_first_row_back(&mut self, st: &St, rec: &Rec, stored: Vec<Value>) {
        rec.borrow_mut().fields = stored.into();
        let blank = st.borrow().first_row_landing.blank_on_read_again;
        if let Some(field) = blank {
            let table = rec.borrow().table as usize;
            let initial = self.initial_fields(table);
            rec.borrow_mut().fields[field] = initial[field].clone();
        }
    }

    /// The find of an open's first read with `which`. On the first-row rule, a false answer to `=>` is followed by one more
    /// ask, `=><`, with Rec as it was before the first ask (so on the first row also after a `FindLast`), and the open goes on
    /// with that answer: true reads on from where OnFindRecord left Rec, false shows no row (corpus PR 2249, the
    /// `*_SetSystemId` cells; corpus PR 2505 OpenFirstRowAnswers.al, the FalseAnswer cells :702, FindThenFalse :714,
    /// FindLastThenFalse :750, FalseComparison :798, FalseThenTrueWithoutFind :810, AlwaysFalse :822). Only `first_find_measured` code gets here, which answers false only where a cell does.
    ///
    /// `None` when no row is shown, else what its landing must know.
    pub(super) fn find_at_open(
        &mut self,
        st: &St,
        which: &str,
        forward: Forward,
    ) -> Result<Option<FirstRowLanding>, Signal> {
        let Forward::OnTheFirstRow {
            lands_last,
            second_moves,
            changed_count,
            find_calculates,
        } = forward
        else {
            return Ok(self.nav_find(st, which)?.then(FirstRowLanding::default));
        };
        let landing = |off_first| FirstRowLanding {
            off_first,
            blank_on_read_again: changed_count,
        };
        let rec = self.page_rec(st);
        let before = rec.borrow().working_copy();
        // Corpus PR 2666 OpenFirstRowSingleAnswer.al:4773 `Part_*_FieldCtl_Plain`: `Rec.Find(Which)` leaves the row's own
        // count on Rec. Only for this ask.
        if let Some(field) = find_calculates {
            rec.borrow_mut().auto_calc.push(field);
        }
        let found = self.nav_find(st, which);
        if find_calculates.is_some() {
            rec.borrow_mut().auto_calc.clone_from(&before.auto_calc);
        }
        if found? {
            return Ok(Some(landing(lands_last)));
        }
        *rec.borrow_mut() = before;
        Ok(self.nav_find(st, "=><")?.then(|| landing(second_moves)))
    }

    /// Whether the OnOpenPage of a page of its own left Rec on a row of its view, with a primary key that is not blank, other than
    /// the first row of the view (the shape of AiListOrderTests.al:851, :871).
    fn onopenpage_left_rec_past_the_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().host.is_some() || !self.declares(st, "onopenpage") {
            return Ok(false);
        }
        if !self.rec_on_a_stored_row(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(!self.on_first_row_of_view(&rec)?)
    }

    /// Rec's primary key is not blank and names a stored row of its view (found on a copy, so Rec does not move).
    pub(in crate::pages) fn rec_on_a_stored_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let table = self.table(&rec)?;
        let blank: Vec<Value> = table.keys[0]
            .iter()
            .map(|&f| self.default_value(&table.fields[f].ty))
            .collect();
        if Self::same_key(&key, &blank) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ))
    }

    /// Rec left on the first row of its view as the page opens, in the measured shapes. Pinned (corpus PR 2044):
    /// corpus:"LT OFR Tests": List_OpenView_FirstRow (`FindFirst`, OpenView), List_OpenEdit_FirstRow, List_Run_FirstRow,
    /// List_RunModal_FirstRow, Host_OpenView_PartFirstRow, List_OpenView_GetFirstRow (`Get`),
    /// List_OpenView_FilteredFirstRow, RealList_OpenView_FirstRow (database source), List_OpenView_FirstRow_NoWarmOpen.
    /// Not in the corpus pin yet: corpus PRs 2072 (merged as e5f2752), 2141 (merged as 9a79f35) and 2156 (merged as
    /// 342302b) (2141's and 2156's cells are cited where they are checked: `rec_holds_its_stored_row`,
    /// `first_row_route_measured`, `host_measured`, `later_part`). Lines of
    /// pages/onopenpage-moves-rec/OpenFirstRowWhich.al at e5f2752 on corpus master (2044's cells and 2072's), the same
    /// on the three BC versions of the corpus CI: the open's first OnFindRecord gets `=>` (`F:=>=Yes;R:R1;...`) whatever placed Rec on the
    /// first row and whatever the route:
    /// - routes: :814 List_OpenView_FirstRow, :844 List_OpenEdit_FirstRow, :861 List_Run_FirstRow (`Page.Run` behind
    ///   `TestPage.Trap`), :880 List_RunModal_FirstRow (static `Page.RunModal` under a ModalPageHandler), the hosts of
    ///   `first_row_route_measured`; the first open of the page in the session too (:782 List_OpenView_FirstRow_NoWarmOpen),
    ///   so the runner, which does not tell them apart, needs no fact for it;
    /// - sources, on a temporary source: `FindFirst` (:814), `Get` (:918), `Find('-')` (:1065), `FindSet` (:1075),
    ///   `FindLast` and `Next(-1)` twice (:1085), `GetBySystemId` (:1095), Insert alone (:959 one row, :979 R3, R2, R1),
    ///   `FindFirst` in a view of one row (:969), `Find('=')` (:1105), `Rec.Copy(Buffer, true)` with no read on Rec
    ///   (:1115); on a database source `FindFirst` in OnOpenPage (:938) or in OnInit, OnOpenPage leaving Rec or finding
    ///   again (:1125, :1146);
    /// - views: no filter, or on the temporary source `SetRange("No.", 'R2', 'R3')` on the one-field primary key (:928,
    ///   `F:=>=Yes;R:R2;...`).
    ///
    /// The facts every cell shares, each checked: the page unextended with no subscriber, declaring OnOpenPage,
    /// OnFindRecord, OnNextRecord and OnAfterGetRecord and no other trigger but an OnInit on a database source; on a
    /// temporary source its OnOpenPage moved Rec (`onopenpage_kept_rec`); the view in its primary key, ascending in
    /// every field, with no mark; Rec's buffer the stored row (`rec_holds_its_stored_row`), the state every source
    /// above leaves; OnFindRecord's code one whose every outcome a cell measures (`first_find_measured`).
    fn onopenpage_left_rec_on_the_first_row(&mut self, st: &St) -> Result<Option<Forward>, Signal> {
        if !self.page_code_measured(st) || st.borrow().onopenpage_kept_rec {
            return Ok(None);
        }
        let Some(route) = self.first_row_route(st) else {
            return Ok(None);
        };
        let other_host = route == FirstRowRoute::OtherHost;
        let rec = self.page_rec(st);
        // The cells of the other hosts show the whole view in one window, unfiltered.
        if other_host && !(rec.borrow().filters.is_empty() && self.on_first_row_of_one_load(&rec)?) {
            return Ok(None);
        }
        let pk = self.table(&rec)?.keys[0].clone();
        let view_measured = {
            let r = rec.borrow();
            let filters_measured = match r.filters.as_slice() {
                [] => true,
                [f] => {
                    r.temporary
                        && f.group == 0
                        && pk == [f.field]
                        && f.equal_ends != Some(al_builtins::filter::EqualEnds::Text)
                        && matches!(f.expr, al_builtins::filter::FilterExpr::Range(Some(_), Some(_)))
                }
                _ => false,
            };
            r.key == 0
                && r.ascending
                && r.field_descending == 0
                && filters_measured
                && r.marks.is_empty()
                && !r.marked_only
        };
        // The routes the cells measure a buffer that differs from its stored row on (`rec_holds_its_stored_row`): a List the
        // test opened with OpenView, and the only part of a Card over a temporary source, unfiltered (corpus PR 2630
        // OpenFirstRowSecondAsk.al:557, the `Part_*` cells).
        let list_open_view = {
            let s = st.borrow();
            s.host.is_none() && s.opened_by_test && !s.caught_by_trap && s.mode == PageMode::View
        };
        let lone_part = !other_host
            && self.is_only_part_of_its_host(st)
            && rec.borrow().temporary
            && rec.borrow().filters.is_empty();
        if !view_measured || !self.rec_on_a_stored_row(st)? {
            return Ok(None);
        }
        let Some(held) = self.rec_holds_its_stored_row(&rec, list_open_view || lone_part)? else {
            return Ok(None);
        };
        if !self.on_first_row_of_view(&rec)? {
            return Ok(None);
        }
        let other = !other_host && self.other_answers_measured(st, held, list_open_view);
        let Some(Served {
            mut uses_other,
            lands_last,
            second_moves,
            plain_find,
            true_without_find,
        }) = self.first_find_measured(st, held, other)
        else {
            return Ok(None);
        };
        // The cells of the other hosts answer with a find with the Which.
        if other_host && !plain_find {
            return Ok(None);
        }
        let changed_count = match held {
            Held::Field(i, Changed::CountOverKey | Changed::AssignedCountOverKey | Changed::CountOutsideKey) => Some(i),
            _ => None,
        };
        // Next to other parts, the cells of the other answers have one kind of later part.
        if uses_other && !self.later_parts_as_the_other_answers_cells(st) {
            return Ok(None);
        }
        // A control that may show the changed field, whatever its kind: cells have one only over a calculated count.
        let control = match held {
            Held::Field(i, _) => self.count_control(st, i),
            Held::Exactly => CountControl::None,
        };
        // What this PR's answers ask `=>` that main does not: more than the plain ones, and any changed buffer on a part.
        let new_here = uses_other || (lone_part && held != Held::Exactly);
        // No cell of these answers has a control that may show a FlowField other than the changed count.
        let changed_field = match held {
            Held::Field(i, _) => Some(i),
            Held::Exactly => None,
        };
        if new_here && self.a_control_may_show_another_flow_field(st, changed_field) {
            return Ok(None);
        }
        if new_here && control != CountControl::None {
            // With a control on the changed field, only its cells (corpus PR 2666): a calculated count, the only ListPart
            // with a plain find, or a temporary List with true and no find.
            let calculated = match held {
                Held::Field(_, Changed::CountOverKey) => true,
                Held::Field(i, Changed::CountOutsideKey) => !self.count_is_assigned(&rec, i),
                _ => false,
            };
            let a_cell = (lone_part && plain_find) || (list_open_view && rec.borrow().temporary && true_without_find);
            if !(matches!(control, CountControl::Field | CountControl::Format) && calculated && a_cell) {
                return Ok(None);
            }
        } else if lone_part && matches!(held, Held::Field(_, Changed::AssignedCountOverKey)) {
            // No cell of a part has an assigned count over the key.
            return Ok(None);
        }
        // No pin of the first-row rule has a part with a changed field: the recorded evidence is the other-answers cells.
        uses_other |= lone_part && held != Held::Exactly;
        // Every cell of the other answers has OnNextRecord written as below. A true answer off the first row steps back over
        // the view as it opens: only a view the runner's read serves so. Else main's `=><` (no new refusal).
        if (uses_other && !self.next_record_as_the_cells(st))
            || ((lands_last || second_moves) && !self.open_read_from_the_last_row_served(&rec)?)
        {
            return Ok(None);
        }
        // Not pinned yet: corpus PRs 2072, 2141 and 2156 (`onopenpage-first-row-find-forward`).
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OnopenpageFirstRowFindForward);
        if uses_other {
            // Not pinned yet: corpus PRs 2249, 2505, 2567, 2630 and 2666 (`onopenpage-first-row-other-answers`).
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OnopenpageFirstRowOtherAnswers);
        }
        Ok(Some(Forward::OnTheFirstRow {
            lands_last,
            second_moves,
            changed_count: changed_count.filter(|_| matches!(control, CountControl::None | CountControl::Format)),
            find_calculates: changed_count.filter(|_| new_here && control == CountControl::Field),
        }))
    }

    /// Whether an answer to `=>` other than the plain ones of `first_find_measured` (a find with the Which, or true over an
    /// exact buffer) is measured with Rec's buffer `held` on this route (corpus PR 2249 OpenFirstRowConsumers.al, the
    /// database and temporary Lists opened with OpenView; corpus PRs 2505 OpenFirstRowAnswers.al and 2567
    /// OpenFirstRowCombos.al, whose headers say what is not measured):
    /// - the stored row: a temporary List on every route and its ListPart (:702 - :1154, the FalseAnswer and FindLastAnswer cells), a database List opened with
    ///   OpenView (:1038, :1053); a filtered view only on the temporary OpenView (:1262, :1274);
    /// - SystemId assigned or a count: a List opened with OpenView, temporary or database, unfiltered (:834 - :966; 2249);
    /// - a Date FlowFilter assigned: a temporary List opened with OpenView, unfiltered (:978 - :1026);
    /// - a Blob: no cell.
    ///
    /// No cell of these probes declares OnInit.
    fn other_answers_measured(&self, st: &St, held: Held, list_open_view: bool) -> bool {
        let rec = self.page_rec(st);
        let (temporary, filtered) = {
            let r = rec.borrow();
            (r.temporary, !r.filters.is_empty())
        };
        let state = match held {
            Held::Exactly => (temporary || list_open_view) && (!filtered || (temporary && list_open_view)),
            Held::Field(_, Changed::SystemId | Changed::CountOutsideKey) => !filtered,
            Held::Field(_, Changed::CountOverKey | Changed::AssignedCountOverKey) => !filtered,
            Held::Field(_, Changed::DateFilter) => temporary && !filtered,
            Held::Field(_, Changed::Blob) => false,
        };
        state && !self.declares(st, "oninit")
    }

    /// Whether `st` is a part and its host has no other part.
    pub(super) fn is_only_part_of_its_host(&self, st: &St) -> bool {
        let Some((host, _)) = st.borrow().host.clone() else {
            return false;
        };
        let Some(host) = host.upgrade() else { return false };
        let object = host.borrow().object as usize;
        let engine = self.engine();
        engine.program.objects[object]
            .page
            .as_ref()
            .is_some_and(|p| p.controls.iter().filter(|c| c.kind == al_ir::ControlKind::Part).count() == 1)
    }

    /// Whether every other part of the host of `st` is the later part the other answers' cells have: a temporary ListPart
    /// with a repeater whose OnOpenPage inserts its own row (corpus PR 2567 OpenFirstRowCombos.al:1838-:1862 and corpus PR
    /// 2630 OpenFirstRowSecondAsk.al:1762-:1858, the `TwoParts_*` cells). True for a page that is no part.
    fn later_parts_as_the_other_answers_cells(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.clone() else {
            return true;
        };
        let (Some(host), Some(table)) = (host.upgrade(), self.object_source_table(st.borrow().object as usize)) else {
            return false;
        };
        let object = host.borrow().object as usize;
        let others: Vec<Option<usize>> = {
            let engine = self.engine();
            let Some(page) = engine.program.objects[object].page.as_ref() else {
                return false;
            };
            page.controls
                .iter()
                .enumerate()
                .filter(|(i, c)| *i != control && c.kind == al_ir::ControlKind::Part)
                .map(|(_, c)| c.part_page)
                .collect()
        };
        let first = FirstPart {
            temporary: self.page_rec(st).borrow().temporary,
            table,
        };
        others
            .into_iter()
            .all(|p| p.and_then(|p| self.later_part(p, first)) == Some(LaterPart::List(Body::Plain)))
    }

    /// Whether every path of OnFindRecord answers what `Find(Which)` on Rec answers and reads no field of Rec, calling no other
    /// object (`first_find_body.rs`): what Rec held before the ask cannot be observed.
    pub(in crate::pages) fn find_record_only_finds(&self, st: &St) -> bool {
        self.find_record_finds_on(st, "-", true)
    }

    /// Whether every path of OnFindRecord answers what `Find(Which)` on Rec answers for each Which the client may ask a
    /// list; unlike `find_record_only_finds` it may read a field of Rec and call another object, as a body that logs does.
    pub(in crate::pages) fn find_record_answers_as_find(&self, st: &St) -> bool {
        ["=", "-", "+", "=>", "=><"]
            .iter()
            .all(|which| self.find_record_finds_on(st, which, false))
    }

    fn find_record_finds_on(&self, st: &St, which: &str, no_rec_read: bool) -> bool {
        use super::first_find_body::{Answer, Reads, read_outcomes};
        let engine = self.engine();
        let page = st.borrow().object as usize;
        let routine = page_of(&engine, st)
            .triggers
            .iter()
            .find(|(n, _)| n == "onfindrecord")
            .map(|&(_, r)| r);
        let (Some(routine), Some(rec_slot)) = (routine, engine.program.objects[page].rec_slot) else {
            return false;
        };
        read_outcomes(&engine.program, page, routine, rec_slot, which, !no_rec_read).is_ok_and(|read| {
            (!no_rec_read || read.rec_fields.is_empty())
                && read
                    .outcomes
                    .iter()
                    .all(|o| (o.answer, o.reads) == (Answer::Found, Reads::WHICH))
        })
    }

    /// Whether every outcome OnFindRecord's code can reach, read before it runs (`first_find_body`), is one the cells measure
    /// with Rec's buffer `held`; `uses_other` when that takes more than the plain ones. Plain, measured by every cell of the
    /// first-row rule: a find with the Which, Rec on its row, or the constant true with no read over the stored row. Else,
    /// with `other` (`other_answers_measured`): false, true with no read, a value the reading does not know, and `FindSet`,
    /// `FindLast` or `Find('+')` in place of the Which, one kind of find on a path (corpus PRs 2505 and 2567, the modes A to
    /// J); the code may then read the changed field. Cells that read it in OnFindRecord: an assigned SystemId (2249
    /// OpenFirstRowConsumers.al:230, :235; 2505 OpenFirstRowAnswers.al:201), a count (2249 :230, :232; 2505 :203) and a
    /// Date FlowFilter (2505 :205). A count outside the counted table's key is measured only so.
    ///
    /// Where `=>` can answer false, the second ask's code is read too: the answers of the modes A to J (a find with the
    /// Which, true or false with no find), and `FindLast` or a `Get` answering true (2567 OpenFirstRowCombos.al modes K :202
    /// and M :204). K and M are measured on a temporary List opened with OpenView and its ListPart (2567 :1874-:1907), and by
    /// corpus PR 2630 OpenFirstRowSecondAsk.al on a database List (:1582, :1593), OpenEdit, Run, RunModal (:1604-:1661), a
    /// filtered view (:1672, :1683), a part with a later part (:1694, :1706), a Get of the first or last row
    /// (:1718-:1751), bodies with no find (:1870-:1903), and the changed states of a temporary List and of the only part. A
    /// `Get` that finds no row reads as one that finds it: measured on a temporary List and the only part (2630
    /// :2566-:2626) and on a database List (2666 OpenFirstRowSingleAnswer.al:4759). A database List's changed state has no
    /// K or M cell: there the second ask is a find with the Which.
    ///
    /// An assigned count over the key has no 2630 or 2666 cell (their headers), so it keeps to 2249's answers, as a
    /// database List's changed buffer does, and no part is served with one.
    ///
    /// On a lone ListPart over an assigned SystemId, a count outside the key or a Date Filter, 2666 measures the modes A to
    /// J one per body (:4135-:4746, `Part_SysId_*`, `Part_SetCount_*`, `Part_CalcCount_*`, `Part_DateFilter_*`); a count over
    /// the key has them in 2630 and 2666. A false answer after `FindSet` or `Find('+')` is measured only over a count over
    /// the key.
    ///
    /// Next to the one kind of later part (`later_parts_as_the_other_answers_cells`) the modes A to K and M are measured
    /// (2567 :1838-:1862; 2630 :1694, :1706, :1762-:1858). A changed buffer on a database List is measured for fewer
    /// answers: false, `FindLast`, then a find with the Which (2249; one answer alone, 2630 :1914-:1936).
    ///
    /// Any other code keeps main's `=><`: once it ran with `=>`, main's path cannot be taken up again (review rounds 17 to 19).
    pub(super) fn first_find_measured(&self, st: &St, held: Held, other: bool) -> Option<Served> {
        use super::first_find_body::{Answer, Outcome, Reads, first_find_outcomes};
        let engine = self.engine();
        let page = st.borrow().object as usize;
        let routine = page_of(&engine, st)
            .triggers
            .iter()
            .find(|(n, _)| n == "onfindrecord")
            .map(|&(_, r)| r);
        let (Some(routine), Some(rec_slot)) = (routine, engine.program.objects[page].rec_slot) else {
            return None;
        };
        // Answers as 2249 measures them alone: a changed buffer on a database List, and an assigned count over the key.
        let of_2249_only = (!self.page_rec(st).borrow().temporary && held != Held::Exactly)
            || matches!(held, Held::Field(_, Changed::AssignedCountOverKey));
        let which = |o: &Outcome| matches!((o.answer, o.reads), (Answer::Found | Answer::True, Reads::WHICH));
        let found_which = |o: &Outcome| (o.answer, o.reads) == (Answer::Found, Reads::WHICH);
        let no_find_false = |o: &Outcome| (o.answer, o.reads) == (Answer::False, Reads::NONE);
        let found_last = |o: &Outcome| (o.answer, o.reads) == (Answer::Found, Reads::FIND_LAST);
        let true_no_find = |o: &Outcome| (o.answer, o.reads) == (Answer::True, Reads::NONE);
        let read = |ask| first_find_outcomes(&engine.program, page, routine, rec_slot, ask).ok();
        let mut reading = read("=>")?;
        let mut second_moves = false;
        if reading
            .outcomes
            .iter()
            .any(|o| matches!(o.answer, Answer::False | Answer::Unknown))
        {
            let second = read("=><")?;
            let moves = |o: &Outcome| found_last(o) || (o.answer, o.reads) == (Answer::True, Reads::GET);
            let measured = second
                .outcomes
                .iter()
                .all(|o| which(o) || no_find_false(o) || moves(o) || true_no_find(o));
            if !measured || (of_2249_only && !second.outcomes.iter().all(found_which)) {
                return None;
            }
            second_moves = second.outcomes.iter().any(moves);
            reading.then(second);
        }
        // A write in one ask can reach an `Error` in the next.
        if reading.guard_written() {
            return None;
        }
        let mut uses_other = match held {
            Held::Exactly => false,
            Held::Field(i, kind) => kind == Changed::CountOutsideKey || reading.rec_fields.contains(&i),
        };
        for o in &reading.outcomes {
            match (o.answer, o.reads) {
                (Answer::Found | Answer::True, Reads::WHICH) => {}
                (Answer::True, Reads::NONE) if held == Held::Exactly => {}
                (_, reads) if reads.one_kind() && reads != Reads::GET => uses_other = true,
                _ => return None,
            }
        }
        let outcomes = &reading.outcomes;
        // False after a `FindSet` or a `Find('+')` is measured only over a count over the key (corpus PR 2666
        // `*_KeyCount_SetFalse`, `*_KeyCount_PlusFalse`); an answer the reading does not know may be false.
        let false_after_a_set_or_plus = |o: &Outcome| {
            matches!(o.answer, Answer::False | Answer::Unknown) && matches!(o.reads, Reads::FIND_SET | Reads::FIND_PLUS)
        };
        if !matches!(held, Held::Field(_, Changed::CountOverKey)) && outcomes.iter().any(false_after_a_set_or_plus) {
            return None;
        }
        let of_2249 = |o: &Outcome| which(o) || no_find_false(o) || found_last(o);
        if uses_other && of_2249_only && !outcomes.iter().all(of_2249) {
            return None;
        }
        let lands_last = outcomes
            .iter()
            .any(|o| o.answer != Answer::False && matches!(o.reads, Reads::FIND_LAST | Reads::FIND_PLUS));
        (!outcomes.is_empty() && (other || !uses_other)).then_some(Served {
            uses_other: uses_other || second_moves,
            lands_last,
            second_moves,
            plain_find: outcomes.iter().all(found_which),
            true_without_find: outcomes.iter().all(true_no_find),
        })
    }

    /// The controls of `st` that may show the changed field `field`: every one bound to it, and every expression control,
    /// which may read it.
    fn count_control(&self, st: &St, field: usize) -> CountControl {
        use crate::pages::pinned_body::routine_text;
        let object = st.borrow().object as usize;
        let table = self.object_source_table(object);
        let engine = self.engine();
        let program = &engine.program;
        let page = page_of(&engine, st);
        let format = table
            .and_then(|t| program.objects[t].table.as_ref())
            .and_then(|t| t.fields.get(field))
            .map(|f| format!("begin exit(Format(Rec.\"{}\")); end", f.name));
        let mut found = CountControl::None;
        for c in &page.controls {
            let kind = match c.binding {
                al_ir::Binding::Field(f) if f == field => CountControl::Field,
                al_ir::Binding::Expr(r) if routine_text(program, object, r, &mut Vec::new()) == format => {
                    CountControl::Format
                }
                al_ir::Binding::Expr(_) => CountControl::Other,
                _ => continue,
            };
            let in_repeater = c
                .parent
                .is_some_and(|p| page.controls[p].kind == al_ir::ControlKind::Repeater);
            found = if plain_control(c) && in_repeater && (found == CountControl::None || found == kind) {
                kind
            } else {
                CountControl::Other
            };
        }
        found
    }

    /// Whether a control of `st` may show a FlowField of its table other than the changed field: one bound to it, or, with
    /// no changed field, any expression control, which may read one (over a changed field `count_control` judges those).
    fn a_control_may_show_another_flow_field(&self, st: &St, changed: Option<usize>) -> bool {
        let object = st.borrow().object as usize;
        let table = self.object_source_table(object);
        let engine = self.engine();
        let Some(table) = table.and_then(|t| engine.program.objects[t].table.as_ref()) else {
            return true;
        };
        let has_one = table.fields.iter().any(|f| f.calc.is_some());
        page_of(&engine, st).controls.iter().any(|c| match c.binding {
            al_ir::Binding::Field(f) => Some(f) != changed && table.fields.get(f).is_some_and(|f| f.calc.is_some()),
            al_ir::Binding::Expr(_) => changed.is_none() && has_one,
            _ => false,
        })
    }

    /// Whether OnNextRecord of `st` reads as the cells' (`NEXT_DIRECT`, or `NEXT_LOGGED` with its two procedures, which
    /// nothing subscribes to).
    fn next_record_as_the_cells(&self, st: &St) -> bool {
        use crate::pages::pinned_body::{Callees, Names, procedure_line, routine_text};
        let engine = self.engine();
        let program = &engine.program;
        let object = st.borrow().object as usize;
        let Some(&(_, routine)) = page_of(&engine, st).triggers.iter().find(|(n, _)| n == "onnextrecord") else {
            return false;
        };
        let mut callees = Callees::new();
        let Some(body) = routine_text(program, object, routine, &mut callees) else {
            return false;
        };
        if body == NEXT_DIRECT {
            return callees.is_empty();
        }
        let mut names = Names::default();
        let &[(log, next)] = callees.as_slice() else {
            return false;
        };
        let mut inner = Callees::new();
        let next_reads = names.line_is(&body, NEXT_LOGGED)
            && !engine.events.any_subscriber_of(log)
            && procedure_line(program, log, next, &mut inner).is_some_and(|t| names.line_is(&t, NEXT_PROCEDURE));
        let &[(of_add, add)] = inner.as_slice() else {
            return false;
        };
        let mut none = Callees::new();
        next_reads
            && of_add == log
            && procedure_line(program, of_add, add, &mut none).is_some_and(|t| t == ADD_PROCEDURE)
            && none.is_empty()
    }

    /// The page of `st` is unextended with no subscriber and declares OnOpenPage, OnFindRecord, OnNextRecord and
    /// OnAfterGetRecord, and no other trigger but an OnInit on a List over a database source (:1125, :1146; no part of a
    /// cell has one): the triggers of the cells.
    fn page_code_measured(&self, st: &St) -> bool {
        const ROW_TRIGGERS: [&str; 4] = ["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"];
        let database_list = !self.page_rec(st).borrow().temporary && st.borrow().host.is_none();
        let engine = self.engine();
        let triggers = &page_of(&engine, st).triggers;
        let others_measured = triggers
            .iter()
            // A part with OnAfterGetCurrRecord: `first_row_route` names the one host that has it.
            .all(|(n, _)| {
                ROW_TRIGGERS.contains(&n.as_str())
                    || (n == "oninit" && database_list)
                    || (n == "onaftergetcurrrecord" && st.borrow().host.is_some())
            });
        drop(engine);
        others_measured && ROW_TRIGGERS.iter().all(|t| self.declares(st, t)) && self.unextended_unsubscribed(st)
    }

    /// Rec's buffer holds its row as stored (found again on a copy), every field (`Held::Exactly`), or one field differs
    /// (which: `Held`), else `None`. The row as stored, every field: what every source of the cells leaves,
    /// a read, an Insert, a shared `Copy`, or a `Copy(Buffer, false)` (OpenFirstRowCopyAndMoves.al, corpus PR 2141, merged
    /// as 9a79f35, :715 RealList_OpenView_CopyNoShareFirstRow, :778 List_OpenView_CopyNoShareFirstRow). Where `changed_measured` (a List the test opened with
    /// OpenView, or the only part of a Card: the routes the cells measure it on), one field may differ, of a kind a cell measured, on a temporary source and
    /// on a database one alike (OpenFirstRowLaterParts.al, corpus PR 2156, merged as 342302b; RealList_* on a database
    /// source, List_* on a temporary one):
    /// - a FlowField of the cells' kind, an Integer `count`, calculated (:1562, :1835) or assigned (:1585, :1858), over the
    ///   counted table's first key field or (corpus PRs 2249, 2505) over a field outside its key, or a
    ///   FlowFilter of the cells' type, a Date, assigned (:1608, :1881);
    /// - SystemId assigned (:1631, :1904);
    /// - on a database source, a Blob field as a read leaves it, not loaded and not written since (2156 :1654
    ///   BlobList_OpenView_FirstRow; the runner hands each read its own copy, so it never equals the stored one).
    ///
    /// Two fields that differ, any other field that differs (a field of the table, a primary key assigned with no read,
    /// another FlowField or FlowFilter, another system field, a SystemRowVersion that differs), or a field that
    /// differs on another route, is not measured. Which code made the difference is not a fact: the Which is decided before
    /// the read, from the buffer as it stands then.
    pub(super) fn rec_holds_its_stored_row(
        &mut self,
        rec: &Rec,
        changed_measured: bool,
    ) -> Result<Option<Held>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(None);
        }
        let table = self.table(rec)?;
        let (stored, buffer) = (probe.borrow(), rec.borrow());
        let differs: Vec<usize> = (0..table.fields.len())
            .filter(|&i| !Self::same_values(&stored.fields[i..=i], &buffer.fields[i..=i]))
            .collect();
        let engine = self.engine();
        let schema = engine.program.objects[table.object as usize].table.as_ref();
        // The cells' FlowField counts the rows of another table keyed by a Code[10] and an Integer field, whose first key
        // field, the Code[10] one, the one condition ties to Rec's one-field Code[10] primary key (`count("LT OFX Other"
        // where("Row No." = field("No.")))`, #2156 :1562, :1585).
        let flow_measured = |i: usize| {
            schema.and_then(|s| s.fields.get(i)).and_then(|f| match &f.calc {
                Some(c) => {
                    let counted = c.method == al_ir::CalcMethod::Count
                        && !c.negate
                        && f.ty == al_builtins::value::RtType::Integer
                        && c.table != table.object as usize;
                    let [
                        al_ir::CalcCond {
                            field: target,
                            value: al_ir::CalcValue::Field(k),
                        },
                    ] = c.conds.as_slice()
                    else {
                        return None;
                    };
                    (counted
                        && table.keys[0] == [*k]
                        && stored_field_is(&engine.program, table.object as usize, *k, &CODE_10)
                        && stored_field_is(&engine.program, c.table, *target, &CODE_10)
                        && keyed_as_counted(&engine.program, c.table))
                    .then(|| {
                        if first_key_field(&engine.program, c.table) == Some(*target) {
                            Changed::CountOverKey
                        } else {
                            Changed::CountOutsideKey
                        }
                    })
                }
                None => (f.flow_filter && f.ty == al_builtins::value::RtType::Date).then_some(Changed::DateFilter),
            })
        };
        let measured = |i: usize| {
            let f = &table.fields[i];
            match &buffer.fields[i] {
                Value::Blob(b) if !buffer.temporary => {
                    let b = b.borrow();
                    (!b.loaded && !b.written).then_some(Changed::Blob)
                }
                _ if f.id == crate::hostvalues::SYSTEM_ID => Some(Changed::SystemId),
                _ if !f.stored => flow_measured(i),
                _ => None,
            }
        };
        let held = match differs.as_slice() {
            [] => Some(Held::Exactly),
            [i] if changed_measured => measured(*i).map(|kind| Held::Field(*i, kind)),
            _ => None,
        };
        drop((stored, buffer));
        Ok(match held {
            Some(Held::Field(i, Changed::CountOverKey)) if self.count_is_assigned(rec, i) => {
                Some(Held::Field(i, Changed::AssignedCountOverKey))
            }
            other => other,
        })
    }

    /// Whether the count Rec holds in `field` is not shown to be what a recount gives. It runs before the page is known to
    /// be served, so a recount that fails raises nothing: the count then keeps to the assigned one's answers.
    fn count_is_assigned(&mut self, rec: &Rec, field: usize) -> bool {
        let probe = crate::permissions::calc_probe(rec);
        let Ok(counted) = self.page_calc_value(&probe, field) else {
            return true;
        };
        !Self::same_values(&[counted], &rec.borrow().fields[field..=field])
    }

    /// The open of `st` is one of the measured routes: a List of its own opened by the test's OpenView or OpenEdit, by
    /// a trapped static `Page.Run(Id)` or by a static `Page.RunModal(Id)` whose result is not used, in the open's own
    /// read; or a ListPart without a SubPageLink, at its first fill after its own OnOpenPage, in a plain Card over a
    /// temporary source that the test opened with OpenView and that stands on a row (:899 Host_OpenView_PartFirstRow),
    /// with the host code and controls of `host_measured`. The part over a temporary source or over a database table
    /// (OpenFirstRowLaterParts.al, corpus PR 2156, merged as 342302b, :1316 RealPartHostTwoParts_OpenView_PlainLaterPart
    /// and the other RealPartHost cells); its own open wrote no database row, as in every cell.
    pub(super) fn first_row_route_measured(&self, st: &St) -> bool {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let host = st.borrow().host.clone();
        let Some((host, control)) = host else {
            let s = st.borrow();
            let route = (s.opened_by_test && !s.caught_by_trap && matches!(s.mode, PageMode::View | PageMode::Edit))
                || (s.caught_by_trap && s.trapped_run == Some(crate::pages::PageRunCall::StaticWithoutRecord))
                || (s.modal && s.modal_run == ModalRun::Static && !s.static_run_record);
            return page_type == Some(al_ir::PageType::List) && s.before_first_open_row && route;
        };
        let Some(host) = host.upgrade() else { return false };
        let object = host.borrow().object as usize;
        self.part_first_fill_measured(st, &host)
            && self.engine.object_facts[object].page_type == Some(al_ir::PageType::Card)
            && self
                .object_source_table(st.borrow().object as usize)
                .is_some_and(|table| {
                    let first = FirstPart {
                        temporary: self.page_rec(st).borrow().temporary,
                        table,
                    };
                    self.host_measured(object, control, first, &|r| self.empty_body(object, r))
                })
    }

    /// ListPart `st` is at its first fill on `host`, a page of its own over a temporary source, unextended, that the test
    /// opened with OpenView and that stands on a row: what every cell of a part shares, on any host.
    pub(super) fn part_first_fill_measured(&self, st: &St, host: &St) -> bool {
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        let h = host.borrow();
        // No database write by the part's own open (and no OnInit on it, `page_code_measured`): no cell writes there. A later
        // part's code is held to the measured bodies, database writes among them (`later_part_code`).
        st.borrow().part_first_fill == Some(0)
            && matches!(page_type, Some(al_ir::PageType::Other(t)) if t == "listpart")
            && h.host.is_none()
            && h.opened_by_test
            && h.mode == PageMode::View
            // Not a part of a host on no row: it reads no row (`page_first_row_from`, the pinned
            // PartLineBeforeHostKey.al:1797), but for the self-filled part, whose `=>` is chosen there
            // (`unlinked_part.rs`, OpenFirstRowWhich.al:989).
            && h.cursor == Cursor::Row
            && self.page_rec(host).borrow().temporary
            && self.unextended_unsubscribed(host)
    }

    /// Routine `r` of `object` has no statement.
    fn empty_body(&self, object: usize, r: usize) -> bool {
        self.engine.program.objects[object].routines[r]
            .body
            .stmts()
            .iter()
            .all(|s| matches!(s, al_ir::Stmt::Pos(_)))
    }

    /// The host (object `object`) of the part in control `control` has the code and controls of the cells. Triggers: at
    /// most an OnOpenPage that inserts the host's own row and calls nothing (`HOST_OPEN`: :899 and every host of 2072,
    /// 2141 and 2156) and an OnAfterGetRecord `after_get` accepts (a plain Card: an empty body, :1008); no OnOpenPage (:989) leaves the host on no row.
    /// Its table runs no trigger and nothing subscribes to it. Controls (`plain_control`): fields bound to a normal field
    /// of Rec (`binds_a_stored_field`); the part, unlinked; after it, other unlinked parts
    /// (`later_part`) each of a kind measured next to the first part (`later_parts_measured`). Host code that runs before the part's first fill
    /// is served only where a cell measures it: a Get of the part's Rec (:1027) by `host_moved_part_rec.rs`, one
    /// `CurrPage.Update(false)` of the part (:1046) by `first_row_hosts.rs`. That Update from a field expression (:1167) is
    /// not served: the runner reads once there, not twice.
    pub(super) fn host_measured(
        &self,
        object: usize,
        control: usize,
        first: FirstPart,
        after_get: &dyn Fn(usize) -> bool,
    ) -> bool {
        use crate::pages::pinned_body::{Names, routine_text};
        const HOST_OPEN: &str = "begin Rec.Init(); Rec.\"No.\" := '«a»'; Rec.Insert(); end";
        let Some(table) = self.object_source_table(object) else {
            return false;
        };
        let program = &self.engine.program;
        let o = &program.objects[object];
        let Some(page) = o.page.as_ref() else { return false };
        let inserts_its_row = |r: usize| {
            let mut callees = Vec::new();
            routine_text(program, object, r, &mut callees)
                .is_some_and(|t| callees.is_empty() && Names::default().line_is(&t, HOST_OPEN))
        };
        let triggers_measured = page
            .triggers
            .iter()
            .all(|(n, r)| (n == "onopenpage" && inserts_its_row(*r)) || (n == "onaftergetrecord" && after_get(*r)));
        let unlinked = |c: &al_ir::Control| c.part_link.as_ref().is_none_or(|l| l.entries.is_empty());
        let mut later = Vec::new();
        for (i, c) in page.controls.iter().enumerate() {
            let measured = plain_control(c)
                && match c.kind {
                    al_ir::ControlKind::Group => true,
                    al_ir::ControlKind::Field => self.binds_a_stored_field(table, c),
                    al_ir::ControlKind::Part if unlinked(c) && i == control => true,
                    al_ir::ControlKind::Part if unlinked(c) && i > control => c
                        .part_page
                        .and_then(|p| self.later_part(p, first))
                        .map(|k| later.push(k))
                        .is_some(),
                    _ => false,
                };
            if !measured {
                return false;
            }
        }
        // The host's insert raises its table's events (`records.rs`), whose subscribers would run before the part's write
        // count starts: no cell has one, nor a trigger on that table.
        triggers_measured
            && self.table_runs_no_trigger(table)
            && self.table_declares(table, &[("No.", CODE_10)], &["No."])
            && later_parts_measured(first.temporary, &later)
    }

    /// The kind of a later part's page (object `object`) when it is one the cells measured (lines of
    /// OpenFirstRowCopyAndMoves.al, corpus PR 2141, merged as 9a79f35, and of OpenFirstRowLaterParts.al, corpus PR 2156,
    /// merged as 342302b, on corpus master; each 2156 line names the cell with the first part over a temporary table, then
    /// the one over a database table), each page with the code its cells ran (`later_part_code`):
    /// - a ListPart over a temporary source with a repeater and any measured body (2141 :836, :857, :878; 2156 :1296 -
    ///   :1418, :1478 - :1518, :1674, :1743 - :1789);
    /// - a CardPart over a temporary source, no repeater, the Insert of its own row (2156 :1438 / :1697);
    /// - a ListPart over a database table other than the first part's, with a repeater and no code (2156 :1458 / :1720).
    ///
    /// Each declares no property but the plain ones and SourceTableTemporary; its controls are a repeater, groups and fields
    /// of Rec (`plain_control`); its table runs no trigger; nothing subscribes to it; it has no procedure and no trigger but
    /// OnOpenPage; its extensions, of its own app, declare no property and only triggers. Its OnOpenPage runs before the
    /// measured part's first fill (`open_parts`), and what it writes the first part may read there (2156 :1339 `R:R4` in
    /// the first find); BC asks `=>` all the same.
    fn later_part(&self, object: usize, first: FirstPart) -> Option<LaterPart> {
        let table = self.object_source_table(object)?;
        let engine = self.engine();
        let objects = &engine.program.objects;
        let o = &objects[object];
        let p = o.page.as_ref()?;
        let page_type =
            |name: &str| matches!(&engine.object_facts[object].page_type, Some(al_ir::PageType::Other(t)) if t == name);
        let temporary = o
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("sourcetabletemporary") && v.trim().eq_ignore_ascii_case("true"));
        let properties = self.plain_properties(object);
        let controls = p.controls.iter().all(|c| {
            plain_control(c)
                && match c.kind {
                    al_ir::ControlKind::Repeater | al_ir::ControlKind::Group => {
                        c.owner.is_none() && c.binding == al_ir::Binding::None
                    }
                    al_ir::ControlKind::Field => self.binds_a_stored_field(table, c),
                    _ => false,
                }
        });
        // Beside its triggers, an extension holds only the routines the lowering makes for a control's source
        // (`__source_*`, al-sema `pages::synthetic_name`), which a control bound to a field of Rec never runs.
        let extensions_of_its_app = p.extensions.iter().all(|e| {
            objects[*e].app == o.app
                && objects[*e].properties.is_empty()
                && objects[*e]
                    .written_routines()
                    .all(|r| r.is_trigger || r.name.starts_with("__source"))
        });
        let repeater = p.controls.iter().any(|c| c.kind == al_ir::ControlKind::Repeater);
        let triggers = o.written_routines().all(|r| r.is_trigger)
            && p.triggers.iter().all(|(n, _)| n == "onopenpage")
            && p.ext_triggers.iter().all(|(n, _, _)| n == "onopenpage");
        let page_measured = self.table_runs_no_trigger(table)
            && properties
            && controls
            && extensions_of_its_app
            && triggers
            && !engine.events.any_subscriber_of(object);
        if !page_measured {
            return None;
        }
        let body = self.later_part_code(object, first)?;
        // The Insert of its own row writes "No." as the cells' tables declare it.
        if body != Body::None && !self.table_declares(table, &[("No.", CODE_10)], &["No."]) {
            return None;
        }
        match (page_type("listpart"), page_type("cardpart"), temporary, body) {
            (true, _, true, Body::None) => None,
            (true, _, true, body) if repeater => Some(LaterPart::List(body)),
            (_, true, true, Body::Plain) if !repeater && p.extensions.is_empty() => Some(LaterPart::Card),
            (true, _, false, Body::None) if repeater && table != first.table => Some(LaterPart::DatabaseList),
            _ => None,
        }
    }

    /// The code of a later part (object `object`) when it reads, line for line (`pinned_body`), as one of the measured
    /// bodies (lines as at `later_part`): no code (2156 :1458); its own OnOpenPage the Insert of its own row (2141 :836;
    /// 2156 :1296), with a SetFlag (2141 :857), an Insert of R4 into the first part's table (2156 :1339), an Insert into
    /// another table (2156 :1367 / :1392) or `CurrPage.Update(false)` (2156 :1418 / :1674); beside that Insert, a SetFlag
    /// in its one extension, which adds no control (2141 :878), or an AddFlag in each of its extensions (2156 :1478 /
    /// :1743 two, :1498 / :1766 three), the one extension adding a field (2156 :1518 / :1789). The procedures they call are
    /// those of a SingleInstance codeunit, declared as in the cells (`declared_callees_are`), and every table a body or
    /// those procedures declare a record of runs no trigger and is the first part's table for the R4 body and another one
    /// for the Insert into another table, as in the cells. Any other code (a Modify, a Delete, a Commit, a Message, another
    /// CurrPage call, ...) is not served. Which first part each body was measured next to is `later_parts_measured`'s.
    fn later_part_code(&self, object: usize, first: FirstPart) -> Option<Body> {
        use crate::pages::pinned_body::{Names, declared_callees_are, routine_text};
        const OWN: [(&str, Body); 5] = [
            ("begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); end", Body::Plain),
            (
                "var «V»: Codeunit \"«T»\"; begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); «V».SetFlag('B'); end",
                Body::SetFlag,
            ),
            (
                "var «W»: Record \"«R»\"; «V»: Codeunit \"«T»\"; begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); \
                 «V».Insert(«W», 'R4', 'delta'); end",
                Body::InsertIntoFirstTable,
            ),
            (
                "var «V»: Codeunit \"«T»\"; begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); «V».InsertOther('B1', 10); end",
                Body::InsertIntoOtherTable,
            ),
            (
                "begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); CurrPage.Update(false); end",
                Body::Update,
            ),
        ];
        const SET_FLAG: &str = "var «V»: Codeunit \"«T»\"; begin «V».SetFlag('B'); end";
        const ADD_FLAG: &str = "var «V»: Codeunit \"«T»\"; begin «V».AddFlag('«a»'); end";
        const FLAG: &[&str] = &["var Flag: Text"];
        const CALLEES: [(&str, &[&str]); 4] = [
            ("\"«T»\".SetFlag(NewFlag: Text): begin Flag := NewFlag; end", FLAG),
            (
                "\"«T»\".AddFlag(Letter: Text): begin Flag := (Flag + Letter); end",
                FLAG,
            ),
            (
                "\"«T»\".Insert(var Row: Record \"«R»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); \
                 Row.\"No.\" := No; Row.\"Name\" := RowName; Row.Insert(); end",
                &[],
            ),
            (
                "\"«T»\".InsertOther(RowNo: Code[10]; LineNo: Integer): var Other: Record \"«O»\"; begin Other.Init(); \
                 Other.\"Row No.\" := RowNo; Other.\"Line No.\" := LineNo; Other.Insert(); end",
                &[],
            ),
        ];
        let engine = self.engine();
        let program = &engine.program;
        let p = program.objects[object].page.as_ref()?;
        let mut callees = Vec::new();
        let mut routines: Vec<(usize, usize)> = p.triggers.iter().map(|(_, r)| (object, *r)).collect();
        routines.extend(p.ext_triggers.iter().map(|(_, e, r)| (*e, *r)));
        let own: Vec<_> = p
            .triggers
            .iter()
            .map(|(_, r)| routine_text(program, object, *r, &mut callees))
            .collect();
        let ext: Vec<_> = p
            .ext_triggers
            .iter()
            .map(|(_, e, r)| routine_text(program, *e, *r, &mut callees))
            .collect();
        let mut names = Names::default();
        // Each extension's own names: AddFlag's letter differs from one to the next.
        let every_ext_is = |want: &str| {
            ext.iter()
                .all(|e| e.as_deref().is_some_and(|e| Names::default().line_is(e, want)))
        };
        let no_ext_control = p.controls.iter().all(|c| c.owner.is_none());
        let body = match own.as_slice() {
            [] if ext.is_empty() => Body::None,
            [Some(o)] if ext.is_empty() => OWN.iter().find(|(w, _)| names.line_is(o, w))?.1,
            [Some(o)] if names.line_is(o, OWN[0].0) => {
                if ext.len() == 1 && no_ext_control && every_ext_is(SET_FLAG) {
                    Body::SetFlagExtension
                } else if (ext.len() == 1 || no_ext_control) && every_ext_is(ADD_FLAG) {
                    Body::AddFlagExtensions
                } else {
                    return None;
                }
            }
            _ => return None,
        };
        routines.extend(callees.iter().copied());
        let tables = self.record_tables(&routines)?;
        // The tables the writes go to, declared as the cells' (LT OFX Row for R4, LT OFX Other for the other row).
        let targets = match body {
            Body::InsertIntoFirstTable => {
                tables.iter().all(|t| *t == first.table)
                    && self.table_declares(first.table, &[("No.", CODE_10), ("Name", TEXT_30)], &["No."])
            }
            Body::InsertIntoOtherTable => tables.iter().all(|t| {
                *t != first.table
                    && self.table_declares(
                        *t,
                        &[("Row No.", CODE_10), ("Line No.", RtType::Integer)],
                        &["Row No.", "Line No."],
                    )
            }),
            _ => true,
        };
        let measured = targets
            && declared_callees_are(&engine, &callees, &CALLEES, &mut names)
            && callees.iter().all(|(c, _)| engine.object_facts[*c].single_instance)
            && tables.iter().all(|t| self.table_runs_no_trigger(*t));
        measured.then_some(body)
    }

    /// Table `table` declares each field of `written` (name, type) as a normal field, a primary key of exactly the fields
    /// `key`, and no InitValue or AutoIncrement on any field: the declarations that decide what a matched Insert stores, as
    /// the cells' tables have them (OpenFirstRowLaterParts.al LT OFX Row, LT OFX Other; review of al-runner PR 10506, rounds
    /// 15 and 16).
    fn table_declares(&self, table: usize, written: &[(&str, RtType)], key: &[&str]) -> bool {
        let engine = self.engine();
        let Some(t) = engine.program.objects[table].table.as_ref() else {
            return false;
        };
        let named = |n: &str| t.fields.iter().find(|f| f.name.eq_ignore_ascii_case(n));
        written
            .iter()
            .all(|(n, ty)| named(n).is_some_and(|f| f.stored && f.ty == *ty))
            && t.keys.first().is_some_and(|k| {
                k.len() == key.len()
                    && k.iter()
                        .zip(key)
                        .all(|(&i, n)| t.fields[i].name.eq_ignore_ascii_case(n))
            })
            && t.fields
                .iter()
                .all(|f| f.init.is_none() && f.init_text.is_none() && !f.auto_increment)
    }

    /// Control `c` of a page over table `table` is bound to a normal field of Rec, of a type the cells bind (Code, Text,
    /// Integer): showing it reads nothing more (a FlowField would be calculated as the row is shown, `rows.rs`).
    pub(super) fn binds_a_stored_field(&self, table: usize, c: &al_ir::Control) -> bool {
        use al_builtins::value::RtType;
        let al_ir::Binding::Field(pos) = c.binding else {
            return false;
        };
        let engine = self.engine();
        let field = engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(pos));
        field.is_some_and(|f| {
            f.stored && f.calc.is_none() && matches!(f.ty, RtType::Code(_) | RtType::Text(_) | RtType::Integer)
        })
    }

    /// The tables that routines `routines` (object, routine) declare a record of, as a local or a parameter: the bodies of
    /// `later_part_code` write those tables.
    fn record_tables(&self, routines: &[(usize, usize)]) -> Option<Vec<usize>> {
        let engine = self.engine();
        let mut tables = Vec::new();
        for &(o, r) in routines {
            let routine = engine.program.objects[o].routines.get(r)?;
            tables.extend(routine.locals.iter().filter_map(|l| match l.ty {
                al_builtins::value::RtType::Record(t, _) => Some(t as usize),
                _ => None,
            }));
        }
        Some(tables)
    }
}

/// The first part of a host, as its later parts' cells relate to it: over a temporary source or a database table, and which.
#[derive(Clone, Copy)]
pub(super) struct FirstPart {
    pub(super) temporary: bool,
    pub(super) table: usize,
}

/// The code of a later part, by the measured body it reads as (`later_part_code`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Body {
    None,
    Plain,
    SetFlag,
    SetFlagExtension,
    InsertIntoFirstTable,
    InsertIntoOtherTable,
    Update,
    AddFlagExtensions,
}

/// A later part's page as a cell measured it (`later_part`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum LaterPart {
    List(Body),
    Card,
    DatabaseList,
}

/// The later parts `later` next to a first part over a temporary source (`first_temporary`) or a database table: each of
/// a kind a cell measured next to that first part. Next to a temporary one every kind but the R4 writer (:1186; 2141 :836
/// to :878; the 2156 cells with that first part); next to one over a database table every kind but the SetFlag ones (the
/// RealPartHost cells of 2156). How many there are is a count, never a shape (CLAUDE.md, hard rule 3): none, one, two and
/// three read the same (:899, :1186, 2141 :900, :919), so any number of them, of any of those kinds, is served (review of
/// al-runner PR 10506, round 14). Two later parts that write one shared state are not a count: the order of their writes
/// decides what it holds (a SetFlag then an AddFlag leave `Ba`, the other order `B`), and each cell has one writer of the
/// flag, so at most one later part writes it (round 15).
fn later_parts_measured(first_temporary: bool, later: &[LaterPart]) -> bool {
    let writes_the_flag = |k: &&LaterPart| {
        matches!(
            k,
            LaterPart::List(Body::SetFlag | Body::SetFlagExtension | Body::AddFlagExtensions)
        )
    };
    later.iter().filter(writes_the_flag).count() <= 1
        && later.iter().all(|k| match k {
            LaterPart::List(Body::InsertIntoFirstTable) => !first_temporary,
            LaterPart::List(Body::SetFlag | Body::SetFlagExtension) => first_temporary,
            _ => true,
        })
}

/// The first field of the primary key of table `table`.
fn first_key_field(program: &al_ir::Program, table: usize) -> Option<usize> {
    program
        .objects
        .get(table)?
        .table
        .as_ref()?
        .keys
        .first()?
        .first()
        .copied()
}

/// Table `table` has the primary key of the cells' counted tables: a Code[10] field and an Integer field (LT OFX Other,
/// LT OFY Other: `key(PK; "Row No.", "Line No.")`; review of al-runner PR 10506, round 16).
fn keyed_as_counted(program: &al_ir::Program, table: usize) -> bool {
    let key = program
        .objects
        .get(table)
        .and_then(|o| o.table.as_ref())
        .and_then(|t| t.keys.first());
    matches!(key.map(Vec::as_slice), Some(&[code, integer])
        if stored_field_is(program, table, code, &CODE_10) && stored_field_is(program, table, integer, &RtType::Integer))
}

/// Field `field` of table `table` is a normal field of type `ty`.
fn stored_field_is(program: &al_ir::Program, table: usize, field: usize, ty: &RtType) -> bool {
    program
        .objects
        .get(table)
        .and_then(|o| o.table.as_ref())
        .and_then(|t| t.fields.get(field))
        .is_some_and(|f| f.stored && f.ty == *ty)
}

/// A control as every cell writes it: no trigger, and no property but a literal ApplicationArea, of its own or from an
/// extension's `modify` (no Visible, Enabled, Editable or Caption: no cell sets one).
fn plain_control(c: &al_ir::Control) -> bool {
    c.triggers.is_empty() && no_extension_change(c) && c.props.iter().all(application_area)
}

pub(super) fn no_extension_change(c: &al_ir::Control) -> bool {
    c.ext_triggers.is_empty() && c.caption_modifies.is_empty() && c.ext_replaced.is_empty()
}

pub(super) fn application_area((k, v): &(String, al_ir::PropVal)) -> bool {
    k == "applicationarea" && matches!(v, al_ir::PropVal::Lit(_))
}
