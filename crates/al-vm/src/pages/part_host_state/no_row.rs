//! A part linked by `const(..)` on a Card or Document host that stands on no record (al-runner issue 11290): BC does not
//! apply the link there at all. One decision, `link_not_applied`, from the state of the host; its readers:
//! - `sync_part` sets no link filter, so `Filter.GetFilter` is empty and a row the part inserts gets no `const` value;
//! - `page_first_row_from` shows no row, whatever the table holds;
//! - `move_without_link` (First, Next, Previous, Last) and `page_go_to_key_captions`;
//! - `const_card_part_no_row` (`TestField.Editable()`).
//!
//! - `gains_its_link`: a host that gains its first record makes such a part apply the link and read its rows.
//!
//! BC's rules (assumption const-part-shows-no-row, until the corpus pins the probe ConstPartNoHostRecord.al, codeunit
//! 72669, corpus PR 2615; the Editable() reads also PartUnderGroupRowState.al, codeunit 81132, corpus PR 2588):
//! - a ListPart shows no row and no call reaches one from the table, neither a line that matches the link nor another one;
//!   a move between the lines the test made reads the line again, which shows the part blank;
//! - on a ListPart a value typed on that line, or a line `New()` started, is a line of its own: `step_on` says what
//!   each step then does with it. Whether the part page declares OnAfterGetCurrRecord decides what Last() does with a
//!   typed line, and GoToKey with a `KeyedNew` one. Chains of steps that still differ from BC: issue 11459;
//! - a typed line below a typed row that cannot be saved raises at `Close()`. At the end of a test method its error
//!   takes the place of the test's own; a test without an error passes (`holds_typed_line_below_without_link`);
//! - a CardPart shows no row either; First() and Last() answer No (First() reads the blank record again, Last() does
//!   nothing), Next() and GoToKey read any line of the table;
//! - CurrPage.Update saves what was typed and opens the part again;
//! - the part's OnNewRecord and OnAfterGetCurrRecord run on the blank row, its OnFindRecord, OnNextRecord and
//!   OnAfterGetRecord not at the open;
//! - a CardPart that shows no row reads `Editable()` No for every field bound to its record (KPlain_OpenEdit `PlainCCstN
//!   NYNYNY...`, Ctl_OpenEdit `CCstN`), and so does an unlinked one with `Editable = true` on a Card without a source table
//!   (Ctl_Empty_OpenEdit `CardTrue`). Field-linked and plain unlinked ones are `part_host_says_no`'s.

use super::*;
use crate::pages::array_element_editable::NewLineEntry;
use crate::pages::parts::LINK_GROUP;
use al_builtins::page_op::PageMethod;

/// The part page's triggers that see at the open that the link is not applied: they run on another record, or not at all.
const SEES_NO_ROW: [&str; 7] = [
    "onfindrecord",
    "onnextrecord",
    "onnewrecord",
    "onaftergetrecord",
    "onaftergetcurrrecord",
    "onqueryclosepage",
    "onclosepage",
];

/// Where a ListPart whose link is not applied stands.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Line {
    /// The blank line the part opened on, or one read again.
    Open,
    /// A line `New()` started, untouched.
    New,
    /// The blank line below the row the test typed and left with `Next()`.
    Below,
    /// A value typed on the opened line, not stored yet.
    Typed,
    /// The same on a line `New()` started.
    TypedNew,
    /// A line `New()` started with the key typed first and another field after it.
    KeyedNew,
    /// The same on the line below a typed row.
    TypedBelow,
    /// The row typed on the opened line, stored.
    Stored,
}

/// A step the test takes on that line. The answer of GoToKey is whether the line the part shows then has the key.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Step {
    First,
    Previous,
    Next,
    Last,
    GoToKey,
}

/// What a step does.
enum Does {
    /// The part stays on the line: nothing is saved, no trigger runs.
    Stays(bool),
    /// Saves what was typed and walks onto a new line below it; Yes.
    NewLine,
    /// Saves what was typed and shows the part blank, with so many runs of OnNewRecord and OnAfterGetCurrRecord.
    Blank(bool, usize),
    /// Saves what was typed. A part page with an OnAfterGetCurrRecord then shows the part blank and answers No, with three
    /// runs of the two triggers (`V3`, `V5`, `V7`, `V9`); one without it stays on the saved line with this answer (the other
    /// page variants).
    Saves(bool),
}

