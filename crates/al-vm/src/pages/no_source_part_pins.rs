//! A part without a source table that asks for its own `CurrPage.Update` while an action or a control's OnValidate of its
//! top-level host runs: a procedure the host's action, its control's OnValidate or a row trigger rerun after the action calls
//! (al-runner issues 10340 and 10372). The part has no Rec, so `keep_part_view` keeps no view for it and sends it here. On
//! BC the Update runs no trigger of the part or the host, and the part shows the globals its procedure set; a part's
//! OnAfterGetCurrRecord runs once after the action, as after any action (corpus testpage/parts/NoSrcPartOwnUpdate.al
//! PartWithAGCR_ActionPartUpdateFalse_AGCROnceAfterAction). An ask during the open or a host move never reaches this gate.
//!
//! Served under assumption `sourceless-part-own-update` (`no_source_part_own_update`), from the values of corpus PR 1980,
//! PR 2427 (its host row trigger cells NST_*) and PR 2512, all in testpage/parts/NoSrcPartOwnUpdate.al:
//! - the part is a CardPart or ListPart, a direct part of the host; a part of PageType = Card is refused (its field is not
//!   found by a TestPage on BC, cell 32);
//! - the host's page type, whether it has a source table, and the route it opened on are a measured pair (`routes`); a
//!   StandardDialog is refused (BC's TestPage does not find its actions), and so is a host with OnFindRecord or
//!   OnNextRecord (BC reruns them after the action, which this runner does not);
//! - a control's OnValidate is measured on a List over a table after OpenEdit only, on a control over a page variable
//!   (ListHost_FieldValidatePartUpdateFalse_PartShowsTypedNote); a host with an OnValidate on a field of its Rec is refused;
//! - a part with its own row or find trigger or an event subscriber is served only on the pages of its
//!   measured cell, line for line (`triggered_part_cell`): a later `Next` reruns the part's trigger here, which BC does not.
//!
//! The probe's hidden part (cell 13) never reaches this gate: `keep_part_view` returns before it. Entry point:
//! `Session::no_source_part_own_update` (by `keep_part_view`).

use super::page_run_close::PageRunCall::{self, StaticWithRecord, StaticWithoutRecord, VariableRunOnly};
use super::pinned_body::{
    Callees, Names, callees_with_calls_are, object_code_reads_as, page_reads_as, subscribers_are,
};
use super::*;

/// The probe the refusals name.
const PROBE: &str = "testpage/parts/NoSrcPartOwnUpdate.al";

const APP: &str = "ApplicationArea = All";
const USAGE: &str = "UsageCategory = None";

/// A host's repeater with its row number, on the List and Worksheet hosts.
const ROWS: [&str; 2] = [
    "repeater Rows in - {}",
    "field RowNo in Rows = Entry No. {applicationarea=All}",
];

/// The code of a page that logs.
const LOG: &[&str] = &["var Log: Codeunit \"TP NSU Log\""];

/// The one procedure of codeunit 62468 "TP NSU Log" a page calls (NoSrcPartOwnUpdatePages.al).
const LOG_ADD: &str = "\"TP NSU Log\".Add: begin Entries := (Entries + (Entry + ';')); end";

/// The host's one action, which hands the row's text to the part.
const SHOW_MSG: [&str; 3] = [
    "action ShowMsg in - {applicationarea=All}",
    "  trigger onaction: begin CurrPage.MessagePart.SetMessage(Rec.\"Text Field\"); end",
    "area Processing: ShowMsg",
];

/// `SHOW_MSG`, logged around the call.
const LOGGED_SHOW_MSG: [&str; 3] = [
    SHOW_MSG[0],
    "  trigger onaction: begin Log.Add('Action'); CurrPage.MessagePart.SetMessage(Rec.\"Text Field\"); \
     Log.Add('ActionEnd'); end",
    SHOW_MSG[2],
];

/// The head of a CardPart that is not editable.
const CARD_PART: [&str; 4] = ["PageType = CardPart", "Editable = false", APP, USAGE];

/// The field of a logged part: no caption.
const LOGGED_MSG_FIELD: &str = "field MsgText in - = var MessageText: Text {applicationarea=All}";

/// The code of a logged part: `SET_MESSAGE` logged around the Update.
const LOGGED_PART_CODE: &[&str] = &[
    LOG[0],
    "var MessageText: Text",
    "procedure SetMessage(NewMessage: Text): begin MessageText := NewMessage; Log.Add('PartSet'); CurrPage.Update(false); \
     Log.Add('PartUpdated'); end",
];

/// The part's OnAfterGetCurrRecord, logged.
const PART_AGCR: &str = "trigger onaftergetcurrrecord: begin Log.Add('PartAGCR'); end";

