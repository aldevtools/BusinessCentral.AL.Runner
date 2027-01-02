//! The caption `TestPart.Caption()` reads on a part: the part page's own caption alone, never its row (al-runner issue
//! 10825). Entry: `part_caption` (by `test_page_caption`, `format.rs`); `None` sends every shape no cell measures down main's
//! path there.
//!
//! Evidence (assumption `part-caption-alone` until it is pinned), the same on BC 27.5, 28.5 and 29.0:
//! - corpus PR 2240, testpage/parts/CardPartCaptionRow.al, "LT CPC Tests": a CardPart of a Card opened with OpenEdit on R1
//!   reads `LT CPC Info` (:189), after the host's Next() to R2 too (:210); with a Caption property `LT CPC Other Caption`
//!   (:233); over a table with DataCaptionFields `LT CPC Dcf Info` (:252), with no row the same (:271); a ListPart
//!   `LT CPC Lines` (:290). The same CardPart page opened by itself reads `LT CPC Info - R1` (:309): what decides is that the
//!   page is shown as a part, not its page type.
//! - corpus PR 2243, testpage/parts/CardPartCaptionNeighbours.al, "LT CPN Tests", one fact at a time from that cell:
//!   - the host's route: OpenView, GoToKey R2, Trap of `Page.Run` on R2, a ModalPageHandler of `Page.RunModal` on R2;
//!   - the host's page type: Document, ListPlus, a List with the part in its FactBoxes;
//!   - the part: a two-field key, a temporary source table, no SubPageLink (also after the part's own Next()), a ListPart
//!     and a List page shown as a part whose DataCaptionFields name the linked field;
//!   - the caption source: CaptionML reads its ENU text; a Caption on the host's part control is not read (`LT CPN Info`,
//!     `LT CPN Cap Caption`); `CurrPage.Caption` set in the part's OnOpenPage is not read either, the declared caption is
//!     (`LT CPN Set Info`, on R1 and after the host's Next()); the part page's own DataCaptionFields adds nothing; a
//!     DataCaptionExpression reads the expression's value alone (`X First`).
//!
//! So the row, the key, the link, the source table and the host's route and type do not decide the answer, and the gate
//! does not read them. It reads what no cell varies, and each such shape keeps main's path:
//! - a part below a part, a host of another page type or opened another way (OpenNew, whose part shows no row in the cell;
//!   a PageHandler, a Page variable, lookup mode, a mode switched by an action), a part page of another type;
//! - the part on a new row or with a changed row, a page extension of the part page;
//! - page code that called anything on the part but `CurrPage.Caption` (its `code_calls`), among them the part's own
//!   `CurrPage.Update` (al-runner issue 8430, `part_update_left_view.rs`), and a caption set anywhere but the part's
//!   OnOpenPage, or set before it too (`state/caption_set.rs`);
//! - a test call before the read but a value or caption read, the host's Next() or GoToKey(), and an unlinked CardPart's
//!   own Next() (`measured_test_calls`); a filter on the part's Rec but the SubPageLink's, set by the test or by code; a
//!   part control with a SubPageView, a `const` or `filter` link entry or a Provider; a ListPart or List page that declares
//!   a trigger;
//! - a DataCaptionExpression of a page extension, on a ListPart or a List, of another host than a Card the test opened with
//!   OpenEdit, with an empty value, or read after any call of the test but a value read and a caption read (the cell reads
//!   it right after the open).
//!
//! A caption a translation file could change (`translated_read_refusal`) keeps main's path too, but for the declared caption
//! in force under 1031 (`page_caption_in_force`). So do a part on no row and a
//! ListPart or List without its own DataCaptionFields: main reads their caption alone as well (on no row the caption stands
//! alone, corpus:"Test Page Caption Tests"; a ListPart, corpus:"LT Y37 Cap Tests"/LT_C313_Part_LinkOnPK), so this entry
//! does not flag them.