/// The table of the lines and the steps. The names are the cells (`S_KL_E_*`, `T_KL_*`): New, Set (Qty typed), Ky (the key
/// typed), then the step. The client holds the lines the test made and none of the table, so a move to a line above reads
/// that line again, which shows the part blank.
fn step_on(line: Line, step: Step) -> Does {
    use Does::*;
    match (line, step) {
        // First, Prev, Next, KeyM1, KeyBlank; Last.
        (Line::Open, Step::Last) => Blank(false, 2),
        (Line::Open, _) => Stays(false),
        // NewNext, SetNextNext.
        (Line::New | Line::Below, Step::Next) => Stays(false),
        // SetNext, KyNext, NewSetNext, NewKyNext, SetNextKyNext.
        (_, Step::Next) => NewLine,
        // NewFirst, NewSetFirst, NewKyFirst; NewPrev, NewSetPrev, NewKyPrev; NewLast, NewSetLast, NewKyLast.
        (Line::New | Line::TypedNew | Line::KeyedNew, Step::First) => Blank(false, 1),
        (Line::New | Line::TypedNew | Line::KeyedNew, Step::Previous) => Blank(true, 1),
        (Line::New, Step::Last) => Blank(false, 3),
        // NewKeyM1; NewSetKeyM1, NewKyKeyM1, NewKyKeyOwn; NewKySetKeyM1, NewKySetKeyOwn.
        (Line::New, Step::GoToKey) => Blank(false, 2),
        (Line::TypedNew, Step::GoToKey) => Blank(false, 1),
        (Line::KeyedNew, Step::GoToKey) => Saves(false),
        // SetNextFirst, KyNextFirst; SetNextPrev, KyNextPrev; SetNextLast, KyNextLast; SetNextKeyM1, KyNextKeyM1.
        (Line::Below, Step::First | Step::GoToKey) => Blank(false, 2),
        (Line::Below, Step::Previous) => Blank(true, 2),
        (Line::Below, Step::Last) => Blank(false, 4),
        // SetNextKyFirst, SetNextKyKeyM1, SetNextKyKeyOwn; SetNextKyPrev; SetNextKyLast.
        (Line::TypedBelow, Step::First | Step::GoToKey) => Blank(false, 3),
        (Line::TypedBelow, Step::Previous) => Blank(true, 3),
        (Line::TypedBelow, Step::Last) => Blank(false, 4),
        // KyFirst, KyPrev; SetFirst, KySetFirst; SetPrev, KySetPrev. Close still saves the line (KyFirstClose, SetFirstClose).
        (Line::Stored, Step::First) => Stays(true),
        (Line::Typed | Line::Stored, Step::First | Step::Previous) => Stays(false),
        // KyLast, SetLast, KySetLast, NewKyLast, NewSetLast, NewKySetLast; KyKeyM1, SetKeyM1, KySetKeyM1.
        (Line::Typed | Line::Stored | Line::TypedNew | Line::KeyedNew, Step::Last) => Saves(true),
        (Line::Typed | Line::Stored, Step::GoToKey) => Saves(false),
    }
}

impl PartControl {
    /// The part controls the `const` cells have: a Card or a Document, without a property or with a literal
    /// `Editable = true` or `Enabled = true`, not added by a page extension.
    fn const_cells(&self) -> bool {
        (self.card_host || self.document_host)
            && matches!(self.link, Link::Const | Link::ConstAndFilter)
            && matches!(self.props, Props::None | Props::EditableTrue | Props::EnabledTrue)
            && !self.extension
    }

    /// An unlinked part with a literal `Editable = true` on a Card without a source table (Ctl_Empty_OpenEdit `CardTrue`).
    fn unlinked_true_cells(&self) -> bool {
        self.card_host
            && !self.host_has_source
            && self.link == Link::None
            && self.props == Props::EditableTrue
            && !self.extension
    }
}

impl Session {
    /// Whether BC leaves the link of part `child` out, because its host stands on no record. Not measured, so with the link
    /// as before: a part another part links through as its Provider.
    pub(in crate::pages) fn link_not_applied(&self, child: &St) -> bool {
        self.part_without_link(child).is_some()
    }

    fn part_without_link(&self, child: &St) -> Option<PartControl> {
        self.part_with_cells(child)
            .filter(|pc| pc.host.borrow().cursor == Cursor::None)
    }

    /// The control of part `child`, where the cells of this file cover it.
    fn part_with_cells(&self, child: &St) -> Option<PartControl> {
        self.host_part(child, false)
            .filter(|pc| pc.const_cells() && pc.host_has_source && !self.part_is_provider(&pc.host, pc.idx))
    }