/// The body of a subscriber to OnAfterGetCurrRecordEvent of a part (NoSrcPartOwnUpdatePages.al codeunit 62469 "TP NSU
/// Part Subs").
const PART_SUBSCRIBER: &str = "var Log: Codeunit \"TP NSU Log\"; begin Log.Add('SubAGCR'); end";

/// How the host opened, on the routes the cells measure. Every route requires the host still as it opened
/// (`PageState::still_as_opened`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Route {
    /// The test's own OpenView.
    View,
    /// The test's own OpenEdit.
    Edit,
    /// The test's own OpenNew.
    New,
    /// AL code ran the page as the `PageRunCall` says, caught by `TestPage.Trap`, not modal.
    Trapped(PageRunCall),
    /// The static `Page.RunModal(Id)` without a record, answered by a ModalPageHandler.
    Modal,
}

/// What asked for the part's Update now: the action of the host, or a host control's OnValidate.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Asked {
    Action,
    Validate,
}

/// The routes measured on a host of page type `page_type` (lower case, empty when the page states none), over a table or not.
fn routes(page_type: &str, has_source: bool) -> &'static [Route] {
    use Route::{Edit, Modal, New, Trapped, View};
    match (page_type, has_source) {
        // ListHost (View), ListHostOpenEdit, ListHostOpenNew, the Trapped*ListHost cells, ModalListHost.
        ("list", true) => &[
            View,
            Edit,
            New,
            Trapped(StaticWithoutRecord),
            Trapped(StaticWithRecord),
            Trapped(VariableRunOnly),
            Modal,
        ],
        // CardHostNoTrigger (View), the Card_* cells (Edit, New, the trapped runs, RunModal).
        ("card", true) => &[
            View,
            Edit,
            New,
            Trapped(StaticWithRecord),
            Trapped(VariableRunOnly),
            Modal,
        ],
        // DocHost (View) and the Doc_* cells. OpenNew is not measured on a Document with an action.
        ("document", true) => &[View, Edit, Trapped(StaticWithRecord), Trapped(VariableRunOnly), Modal],
        // ListPlusHost, WorksheetHost, NoPageTypeHost, NavigateHost_ActionPartUpdate_NextKeepsText.
        ("listplus" | "worksheet" | "navigatepage" | "", true) => &[View],
        // NoSrcCardHost, NoSrcListHost, NoSrcNoPageTypeHost.
        ("card" | "list" | "", false) => &[View],
        _ => &[],
    }
}

/// The measured pages of a part with triggers or a subscriber, under the logged List host opened with OpenView.
struct Cell {
    part_name: &'static str,
    triggers: &'static [&'static str],
    subscriber: Option<&'static str>,
}

/// PartWithAGCR, PartWithAGR, PartWithAGCRSubscriber and PartWithAGCRAndSubscriber.
const TRIGGERED_PARTS: [Cell; 4] = [
    Cell {
        part_name: "TP NSU AGCR Part",
        triggers: &[PART_AGCR],
        subscriber: None,
    },
    Cell {
        part_name: "TP NSU AGR Part",
        triggers: &["trigger onaftergetrecord: begin Log.Add('PartAGR'); end"],
        subscriber: None,
    },
    Cell {
        part_name: "TP NSU Sub Part",
        triggers: &[],
        subscriber: Some(PART_SUBSCRIBER),
    },
    Cell {
        part_name: "TP NSU Both Part",
        triggers: &[PART_AGCR],
        subscriber: Some(PART_SUBSCRIBER),
    },
];