use super::factbox_part_editable::field_link_or_none;
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The caption `TestPart.Caption()` reads on part `st` on a measured shape (the module header); `None` on every other page.
    pub(super) fn part_caption(&mut self, st: &St) -> Result<Option<String>, Signal> {
        let own = match self.part_caption_source(st)? {
            Some(own) => own,
            None if self.sourceless_part_hides_caption(st)? => PartCaption::Declared,
            None => return Ok(None),
        };
        let object = st.borrow().object as usize;
        // A part without a source table has no cell with a translation file: it keeps the refusal below.
        let declared = (matches!(own, PartCaption::Declared) && self.has_source(st))
            .then(|| self.page_caption_in_force(object))
            .flatten();
        if declared.is_none()
            && self
                .translated_read_refusal(object, || "the caption of a part".to_string())
                .is_some()
        {
            return Ok(None);
        }
        let caption = match own {
            PartCaption::Declared => {
                let plain = self.declared_page_caption(object);
                let shown = self
                    .extension_caption_shown(object, &plain)
                    .or(declared)
                    .unwrap_or(plain);
                self.named_when_empty(st, shown)
            }
            PartCaption::Expression(Some(kept)) => kept,
            PartCaption::Expression(None) => {
                let value = self.data_caption_expression_value(st)?;
                if value.trim().is_empty() {
                    // Main's answer for this value (`data_caption_expression_caption`), which an empty value does not pass.
                    return unsupported(
                        "the caption of a page with DataCaptionExpression whose value is empty (not pinned)",
                    );
                }
                value
            }
        };
        assume(if self.has_source(st) {
            Assumption::PartCaptionAlone
        } else {
            Assumption::SourcelessPartCaption
        });
        Ok(Some(caption))
    }

    /// Whether part `st` is on a measured shape that shows its declared caption.
    pub(super) fn part_shows_declared_caption(&self, st: &St) -> bool {
        self.has_source(st) && matches!(self.part_caption_source(st), Ok(Some(PartCaption::Declared)))
    }

    /// What a part on a measured shape shows: its declared caption, or the value of its DataCaptionExpression; `None` when
    /// the shape is not measured.
    fn part_caption_source(&self, st: &St) -> Result<Option<PartCaption>, Signal> {
        let engine = self.engine();
        let s = st.borrow();
        let Some(host) = s.host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(None);
        };
        let h = host.borrow();
        let object = s.object as usize;
        let part_type = engine.object_facts[object].page_type_lower();
        let host_type = engine.object_facts[h.object as usize].page_type_lower();
        let shape = h.host.is_none()
            && matches!(host_type, "card" | "document" | "listplus" | "list")
            && matches!(part_type, "cardpart" | "listpart" | "list")
            && measured_host_route(&h)
            && !s.draft
            && s.mode != PageMode::New
            && !s.dirty
            && s.cursor == Cursor::Row
            && !s.code_called_but_caption
            && (s.caption.is_none() || s.caption_set.by_on_open_page());
        let extended = engine.program.objects[object]
            .page
            .as_ref()
            .is_some_and(|p| !p.extensions.is_empty());
        // A SubPageView's filters and a `const` or `filter` link entry's land in the link group too, and no cell has one
        // (al-runner PR 10830 review, round 2).
        let link = part_index(&s).and_then(|i| page_of(&engine, &host).controls[i].part_link.clone());
        let field_links = field_link_or_none(link.as_ref()) && link.is_none_or(|l| l.provider.is_none());
        if !shape
            || extended
            || !field_links
            || !measured_test_calls(&h, part_index(&s), part_type == "cardpart" && !self.part_linked(st))
        {
            return Ok(None);
        }
        // A part without a source table has no Rec to filter: it shows its declared caption (`sourceless_part_caption.rs`).
        if !self.has_source(st) {
            self.refuse_sourceless_caption_ml(object)?;
            return Ok(effective_prop(&engine, object, "DataCaptionExpression")?
                .is_none()
                .then_some(PartCaption::Declared));
        }
        // The cells' parts filter their Rec by the SubPageLink alone, and no list-type part of theirs declares a trigger: a
        // filter set by the test or by the part's code, and a ListPart or List that runs code of its own, keep main's path
        // (al-runner PR 10830 review, round 1).
        let link_filters_only = self
            .page_rec(st)
            .borrow()
            .filters
            .iter()
            .all(|f| f.group == super::parts::LINK_GROUP);
        if !link_filters_only || (part_type != "cardpart" && !page_of(&engine, st).triggers.is_empty()) {
            return Ok(None);
        }
        let has_prop = |name: &str| {
            engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case(name))
        };
        let own_expression = has_prop("DataCaptionExpression");
        // A ListPart or List without its own DataCaptionFields shows its caption alone on main's path too, pinned
        // (corpus:"LT Y37 Cap Tests"/LT_C313_Part_LinkOnPK): that answer is not this assumption's.
        if part_type != "cardpart" && !own_expression && !has_prop("DataCaptionFields") {
            return Ok(None);
        }
        if !own_expression {
            return Ok(effective_prop(&engine, object, "DataCaptionExpression")?
                .is_none()
                .then_some(PartCaption::Declared));
        }
        // The one cell (CardPartCaptionNeighbours.al OpenEdit_DceHost_DceCardPart_Caption): a CardPart of a Card the test
        // opened with OpenEdit, on the row it showed at the open, the test having only read values and captions since.
        let dce_cell = part_type == "cardpart" && host_type == "card" && h.opened_by_test && h.mode == PageMode::Edit;
        let calls = &h.tree_call_set;
        let reads_only = !calls.written_between()
            && calls.all(|_, c| matches!(c, TestCall::Read | TestCall::Page(PageMethod::Caption)));
        // A kept value that is empty is not measured; without one the value is the expression's now, as main reads it.
        if !dce_cell || !reads_only {
            return Ok(None);
        }
        Ok(match &s.data_caption_value {
            Some(kept) if kept.trim().is_empty() => None,
            kept => Some(PartCaption::Expression(kept.clone())),
        })
    }
}

