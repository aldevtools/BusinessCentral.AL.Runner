//! A ListPart that fills its own temporary source in its OnOpenPage reads its rows when its host, opened for view, shows no
//! row (al-runner issue 10668, open item 1, from issue 10655). Business Central reads such a part in full, as on a host that
//! stands on a row, from `OnFindRecord('=>')` (al-runner issue 10481): corpus PR 2072 (merged into corpus master as e5f2752, not in the pin),
//! tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow (`open`
//! `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, `current` `R1`), the same on BC 27.5, 28.5 and 29.0. Which host
//! of `HOSTS` it is, and which open of the host, change nothing: corpus PR 2187 (merged into corpus master as b8189c8, not in
//! the pin), NoRowHostPartLogs.al:1450 - :1795 measures this part and log on the first, second (log kept or taken) and third
//! open, on a Card, Document, ListPlus and empty-OnOpenPage Card host, and reads them exactly as the part 67229 of corpus PR
//! 2179 in every cell (:1814 - :2176); PR 2179 (merged as df927f4, not in the pin: NoRowHostCalls.al:1887 - :2374) measures
//! the other histories on its part. Until those files are in the corpus pin the shape runs under
//! Assumption::HostNoRowSelfFilledPartReads.
//!
//! Served: the cell's part, table and whole log codeunit line for line (`pinned_body.rs`), the log in the cell's mode, on a
//! host of `HOSTS`, at any OpenView of the test, the part landing as the host opens. Every other part of a Document, Card
//! or ListPlus host opened for view on no row keeps the pinned "no row" (`page_first_row_from`;
//! pages/parts/PartLineBeforeHostKey.al:1797 QH_OpenView_NoRow_BlankKeyLinesExist, a part linked by SubPageLink over a stored
//! table whose rows have the blank key; :1845 QH_OpenView_NoRow_UnlinkedPart, an unlinked part over an empty stored table).
//! An open of the cell's part on a host on no row that is not served (OpenEdit and OpenNew too) marks its log for the rest
//! of the log's life (`UNSERVED_BEFORE`).
//! After the served open the host lets through what `AFTER_SERVED_OPEN` says: the test's calls that only read the host or
//! the part run as on main; on the Card host one `Filter.SetFilter("No.", 'H')` on the host, at which the part keeps its
//! row and reads nothing (`self_filled_part_keeps_at_host_filter`); the host's OK, Close and the next open. Every other call on the host or the
//! part is refused: main's answers there rest on the no row the part no longer shows (al-runner PR 10724 serves the calls
//! corpus PRs 2151 and 2179 measure). Entry points: `Session::self_filled_part_reads` (by `page_first_row_from`),
//! `Session::self_filled_part_keeps_at_host_filter` (by `sync_part`).

use super::super::pinned_body::{Callees, Names, object_code_reads_as, page_is, table_is};
use super::super::pinned_shape::{NextEnd, PartStep, PinnedEnd, PinnedPart, Reads, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The refusal of a call after the served open: main's answers there rest on the no row the part no longer shows, and the
/// calls corpus PRs 2151 and 2179 measure after it are served by al-runner PR 10724 (issue 10682), not here.
const NOT_SERVED_AFTER: &str = "a test call after the read of a self-filled part on a host that shows no row is not served yet (al-runner issue 10682)";

/// The refusal of a served open of a log that an earlier open of its part, not served, wrote into (`self_filled_part_reads`).
const UNSERVED_BEFORE: &str = "a self-filled part read on a host that shows no row after an earlier open of it that was not \
                               served is not measured: the log may not hold what BC logged there (corpus PR 2187, \
                               NoRowHostPartLogs.al:1522)";

/// The host's `Filter.SetFilter`.
const HOST_SET_FILTER: PartStep = PartStep::Host(TestCall::Other(PageMethod::SetFilter));

/// No call after the served open on the Card host but those that only read the host or the part, and one filter on the host
/// (`PinnedEnd::part_steps`), at which the part keeps its row and reads nothing (`self_filled_part_keeps_at_host_filter`).
const AFTER_OPEN_STEPS: &[&[PartStep]] = &[&[HOST_SET_FILTER]];

/// No call after the served open on another host of `HOSTS` but those that only read the host or the part: the host's
/// filter is measured on the Card host only (OpenFirstRowWhich.al:1425).
const NO_STEPS: &[&[PartStep]] = &[&[]];

/// What the Card host lets through after the served open: the calls on the host or the part that only read them
/// (`call_only_reads`; a part's value read also after a write to the store, its table being temporary), one filter on the
/// host (`AFTER_OPEN_STEPS`), the host's OK, Close and the next open. Every other call is refused.
const AFTER_SERVED_OPEN: PinnedEnd = PinnedEnd {
    reason: NOT_SERVED_AFTER,
    reads: Reads::Any,
    caption: false,
    part_reads: false,
    one_action: false,
    first_ends: false,
    part_visible: false,
    part_moves: false,
    no_writes: false,
    next: NextEnd::Refused,
    close: true,
    ok: true,
    walk: false,
    part_steps: AFTER_OPEN_STEPS,
    reopen: true,
    steps_assumption: None,
};

/// `AFTER_SERVED_OPEN` on a host of `HOSTS` other than the Card host with no trigger: no filter on the host.
const AFTER_SERVED_OPEN_NO_FILTER: PinnedEnd = PinnedEnd {
    part_steps: NO_STEPS,
    ..AFTER_SERVED_OPEN
};

/// The structure `part_pages_are` checks next to the lines below, on host `h`: both pages over temporary tables, the part
/// unlinked, no filter or mark on the part's Rec, no extension or subscriber of the pages or the part's table.
fn pages(h: &Host) -> PinnedPart<'static> {
    PinnedPart {
        host_type: h.page_type.clone(),
        host_triggers: h.triggers,
        ..PAGES
    }
}

