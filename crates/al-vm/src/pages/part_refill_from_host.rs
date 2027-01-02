//! A ListPart's `CurrPage.Update(false)` that the OnValidate of its host's page-variable control asked for: the part reads its
//! rows again after the OnValidate (al-runner issue 10401: Base Application's page 99000887 "Work Center Load", whose View by
//! control calls `SetLines` of its lines part, page 99000888, which empties the part's temporary table, takes the new period
//! type and calls `CurrPage.Update(false)`; the part serves its rows from the Date table in OnFindRecord and OnNextRecord).
//! The runner left the asked refresh unrun, so the part kept the rows of the old period type.
//!
//! Measured by corpus PR 2007 (pages/parts/PartRefillFromHostVariable.al, codeunit 69434 "PAG RH Refill Tests",
//! on BC 27.5, 28.5 and 29.0): after the OnValidate the part reads the row it stands on (`R30`), asks OnFindRecord(`=>`),
//! then reads its window from that row exactly as its open read does after its own Find: on down to 20 rows, the first row
//! again, back up with OnNextRecord(-1) to 20 rows before it, and nothing more without OnAfterGetCurrRecord
//! (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `U(V/10):10;R30;F(=>)=Y:31;R31;N(1)=1:41;...;R31;N(-1)=-1:21;...;N(-1)=0:1;`,
//! `RunModal_LengthTwoOnDayHundredOfTwoHundred_FullWindows` 20 rows each way). So the refill runs the open read
//! (`rows.rs` `populate_window`) after its `=>`; that read lets a part's short window with rows before it through while
//! `HostRefill::Reading` (`read_rows_before_the_first`).
//!
//! Served for the measured shapes, pinned by corpus:"PAG RH Refill Tests" (:406 onwards)
//! (`refill_parts_after_host_validate`): a top-level ListPlus or Card host on a stored row, on a route of the cells
//! (OpenEdit, OpenView, `TestPage.Trap` with `Page.Run(Id, Rec)`, `Page.RunModal` with and without a record); a control
//! bound to a page variable whose OnValidate asked one part's `Update` (one `Update(false)` or `Update(true)`, or two
//! `Update(false)`) and no refresh of the host; an unlinked ListPart over a temporary table, not editable, without
//! insert or delete, with OnFindRecord, OnNextRecord and OnAfterGetRecord and without OnAfterGetCurrRecord, no
//! extension or subscriber; the test's calls since the host opened only value reads and SetValue of the host's controls
//! and value reads and Next of the part. The host's OnAfterGetCurrRecord, close triggers, a second part and an
//! extension's validate triggers of the control are measured. Every other shape keeps main's path: the part is not read
//! again. After a refill the test's calls run as they do after the open read (the cells read nothing at value reads and
//! writes of the host and at Next, Previous, First and Last of the part); the host's Next whose OnAfterGetRecord asks
//! the part's Update refills it again (`refill_part_after_host_next`), and the host's close reads the row the part
//! stands on (`read_refilled_parts_on_close`). After the second read at the open (`part_refill_at_open.rs`), on the cells
//! whose host's moves were measured (probe PRs 2118 and 2768), the host's moves refill the part from the host's OnAfterGetRecord,
//! before the move reads its parts, as the read's asks and its write to the part's rows decide (probe PRs 2126 and 2146;
//! `refill_part_after_host_read`).
//!
//! A part whose one page extension adds OnAfterGetRecord (and field controls over its own variables) refills the same way, its
//! extension's trigger running after each read of the part (corpus PR 2038, merged as effc1f4, testpage/PnF06FindListMoves.al
//! :3407 `WD_DayReadHost_RunModal_Refill_ThenTwentyOnePrevious_Ok` `...R30;XR;F(=>)=Y:30;R30;XR;N(1)=1:31;R31;XR;...`), under
//! assumption `part-refill-with-extension-reads` until both probes are pinned. Measured only on a ListPlus host with one
//! `Update(false)`, opened by OpenEdit, trapped at `Page.Run(Id, Rec)` or run by `Page.RunModal(Id, Rec)` (probe PR 2064 for the
//! moves and the close after it, an added field control, the host's Next, and a `=>` that finds nothing with a `=><` that
//! finds a row; probe PR 2117 for that find on the Trap route, `=>` and `=><` that both find nothing, both at the host's Next,
//! and an OnAfterGetRecord of the extension that changes the shared Rec or writes a stored row). The extension may set no page
//! property and modify no control (`ir::Control::ext_modifies`), and adds only fields as the cells' (`extension_reads_only`).
//! Its trigger's body is not read: its commits and caught errors run as anywhere, a call BC's client answers runs only where
//! probe PR 2155 measures its kind, an AL error of the measured kinds closes the host as BC does (at any read of the refill,
//! at the host's Next and at the close read, however the host closes; after a modal handler's error the close read still runs
//! and its error is dropped), and any other call or error refuses
//! (`extension_reads_watched`, `watched_calls.rs`). At
//! the host's Next only the host's own OnAfterGetRecord
//! asking exactly one `Update(false)` of the part refills it (the asks are counted by `note_part_update_after_refill`).
//!
//! Entry points: `note_part_update_in_host_validate` and `note_part_update_after_refill` (by `pageops.rs`
//! `ask_update_refresh`), `part_updates_in_validate`
//! and `refill_parts_after_host_validate` (by `controls.rs` `refresh_after_validate`), `refill_part_after_host_next` (by
//! `parts.rs` `refresh_parts_asked_by_host`), `refill_part_after_host_read` (by `pages.rs` `page_trigger`),
//! `end_host_move_refills` (by `pageops.rs` `page_method`), `read_refilled_parts_on_close` (by `open/close.rs` `close_with`),
//! `read_refilled_parts_after_handler_error` (by `modal_handler_error.rs` `close_modal_after_handler_error`),
//! `refuse_action_after_extension_refill` (by `actions.rs` `action_invoke`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::BuiltinId;
use al_builtins::native::{RaisedBy, RelationShape};
use al_builtins::page_op::PageMethod;

const EXTENSION_READS: Assumption = Assumption::PartRefillWithExtensionReads;

/// The part shapes a refill serves (`refill_part_shape`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum RefillPart {
    /// No page extension: corpus PR 2007's part.
    Plain,
    /// One page extension that adds OnAfterGetRecord and field controls over its own variables, nothing else
    /// (`extension_reads_only`).
    ExtensionReads,
}

/// Where a part stands with a refill asked by its host's control.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum HostRefill {
    #[default]
    None,
    /// The part reads its window for the refill now.
    Reading,
    /// The part was refilled (`refill_part`, or `reread_rebuilt_part` after a control's OnValidate): its host's close reads the row it stands on (`read_refilled_parts_on_close`)
    /// after the calls of the test the refill's cells measured. Then the part's `CurrPage.Update` asks since, in the test's
    /// call on the host that runs.
    Done(RefillFrom, AsksInHostCall),
}

/// The `CurrPage.Update` asks of a refilled part during one test call on its host (`note_part_update_after_refill`): the host's
/// Next refills a part with an extension's OnAfterGetRecord again only when the host's own OnAfterGetRecord asked exactly one
/// `Update(false)` in that Next and nothing else asked (`refill_part_after_host_next`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct AsksInHostCall {
    /// The number of the host's test calls when the asks were made (its `tree_calls.len()`, the running call last).
    call: usize,
    /// Asked while the host's own OnAfterGetRecord was the page trigger running innermost.
    falses: u8,
    trues: u8,
    /// Asked anywhere else: another trigger of the host (OnAfterGetCurrRecord), a subscriber, a trigger of the part.
    others: u8,
}