    /// Whether part `child` still stands without its link on a host that has its first record now: it applies the link and
    /// reads its rows (`H1_*_Gain` cells). Flags the test.
    pub(in crate::pages) fn gains_its_link(&self, child: &St) -> bool {
        let gains = self
            .part_with_cells(child)
            .is_some_and(|pc| pc.host.borrow().cursor == Cursor::Row)
            && !self
                .page_rec(child)
                .borrow()
                .filters
                .iter()
                .any(|f| f.group == LINK_GROUP);
        if gains {
            assume(Assumption::ConstPartShowsNoRow);
        }
        gains
    }

    /// Whether part `st` stands, while its link is not applied, on a blank line that is stored at once when a field outside
    /// the key is typed: the line a ListPart shows (Q1 cells `Qty_*_Dir` `set tbl=//0/`) and the one New() started on a CardPart
    /// (`Qty_*_New`). The line New() started on a ListPart is stored when the test leaves it (`KL1_Qty_*_New`).
    pub(in crate::pages) fn on_blank_line_without_link(&self, st: &St) -> bool {
        let (untouched, entry) = {
            let s = st.borrow();
            (s.cursor != Cursor::None && s.draft && !s.dirty, s.new_line_entry)
        };
        untouched
            && self.part_without_link(st).is_some_and(|pc| match entry {
                NewLineEntry::Moved | NewLineEntry::OpenOverEmptyTable => pc.list_part,
                NewLineEntry::Started => !pc.list_part,
                // Below a typed row the line is saved when the test leaves it (`SetNextSetFirst`, `SetNextSetClose`).
                NewLineEntry::BelowStoredRow | NewLineEntry::None => false,
            })
    }

    /// `CurrPage.Update` of host `host`, which stands on no record and refreshes its parts too where `parts` says so: a part
    /// whose link is not applied saves what was typed and opens again (Q3 cells `ReadUpd`; `S_*_Upd`, `New Upd`, `Set Upd`).
    pub(in crate::pages) fn refresh_parts_without_link(&mut self, host: &St, parts: bool) -> Result<(), Signal> {
        if !parts {
            return Ok(());
        }
        for (i, child) in Self::open_parts_with_hidden(host) {
            if !child.borrow().open || self.part_without_link(&child).is_none() {
                continue;
            }
            if let Left::Stay = self.leave_row(&child, PageMethod::Next)? {
                continue;
            }
            // The line the test stood on is no position to read on from.
            {
                let mut c = child.borrow_mut();
                c.cursor = Cursor::None;
                c.draft = false;
                c.dirty = false;
            }
            self.sync_part(host, i, &child)?;
        }
        Ok(())
    }

    /// First, Next, Previous or Last on a part whose link is not applied. `None` for any other part, and for a step from a
    /// row a CardPart reached, which reads the table like a part without a link.
    pub(in crate::pages) fn move_without_link(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        if pc.list_part {
            let step = match how {
                PageMethod::First => Step::First,
                PageMethod::Previous => Step::Previous,
                PageMethod::Next => Step::Next,
                _ => Step::Last,
            };
            return self.step_without_link(st, step).map(Some);
        }
        if how == PageMethod::Last {
            // No, and the CardPart stays where it is: no trigger runs and nothing typed is saved (`S_KC_*_Last`).
            return Ok(Some(false));
        }
        let (cursor, draft) = {
            let s = st.borrow();
            (s.cursor, s.draft)
        };
        let step = matches!(how, PageMethod::Next | PageMethod::Previous);
        if cursor == Cursor::Row && !draft && step {
            return Ok(None);
        }
        if let Left::Stay = self.leave_row(st, how)? {
            return Ok(Some(false));
        }
        if !step {
            self.land_card_part_without_link(st)?;
            return Ok(Some(false));
        }
        // From the blank record to the first row after the blank key.
        Ok(Some(how == PageMethod::Next && self.read_on_without_link(st)?))
    }

    /// The next row of the table, read onto a CardPart whose link is not applied; false when there is none.
    fn read_on_without_link(&mut self, st: &St) -> Result<bool, Signal> {
        let found = self.nav_next(st, 1)?;
        if found {
            st.borrow_mut().cursor = Cursor::Row;
            self.arrive(st)?;
        }
        Ok(found)
    }