/// `pages` on the cell's own host.
const PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"],
    part_properties: &["sourcetabletemporary"],
    part_variable_controls: false,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: false,
    unlinked: true,
    card_part: false,
    view_filter: false,
    sibling_parts: false,
    user_filter: false,
    temporary: true,
};

/// A host the part may stand on: its page type, its triggers, its lines and what it lets through after the served open.
struct Host {
    page_type: ir::PageType,
    triggers: &'static [&'static str],
    lines: &'static [&'static str],
    after_open: PinnedEnd,
}

/// The lines every host shares: over a temporary table, a field and the unlinked part, no global or procedure.
macro_rules! host_lines {
    ($page_type:literal $(, $trigger:literal)?) => {
        &[
            concat!("PageType = ", $page_type),
            "SourceTable = \"«T»\"",
            "SourceTableTemporary = true",
            "ApplicationArea = All",
            "UsageCategory = None",
            "field HostNo in - = No. {applicationarea=All}",
            "part Lines in - page «P» {applicationarea=All}",
            $($trigger,)?
        ]
    };
}

/// The hosts that show no row, line for line, on which an unlinked part reads its rows: the cell's host 68779 "LT OFR Host
/// No Row" (OpenFirstRowWhich.al:480), a Card host with no trigger, the same host as a Document or a ListPlus, and the Card
/// host with an empty OnOpenPage. This part on them: corpus PR 2187, NoRowHostPartLogs.al:1450 Card, :1541 Document, :1632
/// ListPlus, :1723 Card with an empty OnOpenPage, each `open` `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`,
/// `current` `R1` (corpus PR 2179, NoRowHostCalls.al:1887, :2015, :2143, :2271 on its part). No cell measures this part on
/// a Document or ListPlus host with an empty OnOpenPage: they keep main's no row. The host's filter after the open is
/// measured on the Card host with no trigger (OpenFirstRowWhich.al:1425), so only that host lets it through.
const HOSTS: &[Host] = &[
    Host {
        page_type: ir::PageType::Card,
        triggers: &[],
        lines: host_lines!("Card"),
        after_open: AFTER_SERVED_OPEN,
    },
    Host {
        page_type: ir::PageType::Document,
        triggers: &[],
        lines: host_lines!("Document"),
        after_open: AFTER_SERVED_OPEN_NO_FILTER,
    },
    Host {
        page_type: ir::PageType::ListPlus,
        triggers: &[],
        lines: host_lines!("ListPlus"),
        after_open: AFTER_SERVED_OPEN_NO_FILTER,
    },
    Host {
        page_type: ir::PageType::Card,
        triggers: &["onopenpage"],
        lines: host_lines!("Card", "trigger onopenpage: begin end"),
        after_open: AFTER_SERVED_OPEN_NO_FILTER,
    },
];

