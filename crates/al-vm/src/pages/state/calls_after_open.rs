//! What the test's calls on a page and on its direct parts since the page opened tell the close after a part's second read
//! at the open (`CallsAfterOpen`, field `PageState::calls_after_open` of the top-level page): counted as the calls happen,
//! for any number of calls, and left as it is by value reads (review of runner PR 10509, third pass, round 2, HIGH 1: the
//! gate read `tree_calls`, which keeps the first 32 calls only). Fed by `pages/pinned_shape.rs` (`note_tree_call`,
//! `test_call_ended`); the rule that sorts each call and reads the counts is `pages/part_refill_at_open.rs`
//! (`after_open_call`, `after_open_calls_measured`).

/// One call of the test, as the close gate after the second read at the open sorts it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AfterOpenCall {
    /// A value read: it reads no row and changes nothing here.
    Read,
    /// First or Last of a part.
    PartMove,
    /// Next or Previous of a part.
    PartStep,
    /// GoToKey of a part.
    PartGoToKey,
    /// First, Last or GoToRecord of the page itself.
    HostMove,
    /// Next of the page itself.
    HostNext,
    /// Previous of the page itself.
    HostPrevious,
    /// GoToKey of the page itself.
    HostGoToKey,
    /// Close of the page itself.
    Close,
    /// A value typed into a control of the page itself.
    HostWrite,
    /// A value typed into a control of a part.
    PartWrite,
    /// `OK()` of the page itself: it gives the OK action and reads nothing.
    HostOkAction,
    /// `Invoke` of a built-in action of the page itself (OK, Cancel, Yes, No, Edit, View): the OK when the call before
    /// it was `HostOkAction` (`CallsAfterOpen::started` sorts it as `HostOk`), any other call otherwise.
    BuiltInInvoke,
    /// The OK action of the page itself invoked: it closes the page.
    HostOk,
    /// A custom action of the page itself, in the state probe PR 2186 measured it in (`moved_rec_actions.rs`).
    HostAction,
    /// A custom action of a part, in the state probe PR 2186 measured it in (`moved_rec_actions.rs`).
    PartAction,
    /// A value typed into a control of the page itself whose OnValidate calls a procedure of its part's page, in the
    /// state probe PR 2173 measured it in (`moved_rec_actions.rs` `validate_part_call_code`): counted and ordered as an
    /// action.
    HostPartCall,
    /// Any other call: a write, an action, a call no cell made.
    Other,
}

/// The moves that landed since the page opened, as `CallsAfterOpen::moves` counts them.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Moves {
    /// The part moves, its GoToKey included.
    pub part: u32,
    /// The part's GoToKey calls.
    pub part_keys: u32,
    /// The page's own moves: landed, or answered No.
    pub host: u32,
    /// The page's own moves that landed (`host` without the ones that answered No).
    pub host_landed: u32,
    /// The page's own First, Last and GoToRecord calls that answered No.
    pub host_move_no: u32,
    /// The part's First, Last, Next and Previous that answered No (but the Previous that stepped up, see
    /// `CallsAfterOpen::ended`).
    pub part_no: u32,
    /// The values typed into the page's own controls that did not raise.
    pub host_writes: u32,
    /// The values typed into the page's own controls that left its Rec other than it was (`mark_host_value_changed`).
    pub host_value_changes: u32,
    /// The values typed into a part's controls that did not raise.
    pub part_writes: u32,
    /// The page's own GoToKey calls that answered No.
    pub host_key_no: u32,
    /// The page's OK ran, or runs now.
    pub host_ok: bool,
    /// The custom actions of the page or of a part that did not raise, `HostAction` and `PartAction`.
    pub actions: u32,
}

impl Moves {
    /// Only the page's own moves, `n` of them, all landed: no part move or GoToKey, no value typed, no OK. The sets of
    /// parts probe PR 2186 measured went through one host Next and nothing else (`moved_rec_parts.rs`).
    pub fn only_host_moves(&self, n: u32) -> bool {
        self.host == n
            && self.host_landed == n
            && self.part == 0
            && self.part_keys == 0
            && self.without_no_writes_or_ok()
    }

