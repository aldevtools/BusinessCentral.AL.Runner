//! The objects of the cells that measured the second read of a part at its host's open (al-runner issue 10489,
//! `part_refill_at_open.rs`), line for line as `pinned_body.rs` renders them, with what each cell measured: the host and its
//! part, their tables, every procedure their code calls at any depth, the routes the tests opened the host on, the part's
//! `CurrPage.Update` asks of the open read and the host's stored rows. Review of runner PR 10509 (round 2, H2 and H3): a gate on
//! trigger names served parts whose OnOpenPage set another key or filter, procedures that replaced the rows before the ask,
//! three host rows, a SubPageView without a link and combinations of a route and asks no cell made. The one line left out
//! of the comparison is the OnOpenPage of a cell with `own_open_page`: there, where it left Rec decides, not its body
//! (probe PRs 2747 and 2838).
//!
//! The cells: corpus PR 2007 (pages/parts/PartRefillFromHostVariable.al, pinned) `OpenEdit_Open_PartReadsTwice`;
//! probe PR 2050 (pages/parts/PartOpenReadsTwiceShapes.al, pinned) and probe PR 2071
//! (pages/parts/PartOpenReadsTwiceOpenPage.al, merged, not yet in the pin) and probe PR 2118
//! (pages/parts/PartOpenReadsTwiceAfterCalls.al, merged, not yet in the pin), each the same on every supported major. Name slots: `«T»` the host's
//! table, `«L»` the part's table, `«P»` the part page, `«W»` the log codeunit, `«O»` the once-flag codeunit. A find part
//! whose OnOpenPage left Rec on a row asks `=>` at its open read too (`open_cell_first_read_forward`; probe PRs 2071, 2694 and
//! 2747, merged, not yet in the pin). The calls after it are those of probe PR 2747
//! (pages/parts/PartOpenReadsTwiceAfterMoves.al, merged, not yet in the pin), probe PR 2768
//! (pages/parts/PartOpenReadsTwiceAfterHostCalls.al, merged, not yet in the pin) and probe PR 2790
//! (pages/parts/PartOpenReadsTwiceAfterMisses.al, merged, not yet in the pin). The cells of `moves` are those of corpus
//! PRs 2926 (merged, not yet in the pin) and 3228 (pages/parts/PartRefreshWaitsThenMoves.al, open).
//!
//! Entry points: `open_cell` (by `part_refill_at_open.rs` `refill_part_asked_at_open`), `open_cell_first_read_forward`
//! (by `open/first_row_which.rs`, before the part's open read).

#[path = "part_open_pins_moves.rs"]
mod moves;

use super::pinned_body::{Callees, Names, callees_deep_are, page_is, page_lines, table_is};
use super::*;

/// How a measured cell's part reads at the open, after its open read.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum OpenRead {
    /// A second time, as after a host control's OnValidate asked the same (`part_refill_from_host.rs` `refill_part`).
    Second,
    /// As `Second`, on the cell whose host's moves after it were measured too (probe PR 2118): the host's read of a move that
    /// asks the part's Update again refills it (`part_refill_from_host.rs` `refill_part_after_host_read`).
    SecondHostMoves,
    /// Again as it opened, from its first row (`sync_part`).
    Plain,
    /// As `Second`, after an open read that asked OnFindRecord `=>` where a page is asked `=><` (`open/first_row_which.rs`),
    /// on the three opens whose calls after it were measured. Those, the host's among them, are those of probe PRs 2747, 2768 and 2790 (`part_refill_at_open.rs`
    /// `after_open_calls_measured`); a close after any other call is refused.
    ForwardSecond,
    /// As `ForwardSecond`, on the cells whose calls after it are the part's moves and the host's OK (probe PRs 2747 and
    /// 2838 `OpenEdit_Card_FindFirst_{PartNext,PartPrevious}_Close`, `OpenEdit_Card_FindFirst_HostOK`): after any other
    /// call the close reads nothing, as with one read.
    ForwardPartMoves,
    /// The host asked its own `Update(false)` too: the part reads its row again with `OnFindRecord('=')`, the host reads its
    /// row, then the part reads a second time (`part_refill_at_open.rs` `refill_part_after_host_own_update`).
    HostOwn,
    /// The part reads a second time, and its host's close then reads the row it stands on after the part's moves (corpus
    /// PR 3228 `Close_Long_OpenEdit_NoCall_CloseReadsDay100`).
    SecondOnly,
    /// `Page.RunModal(Id, Rec)`: the part reads once, and its host's close then reads the row it stands on after the part's
    /// moves (corpus PR 3228 `Close_Long_RunModal_NoCall_CloseReadsDay100`, `..._Previous2_CloseReadsDay98`).
    ReadsOnce,
}

/// The test's own call that opened the host.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Route {
    OpenEdit,
    OpenView,
    RunModal,
}

/// One measured open: the route, the part's asks of the host's open read in order (`Update(save)`), and the host's stored
/// rows (all in the plain view).
struct Open {
    route: Route,
    asks: &'static [bool],
    /// The host's stored rows; `None`: any count.
    rows: Option<i32>,
}

/// One measured host with its part.
struct Cell {
    host: &'static [&'static str],
    part: &'static [&'static str],
    /// The part also declares an OnOpenPage, of any body; its other lines are `part`'s.
    own_open_page: bool,
    callees: &'static [&'static str],
    opens: &'static [Open],
    read: OpenRead,
}