/// The part 68773 "LT OFR Part" (:241), line for line: its triggers (:261-:288) call the log codeunit.
const PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field NoCtl in Rows = No. {applicationarea=All}",
    "field NameCtl in Rows = Name {applicationarea=All}",
    "trigger onopenpage: var Log: Codeunit \"«L»\"; begin Log.Fill(Rec); end",
    "trigger onfindrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Find(Rec, Which)); end",
    "trigger onnextrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Next(Rec, Steps)); end",
    "trigger onaftergetrecord: var Log: Codeunit \"«L»\"; begin Log.Add(('R:' + Rec.\"No.\")); end",
];

/// The part's globals and procedures (:289-:302), line for line as `object_code_lines` writes them: two procedures the cell
/// does not call, and no global. The host has neither (`object_code_lines` is empty for it).
const PART_CODE: &[&str] = &[
    "procedure MoveToSecond(): var Log: Codeunit \"«L»\"; begin Log.Add(('P:R2=' + Format(Rec.Get('R2')))); end",
    "procedure UpdateNoSave(): var Log: Codeunit \"«L»\"; begin Log.Add('P:Update'); CurrPage.Update(false); end",
];

/// The table 68770 "LT OFR Row" (:52), line for line: no trigger.
const TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[10]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
];

/// The log codeunit 68771 "LT OFR Log" (:67-:190), line for line as `object_code_lines` writes it: its SingleInstance, its
/// globals with their types (`Mode`'s members in the cell's order) and every procedure with its signature. The test and the
/// part's triggers share its one instance, so Fill's rows are the ones Find and Next read.
const LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "var FirstRowId: Guid",
    "var Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,\
     BySystemId,ReverseFindEq,CopyShared",
    "procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,\
     FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared): begin Mode := NewMode; end",
    "procedure Clear(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Dump(): Text: begin exit(Entries); end",
    "procedure FindsInOpen(): Boolean: begin exit((Mode = option#FirstRow)); end",
    "procedure Fill(var Row: Record \"«T»\"): var Buffer: Record \"«T»\" temporary; begin if (Mode = option#CopyShared) then \
     begin Insert(Buffer, 'R1', 'alpha'); Insert(Buffer, 'R2', 'bravo'); Insert(Buffer, 'R3', 'charlie'); Buffer.FindFirst(); \
     Row.Copy(Buffer, true); exit; end; case Mode of option#OneRow, option#OneRowFirst: begin Insert(Row, 'R1', 'alpha'); \
     end; option#Reverse, option#ReverseFindEq: begin Insert(Row, 'R3', 'charlie'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R1', 'alpha'); end; else begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end; end; Position(Row); end",
    "procedure Position(var Row: Record \"«T»\"): begin case Mode of option#FirstRow, option#OneRowFirst: begin \
     Row.FindFirst(); end; option#SecondRow: begin Row.Get('R2'); end; option#GetFirst: begin Row.Get('R1'); end; \
     option#Filtered: begin Row.SetRange(field#0, 'R2', 'R3'); Row.FindFirst(); end; option#FindMinus: begin Row.Find('-'); \
     end; option#FindSetFirst: begin Row.FindSet(); end; option#LastBack: begin Row.FindLast(); Row.Next((- 1)); \
     Row.Next((- 1)); end; option#BySystemId: begin Row.GetBySystemId(FirstRowId); end; option#ReverseFindEq: begin \
     Row.Find('='); end; end; end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end",
    "local procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); Row.\"No.\" := No; \
     Row.\"Name\" := RowName; Row.Insert(); if (No = 'R1') then begin FirstRowId := Row.\"SystemId\"; end; end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); \
     Add(((('F:' + Which) + '=') + Format(Found))); end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

impl Session {
    /// Whether part `child`, served at its host's open (`AFTER_SERVED_OPEN`), keeps its row and reads nothing as its host
    /// syncs it: at the test's one `Filter.SetFilter("No.", 'H')` on the host, as BC does (corpus PR 2151, merged as 6bf578b,
    /// not in the pin: OpenFirstRowWhich.al:1425 OfrHostNoRow_OpenView_ThenHostFilter, `call_log` '', `after` R1; the host's
    /// Close and OK after it read nothing, corpus PR 2231, merged as 27139c2, not in the pin: NoRowHostClosePartKinds.al:2062
    /// OFR_CardNoRow_HostFilter_Close `close_log` '', :2089 _OK `ok_log` '', the part copied line for line). Any other sync,
    /// field or filter text is refused: no cell measures it. `false` for every other part (`sync_part` runs main's code).
    pub(in crate::pages) fn self_filled_part_keeps_at_host_filter(
        &mut self,
        host: &St,
        child: &St,
    ) -> Result<bool, Signal> {
        if !host.borrow().pinned_end.is_some_and(|e| e.reason == NOT_SERVED_AFTER) {
            return Ok(false);
        }
        let host_filter_pinned = {
            let rec = self.page_rec(host);
            let r = rec.borrow();
            r.filters.len() == 1
                && r.filters[0].field == 0
                && r.filters[0].group == 0
                && host.borrow().test_typed_filter(&r, 0) == Some("H")
        };
        if host_filter_pinned && Self::part_steps_past_reads(child).is_some_and(|steps| steps == [HOST_SET_FILTER]) {
            assume(Assumption::HostNoRowSelfFilledPartReads);
            return Ok(true);
        }
        unsupported(NOT_SERVED_AFTER)
    }