impl Session {
    /// `CurrPage.Update` of part `part` over no table, asked while an action or a control's OnValidate of its host `host`
    /// runs (see the module): served on the measured shapes; refused otherwise.
    pub(in crate::pages) fn no_source_part_own_update(&mut self, part: &St, host: &St) -> Result<(), Signal> {
        if !self.no_source_part_measured(part, host) {
            return unsupported(format!(
                "CurrPage.Update of a part without a source table, asked from its host, in a shape no cell of {PROBE} \
                 measures (al-runner issue 10372)"
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate);
        Ok(())
    }

    fn no_source_part_measured(&mut self, part: &St, host: &St) -> bool {
        // A part whose Visible expression was false when the host opened is held in `hidden_parts`
        // (NST_ExtDoc_AGCR_UpdFalse_GoTo_PartFollowsRow: the host's OnAfterGetCurrRecord shows it later).
        {
            let h = host.borrow();
            if !h.parts.iter().chain(&h.hidden_parts).any(|(_, c)| Rc::ptr_eq(c, part)) {
                return false;
            }
        }
        let engine = self.engine();
        let part_object = part.borrow().object as usize;
        let part_type = engine.object_facts[part_object].page_type_lower();
        if !matches!(part_type, "cardpart" | "listpart") {
            return false;
        }
        let Some(route) = Self::no_source_part_route(host) else {
            return false;
        };
        let asked = {
            let h = host.borrow();
            match (h.running_action.is_some(), h.control_onvalidate.is_some()) {
                (true, false) => Asked::Action,
                (false, true) => Asked::Validate,
                _ => return false,
            }
        };
        let host_type = engine.object_facts[host.borrow().object as usize].page_type_lower();
        let has_source = self.has_source(host);
        if !routes(host_type, has_source).contains(&route)
            || (asked == Asked::Validate
                && ((host_type, has_source, route) != ("list", true, Route::Edit)
                    || validates_a_rec_field(&engine, host)))
            || self.declares_or_ext_declares(host, "onfindrecord")
            || self.declares_or_ext_declares(host, "onnextrecord")
        {
            return false;
        }
        let triggered = self.declares_or_ext_declares(part, "onaftergetcurrrecord")
            || self.declares_or_ext_declares(part, "onaftergetrecord")
            || self.declares_or_ext_declares(part, "onfindrecord")
            || self.declares_or_ext_declares(part, "onnextrecord")
            || engine.events.any_subscriber_of(part_object);
        if !triggered {
            return true;
        }
        if route != Route::View || asked != Asked::Action || !has_source || !triggered_part_cell(&engine, host, part) {
            return false;
        }
        drop(engine);
        let table = self.page_rec(host).borrow().table as usize;
        self.universal_fixture_code(table)
    }

    /// The route `host` opened on, when a cell measures it.
    fn no_source_part_route(host: &St) -> Option<Route> {
        let h = host.borrow();
        if !h.still_as_opened() {
            return None;
        }
        if h.test_open_view() {
            return Some(Route::View);
        }
        if h.test_open_edit() {
            return Some(Route::Edit);
        }
        if h.opened_new_by_test() && !h.modal && h.host.is_none() {
            return Some(Route::New);
        }
        if h.caught_by_trap && !h.modal && h.host.is_none() {
            return h.trapped_run.map(Route::Trapped);
        }
        (h.static_modal_without_record() && h.host.is_none()).then_some(Route::Modal)
    }
}

/// Whether a control of `host` over a field of its Rec has an OnValidate, its own or a page extension's.
fn validates_a_rec_field(engine: &crate::Engine, host: &St) -> bool {
    page_of(engine, host).controls.iter().any(|c| {
        matches!(c.binding, ir::Binding::Field(_))
            && (c.triggers.iter().any(|(n, _)| n == "onvalidate") || !c.ext_triggers.is_empty())
    })
}

/// Whether `host` and its one part `part` read as a `TRIGGERED_PARTS` cell, line for line: the logged List host, the part,
/// their code, the subscriber, and the procedures they call outside the pages (only `LOG_ADD`).
fn triggered_part_cell(engine: &crate::Engine, host: &St, part: &St) -> bool {
    let (host_object, part_object) = (host.borrow().object as usize, part.borrow().object as usize);
    if host.borrow().parts.len() != 1 {
        return false;
    }
    TRIGGERED_PARTS.iter().any(|cell| {
        let program = &engine.program;
        let mut names = Names::default();
        let mut callees = Callees::new();
        let part_line = format!(
            "factbox part MessagePart in - page {} {{applicationarea=All}}",
            cell.part_name
        );
        let host_lines = [
            &["PageType = List", "SourceTable = \"ALT Universal\"", APP, USAGE][..],
            &ROWS,
            &[part_line.as_str()],
            &LOGGED_SHOW_MSG,
        ]
        .concat();
        let part_lines = [&CARD_PART[..], &[LOGGED_MSG_FIELD], cell.triggers].concat();
        let pages_ok = page_reads_as(program, host_object, &host_lines, &mut callees, &mut names)
            && object_code_reads_as(program, host_object, LOG, &mut callees, &mut names)
            && page_reads_as(program, part_object, &part_lines, &mut callees, &mut names)
            && object_code_reads_as(program, part_object, LOGGED_PART_CODE, &mut callees, &mut names);
        if !pages_ok
            || !subscribers_are(engine, host_object, None, &mut callees, &mut names)
            || !subscribers_are(engine, part_object, cell.subscriber, &mut callees, &mut names)
        {
            return false;
        }
        // The pages' own procedures were compared with their code lines.
        callees.retain(|(o, _)| ![host_object, part_object].contains(o));
        callees_with_calls_are(engine, &callees, &[LOG_ADD], &mut names)
    })
}
