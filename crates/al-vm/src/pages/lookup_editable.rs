//! What lookup mode makes read-only, by page type (al-runner issues 5012 and 5029). The one owner of that rule: `page_editable`,
//! `control_editable` and the `Editable()` reads ask here.
//!
//! What lookup mode locks by page type (`lookup_lock`, asked by `page_editable` and
//! `control_editable`), and the plain OK and missing Cancel of a ListPart, CardPart and NavigatePage
//! in lookup mode (al-runner issue 5029). Entry points: `lookup_lock`, `lookup_reads_plain_ok`,
//! `lookup_part_without_cancel`.

use super::state::ListViewSwitch;
use super::*;

/// What a page in lookup mode locks.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum LookupLock {
    /// Not in lookup mode, or a page type lookup mode leaves editable.
    Nothing,
    /// The page and its controls bound to Rec; a control bound to a page variable stays editable.
    RecControls,
    /// The page and every control, page-variable controls included.
    Everything,
}

impl Session {
    /// What lookup mode locks on this page. Pinned per page type, run modally from a Page variable with `LookupMode(true)`:
    /// a List locks everything (corpus:"CER Tests"/List_RunModal_LookupMode); a Card, a Worksheet, a
    /// Document and a ListPlus lock nothing (corpus:"CER Tests"/Card_RunModal_LookupMode, corpus:"CER Tests"/Worksheet_RunModal_LookupMode, corpus:"CER Tests"/Document_RunModal_LookupMode, corpus:"CER Tests"/ListPlus_RunModal_LookupMode); a ListPart locks everything, a CardPart the page and its Rec
    /// controls, a StandardDialog, a NavigatePage and a ConfirmationDialog nothing (corpus:"PNL Lookup Editable Types"/ListPart_LookupModeTrueAndFalse_Editable
    /// ListPart, corpus:"PNL Lookup Editable Types"/CardPart_LookupModeTrueAndFalse_Editable CardPart, corpus:"PNL Lookup Editable Types"/StandardDialog_LookupModeTrueAndFalse_Editable StandardDialog, corpus:"PNL Lookup Editable Types"/NavigatePage_LookupModeTrueAndFalse_Editable NavigatePage, corpus:"PNL Lookup Editable Types"/ConfirmationDialog_LookupModeTrueAndFalse_Editable ConfirmationDialog). `None`: another page type,
    /// whose answer is not pinned (`refuse_unpinned_lookup_editable`).
    pub(super) fn lookup_lock(&self, st: &St) -> Option<LookupLock> {
        // Edit after View on a list in lookup mode makes it editable (`testpage-row-reread`: C_ListLookup_Edit_Same,
        // C_ListLookup_Edit_Deleted).
        if !st.borrow().lookup || st.borrow().list_view == ListViewSwitch::EditBack {
            return Some(LookupLock::Nothing);
        }
        let object = st.borrow().object as usize;
        match self.engine.object_facts[object].page_type_lower() {
            "list" | "listpart" => Some(LookupLock::Everything),
            "cardpart" => Some(LookupLock::RecControls),
            "" | "card" | "worksheet" | "document" | "listplus" | "standarddialog" | "navigatepage"
            | "confirmationdialog" => Some(LookupLock::Nothing),
            _ => None,
        }
    }

    /// An `Editable()` read on a page in lookup mode whose page type no corpus case pins.
    pub(super) fn refuse_unpinned_lookup_editable(&self, st: &St) -> Result<(), Signal> {
        if self.lookup_lock(st).is_some() {
            return self.editable_setting_read(st);
        }
        let object = st.borrow().object as usize;
        unsupported(format!(
            "Editable() on a page in lookup mode of PageType {} (not pinned)",
            self.engine.object_facts[object].page_type_lower()
        ))
    }

    /// A ListPart, a CardPart and a NavigatePage in lookup mode report OK, not LookupOK: when the handler invokes OK
    /// (corpus:"LT PNS Events"/NoSourceCardPart_RunModal_OK_EventLog, corpus:"LT PNS Events"/NoSourceListPart_RunModal_OK_EventLog ListPart, corpus:"LT PNS Events"/NoSourceNavPage_RunModal_OK_EventLog NavigatePage,
    /// a static Page.RunModal) and when it invokes nothing (corpus:"PNL Lookup Editable Types"/ListPart_LookupModeTrueAndFalse_Editable `lookup action` = OK,
    /// corpus:"PNL Lookup Editable Types"/CardPart_LookupModeTrueAndFalse_Editable, corpus:"PNL Lookup Editable Types"/NavigatePage_LookupModeTrueAndFalse_Editable, LookupMode(true) on a Page variable).
    pub(super) fn lookup_reads_plain_ok(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        matches!(
            self.engine.object_facts[object].page_type_lower(),
            "listpart" | "cardpart" | "navigatepage"
        )
    }

    /// A ListPart and a CardPart in lookup mode offer no built-in Cancel (corpus:"LT PNS Events"/NoSourceCardPart_RunModal_Cancel_EventLog
    /// NoSourceCardPart_RunModal_Cancel_EventLog `The built-in action = Cancel is not found on the page.`, corpus:"LT PNS Events"/NoSourceListPart_RunModal_Cancel_EventLog ListPart).
    pub(super) fn lookup_part_without_cancel(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        matches!(
            self.engine.object_facts[object].page_type_lower(),
            "listpart" | "cardpart"
        )
    }
}
