//! The row a page opened on, when the corpus does not pin it (`OpeningRow`, al-runner issue 10012). The open goes on, and the
//! first call that can observe that row refuses with the reason the open recorded; a move that does not depend on it (First,
//! Last, GoToKey, GoToRecord that finds its row) ends it. The rules that set and read it are in `pages/opening_row.rs`.
//! Entry points: `OpeningRow`, field `PageState::opening_row`.

use al_builtins::page_op::PageMethod;

/// The reason the row the page opened on is not pinned, while no call has observed it and no move has left it, and the moves
/// that may leave it. Nothing is set (`Default`).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct OpeningRow {
    unmeasured: Option<String>,
    /// Only First and Last are measured from this start (a Rec with no stored row, `opening-row-no-stored-row`).
    first_last_only: bool,
}

impl OpeningRow {
    /// The open could not tell which row it opens on: `why` is the refusal the open would have raised. The corpus pins First,
    /// Last, GoToKey and GoToRecord from it.
    pub fn left_unmeasured(&mut self, why: String) {
        *self = Self {
            unmeasured: Some(why),
            first_last_only: false,
        };
    }

    /// The same, from a Rec with no stored row (a primary key no row has, values its row does not, a filter): only First and
    /// Last are measured from it (corpus PR 1902).
    pub fn left_without_stored_row(&mut self, why: String) {
        *self = Self {
            unmeasured: Some(why),
            first_last_only: true,
        };
    }

    /// The page opens again: what an earlier open left no longer counts.
    pub fn forget(&mut self) {
        *self = Self::default();
    }

    /// A move that does not depend on the opening row starts: the mark, to give back with `restore` when the move does not
    /// leave the row. Nothing when the page has no mark or `method` is not measured from this start.
    pub fn move_started(&mut self, method: PageMethod) -> Option<Self> {
        let measured = match method {
            PageMethod::First | PageMethod::Last => true,
            PageMethod::GoToKey | PageMethod::GoToRecord => !self.first_last_only,
            _ => false,
        };
        (self.unmeasured.is_some() && measured).then(|| std::mem::take(self))
    }

    /// The move started with `move_started` did not leave the opening row (it answered false or raised).
    pub fn restore(&mut self, taken: Self) {
        *self = taken;
    }

    /// The mark stands for a Rec with no stored row (`left_without_stored_row`).
    pub fn without_stored_row(&self) -> bool {
        self.first_last_only
    }

    /// The reason the opening row is not pinned, while it still is the page's row.
    pub fn unmeasured(&self) -> Option<&str> {
        self.unmeasured.as_deref()
    }
}

#[cfg(test)]
mod tests {
    use super::OpeningRow;
    use al_builtins::page_op::PageMethod;

    #[test]
    fn a_failed_move_gives_the_reason_back_and_a_new_open_forgets_it() {
        let mut row = OpeningRow::default();
        assert_eq!(row.unmeasured(), None);
        row.left_unmeasured("why".into());
        let taken = row.move_started(PageMethod::First).expect("the reason");
        assert_eq!(row.unmeasured(), None, "no read is refused while the move runs");
        row.restore(taken);
        assert_eq!(row.unmeasured(), Some("why"));
        row.forget();
        assert_eq!(row.unmeasured(), None);
        assert_eq!(
            row.move_started(PageMethod::First),
            None,
            "a page without the mark has nothing to take"
        );
    }

    #[test]
    fn a_start_without_a_stored_row_allows_first_and_last_only() {
        let mut row = OpeningRow::default();
        row.left_without_stored_row("why".into());
        assert!(row.without_stored_row());
        assert!(row.move_started(PageMethod::GoToKey).is_none());
        assert!(row.move_started(PageMethod::GoToRecord).is_none());
        assert!(row.move_started(PageMethod::Next).is_none());
        assert_eq!(row.unmeasured(), Some("why"));
        let taken = row.move_started(PageMethod::Last).expect("Last is measured");
        row.restore(taken);
        assert_eq!(row.unmeasured(), Some("why"));
        row.left_unmeasured("again".into());
        assert!(!row.without_stored_row());
        assert!(
            row.move_started(PageMethod::GoToKey).is_some(),
            "a pinned start allows GoToKey"
        );
    }
}
