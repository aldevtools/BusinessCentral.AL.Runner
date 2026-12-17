//! `Last` past the first window of a long list page with code: the entry condition of `long_view.rs::last_past_the_window`
//! for the pages of corpus PR 2357 (assumption `last-long-list-code`, corpus-pr2357:"PNL Last On Long List Code").
//!
//! The page of `LastOnLongList.al` has only OnAfterGetRecord. The cells of PR 2357 measure the same walk (`Last` reads every
//! row from the end of the window to the last row, then the last row again and its OnAfterGetCurrRecord) on three lists of one
//! table with a log codeunit: NoPart (OnAfterGetRecord and OnAfterGetCurrRecord), Part (the same, an action and a FactBox
//! part linked by Id) and PartExt (Part, and a page extension with its own OnAfterGetRecord and one more field), opened by
//! `TestPage.OpenView`, or by a Page variable with `LookupMode(true)` and `RunModal`, with or without `Editable(false)` first.
//! The page, its part, its extension, the table and the log codeunit are compared line for line with the cells (recurring
//! finding 25). Entry points: `long_view_code_opening`, `long_view_code_is`.

use super::pinned_body::{
    Names, callee_declarations_are, callees_with_calls_are, declaration_lines, page_is, page_lines_with_extensions,
    table_is,
};
use super::pinned_shape::{NextEnd, PinnedEnd, Reads};
use super::*;
use std::ops::RangeInclusive;

/// corpus-pr2357:page:"PNL LC List NoPart" (`«T»` the table's name).
const NO_PART: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "Editable = false",
    "repeater Rows in - {}",
    "field Id in Rows = Id {applicationarea=All}",
    "field Name in Rows = Name {applicationarea=All}",
    "trigger onaftergetrecord: begin Log.Add('R', Rec.\"Id\"); end",
    "trigger onaftergetcurrrecord: begin Log.Add('C', Rec.\"Id\"); end",
];

/// corpus-pr2357:page:"PNL LC List": NoPart with a FactBox part (`«P»` its page) and an action.
const PART: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "Editable = false",
    "repeater Rows in - {}",
    "field Id in Rows = Id {applicationarea=All}",
    "field Name in Rows = Name {applicationarea=All}",
    "factbox part Details in - page «P» link Id = field(Id) {applicationarea=All; subpagelink=Id = field(Id)}",
    "action Ping in - {applicationarea=All; caption='Ping'}",
    "  trigger onaction: begin Log.Add('A', Rec.\"Id\"); end",
    "area Processing: Ping",
    "trigger onaftergetrecord: begin Log.Add('R', Rec.\"Id\"); end",
    "trigger onaftergetcurrrecord: begin Log.Add('C', Rec.\"Id\"); end",
];

/// corpus-pr2357:page:"PNL LC List Ext" with pageextension:"PNL LC List Ext Ext" (`«X»` its name): Part, one more field and an
/// OnAfterGetRecord of the extension.
const PART_EXT: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "Editable = false",
    "repeater Rows in - {}",
    "field Id in Rows = Id {applicationarea=All}",
    "field Name in Rows = Name {applicationarea=All}",
    "ext field ExtName in Rows = Name {applicationarea=All; caption='Ext Name'}",
    "factbox part Details in - page «P» link Id = field(Id) {applicationarea=All; subpagelink=Id = field(Id)}",
    "action Ping in - {applicationarea=All; caption='Ping'}",
    "  trigger onaction: begin Log.Add('A', Rec.\"Id\"); end",
    "area Processing: Ping",
    "trigger onaftergetrecord: begin Log.Add('R', Rec.\"Id\"); end",
    "trigger onaftergetcurrrecord: begin Log.Add('C', Rec.\"Id\"); end",
    "extension «X»",
    "ext trigger onaftergetrecord: begin Log.Add('E', Rec.\"Id\"); end",
];

/// corpus-pr2357:page:"PNL LC Part".
const PART_PAGE: &[&str] = &[
    "PageType = CardPart",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "Editable = false",
    "field PartId in - = Id {applicationarea=All}",
    "field PartName in - = Name {applicationarea=All}",
    "trigger onaftergetrecord: begin Log.Add('P', Rec.\"Id\"); end",
    "trigger onaftergetcurrrecord: begin Log.Add('Q', Rec.\"Id\"); end",
];

/// corpus-pr2357:table:"PNL LC Row".
const TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Id\": Integer",
    "field 2 \"Name\": Text[30]",
    "key \"Id\" {Clustered=true}",
];