/// Whether an AL error `e` that the part's triggers raised at `at` is served as the cells measure it (`error_out_of_reads`):
/// its code and the builtin call that raised it (`AlError::raised_by`) are a pair the cells raise there, on the state they run. In which trigger of
/// the part, and how deep in the code it calls, does not decide BC's answer.
///
/// - At the refill and at the host's Next: `Error` (`Dialog`), a `TestField` and a `FieldError` (`NCLCSRTS:TableErrorStr`)
///   close the host alike at every read position and in every trigger of the part (probe PR 2155
///   `WD_DayEffectHost_*_{Error,TestField,FieldError}Once_*`, `..._{Error,TestField,FieldError}At{FoundRow,MiddleRow,
///   LastForwardRow,FirstBackRow,PartFind,PartNext}_AtRefill_*`, `..._{TestField,FieldError}Once_AtHostNext_*`; probe PR 2185
///   `..._{TestField,FieldError}At{LastBackRow,PartRead}_AtRefill_*`). A failed `Get` does not: BC leaves the host open and
///   the part shows no row (2155 `..._FailedGetOnce_AtRefill_*` `|U(R):10;R30;`). That is not served: main's path raises
///   nothing there, which is no closer to BC, and serving it needs a rule for the part's rows after it that no cell measures.
///   So `DB:` codes refuse at these reads.
/// - At the close read and after either exit of a modal handler, the error is served by its code. Each of the six codes is
///   measured at every close kind: Close, OK and Cancel of OpenEdit and Trap, and the modal handler's OK, Close, return, Cancel
///   and own error (2155 and 2185 `..._{Error,TestField,FieldError,FailedGet}Once_AtClose_*`; 2185
///   `..._Failed{FindFirst,Relation}Once_AtClose_By{OK,Cancel,Close,Return}` and the round-6 `..._Failed{FindFirst,Relation}
///   Once_AtClose_*`), and each gives the same answer from the extension's trigger and the part's own OnAfterGetRecord
///   (2185 `..._{TestField,FieldError,FailedGet,Error}AtPartRead_AtClose_*`). Each call measured gives its code's answer:
///   `DB:RecordNotFound` from `Get`, `Modify`, `Delete`, `Rename`, `GetBySystemId`, `ChangeCompany`, `Database.CopyCompany`,
///   `IsolatedStorage.Delete`, `IsolatedStorage.Get`, and the `Validate` of a relation to the Field table and of one whose
///   where() names the whole key; `DB:NothingInsideFilter` from `FindFirst`, `FindLast`, `FindSet`, `Find('-')` and
///   `Find('+')`; `DB:PrimRecordNotFound` from the `Validate` of a plain relation (2155 `..._Failed*Once_AtClose_*`; 2185
///   `..._FailedIsolatedStorageGetOnce_AtClose_*`, `..._Failed*Once_AtClose_ByCancel`,
///   `..._Failed{FindLast,FindSet,FindMinus,FindPlus}Once_AtClose_*`).
///
/// The cells' record methods run on a record of a stored table in the session's company, and their relations are one arm
/// without a condition: to a one-field key (`DB:PrimRecordNotFound`), to the Field table by one const() and by one const() on a
/// one-field key (`DB:RecordNotFound`) (`AlError::raised_by`, the probe file's table 73870 "LT PnF FL Row").
///
/// Any other pair or state refuses, also a measured code from a call no cell raises it from (review round 9 of al-runner PR
/// 10521): a `Find('=')` of a blank key on an empty table (`DB:RecordNotFound` from `Find`), a `RecordRef` find, the `Validate`
/// of a relation to a field outside the key (`DB:NothingInsideFilter`) or of a conditional relation, a failed `Get` of a
/// temporary record or of one in another company, an error AL code raised other than by a builtin call.
fn measured_error(e: &al_builtins::native::AlError, at: ReadsAt) -> bool {
    let RaisedBy {
        call: Some(call),
        record,
        relation,
        // Not read: the gate answers an error that left an error-collection scope as before the report column PR.
        collection: _,
        handler: _,
        // Not read: `call` names the builtin.
        interface_use: _,
        // Not read: a dialog's error is not one the cells raise.
        query_message: _,
        // Not read: `StartSession` is not a call the cells raise from.
        chain_end: _,
    } = e.raised_by
    else {
        return false;
    };
    // The cells' record methods run on a record of a stored table in the session's company.
    let on_record = call.name().starts_with("Record.");
    let record_measured = match record {
        Some(r) => on_record && !r.temporary && !r.other_company,
        None => !on_record,
    };
    let relation_measured = match (e.code.as_str(), relation) {
        (_, None) => call != BuiltinId::must("Record.Validate#1"),
        ("DB:PrimRecordNotFound", Some(RelationShape::ToOneFieldKey)) => true,
        ("DB:RecordNotFound", Some(RelationShape::ToFieldTableByOneConst | RelationShape::ByOneConstOnOneFieldKey)) => {
            true
        }
        _ => false,
    };
    let close = matches!(at, ReadsAt::CloseRead | ReadsAt::AfterHandlerError);
    record_measured
        && relation_measured
        && MEASURED_ERRORS
            .iter()
            .any(|&(code, calls, at_refill)| e.code == code && (close || at_refill) && calls.contains(&call))
}

/// The pairs `measured_error` serves: a code, the builtin calls the cells raise it from, and whether it is served at the refill
/// and the host's Next too (else at the close reads only).
const MEASURED_ERRORS: &[(&str, &[BuiltinId], bool)] = &[
    ("Dialog", &[BuiltinId::must("Dialog.Error#2")], true),
    ("TestField", &[BuiltinId::must("Record.TestField#1")], true),
    (
        "NCLCSRTS:TableErrorStr",
        &[BuiltinId::must("Record.FieldErrorComputed#1")],
        true,
    ),
    (
        "DB:RecordNotFound",
        &[
            BuiltinId::must("Record.Get#1"),
            BuiltinId::must("Record.Modify#1"),
            BuiltinId::must("Record.Delete#1"),
            BuiltinId::must("Record.Rename#1"),
            BuiltinId::must("Record.GetBySystemId#1"),
            BuiltinId::must("Record.ChangeCompany#1"),
            BuiltinId::must("Record.Validate#1"),
            BuiltinId::must("Database.CopyCompany#1"),
            BuiltinId::must("IsolatedStorage.Delete#1"),
            BuiltinId::must("IsolatedStorage.Get#4"),
        ],
        false,
    ),
    (
        "DB:NothingInsideFilter",
        &[
            BuiltinId::must("Record.FindFirst#1"),
            BuiltinId::must("Record.FindLast#1"),
            BuiltinId::must("Record.FindSet#1"),
            // `Find('-')` and `Find('+')`: a `Find` raises this code for no other search (`records/op_inner.rs`).
            BuiltinId::must("Record.Find#1"),
        ],
        false,
    ),
    ("DB:PrimRecordNotFound", &[BuiltinId::must("Record.Validate#1")], false),
];

/// Where a part with an extension's OnAfterGetRecord reads again (`extension_reads_watched`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum ReadsAt {
    /// The refill after the host control's OnValidate (the SetValue).
    SetValue,
    /// The refill at the host's Next.
    HostNext,
    /// The read of the row it stands on when the host closes (`read_refilled_parts_on_close`).
    CloseRead,
    /// The same read when a ModalPageHandler raised an error and left the host open
    /// (`read_refilled_parts_after_handler_error`).
    AfterHandlerError,
}

/// The test's calls on a host and its parts, as the close read after an open of `RefillFrom::OpenClose` goes by them
/// (`note_close_call`).
#[derive(Default, Clone, Copy, PartialEq, Eq)]
pub struct CloseCalls {
    /// The host's OK was invoked or its Close made: the close reads.
    pub ok: bool,
    /// The host's `OK()` was called: the `Invoke` after it makes `ok`.
    pub ok_called: bool,
    /// A call no cell made, one that answered No or raised, or a write since the open: the close reads nothing, as on main.
    pub unmeasured: bool,
    /// The write marks when the open armed the close read: a write before the first call differs from the first, a write of
    /// a temporary `SQLTimestamp` record at any time from the second.
    pub opened_at: Option<((i64, u64), u64)>,
}

impl CloseCalls {
    fn reads(self) -> bool {
        self.ok && !self.unmeasured
    }
}

/// What asked the refill that left a part `HostRefill::Done`: the cells of each measured other calls after it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RefillFrom {
    /// The OnValidate of a host control, or the host's Next after it (this module).
    Validate,
    /// The host's OnAfterGetRecord at its open (`part_refill_at_open.rs`), on a cell whose host's moves after it no cell
    /// measured.
    Open,
    /// The same on a `=>` cell (`OpenRead::ForwardSecond`): its host's moves, OK and typed value after it were measured
    /// on the host's one row (probe PR 2768).
    OpenForward,
    /// The same on a cell that measured only the part's moves and the host's OK after it (`OpenRead::ForwardPartMoves`).
    OpenPartMoves,
    /// `OpenForward`, served by the host's read of the move running now, as `HostMoveRunning` is for `OpenHostMoves`.
    ForwardMoveRunning,
    /// The same on the cell whose host's moves after it were measured (`part_open_pins.rs` `OpenRead::SecondHostMoves`).
    OpenHostMoves,
    /// The open of a `Close_*` cell (`part_open_pins.rs` `OpenRead::{ReadsOnce, SecondOnly}`): the close reads the row
    /// it stands on after the part's moves (`note_close_call`).
    OpenClose,
    /// `OpenClose`, served by the host's read of the host Next or First running now, as `HostMoveRunning` is for
    /// `OpenHostMoves` (corpus PR 3228 `Close_Long_OpenEdit_HostNext_CloseReadsDay100`).
    OpenCloseMoveRunning,
    /// `OpenHostMoves`, served by the host's read of the move running now (`refill_part_after_host_read`): refilled, or left
    /// as it stood where its major reads nothing of it. The move's own reads of its parts leave the part alone (`parts.rs`
    /// `sync_parts_with`), and its end makes it `OpenHostMoves` again (`end_host_move_refills`).
    HostMoveRunning,
    /// The open of a part on the row its OnOpenPage left Rec on, and its second read there (`open/part_rec_row.rs`
    /// `open_part_on_moved_rec`, `part_refill_at_open.rs` `reread_moved_rec_part`).
    MovedRec,
    /// `MovedRec`, served by the host's read of the move running now (`part_refill_at_open.rs`
    /// `moved_rec_part_after_host_read`): read again, or left as it stood. As `HostMoveRunning`, the move's own reads
    /// of its parts leave it alone and its end makes it `MovedRec` again.
    MovedRecHostMove,
}