/// What a part's caption is made of on a measured shape.
enum PartCaption {
    /// The page's Caption, else its CaptionML's ENU text, else its name.
    Declared,
    /// The value its DataCaptionExpression returned when the row arrived (`PageState::data_caption_value`); `None` when it
    /// kept none, and the expression gives it now.
    Expression(Option<String>),
}

/// The index of part `s`'s control on its host.
fn part_index(s: &PageState) -> Option<usize> {
    s.host.as_ref().map(|(_, i)| *i)
}

/// Whether the host's calls since it opened are all calls the cells make before the read: a value or caption read anywhere,
/// the host's Next() or GoToKey() that moved, and with `own_next` the part's own Next() that moved (an unlinked CardPart,
/// CardPartCaptionNeighbours.al OpenEdit_Host_UnlinkedCardPartNext_Caption). Any other call, a filter of the test among
/// them, keeps main's path (al-runner PR 10830 review, round 1).
fn measured_test_calls(h: &PageState, part: Option<usize>, own_next: bool) -> bool {
    let calls = &h.tree_call_set;
    !calls.written_between()
        && !calls.move_unanswered()
        && calls.all(|on, call| match call {
            TestCall::Read | TestCall::Page(PageMethod::Caption) => true,
            TestCall::Page(PageMethod::Next | PageMethod::GoToKey) if on.is_none() => true,
            TestCall::Page(PageMethod::Next) => own_next && on == part,
            _ => false,
        })
}

/// The routes of the host in the cells: the test's own OpenEdit or OpenView, the static `Page.Run(Id, Rec)` caught by Trap,
/// the static `Page.RunModal(Id, Rec)` answered by a ModalPageHandler; the host still as it opened.
fn measured_host_route(h: &PageState) -> bool {
    let test_open = h.opened_by_test && matches!(h.mode, PageMode::Edit | PageMode::View) && !h.modal;
    h.still_as_opened() && (test_open || h.trapped_static_run_with_record() || h.static_run_modal_with_record())
}