const OPEN_EDIT: Open = Open {
    route: Route::OpenEdit,
    asks: &[false],
    rows: Some(1),
};
const OPEN_VIEW: Open = Open {
    route: Route::OpenView,
    asks: &[false],
    rows: Some(1),
};

/// The cells. Corpus PR 2007 `OpenEdit_Open_PartReadsTwice` (:789). Probe PR 2050: `OpenEdit_Open_PartReadsTwice` and
/// `OpenEdit_RowsKept_PartReadsTwice` (the ListPlus host, OpenEdit, one `Update(false)`), `OpenView_Open_PartReadsTwice`,
/// `OpenEdit_UpdateTrue_PartReadsTwice`, `OpenEdit_TwoUpdates_PartReadsTwice`, `OpenEdit_TwoHostRows_HostNextRefillsThePart`
/// (two host rows), `OpenEdit_CardHost_PartReadsTwice`, `OpenView_CardHost_PartReadsTwice`, the plain part's
/// `OpenEdit_PlainPart_ReadsAgainFromFirstRow` and `OpenView_PlainPart_ReadsAgainFromFirstRow`. Probe PR 2071:
/// `OpenEdit_ListPlus_PartEmptyOnOpenPage`, `OpenEdit_HostOwnUpdateAfterPart`, `OpenEdit_HostOwnUpdateBeforePart`,
/// `OpenView_CardHost_PartFindFirst`, `OpenEdit_ListPlus_PartFindFirst` and `OpenView_CardHost_PartGetDay29`. Probe
/// PR 2118 (pages/parts/PartOpenReadsTwiceAfterCalls.al, codeunit 69929): the ListPlus host by OpenEdit with one
/// `Update(false)` and one, two or three host rows, then the host's and the part's moves (`SecondHostMoves`).
const CELLS: &[Cell] = &[
    Cell {
        host: moves::HOST,
        part: moves::PART,
        own_open_page: false,
        callees: moves::CALLEES,
        opens: &[
            OPEN_EDIT,
            Open {
                route: Route::OpenEdit,
                asks: &[false],
                rows: Some(2),
            },
        ],
        read: OpenRead::SecondOnly,
    },
    Cell {
        host: moves::HOST,
        part: moves::PART,
        own_open_page: false,
        callees: moves::CALLEES,
        opens: &[
            Open {
                route: Route::RunModal,
                asks: &[false],
                rows: Some(1),
            },
            Open {
                route: Route::RunModal,
                asks: &[false],
                rows: Some(2),
            },
        ],
        read: OpenRead::ReadsOnce,
    },
    Cell {
        host: RH_HOST,
        part: RH_PART,
        own_open_page: false,
        callees: RH_CALLEES,
        opens: &[OPEN_EDIT],
        read: OpenRead::Second,
    },
    Cell {
        host: LIST_PLUS_HOST,
        part: FIND_PART,
        own_open_page: false,
        callees: FIND_CALLEES,
        opens: &[
            OPEN_EDIT,
            Open {
                route: Route::OpenEdit,
                asks: &[false],
                rows: Some(2),
            },
            Open {
                route: Route::OpenEdit,
                asks: &[false],
                rows: Some(3),
            },
        ],
        read: OpenRead::SecondHostMoves,
    },
    Cell {
        host: LIST_PLUS_HOST,
        part: FIND_PART,
        own_open_page: false,
        callees: FIND_CALLEES,
        opens: &[
            OPEN_VIEW,
            Open {
                route: Route::OpenEdit,
                asks: &[true],
                rows: Some(1),
            },
            Open {
                route: Route::OpenEdit,
                asks: &[false, false],
                rows: Some(1),
            },
        ],
        read: OpenRead::Second,
    },
    Cell {
        host: CARD_HOST,
        part: FIND_PART,
        own_open_page: false,
        callees: FIND_CALLEES,
        opens: &[OPEN_EDIT, OPEN_VIEW],
        read: OpenRead::Second,
    },
    Cell {
        host: PLAIN_HOST,
        part: PLAIN_PART,
        own_open_page: false,
        callees: PLAIN_CALLEES,
        opens: &[OPEN_EDIT, OPEN_VIEW],
        read: OpenRead::Plain,
    },
    Cell {
        host: LIST_PLUS_HOST,
        part: EMPTY_PART,
        own_open_page: false,
        callees: EMPTY_CALLEES,
        opens: &[OPEN_EDIT],
        read: OpenRead::Second,
    },
    Cell {
        host: OWN_AFTER_HOST,
        part: FIND_PART,
        own_open_page: false,
        callees: OWN_CALLEES,
        opens: &[OPEN_EDIT],
        read: OpenRead::HostOwn,
    },
    Cell {
        host: OWN_BEFORE_HOST,
        part: FIND_PART,
        own_open_page: false,
        callees: OWN_CALLEES,
        opens: &[OPEN_EDIT],
        read: OpenRead::HostOwn,
    },
    // Probe PR 2747 measured each call after the second read on these three opens, the host's moves among them; the other
    // routes and row counts are the `ForwardPartMoves` cells below.
    Cell {
        host: CARD_HOST,
        part: FIRST_PART,
        own_open_page: false,
        callees: EMPTY_CALLEES,
        opens: &[OPEN_VIEW],
        read: OpenRead::ForwardSecond,
    },
    Cell {
        host: LIST_PLUS_HOST,
        part: FIRST_PART,
        own_open_page: false,
        callees: EMPTY_CALLEES,
        opens: &[OPEN_EDIT],
        read: OpenRead::ForwardSecond,
    },
    Cell {
        host: CARD_HOST,
        part: GET_PART,
        own_open_page: false,
        callees: EMPTY_CALLEES,
        opens: &[OPEN_VIEW],
        read: OpenRead::ForwardSecond,
    },
    // Any host row count, either host and route, however the OnOpenPage left Rec on its row without naming `Pos` (probe PR
    // 2747, and 2838 `OpenEdit_{Card,Plus}_FindFirst_{Two,Ten}HostRows`, `OpenView_Card_{Assigned,Changed,Marked}Rec_Close`);
    // after the part's own ask only as `Cell::measured_own_update` says.
    Cell {
        host: CARD_HOST,
        part: FIND_PART,
        own_open_page: true,
        callees: EMPTY_CALLEES,
        opens: &[any_rows(Route::OpenEdit), any_rows(Route::OpenView)],
        read: OpenRead::ForwardPartMoves,
    },
    Cell {
        host: LIST_PLUS_HOST,
        part: FIND_PART,
        own_open_page: true,
        callees: EMPTY_CALLEES,
        opens: &[any_rows(Route::OpenEdit), any_rows(Route::OpenView)],
        read: OpenRead::ForwardPartMoves,
    },
    // A part with no rows (`OpenView_Card_NoRowsPart_Close`): the `=><` open read, then the second read.
    Cell {
        host: CARD_HOST,
        part: NO_ROWS_PART,
        own_open_page: false,
        callees: EMPTY_CALLEES,
        opens: &[OPEN_VIEW],
        read: OpenRead::ForwardPartMoves,
    },
    // The part's procedure that asks what the test set, on either host and route (probe PRs 2747
    // `OpenView_Card_FindFirstKeepRows_*_Close` and 2838 `{OpenEdit_Card,OpenView_Plus,OpenEdit_Plus}_AskPart_Close`; its
    // `Update(true)` and two Updates with the rows deleted are corpus:"PAG OR Open Read Tests"/OpenEdit_UpdateTrue_PartReadsTwice
    // and OpenEdit_TwoUpdates_PartReadsTwice).
    Cell {
        host: CARD_HOST,
        part: FIND_PART,
        own_open_page: true,
        callees: FIND_CALLEES,
        opens: ASKS_THE_TEST_SET,
        read: OpenRead::ForwardPartMoves,
    },
    Cell {
        host: LIST_PLUS_HOST,
        part: FIND_PART,
        own_open_page: true,
        callees: FIND_CALLEES,
        opens: ASKS_THE_TEST_SET,
        read: OpenRead::ForwardPartMoves,
    },
];

