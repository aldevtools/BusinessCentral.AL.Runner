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
    /// First, Last, Next or Previous of a part.
    PartMove,
    /// GoToKey of a part.
    PartGoToKey,
    /// First, Last, Next, Previous or GoToRecord of the page itself.
    HostMove,
    /// GoToKey of the page itself.
    HostGoToKey,
    /// Close of the page itself.
    Close,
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
    /// A call ended that no cell measured: an `Other` call, a move or Close that raised, a part move or GoToKey or the page's
    /// GoToKey that answered No (but the part's Previous that stepped up, see `ended`), a call after the page's Close; or
    /// `mark_unmeasured`.
    unmeasured: bool,
    /// The page's Close ended.
    closed: bool,
}

impl CallsAfterOpen {
    /// The test's `call` starts; `stepped_up`: the page it runs on holds the rows its Previous on the top row held stepped up
    /// to (`PageState::window_held_above`, `PreviousOnTopRow::SteppedUp`).
    pub fn started(&mut self, call: AfterOpenCall, stepped_up: bool) {
        if self.closed && call != AfterOpenCall::Read {
            self.unmeasured = true;
        }
        self.running = Some(call);
        self.running_stepped_up = stepped_up;
        self.last = Some(call);
    }

    /// The running call ended: it answered No (`no`) or raised (`failed`); `stepped_up` as at `started`. A part move that
    /// stepped up (`stepped_up` now, not at its start) is the part's Previous on the top row its window held, which steps
    /// up over the rows above (`held_above.rs` `previous_on_top_row_held`). That one answers No and is measured: Close then
    /// reads the row it stands on, as after the part's moves that land (probe PR 2146
    /// pages/parts/PartOpenReadsTwiceShapes.al, the same on each supported major:
    /// `OpenView_ListPlus_PartPrevious21Times_ThenClose` `Lines.Previous x21` `20|10|` and its log up to day 1, `close`
    /// `R10;`; `..._PartPrevious22Times_ThenClose` `21|9|`, `close` `R9;`; and on the other cells).
    pub fn ended(&mut self, no: bool, failed: bool, stepped_up: bool) {
        use AfterOpenCall::*;
        let Some(call) = self.running.take() else {
            return;
        };
        match call {
            Read => {}
            _ if failed => self.unmeasured = true,
            PartMove if no && stepped_up && !self.running_stepped_up => Self::count(&mut self.moves, call),
            PartMove | PartGoToKey | HostGoToKey if no => self.unmeasured = true,
            PartMove | PartGoToKey | HostMove | HostGoToKey => {
                Self::count(&mut self.moves, call);
                if !no && matches!(call, HostMove | HostGoToKey) {
                    self.moves.host_landed += 1;
                }
            }
            Close => self.closed = true,
            Other => self.unmeasured = true,
        }
    }

    /// Something no cell measured happened: the test wrote to the store between two calls (the calls no longer tell what the
    /// page shows), or a move's read asked a part's `Update` other than the cells did.
    pub fn mark_unmeasured(&mut self) {
        self.unmeasured = true;
    }

    /// The last call the test started is a move of the page itself.
    pub fn last_is_host_move(&self) -> bool {
        matches!(self.last, Some(AfterOpenCall::HostMove | AfterOpenCall::HostGoToKey))
    }

    /// The moves so far, the running call counted as landing; `None` once a call no cell measured ran, or runs now.
    pub fn moves(&self) -> Option<Moves> {
        if self.unmeasured || self.running == Some(AfterOpenCall::Other) {
            return None;
        }
        let mut moves = self.moves;
        if let Some(call) = self.running {
            Self::count(&mut moves, call);
            if matches!(call, AfterOpenCall::HostMove | AfterOpenCall::HostGoToKey) {
                moves.host_landed += 1;
            }
        }
        Some(moves)
    }

    /// `call` landed.
    fn count(moves: &mut Moves, call: AfterOpenCall) {
        use AfterOpenCall::*;
        match call {
            PartMove => moves.part += 1,
            PartGoToKey => {
                moves.part += 1;
                moves.part_keys += 1;
            }
            HostMove | HostGoToKey => moves.host += 1,
            Read | Close | Other => {}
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
        });
        assert_eq!(c.moves(), one_part_move);
        c.ended(false, false, false);
        c.started(AfterOpenCall::Close, false);
        assert_eq!(c.moves(), one_part_move);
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
    fn a_page_move_that_answers_no_counts_a_part_move_that_answers_no_does_not() {
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostMove, false);
        c.ended(true, false, false);
        assert_eq!(
            c.moves(),
            Some(Moves {
                part: 0,
                part_keys: 0,
                host: 1,
                host_landed: 0
            })
        );
        assert!(c.last_is_host_move());
        c.started(AfterOpenCall::PartMove, false);
        c.ended(true, false, false);
        assert_eq!(c.moves(), None);
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartGoToKey, false);
        c.ended(true, false, false);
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
        });
        assert_eq!(c.moves(), one_part_move);
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartGoToKey, false);
        c.ended(true, false, true);
        assert_eq!(c.moves(), None);
        // A Previous that answers No on rows it stepped up to before: not measured.
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::PartMove, true);
        c.ended(true, false, true);
        assert_eq!(c.moves(), None);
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
        let mut c = CallsAfterOpen::default();
        c.started(AfterOpenCall::HostGoToKey, false);
        c.ended(true, false, false);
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
                host_landed: 0
            })
        );
        c.ended(false, false, false);
        assert_eq!(
            c.moves(),
            Some(Moves {
                part: 2,
                part_keys: 1,
                host: 0,
                host_landed: 0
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
