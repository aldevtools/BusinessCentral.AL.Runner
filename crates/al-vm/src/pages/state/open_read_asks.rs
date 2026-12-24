//! The `CurrPage.Update` calls of a host's parts that its OnAfterGetRecord made while the host read its row at the open, and
//! while it read the row a move of the test landed on (`OpenReadAsks`, field `PageState::open_read_asks` of the host). Read
//! by `pages/part_refill_at_open.rs`, which takes the first at the end of the open, and by `pages/part_refill_from_host.rs`
//! `refill_part_after_host_read`, which takes the second after each such read (al-runner issue 10489).

/// The asks one open of a host collected: noted from the first OnAfterGetRecord of the open read on, taken once at the end
/// of the open, and dropped when the page closes.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct OpenReadAsks {
    /// The `CurrPage.Update(save)` calls, in order: the part's control index and `save`.
    from_host_read: Vec<(usize, bool)>,
    /// After the first of them, a part of the host asked its `Update` from other code before the open ended.
    other: bool,
    /// The host asked its own `CurrPage.Update` during the open.
    own: bool,
    /// The `CurrPage.Update(save)` calls of the host's OnAfterGetRecord that runs for a move of the test, in order: the part's
    /// control index and `save`.
    from_host_move_read: Vec<(usize, bool)>,
}

impl OpenReadAsks {
    /// Part `part` asked for `CurrPage.Update(save)` from the host's first OnAfterGetRecord of the open read.
    pub fn host_read_asked(&mut self, part: usize, save: bool) {
        self.from_host_read.push((part, save));
    }

    /// A part asked for its `Update` from other code: it counts only once an ask of the host's read was noted.
    pub fn other_asked(&mut self) {
        if !self.from_host_read.is_empty() {
            self.other = true;
        }
    }

    /// The host asked its own `CurrPage.Update` during the open, before or after the asks of its read.
    pub fn host_asked_its_own(&mut self) {
        self.own = true;
    }

    /// The asks of the host's read so far, left in place, with whether the host asked an `Update` of its own; `None` as
    /// for `take_from_host_read`.
    pub fn from_host_read(&self) -> Option<(&[(usize, bool)], bool)> {
        (!self.from_host_read.is_empty() && !self.other).then_some((&self.from_host_read[..], self.own))
    }

    /// The asks of the host's read, when no other code asked a part's `Update` after them, and whether the host asked an
    /// `Update` of its own during the open; `None` when nothing was noted or other code asked too. Leaves the record empty.
    pub fn take_from_host_read(&mut self) -> Option<(Vec<(usize, bool)>, bool)> {
        let taken = std::mem::take(self);
        (!taken.from_host_read.is_empty() && !taken.other).then_some((taken.from_host_read, taken.own))
    }

    /// Part `part` asked for `CurrPage.Update(save)` from the host's OnAfterGetRecord run by a move of the test.
    pub fn host_move_read_asked(&mut self, part: usize, save: bool) {
        self.from_host_move_read.push((part, save));
    }

    /// The asks of the host's OnAfterGetRecord run by a move of the test, in order: the part's control index and `save`;
    /// the record of them is left empty.
    pub fn take_from_host_move_read(&mut self) -> Vec<(usize, bool)> {
        std::mem::take(&mut self.from_host_move_read)
    }

    /// The page closed: nothing it noted carries over to a later open.
    pub fn clear(&mut self) {
        *self = Self::default();
    }
}

#[cfg(test)]
mod tests {
    use super::OpenReadAsks;

    #[test]
    fn other_ask_before_the_host_read_counts_for_nothing() {
        let mut a = OpenReadAsks::default();
        a.other_asked();
        a.host_read_asked(3, false);
        assert_eq!(a.take_from_host_read(), Some((vec![(3, false)], false)));
        assert_eq!(a, OpenReadAsks::default());
    }

    #[test]
    fn other_ask_after_the_host_read_drops_the_asks() {
        let mut a = OpenReadAsks::default();
        a.host_read_asked(3, false);
        a.other_asked();
        assert_eq!(a.take_from_host_read(), None);
        assert_eq!(a, OpenReadAsks::default());
    }

    #[test]
    fn the_hosts_own_update_comes_with_the_asks_before_or_after_them() {
        let mut a = OpenReadAsks::default();
        a.host_asked_its_own();
        a.host_read_asked(3, false);
        assert_eq!(a.take_from_host_read(), Some((vec![(3, false)], true)));
        a.host_read_asked(3, false);
        a.host_asked_its_own();
        assert_eq!(a.take_from_host_read(), Some((vec![(3, false)], true)));
        assert_eq!(a, OpenReadAsks::default());
    }

    #[test]
    fn a_moves_asks_are_taken_once() {
        let mut a = OpenReadAsks::default();
        a.host_move_read_asked(3, false);
        a.host_move_read_asked(4, true);
        assert_eq!(a.take_from_host_move_read(), vec![(3, false), (4, true)]);
        assert_eq!(a.take_from_host_move_read(), vec![]);
    }

    #[test]
    fn nothing_noted_takes_nothing() {
        assert_eq!(OpenReadAsks::default().take_from_host_read(), None);
    }
}