/// What a host's OnAfterGetRecord did to the rows of a part's temporary table (`part_rows_since`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum PartRows {
    /// Nothing was written to it.
    Kept,
    /// It holds no row now (the cells' procedure: `Rec.DeleteAll()`).
    Emptied,
    /// Any other write, or rows the store does not measure.
    Written,
}

impl RefillFrom {
    /// The refill is the open or a read of a part on the row its OnOpenPage left Rec on, not one the host asked.
    fn moved_rec(self) -> bool {
        matches!(self, RefillFrom::MovedRec | RefillFrom::MovedRecHostMove)
    }

    /// What a part a host move serves is left as while that move runs (`refill_part_after_host_read`); `None` for a refill
    /// no host move serves.
    fn in_running_move(self) -> Option<RefillFrom> {
        match self {
            RefillFrom::OpenHostMoves | RefillFrom::HostMoveRunning => Some(RefillFrom::HostMoveRunning),
            RefillFrom::OpenForward | RefillFrom::ForwardMoveRunning => Some(RefillFrom::ForwardMoveRunning),
            RefillFrom::OpenClose | RefillFrom::OpenCloseMoveRunning => Some(RefillFrom::OpenCloseMoveRunning),
            _ => None,
        }
    }
}

impl HostRefill {
    /// The host's read of the move running now served the part (`RefillFrom::HostMoveRunning`).
    pub(super) fn refilled_in_running_move(self) -> bool {
        matches!(
            self,
            HostRefill::Done(
                RefillFrom::HostMoveRunning
                    | RefillFrom::ForwardMoveRunning
                    | RefillFrom::MovedRecHostMove
                    | RefillFrom::OpenCloseMoveRunning,
                _
            )
        )
    }
}