impl Cell {
    fn row_table(&self) -> &'static [&'static str] {
        if self.part == moves::PART {
            moves::ROW_TABLE
        } else {
            ROW_TABLE
        }
    }

    /// The one cell that measured a part whose OnOpenPage asked its own `Update(false)`, by OpenView with one host row
    /// alone (probe PR 2838 `OpenView_Card_UpdateRec_Close`).
    fn measured_own_update(&self) -> bool {
        self.host == CARD_HOST && self.part == FIND_PART && self.callees == EMPTY_CALLEES
    }
}

const fn any_rows(route: Route) -> Open {
    Open {
        route,
        asks: &[false],
        rows: None,
    }
}

/// The asks of the procedure the test sets. `Update(true)` and two `Update(false)` were measured on a Card by OpenView and a
/// ListPlus by OpenEdit, one `Update(false)` on both hosts by both routes: a chain serves every pair.
const ASKS_THE_TEST_SET: &[Open] = &[
    any_rows(Route::OpenEdit),
    any_rows(Route::OpenView),
    asking(Route::OpenEdit, &[true]),
    asking(Route::OpenView, &[true]),
    asking(Route::OpenEdit, &[false, false]),
    asking(Route::OpenView, &[false, false]),
];

const fn asking(route: Route, asks: &'static [bool]) -> Open {
    Open {
        route,
        asks,
        rows: None,
    }
}

impl Session {
    /// The cell top-level host `host` and its part `part` are, opened on the route and asked `asks` at the open read, with
    /// `host_own` when the host asked its own Update there: how the part reads; `None` for any other host, part, route, asks,
    /// row count or view. The part has read its open read and stands on a stored row it holds no edit of; the rest is
    /// `cell_opened`.
    pub(super) fn open_cell(
        &mut self,
        host: &St,
        part: &St,
        asks: &[bool],
        host_own: bool,
    ) -> Result<Option<OpenRead>, Signal> {
        if part.borrow().cursor != Cursor::Row {
            return Ok(None);
        }
        Ok(self.cell_opened(host, part, asks, host_own)?.map(|c| c.read))
    }

