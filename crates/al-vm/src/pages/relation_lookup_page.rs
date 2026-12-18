//! Which lookup pages of a TableRelation the lookup from a List serves with code of their own, and what the open reads
//! there (assumption relation-lookup-close-list: corpus-pr2059:"CEM Lookup Trigger Tests" at c8978ca9, and
//! corpus-pr2059:"CEM Lookup Page Code Tests"). Owner of: the shape of a lookup page whose code cells measure
//! (`relation_page_shape`: names, bodies and controls by equality with the fixtures), the start the lookup begins from
//! (`LookupStart`: blank, the held value is the middle row of three, or no row), the reads of the row the page stands on that
//! a lookup from a List leaves out at the open and does at the close instead (`LookupReads`,
//! `relation_current_read_at_close`), and OnOpenPage code that moves Rec (`relation_open_ignores_moved_rec`).
//! What a shape serves (origin, rows, start, handler modes, veto, errors) is the table `relation_lookup_cells.rs`.
//! The close, the write-back and the errors are `relation_lookup_close.rs`.

use super::pinned_body::{Callees, Names, callees_with_calls_are, routine_text};
use super::pinned_shape::TestCall;
use super::relation_lookup_cells::{CellOrigin, CodePage, GotoAfterChange, MAX_ROWS, PO, PR};
use super::relation_lookup_close::{RelationClose, RelationOrigin};
use super::state::RelationCall;
use super::*;
use al_builtins::page_op::PageMethod;

const AGCR: &str = "onaftergetcurrrecord";
const AGR: &str = "onaftergetrecord";
const CLOSE: &str = "onclosepage";
const OPEN: &str = "onopenpage";
const QUERY: &str = "onqueryclosepage";
const AGCR_EVENT: &str = "onaftergetcurrrecordevent";
const AGR_EVENT: &str = "onaftergetrecordevent";
const CLOSE_EVENT: &str = "onclosepageevent";
const OPEN_EVENT: &str = "onopenpageevent";

/// What the field held when the lookup started, from a List (corpus-pr2059:"CEM Lookup Tests" `ListFieldHolds_*` C2 of three
/// rows, `ListFieldHoldsNoRow_*` C9, CemLookupPageCodeTests.al `ListFieldActionOnOpenHolds_*` A2 of two rows,
/// CemLookupPageTriggerTests.al `ListFieldGetRecord_Lookup_Holds*` D2 of three rows, D9).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LookupStart {
    /// A blank field.
    Blank,
    /// A value that is row `index` (from 0) of the `of` related rows.
    HeldRow { index: usize, of: usize },
    /// A value that is no row of the `of` related rows.
    HeldNoRow { of: usize },
}

/// What the open of a relation lookup page does with the reads of the row the page stands on.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum LookupReads {
    /// The reads of the page's open as they are (Card, ListPart and pages without row triggers).
    #[default]
    Main,
    /// A lookup from a List over a page with OnAfterGetRecord and OnAfterGetCurrRecord (on the page, in its extension or as
    /// event subscribers): the open reads the rows of its window and no OnAfterGetCurrRecord; the row the page stands on is
    /// read once when the lookup closes, unless the last row read is that row, and a Cancel reads it again with
    /// OnAfterGetCurrRecord (corpus-pr2059:"CEM Lookup Trigger Tests":227-483 `R:D1; R:D2; R:D3; R:D1;`, Cancel `...R:D1;
    /// C:D1;`, with GoToKey `...R:D3; R:D2;`, held D2 `R:D2; R:D2; R:D3; R:D2; R:D1; R:D2;`). With a held value the open keeps
    /// the read of the held row between the window and the rows above it, and a blank field does not (held D9 `...R:D3;
    /// R:D1;`, then `R:D2;` after GoToKey).
    Deferred(LookupStart),
}

/// The text of the own triggers of a lookup page `shape` of the cells (`routine_text`, name slots as `Names` reads them: `«V»` the
/// variable of the log codeunit, `«a»` the page's name in the log, `«z»` the action's text), corpus PR 2059 at c8978ca9
/// CemLookupPageCodeFixtures.al pages A to K and CemLookupTests.al "CEM Codes".
fn own_text(trigger: &str, shape: CodePage) -> Option<String> {
    Some(match trigger {
        QUERY => "begin exit(«V».Query('«a»', CloseAction)); exit(true); end".into(),
        CLOSE => "begin «V».Closed('«a»'); end".into(),
        OPEN => match shape {
            CodePage::E => {
                "begin «V».Add('O-«a»'); Rec.FilterGroup(2); Rec.SetFilter(field#0, 'E2..'); Rec.FilterGroup(0); end"
                    .into()
            }
            CodePage::F => "begin «V».Add('O-«a»'); Rec.FindLast(); end".into(),
            _ => "begin «V».Add('O-«a»'); end".into(),
        },
        AGR => "begin «V».Add(('R:' + Rec.\"Code\")); end".into(),
        AGCR => "begin «V».Add(('C:' + Rec.\"Code\")); end".into(),
        _ => return None,
    })
}