impl Session {
    /// Part `st` asked for `CurrPage.Update(save)`: inside a control's OnValidate of its top-level host, the host's running
    /// OnValidate notes it.
    pub(super) fn note_part_update_in_host_validate(st: &St, save: bool) {
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, i)| h.upgrade().map(|h| (h, *i)))
        else {
            return;
        };
        let mut h = host.borrow_mut();
        if h.host.is_none()
            && let Some(running) = h.control_onvalidate.as_mut()
        {
            running.part_updates.push((idx, save));
        }
    }

    /// Part `st`, refilled by its host before, asked for `CurrPage.Update(save)` while a test call on the host runs: the refill
    /// counts the ask against that call, apart by whether the host's own OnAfterGetRecord is the page trigger running innermost
    /// (the cells' `SetLength('G', Length)` there; a page extension of the host runs its OnAfterGetRecord inside the same trigger,
    /// `refill_part_after_host_next` leaves such a host to main's path). An ask outside a call on the host is not counted.
    pub(super) fn note_part_update_after_refill(&self, st: &St, save: bool) {
        if !matches!(st.borrow().host_refill, HostRefill::Done(..)) || Self::running_host_call(st).is_none() {
            return;
        }
        let (host, _) = Self::tree_root(st);
        let call = host.borrow().tree_calls.len();
        let in_host_read = self
            .pages
            .trigger_kinds
            .last()
            .is_some_and(|t| t.kind == TriggerKind::AfterGetRecord && std::ptr::eq(t.page, Rc::as_ptr(&host)));
        let mut s = st.borrow_mut();
        if let HostRefill::Done(_, asks) = &mut s.host_refill {
            if asks.call != call {
                *asks = AsksInHostCall {
                    call,
                    ..AsksInHostCall::default()
                };
            }
            let count = match (in_host_read, save) {
                (false, _) => &mut asks.others,
                (true, true) => &mut asks.trues,
                (true, false) => &mut asks.falses,
            };
            *count = count.saturating_add(1);
        }
    }

    /// The parts' `CurrPage.Update` calls of the control OnValidate of `st` that just returned without an error.
    pub(super) fn part_updates_in_validate(st: &St) -> Vec<(usize, bool)> {
        let s = st.borrow();
        let ran = s.filters_before_validate.as_ref().and_then(|v| v.ran.as_ref());
        ran.map(|r| r.part_updates.clone()).unwrap_or_default()
    }

    /// After the OnValidate of control `idx` of `host` returned, which asked `part_updates`: the one part that asked reads its
    /// rows again when its shape, its asks and the host are measured (see the module); `host_refreshed`: the OnValidate asked
    /// for the host's own refresh or saved it. Any other part, host, route or ask keeps main's path: the part is not read again.
    pub(super) fn refill_parts_after_host_validate(
        &mut self,
        host: &St,
        idx: usize,
        part_updates: &[(usize, bool)],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        let Some(&(part_idx, _)) = part_updates.first() else {
            return Ok(());
        };
        // One part asked: a second part that asked nothing is not read again (`RunModal_TwoPartHost_LengthTen_OtherPartNotRead`);
        // when two parts ask, the order of their reads is not measured.
        let asks: Vec<bool> = part_updates.iter().map(|(_, save)| *save).collect();
        if host_refreshed || part_updates.iter().any(|(p, _)| *p != part_idx) || !Self::asks_measured(&asks) {
            return Ok(());
        }
        let Some(part) = host
            .borrow()
            .parts
            .iter()
            .find(|(i, _)| *i == part_idx)
            .map(|(_, c)| c.clone())
        else {
            return Ok(());
        };
        // A part with an extension's OnAfterGetRecord is measured with one Update(false) only.
        let Some(shape) = self.refill_part_shape(host, part_idx, &part) else {
            return Ok(());
        };
        let served = self.refill_host_measured(host, idx, part_idx)
            && match shape {
                RefillPart::Plain => true,
                RefillPart::ExtensionReads => asks == [false] && self.extension_reads_host_route(host),
            };
        if served {
            self.refill_shaped_part(&part, shape, ReadsAt::SetValue)?;
        }
        Ok(())
    }

    /// The part's `CurrPage.Update` calls the cells make, in order: one `Update(false)`, one `Update(true)`, which refills as
    /// `Update(false)`, and two `Update(false)`, which refill once (`RunModal_UpdateTrue_RefillsAsUpdateFalse`,
    /// `RunModal_TwoUpdates_RefillsOnce` and their OpenEdit cells: `U(S/10):10;R30;F(=>)=Y:31;...`). Three or more, or saves
    /// mixed with refreshes, are not measured.
    fn asks_measured(asks: &[bool]) -> bool {
        matches!(asks, [_] | [false, false])
    }

    /// The part's shape: an unlinked ListPart over a temporary table that shows no new line, with OnFindRecord, OnNextRecord
    /// and OnAfterGetRecord and without OnAfterGetCurrRecord, no subscriber, open on a stored row it holds no edit of
    /// (`PAG RH Period Part`, page 69431; Base Application's "Work Center Load Lines"), with no page extension
    /// (`RefillPart::Plain`) or one that only reads (`RefillPart::ExtensionReads`).
    fn refill_part_shape(&self, host: &St, part_idx: usize, part: &St) -> Option<RefillPart> {
        let engine = self.engine();
        let linked = page_of(&engine, host).controls[part_idx]
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty() || l.provider.is_some());
        let object = part.borrow().object as usize;
        let page = page_of(&engine, part);
        let list_part = engine.object_facts[object]
            .page_type
            .as_ref()
            .is_some_and(|t| t.lower() == "listpart");
        let extensions = match page.extensions.as_slice() {
            [] if page.ext_triggers.is_empty() => Some(RefillPart::Plain),
            [ext]
                if Self::extension_reads_only(&engine.program, page, *ext)
                    && !engine.events.any_subscriber_of(*ext) =>
            {
                Some(RefillPart::ExtensionReads)
            }
            _ => None,
        };
        let code = !engine.events.any_subscriber_of(object);
        let triggers = ["onfindrecord", "onnextrecord", "onaftergetrecord"]
            .iter()
            .all(|t| self.declares(part, t))
            && !self.declares(part, "onaftergetcurrrecord");
        let declared = |name: &str, value: &str| {
            let mut found = engine.program.objects[object]
                .properties
                .iter()
                .filter(|(k, _)| k.eq_ignore_ascii_case(name));
            matches!((found.next(), found.next()), (Some((_, v)), None) if v.trim().eq_ignore_ascii_case(value))
        };
        let properties = declared("sourcetabletemporary", "true")
            && ["editable", "insertallowed", "deleteallowed"]
                .iter()
                .all(|p| declared(p, "false"));
        let p = part.borrow();
        let measured = !linked
            && list_part
            && code
            && triggers
            && properties
            && p.open
            && p.cursor == Cursor::Row
            && !p.draft
            && !p.dirty;
        extensions.filter(|_| measured)
    }

    /// Page extension `ext` of the part `page` has the measured shape: it sets no page property, its one page trigger is
    /// OnAfterGetRecord, the controls it adds are fields as the cells' (`measured_extension_field`), and no `modify` block of
    /// any extension names a control of the part, whatever it sets (corpus PR 2038 page extension 89335 "TP FL Wide Day Read
    /// Part Ext", OnAfterGetRecord alone; probe PR 2064 page extension 89348 "TP FL Wide Day Field Part Ext", which adds a
    /// field its OnAfterGetRecord fills). The trigger's body is not read here: what it may do while the part refills is watched
    /// as it runs (`extension_reads_watched`). The measured effects are logging, filling its own field, and (probe PR 2117 page
    /// extension 89358 "TP FL Wide Day Effect Part Ext") changing the shared Rec or writing a stored row.
    fn extension_reads_only(program: &ir::Program, page: &ir::Page, ext: usize) -> bool {
        let trigger = matches!(page.ext_triggers.as_slice(), [(name, e, _)] if name == "onaftergetrecord" && *e == ext);
        let controls = page.controls.iter().all(|c| {
            let modifies = !c.ext_modifies.is_empty();
            let added = match c.owner {
                Some(o) if o == ext => Self::measured_extension_field(program, ext, c),
                Some(_) => false,
                None => true,
            };
            !modifies && added
        });
        program.objects[ext].properties.is_empty() && trigger && controls
    }

    /// Control `c` that page extension `ext` adds is the field the cells add (probe PR 2064 page extension 89348
    /// `field(ExtDay; ExtDay) { ApplicationArea = All; Caption = 'Ext Day'; }` over `ExtDay: Decimal`): a field over a Decimal
    /// variable of the extension, without triggers, whose properties are ApplicationArea `All` and a literal Caption.
    fn measured_extension_field(program: &ir::Program, ext: usize, c: &ir::Control) -> bool {
        let decimal = match c.binding {
            ir::Binding::Var(slot) => program.objects[ext]
                .globals
                .get(slot)
                .is_some_and(|g| g.ty == al_builtins::value::RtType::Decimal),
            _ => false,
        };
        let mut names: Vec<&str> = c.props.iter().map(|(k, _)| k.as_str()).collect();
        names.sort_unstable();
        let literals = c.props.iter().all(|(k, v)| match v {
            ir::PropVal::Lit(v) => k != "applicationarea" || v.trim().eq_ignore_ascii_case("all"),
            _ => false,
        });
        c.kind == ir::ControlKind::Field
            && decimal
            && c.triggers.is_empty()
            && names == ["applicationarea", "caption"]
            && literals
    }

    /// The host routes the refill of a part with an extension's OnAfterGetRecord is measured on: a ListPlus host, still as it
    /// opened, by the test's OpenEdit, trapped at `Page.Run(Id, Rec)` or run by `Page.RunModal(Id, Rec)` (probe PR 2064
    /// `WD_DayReadHost_OpenEdit_Refill_NoMove_Close`, corpus PR 2038 `WD_DayReadHost_Trap_Refill_ThenTwentyOnePrevious_Close`,
    /// `WD_DayReadHost_RunModal_Refill_ThenTwentyOnePrevious_Ok`). OpenView, `Page.RunModal(Id)` and a Card host are not.
    fn extension_reads_host_route(&self, host: &St) -> bool {
        let h = host.borrow();
        self.engine().object_facts[h.object as usize].page_type == Some(ir::PageType::ListPlus)
            && h.still_as_opened()
            && (h.test_open_edit() || h.trapped_static_run_with_record() || h.static_run_modal_with_record())
    }

    /// The host side of the measured shape: a top-level ListPlus or Card page on a stored row it holds no edit of, opened on a
    /// route of the cells (`opened_by_a_validate_cell_route`: OpenEdit, OpenView, `TestPage.Trap` with `Page.Run(Id, Rec)`,
    /// `Page.RunModal` with and without a record), control `idx` bound to a page variable; the test's calls since the open are
    /// value reads and SetValue of the host's controls, value reads and Next of part `part_idx`, the running SetValue last
    /// (`..._HostReadBeforeSet_SameRefill`, `..._HostWriteBeforeSet_SameRefill`, `..._PartNextBeforeSet_RefillReadsTheRowItStandsOn`).
    /// The host's OnAfterGetCurrRecord, OnQueryClosePage and OnClosePage, a second part and a page extension's OnBeforeValidate
    /// and OnAfterValidate of the control are measured (`..._CurrHost_LengthTen_HostCurrRecordNotAsked`, `_CloseHost_`,
    /// `_TwoPartHost_`, `_ExtHost_LengthTen_RefillAfterOnAfterValidate`).
    fn refill_host_measured(&self, host: &St, idx: usize, part_idx: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let page_type = matches!(
            engine.object_facts[object].page_type,
            Some(ir::PageType::ListPlus | ir::PageType::Card)
        );
        let variable = matches!(page_of(&engine, host).controls[idx].binding, ir::Binding::Var(_));
        let h = host.borrow();
        // The test's own writes between the calls (`tree_calls_unknown`) are no fact here: the refill asks the part's triggers
        // again, and the probe's handlers take their log between the calls.
        let calls = super::pinned_shape::tree_calls_all_kept(&h)
            && h.tree_calls.iter().all(|c| match (c.part, c.call) {
                (None, TestCall::Write(_) | TestCall::Read) => true,
                (None, TestCall::Other(m)) => Self::field_read(m),
                (Some(p), TestCall::Read | TestCall::Page(PageMethod::Next)) => p == part_idx,
                (Some(p), TestCall::Other(m)) => p == part_idx && Self::field_read(m),
                _ => false,
            })
            && h.tree_calls.last().is_some_and(|c| c.part.is_none());
        page_type
            && variable
            && h.opened_by_a_validate_cell_route()
            && calls
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.dirty
    }

    /// The host moved by Next and its OnAfterGetRecord asked for the Update of part `part`, which a host control's OnValidate
    /// refilled before: the part reads its rows again as after that OnValidate (`OpenEdit_HostNextAfterSet_HostReadRefillsThePart`
    /// `hostnext` `Yes|31|U(G/10):1;R31;F(=>)=Y:31;R31;N(1)=1:41;...`), not as its open read (main's path, `parts.rs`
    /// `refresh_parts_asked_by_host`). Measured on a ListPlus host the test opened with OpenEdit or ran by `Page.RunModal(Id, Rec)`
    /// (`RunModal_HostNextAfterSet_HostReadRefillsThePart`, the same reads); `true` when it read. A part with an extension's
    /// OnAfterGetRecord reads the same way, the extension's trigger after each read (probe PR 2064
    /// `WD_DayReadHost_OpenEdit_Refill_ThenHostNext_Close` and `WD_DayReadHost_RunModal_Refill_ThenHostNext_Ok`; probe PR 2117
    /// `..._ThenHostNext_FindForwardFindsNothing_*` and `..._ThenHostNext_NoFindFinds_*`) when the host's own OnAfterGetRecord
    /// asked exactly one `Update(false)` of the part in this Next and nothing else asked, as in the cells. Every other host move
    /// keeps main's path for both part shapes, and every other ask for the part with the extension.
    pub(super) fn refill_part_after_host_next(
        &mut self,
        host: &St,
        part_idx: usize,
        part: &St,
    ) -> Result<bool, Signal> {
        let measured = {
            let h = host.borrow();
            let object = h.object as usize;
            self.engine().object_facts[object].page_type == Some(ir::PageType::ListPlus)
                && h.still_as_opened()
                && (h.test_open_edit() || h.static_run_modal_with_record())
                && h.tree_calls
                    .last()
                    .is_some_and(|c| c.part.is_none() && c.call == TestCall::Page(PageMethod::Next))
        };
        // Outside the measured host Next, main's path answers for both part shapes (`sync_part` or the open read). After the
        // second read at the open, the host's read itself refills the part (`refill_part_after_host_read`).
        let Some(shape) = self.refill_part_shape(host, part_idx, part).filter(|_| measured) else {
            return Ok(false);
        };
        let asked = match shape {
            // Main's rule for the part of corpus PR 2007: any refresh waiting after a refill by a host control's OnValidate.
            RefillPart::Plain => matches!(part.borrow().host_refill, HostRefill::Done(RefillFrom::Validate, _)),
            // The host's own OnAfterGetRecord in this Next asked one `Update(false)` of the part (`SetLength('G', Length)` in
            // the cells, host 89336 with no OnAfterGetRecord of its extension) and nothing else asked; a refresh left waiting
            // from before the Next, `Update(true)`, a second ask or an ask of another trigger are not measured.
            RefillPart::ExtensionReads => {
                let one_false = AsksInHostCall {
                    call: host.borrow().tree_calls.len(),
                    falses: 1,
                    ..AsksInHostCall::default()
                };
                let host_extension_reads = page_of(&self.engine(), host)
                    .ext_triggers
                    .iter()
                    .any(|(name, _, _)| name == "onaftergetrecord");
                part.borrow().host_refill == HostRefill::Done(RefillFrom::Validate, one_false) && !host_extension_reads
            }
        };
        if !asked {
            return Ok(false);
        }
        self.refill_shaped_part(part, shape, ReadsAt::HostNext)?;
        Ok(true)
    }

    /// The host's OnAfterGetRecord, run by a move of the test after the second read at the open, asked the part's `Update`
    /// again: the part reads the row it stands on, asks OnFindRecord(`=>`) and reads its window as after the open, before
    /// anything else of the move (probe PR 2118 pages/parts/PartOpenReadsTwiceAfterCalls.al, the same on each supported
    /// major: `OpenEdit_HostNextTwice_ThenClose` `Next` `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;` and again to C,
    /// `OpenEdit_HostFirst_ThenClose`, `OpenEdit_HostLast_ThenClose`, `OpenEdit_HostGoToRecordSameRow_ThenClose`,
    /// `OpenEdit_HostNextThenGoToRecord_ThenClose` `GoToRecord(A)` the same once; a GoToRecord to the next row reads the host
    /// twice and the part after each, `OpenEdit_HostGoToRecordSecondRow_ThenClose`
    /// `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;U(G);R30;F(=>)=Y:30;W30;`, and so does GoToKey, `OpenEdit_HostGoToKey_ThenClose`; a
    /// GoToRecord to a row the table does not hold answers No after three, `OpenEdit_HostGoToRecordMissingRow_ThenClose`
    /// `No|A|30|` and the same three times; Previous, First and Last after a Next once each,
    /// `OpenEdit_HostNextThenPrevious_ThenClose`; Next on the last row answers No and reads nothing,
    /// `OpenEdit_HostNextOnLastRow_ThenClose` `No|A|30|`; probe PR 2050 `OpenEdit_TwoHostRows_HostNextRefillsThePart`).
    /// Only on the cells the moves were measured on and after the calls they made (`part_refill_at_open.rs`
    /// `after_open_calls_measured`); otherwise main's path runs, and a close that then finds the part as a refill left it
    /// refuses (`read_refilled_parts_on_close`).
    /// `before`: `host_read_part_marks` taken before the host's OnAfterGetRecord ran.
    pub(super) fn refill_part_after_host_read(&mut self, host: &St, before: &[(usize, u64)]) -> Result<(), Signal> {
        let parts = Self::parts_served_by_host_moves(host);
        let asked = host.borrow_mut().open_read_asks.take_from_host_move_read();
        let moving = host.borrow().calls_after_open.last_is_host_move();
        if moving {
            self.moved_rec_part_after_host_read(host, &asked)?;
        }
        if !moving {
            return Ok(());
        }
        for (idx, part, running) in &parts {
            if !Self::after_open_calls_measured(host, *running) {
                continue;
            }
            let asks: Vec<bool> = (asked.iter())
                .filter(|(p, _)| p == idx)
                .map(|(_, save)| *save)
                .collect();
            // The asks of the move's own read, on the part as the cells left it: one `Update(false)`
            // (`OpenEdit_HostNextTwice_ThenClose`); one, two or three `Update(false)` or `Update(true)`, with the
            // part's rows emptied or kept and the part on its open row or moved by its Next, refill once per host read
            // on each move the cells made (probe PR 2126 pages/parts/PartOpenReadsTwiceShapes.al
            // `OpenEdit_TwoHostRows_HostNextAsksUpdateTrue`, `..AsksTwoUpdates`, `..KeepsRows` `Next`
            // `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;`, `close` `R30;`; probe PR 2146
            // pages/parts/PartOpenReadsTwiceAfterCalls.al, the same on each supported major,
            // `OpenEdit_<move>_Asks<asks>_ThenClose` and their `_KeepsRows` and `OpenEdit_PartNextThen<move>_` cells:
            // `OpenEdit_HostGoToRecordSecondRow_AsksThreeUpdateTrue_ThenClose` `GoToRecord(B)`
            // `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;U(G);R30;F(=>)=Y:30;W30;`,
            // `OpenEdit_PartNextThenHostNext_AsksTwoUpdateTrue_KeepsRows_ThenClose` `Next`
            // `Yes|B|31|U(G);R31;F(=>)=Y:31;W31;`, `close` `R31;`). How many asks is no shape. Asks that mix
            // `Update(true)` and `Update(false)` were not measured (no cell's procedure makes them): main's path runs,
            // and the move's reads of its parts read the part as on main. With the rows kept the asks read as above on
            // every host move the cells made (probe PR 2158 `OpenEdit_<move>_Asks{UpdateTrue,TwoUpdates}_KeepsRows_ThenClose`,
            // the same on each supported major). With no ask, a read that kept the part's rows reads nothing of the part on
            // each supported major and on every move, and the move's reads of its parts leave it alone too (probe PR 2146
            // `OpenEdit_HostGoToRecordSecondRow_AsksNoUpdate_KeepsRows_ThenClose` `GoToRecord(B)` `Yes|B|30|U(G);U(G);`,
            // `close` `R30;`; probe PR 2158 `OpenEdit_<move>_AsksNoUpdate_KeepsRows_ThenClose`, `OpenEdit_HostGoToKey_..`
            // `GoToKey(B)` `Yes|B|30|U(G);U(G);`, `OpenEdit_HostGoToRecordSameRow_..` `GoToRecord(A)` `Yes|A|30|U(G);`,
            // `OpenEdit_HostPrevious_..` `No|A|30|`); one that emptied them refills it or reads nothing as the major
            // decides (`al_version::host_move_refills_emptied_part`, probe PR 2126 `..AsksNoUpdate`, probe PR 2146
            // `OpenEdit_<move>_AsksNoUpdate_ThenClose`). Any other write to the part's rows (no cell's procedure makes
            // one) was not measured either.
            let rows = self.part_rows_since(part, before.iter().find(|(i, _)| i == idx).map(|(_, mark)| *mark));
            let refills = match (&asks[..], rows) {
                (_, PartRows::Written) => None,
                // The `=>` cells measured their own procedure's read alone: one `Update(false)`, the rows emptied.
                ([false], PartRows::Emptied) if *running == RefillFrom::ForwardMoveRunning => Some(true),
                _ if *running == RefillFrom::ForwardMoveRunning => None,
                // The `Close_*` cells' host read asks one `Update(false)` (corpus PR 3228).
                ([false], _) if *running == RefillFrom::OpenCloseMoveRunning => Some(true),
                _ if *running == RefillFrom::OpenCloseMoveRunning => None,
                ([], PartRows::Kept) => Some(false),
                ([], PartRows::Emptied) => Some(self.emptied_part_refills()),
                ([save, ..], _) if asks.iter().all(|s| s == save) && part.borrow().refresh.asked() => Some(true),
                _ => None,
            };
            // The cells' part has no page extension: one with an extension's OnAfterGetRecord is not measured here.
            let plain = self.refill_part_shape(host, *idx, part) == Some(RefillPart::Plain);
            match refills {
                Some(true) if plain => {
                    if *running == RefillFrom::OpenCloseMoveRunning {
                        assume(Assumption::OpenEditPartSecondRead);
                    }
                    self.refill_part(part, *running)?;
                }
                Some(false) if plain => {
                    part.borrow_mut().host_refill = HostRefill::Done(*running, AsksInHostCall::default());
                }
                _ => host.borrow_mut().calls_after_open.mark_unmeasured(),
            }
        }
        Ok(())
    }

    /// Whether a host move refills its part when the host's read asked no `Update` of it and emptied its rows, on this target's
    /// major (`al_version::host_move_refills_emptied_part`); a major no run measured takes the nearest measured one's answer,
    /// as a flagged pass.
    fn emptied_part_refills(&self) -> bool {
        let target = self.engine.target.as_ref();
        let major = target.map_or(29, |t| t.bc.major);
        al_builtins::assumptions::inherited_in(target, al_version::host_move_refills_emptied_part(major))
    }

    /// The parts of top-level page `host` that its moves' reads serve (`refill_part_after_host_read`): refilled by the second
    /// read at the open, on a cell whose host moves were measured; with what each is left as while the move runs.
    fn parts_served_by_host_moves(host: &St) -> Vec<(usize, St, RefillFrom)> {
        let h = host.borrow();
        if h.host.is_some() {
            return Vec::new();
        }
        // A `Close_*` cell measured the host's Next and First; after its other moves the part keeps main's path.
        let next_or_first = matches!(
            h.probe_call,
            Some((false, TestCall::Page(PageMethod::Next | PageMethod::First)))
        );
        (h.parts.iter())
            .filter_map(|(idx, p)| {
                let HostRefill::Done(from, _) = p.borrow().host_refill else {
                    return None;
                };
                if from == RefillFrom::OpenClose && !next_or_first {
                    return None;
                }
                Some((*idx, p.clone(), from.in_running_move()?))
            })
            .collect()
    }

    /// Before the OnAfterGetRecord of `host` runs: the change counter of the store of each part its moves serve, for
    /// `part_rows_since`. Empty for any other page.
    pub(super) fn host_read_part_marks(&mut self, host: &St) -> Vec<(usize, u64)> {
        (Self::parts_served_by_host_moves(host).iter())
            .map(|(idx, part, _)| (*idx, self.store_changes(&self.page_rec(part))))
            .collect()
    }

    /// What the host's read did to the rows of `part`'s temporary table since `before` (its store's change counter then).
    fn part_rows_since(&mut self, part: &St, before: Option<u64>) -> PartRows {
        let rec = self.page_rec(part);
        let Some(before) = before else {
            return PartRows::Written;
        };
        if self.store_changes(&rec) == before {
            return PartRows::Kept;
        }
        let table = rec.borrow().table;
        match self.store_for(&rec) {
            Ok(store) if !store.has_rows(table) => PartRows::Emptied,
            _ => PartRows::Written,
        }
    }

    /// The move running on `host` read a part a second time on a `=>` cell and the host's view holds the cells' one row: a
    /// GoToRecord or GoToKey that answers No reads that row once, so the walk does not read it again to go back (probe
    /// PR 2790 `*_Host{GoToRecord,GoToKey}Missing_ReadsPartOnce`). A read that served no part keeps the walk back.
    pub(super) fn missed_move_read_its_one_row(&mut self, host: &St) -> Result<bool, Signal> {
        Ok(
            Self::forward_part_is(host, |from| from == RefillFrom::ForwardMoveRunning)
                && self.host_holds_one_row(host)?,
        )
    }

    /// A First, Last, GoToRecord or GoToKey of the test that answers No on a `=>` cell, other than the measured one (`missed_move_read_its_one_row`:
    /// not on the cells' one host row, or answered without a read of the part): refused when its read served the part,
    /// and otherwise the close after it is.
    pub(super) fn refuse_missed_forward_move(
        &mut self,
        host: &St,
        name: PageMethod,
        result: &Value,
    ) -> Result<(), Signal> {
        // First and Last answer No only on a host whose rows changed; `after_open_calls_measured` no longer counts
        // them, so this is where the close after one stays refused.
        let moved_no = matches!(
            name,
            PageMethod::First | PageMethod::Last | PageMethod::GoToRecord | PageMethod::GoToKey
        ) && matches!(result, Value::Boolean(false));
        let forward = |from| matches!(from, RefillFrom::OpenForward | RefillFrom::ForwardMoveRunning);
        if !moved_no || !Self::forward_part_is(host, forward) || self.missed_move_read_its_one_row(host)? {
            return Ok(());
        }
        if Self::forward_part_is(host, |from| from == RefillFrom::ForwardMoveRunning) {
            return unsupported(
                "a host move that answers No after the second read of a part at its host's open (not pinned)",
            );
        }
        host.borrow_mut().calls_after_open.mark_unmeasured();
        Ok(())
    }

    fn forward_part_is(host: &St, from: impl Fn(RefillFrom) -> bool) -> bool {
        (host.borrow().parts.iter()).any(|(_, p)| matches!(p.borrow().host_refill, HostRefill::Done(f, _) if from(f)))
    }

    fn host_holds_one_row(&mut self, host: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(host);
        Ok(self.stored_rows_passing(&rec, Vec::new())? == 1)
    }

    /// The test's move of `host` ended: a part its read refilled (`refill_part_after_host_read`) stands as after the open.
    pub(super) fn end_host_move_refills(host: &St) {
        for (_, part) in &host.borrow().parts {
            let mut p = part.borrow_mut();
            p.host_refill = match p.host_refill {
                HostRefill::Done(RefillFrom::HostMoveRunning, _) => {
                    HostRefill::Done(RefillFrom::OpenHostMoves, AsksInHostCall::default())
                }
                HostRefill::Done(RefillFrom::ForwardMoveRunning, _) => {
                    HostRefill::Done(RefillFrom::OpenForward, AsksInHostCall::default())
                }
                HostRefill::Done(RefillFrom::OpenCloseMoveRunning, _) => {
                    HostRefill::Done(RefillFrom::OpenClose, AsksInHostCall::default())
                }
                HostRefill::Done(RefillFrom::MovedRecHostMove, _) => {
                    HostRefill::Done(RefillFrom::MovedRec, AsksInHostCall::default())
                }
                other => other,
            };
            // A read the move asked and no refresh answered (a move that stayed) is no read of a later move.
            p.moved_reread_pending = false;
        }
    }

    /// Part `part` reads the row it stands on, asks OnFindRecord(`=>`) and reads its window from the row found as its open read
    /// does; when `=>` finds nothing it asks `=><` as its open read does and reads from there
    /// (`..._FindForwardFindsNothing_FindsAsTheOpenRead` `R30;F(=>)=N:30;F(=><)=Y:21;R21;N(1)=1:31;...`); when that finds
    /// nothing too, the part shows no row. `from`: what asked the refill.
    pub(super) fn refill_part(&mut self, part: &St, from: RefillFrom) -> Result<(), Signal> {
        part.borrow_mut().refresh.cancel();
        self.page_trigger(part, "onaftergetrecord", vec![])?;
        self.refill_part_from_find(part, from)
    }

    /// `refill_part` asked by a host control's OnValidate or by the host's Next after it (`RefillFrom::Validate`), on a part of
    /// shape `shape`, at `at`.
    /// A part with an extension's OnAfterGetRecord (`shape`) reads the same way, the extension's trigger after each read, also
    /// when `=>` finds nothing and `=><` finds a row (probe PR 2064 `WD_DayReadHost_RunModal_Refill_FindForwardFindsNothing_Ok`
    /// and `WD_DayReadHost_OpenEdit_Refill_FindForwardFindsNothing_Close`, probe PR 2117 `..._Trap_..._Close`) and when both
    /// find nothing (probe PR 2117 `..._NoFindFinds_*`).
    fn refill_shaped_part(&mut self, part: &St, shape: RefillPart, at: ReadsAt) -> Result<(), Signal> {
        match shape {
            RefillPart::Plain => self.refill_part(part, RefillFrom::Validate),
            RefillPart::ExtensionReads => {
                assume(EXTENSION_READS);
                self.extension_reads_watched(part, at, |s| s.refill_part(part, RefillFrom::Validate))
            }
        }
    }

    /// `refill_part` after its read of the row the part stands on: OnFindRecord(`=>`), and `=><` when that finds nothing,
    /// then the window from the row found.
    pub(super) fn refill_part_from_find(&mut self, part: &St, from: RefillFrom) -> Result<(), Signal> {
        part.borrow_mut().refresh.cancel();
        if !self.nav_find(part, "=>")? && !self.nav_find(part, "=><")? {
            // Neither finds a row: the part shows none, and its host's close reads nothing
            // (`RunModal_FindFindsNothing_PartShowsNoRow` `||U(V/10):10;R30;F(=>)=N:30;F(=><)=N:30;`, `after` empty), with the
            // extension's OnAfterGetRecord after the read of the row it stood on (probe PR 2117
            // `WD_DayReadHost_RunModal_Refill_NoFindFinds_Ok`, `_OpenEdit_..._Close`, `_Trap_..._Close`).
            let rec = self.page_rec(part);
            let fresh = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = fresh;
            let mut p = part.borrow_mut();
            p.cursor = Cursor::None;
            p.window.clear();
            p.window.from_start = false;
            p.stale = false;
            // Also after a refill before it: the host's Next (probe PR 2117
            // `WD_DayReadHost_OpenEdit_Refill_ThenHostNext_NoFindFinds_Close` `close` `XC;`), or the second read at the open
            // (`part_refill_at_open.rs`); the close reads nothing.
            p.host_refill = HostRefill::None;
            return Ok(());
        }
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.stale = false;
            p.landing_first = true;
            p.host_refill = HostRefill::Reading;
        }
        let r = self.populate_window(part);
        let mut p = part.borrow_mut();
        p.landing_first = false;
        p.window.from_start = true;
        // An error of the part's triggers ends the refill: no read after it counts as the refill's.
        p.host_refill = if r.is_ok() {
            HostRefill::Done(from, AsksInHostCall::default())
        } else {
            HostRefill::None
        };
        r
    }

    /// Runs `reads` of `part`, a part with an extension's OnAfterGetRecord, at `at`. Its triggers' commits and caught errors
    /// are served as anywhere: a Commit stores the row it wrote (probe PR 2155
    /// `WD_DayEffectHost_{OpenEdit,Trap,RunModal}_CommitOnce_At{Refill,Close}_*`), a caught error goes on (`..._CaughtErrorOnce_*`
    /// `R30;XT;XE;`), also after a modal handler's error (`..._{Commit,CaughtError}Once_AtClose_By{Cancel,HandlerError}`). A call
    /// BC's client answers is served where the cells measure its kind (`watched_calls.rs`
    /// `ClientCall::measured`); any other refuses, as where BC's client takes it during the part's refresh is not measured.
    /// An AL error of the measured kinds (`measured_error`) is served as the cells measure it, raised by any trigger of the part
    /// at any of its reads (`error_out_of_reads`); any other error refuses.
    fn extension_reads_watched(
        &mut self,
        part: &St,
        at: ReadsAt,
        reads: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        let (r, unmeasured) = self.watching_client_calls(part, reads);
        let did = match (r, unmeasured) {
            (r @ Err(Signal::Unsupported(_)), _) => return r,
            (_, Some(call)) => format!("made {call}"),
            (Err(Signal::Error(e)), None) if measured_error(&e, at) => {
                return self.error_out_of_reads(part, at, e);
            }
            (Err(Signal::Error(_)), None) => "raised an error".to_string(),
            (r, None) => return r,
        };
        unsupported(format!(
            "the triggers of a ListPart with a page extension's OnAfterGetRecord {did} while the part read its rows again after \
             its host asked CurrPage.Update (not served, al-runner issue 10515)"
        ))
    }

    /// The AL error `e` the triggers of `part` raised while it read at `at`, and the host it leaves closed. At the SetValue's
    /// refill the SetValue raises it as it is and BC's client closes the host: a read of the host and its Close raise `The
    /// TestPage is not open.` after it, also an OK in a modal handler (probe PR 2155
    /// `WD_DayEffectHost_{OpenEdit,Trap,RunModal}_ErrorOnce_AtRefill_*` `error=The TestPage is not open.|U(R):10;R30;`). So for
    /// an error at a later read of the refill and one of the part's own OnFindRecord, OnNextRecord or OnAfterGetRecord
    /// (`..._ErrorAt{FoundRow,MiddleRow,LastForwardRow,FirstBackRow,LastBackRow,PartFind,PartNext,PartRead}_AtRefill_*`), and at
    /// the host's Next (`..._ErrorOnce_AtHostNext_*`, the Next raises it). At the close read the close raises it wrapped in the
    /// close's error, and a second Close raises `The TestPage is not open.` (`..._ErrorOnce_AtClose_*` `One or more errors
    /// occurred while closing the page.\\WD effect error on day 30`, `afterClose`), whatever closes the host: Close, OK, the
    /// modal handler's Close or return (`..._ErrorOnce_AtClose_By*`; the host's own `CurrPage.Close()` action raises it as it is
    /// and leaves the host open, which is not served: the action refuses first, `refuse_action_after_extension_refill`). Cancel,
    /// which the host
    /// has no action for, raises its own error and leaves the error to the Close after it (`..._ByCancel`). After a modal
    /// handler's error RunModal raises the handler's error, not the read's: the read's error is dropped and the host closes as
    /// after the handler's error (`WD_DayEffectHost_RunModal_{TestField,FailedGet,FieldError}Once_AtClose_ByCancel`,
    /// `..._ErrorAtPartRead_AtClose_ByCancel`, `..._ErrorOnce_AtClose_ByHandlerError`, all `closeError` the handler's error).
    fn error_out_of_reads(
        &mut self,
        part: &St,
        at: ReadsAt,
        e: Box<al_builtins::native::AlError>,
    ) -> Result<(), Signal> {
        if at == ReadsAt::AfterHandlerError {
            return Ok(());
        }
        let host = part.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        if let Some(host) = host {
            self.mark_closed(&host);
        }
        Err(match at {
            ReadsAt::CloseRead => crate::pages::relation_lookup_close::closing_error(&e.message),
            ReadsAt::SetValue | ReadsAt::HostNext | ReadsAt::AfterHandlerError => Signal::Error(e),
        })
    }

    /// A test invokes an action of host `host` after a part with a page extension's OnAfterGetRecord refilled: BC's client
    /// reads no row of the host before the action there (probe PR 2155 `WD_DayEffectHost_*_ErrorOnce_AtClose_ByCloseAction`
    /// `R30;`, no `U(A):10;` of the host's OnAfterGetRecord), where a Card's client reads one (corpus PR 2168
    /// `Card_OpenEdit_InvokeLogOnly` `G;A;G;G;`, green on every BC major it ran). There an error of the close read comes out of
    /// the `CurrPage.Close()` action as it is and leaves the host open (`#close=WD effect error on day 30 #after=`). A ListPlus
    /// host with a plain ListPart reads its row before an action too, also after a SetValue that asked the part's Update
    /// (corpus PR 2168 `ListPlusWithPart_*`, `G;A;G;G;L;`, `G;U;A;X;B;G;U;`), so it is this refill's shape that skips the read;
    /// no cell measures an action there other than `CurrPage.Close()`, so every action refuses (`actions.rs` `action_invoke`).
    pub(super) fn refuse_action_after_extension_refill(&self, host: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let refilled = host.borrow().parts.iter().any(|(_, part)| {
            matches!(part.borrow().host_refill, HostRefill::Done(from, _) if !from.moved_rec())
                && !page_of(&engine, part).extensions.is_empty()
        });
        if refilled {
            return unsupported(
                "an action of a page whose ListPart with a page extension's OnAfterGetRecord it refilled after CurrPage.Update \
                 (BC reads no row of the page before the action there; not served, al-runner issue 10515)",
            );
        }
        Ok(())
    }

    /// Host `host` closes: a part it refilled reads the row it stands on when its OnAfterGetRecord ran for another row last
    /// (`agr_row`), as BC's client does at any close (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `after` `R31;`,
    /// `RunModal_LengthTenThenNext` `R41;`, `RunModal_LengthTenThenFirst` empty, `RunModal_NextTwiceAfterSet_MovesInTheRowsRead`
    /// `R51;`; corpus PR 1823 testpage/PnF06FindListMoves.al WD_DayHost_RunModal_PartOpen_CloseReadsTheRowItStandsOn `R30;`
    /// after the open read). Before the host's OnQueryClosePage and OnClosePage
    /// (`RunModal_CloseHost_LengthTen_PartReadsBeforeTheCloseTriggers` `R31;Q;K;`). The parts the second read at the open refilled
    /// (`part_refill_at_open.rs`) read here too. A top-level list that read nothing since its open stepped back reads the row it
    /// stands on at its own close in `held_above_quiet_close.rs` (runner PR 10507): another page, another rule.
    pub(super) fn read_refilled_parts_on_close(&mut self, host: &St) -> Result<(), Signal> {
        self.read_refilled_parts(host, ReadsAt::CloseRead)
    }

    /// A ModalPageHandler raised an error and left host `host` open, and no close trigger asks the close
    /// (`modal_handler_error.rs`): BC's client still reads the row a refilled part stands on, as at any close, and RunModal
    /// raises the handler's error (probe PR 2155 `WD_DayEffectHost_RunModal_NoEffect_AtClose_ByCancel` `R30;XE;`,
    /// `..._NoEffect_AtClose_ByHandlerError` `R30;XE;` with `WD handler error`, `..._MessageOnce_AtClose_ByCancel` and probe
    /// PR 2185 `..._MessageOnce_AtClose_ByHandlerError` `R30;M(WD effect message on day 30);XE;`; every other measured effect,
    /// 2155 `..._{Commit,Update,CaughtError,Report,EditableRead,RdlcReport,WordReport}Once_AtClose_By{Cancel,HandlerError}`;
    /// every error kind, dropped, 2185 `..._Failed*Once_AtClose_ByCancel`, `..._*AtPartRead_AtClose_By{Cancel,HandlerError}`).
    /// A write of the read is rolled back with the rest of RunModal's (2185 `..._RunModal_StoredWrite_AtClose_By{Cancel,
    /// HandlerError}` `storedAfterClose` 0, by OK 1). Measured on a part with a page extension's OnAfterGetRecord; a part without
    /// one keeps main's path there and reads nothing, as no cell measures it (neighbor
    /// `NBX Guards::HandlerError_PlainPart_MainsResult`).
    pub(super) fn read_refilled_parts_after_handler_error(&mut self, host: &St) -> Result<(), Signal> {
        self.read_refilled_parts(host, ReadsAt::AfterHandlerError)
    }

    /// A call the test starts on the page or its part, against the calls of the `Close_*` cells (corpus PR 3228): value
    /// reads and `AssertEquals`, the host's Next and First, part moves (none to many, so no count of calls bounds this)
    /// and the host's `OK().Invoke()` or Close on both routes, and on `RunModal` an `OK()` the handler does not invoke.
    /// `written_unmeasured`: the store was written since the call before it, or since the open before the first call.
    pub(super) fn note_close_call(
        root: &mut PageState,
        part: Option<usize>,
        call: TestCall,
        control: Option<usize>,
        written_unmeasured: bool,
    ) {
        use TestCall::{Other, Page};
        let host = part.is_none() && control.is_none();
        let on_host = |m: PageMethod| host && matches!(call, Page(c) | Other(c) if c == m);
        // The cells end both routes by `OK().Invoke()` and `Close`, and `Page.RunModal` also by a handler that reads
        // `OK().Visible()` and returns (`_OKNotInvoked_`); an `OpenEdit` that never closes is no cell.
        let (ok, invoke, close) = (
            on_host(PageMethod::OK),
            on_host(PageMethod::Invoke),
            on_host(PageMethod::Close),
        );
        let (edit, modal) = (root.test_open_edit(), root.static_run_modal_with_record());
        // `_OKNotInvoked_` reads `Visible` of the `OK()` it does not invoke.
        let read_ok = on_host(PageMethod::Visible) && root.close_calls.ok_called && modal;
        let measured = match (part, call) {
            _ if ok || invoke || close => true,
            _ if read_ok => true,
            _ if Self::call_reads_row(call) => true,
            (Some(_), Page(PageMethod::Previous | PageMethod::Next | PageMethod::First | PageMethod::Last)) => true,
            (None, Page(m) | Other(m)) => host && matches!(m, PageMethod::Next | PageMethod::First),
            _ => false,
        };
        root.close_calls.unmeasured |= !measured || written_unmeasured;
        root.close_calls.ok |=
            (close && (edit || modal)) || read_ok || (invoke && root.close_calls.ok_called && (edit || modal));
        root.close_calls.ok_called |= ok;
    }

    fn read_refilled_parts(&mut self, host: &St, at: ReadsAt) -> Result<(), Signal> {
        let mut parts = host.borrow().parts.clone();
        // Parts opened on the row their OnOpenPage left Rec on read from the last part to the first (probe PR 2173
        // pages/parts/PartOpenOnMovedRecCalls.al `OpenEdit_TwoParts_NoAsk_HostNext_ThenClose` `close` `Q2;P2;`; probe
        // PR 2186 pages/parts/PartOpenMovedRecPartCounts.al `OpenEdit_ListPlus_{3,4}ListParts_NoAsk_HostNext` `close`
        // `S2;Q2;P2;` and `V2;S2;Q2;P2;`, `OpenEdit_{Card,Document,Worksheet}_2ListParts_NoAsk_HostNext` `Q2;P2;`, the
        // same on each supported major); the sets of parts of `moved_rec_parts.rs` only, and then only after nothing
        // but one host Next.
        let refilled = |p: &St| match p.borrow().host_refill {
            HostRefill::Done(from, _) => Some(from),
            _ => None,
        };
        let moved: Vec<(usize, St)> = parts
            .iter()
            .filter(|(_, p)| refilled(p).is_some_and(RefillFrom::moved_rec))
            .cloned()
            .collect();
        let moved_rec_parts = moved.len();
        let multi_calls_measured = moved_rec_parts < 2
            || Self::moved_rec_set_calls_measured(host)
            || self.moved_rec_steps_measured(host, &moved);
        if parts.iter().filter_map(|(_, p)| refilled(p)).all(RefillFrom::moved_rec) {
            parts.reverse();
        }
        // A Worksheet host with one or two such parts reads its own row after theirs at the close, and asks their
        // Update again there (probe PR 2186 `OpenEdit_Worksheet_2ListParts_AskUpdateFalse_HostNext` `close`
        // `Q2;P2;U(G1);U(G2);`; probe PR 2173 `OpenEdit_SheetHost_UpdateFalse_HostNext_ThenClose` `close` `P2;U(G);`);
        // it asks nothing when the host asks nothing (`..._NoAsk_HostNext` `close` `Q2;P2;`, the host's read logs
        // nothing), after one host Next and nothing else (`moved_rec_set_calls_measured`). Measured at a close only,
        // not after a modal handler's error: there a moved-Rec part reads nothing.
        let worksheet_reads_its_row = at == ReadsAt::CloseRead
            && matches!(moved_rec_parts, 1 | 2)
            && Self::moved_rec_set_calls_measured(host)
            && matches!(
                self.engine.object_facts[host.borrow().object as usize].page_type,
                Some(al_ir::PageType::Worksheet)
            );
        for (_, part) in parts {
            let HostRefill::Done(from, _) = std::mem::take(&mut part.borrow_mut().host_refill) else {
                continue;
            };
            // Rows filled again since the read after an OnValidate are not the ones it measured
            // (`OpenCard_RebuildThenRefill_ReadsNothingAtClose`).
            let reread_at = part.borrow_mut().reread_at_changes.take();
            if let Some((at, _, calls)) = reread_at
                && (self.store_changes(&self.page_rec(&part)) != at || !self.calls_since_rebuild_measured(host, calls))
            {
                continue;
            }
            // On a part that stood below the first row, BC reads the row at the close also when it was the row read last
            // (`OpenCard_OnThirdRow_StaysOnIt` `close` `R1=201;`).
            let read_again = reread_at.is_some_and(|(_, stood_below, _)| stood_below);
            // The watched reads of an extension are the host control's refill's rules, not a moved-Rec part's.
            let moved_rec = from.moved_rec();
            let extension_reads = !moved_rec && !page_of(&self.engine(), &part).extensions.is_empty();
            // After a modal handler's error a part without an extension keeps main's path: it reads nothing.
            if at == ReadsAt::AfterHandlerError && !extension_reads {
                continue;
            }
            // After the second read at the open, only the calls the cells made (review of runner PR 10509, round 2, H5,
            // and round 3: probe PR 2118). A part opened on the row its OnOpenPage left Rec on reads nothing more after
            // any other call, as on main, where nothing refilled it (review of runner PR 10543, round 6, HIGH 4: no
            // refusal main did not have).
            if moved_rec && (!Self::after_open_calls_measured(host, from) || !multi_calls_measured) {
                continue;
            }
            // So does a part of a cell that measured only its own moves and the OK: with one read nothing is read here.
            if from == RefillFrom::OpenPartMoves && !Self::after_open_calls_measured(host, from) {
                continue;
            }
            if from == RefillFrom::OpenClose && !host.borrow().close_calls.reads() {
                continue;
            }
            if !matches!(from, RefillFrom::Validate | RefillFrom::OpenClose)
                && !Self::after_open_calls_measured(host, from)
            {
                return unsupported(
                    "the close of a host after the second read of its part at the open and calls of the test no cell made (not pinned)",
                );
            }
            // The part the host's OnValidate moved Rec of reads the row the client stands on (`PageState::client_row`).
            let client_row = part.borrow_mut().client_row.take();
            if moved_rec && client_row.is_none() && self.moved_rec_on_row_one(&part)? {
                continue;
            }
            let moved_shown = client_row.is_some();
            if let Some(row) = client_row {
                self.page_rec(&part).borrow_mut().fields = row.into();
            }
            let stands_on = self.row_key(&self.page_rec(&part))?;
            // The row the OnValidate's move left showing is read also when it was the row read last (row 1: probe PR
            // 2516 pages/parts/PartOpenOnMovedRecCalls.al:50).
            if !moved_shown
                && !read_again
                && part
                    .borrow()
                    .agr_row
                    .as_ref()
                    .is_none_or(|k| Self::same_key(k, &stands_on))
            {
                continue;
            }
            if from == RefillFrom::OpenClose {
                assume(Assumption::OpenEditPartSecondRead);
            }
            let read = |s: &mut Self| s.page_trigger(&part, "onaftergetrecord", vec![]).map(drop);
            if extension_reads {
                self.extension_reads_watched(&part, at, read)?;
            } else {
                read(self)?;
            }
        }
        if worksheet_reads_its_row {
            self.page_trigger(host, "onaftergetrecord", vec![])?;
        }
        Ok(())
    }
}
