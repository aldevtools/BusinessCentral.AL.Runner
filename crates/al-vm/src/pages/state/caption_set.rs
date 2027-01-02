//! Where the caption page code put in force with `CurrPage.Caption := x` was set (`CaptionSet`, field
//! `PageState::caption_set`): in the page's own OnOpenPage, or anywhere else. Written only through `PageState::assign_caption`
//! (the assignment in `pageops.rs`), `PageState::caption_at_open` (`open/page_open.rs`) and `on_open_page`; read by
//! `pages/part_caption.rs` and `pages/listpart_own_caption.rs`, where only a caption set in the page's OnOpenPage is measured.

/// Where the caption in force (`PageState::caption`) was set.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum CaptionSet {
    /// Anywhere but the page's own OnOpenPage, or not since the page opened: OnInit, a trigger or procedure after the open,
    /// an assignment on the Page variable before it ran.
    #[default]
    Elsewhere,
    /// The page's OnOpenPage set the caption, none being in force before it, and nothing assigned it since.
    OnOpenPage,
}

impl CaptionSet {
    /// `CurrPage.Caption := x` ran (also inside OnOpenPage: `on_open_page` then notes it after the trigger).
    pub fn assigned(&mut self) {
        *self = CaptionSet::Elsewhere;
    }

    /// The page's OnOpenPage returned with a caption in force where there was none before it.
    pub fn changed_by_on_open_page(&mut self) {
        *self = CaptionSet::OnOpenPage;
    }

    /// Whether the caption in force was set by the page's own OnOpenPage.
    pub fn by_on_open_page(self) -> bool {
        self == CaptionSet::OnOpenPage
    }
}

impl super::PageState {
    /// `CurrPage.Caption := text`; `closed` when the page is not open (an assignment on the Page variable before it runs,
    /// which the next open keeps: `caption_at_open`).
    pub(crate) fn assign_caption(&mut self, text: String, closed: bool) {
        self.caption = Some(text);
        self.caption_set.assigned();
        self.caption_assigned_closed = closed;
    }

    /// The page opens: a caption assigned while it ran before is dropped, one assigned to the variable before its first run
    /// or while it was closed stays (corpus:"LT CapOpen Tests"/P187_SecondRun_NoReassign, `OnOpenPage [Assigned One]`
    /// twice).
    pub(crate) fn caption_at_open(&mut self, first_run: bool) {
        if !first_run && !self.caption_assigned_closed {
            self.caption = None;
        }
        self.caption_set = CaptionSet::default();
    }
}
