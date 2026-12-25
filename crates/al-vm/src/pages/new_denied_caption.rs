//! The page a denied `New()` names. The error of a `TestPage.New()` that InsertAllowed = false denies names the page by the
//! caption `Caption()` reads at that moment, on the shapes the probes measured; every other shape names the page object, main's
//! answer. Entry: `new_denied_page_name` (by `new_denied_error`, `draft.rs`).
//!
//! Evidence (assumption `new-denied-names-caption` until it is pinned): corpus PR 2236 (testpage/NewDeniedCaption.al,
//! "LT NDC Tests") and corpus PR 2237 (testpage/NewDeniedCaptionArea.al, "LT NDA Tests"), the same on BC 27.5, 28.5 and
//! 29.0. In every cell the text is `Page = <what Caption() read just before>`, whatever the cell varies:
//! - the page type: Card, Document, List (2236), Worksheet, ListPlus (2237);
//! - where the caption comes from: the page name, a Caption property, the row's key, the table's DataCaptionFields (2236),
//!   CaptionML, CurrPage.Caption set in OnOpenPage, a DataCaptionExpression on a Card, the page's DataCaptionFields of a List
//!   filtered to one value (2237);
//! - the row: the first, after Next(), none (2236); a temporary source table (2237);
//! - the route: OpenEdit, OpenView (2236), Trap of the static `Page.Run(Id, Rec)`, a ModalPageHandler of the static
//!   `Page.RunModal(Id, Rec)` (2237);
//! - where InsertAllowed = false comes from: the page (2236), a page extension that sets nothing else (2237).
//!
//! So the caption source, the row and where the denial comes from do not decide the answer, and the gate does not read them.
//! It reads what no cell varies, and each such shape keeps main's answer:
//! - another page type, or a page shown as a part: a part is not on a measured route. On a CardPart of a Card on a row and
//!   on a ListPart BC names the part page's name (2237 OpenEdit_Host_CardPart_New, OpenEdit_Host_ListPart_New,
//!   OpenEdit_DocHost_ListPart_New): the page name, main's answer, is right for both, whatever the part's caption reads;
//! - another route: a Page variable's run, a PageHandler, lookup mode, a mode switched by an action, OpenNew (al-runner issue
//!   10776), which also leaves out every new row; a page on its new line (the failed step of `failed_step_blank.rs`);
//! - a row the test changed before New() (a save inside the cells' TryFunctions would fail with TryFunctionWrite). An entry
//!   longer than its field that the page holds is no such change (standalone-r9-new-on-closed-lists-11383: NiLC C3_New_long,
//!   D3_New_long);
//! - a request page and a page without a source table, pinned elsewhere with the page name (`new_record`);
//! - a page extension that sets another property, and a DataCaptionExpression on a List or one whose value the caption would
//!   compute now (that runs code main does not run).
//!
//! A caption `test_page_caption` cannot read (it refuses: a translation of the page's app in the language in force, a
//! list filtered on a data caption field of a type no cell pins, a value it does not know) and any other signal of that
//! read keep main's answer too: the read is a step main never takes, and such a shape is not measured (an unmeasured
//! shape keeps main's path, with no new refusal). Main's answer there is the page name; since every cell names what
//! `Caption()` read, it is right only where that caption is the name. The neighbor test
//! `DcfList_TextFilter_CaptionRefused_KeepsName` (10821-new-denied-caption of runner PR 10824) holds it.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The name the error of a denied `New()` on page `st` gives the page: its caption on a measured shape, else its object name.
    pub(super) fn new_denied_page_name(&mut self, st: &St) -> Result<String, Signal> {
        let name = {
            let engine = self.engine();
            engine.program.objects[st.borrow().object as usize].name.clone()
        };
        if !self.new_denied_caption_measured(st)? {
            return Ok(name);
        }
        match self.test_page_caption(st) {
            // A caption that is the page name is main's answer, pinned on its own (corpus:"LT Z Page Ext Props Tests"/ZInsertAllowed_1).
            Ok(caption) if caption != name => {
                assume(Assumption::NewDeniedNamesCaption);
                Ok(caption)
            }
            // The page name, or a caption the read cannot give (the module header): main's answer.
            _ => Ok(name),
        }
    }

    /// Whether page `st` stands in a shape whose denied `New()` the probes measured (the module header).
    fn new_denied_caption_measured(&self, st: &St) -> Result<bool, Signal> {
        if self.is_request_page(st) || !self.has_source(st) {
            return Ok(false);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page_type = engine.object_facts[object].page_type.clone();
        let s = st.borrow();
        if s.dirty && !Self::holds_unsaved(st) {
            return Ok(false);
        }
        use al_ir::PageType as T;
        let shape = matches!(
            page_type,
            Some(T::Card | T::Document | T::List | T::Worksheet | T::ListPlus)
        ) && matches!(s.cursor, Cursor::Row | Cursor::None)
            // No cell runs the page with a PageHandler.
            && matches!(
                s.cell_route(),
                Some(CellRoute::TestOpen | CellRoute::TrappedStaticRun | CellRoute::StaticRunModal)
            );
        if !shape {
            return Ok(false);
        }
        // The one page extension cell (2237 OpenEdit_ExtInsertAllowedCard_TwoRows_New) sets InsertAllowed and nothing else.
        let o = &engine.program.objects[object];
        let other_ext_prop = o.page.as_ref().is_some_and(|p| {
            p.extensions.iter().any(|&e| {
                engine.program.objects[e]
                    .properties
                    .iter()
                    .any(|(k, _)| !k.eq_ignore_ascii_case("InsertAllowed"))
            })
        });
        if other_ext_prop {
            return Ok(false);
        }
        // A DataCaptionExpression is measured on a Card (2237 OpenEdit_DceCard_TwoRows_New), whose caption shows the value kept
        // when the row arrived; computing it now would run code main does not run.
        if effective_prop(&engine, object, "DataCaptionExpression")?.is_some()
            && (self.is_list(st) || s.data_caption_value.is_none())
        {
            return Ok(false);
        }
        Ok(true)
    }
}
