//! The row a page opened on, when the corpus does not pin it (`OpeningRow`, al-runner issue 10012). The open goes on, and the
//! first call that can observe that row refuses with the reason the open recorded; a move that does not depend on it (First,
//! Last, GoToKey, GoToRecord that finds its row) ends it. The rules that set and read it are in `pages/opening_row.rs`.
//! Entry points: `OpeningRow`, field `PageState::opening_row`.

/// The reason the row the page opened on is not pinned, while no call has observed it and no move has left it. Nothing is
/// set (`Default`).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct OpeningRow {
    unmeasured: Option<String>,
}

impl OpeningRow {
    /// The open could not tell which row it opens on: `why` is the refusal the open would have raised. Also gives the reason
    /// back after a move started with `move_started` did not leave the opening row (it answered false or raised).
    pub fn left_unmeasured(&mut self, why: String) {
        self.unmeasured = Some(why);
    }

    /// The page opens again: what an earlier open left no longer counts.
    pub fn forget(&mut self) {
        self.unmeasured = None;
    }

    /// A move that does not depend on the opening row starts: the reason, to give back with `left_unmeasured` when the move does
    /// not leave the row.
    pub fn move_started(&mut self) -> Option<String> {
        self.unmeasured.take()
    }

    /// The reason the opening row is not pinned, while it still is the page's row.
    pub fn unmeasured(&self) -> Option<&str> {
        self.unmeasured.as_deref()
    }
}

#[cfg(test)]
mod tests {
    use super::OpeningRow;

    #[test]
    fn a_failed_move_gives_the_reason_back_and_a_new_open_forgets_it() {
        let mut row = OpeningRow::default();
        assert_eq!(row.unmeasured(), None);
        row.left_unmeasured("why".into());
        let taken = row.move_started().expect("the reason");
        assert_eq!(row.unmeasured(), None, "no read is refused while the move runs");
        row.left_unmeasured(taken);
        assert_eq!(row.unmeasured(), Some("why"));
        row.forget();
        assert_eq!(row.unmeasured(), None);
        assert_eq!(row.move_started(), None, "a page without the mark has nothing to take");
    }
}
