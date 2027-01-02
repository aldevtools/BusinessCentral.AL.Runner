//! Parts a Visible expression hid as the host opened. Inside a Provider chain (corpus:"LT PV Provider Matrix") what
//! the runner reads is derived from that file's expectations; the shapes it does not pin are refused as the page opens. Outside
//! every chain: the turns to visible (`read_hidden_parts_the_action_showed`, which runs one pinned shape and refuses the
//! rest, and `note_hidden_part_found_visible`).
//!
//! Parts a Visible expression hid: the Provider-chain shapes of
//! corpus:"LT PV Provider Matrix", and outside every chain the turns to visible: one
//! pinned turn by an action's body, an extra read (`read_hidden_parts_the_action_showed`;
//! `first_turn_as_pinned` lists the conditions, every other turn in an action body is refused); a
//! turn by the host's trigger or an OnValidate, flagged `hidden-part-shown-outside-action`
//! (`note_hidden_part_found_visible`, per refill: `PageState::visible_at_sync`, `seen_visible`).
//! Entry points: `read_blank_before_parts_turning_visible`, `before_action_body`,
//! `read_hidden_parts_the_action_showed`, `note_hidden_part_found_visible`.

use super::parts::LINK_GROUP;
use super::*;
use al_builtins::filter::{FieldFilter, FilterExpr};

/// The page before an action's body ran, for the turn of a hidden part to visible (`Session::before_action_body`).
#[derive(Default)]
pub(super) struct BeforeActionBody {
    /// The Visible value of each part that runs record triggers, shown or hidden at open, as (control, visible). Empty on a
    /// page with a Provider link.
    visible: Vec<(usize, bool)>,
    /// Rec's fields when the host is the one of a pinned turn (`Session::first_turn_as_pinned`), else the first fact of
    /// the pinned Document host it does not have; `None` when no part was hidden.
    pinned_host_rec: Option<Result<Vec<Value>, &'static str>>,
    /// The host is the one of the journal shape before its measured turn (`Session::journal_turn_host_miss`), not the pinned
    /// Document: the session's commits and the store before the action's body (`journal_turn` compares the rows the body
    /// changed with it).
    journal: Option<(u64, al_data::memory::MemStore)>,
}

/// What a Provider part passes to the parts linked to it (`Session::provider_passes`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum ProviderPass {
    Row,
    OwnNewLine,
    NoRow,
}

/// The text of main's refusal of a part linked through a Provider part that shows no row.
const NO_ROW_CARD_PROVIDER_REFUSAL: &str = "a part linked through a Provider part that shows no row, on a Provider chain declared in the base page's FactBoxes or added by a page extension outside FactBoxes (BC shows no row; not modelled)";

impl Session {
    /// Whether part `i` of the host page takes its link from a Provider or is the Provider of another part.
    pub(super) fn part_in_provider_chain(&self, st: &St, i: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.controls[i]
            .part_link
            .as_ref()
            .is_some_and(|l| l.provider.is_some())
            || page
                .controls
                .iter()
                .any(|c| c.part_link.as_ref().is_some_and(|l| l.provider == Some(i)))
    }