    /// Whether the part's open read of `part`, about to start, asks `OnFindRecord('=>')`: its OnOpenPage left Rec on a row,
    /// on the host and part of a measured cell opened on a measured route. How it got there does not matter (probe PRs 2071,
    /// 2694 and 2747, FindFirst, Get, FindLast and Insert alike, `O28;U(G);F(=>)=Y:30;...`), nor the host's kind or rows,
    /// what the host asks or whether the rows are still there (`OpenView_Card_FindFirstKeepRows_NoUpdate_Close`). A part
    /// that asked an Update of its own asks `=>` only as `Cell::measured_own_update` says. A part with no rows asks `=><`
    /// (`OpenView_Card_NoRowsPart_Close`).
    pub(super) fn open_cell_first_read_forward(&mut self, part: &St) -> Result<bool, Signal> {
        let Some((host, idx)) = (part.borrow().host.as_ref()).and_then(|(h, i)| h.upgrade().map(|h| (h, *i))) else {
            return Ok(false);
        };
        if part.borrow().part_first_fill.is_none()
            || !part.borrow().onopenpage_left_a_row
            || Self::only_part_asked(&host.borrow(), &[(idx, false)]).is_none()
            || !self.rec_view_is(part, 0)
        {
            return Ok(false);
        }
        let Some(route) = Self::cell_route(&host, part) else {
            return Ok(false);
        };
        let own = part.borrow().onopenpage_asked_one_update;
        if own {
            let host_rec = self.page_rec(&host);
            if route != Route::OpenView || self.stored_rows_passing(&host_rec, Vec::new())? != 1 {
                return Ok(false);
            }
        }
        let forward = (CELLS.iter()).any(|c| {
            (!own || c.measured_own_update())
                && c.opens.iter().any(|o| o.route == route)
                && self.cell_objects_are(&host, part, c)
        });
        if forward {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenEditPartSecondRead);
        }
        Ok(forward)
    }

    /// At the open of part `child`, right after its OnOpenPage: whether it left Rec on a stored row
    /// (`PageState::onopenpage_left_a_row`), before the host's read can delete the rows.
    pub(super) fn note_part_left_a_row(&mut self, child: &St) -> Result<(), Signal> {
        if !child.borrow().open
            || !self.has_source(child)
            || !self.declares(child, "onopenpage")
            || !self.declares(child, "onfindrecord")
            || !self.page_rec(child).borrow().temporary
            || !self.rec_view_is(child, 0)
        {
            return Ok(());
        }
        let left = self.rec_on_a_stored_row(child)?;
        let mut c = child.borrow_mut();
        // Of the part's own asks, one Update(false) alone was measured (probe PR 2838 `OpenView_Card_UpdateRec_Close`).
        let one_update = c.updates_asked == 1 && c.refresh.asked_by_update_false();
        c.onopenpage_left_a_row = left && (c.updates_asked == 0 || one_update);
        c.onopenpage_asked_one_update = left && one_update;
        Ok(())
    }

    /// The route the test opened `host` on, when the host is still as opened, on a stored row, and neither it nor `part`
    /// holds an edit.
    fn cell_route(host: &St, part: &St) -> Option<Route> {
        let h = host.borrow();
        let p = part.borrow();
        let state =
            h.still_as_opened() && h.cursor == Cursor::Row && !h.draft && !h.dirty && p.open && !p.draft && !p.dirty;
        match (
            state,
            h.test_open_edit(),
            h.test_open_view(),
            h.static_run_modal_with_record(),
        ) {
            (true, true, _, _) => Some(Route::OpenEdit),
            (true, _, true, _) => Some(Route::OpenView),
            (true, _, _, true) => Some(Route::RunModal),
            _ => None,
        }
    }

    /// The cell of `host` and `part` whatever the part has read. The host is unextended and unsubscribed, still as the test
    /// opened it, on a stored row in its plain view it holds no edit of; the part is open and holds no edit. Names are free
    /// through the slots; every line of the pages (but the OnOpenPage of an `own_open_page` cell, `part_is`), the tables and the procedures is
    /// compared with equality.
    fn cell_opened(
        &mut self,
        host: &St,
        part: &St,
        asks: &[bool],
        host_own: bool,
    ) -> Result<Option<&'static Cell>, Signal> {
        let Some(route) = Self::cell_route(host, part) else {
            return Ok(None);
        };
        let viewed = match route {
            // Unfiltered too (corpus PR 3228 `Close_Long_RunModal_UnfilteredRecord_NoCall_CloseReadsDay100`).
            Route::RunModal => self.rec_view_is(host, 0) || self.filtered_on_own_key(host)?,
            _ => self.rec_view_is(host, 0),
        };
        if !viewed {
            return Ok(None);
        }
        let shaped = |o: &&Open| o.route == route && o.asks == asks;
        let own = part.borrow().onopenpage_asked_one_update;
        if own && (route != Route::OpenView || asks != [false]) {
            return Ok(None);
        }
        let possible: Vec<&'static Cell> = (CELLS.iter())
            .filter(|c| {
                (!own || c.measured_own_update())
                    && (c.read == OpenRead::HostOwn) == host_own
                    && c.opens.iter().any(|o| shaped(&o))
                    && (!c.own_open_page || (part.borrow().onopenpage_left_a_row && self.rec_view_is(part, 0)))
                    && self.cell_objects_are(host, part, c)
            })
            .collect();
        if possible.is_empty() {
            return Ok(None);
        }
        let host_rec = self.page_rec(host);
        let rows = self.stored_rows_passing(&host_rec, Vec::new())?;
        if own && rows != 1 {
            return Ok(None);
        }
        // Two host rows are measured on an unfiltered view only: one with a row filtered out is not (corpus PR 3228).
        if route == Route::RunModal && rows != 1 && !self.rec_view_is(host, 0) {
            return Ok(None);
        }
        Ok((possible.into_iter()).find(|c| c.opens.iter().filter(shaped).any(|o| o.rows.is_none_or(|r| r == rows))))
    }

    /// The view of the `RunModal` cell's host: the primary key ascending with one filter, group 0, keeping the key value of
    /// the row Rec stands on (`HostRow.SetRange(Code, 'A')`).
    fn filtered_on_own_key(&self, host: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(host);
        let table = self.table(&rec)?;
        let r = rec.borrow();
        let plain = r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0 && !r.marked_only;
        let [f] = &r.filters[..] else {
            return Ok(false);
        };
        let kept = crate::platform::mat::single_value_of(&f.expr);
        Ok(plain
            && f.group == 0
            && table.keys[0][..] == [f.field]
            && kept.is_some_and(|v| ops::compare(&v, &r.fields[f.field]).is_ok_and(|o| o.is_eq())))
    }

    /// Whether the host's and the part's pages, their tables and the procedures they call read as `cell`'s.
    fn cell_objects_are(&self, host: &St, part: &St, cell: &Cell) -> bool {
        let engine = self.engine();
        let table = |st: &St| self.page_rec(st).borrow().table as usize;
        let mut names = Names::default();
        let mut callees: Callees = Vec::new();
        page_is(
            &engine,
            host.borrow().object as usize,
            cell.host,
            &mut callees,
            &mut names,
        ) && part_is(&engine, part.borrow().object as usize, cell, &mut callees, &mut names)
            && table_is(&engine, table(host), HOST_TABLE, &mut Vec::new(), &mut names)
            && table_is(&engine, table(part), cell.row_table(), &mut Vec::new(), &mut names)
            && callees_deep_are(&engine, &callees, cell.callees, &mut names)
    }
}