    /// No part move or GoToKey of the page that answered No, no value typed into the page or a part and no OK: only
    /// calls the cells of the second read at the open made (`part_refill_at_open.rs` `after_open_calls_measured`).
    pub fn without_no_writes_or_ok(&self) -> bool {
        self.part_no == 0
            && self.host_writes == 0
            && self.part_writes == 0
            && self.host_key_no == 0
            && !self.host_ok
            && self.actions == 0
    }
}

/// The calls since the page opened, counted as they end.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct CallsAfterOpen {
    /// The call that runs now, not yet ended.
    running: Option<AfterOpenCall>,
    /// The page the running call runs on stood on rows its Previous on the top row held stepped up to when the call started
    /// (`started`).
    running_stepped_up: bool,
    /// The last call that started, ended or not: a move's own reads of its page run after the move ended
    /// (`pageops.rs` `test_page_op` ends the call, then reads what it moved to).
    last: Option<AfterOpenCall>,
    /// The moves that did not fail: a part's that landed, the page's own that landed or answered No.
    moves: Moves,
    /// A call ended that no cell measured: an `Other` call, a call that raised, a part's GoToKey that answered No, a
    /// call after the page's Close or OK; or `mark_unmeasured`.
    unmeasured: bool,
    /// A call ended that is no step (`only_steps`).
    off_step: bool,
    /// The page's Close ended.
    closed: bool,
}

impl CallsAfterOpen {
    /// The test's `call` starts; `stepped_up`: the page it runs on holds the rows its Previous on the top row held stepped up
    /// to (`PageState::window_held_above`, `PreviousOnTopRow::SteppedUp`).
    pub fn started(&mut self, call: AfterOpenCall, stepped_up: bool) {
        let call = match call {
            AfterOpenCall::BuiltInInvoke if self.last == Some(AfterOpenCall::HostOkAction) => AfterOpenCall::HostOk,
            AfterOpenCall::BuiltInInvoke => AfterOpenCall::Other,
            _ => call,
        };
        if self.closed && call != AfterOpenCall::Read {
            self.unmeasured = true;
        }
        // The cells of an action made it the only call before Close (probe PR 2186 `PartOpenMovedRecCodeCalls.al`
        // `OpenEdit_HostAction_DoesNothing_ThenClose`; probe PR 2173 `OpenEdit_NoAsk_HostValidateAsksPart_ThenClose`
        // for the value typed that calls the part): no move, write or action before it, and nothing after it but value
        // reads and Close.
        let action = matches!(
            call,
            AfterOpenCall::HostAction | AfterOpenCall::PartAction | AfterOpenCall::HostPartCall
        );
        if (action && self.moves != Moves::default())
            || (self.moves.actions > 0 && !matches!(call, AfterOpenCall::Read | AfterOpenCall::Close))
        {
            self.unmeasured = true;
        }
        self.running = Some(call);
        self.running_stepped_up = stepped_up;
        self.last = Some(call);
    }

