//! A page that a `RunPageMode = Create` action opened and that shows a part that is no list (a CardPart). Which rules the page
//! has is decided once, as its parts open, and stays until it opens again (al-runner issue 13035):
//! - an open that needs none of the axes of `CreateOpen::WithAxes`: the page is like any other new page, and no rule of a
//!   Create action applies to it or to its parts;
//! - an open with those axes: the rules of a Create action apply to the page and its list parts. A call on the other part is
//!   served only where it is measured: a read while the new row is not stored and no part was used. The part stands on the row
//!   of the started value (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_AllTogether), and a read shows that row
//!   (corpus-pr3246:"RPM Create Part Card Write"/ReadWriteClose). Every other call on it refuses with the text such an open
//!   had before.

use al_builtins::page_op::PageMethod;

use super::new_row_links::{started_row, unsaved_host};
use super::runobject::{CREATE_ONTO_REFUSAL, CreateOpen};
use super::*;

/// The part that is no list, on a page opened with the axes of `CreateOpen::WithAxes`.
#[derive(Clone, Copy, PartialEq, Eq, Default, Debug)]
pub enum OtherPart {
    /// Another page, or no such part.
    #[default]
    None,
    /// No part was used yet: the test only read parts.
    Unused,
    /// The test moved, wrote or acted on a part.
    Used,
}

/// The calls on a part that read it and neither move, write nor act on it.
fn part_read(m: PageMethod) -> bool {
    Session::field_read(m)
        || matches!(
            m,
            PageMethod::AssertEquals
                | PageMethod::Visible
                | PageMethod::Editable
                | PageMethod::Enabled
                | PageMethod::Caption
        )
}

impl Session {
    /// The Create action that opens `st`, a page with a source table, if one does; notes the filters its open gave Rec.
    pub(super) fn take_create_open(&self, st: &St, has_source: bool) -> Option<CreateOpen> {
        let create = st.borrow_mut().open_create.take().filter(|_| has_source)?;
        let filters = self.page_rec(st).borrow().filters.to_vec();
        st.borrow_mut().create_action_filters = Some(filters);
        Some(create)
    }

    /// The parts of `st`, which the Create action `create` opens, are open: decides the rules of the page.
    pub(super) fn decide_create_rules(&self, st: &St, create: Option<CreateOpen>) {
        let only_lists = st.borrow().parts.iter().all(|(_, part)| self.is_list(part));
        let mut s = st.borrow_mut();
        match create {
            Some(CreateOpen::Plain) if !only_lists => s.create_action_filters = None,
            Some(CreateOpen::WithAxes) if !only_lists => s.other_part = OtherPart::Unused,
            _ => {}
        }
    }

    /// The test calls `m` on part `child` of `host`; `writes`: it is a SetValue.
    pub(super) fn refuse_other_part_call(
        &self,
        host: &St,
        child: &St,
        m: PageMethod,
        writes: bool,
    ) -> Result<(), Signal> {
        let state = host.borrow().other_part;
        if state == OtherPart::None {
            return Ok(());
        }
        let read = !writes && part_read(m);
        if self.is_list(child) {
            if !read {
                host.borrow_mut().other_part = OtherPart::Used;
            }
            return Ok(());
        }
        let h = host.borrow();
        if read && state == OtherPart::Unused && unsaved_host(&h) && started_row(&h).is_some() {
            return Ok(());
        }
        unsupported(CREATE_ONTO_REFUSAL)
    }

    /// `Editable()` of `part` or of its field, on a part that no FactBox rule answers: on a page with `OtherPart`, a part that
    /// is no list answers only on a row and for a field of its record (`bound`), as a content part
    /// (corpus-pr3246:"RPM Create Part Editable"/CardsSet_Content); BC answers No without a row (CardsBlank_Content).
    pub(super) fn refuse_other_part_editable(&self, part: &St, bound: bool) -> Result<(), Signal> {
        let host = part.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c)));
        let Some((host, control)) = host else { return Ok(()) };
        if host.borrow().other_part == OtherPart::None || self.is_list(part) {
            return Ok(());
        }
        let content = !page_of(&self.engine(), &host).controls[control].factbox;
        if bound && content && part.borrow().cursor == Cursor::Row {
            return Ok(());
        }
        unsupported(CREATE_ONTO_REFUSAL)
    }
}