/// Whether part page `object` reads as `cell`'s: with `own_open_page`, it declares an OnOpenPage whose line is left out of
/// the comparison (the procedures it calls are still among `callees`).
fn part_is(engine: &crate::Engine, object: usize, cell: &Cell, callees: &mut Callees, names: &mut Names) -> bool {
    if !cell.own_open_page {
        return page_is(engine, object, cell.part, callees, names);
    }
    let Some(mut lines) = page_lines(&engine.program, object, callees) else {
        return false;
    };
    let all = lines.len();
    // No cell's OnOpenPage names the page's position variable, which OnFindRecord reads: assigned or passed `var`.
    let names_pos = |l: &str| l.split(|c: char| !c.is_alphanumeric()).any(|w| w == "Pos");
    lines.retain(|l| !l.starts_with("trigger onopenpage:") || names_pos(l));
    lines.len() < all && !engine.events.any_subscriber_of(object) && names.lines_are(&lines, cell.part)
}

/// Corpus PR 2007 (pages/parts/PartRefillFromHostVariable.al) page 69432 "PAG RH Period Host".
const RH_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "group Options in - {}",
    "field Code in Options = Code {applicationarea=All}",
    "field Length in Options = var Length: Integer {applicationarea=All}",
    "  trigger onvalidate: begin CurrPage.Lines.SetLength('V', Length); end",
    "field SavedLength in Options = var Length: Integer {applicationarea=All}",
    "  trigger onvalidate: begin CurrPage.Lines.SetLengthBy('S', Length, true, 1); end",
    "field TwiceLength in Options = var Length: Integer {applicationarea=All}",
    "  trigger onvalidate: begin CurrPage.Lines.SetLengthBy('T', Length, false, 2); end",
    "field Other in Options = var Other: Integer {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onaftergetrecord: begin CurrPage.Lines.SetLength('G', Length); end",
];

/// Its part, page 69431 "PAG RH Period Part".
const RH_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Length, Which)); end",
    "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Length, Steps)); end",
    "trigger onaftergetrecord: begin Walker.Read(Rec, Pos); end",
];