    /// Whether part `st` reads its rows although its host shows no row, as the cells measure (see the file header): every
    /// fact required.
    /// - The host is the test's own OpenView (`test_open_view`) on no row, and the test made no call on it or its parts yet
    ///   (`part_steps`): the part lands as the host opens. Which open of the host it is changes nothing: a first open, each
    ///   open of OpenView, Close, OpenView with or without the log cleared between, a third open, an open after an earlier
    ///   one that read the part or called it all read the same (corpus PR 2179,
    ///   NoRowHostCalls.al:1887, :1902, :1919, :1940, :1961; for this part OpenFirstRowWhich.al:989 and corpus PR 2187,
    ///   NoRowHostPartLogs.al:1450 first, :1465 second with the log kept, :1482 with it taken, :1501 third).
    /// - The host is one of `HOSTS` and the part (layout and triggers, and globals and procedures), the part's table and
    ///   the whole log codeunit the part's triggers call read line for line as the cell's (`PART`, `PART_CODE`, `TABLE`,
    ///   `LOG`, under any object names), with the structure of `pages`, and nothing subscribes to the table or the log.
    /// - The log's `Mode` is the cell's FirstRow (`Log.SetMode(Mode::FirstRow)`, :994): Fill inserted R1, R2, R3 and left Rec
    ///   on R1 by FindFirst. Rec stands on the first row of its view, in the primary key ascending, as that leaves it.
    ///
    /// When they hold, the shape is marked under Assumption::HostNoRowSelfFilledPartReads and the host takes its
    /// `Host::after_open`. Every other part keeps the no-row landing.
    pub(in crate::pages) fn self_filled_part_reads(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        // A host on a stored row: the part reads by main's path. A new record (OpenNew) is not one.
        if host.borrow().cursor == Cursor::Row && !host.borrow().draft {
            return Ok(false);
        }
        // Only the open lands the part here; a later landing of the host keeps main's.
        if !Self::part_steps(st).is_some_and(|steps| steps.is_empty()) {
            return Ok(false);
        }
        let mut found = None;
        for h in HOSTS {
            if self.part_pages_are(st, &pages(h))?
                && let Some(l) = self.cell_log(&host, st, Some(h))?
            {
                found = Some((l, h.after_open));
                break;
            }
        }
        let Some((log, after_open)) = found else {
            // An unserved open of the cell's part, table and log on any no-row host outside `HOSTS` (such as a Document or
            // ListPlus host with an empty OnOpenPage, or a host with OnOpenPage code) also leaves main's entries where BC's
            // may differ, so mark its log for the rest of its life too.
            if let Some(log) = self.cell_log(&host, st, None)? {
                self.mark_self_filled_unserved(log);
            }
            return Ok(false);
        };
        let route = {
            let h = host.borrow();
            h.test_open_view() && h.cursor == Cursor::None
        };
        let rec = self.page_rec(st);
        let primary_ascending = {
            let r = rec.borrow();
            r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0
        };
        if !route || !self.log_in_first_row(log) || !primary_ascending || !self.on_first_row_of_view(&rec)? {
            // Main's path does not log what BC logs: nothing in another mode, where BC reads the part (in OneRow
            // `F:=>=Yes;R:R1;N:1=0;N:-1=0;`, corpus PR 2187 NoRowHostPartLogs.al:1522 for this part, PR 2179
            // NoRowHostCalls.al:2533 for its part 67229), and entries no cell shows equal to BC's on OpenEdit or OpenNew. So
            // the log may differ from BC's from here on, for as long as it lives.
            self.mark_self_filled_unserved(log);
            return Ok(false);
        }
        // A served open of a log marked so, in this test method or a later one (the log is SingleInstance: its entries
        // outlive the method), would read into a log that lacks the earlier open's entries, cleared since or not (nothing
        // tells a Clear apart from a log that was already empty): BC's log holds both opens (corpus PR 2187,
        // NoRowHostPartLogs.al:1522 `log` `F:=>=Yes;R:R1;N:1=0;N:-1=0;` then the full read), so it is refused (hard rule 4).
        if self.self_filled_unserved_before(log) {
            return unsupported(UNSERVED_BEFORE);
        }
        assume(Assumption::HostNoRowSelfFilledPartReads);
        let mut h = host.borrow_mut();
        if h.pinned_end.is_none() {
            h.pinned_end = Some(after_open);
        }
        Ok(true)
    }