    /// The running call ended: it answered No (`no`) or raised (`failed`); `stepped_up` as at `started`. A part move
    /// that stepped up (`stepped_up` now, not at its start) is the part's Previous on the top row its window held,
    /// which steps up over the rows above (`held_above.rs` `previous_on_top_row_held`). That one answers No and is
    /// measured: Close then reads the row it stands on, as after the part's moves that land (probe PR 2146
    /// pages/parts/PartOpenReadsTwiceShapes.al, the same on each supported major:
    /// `OpenView_ListPlus_PartPrevious21Times_ThenClose` `Lines.Previous x21` `20|10|` and its log up to day 1, `close`
    /// `R10;`; `..._PartPrevious22Times_ThenClose` `21|9|`, `close` `R9;`; and on the other cells). Any other part move
    /// that answered No counts in `Moves::part_no`, which only the close of a part opened on the row its OnOpenPage
    /// left Rec on takes (probe PR 2164, `part_refill_at_open.rs` `after_open_calls_measured`); the page's GoToKey that
    /// answered No counts in `Moves::host_key_no`, which only that close takes too (probe PR 2173
    /// `OpenEdit_NoAsk_HostGoToKeyMissing_ThenClose` `No|A|2|`, nothing read, `close` `P2;`).
    pub fn ended(&mut self, no: bool, failed: bool, stepped_up: bool) {
        use AfterOpenCall::*;
        let Some(call) = self.running.take() else {
            return;
        };
        self.off_step |= !Self::is_step(call, no, failed) || (!no && self.lands_first(call));
        match call {
            Read | HostOkAction => {}
            _ if failed => self.unmeasured = true,
            PartMove | PartStep if no && stepped_up && !self.running_stepped_up => Self::count(&mut self.moves, call),
            PartMove | PartStep if no => self.moves.part_no += 1,
            PartGoToKey if no => self.unmeasured = true,
            HostGoToKey if no => {
                Self::count(&mut self.moves, call);
                self.moves.host_key_no += 1;
            }
            PartMove | PartStep | PartGoToKey | HostMove | HostNext | HostPrevious | HostGoToKey => {
                Self::count(&mut self.moves, call);
                if no && call == HostMove {
                    self.moves.host_move_no += 1;
                }
                if !no && matches!(call, HostMove | HostNext | HostPrevious | HostGoToKey) {
                    self.moves.host_landed += 1;
                }
            }
            HostAction | PartAction | HostPartCall => self.moves.actions += 1,
            Close => self.closed = true,
            HostOk => {
                self.moves.host_ok = true;
                self.closed = true;
            }
            HostWrite => self.moves.host_writes += 1,
            PartWrite => self.moves.part_writes += 1,
            BuiltInInvoke | Other => self.unmeasured = true,
        }
    }

    /// `call`, ended so, is one of the steps probe PR 2516 measured a moved-Rec part's host and parts through, each
    /// giving the same whatever came before it (`moved_rec_parts.rs` `moved_rec_steps_measured`): a value read, a
    /// part's Next or Previous that landed, the page's First, Last, Next or GoToRecord that landed, its Previous
    /// (landed or No) and its Close.
    fn is_step(call: AfterOpenCall, no: bool, failed: bool) -> bool {
        use AfterOpenCall::*;
        match call {
            Read => true,
            PartStep | HostMove | HostNext | Close => !no && !failed,
            HostPrevious => !failed,
            _ => false,
        }
    }

    /// The calls of the test are no steps any more (`only_steps`); every other count stays.
    pub fn leave_steps(&mut self) {
        self.off_step = true;
    }

    /// `call` is the page's own Previous with no move before it: a landed one as the first call was not measured (probe
    /// PR 2516 pages/parts/PartOpenMovedRecPartCounts.al:41).
    fn lands_first(&self, call: AfterOpenCall) -> bool {
        call == AfterOpenCall::HostPrevious && self.moves == Moves::default()
    }

    /// Every call of the test so far, the running one too, is a step (`is_step`), or a move that runs now.
    pub fn only_steps(&self) -> bool {
        !self.unmeasured
            && !self.off_step
            && self
                .running
                .is_none_or(|c| Self::is_step(c, false, false) && !self.lands_first(c))
    }

    /// Something no cell measured happened: the test wrote to the store between two calls (the calls no longer tell what the
    /// page shows), or a move's read asked a part's `Update` other than the cells did.
    pub fn mark_unmeasured(&mut self) {
        self.unmeasured = true;
    }

    /// The value typed into the page just now left its Rec other than it was.
    pub fn mark_host_value_changed(&mut self) {
        self.moves.host_value_changes += 1;
    }

    /// The last call the test started is a move of the page itself.
    pub fn last_is_host_move(&self) -> bool {
        matches!(
            self.last,
            Some(
                AfterOpenCall::HostMove
                    | AfterOpenCall::HostNext
                    | AfterOpenCall::HostPrevious
                    | AfterOpenCall::HostGoToKey
            )
        )
    }