/// The procedures the two pages call, at any depth: the part's SetLength and SetLengthBy, and codeunit 69430 "PAG RH Period
/// Walker".
const RH_CALLEES: &[&str] = &[
    "\"«P»\".SetLength: begin SetLengthBy(Who, NewLength, false, 1); end",
    "\"«P»\".SetLengthBy: var i: Integer; begin Walker.LogRefill(Who, NewLength, Pos); if (not \
     Walker.KeepsRows()) then begin Rec.DeleteAll(); end; Length := NewLength; for i := 1 to Updates do begin \
     CurrPage.Update(Save); end; end",
    "\"«W»\".KeepsRows: begin exit(KeepRows); end",
    "\"«W»\".LogRefill: begin Add(((((('U(' + Who) + '/') + Format(Length)) + '):') + Format(DayNo(Pos)))); end",
    "\"«W»\".DayNo: begin if (Day = date#0) then begin exit(0); end; exit((Day - date#741077)); end",
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".Read: begin Pos := Row.\"Day\"; Add(('R' + Format(DayNo(Row.\"Day\")))); end",
    "\"«W»\".Next: var No: Integer; Target: Integer; Result: Integer; begin if (Row.\"Day\" <> Pos) then begin \
     Pos := Row.\"Day\"; end; No := DayNo(Pos); Target := (No + (Steps * Len(Length))); if (Target < 1) then \
     begin Target := 1; end; if (Target > LastStart(Length)) then begin Target := LastStart(Length); end; Result \
     := ((Target - No) div Len(Length)); if (Result <> 0) then begin Pos := DayOf(Target); Fill(Row, Pos); end; \
     Add(((((('N(' + Format(Steps)) + ')=') + Format(Result)) + ':') + Format(DayNo(Pos)))); exit(Result); end",
    "\"«W»\".Fill: begin if (not Row.Get(Day)) then begin Row.Init(); Row.\"Day\" := Day; Row.\"Day No.\" := \
     DayNo(Day); Row.Insert(); end; end",
    "\"«W»\".DayOf: begin exit((date#741077 + No)); end",
    "\"«W»\".Len: begin if (Length < 1) then begin exit(1); end; exit(Length); end",
    "\"«W»\".LastStart: begin exit(StartOf(LastDayNo, Length)); end",
    "\"«W»\".StartOf: begin exit((No - ((No - 1) mod Len(Length)))); end",
    "\"«W»\".Find: var i: Integer; No: Integer; Found: Boolean; begin if (Pos = date#0) then begin Pos := \
     DayOf(StartDayNo); end; No := DayNo(Pos); for i := 1 to StrLen(Which) do begin if ((not Found) and (not \
     NoRows)) then begin case Which[i] of '=': begin Found := IsStart(No, Length); end; '>': begin if ((not \
     NoForward) and ((StartOf(No, Length) + Len(Length)) <= LastStart(Length))) then begin No := (StartOf(No, \
     Length) + Len(Length)); Found := true; end; end; '<': begin if (IsStart(No, Length) and (No > 1)) then \
     begin No := (No - Len(Length)); Found := true; end else begin if ((not IsStart(No, Length)) and \
     (StartOf(No, Length) >= 1)) then begin No := StartOf(No, Length); Found := true; end; end; end; '-': begin \
     No := 1; Found := true; end; '+': begin No := LastStart(Length); Found := true; end; end; end; end; if \
     Found then begin Pos := DayOf(No); Fill(Row, Pos); end; Add(((((('F(' + Which) + ')=') + YesNo(Found)) + \
     ':') + Format(DayNo(Pos)))); exit(Found); end",
    "\"«W»\".YesNo: begin if Value then begin exit('Y'); end; exit('N'); end",
    "\"«W»\".IsStart: begin exit((((No >= 1) and (No <= LastDayNo)) and (((No - 1) mod Len(Length)) = 0))); end",
];

/// Probe PR 2050 (pages/parts/PartOpenReadsTwiceShapes.al) page 69905 "PAG OR Host"; probe PR 2071
/// (pages/parts/PartOpenReadsTwiceOpenPage.al) page 69917 "PAG OP Empty Host" reads the same.
const LIST_PLUS_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "field Code in - = Code {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onaftergetrecord: begin CurrPage.Lines.Ask('G'); end",
];

/// Probe PR 2050 page 69906 "PAG OR Card Host": the ListPlus host as a Card.
const CARD_HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "field Code in - = Code {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onaftergetrecord: begin CurrPage.Lines.Ask('G'); end",
];

/// Probe PR 2050 page 69908 "PAG OR Plain Host".
const PLAIN_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "field Code in - = Code {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onaftergetrecord: begin CurrPage.Lines.Ask('G'); end",
];

/// Probe PR 2050 page 69903 "PAG OR Find Part"; probe PR 2071 page 69925 "PAG OP Find Part" reads the same.
const FIND_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Which)); end",
    "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Steps)); end",
    "trigger onaftergetrecord: begin Pos := Rec.\"Day\"; Walker.Add(('R' + Format(Walker.DayNo(Rec.\"Day\")))); \
     end",
];

/// Probe PR 2071 page 69912 "PAG OP Empty Part": the find part with an empty OnOpenPage, whose procedure asks one
/// `Update(false)`.
const EMPTY_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onopenpage: begin end",
    "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Which)); end",
    "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Steps)); end",
    "trigger onaftergetrecord: begin Pos := Rec.\"Day\"; Walker.Add(('R' + Format(Walker.DayNo(Rec.\"Day\")))); \
     end",
];

/// Probe PR 2071 page 69910 "PAG OP First Part": the find part whose OnOpenPage fills days 28 to 32 and ends with FindFirst.
const FIRST_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onopenpage: var No: Integer; begin for No := 28 to 32 do begin Rec.Init(); Rec.\"Day\" := \
     Walker.DayOf(No); Rec.\"Day No.\" := No; Rec.Insert(); end; Rec.FindFirst(); \
     Walker.Add(('O' + Format(Walker.DayNo(Rec.\"Day\")))); end",
    "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Which)); end",
    "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Steps)); end",
    "trigger onaftergetrecord: begin Pos := Rec.\"Day\"; Walker.Add(('R' + Format(Walker.DayNo(Rec.\"Day\")))); \
     end",
];

/// Probe PR 2747 page 67774 "PAG AM No Rows Part": the find part whose OnOpenPage only logs.
const NO_ROWS_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onopenpage: begin Walker.Add('O'); end",
    "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Which)); end",
    "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Steps)); end",
    "trigger onaftergetrecord: begin Pos := Rec.\"Day\"; Walker.Add(('R' + Format(Walker.DayNo(Rec.\"Day\")))); \
     end",
];