/// Each list with whether it has a FactBox part and whether a page extension extends it.
const PAGES: &[(&[&str], bool, bool)] = &[(NO_PART, false, false), (PART, true, false), (PART_EXT, true, true)];

/// The page globals of the lists, the part and the extension: the log codeunit (`«L»`).
const LOG_GLOBAL: &[&str] = &["var Log: Codeunit \"«L»\""];
/// corpus-pr2357:codeunit:"PNL LC Log" Add, and how it is declared: its signature, properties and globals.
const CALLEES: &[&str] = &["\"«L»\".Add: begin Kinds.Add(Kind); Ids.Add(Id); end"];
const SIGNATURES: &[&str] = &["\"«L»\".Add(Kind: Text; Id: Integer)"];
const LOG: &[&str] = &[
    "SingleInstance = true",
    "var Kinds: List of [Text]",
    "var Ids: List of [Integer]",
];

impl Session {
    /// The row counts of the Page variable with `LookupMode(true)` and `RunModal`, no `Editable(false)` before it, the one way
    /// of opening that `long_view.rs` has no pin for (corpus-pr2357:"PNL Last On Long List Code"/NoPart_LookupVar_41Rows_Last
    /// and its 61 and 100 rows cells). The other two ways (`OpenView`, the lookup after `Editable(false)`) are the pinned
    /// ones of `long_view.rs`.
    pub(super) fn long_view_code_opening(&self, st: &St) -> Option<RangeInclusive<i32>> {
        let s = st.borrow();
        (!s.opened_by_test
            && s.mode == PageMode::Edit
            && s.modal
            && s.lookup
            && s.modal_run == ModalRun::Variable
            && s.editable_preset.is_none()
            && !s.new_line)
            .then_some(41..=100)
    }

    /// The `Last` of a page that `long_view_code_is` read ran: the run is flagged, and the page lets through only the calls the
    /// cells make after it: a read of the Id control or of a part's control, then `OK()` and its `Invoke` in a lookup, or `Close`
    /// of a page the test opened (every other call, `Next` and `Previous` among them, is refused as before).
    pub(super) fn long_view_code_served(st: &St) {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LastLongListCode);
        let by_test = st.borrow().opened_by_test;
        st.borrow_mut().pinned_end = Some(PinnedEnd {
            reason: "a call of the test after Last on a long list with code, other than a read, OK and its action, or Close (not measured)",
            reads: Reads::Values(&[0]),
            caption: false,
            part_reads: true,
            one_action: true,
            first_ends: false,
            part_visible: false,
            part_moves: false,
            no_writes: true,
            next: NextEnd::Refused,
            close: by_test,
            ok: !by_test,
            walk: false,
        });
    }

    /// Whether page `st` is one of the lists of the cells, line for line: its code, its part and extension, its table, and the
    /// log procedure they call and how it is declared, with nothing subscribed to the page, its part, extension or table.
    pub(super) fn long_view_code_is(&self, st: &St) -> Result<bool, Signal> {
        if st.borrow().pinned_end.is_some() {
            return Ok(false);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let table = self.table(&self.page_rec(st))?.object as usize;
        let program = &engine.program;
        for &(want, part, extension) in PAGES {
            let mut names = Names::default();
            let mut callees = Vec::new();
            let parts: Vec<usize> = page.controls.iter().filter_map(|c| c.part_page).collect();
            let measured = !engine.events.any_subscriber_of(object)
                && page_lines_with_extensions(program, object, &mut callees)
                    .is_some_and(|have| names.lines_are(&have, want))
                && declaration_lines(program, object).is_some_and(|g| names.lines_are(&g, LOG_GLOBAL))
                && page.extensions.iter().all(|&e| {
                    !engine.events.any_subscriber_of(e)
                        && declaration_lines(program, e).is_some_and(|g| names.lines_are(&g, LOG_GLOBAL))
                })
                && page.extensions.len() == usize::from(extension)
                && match (part, parts.as_slice()) {
                    (false, []) => true,
                    (true, &[p]) => {
                        page_is(&engine, p, PART_PAGE, &mut callees, &mut names)
                            && declaration_lines(program, p).is_some_and(|g| names.lines_are(&g, LOG_GLOBAL))
                    }
                    _ => false,
                }
                && table_is(&engine, table, TABLE, &mut Vec::new(), &mut names)
                && callees_with_calls_are(&engine, &callees, CALLEES, &mut names)
                && callee_declarations_are(&engine, object, &callees, SIGNATURES, &[LOG], &mut names);
            if measured {
                return Ok(true);
            }
        }
        Ok(false)
    }
}