    /// Marks the single instance of `log` that an open of the part, not served, wrote into (`self_filled_unserved`). The
    /// part's OnOpenPage (`Log.Fill`) made it.
    fn mark_self_filled_unserved(&mut self, log: usize) {
        let Some(inst) = self.singletons.get(&log).cloned() else {
            return;
        };
        let marks = &mut self.pages.self_filled_unserved;
        marks.retain(|m| m.strong_count() > 0);
        if !marks.iter().any(|m| std::ptr::eq(m.as_ptr(), Rc::as_ptr(&inst))) {
            marks.push(Rc::downgrade(&inst));
        }
    }

    /// Whether the single instance of `log` carries the mark of `mark_self_filled_unserved`.
    fn self_filled_unserved_before(&self, log: usize) -> bool {
        self.singletons.get(&log).is_some_and(|inst| {
            (self.pages.self_filled_unserved.iter())
                .any(|m| m.strong_count() > 0 && std::ptr::eq(m.as_ptr(), Rc::as_ptr(inst)))
        })
    }

    /// The log codeunit when the host reads as `h` (`None`: any host) and the part (with their globals and procedures), the
    /// part's table and the log codeunit as the cell's, line for line (see `self_filled_part_reads`); `None` otherwise.
    fn cell_log(&self, host: &St, part: &St, h: Option<&Host>) -> Result<Option<usize>, Signal> {
        if !self.has_source(part) {
            return Ok(None);
        }
        let table = self.table(&self.page_rec(part))?.object as usize;
        let (host_object, part_object) = (host.borrow().object as usize, part.borrow().object as usize);
        let engine = self.engine();
        let mut callees = Callees::new();
        let mut names = Names::default();
        let host_is = h.is_none_or(|h| {
            page_is(&engine, host_object, h.lines, &mut callees, &mut names)
                && object_code_reads_as(&engine.program, host_object, &[], &mut callees, &mut names)
                && names.bound('P') == Some(engine.program.objects[part_object].name.as_str())
        });
        let lines = host_is
            && page_is(&engine, part_object, PART, &mut callees, &mut names)
            && object_code_reads_as(&engine.program, part_object, PART_CODE, &mut callees, &mut names)
            && table_is(&engine, table, TABLE, &mut callees, &mut names)
            && names.bound('T') == Some(engine.program.objects[table].name.as_str());
        let Some(&(log, _)) = callees.first() else {
            return Ok(None);
        };
        let log_is = lines
            && names.bound('L') == Some(engine.program.objects[log].name.as_str())
            && !engine.events.any_subscriber_of(log)
            && object_code_reads_as(&engine.program, log, LOG, &mut callees, &mut names)
            && callees.iter().all(|&(o, _)| o == log);
        Ok(log_is.then_some(log))
    }

    /// Whether `log` (read as `LOG`) is in the cell's mode FirstRow.
    fn log_in_first_row(&self, log: usize) -> bool {
        // `Mode`'s members are the cell's (`LOG`), so ordinal 0 is FirstRow. `None` is a log not used yet, whose `Mode` holds
        // ordinal 0 too: that holds only because `LOG` pins SingleInstance = true (`single_global` reads only a
        // single-instance codeunit), so this arm must not outlive that pin.
        let engine = self.engine();
        let mode = engine.program.objects[log]
            .globals
            .iter()
            .position(|g| g.name.eq_ignore_ascii_case("Mode"));
        mode.is_some_and(|g| match self.single_global(log, g) {
            None => true,
            Some(Value::Option(ordinal, _)) => ordinal == 0,
            Some(_) => false,
        })
    }
}