/// Probe PR 2071 page 69911 "PAG OP Get Part": the same, its OnOpenPage ending with Get on day 29.
const GET_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onopenpage: var No: Integer; begin for No := 28 to 32 do begin Rec.Init(); Rec.\"Day\" := \
     Walker.DayOf(No); Rec.\"Day No.\" := No; Rec.Insert(); end; Rec.Get(Walker.DayOf(29)); \
     Walker.Add(('O' + Format(Walker.DayNo(Rec.\"Day\")))); end",
    "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Which)); end",
    "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Steps)); end",
    "trigger onaftergetrecord: begin Pos := Rec.\"Day\"; Walker.Add(('R' + Format(Walker.DayNo(Rec.\"Day\")))); \
     end",
];

/// Probe PR 2050 page 69904 "PAG OR Plain Part": rows from its OnOpenPage, no OnFindRecord.
const PLAIN_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onopenpage: var No: Integer; begin for No := 1 to 60 do begin Rec.Init(); Rec.\"Day\" := \
     Walker.DayOf(No); Rec.\"Day No.\" := No; Rec.Insert(); end; Rec.FindFirst(); end",
    "trigger onaftergetrecord: begin Walker.Add(('P' + Format(Rec.\"Day No.\"))); end",
];

/// Probe PR 2071 page 69919 "PAG OP Own After Host": the host asks its own `Update(false)` after the part's procedure,
/// once (codeunit 69921 "PAG OP Once").
const OWN_AFTER_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "field Code in - = Code {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onaftergetrecord: begin Walker.Add('H'); CurrPage.Lines.Ask('G'); if Once.First() then begin \
     Walker.Add('HU'); CurrPage.Update(false); end; end",
];

/// Probe PR 2071 page 69923 "PAG OP Own Before Host": the same, before the part's procedure.
const OWN_BEFORE_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "field Code in - = Code {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onaftergetrecord: begin Walker.Add('H'); if Once.First() then begin Walker.Add('HU'); \
     CurrPage.Update(false); end; CurrPage.Lines.Ask('G'); end",
];

/// The procedures the find part and its hosts call, at any depth: the part's Ask and codeunit 69902 "PAG OR Walker"
/// (probe PR 2071's 69924 "PAG OP Walker" reads the same).
const FIND_CALLEES: &[&str] = &[
    "\"«P»\".Ask: var i: Integer; begin Walker.Add((('U(' + Who) + ')')); if (not Walker.KeepsRows()) then begin \
     Rec.DeleteAll(); end; for i := 1 to Walker.AskedUpdates() do begin CurrPage.Update(Walker.AskedSaves()); \
     end; end",
    "\"«W»\".AskedSaves: begin exit(Saves); end",
    "\"«W»\".AskedUpdates: begin exit(Updates); end",
    "\"«W»\".KeepsRows: begin exit(KeepRows); end",
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".DayNo: begin exit(((Day - DMY2Date(1, 1, 2030)) + 1)); end",
    "\"«W»\".Next: var No: Integer; Target: Integer; begin Pos := Row.\"Day\"; No := DayNo(Pos); Target := (No + \
     Steps); if (Target < 1) then begin Target := 1; end; if (Target > 60) then begin Target := 60; end; if \
     (Target <> No) then begin Pos := DayOf(Target); Fill(Row, Pos); end; Add(((((('N(' + Format(Steps)) + ')=') \
     + Format((Target - No))) + ':') + Format(DayNo(Pos)))); exit((Target - No)); end",
    "\"«W»\".Fill: begin if (not Row.Get(Day)) then begin Row.Init(); Row.\"Day\" := Day; Row.\"Day No.\" := \
     DayNo(Day); Row.Insert(); end; end",
    "\"«W»\".DayOf: begin exit(((DMY2Date(1, 1, 2030) + No) - 1)); end",
    "\"«W»\".Find: var i: Integer; No: Integer; Found: Boolean; begin if (Pos = date#0) then begin Pos := \
     DayOf(30); end; No := DayNo(Pos); for i := 1 to StrLen(Which) do begin if (not Found) then begin case \
     Which[i] of '=': begin Found := ((No >= 1) and (No <= 60)); end; '>': begin if (No < 60) then begin No := \
     (No + 1); Found := true; end; end; '<': begin if (No > 1) then begin No := (No - 1); Found := true; end; \
     end; '-': begin No := 1; Found := true; end; '+': begin No := 60; Found := true; end; end; end; end; if \
     Found then begin Pos := DayOf(No); Fill(Row, Pos); end; Add(((((('F(' + Which) + ')=') + YesNo(Found)) + \
     ':') + Format(DayNo(Pos)))); exit(Found); end",
    "\"«W»\".YesNo: begin if Value then begin exit('Y'); end; exit('N'); end",
];