    /// Whether `st` is a part declared in the host's `area(FactBoxes)` that is in a Provider chain: its blank line reads once, not
    /// three times (corpus:"LT PV Provider Matrix" Provider_PartsAddedByPageExtensionInFactBoxes_OpenNew
    /// `lines-row(0) | detail-row()`, against three for a part of the Content area, Provider_BothVisible_OpenNewSetKeyClose).
    pub(super) fn chain_part_in_factbox(&self, st: &St) -> bool {
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return false;
        };
        let engine = self.engine();
        page_of(&engine, &host).controls[idx].factbox && self.part_in_provider_chain(&host, idx)
    }

    /// The FactBox parts of a Provider chain that the refill after the host's insert skipped read their blank line now, as the key
    /// typed into the host reaches them (Provider_PartsAddedByPageExtensionInFactBoxes_OpenNew `keyed` `lines-row(0)`).
    pub(super) fn read_chain_parts_skipped_at_refill(&mut self, st: &St) -> Result<(), Signal> {
        let pending: Vec<(usize, St)> = Self::open_parts_with_hidden(st)
            .into_iter()
            .filter(|(_, c)| c.borrow().chain_refill == ChainRefill::AwaitingKey)
            .collect();
        for (i, c) in pending {
            c.borrow_mut().chain_refill = ChainRefill::Off;
            let linked = {
                let engine = self.engine();
                page_of(&engine, st).controls[i]
                    .part_link
                    .as_ref()
                    .is_some_and(|l| l.provider.is_some())
                    && self.link_by_fields_only(st, i)
            };
            // A linked part whose Provider's row did not change keeps what it shows.
            self.part_sync_keeps_same_link = linked.then_some(true);
            let r = self.sync_part(st, i, &c);
            self.part_sync_keeps_same_link = None;
            r?;
        }
        Ok(())
    }

    /// Whether the SubPageLink of part `i` has only `field` terms: a `field(filter(...))` or `const` term with a blank value sets no
    /// filter, and the part reads again whatever the Provider's row was (corpus:"LT Y37 LF Tests"/LT_C311_Provider_RecordIdFilter_Blank
    /// LT_C311_Provider_RecordIdFilter_Blank `EP.c 1` twice).
    pub(super) fn link_by_fields_only(&self, st: &St, i: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls[i]
            .part_link
            .as_ref()
            .is_some_and(|l| l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..))))
    }

    /// A Provider part declared in the FactBoxes area of the host page itself, and a chain part a page extension added outside
    /// FactBoxes, on a new host. On a stored host these chains read as the pinned ones: the same rows and part triggers after
    /// OpenView, OpenEdit, GoToRecord, GoToKey, host Next and the Provider's Next and First (testpage/parts/
    /// corpus:"LT PX Provider Outside FB" ExtContent_*, BaseFactBoxes_*, BothExt_* `open`, `h1`, `h2`, `next`, `first`, `next-host`,
    /// BC 27.5, 28.5 and 29.0; corpus pull request 1324, al-runner issue 7748). On OpenNew the blank line reads follow the FactBoxes
    /// area and a Content chain does not insert on the typed key (`new`, `keyed`, `inserted`), which the runner does not model for
    /// these shapes, so a new host is refused as the page opens.
    pub(super) fn refuse_factbox_vs_extension_chain(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().draft && self.chain_outside_pinned_areas(st) {
            return unsupported(
                "a new host with a Provider-chain part that is a Provider declared in the base page's FactBoxes, or added by a page extension outside FactBoxes (its blank line reads on OpenNew are not modelled)",
            );
        }
        Ok(())
    }

    /// A read-only ListPart of a chain `chain_outside_pinned_areas` names: over no rows of a stored host row it runs OnNewRecord and
    /// OnAfterGetCurrRecord once on the blank record, opened for edit too (testpage/parts/
    /// corpus:"LT PX Provider Outside FB"/BaseFactBoxes_OpenEditGoToKey#'h2' `lines-row(0) | detail-row()`, `next-host`;
    /// OnNewRecord: assumption provider-chain-read-only-part-new-record).
    pub(super) fn read_only_chain_part(&self, st: &St) -> bool {
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return false;
        };
        st.borrow().mode == PageMode::Edit
            && self.says_editable_false(st)
            && self.has_repeater(st)
            && self.part_in_provider_chain(&host, idx)
            && self.chain_outside_pinned_areas(&host)
    }

    /// Refuses part `control` linked through a read-only CardPart Provider that shows no row, in two placements (refusal
    /// plumbing: main's refusal and text, kept for them). A Provider the host page declares in `area(FactBoxes)`: there BC
    /// runs its blank record triggers, which the runner does not serve (runner branch cardpart-provider-triggers). A
    /// Provider a page extension added, unless it and the linked part are both in `area(FactBoxes)`: no probe measures that.
    pub(super) fn refuse_read_only_card_provider_without_row(
        &self,
        host: &St,
        control: usize,
        link: &ir::PartLink,
        provider: &St,
    ) -> Result<(), Signal> {
        let Some(at) = link.provider else {
            return Ok(());
        };
        let (object, part) = (host.borrow().object as usize, provider.borrow().object as usize);
        let engine = self.engine();
        let page = page_of(&engine, host);
        let (from, to) = (&page.controls[at], &page.controls[control]);
        let refused_placement = if from.owner.is_none_or(|o| o == object) {
            from.factbox
        } else {
            !(from.factbox && to.factbox)
        };
        if provider.borrow().cursor == Cursor::None
            && self.engine.object_facts[part].page_type_lower() == "cardpart"
            && refused_placement
            && self.says_editable_false(provider)
        {
            return unsupported(NO_ROW_CARD_PROVIDER_REFUSAL);
        }
        Ok(())
    }

    /// The pin of a `read_only_chain_part` over no rows covers a part without OnNewRecord; its OnNewRecord is assumed.
    pub(super) fn note_read_only_chain_part_new_record(&self, st: &St) {
        let object = st.borrow().object as usize;
        if self.declares_or_ext_declares(st, "onnewrecord")
            || self.engine().events.is_subscribed(object, "onnewrecordevent")
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderChainReadOnlyPartNewRecord);
        }
    }

    /// Whether control `i` of host `st` is a part of a Provider chain that a page extension added.
    pub(super) fn extension_chain_part(&self, st: &St, i: usize) -> bool {
        let object = st.borrow().object as usize;
        let added = page_of(&self.engine(), st).controls[i]
            .owner
            .is_some_and(|o| o != object);
        added && self.part_in_provider_chain(st, i)
    }

    /// Whether host `st` has a Provider chain of the shapes corpus:"LT PX Provider Outside FB" measures beyond
    /// corpus:"LT PV Provider Matrix": a Provider part declared in the FactBoxes area of the host page itself (host `LT PX Host Base
    /// FB`), or a chain part a page extension added outside FactBoxes (hosts `LT PX Host Ext Content`, `LT PX Host Both Ext`).
    pub(super) fn chain_outside_pinned_areas(&self, st: &St) -> bool {
        self.any_chain_part(st, |c, extension, is_provider| {
            (c.factbox && !extension && is_provider) || (extension && !c.factbox)
        })
    }

    /// Whether a part of the page tree of `st` in a Provider chain passes `test` (its control, whether a page extension added
    /// it, whether it is a Provider). A removed part is not in the tree, so it decides nothing (testpage/parts).
    fn any_chain_part(&self, st: &St, test: impl Fn(&ir::Control, bool, bool) -> bool) -> bool {
        let (parts, object) = {
            let s = st.borrow();
            let parts = s.parts.iter().chain(s.hidden_parts.iter()).map(|(i, _)| *i);
            (parts.collect::<Vec<_>>(), s.object as usize)
        };
        let engine = self.engine();
        let page = page_of(&engine, st);
        parts.into_iter().any(|i| {
            let c = &page.controls[i];
            let extension = c.owner.is_some_and(|o| o != object);
            self.part_in_provider_chain(st, i) && test(c, extension, self.part_is_provider(st, i))
        })
    }

    /// Whether part `i` is the Provider of another part.
    pub(super) fn part_is_provider(&self, st: &St, i: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.part_link.as_ref().is_some_and(|l| l.provider == Some(i)))
    }

    /// Parts of a Provider chain that a Visible expression hid as the host opened and that show after its first row. When the
    /// Provider part turns visible too, BC reads blank before it reads the rows: the Provider part its blank line twice on an
    /// editable host (three times on a new host), then each linked part that turns visible one blank row
    /// (corpus:"LT PV Provider Matrix" Provider_BothVisible_OpenViewAndGoToKey `host-row(H1) | detail-row() | lines-row(10)`,
    /// Provider_BothVisible_OpenEditNextPreviousGoToRecord `lines-row(0) | lines-row(0) | detail-row() | lines-row(10)`,
    /// Provider_OnlyLinkedHidden_OpenEditNextPreviousGoToRecord `lines-row(0) | lines-row(0) | lines-row(10)`,
    /// Provider_TwoLinkedParts_OpenViewAndEmptyProvider `detail-row() | detail-row() | lines-row(10)`,
    /// Provider_PageRun_OnRowWithoutLines `lines-row(0) | lines-row(0) | detail-row() | lines-row(0) | lines-row(0) | lines-row(0)`,
    /// Provider_BothVisible_OpenNewSetKeyClose `lines-row(0) x3 | detail-row() | lines-row(0) x6`). A Provider part that stays hidden,
    /// or a linked part that turns visible without it, reads nothing extra (Provider_OnlyProviderHidden_OpenViewAndGoToKey).
    pub(super) fn read_blank_before_parts_turning_visible(&mut self, st: &St) -> Result<(), Signal> {
        let hidden = st.borrow().hidden_parts.clone();
        let mut turning: Vec<(usize, St)> = Vec::new();
        for (i, c) in hidden {
            if c.borrow().open
                && !self.part_eliminated(st, i)
                && self.part_in_provider_chain(st, i)
                && self.control_visible(st, i)?
            {
                turning.push((i, c));
            }
        }
        turning.sort_by_key(|(i, _)| *i);
        let providers: Vec<usize> = turning
            .iter()
            .map(|(i, _)| *i)
            .filter(|i| self.part_is_provider(st, *i))
            .collect();
        if providers.is_empty() {
            return Ok(());
        }
        let new_host = {
            let s = st.borrow();
            s.draft && s.host.is_none()
        };
        let engine = self.engine();
        let provider_of = |i: usize| {
            page_of(&engine, st).controls[i]
                .part_link
                .as_ref()
                .and_then(|l| l.provider)
        };
        for (i, child) in &turning {
            if providers.contains(i) {
                if child.borrow().new_line {
                    self.blank_runs_of_part(child, if new_host { 3 } else { 2 })?;
                }
            } else if provider_of(*i).is_some_and(|p| providers.contains(&p)) {
                self.sync_part(st, *i, child)?;
            }
        }
        Ok(())
    }

    /// Runs the blank line of `child` `runs` times and leaves it unloaded, as the refill of the part finds it.
    pub(super) fn blank_runs_of_part(&mut self, child: &St, runs: usize) -> Result<(), Signal> {
        let saved = {
            let s = child.borrow();
            (
                s.placeholder_line,
                s.split_burned,
                s.typed_before_key,
                s.split_starts_low,
                s.empty_part_xrec.clone(),
            )
        };
        let runs = self.blank_line_runs(child, runs);
        let r = self.part_blank_line(child, runs);
        let mut s = child.borrow_mut();
        s.cursor = Cursor::None;
        s.draft = false;
        s.dirty = false;
        s.window.clear();
        (
            s.placeholder_line,
            s.split_burned,
            s.typed_before_key,
            s.split_starts_low,
            s.empty_part_xrec,
        ) = saved;
        drop(s);
        r
    }

    /// A Provider part that showed no row and is read again after the host moved onto a row: BC reads its rows last to first, so
    /// it stands on its last row, and the linked parts follow (corpus:"LT PV Provider Matrix" Provider_BothHidden_OpenViewAndGoToKey
    /// `h1_again` `lines-row(20) | detail-row(twenty) | lines-row(10)`, Provider_BothVisible_OpenEditNextPreviousGoToRecord
    /// `previous`).
    pub(super) fn chain_part_back_walk(&self, st: &St, i: usize, child: &St) -> bool {
        child.borrow().open
            && child.borrow().cursor == Cursor::None
            && self.part_is_provider(st, i)
            && !(self.declares(child, "onfindrecord") || self.declares(child, "onnextrecord"))
    }

    /// What Provider part `st` (control `control` of `host`) passes to the parts linked to it. This is the one owner of the
    /// rule; the link filters, the blank line runs, the moves and the write path ask it. On a row (a line `New()` started and a
    /// new line with something typed on it count, in every area: state table groups B and C, `*_New` `det=zero`) it passes
    /// that row. Without one it passes its own new line's blank values when it is a repeater of the Content
    /// area, its page does not say `Editable = false` and it was not opened for view, so a row stored under them shows
    /// (corpus:"LT PV Provider Blank Link"/Card_OpenEdit_GoToKeyEmptyProvider#'h2' `h2`). Every other Provider passes no row:
    /// one in FactBoxes has no new line on BC (corpus:"LT PX Provider Outside FB"/BaseFactBoxes_OpenEditGoToKey#'h2' `detail-row()`;
    /// the other shapes: assumption provider-empty-shows-no-row).
    pub(super) fn provider_passes(&self, host: &St, control: usize, st: &St) -> ProviderPass {
        let (cursor, mode, started_or_typed, reread_no_row) = {
            let s = st.borrow();
            (s.cursor, s.mode, s.dirty || !s.placeholder_line, s.update_reread_no_row)
        };
        if cursor == Cursor::Row || (cursor == Cursor::NewLine && started_or_typed) {
            ProviderPass::Row
        } else if !reread_no_row
            && !page_of(&self.engine(), host).controls[control].factbox
            && mode != PageMode::View
            && !self.says_editable_false(st)
            && self.has_repeater(st)
        {
            ProviderPass::OwnNewLine
        } else {
            ProviderPass::NoRow
        }
    }

    /// A test call on a Provider part that stands on a row now (it saved or typed a line of its own) ends what its last
    /// read found.
    pub(super) fn forget_provider_loaded_no_row(&mut self, st: &St) {
        let remembers = {
            let s = st.borrow();
            s.provider_loaded_no_row || s.update_reread_no_row
        };
        if remembers && self.standing_pass(st) == Some(ProviderPass::Row) {
            let mut s = st.borrow_mut();
            s.provider_loaded_no_row = false;
            s.update_reread_no_row = false;
        }
    }

    /// `provider_passes` of part `st` as it stands; `None` outside a host.
    fn standing_pass(&self, st: &St) -> Option<ProviderPass> {
        let (host, idx) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))?;
        Some(self.provider_passes(&host, idx, st))
    }

    /// Whether repeater Provider part `st`, which loaded no row, stays without one for move `how` although a row its filters
    /// admit was stored behind it: First, Last, Next, Previous, GoToKey, GoToRecord and FindFirstField all answer No and read
    /// nothing until the host moves it (assumption provider-empty-shows-no-row; state table group B, `*RO_B_*` and `*RW_B_*`).
    /// Last() on a Provider that passes its own new line keeps the path of any part on its new line (group B `CTRW_B_Last`).
    /// A CardPart Provider finds the row (group B `CTCP_B_First` `Yes line=20`). With no row behind it, the moves do what
    /// they do on any empty part.
    pub(super) fn provider_keeps_no_row(
        &mut self,
        st: &St,
        how: al_builtins::page_op::PageMethod,
    ) -> Result<bool, Signal> {
        self.note_linked_move_over_own_new_line(st, how)?;
        if !st.borrow().provider_loaded_no_row {
            return Ok(false);
        }
        if !self.has_repeater(st) {
            self.refuse_card_part_provider_move(st, how)?;
            return Ok(false);
        }
        use al_builtins::page_op::PageMethod as M;
        match (self.standing_pass(st), how) {
            (Some(ProviderPass::NoRow), _) => {}
            (Some(ProviderPass::OwnNewLine), M::First | M::Next | M::Previous | M::GoToKey) => {}
            _ => return Ok(false),
        }
        let rec = self.page_rec(st);
        let filters = rec.borrow().filters.iter().cloned().collect();
        if self.stored_rows_passing(&rec, filters)? == 0 {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderEmptyShowsNoRow);
        Ok(true)
    }

    /// Last() or GoToKey() on a linked repeater part whose Provider passes its own new line, with a row stored under the
    /// link's blank values: the runner runs the part's triggers, BC runs none (assumption provider-empty-shows-no-row;
    /// state table group G, `CTRW*_GoKey` and `CTRW*_Last`).
    fn note_linked_move_over_own_new_line(
        &mut self,
        st: &St,
        how: al_builtins::page_op::PageMethod,
    ) -> Result<(), Signal> {
        use al_builtins::page_op::PageMethod as M;
        if matches!(how, M::Last | M::GoToKey)
            && matches!(self.linked_provider_passes(st), Some((_, _, ProviderPass::OwnNewLine)))
            && self.has_repeater(st)
        {
            let rec = self.page_rec(st);
            let filters = rec.borrow().filters.iter().cloned().collect();
            if self.stored_rows_passing(&rec, filters)? != 0 {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderEmptyShowsNoRow);
            }
        }
        Ok(())
    }

    /// An editable repeater Provider in `area(FactBoxes)`, declared on the host page, opened for edit, that passes no row: the runner reads 0 in its
    /// numeric fields where BC reads empty (assumption provider-empty-shows-no-row; state table group A, `*RW*_z0E`).
    pub(super) fn note_editable_factbox_provider_without_row(&self, host: &St, control: usize, link: &ir::PartLink) {
        let object = host.borrow().object as usize;
        let editable = link.provider.is_some_and(|p| {
            let engine = self.engine();
            let provider = &page_of(&engine, host).controls[p];
            provider.factbox && provider.owner.is_none_or(|o| o == object)
        }) && self.link_page(host, control).is_some_and(|p| {
            p.borrow().mode == PageMode::Edit && !self.says_editable_false(&p) && self.has_repeater(&p)
        });
        if editable {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderEmptyShowsNoRow);
        }
    }

    /// New() on a repeater Provider in `area(FactBoxes)` while a linked CardPart holds a typed value: the runner stores the
    /// value, BC drops it (assumption provider-empty-shows-no-row; state table group D, `FBRWCW_New` and `FBRWCW_NewSet`).
    pub(super) fn note_typed_card_under_provider_new(&self, st: &St) {
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return;
        };
        if !(page_of(&self.engine(), &host).controls[idx].factbox && self.has_repeater(st)) {
            return;
        }
        let typed = Self::open_parts_with_hidden(&host).into_iter().any(|(i, part)| {
            page_of(&self.engine(), &host).controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider == Some(idx))
                && part.borrow().dirty
                && !self.has_repeater(&part)
        });
        if typed {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderEmptyShowsNoRow);
        }
    }

    /// A CardPart Provider in `area(FactBoxes)` that loaded no row, where the move's answer differs from BC's. With a row
    /// stored behind it, BC answers No to Last() and finds the row with Next(). With none, First() and GoToKey run the
    /// CardPart's blank record triggers again. Neither is modelled; the other moves answer as on any empty part (state table
    /// group B, `FBCP_*` and `FBCW_*`, assumption provider-empty-shows-no-row).
    fn refuse_card_part_provider_move(&mut self, st: &St, how: al_builtins::page_op::PageMethod) -> Result<(), Signal> {
        use al_builtins::page_op::PageMethod as M;
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(());
        };
        let card_part = self.engine.object_facts[st.borrow().object as usize].page_type_lower() == "cardpart";
        if !(card_part
            && page_of(&self.engine(), &host).controls[idx].factbox
            && self.chain_outside_pinned_areas(&host)
            && self.standing_pass(st) == Some(ProviderPass::NoRow))
        {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let filters = rec.borrow().filters.iter().cloned().collect();
        let stored = self.stored_rows_passing(&rec, filters)? != 0;
        match (how, stored) {
            (M::Last | M::Next, true) => unsupported(
                "Last() or Next() on a CardPart Provider part in area(FactBoxes) that loaded no row, after a row was stored behind \
                 it (BC answers No to Last and finds the row with Next; not modelled)",
            ),
            (M::First | M::GoToKey, false) => unsupported(
                "First() or GoToKey on a CardPart Provider part in area(FactBoxes) that shows no row (BC runs its blank record \
                 triggers again; not modelled)",
            ),
            _ => Ok(()),
        }
    }

    /// SetValue on a linked part that a page extension added outside FactBoxes, whose Provider passes no row, where the line
    /// typed on is a new one of a repeater or one `New()` started: BC inserts it at once, the runner only at Close (state
    /// table group E, `XC*_Set` and `XC*_NewSet`).
    pub(super) fn refuse_line_typed_under_provider_without_row(&self, st: &St) -> Result<(), Signal> {
        let Some((host, idx, ProviderPass::NoRow)) = self.linked_provider_passes(st) else {
            return Ok(());
        };
        let line = st.borrow().new_by_call || self.has_repeater(st);
        if line
            && self.extension_chain_part(&host, idx)
            && !page_of(&self.engine(), &host).controls[idx].factbox
            && !self.says_editable_false(st)
        {
            return unsupported(
                "SetValue on a new line of a part that a page extension added outside FactBoxes, linked through a Provider part \
                 that shows no row (BC inserts the line at once; not modelled)",
            );
        }
        Ok(())
    }

    /// Provider part `control` of `host` loaded no row while a CardPart linked through it holds a typed value: BC then runs
    /// that CardPart's new record triggers, which the runner does not. Read-only repeater Provider on a chain
    /// `chain_outside_pinned_areas` names (state table group D, `FBROCW_HostGo` and `XCROCW_HostGo`).
    pub(super) fn refuse_typed_card_left_without_provider_row(
        &self,
        host: &St,
        control: usize,
        provider: &St,
    ) -> Result<(), Signal> {
        if !(self.says_editable_false(provider) && self.has_repeater(provider) && self.chain_outside_pinned_areas(host))
        {
            return Ok(());
        }
        let typed = Self::open_parts_with_hidden(host).into_iter().any(|(i, part)| {
            page_of(&self.engine(), host).controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider == Some(control))
                && part.borrow().dirty
                && !self.has_repeater(&part)
                && !self.says_editable_false(&part)
        });
        if typed {
            return unsupported(
                "a Provider part that is left without a row while a linked CardPart holds a typed value (BC runs the \
                 CardPart's new record triggers; not modelled)",
            );
        }
        Ok(())
    }

    /// Whether an empty Provider of `link` is the shape corpus:"LT PX Provider Outside FB" pins: a read-only repeater part
    /// of a chain `chain_outside_pinned_areas` names, on a Card the test opened itself, with a read-only linked part. Every other
    /// shape of "no row" rests
    /// on assumption provider-empty-shows-no-row.
    pub(super) fn pinned_empty_provider(&self, host: &St, control: usize, link: &ir::PartLink) -> bool {
        let object = host.borrow().object as usize;
        self.chain_outside_pinned_areas(host)
            && host.borrow().opened_by_test
            && self.engine.object_facts[object].page_type == Some(ir::PageType::Card)
            && link.provider.is_some()
            && self
                .link_page(host, control)
                .is_some_and(|p| self.says_editable_false(&p) && self.has_repeater(&p))
            && Self::open_parts_with_hidden(host).into_iter().any(|(i, linked)| {
                let object = linked.borrow().object as usize;
                i == control
                    && self.says_editable_false(&linked)
                    && self.has_repeater(&linked)
                    && self.engine.object_facts[object].page_type_lower() == "listpart"
            })
    }

    /// The host, the control and `provider_passes` of the Provider that part `st` is linked through; `None` for a part
    /// without a Provider.
    fn linked_provider_passes(&self, st: &St) -> Option<(St, usize, ProviderPass)> {
        let (host, idx) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))?;
        let provider = page_of(&self.engine(), &host).controls[idx]
            .part_link
            .as_ref()?
            .provider?;
        // `link_page` of the linked control is its Provider's page.
        let pass = self.provider_passes(&host, provider, &self.link_page(&host, idx)?);
        Some((host, idx, pass))
    }

    /// A part in `area(FactBoxes)` whose Provider passes no row has no line of its own: its blank line reads once and it stays
    /// without a row, so `SetValue` raises that the row does not exist and a line `New()` starts is never stored (assumption
    /// provider-empty-shows-no-row).
    pub(super) fn part_takes_no_line(&self, st: &St) -> bool {
        self.chain_part_in_factbox(st)
            && self
                .linked_provider_passes(st)
                .is_some_and(|(_, _, pass)| pass == ProviderPass::NoRow)
    }

    /// How often the blank line of part `st` reads, of the `runs` a part without a Provider reads: once in `area(FactBoxes)`,
    /// once for a part linked through a Provider without a row (corpus:"LT PV Provider Matrix" Provider_PageRun_OnRowWithoutLines,
    /// one `detail-row()`), but all `runs` for an editable part of the Content area whose Provider passes no row (assumption
    /// provider-empty-shows-no-row). Once also for a part that follows a list off its gone row (assumption `testpage-row-reread`,
    /// V2MidTargetWithoutLines).
    pub(super) fn blank_line_runs(&self, st: &St, runs: usize) -> usize {
        if self.pages.leaving_gone_row || self.chain_part_in_factbox(st) {
            return runs.min(1);
        }
        match self.linked_provider_passes(st) {
            Some((_, _, ProviderPass::NoRow)) if !self.says_editable_false(st) => runs,
            Some((_, _, ProviderPass::NoRow | ProviderPass::OwnNewLine)) => runs.min(1),
            _ => runs,
        }
    }

    /// The fields of part `st`'s link while the link stands for "the Provider passes no row" (`link_filters`): the filter that
    /// matches nothing is the runner's own, BC sets no link filter then. `None` for every other part, and while the part still
    /// holds the link of the Provider row before. The part keeps "no row" until its link is built again, also when the
    /// Provider stands on a row already. Measured on a top-level Document or Card host that declares the chain itself.
    pub(super) fn link_without_provider_row(&self, st: &St) -> Option<Vec<usize>> {
        if !st.borrow().link_names_no_row {
            return None;
        }
        let matches_nothing = self
            .page_rec(st)
            .borrow()
            .filters
            .iter()
            .any(|f| f.group == LINK_GROUP && matches!(&f.expr, FilterExpr::Or(terms) if terms.is_empty()));
        let (host, idx, _) = self.linked_provider_passes(st)?;
        let object = host.borrow().object as usize;
        let measured_host = host.borrow().host.is_none()
            && matches!(
                self.engine.object_facts[object].page_type,
                Some(ir::PageType::Document | ir::PageType::Card)
            )
            && !self.any_chain_part(&host, |_, extension, _| extension);
        if !(matches_nothing && measured_host && self.measured_part_without_provider_row(st, &host, idx)) {
            return None;
        }
        st.borrow().ran_without_provider_row.set(true);
        let engine = self.engine();
        let link = page_of(&engine, &host).controls[idx].part_link.as_ref()?;
        Some(
            link.entries
                .iter()
                .map(|e| match e {
                    ir::LinkEntry::Field(f, _) | ir::LinkEntry::FieldFilter(f, _) | ir::LinkEntry::Filter(f, _) => *f,
                })
                .collect(),
        )
    }

    /// The linked parts `link_without_provider_row` covers: a ListPart with `Editable = false` or with any of
    /// `InsertAllowed`, `ModifyAllowed`, `DeleteAllowed` false (BC answers the same for one, two and all three, as
    /// Microsoft's page "Workflow Response FactBox" says all three) or a CardPart, without an action and without
    /// a control trigger. BC runs OnAfterGetRecord before an action's body there and OnNewRecord and
    /// OnAfterGetCurrRecord after it, which the runner does not. In the Content area only under a host that is not new: the
    /// part's first read there runs OnAfterGetCurrRecord once more than BC does.
    fn measured_part_without_provider_row(&self, st: &St, host: &St, idx: usize) -> bool {
        let engine = self.engine();
        let part_type = match self.engine.object_facts[st.borrow().object as usize].page_type_lower() {
            "listpart" => {
                self.says_editable_false(st)
                    || ["InsertAllowed", "ModifyAllowed", "DeleteAllowed"]
                        .iter()
                        .any(|p| self.page_property_is(st, p, "false"))
            }
            "cardpart" => true,
            _ => false,
        };
        let runs_only_page_triggers = page_of(&engine, st)
            .controls
            .iter()
            .all(|c| c.kind != ir::ControlKind::Action && c.triggers.is_empty() && c.ext_triggers.is_empty());
        part_type && runs_only_page_triggers && (page_of(&engine, host).controls[idx].factbox || !host.borrow().draft)
    }

    /// The AL code of a part whose Provider passes no row sees no link filter: `GetFilter`, `GetRangeMax`, `Count` and every
    /// other reader answer as without a link. The link goes off Rec while the code runs (`page_call`), as a tree page's cut
    /// does, and comes back with `restore_link_without_provider_row`.
    /// `runs_al` says whether AL code runs while the link is off; only then does the test pass through the assumption.
    pub(super) fn hide_link_without_provider_row(
        &self,
        st: &St,
        runs_al: bool,
    ) -> Option<(Vec<usize>, Vec<FieldFilter>)> {
        if !self.has_source(st) {
            return None;
        }
        let fields = self.link_without_provider_row(st)?;
        if runs_al {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderNoRowPartRunsNoFind);
        }
        let rec = self.page_rec(st);
        let link = rec
            .borrow()
            .filters
            .iter()
            .filter(|f| f.group == LINK_GROUP && fields.contains(&f.field))
            .cloned()
            .collect();
        self.replace_link_filters(st, &fields, Vec::new());
        Some((fields, link))
    }

    pub(super) fn restore_link_without_provider_row(&self, st: &St, link: Option<(Vec<usize>, Vec<FieldFilter>)>) {
        if let Some((fields, link)) = link
            && st.borrow().instance.is_some()
        {
            self.replace_link_filters(st, &fields, link);
        }
    }

    /// A call on a part linked through a Provider without a row: a row stored under the blank value after the link was built
    /// stays hidden, which rests on the assumption (`link_filters` marks it).
    pub(super) fn note_call_on_part_without_provider_row(&mut self, st: &St) -> Result<(), Signal> {
        let Some((host, idx, ProviderPass::NoRow)) = self.linked_provider_passes(st) else {
            return Ok(());
        };
        let engine = self.engine();
        if let Some(link) = page_of(&engine, &host).controls[idx].part_link.as_ref() {
            self.link_filters(&host, idx, st, link)?;
        }
        Ok(())
    }

    /// What `read_hidden_parts_the_action_showed` compares with after the body of an action of page `st`. `no_edit`: the page
    /// and its parts held no unsaved edit when the action was invoked (`holds_no_edit`, before the client saved anything).
    pub(super) fn before_action_body(&mut self, st: &St, no_edit: bool) -> Result<BeforeActionBody, Signal> {
        let mut before = BeforeActionBody::default();
        if self.page_has_provider_link(st) {
            return Ok(before);
        }
        for (i, c) in Self::open_parts_with_hidden(st) {
            // A sourceless part hidden at the open: whether it has shown from the open to this action, and whether it has
            // shown at all (`no_source_part_row_triggers.rs`).
            if !self.has_source(&c) && !self.runs_record_triggers(&c) {
                let visible = matches!(self.control_visible(st, i), Ok(true));
                let mut part = c.borrow_mut();
                part.shown_since_open |= visible || part.seen_visible;
                part.seen_visible &= visible;
            }
            if !self.part_eliminated(st, i) && self.runs_record_triggers(&c) {
                let visible = self.control_visible(st, i)?;
                c.borrow_mut().seen_visible |= visible;
                before.visible.push((i, visible));
            }
        }
        if before.visible.iter().any(|(_, visible)| !visible) {
            let mismatch = {
                let s = st.borrow();
                let document = self.engine.object_facts[s.object as usize].page_type == Some(al_ir::PageType::Document);
                [
                    (document, "the host page is not a Document"),
                    (s.opened_by_test, "the test did not open the host page itself"),
                    (s.mode == PageMode::Edit, "the host page was not opened with OpenEdit"),
                    (s.host.is_none(), "the host page is itself a part"),
                    (
                        s.cursor == Cursor::Row && !s.draft,
                        "the host page stands on no stored row",
                    ),
                    (no_edit, "the host page or a part held an unsaved edit"),
                ]
                .into_iter()
                .find_map(|(holds, reason)| (!holds).then_some(reason))
            };
            // A host outside the pinned Document may be the journal shape's (`journal_turn_host_miss`). A refusal names the
            // journal host's first missing fact on a Worksheet or a List, the Document's on any other page, as before.
            let journal_miss = match mismatch {
                Some(_) => self.journal_turn_host_miss(st)?,
                None => None,
            };
            before.journal = (mismatch.is_some() && journal_miss.is_none()).then(|| (self.commits, self.store.clone()));
            before.pinned_host_rec = Some(match (mismatch, journal_miss) {
                (Some(_), Some(journal)) if self.journal_host_type(st).is_some() => Err(journal),
                (Some(reason), Some(_)) => Err(reason),
                _ => Ok(self.page_rec(st).borrow().fields.to_vec()),
            });
        }
        Ok(before)
    }

    /// A part that the action's body made visible (its Visible expression false before the body, true after it). One shape is
    /// pinned, and only that shape runs (`first_turn_as_pinned`): the part reads its row once more before the host's refresh
    /// (corpus:"TP HX Hidden Ext Part"/Hidden_OpenEdit_FlipTheVariable_ThenActions#'flip' Hidden_OpenEdit_FlipTheVariable_ThenActions `flip` `act-flip(Yes)
    /// fb-agr(H1) fb-agcr(H1) host-agcr(H1) ext-agcr(H1) fb-agr(H1) fb-agcr(H1)`). Every other turn by an action body is refused.
    /// A Visible value the host's own triggers change is `note_hidden_part_found_visible`.
    pub(super) fn read_hidden_parts_the_action_showed(
        &mut self,
        st: &St,
        before: &BeforeActionBody,
    ) -> Result<(), Signal> {
        for &(i, was_visible) in &before.visible {
            if was_visible || !self.control_visible(st, i)? {
                continue;
            }
            let child = match self.first_turn_as_pinned(st, i, before) {
                Ok(child) => child,
                Err(reason) => {
                    return unsupported(format!(
                        "an action that makes a part visible, other than the pinned shape (a Document page opened with OpenEdit, on a stored row without an unsaved edit, whose action body only sets the variable, shows a linked part without a repeater that was hidden since the page opened): {reason} (not pinned)"
                    ));
                }
            };
            {
                let mut c = child.borrow_mut();
                c.seen_visible = true;
                c.visible_at_sync = true;
            }
            match &before.journal {
                Some((commits, store)) => self.journal_turn(st, i, &child, *commits, store)?,
                None => self.sync_part(st, i, &child)?,
            }
        }
        Ok(())
    }

    /// The part of control `i` when its turn to visible has every condition of the pin (corpus:"TP HX Hidden Ext Part"/Hidden_OpenEdit_FlipTheVariable_ThenActions), else
    /// `None`:
    /// - the host is a top-level Document page the test opened with OpenEdit, on a stored row, and neither it nor a part held
    ///   an unsaved edit when the action was invoked (`before_action_body`);
    /// - the body did what the pinned one does, set the variable: the page stands on the same row with the same Rec, and
    ///   neither it nor a part was asked for CurrPage.Update or CurrPage.SaveRecord;
    /// - the part has no repeater, takes its rows through a SubPageLink of `field` terms, and a Visible expression hid it from
    ///   the open on (`PageState::seen_visible`).
    ///
    /// On the journal shape's host (`BeforeActionBody::journal`) the host facts are `journal_turn_host_miss`, and the part is
    /// `journal_part_miss`'s (unlinked, with a repeater) instead of the linked part without one (corpus:"PG6 HJ Journal Shape"/Worksheet_OpenViewGoToRecord_SendByValueThenNextClose);
    /// `journal_turn` then checks the part's rows, the body's commits and the tables the body changed.
    ///
    /// `Err` names the first condition that does not hold, for the refusal.
    fn first_turn_as_pinned(&self, st: &St, i: usize, before: &BeforeActionBody) -> Result<St, &'static str> {
        let rec_before = match &before.pinned_host_rec {
            Some(Ok(rec)) => rec,
            Some(Err(reason)) => return Err(reason),
            None => return Err("no part was hidden before the action"),
        };
        let body_only_set_the_variable = {
            let s = st.borrow();
            s.open
                && s.cursor == Cursor::Row
                && !s.draft
                && !s.refresh.asked()
                && !s.save_record_called
                && Self::same_values(&self.page_rec(st).borrow().fields, rec_before)
                && Self::open_parts_with_hidden(st)
                    .iter()
                    .all(|(_, c)| !c.borrow().refresh.asked() && !c.borrow().save_record_called)
        };
        let linked_by_fields = before.journal.is_some() || {
            let engine = self.engine();
            page_of(&engine, st).controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider.is_none() && !l.entries.is_empty())
                && self.link_by_fields_only(st, i)
        };
        let Some(hidden) = st
            .borrow()
            .hidden_parts
            .iter()
            .find(|(h, _)| *h == i)
            .map(|(_, c)| c.clone())
        else {
            return Err("the part was not hidden as the page opened");
        };
        let never_shown = hidden.borrow().open && !hidden.borrow().seen_visible;
        if before.journal.is_some() {
            // The journal shape's part: unlinked, with a repeater (`journal_part_miss`).
            self.journal_part_miss(st, i, &hidden)?;
        }
        [
            (
                body_only_set_the_variable,
                "the action body did more than set the variable (moved, changed Rec, CurrPage.Update or SaveRecord)",
            ),
            (
                linked_by_fields,
                "the part has no SubPageLink of field terms, or takes its link from a Provider",
            ),
            (never_shown, "the part showed before"),
            (
                before.journal.is_some() || !self.has_repeater(&hidden),
                "the part has a repeater",
            ),
        ]
        .into_iter()
        .find_map(|(holds, reason)| (!holds).then_some(reason))
        .map_or(Ok(hidden), Err)
    }

    /// Whether page `st` and its parts hold no unsaved edit.
    pub(super) fn holds_no_edit(st: &St) -> bool {
        let s = st.borrow();
        !s.dirty && s.parts.iter().chain(&s.hidden_parts).all(|(_, c)| !c.borrow().dirty)
    }

    /// A part a Visible expression hid at open, on a page without a Provider link, that runs record triggers and was hidden at
    /// the host's last refill but is visible now, without the action's read: the host's own trigger or a field's OnValidate set
    /// the expression. Microsoft's tests need both turns: the Customer Card's Pending Approval FactBox (`Visible =
    /// OpenApprovalEntriesExistCurrUser`, set by the card's OnAfterGetCurrRecord; Tests-Workflow WF Demo Customer Approval,
    /// 134205) and a Name OnValidate that a workflow reverts (Tests-Workflow Workflow Additional Scenarios
    /// CustomerCardNameFieldRevertedByWorkflow, VendorCardNameFieldRevertedByWorkflow; WF Demo General Journal Batch
    /// RequestorCancelsPaymentRequestToDirectApprover). The part reads like a shown part, which no probe pins for these turns:
    /// marks the assumption `hidden-part-shown-outside-action`.
    /// The refill as the page opens (`opening`) only records that the part showed (`PageState::seen_visible`), so that a later
    /// turn by an action body is not taken for the first one; the assumption is marked at the next refill, as before.
    pub(super) fn note_hidden_part_found_visible(
        &mut self,
        st: &St,
        parts: &[(usize, St)],
        opening: bool,
    ) -> Result<(), Signal> {
        if st.borrow().hidden_parts.is_empty() || self.page_has_provider_link(st) {
            return Ok(());
        }
        for (i, c) in parts {
            let hidden = st.borrow().hidden_parts.iter().any(|(_, h)| Rc::ptr_eq(h, c));
            if opening && hidden && !self.has_source(c) && !self.runs_record_triggers(c) {
                let visible = matches!(self.control_visible(st, *i), Ok(true));
                c.borrow_mut().seen_visible = visible;
            }
            if !hidden || !(opening || c.borrow().open) || !self.runs_record_triggers(c) {
                continue;
            }
            let visible = self.control_visible(st, *i)?;
            let mut c = c.borrow_mut();
            c.seen_visible |= visible;
            if opening {
                continue;
            }
            if visible && !c.visible_at_sync {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HiddenPartShownOutsideAction);
            }
            c.visible_at_sync = visible;
        }
        Ok(())
    }

    /// Whether a part of `st`'s page is linked through a Provider.
    pub(super) fn page_has_provider_link(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.part_link.as_ref().is_some_and(|l| l.provider.is_some()))
    }

    /// Whether part page `st` runs AL code when it reads a row: its or a page extension's OnAfterGetRecord or
    /// OnAfterGetCurrRecord, or a subscriber of their events.
    pub(super) fn runs_record_triggers(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        ["onaftergetrecord", "onaftergetcurrrecord"]
            .iter()
            .any(|t| self.declares_or_ext_declares(st, t))
            || ["onaftergetrecordevent", "onaftergetcurrrecordevent"]
                .iter()
                .any(|t| self.engine().events.is_subscribed(object, t))
    }
}