    /// The moves so far, the running call counted as landing; `None` once a call no cell measured ran, or runs now.
    pub fn moves(&self) -> Option<Moves> {
        if self.unmeasured || self.running == Some(AfterOpenCall::Other) {
            return None;
        }
        let mut moves = self.moves;
        if let Some(call) = self.running {
            Self::count(&mut moves, call);
            match call {
                AfterOpenCall::HostMove
                | AfterOpenCall::HostNext
                | AfterOpenCall::HostPrevious
                | AfterOpenCall::HostGoToKey => {
                    moves.host_landed += 1;
                }
                AfterOpenCall::HostWrite => moves.host_writes += 1,
                AfterOpenCall::PartWrite => moves.part_writes += 1,
                AfterOpenCall::HostOk => moves.host_ok = true,
                _ => {}
            }
        }
        Some(moves)
    }

    /// `call` landed.
    fn count(moves: &mut Moves, call: AfterOpenCall) {
        use AfterOpenCall::*;
        match call {
            PartMove | PartStep => moves.part += 1,
            PartGoToKey => {
                moves.part += 1;
                moves.part_keys += 1;
            }
            HostMove | HostNext | HostPrevious | HostGoToKey => moves.host += 1,
            Read | Close | HostWrite | PartWrite | HostOkAction | BuiltInInvoke | HostOk | HostAction | PartAction
            | HostPartCall | Other => {}
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn value_reads_change_nothing_however_many() {
        let mut c = CallsAfterOpen::default();
        for _ in 0..100 {
            c.started(AfterOpenCall::Read, false);
            c.ended(false, false, false);
        }
        c.started(AfterOpenCall::PartMove, false);
        let one_part_move = Some(Moves {
            part: 1,
            part_keys: 0,
            host: 0,
            host_landed: 0,
            ..Moves::default()
        });
        assert_eq!(c.moves(), one_part_move);
        c.ended(false, false, false);
        c.started(AfterOpenCall::Close, false);
        assert_eq!(c.moves(), one_part_move);
    }

    #[test]
    fn a_host_previous_is_a_step_after_a_move_and_as_the_first_call_only_when_it_answers_no() {
        let call = |c: &mut CallsAfterOpen, kind, no| {
            c.started(kind, false);
            c.ended(no, false, false);
        };
        let mut first = CallsAfterOpen::default();
        first.started(AfterOpenCall::HostPrevious, false);
        assert!(!first.only_steps());
        first.ended(false, false, false);
        assert!(!first.only_steps());
        let mut no = CallsAfterOpen::default();
        call(&mut no, AfterOpenCall::HostPrevious, true);
        assert!(no.only_steps());
        let mut later = CallsAfterOpen::default();
        call(&mut later, AfterOpenCall::HostMove, false);
        call(&mut later, AfterOpenCall::HostPrevious, false);
        assert!(later.only_steps());
    }

    #[test]
    fn a_page_move_counts_as_landed_only_when_it_answers_yes() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostMove, false);
        assert_eq!(c.moves().map(|m| (m.host, m.host_landed)), Some((1, 1)));
        c.ended(false, false, false);
        c.started(AfterOpenCall::HostMove, false);
        c.ended(true, false, false);
        assert_eq!(c.moves().map(|m| (m.host, m.host_landed)), Some((2, 1)));
    }