/// The same for the part with the empty OnOpenPage: its own Ask and the walker.
const EMPTY_CALLEES: &[&str] = &[
    "\"«P»\".Ask: begin Walker.Add((('U(' + Who) + ')')); Rec.DeleteAll(); CurrPage.Update(false); end",
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".DayNo: begin exit(((Day - DMY2Date(1, 1, 2030)) + 1)); end",
    "\"«W»\".Next: var No: Integer; Target: Integer; begin Pos := Row.\"Day\"; No := DayNo(Pos); Target := (No + \
     Steps); if (Target < 1) then begin Target := 1; end; if (Target > 60) then begin Target := 60; end; if \
     (Target <> No) then begin Pos := DayOf(Target); Fill(Row, Pos); end; Add(((((('N(' + Format(Steps)) + ')=') \
     + Format((Target - No))) + ':') + Format(DayNo(Pos)))); exit((Target - No)); end",
    "\"«W»\".Fill: begin if (not Row.Get(Day)) then begin Row.Init(); Row.\"Day\" := Day; Row.\"Day No.\" := \
     DayNo(Day); Row.Insert(); end; end",
    "\"«W»\".DayOf: begin exit(((DMY2Date(1, 1, 2030) + No) - 1)); end",
    "\"«W»\".Find: var i: Integer; No: Integer; Found: Boolean; begin if (Pos = date#0) then begin Pos := \
     DayOf(30); end; No := DayNo(Pos); for i := 1 to StrLen(Which) do begin if (not Found) then begin case \
     Which[i] of '=': begin Found := ((No >= 1) and (No <= 60)); end; '>': begin if (No < 60) then begin No := \
     (No + 1); Found := true; end; end; '<': begin if (No > 1) then begin No := (No - 1); Found := true; end; \
     end; '-': begin No := 1; Found := true; end; '+': begin No := 60; Found := true; end; end; end; end; if \
     Found then begin Pos := DayOf(No); Fill(Row, Pos); end; Add(((((('F(' + Which) + ')=') + YesNo(Found)) + \
     ':') + Format(DayNo(Pos)))); exit(Found); end",
    "\"«W»\".YesNo: begin if Value then begin exit('Y'); end; exit('N'); end",
];

/// The same for the plain part: its Ask and the walker's Add and DayOf.
const PLAIN_CALLEES: &[&str] = &[
    "\"«P»\".Ask: var i: Integer; begin Walker.Add((('U(' + Who) + ')')); for i := 1 to Walker.AskedUpdates() do \
     begin CurrPage.Update(Walker.AskedSaves()); end; end",
    "\"«W»\".AskedSaves: begin exit(Saves); end",
    "\"«W»\".AskedUpdates: begin exit(Updates); end",
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".DayOf: begin exit(((DMY2Date(1, 1, 2030) + No) - 1)); end",
];

/// The same for the hosts that ask their own Update: `FIND_CALLEES` and the once-flag's First.
const OWN_CALLEES: &[&str] = &[
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«O»\".First: begin if Asked then begin exit(false); end; Asked := true; exit(true); end",
    "\"«P»\".Ask: var i: Integer; begin Walker.Add((('U(' + Who) + ')')); if (not Walker.KeepsRows()) then begin \
     Rec.DeleteAll(); end; for i := 1 to Walker.AskedUpdates() do begin CurrPage.Update(Walker.AskedSaves()); \
     end; end",
    "\"«W»\".AskedSaves: begin exit(Saves); end",
    "\"«W»\".AskedUpdates: begin exit(Updates); end",
    "\"«W»\".KeepsRows: begin exit(KeepRows); end",
    "\"«W»\".DayNo: begin exit(((Day - DMY2Date(1, 1, 2030)) + 1)); end",
    "\"«W»\".Next: var No: Integer; Target: Integer; begin Pos := Row.\"Day\"; No := DayNo(Pos); Target := (No + \
     Steps); if (Target < 1) then begin Target := 1; end; if (Target > 60) then begin Target := 60; end; if \
     (Target <> No) then begin Pos := DayOf(Target); Fill(Row, Pos); end; Add(((((('N(' + Format(Steps)) + ')=') \
     + Format((Target - No))) + ':') + Format(DayNo(Pos)))); exit((Target - No)); end",
    "\"«W»\".Fill: begin if (not Row.Get(Day)) then begin Row.Init(); Row.\"Day\" := Day; Row.\"Day No.\" := \
     DayNo(Day); Row.Insert(); end; end",
    "\"«W»\".DayOf: begin exit(((DMY2Date(1, 1, 2030) + No) - 1)); end",
    "\"«W»\".Find: var i: Integer; No: Integer; Found: Boolean; begin if (Pos = date#0) then begin Pos := \
     DayOf(30); end; No := DayNo(Pos); for i := 1 to StrLen(Which) do begin if (not Found) then begin case \
     Which[i] of '=': begin Found := ((No >= 1) and (No <= 60)); end; '>': begin if (No < 60) then begin No := \
     (No + 1); Found := true; end; end; '<': begin if (No > 1) then begin No := (No - 1); Found := true; end; \
     end; '-': begin No := 1; Found := true; end; '+': begin No := 60; Found := true; end; end; end; end; if \
     Found then begin Pos := DayOf(No); Fill(Row, Pos); end; Add(((((('F(' + Which) + ')=') + YesNo(Found)) + \
     ':') + Format(DayNo(Pos)))); exit(Found); end",
    "\"«W»\".YesNo: begin if Value then begin exit('Y'); end; exit('N'); end",
];

/// The part's table, testpage/PnF06FindListMoves.al table 89310 "LT SF Day Row".
const ROW_TABLE: &[&str] = &[
    "TableType = Temporary",
    "field 1 \"Day\": Date",
    "field 2 \"Day No.\": Integer",
    "key \"Day\" {Clustered=true}",
];

/// The host's table, table 89311 "LT SF Day Host".
const HOST_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Code\": Code[10]",
    "key \"Code\" {Clustered=true}",
];
