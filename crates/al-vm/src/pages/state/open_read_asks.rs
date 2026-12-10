//! The `CurrPage.Update` calls of a host's parts that its OnAfterGetRecord made while the host read its row at the open
//! (`OpenReadAsks`, field `PageState::open_read_asks` of the host). Read by `pages/part_refill_at_open.rs`, which takes
//! them at the end of the open (al-runner issue 10489).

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

    /// The asks of the host's read so far and whether the host asked an `Update` of its own, as `take_from_host_read`
    /// takes them, without taking them (the part's open read, before the open ends: `part_open_pins.rs`
    /// `part_opens_on_rec_for_cell`).
    pub fn peek_host_read(&self) -> Option<(&[(usize, bool)], bool)> {
        (!self.from_host_read.is_empty() && !self.other).then_some((&self.from_host_read[..], self.own))
    }

    /// The asks of the host's read, when no other code asked a part's `Update` after them, and whether the host asked an
    /// `Update` of its own during the open; `None` when nothing was noted or other code asked too. Leaves the record empty.
    pub fn take_from_host_read(&mut self) -> Option<(Vec<(usize, bool)>, bool)> {
        let taken = std::mem::take(self);
        (!taken.from_host_read.is_empty() && !taken.other).then_some((taken.from_host_read, taken.own))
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
    fn nothing_noted_takes_nothing() {
        assert_eq!(OpenReadAsks::default().take_from_host_read(), None);
    }
}