    #[test]
    fn a_page_move_and_a_part_move_that_answer_no_count_a_part_goto_key_that_answers_no_does_not() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostMove, false);
        c.ended(true, false, false);
        assert_eq!(
            c.moves(),
            Some(Moves {
                part: 0,
                part_keys: 0,
                host: 1,
                host_landed: 0,
                host_move_no: 1,
                ..Moves::default()
            })
        );
        assert!(c.last_is_host_move());
        c.started(AfterOpenCall::PartMove, false);
        c.ended(true, false, false);
        assert_eq!(c.moves().map(|m| (m.part, m.part_no)), Some((0, 1)));
        assert!(!c.moves().unwrap().without_no_writes_or_ok());
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartGoToKey, false);
        c.ended(true, false, false);
        assert_eq!(c.moves(), None);
    }

    #[test]
    fn a_value_typed_into_the_page_and_its_ok_count_and_a_call_after_the_ok_is_unmeasured() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostWrite, false);
        assert_eq!(c.moves().map(|m| m.host_writes), Some(1));
        c.ended(false, false, false);
        assert_eq!(c.moves().map(|m| m.host_writes), Some(1));
        c.started(AfterOpenCall::HostOkAction, false);
        c.ended(false, false, false);
        assert_eq!(c.moves().map(|m| (m.host_writes, m.host_ok)), Some((1, false)));
        c.started(AfterOpenCall::BuiltInInvoke, false);
        assert_eq!(c.moves().map(|m| (m.host_writes, m.host_ok)), Some((1, true)));
        c.ended(false, false, false);
        assert!(!c.moves().unwrap().without_no_writes_or_ok());
        c.started(AfterOpenCall::PartMove, false);
        assert_eq!(c.moves(), None);
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostWrite, false);
        c.ended(false, true, false);
        assert_eq!(c.moves(), None);
        // A built-in action invoked without the page's OK() just before it: Cancel, Yes, No, Edit, View.
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::BuiltInInvoke, false);
        assert_eq!(c.moves(), None);
    }

    #[test]
    fn a_part_previous_that_steps_up_over_the_rows_above_counts_though_it_answers_no() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartMove, false);
        c.ended(true, false, true);
        let one_part_move = Some(Moves {
            part: 1,
            part_keys: 0,
            host: 0,
            host_landed: 0,
            ..Moves::default()
        });
        assert_eq!(c.moves(), one_part_move);
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartGoToKey, false);
        c.ended(true, false, true);
        assert_eq!(c.moves(), None);
        // A Previous that answers No on rows it stepped up to before: a part move that answered No, which only the
        // moved-Rec part's close takes.
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartMove, true);
        c.ended(true, false, true);
        assert_eq!(c.moves().map(|m| (m.part, m.part_no)), Some((0, 1)));
        assert!(!c.moves().unwrap().without_no_writes_or_ok());
    }

    #[test]
    fn other_calls_failures_and_writes_are_unmeasured() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::Other, false);
        assert_eq!(c.moves(), None);
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostMove, false);
        c.ended(false, true, false);
        assert_eq!(c.moves(), None);
        let mut c = CallsAfterOpen::default();
        c.mark_unmeasured();
        assert_eq!(c.moves(), None);
    }

    #[test]
    fn a_host_goto_key_that_answers_no_and_a_part_write_count_apart_from_the_measured_calls() {
        // The host's GoToKey that answers No and a value typed into a part count, so only the close of a part opened on
        // the row its OnOpenPage left Rec on takes them (probe PR 2173 `OpenEdit_NoAsk_HostGoToKeyMissing_ThenClose`,
        // `OpenEdit_NoAsk_PartSetValue_ThenClose`).
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostGoToKey, false);
        c.ended(true, false, false);
        let m = c.moves().unwrap();
        assert_eq!((m.host, m.host_landed, m.host_key_no), (1, 0, 1));
        assert!(!m.without_no_writes_or_ok());
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartWrite, false);
        assert_eq!(c.moves().map(|m| m.part_writes), Some(1));
        c.ended(false, false, false);
        let m = c.moves().unwrap();
        assert_eq!((m.part, m.part_writes), (0, 1));
        assert!(!m.without_no_writes_or_ok());
        // A value typed into a part that raised is unmeasured, as every call that raised.
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartWrite, false);
        c.ended(false, true, false);
        assert_eq!(c.moves(), None);
    }

    #[test]
    fn a_part_goto_key_that_lands_counts_as_a_part_move_and_a_key() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartMove, false);
        c.ended(false, false, false);
        c.started(AfterOpenCall::PartGoToKey, false);
        assert_eq!(
            c.moves(),
            Some(Moves {
                part: 2,
                part_keys: 1,
                host: 0,
                host_landed: 0,
                ..Moves::default()
            })
        );
        c.ended(false, false, false);
        assert_eq!(
            c.moves(),
            Some(Moves {
                part: 2,
                part_keys: 1,
                host: 0,
                host_landed: 0,
                ..Moves::default()
            })
        );
    }

    #[test]
    fn a_call_after_the_close_is_unmeasured() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::Close, false);
        c.ended(false, false, false);
        c.started(AfterOpenCall::Read, false);
        assert_eq!(c.moves(), Some(Moves::default()));
        c.started(AfterOpenCall::PartMove, false);
        assert_eq!(c.moves(), None);
    }
}