    fn line_without_link(&mut self, st: &St) -> Result<Line, Signal> {
        let keyed = self.key_typed_before_the_focus(st)?;
        let s = st.borrow();
        let typed = s.dirty || s.cursor == Cursor::Row;
        Ok(match s.new_line_entry {
            NewLineEntry::Started if typed && keyed => Line::KeyedNew,
            NewLineEntry::Started if typed => Line::TypedNew,
            NewLineEntry::Started => Line::New,
            NewLineEntry::BelowStoredRow if typed => Line::TypedBelow,
            NewLineEntry::BelowStoredRow => Line::Below,
            _ if s.cursor == Cursor::Row && !s.draft => Line::Stored,
            _ if s.dirty => Line::Typed,
            _ => Line::Open,
        })
    }

    /// Whether the line of part `st` has a key and the control last typed is bound to a field outside it (`NewKySet*`).
    fn key_typed_before_the_focus(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(focus) = st.borrow().focus else {
            return Ok(false);
        };
        let ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[focus].binding else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let blank = table.primary_key(&self.initial_fields(table.object as usize));
        Ok(!table.keys[0].contains(&pos) && !Self::same_key(&blank, &self.row_key(&rec)?))
    }

    /// Whether a value typed after the key on part `st` leaves the line unsaved: the line `New()` started on a ListPart whose
    /// link is not applied is saved when the test leaves it (`NewKySetFirst`, `KL1_Qty_*_New`), not at a second control.
    pub(in crate::pages) fn new_line_without_link_waits(&self, st: &St) -> bool {
        let started = {
            let s = st.borrow();
            s.draft && s.new_line_entry == NewLineEntry::Started
        };
        started && self.part_without_link(st).is_some_and(|pc| pc.list_part)
    }