/// The text of a trigger of an extension or a subscriber (`subscriber`: the routine of a subscriber codeunit, which declares the
/// log codeunit as a local) whose log line carries the name `«slot»` (CemLookupPageCodeFixtures.al "CEM Codes B Ext", "CEM Codes G
/// Ext", "CEM Codes I Ext One", the subscriber codeunits).
fn added_text(trigger: &str, slot: char, subscriber: bool) -> Option<String> {
    let body = match trigger {
        OPEN | OPEN_EVENT => format!("begin «V».Add('O-«{slot}»'); end"),
        CLOSE | CLOSE_EVENT => format!("begin «V».Closed('«{slot}»'); end"),
        AGR | AGR_EVENT => format!("begin «V».Add(('R-«{slot}»:' + Rec.\"Code\")); end"),
        AGCR | AGCR_EVENT => format!("begin «V».Add(('C-«{slot}»:' + Rec.\"Code\")); end"),
        _ => return None,
    };
    Some(if subscriber {
        format!("var «V»: Codeunit \"«L»\"; {body}")
    } else {
        body
    })
}

/// The procedures of the log codeunit the cells' triggers call (CemFixtures.al codeunit "CEM Cfg": Add, Active, Query, InsRec, Closed).
const LOG_PROCEDURES: [&str; 6] = [
    "\"CEM Draft Switch\".Kind: begin exit(KindOf); end",
    "\"«L»\".Add: begin Lines := (Lines + (Line + '; ')); end",
    "\"«L»\".Active: begin exit(((Source = What) and (Scope = Where))); end",
    "\"«L»\".Query: begin Add(((('Q-' + Where) + ' ') + Format(CloseAction))); if Active(Where, 'query') then begin Error('CEM query close error'); end; if Active(Where, 'veto') then begin exit(false); end; if (Active(Where, 'vetoonce') and (not VetoUsed)) then begin VetoUsed := true; exit(false); end; exit(true); end",
    "\"«L»\".InsRec: begin Add(((('I-' + Where) + ' ') + NameValue)); if Active(Where, 'insrec') then begin Error('CEM page insert error'); end; end",
    "\"«L»\".Closed: var Answer: Boolean; begin Add(('C-' + Where)); if Active(Where, 'close') then begin Error('CEM close page error'); end; if Active(Where, 'confirm') then begin Answer := Confirm('CEM close confirm?'); Add(((('C-' + Where) + ' confirm=') + Format(Answer))); end; end",
];

/// The action of page A: the one trigger of its one action logs through the log codeunit (CemLookupPageCodeFixtures.al CemPing).
const ACTION_TEXT: &str = "begin «V».Add('«z»'); end";

/// Whether the routines `want` (object, routine, text) read as their texts, with the one name binding, and the procedures they
/// call are the log codeunit's.
pub(super) fn bodies_are(engine: &Engine, want: &[(usize, usize, String)]) -> bool {
    let mut names = Names::default();
    let mut called: Callees = Vec::new();
    want.iter().all(|(o, r, text)| {
        routine_text(&engine.program, *o, *r, &mut called).is_some_and(|have| names.line_is(&have, text))
    }) && callees_with_calls_are(engine, &called, &LOG_PROCEDURES, &mut names)
}