    /// Whether the open page `host` has a ListPart whose link is not applied, on a line typed below a typed row and not saved:
    /// when the test method ends with an error, the page closes and the error of a save that fails takes the place of the
    /// test's (`S_KL_E_SetNextSet`, `S_DL_E_SetNextSet`, `T_KL_NewSetNextSet`). A test that ends without an error passes
    /// (`End_KL_SetNextSet`, `End_DL_SetNextSet`); `Close()` raises (`T_KL_SetNextSetClose`).
    pub(in crate::pages) fn holds_typed_line_below_without_link(&mut self, host: &St) -> Result<bool, Signal> {
        if !host.borrow().open {
            return Ok(false);
        }
        for (_, child) in Self::open_parts_with_hidden(host) {
            // A step that could not save it left it `refused`: then the page closes without a word (`T_KL_SetNextSetPrev`).
            if self.part_without_link(&child).is_some_and(|pc| pc.list_part)
                && !child.borrow().refused
                && self.line_without_link(&child)? == Line::TypedBelow
            {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// Does `step` on the ListPart `st`, whose link is not applied, as `step_on` says.
    fn step_without_link(&mut self, st: &St, step: Step) -> Result<bool, Signal> {
        let line = self.line_without_link(st)?;
        let does = step_on(line, step);
        if let Does::Stays(answer) = does {
            return Ok(answer);
        }
        // A line below a typed row that cannot be saved stays, whatever the step (`SetNextSetFirst`, `SetNextSetPrev`).
        let leave = match step {
            Step::First if line != Line::TypedBelow => PageMethod::First,
            Step::Previous if line != Line::TypedBelow => PageMethod::Previous,
            _ => PageMethod::Last,
        };
        if let Left::Stay = self.leave_row(st, leave)? {
            return Ok(false);
        }
        let (answer, runs) = match does {
            Does::Stays(answer) => return Ok(answer),
            Does::NewLine => {
                let walked = self.walk_onto_new_line(st)?;
                if walked {
                    st.borrow_mut().new_line_entry = NewLineEntry::BelowStoredRow;
                }
                return Ok(walked);
            }
            Does::Blank(answer, runs) => (answer, runs),
            Does::Saves(..) if self.declares_or_ext_declares(st, "onaftergetcurrrecord") => (false, 3),
            Does::Saves(answer) => return Ok(answer),
        };
        self.reload_blank_line(st, runs)?;
        Ok(answer)
    }

    /// The blank line of a ListPart again, with `runs` of OnNewRecord and OnAfterGetCurrRecord. A part opened for view has
    /// no line to read again.
    fn reload_blank_line(&mut self, st: &St, runs: usize) -> Result<(), Signal> {
        if st.borrow().mode == PageMode::View {
            return Ok(());
        }
        st.borrow_mut().dirty = false;
        self.land_on_part_open_line_runs(st, runs)
    }

    /// GoToKey `want` on a part whose link is not applied. A ListPart reaches no row of the table: Yes only when the line it
    /// shows has the key. A CardPart walks the table from the blank record to the key; without it, it walks a second time, to
    /// the row or the started line it stood on (`KeyL1KeyMiss`, `NewKeyMiss`, `NewKyKeyMiss`), unless the first walk ended there
    /// (`KeyMissKeyMiss`, `KeyM1KeyMiss`). `None` for any other part.
    pub(in crate::pages) fn go_to_key_without_link(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        let rec = self.page_rec(st);
        let stood_on = self.row_key(&rec)?;
        if pc.list_part {
            // KyKeyOwn, KySetKeyOwn, SetKeyBlank: the typed line is found and not saved.
            let typed = matches!(self.line_without_link(st)?, Line::Typed | Line::Stored);
            if typed && Self::same_key(&stood_on, want) {
                return Ok(Some(true));
            }
            self.step_without_link(st, Step::GoToKey)?;
            // A line saved and not left is not reached, its own key neither (`V0_NewKySetKeyOwn`).
            let saved = st.borrow().cursor == Cursor::Row;
            return Ok(Some(!saved && Self::same_key(&self.row_key(&rec)?, want)));
        }
        let on_line = {
            let s = st.borrow();
            s.cursor == Cursor::Row || s.new_line_entry == NewLineEntry::Started
        };
        if let Left::Stay = self.leave_row(st, PageMethod::Last)? {
            return Ok(Some(false));
        }
        let found = self.walk_card_part_to(st, want)?;
        if !found && on_line && !Self::same_key(&self.row_key(&rec)?, &stood_on) {
            self.walk_card_part_to(st, &stood_on)?;
        }
        Ok(Some(found))
    }

    /// Reads a CardPart whose link is not applied from the blank record on, row by row, until the one with key `want`; false
    /// when it ends on the last row.
    fn walk_card_part_to(&mut self, st: &St, want: &[Value]) -> Result<bool, Signal> {
        self.land_card_part_without_link(st)?;
        while self.read_on_without_link(st)? {
            if Self::same_key(&self.row_key(&self.page_rec(st))?, want) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The blank record a CardPart shows while its link is not applied: OnNewRecord and OnAfterGetCurrRecord run on it, twice
    /// on a host opened for edit and once on one opened for view (Q2 cells `New`, `Curr`; First() runs them again).
    pub(in crate::pages) fn land_card_part_without_link(&mut self, st: &St) -> Result<(), Signal> {
        let runs = if st.borrow().mode == PageMode::View { 1 } else { 2 };
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
        }
        for _ in 0..runs {
            let rec = self.page_rec(st);
            let fresh = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = fresh;
            self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
            self.page_event(st, "onnewrecordevent", None, Some(true))?;
            self.populate_expressions(st)?;
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        }
        Ok(())
    }

    /// Flags the test as it reaches part `part` while its link is not applied: before that the test sees nothing of it.
    pub(in crate::pages) fn assume_no_row_reached(&self, part: &St) {
        if self.has_source(part) && self.link_not_applied(part) {
            assume(Assumption::ConstPartShowsNoRow);
        }
    }

    /// Flags the open of part `st` whose link is not applied, when code of the part page sees it: its own trigger, an
    /// extension's or a subscriber's.
    pub(in crate::pages) fn assume_no_row_landing(&self, st: &St) {
        let object = st.borrow().object as usize;
        let seen = SEES_NO_ROW.iter().any(|name| {
            self.declares_or_ext_declares(st, name)
                || self.engine().events.is_subscribed(object, &format!("{name}event"))
        });
        if seen {
            assume(Assumption::ConstPartShowsNoRow);
        }
    }

    /// Whether field `read` of part `st` belongs to a CardPart of these cells that shows no row and is bound to its record.
    pub(in crate::pages) fn const_card_part_no_row(&self, st: &St, read: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[read];
        let record_field = control.kind == ir::ControlKind::Field && matches!(control.binding, ir::Binding::Field(_));
        drop(engine);
        record_field
            && st.borrow().cursor == Cursor::None
            && (self.part_without_link(st).is_some_and(|pc| !pc.list_part)
                || self
                    .measured_host_part(st, false)
                    .is_some_and(|pc| !pc.list_part && (pc.const_cells() || pc.unlinked_true_cells())))
    }
}