impl Session {
    /// The shape of the lookup page `related` of a List or a Card, when every fact of a cell holds; `None` for every other page (the
    /// lookup keeps the path it had). Each fact by equality with the fixtures of corpus PR 2059 at c8978ca9
    /// (CemLookupPageCodeFixtures.al, CemLookupTests.al "CEM Codes"):
    /// - the page's own triggers, its extensions' triggers (each extension in the page's app, its names exactly) and the events
    ///   it has subscribers for (one compiled static subscriber each) are exactly those of one shape (`CodePage`), and each trigger
    ///   reads as the fixture's body (`own_text`, `added_text`, `routine_text`), calling the procedures of the log codeunit as
    ///   the fixture's do (`LOG_PROCEDURES`);
    /// - the page declares no property but the plain ones, `Editable` and `CardPageID` (page K, and a page without trigger), has
    ///   no part, a field of Rec without trigger for every control, and the one action of page A reads as the fixture's;
    /// - nothing subscribes to OnQueryClosePageEvent, and the related table runs no code.
    pub(super) fn relation_page_shape(&self, related: &St) -> Option<CodePage> {
        let engine = self.engine();
        let object = related.borrow().object as usize;
        let program = &engine.program;
        let page = page_of(&engine, related);
        fn sorted(mut v: Vec<&str>) -> Vec<&str> {
            v.sort_unstable();
            v
        }
        let own = sorted(page.triggers.iter().map(|(n, _)| n.as_str()).collect());
        // The own triggers of every shape: a page with others never matches, and the scan of the subscribers is skipped.
        let known: [&[&str]; 4] = [
            &[],
            &[CLOSE, QUERY],
            &[CLOSE, OPEN, QUERY],
            &[AGCR, AGR, CLOSE, OPEN, QUERY],
        ];
        if !known.contains(&own.as_slice()) {
            return None;
        }
        let mut ext_objects: Vec<usize> = page.ext_triggers.iter().map(|(_, e, _)| *e).collect();
        ext_objects.sort_unstable();
        ext_objects.dedup();
        let ext_names: Vec<Vec<&str>> = ext_objects
            .iter()
            .map(|e| {
                sorted(
                    page.ext_triggers
                        .iter()
                        .filter(|(_, o, _)| o == e)
                        .map(|(n, _, _)| n.as_str())
                        .collect(),
                )
            })
            .collect();
        let exts: Vec<&[&str]> = ext_names.iter().map(Vec::as_slice).collect();
        let mut events: Vec<(&str, &Vec<crate::events::Subscriber>)> = engine
            .events
            .subscribers
            .iter()
            .filter(|((o, _), subs)| *o == object && !subs.is_empty())
            .map(|((_, ev), subs)| (ev.as_str(), subs))
            .collect();
        events.sort_unstable_by_key(|(ev, _)| *ev);
        let event_names: Vec<&str> = events.iter().map(|(ev, _)| *ev).collect();
        let app = program.objects[object].app;
        let actions: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Action)
            .collect();
        let card_page_value = program.objects[object]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("cardpageid"))
            .map(|(_, v)| v.trim().trim_matches('"'));
        let card_page = card_page_value.is_some();
        let open_text = page
            .triggers
            .iter()
            .find(|(n, _)| n == OPEN)
            .and_then(|(_, r)| routine_text(program, object, *r, &mut Vec::new()));
        let shape = match (own.as_slice(), exts.as_slice(), event_names.as_slice(), actions.len()) {
            ([], [], [], 0) if card_page => CodePage::Bare,
            ([CLOSE, QUERY], [], [], 0) if !card_page => CodePage::Plain,
            ([CLOSE, OPEN, QUERY], [], [], 1) if !card_page => CodePage::A,
            ([CLOSE, OPEN, QUERY], [], [], 0) if card_page => CodePage::K,
            ([CLOSE, OPEN, QUERY], [], [], 0) if open_text.as_deref().is_some_and(|t| t.contains("FilterGroup")) => {
                CodePage::E
            }
            ([CLOSE, OPEN, QUERY], [], [], 0) if open_text.as_deref().is_some_and(|t| t.contains("FindLast")) => {
                CodePage::F
            }
            ([AGCR, AGR, CLOSE, OPEN, QUERY], [], [], 0) if !card_page => CodePage::D,
            ([CLOSE, QUERY], [[CLOSE, OPEN]], [], 0) if !card_page => CodePage::B,
            ([CLOSE, QUERY], [], [CLOSE_EVENT, OPEN_EVENT], 0) if !card_page => CodePage::C,
            ([CLOSE, OPEN, QUERY], [[AGCR, AGR]], [], 0) if !card_page => CodePage::G,
            ([CLOSE, OPEN, QUERY], [], [AGCR_EVENT, AGR_EVENT], 0) if !card_page => CodePage::H,
            ([CLOSE, OPEN, QUERY], [[CLOSE, OPEN], [CLOSE, OPEN]], [], 0) if !card_page => CodePage::I,
            _ => return None,
        };
        let facts_ok = super::pinned_shape::properties_within(&engine, object, &["editable", "cardpageid"])
            && self.controls_are_rec_fields(related, true)
            && page.controls.iter().all(|c| {
                c.owner.is_none()
                    && c.ext_triggers.is_empty()
                    && c.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_)))
            })
            && card_page_value.is_none_or(|v| Self::card_page_is_plain(&engine, v))
            && page.ext_triggers.iter().all(|(n, _, _)| n != QUERY)
            && !engine.events.is_subscribed(object, "onqueryclosepageevent")
            && !engine.events.any_missing_of(object)
            && page.extensions.len() == ext_objects.len()
            && ext_objects.iter().all(|e| program.objects[*e].app == app)
            && events
                .iter()
                .all(|(_, subs)| subs.len() == 1 && !subs[0].manual && subs[0].element.is_empty());
        let table = self.table(&self.page_rec(related)).ok()?.object as usize;
        if !facts_ok || !self.table_code_is(table, &[]) {
            return None;
        }
        let mut want: Vec<(usize, usize, String)> = Vec::new();
        for (name, r) in &page.triggers {
            want.push((object, *r, own_text(name, shape)?));
        }
        for c in &actions {
            let (_, r) = c.triggers.first()?;
            want.push((object, *r, ACTION_TEXT.to_string()));
        }
        for (i, e) in ext_objects.iter().enumerate() {
            let slot = char::from(b'b' + u8::try_from(i).ok()?);
            for (name, o, r) in page.ext_triggers.iter().filter(|(_, o, _)| o == e) {
                want.push((*o, *r, added_text(name, slot, false)?));
            }
        }
        for (ev, subs) in &events {
            want.push((subs[0].object, subs[0].routine, added_text(ev, 'b', true)?));
        }
        bodies_are(&engine, &want).then_some(shape)
    }

    /// The page a CardPageID names is a Card with no trigger, no extension, no subscriber and a field of Rec without trigger for
    /// every control, as the cells' card pages are (corpus-pr2059:"CEM Lookup Trigger Tests" page K's "CEM Code Card",
    /// corpus-pr2114:"CEM Lookup Bare Tests" "CEM Code Card N"): the value is read, the lookup page never opens it.
    fn card_page_is_plain(engine: &Engine, name: &str) -> bool {
        let found = engine
            .program
            .objects
            .iter()
            .position(|o| o.is_kind(al_ir::ObjKind::Page) && super::relation_lookup::named(o, name));
        found.is_some_and(|i| {
            engine.object_facts[i].page_type == Some(ir::PageType::Card)
                && !engine.events.any_subscriber_of(i)
                && engine.program.objects[i].page.as_ref().is_some_and(|p| {
                    p.triggers.is_empty()
                        && p.extensions.is_empty()
                        && p.ext_triggers.is_empty()
                        && p.controls.iter().all(|c| {
                            c.kind == ir::ControlKind::Field
                                && matches!(c.binding, ir::Binding::Field(_))
                                && c.triggers.is_empty()
                                && c.ext_triggers.is_empty()
                        })
                })
        })
    }

    /// The start of the lookup from a List: what the field held, against the related rows of the cells (`rows`: the rows of the
    /// related table; `start`: the row the held value names, `lookup_start_row`).
    pub(super) fn lookup_start_of(holds_value: bool, start: Option<&Vec<Value>>, rows: &[Vec<Value>]) -> LookupStart {
        match (holds_value, start) {
            (false, _) => LookupStart::Blank,
            (true, Some(row)) => rows
                .iter()
                .position(|r| Self::same_values(r, row))
                .map_or(LookupStart::HeldNoRow { of: rows.len() }, |index| {
                    LookupStart::HeldRow { index, of: rows.len() }
                }),
            (true, None) => LookupStart::HeldNoRow { of: rows.len() },
        }
    }

    /// How the open of a lookup page of shape `page` reads, from a List that started as `start`: the pages with row triggers
    /// (D, G, H) defer them (`LookupReads::Deferred`), the others read as the page always did.
    pub(super) fn reads_of(page: CodePage, start: LookupStart) -> LookupReads {
        match page {
            CodePage::D | CodePage::G | CodePage::H => LookupReads::Deferred(start),
            _ => LookupReads::Main,
        }
    }

    /// The read of the held row between the window and the rows above it (`again`) is kept; the reads of the row before
    /// OnAfterGetCurrRecord and OnAfterGetCurrRecord itself are left out (`rows.rs` `populate_window_in_view`, `rows_above.rs`,
    /// `current_record_trigger`).
    pub(super) fn deferred_open_read(st: &St, again: bool) -> bool {
        match st.borrow().relation_reads {
            LookupReads::Main => false,
            LookupReads::Deferred(start) => !again || start == LookupStart::Blank,
        }
    }

    /// The lookup page reads OnAfterGetCurrRecord and raises the row events only when it closes (`LookupReads::Deferred`).
    pub(super) fn lookup_reads_deferred(st: &St) -> bool {
        st.borrow().relation_reads != LookupReads::Main
    }

    /// OnOpenPage of the relation lookup page left Rec on another row: the page opens on the first row all the same (corpus-pr2059:"CEM Lookup Trigger Tests"
    /// :707-739 `ListFieldOpenPageFindLast_Lookup_HandlerOkFirstRow_NoError` OK writes F1 after
    /// `FindLast()`); the filters it set stay (:659-691, `SetFilter` in group 2, group 0 current). Only from a List.
    pub(super) fn relation_open_ignores_moved_rec(&mut self, st: &St) {
        let before = st.borrow_mut().relation_rec_before_open.take();
        if let Some(fields) = before {
            self.page_rec(st).borrow_mut().fields = fields;
        }
    }

    /// Keeps the fields of Rec before OnOpenPage runs, for `relation_open_ignores_moved_rec`, when the page is the lookup page
    /// of a List.
    pub(super) fn relation_rec_before_open(&self, st: &St) {
        let from_list = st.borrow().relation_origin == Some(RelationOrigin::List);
        if from_list {
            let fields = self.page_rec(st).borrow().fields.clone();
            st.borrow_mut().relation_rec_before_open = Some(fields);
        }
    }

    /// GoToKey to `want` on a relation lookup page with a row of the table of cells: the window position of the row the handler
    /// moved to is part of its mode (`relation_lookup_cells::mode_of`); none when the row is not in the window.
    pub(super) fn relation_note_go_to_key(&mut self, st: &St, want: &[Value]) -> Result<(), Signal> {
        if st.borrow().relation_cell.is_none() {
            return Ok(());
        }
        let cell = st.borrow().relation_cell;
        let plain = cell.is_some_and(|c| c.is_plain_blank_view());
        // Each GoToKey call of the handler counts once, a miss of any kind too (`go_to_key_miss` notes the early returns, and a
        // miss of the walk notes twice). Only one call is measured on the plain cells but the two-row OpenEdit one (`Cell::repeats_goto`),
        // and its pair only with the related table unchanged from the open to the end, but for the one change a cell measures
        // (`relation_pair_change_check`): the call refuses at once, as the navigation of the cells' snapshot has run and the earlier
        // path is no longer reachable (corpus-pr2114:"CEM Lookup Read Matrix Tests").
        let calls = Self::test_calls(st).map_or(usize::MAX, |c| {
            c.iter().filter(|x| **x == TestCall::Page(PageMethod::GoToKey)).count()
        });
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, want));
        // The early returns of the key (a lowercase text, a value of another type) note with no key: a miss of another kind.
        let converts = !want.is_empty();
        if st.borrow().relation_calls.len() < calls {
            let rec = self.page_rec(st);
            let counter = self.store_changes(&rec);
            let first = st.borrow().relation_calls.first().copied();
            if let (Some(cell), Some(first)) = (cell, first) {
                if cell.is_plain_blank_view() && !cell.repeats_goto() {
                    return unsupported(
                        "a second GoToKey on a TableRelation lookup page of a cell that measures one call (not measured)",
                    );
                }
                if cell.repeats_goto() {
                    self.relation_refuse_pair_rollback(st)?;
                }
                if cell.repeats_goto() && self.relation_table_changed_since(st, first.counter)? {
                    return unsupported(
                        "a TableRelation lookup from a List whose related table changed between two GoToKey calls (not measured)",
                    );
                }
                // A change before the first call: only the pair the cell measures, a missing key (C9) and then C2
                // (`relation_miss_then_c2`).
                let open = st.borrow().relation_open_counter;
                let exception_shape = first.hit.is_none() && first.converts && at == Some(1);
                if cell.repeats_goto() && self.relation_table_changed_since(st, open)? && !exception_shape {
                    return unsupported(
                        "a TableRelation lookup from a List whose related table changed before the first of two GoToKey calls (not measured)",
                    );
                }
                // The direct fact besides the counters: the rows of the table are the rows the open took (the counters are the cautious
                // part; a path that changed rows without moving them is caught here).
                if cell.repeats_goto() && !exception_shape && !self.relation_store_is_snapshot(st)? {
                    return unsupported(
                        "a TableRelation lookup from a List whose related table is not the rows the page opened with, at the second of two GoToKey calls (not measured)",
                    );
                }
            }
            st.borrow_mut().relation_calls.push(RelationCall {
                counter,
                hit: at,
                converts,
            });
        }
        let changed = !self.relation_store_is_snapshot(st)?;
        let mut s = st.borrow_mut();
        // On the plain page a key that is no row leaves the page where it was (corpus-pr2114:"CEM Lookup Read Matrix Tests"
        // `ListField_Lookup_Rows2HandlerGoTo{C1,C2,Miss}ThenGoTo{C1,C2,Miss}_Ok_NoError`).
        if !(plain && at.is_none()) {
            s.relation_goto = at;
            s.relation_changed_at_goto = changed;
        }
        s.relation_read_raised = false;
        Ok(())
    }

    /// A pair of GoToKey calls of the handler is measured with the related table (a write to another table is no change of it)
    /// unchanged from the open of the lookup page to the end of the handler, but for one change: C2 deleted before a missing key (C9) and
    /// a hit on C2, ended with OK or with a return (corpus-pr2114:"CEM Lookup Read Matrix Tests"
    /// `ListField_Lookup_Rows2HandlerMissThenGoToC2DeletedC2_Ok_NoError`, CemLookupMatrixReadMatrixTests.al:1830, and `..Returns_NoError`, :1849;
    /// `relation_note_go_to_key` has refused a change between the calls). This refuses any other change: before the first call, between the
    /// calls, after the last, and (run again when the handler has ended) after the ending.
    pub(super) fn relation_pair_change_check(&mut self, st: &St) -> Result<(), Signal> {
        let (open, calls) = {
            let s = st.borrow();
            (s.relation_open_counter, s.relation_calls.clone())
        };
        let (Some(last), true) = (calls.last(), calls.len() >= 2) else {
            return Ok(());
        };
        if self.relation_table_changed_since(st, last.counter)? {
            return unsupported(
                "a TableRelation lookup from a List whose related table changed after two GoToKey calls (not measured)",
            );
        }
        self.relation_refuse_pair_rollback(st)?;
        // The endings of the exception, as :1830 and :1849 have them: OK invoked (`PO`), or a plain return (`PR` with no call after the
        // GoToKey calls; an action obtained and not invoked is no cell).
        let only_goto_calls =
            || Self::test_calls(st).is_some_and(|c| c.iter().all(|x| *x == TestCall::Page(PageMethod::GoToKey)));
        let pinned_mode = match Self::served_mode(st) {
            Some((_, Some((_, mode)))) if mode == PO => true,
            Some((_, Some((_, mode)))) if mode == PR => only_goto_calls(),
            _ => false,
        };
        let exception = pinned_mode && Self::relation_miss_then_c2(st) && self.relation_only_c2_deleted(st)?;
        if self.relation_table_changed_since(st, open)? && !exception {
            return unsupported(
                "a TableRelation lookup from a List whose related table changed before the first of two GoToKey calls (not measured)",
            );
        }
        // The direct fact besides the counters (the cautious part): the rows are the rows the open took.
        if !exception && !self.relation_store_is_snapshot(st)? {
            return unsupported(
                "a TableRelation lookup from a List whose related table is not the rows the page opened with, after two GoToKey calls (not measured)",
            );
        }
        Ok(())
    }

    /// A rollback after the open of the lookup page hides a change from the counters (a table whose rows it took back looks as the
    /// committed copy, the page's window still holds the rows): the two GoToKey calls of a pair then answer from rows that are gone,
    /// which no cell measures.
    fn relation_refuse_pair_rollback(&self, st: &St) -> Result<(), Signal> {
        if self.rollbacks != st.borrow().relation_open_rollbacks {
            return unsupported(
                "a TableRelation lookup from a List with a rollback between its open and two GoToKey calls (not measured)",
            );
        }
        Ok(())
    }

    /// The related table (not another table) was written after the change counter was `since`.
    fn relation_table_changed_since(&mut self, st: &St, since: u64) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let object = self.table(&rec)?.object;
        // A temporary table whose rows the corpus does not measure counts as changed (cautious).
        Ok(self
            .store_for(&rec)
            .map_or(true, |store| store.tables_changed_since(since).contains(&object)))
    }

    /// The window positions the handler's GoToKey calls hit, in order.
    pub(super) fn relation_hits(st: &St) -> Vec<usize> {
        st.borrow().relation_calls.iter().filter_map(|c| c.hit).collect()
    }

    /// The handler's GoToKey calls were a missing key (C9: a key that converts and is no row), then a hit on the second row of the
    /// window (C2), in that order.
    pub(super) fn relation_miss_then_c2(st: &St) -> bool {
        matches!(
            st.borrow().relation_calls.as_slice(),
            [
                RelationCall {
                    hit: None,
                    converts: true,
                    ..
                },
                RelationCall { hit: Some(1), .. }
            ]
        )
    }

    /// The related table is the rows the open took without the second one (C2 deleted, nothing else changed).
    fn relation_only_c2_deleted(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let view = self.view_rows(&rec, MAX_ROWS + 1)?;
        let s = st.borrow();
        let kept: Vec<&Vec<Value>> = s
            .window
            .iter()
            .enumerate()
            .filter(|(n, _)| *n != 1)
            .map(|(_, w)| &w.stored)
            .collect();
        Ok(s.window.len() >= 2
            && view.len() == kept.len()
            && view.iter().zip(kept).all(|(v, w)| Self::same_values(v, w)))
    }

    /// The pick of page D (`GotoAfterChange::SnapshotOk`) whose row was in the store at the OK and is gone now: BC still writes it
    /// (corpus-pr2114:"CEM Lookup Matrix Edge Tests" `ListFieldPageD_Lookup_HandlerDeletedAfterOk_NoError`), but only the delete of
    /// that row alone is measured, so `write_relation_pick` refuses it.
    pub(super) fn relation_pick_deleted_after_ok(&mut self, related: &St, picked: &Rec) -> Result<bool, Signal> {
        let measured = {
            let s = related.borrow();
            s.relation_pick_present
                && s.relation_cell
                    .is_some_and(|c| c.goto == GotoAfterChange::SnapshotOk || c.is_plain_blank_view())
        };
        Ok(measured && self.stored_row(picked)?.is_none())
    }

    /// A read of a field of the plain lookup page over a blank field raises TestFieldNotFound, whichever field and wherever the
    /// page stands (`Cell::is_plain_blank_view`; the text is not read; the handler's mode keeps the read: `relation_read_raised`).
    /// The measured table has two fields, its primary key and one other; a read of a control that is bound to no field of such a
    /// table refuses (no cell measures it, and the earlier path's read would answer a value).
    pub(super) fn relation_read_after_goto_raises(&self, c: &ControlRef, m: PageMethod) -> Result<(), Signal> {
        let ControlTarget::Control(i) = c.target else {
            return Ok(());
        };
        let cell = {
            let s = c.page.borrow();
            if s.lookup_kind != LookupKind::Relation || m != PageMethod::Value {
                return Ok(());
            }
            s.relation_cell
        };
        if !cell.is_some_and(|cell| cell.is_plain_blank_view()) {
            return Ok(());
        }
        let engine = self.engine();
        let table = self.page_rec(&c.page).borrow().table as usize;
        let two_fields = engine.program.objects[table]
            .table
            .as_ref()
            .is_some_and(|t| t.fields.iter().filter(|f| f.id < 2_000_000_000).count() == 2);
        if self.control_field(&c.page, i).is_none() || !two_fields {
            return unsupported(
                "a read of a control of a TableRelation lookup page that is bound to no field of its two-field table (not measured)",
            );
        }
        c.page.borrow_mut().relation_read_raised = true;
        Err(Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
            "TestFieldNotFound",
            "the text of a field read on a lookup page of a List",
        ))))
    }

    /// Whether the related table differs from the rows the open took in the fields other than the key of its second row only
    /// (C2 modified): the change the Cancel cells measure (`Cell::cancel_after_modified_c2_measured`).
    fn relation_only_second_row_modified(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let view = self.view_rows(&rec, MAX_ROWS + 1)?;
        let table = self.table(&rec)?;
        let s = st.borrow();
        let key_of = |row: &[Value]| -> Vec<Value> { table.keys[0].iter().map(|p| row[*p].clone()).collect() };
        Ok(s.window.len() >= 2
            && view.len() == s.window.len()
            && view.iter().zip(&s.window).enumerate().all(|(n, (v, w))| {
                if n == 1 {
                    Self::same_key(&w.key, &key_of(v))
                } else {
                    Self::same_values(v, &w.stored)
                }
            }))
    }

    /// GoToKey on a relation lookup page of a List with a row of the table of cells, to a row of its window:
    /// - a row with `GotoAfterChange::Snapshot` (the plain page: two and three rows, OpenEdit and OpenView) moves to the row the
    ///   window kept at the open, also when the handler changed, inserted or deleted a related row since
    ///   (corpus-pr2114:"CEM Lookup Bare More Tests" `ListField_Lookup_HandlerPicksC2Ok_Row*`, `ListFieldHolds_Lookup_HandlerPicksC2Ok_Row*`;
    ///   "CEM Lookup Bare Draft Tests" `ListField_Lookup_Rows2HandlerPicksC2Ok_Row*`, `ListFieldOpenView_Lookup_Rows{2,3}HandlerPicksC2Ok_Row*`); the
    ///   plain rows without a GoToKey mode take the earlier GoToKey (`Earlier`);
    /// - on every other page the view must still be the snapshot, else the move refuses (no cell measures it); a page whose open
    ///   deferred its reads then moves to the row of the window and reads nothing and runs no trigger
    ///   (corpus-pr2059:"CEM Lookup Trigger Tests":227-483 `R:D1; R:D2; R:D3; R:D2;` after a GoToKey to the second row, `R:D1; R:D2; R:D3; R:D1;` after one to
    ///   the first), the others take the earlier GoToKey.
    ///
    /// A key outside the window of a page whose open deferred its reads is the page's own miss, with no read
    /// (corpus-pr2114:"CEM Lookup Bare More Tests" `ListFieldGetRecord_Lookup_HandlerGoToKeyMissing_Error` `R:D1; R:D2; R:D3; R:D1;` once, then the
    /// close). `None` for every other page.
    pub(super) fn relation_go_to_key(
        &mut self,
        st: &St,
        want: &[Value],
        result_used: bool,
    ) -> Result<Option<Value>, Signal> {
        let Some(cell) = st
            .borrow()
            .relation_cell
            .filter(|c| c.origin != CellOrigin::Card && c.goto != GotoAfterChange::Earlier)
        else {
            return Ok(None);
        };
        let row = st
            .borrow()
            .window
            .iter()
            .find(|w| Self::same_key(&w.key, want))
            .cloned();
        let Some(row) = row else {
            // A page whose open deferred its reads reads nothing for the miss (the earlier GoToKey walks the table).
            return if Self::lookup_reads_deferred(st) {
                self.go_to_key_miss(st, result_used).map(Some)
            } else {
                Ok(None)
            };
        };
        let rec = self.page_rec(st);
        if cell.goto == GotoAfterChange::Refuse {
            // The window is the snapshot the open took: a handler that changed a related row (an ordinary Record variable) before
            // the GoToKey leaves the page showing rows no cell measured, so the move refuses when the view is not the snapshot.
            if !self.relation_store_is_snapshot(st)? {
                return unsupported(
                    "GoToKey on a TableRelation lookup page from a List after the handler changed a related row (not measured)",
                );
            }
            if !Self::lookup_reads_deferred(st) {
                return Ok(None);
            }
        }
        rec.borrow_mut().fields = row.shown.into();
        self.set_xrec_fields(st, row.stored);
        st.borrow_mut().cursor = Cursor::Row;
        Ok(Some(Value::Boolean(true)))
    }

    /// Whether the related table still holds the rows the open took (`PageState::window`, row by row, as many as a cell has). The
    /// page's own buffer is not the store: a handler that changed or deleted a related row through a Record variable leaves the
    /// buffer as it was, so every place that consumes the buffered row (a GoToKey, the close and its pick) asks the store.
    fn relation_store_is_snapshot(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let view = self.view_rows(&rec, MAX_ROWS + 1)?;
        let s = st.borrow();
        Ok(view.len() == s.window.len() && view.iter().zip(&s.window).all(|(v, w)| Self::same_values(v, &w.stored)))
    }

    /// Whether the related table differs from the three rows the open took in exactly one of its first two (modified or deleted),
    /// with the other two as they were and no row inserted: the changes the matrix measures (corpus-pr2114:"CEM Lookup Matrix Change Tests"
    /// `ListFieldMxD_Lookup_D{First,Second}{Modifies,Deletes}{Before,After}GoTo{First,Second}Ok`).
    fn relation_changes_first_two_only(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let view = self.view_rows(&rec, MAX_ROWS + 1)?;
        let table = self.table(&rec)?;
        let s = st.borrow();
        let key_of = |row: &[Value]| -> Vec<Value> { table.keys[0].iter().map(|p| row[*p].clone()).collect() };
        let kept = |i: usize| view.iter().any(|v| Self::same_values(v, &s.window[i].stored));
        Ok(s.window.len() == 3
            && view
                .iter()
                .all(|v| s.window.iter().any(|w| Self::same_key(&w.key, &key_of(v))))
            && kept(2)
            && usize::from(!kept(0)) + usize::from(!kept(1)) == 1)
    }

    /// The close of a relation lookup page whose open deferred its reads: the row the page stands on is read once before
    /// OnQueryClosePage unless the last row read is that row (`R:D1;` after the window, none after GoToKey to the row read last);
    /// a Cancel reads it again with OnAfterGetCurrRecord (corpus-pr2059:"CEM Lookup Trigger Tests":227-483). A call the
    /// table of cells does not list for the page refuses (the open already left out its reads).
    pub(super) fn relation_current_read_at_close(&mut self, st: &St) -> Result<(), Signal> {
        self.relation_pair_change_check(st)?;
        // One policy for a handler mode outside the row of a List or OpenView lookup, after the open of the cells: the close refuses
        // (the first ask, the write and the reads of the earlier paths answer another open). A row whose page opens as the
        // earlier path does (`Cell::main_open`) keeps that path for its other modes.
        if Self::open_is_the_cells(st) && Self::pinned_origin(st).is_none() {
            return unsupported(
                "a TableRelation lookup from a List, closed after a call the cells do not make (not measured)",
            );
        }
        // The close consumes the row the page stands on (and the pick the buffered key): on a page that opens the cells' way and
        // whose GoToKey refuses a changed related table, the close refuses it too, whatever moved the page (a GoToKey that
        // returned at the first row, a change after the move).
        let served = Self::served_mode(st).and_then(|(_, cell)| cell);
        // The pick's presence at the OK, for a cell whose pick is deleted after the OK (`relation_pick_deleted_after_ok`).
        if st.borrow().relation_cell.is_some() {
            let rec = self.page_rec(st);
            let present = self.stored_row(&rec)?.is_some();
            st.borrow_mut().relation_pick_present = present;
        }
        // A mode the cell measures only with the table unchanged (a Cancel after a GoToKey) refuses on a changed one, on every page
        // that serves the cell (`Cell::main_open` or not).
        // A Cancel after C2 was modified before the GoToKey is measured on the plain cells (`Cell::cancel_after_modified_c2_measured`).
        let c2_modified = served.is_some_and(|(c, mode)| c.cancel_after_modified_c2_measured(mode))
            && st.borrow().relation_changed_at_goto
            && Self::relation_hits(st).len() == 1
            && self.relation_only_second_row_modified(st)?;
        let refused_change = served.is_some_and(|(c, mode)| c.refuses_changed_table(mode)) && !c2_modified;
        let measured_change = match served {
            Some((c, mode)) if c.refuses_changed_table(mode) => c2_modified,
            Some((c, _)) if c.goto == GotoAfterChange::SnapshotOk => self.relation_changes_first_two_only(st)?,
            _ => true,
        };
        if (refused_change || Self::open_is_the_cells(st) && !measured_change)
            && !self.relation_store_is_snapshot(st)?
        {
            return unsupported(
                "a TableRelation lookup from a List closed after the handler changed a related row (not measured)",
            );
        }
        let LookupReads::Deferred(_) = st.borrow().relation_reads else {
            return Ok(());
        };
        let how = st.borrow().relation_close;
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let read_last = st
            .borrow()
            .agr_row
            .as_ref()
            .is_some_and(|read| Self::same_key(read, &key));
        // The picked row deleted by the handler is not read (corpus-pr2114:"CEM Lookup Matrix Change Tests"
        // `ListFieldMxD_Lookup_D{First,Second}DeletesBeforeGoTo{First,Second}Ok`, `...After...`: `R:D1; R:D2; R:D3; Q-codesD LookupOK;`).
        if !read_last && self.stored_row(&rec)?.is_some() {
            self.populate_current(st)?;
        }
        if how == Some(RelationClose::Cancel) {
            self.populate_current(st)?;
            self.page_trigger(st, AGCR, vec![])?;
            self.page_event(st, AGCR_EVENT, None, None)?;
        }
        Ok(())
    }
}
